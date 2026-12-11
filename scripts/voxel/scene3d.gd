extends SubViewportContainer
## 3D のボクセルの景色（大きな画面）。奥へ曲がりながら続く石畳の道の両側に宿場が広がる箱庭。
##
## - ゲームの動き（客の来訪・歩く・湯につかる・施設・動物）は、これまでの 2D の景色（inn_scene.gd）がそのまま受け持つ。
##   2D の景色は「横一列」なので、その横の位置を、この道の上の位置に置き換えて 3D の物を置く（_road_at）。
##   建物と施設は道の奥側に、道のほうを向けて建てる。人は道の上を歩く。湯につかる人は湯船の中。
## - 2D の絵（Sprite2D・粒）は描かない（visibility_layer 2 を、main が画面の canvas_cull_mask で隠す）。
##   クリック・名前・浮かぶ文字は、2D の景色が view3d（このノード）に to_2d / from_2d で位置を聞いてそろえる。
## - 地形は art/vox/field/（tools/vox/models/field_depth.py が作る）。地面は色の板、木・杉・山は .vox。
## - ボクセル（art/vox/…）がない物は、2D の絵を板（Sprite3D）にして同じ所に立てる。少しずつ .vox に置き換える。

const Settings := preload("res://scripts/settings.gd")
const VOX := "res://art/vox/"
const FIELD := "res://art/vox/field/"
const S := 0.1                      # 1ボクセル（m）
const GAP := 0.6                    # 道の端から建物の正面まで（m）
const BACK_ROW := 9.0               # 奥の段の施設は、さらにこれだけ奥
## 人が歩く筋（道の真ん中からのずれ、m。プラスが奥＝建物の側）。右へ行く人は手前、左へ行く人は奥、立ち止まる人は真ん中から
const LANES := [-2.4, -1.2, 0.0, 1.2, 2.4]
const LANE_PREF := {1: [0, 1, 2, 3, 4], -1: [4, 3, 2, 1, 0], 0: [2, 1, 3, 0, 4]}
const PERSON_GAP := 1.5             # 同じ筋で、前後にこれより近い人がいたら筋を変える（m）
const CAM_PITCH := -36.0
const CAM_YAW := -14.0
const CAM_DIST := 120.0
const ZOOM := 1.4                    # 2D の景色より、どれだけ引いて広く見せるか（はじめの大きさ）
const ZOOM_MIN := 0.35               # ホイールで寄れるところまで（ZOOM に掛ける）
const ZOOM_MAX := 4.0                # ホイールで引けるところまで（町と田畑がひと目で見える）
const ZOOM_STEP := 1.15              # ホイール1目盛りの倍率
const BUILDINGS := {"inn": "inn.vox", "office": "office.vox", "shop": "shop.vox", "pool": "pool.vox"}
const BATH_MIN_Z := 9               # 湯につかった人は、このボクセルの高さから上（頭と襟）だけ
const TIMES := {
	"day": {"sun": Color(1.0, 0.96, 0.88), "energy": 0.85, "elev": 50.0, "top": Color8(110, 160, 214), "hor": Color8(214, 228, 236), "amb": 0.42},
	"evening": {"sun": Color(1.0, 0.76, 0.56), "energy": 0.65, "elev": 14.0, "top": Color8(96, 84, 140), "hor": Color8(246, 170, 112), "amb": 0.32},
	"night": {"sun": Color(0.55, 0.65, 1.0), "energy": 0.25, "elev": 40.0, "top": Color8(10, 14, 40), "hor": Color8(40, 50, 92), "amb": 0.2},
}

var scene: Node2D                   # 2D の景色（inn_scene.gd）
var debug_hour := -1.0              # 確かめ用：0 以上なら、この時刻の光にする
var debug_season := ""              # 確かめ用：spring / summer / autumn / winter
var zoom := 1.0                     # ホイールで変える（1 より大きいと引いて広く、小さいと寄る）
var _zoom_shown := 1.0              # なめらかに追いかける今の倍率
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _cam_target := Vector3.INF
var _sun: DirectionalLight3D
var _env: Environment
var _sky: ProceduralSkyMaterial
var _terrain: Node3D
var _ground_mat: StandardMaterial3D
var _layout: Dictionary
var _road := PackedVector2Array()   # 道の点（x, z）
var _road_s := PackedFloat32Array() # 道の始まりからの長さ
var _road_len := 0.0
var _season := ""
var _time_key := ""
var _bld := {}                      # 建物の名前 → MeshInstance3D
var _mirrors := {}                  # 2D の絵の instance id → {"node", "key", "sprite"}
var _slow := 0.0


func setup(scene_2d: Node2D) -> void:
	scene = scene_2d
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # クリックは 2D の景色が受けて、to_2d で何を押したか聞く
	_load_layout()
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	_env = Environment.new()
	_sky = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.fog_enabled = true   # 遠くほど空の色に溶ける
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = CAM_DIST + 8.0
	_env.fog_depth_end = CAM_DIST + 70.0
	_env.fog_density = 1.0
	_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	_vp.add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 260.0
	_vp.add_child(_sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.near = 1.0
	_cam.far = 400.0
	_cam.rotation_degrees = Vector3(CAM_PITCH, CAM_YAW, 0)
	_vp.add_child(_cam)
	_terrain = Node3D.new()
	_world.add_child(_terrain)
	for b in BUILDINGS:
		var m := MeshInstance3D.new()
		m.mesh = VoxMesh.load_mesh(VOX + BUILDINGS[b], S)
		m.visible = false
		_world.add_child(m)
		_bld[b] = m
	for i in 2:   # 露天風呂の湯気（湯船の .vox の座標で置く。湯船の大きさに合わせて伸び縮みする）
		var st := _make_steam()
		_bld["pool"].add_child(st)
		st.position = Vector3(2.0 + 2.8 * i, 0.3, -1.4)


func _load_layout() -> void:
	var f := FileAccess.open(FIELD + "layout.json", FileAccess.READ)
	if f == null:
		push_warning("scene3d: art/vox/field/layout.json がない（tools/vox/models/field_depth.py）")
		_road = PackedVector2Array([Vector2(-40, -10), Vector2(40, -10)])
	else:
		_layout = JSON.parse_string(f.get_as_text())
		for p in _layout["road"]:
			_road.append(Vector2(p[0], p[1]))
	_road_s.resize(_road.size())
	_road_s[0] = 0.0
	for i in range(1, _road.size()):
		_road_s[i] = _road_s[i - 1] + _road[i].distance_to(_road[i - 1])
	_road_len = _road_s[_road_s.size() - 1]


# ---------------------------------------------------------------- 2D の横の位置 → 道の上

## 2D の景色の横幅ぜんぶ（左右に広げた分も）を、道の長さに割り当てる。1px が何 m か
func _px_m() -> float:
	return float(_layout.get("px_m", 0.05))


## 人・動物の大きさ（2D の 1px が何 m か）。建物の並び（_px_m）より小さくして、建物を人より大きく見せる
func _person_m() -> float:
	return float(_layout.get("person_m", _px_m()))


## 宿場（2D の景色の左右に広げた端から端まで）が、道のどこから始まるか（m）
func _village_s0() -> float:
	return float(_layout.get("village_s0", 5.0))


## 2D の x（px）→ 道の上の点 P・進む向き T・奥の向き N（どれも地面の上、y = 0）
func _road_at(px: float) -> Array:
	var s := clampf(_village_s0() + (px - scene._left + scene.WIDTH) * _px_m(), 0.0, _road_len)
	var lo := 0
	var hi := _road_s.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if _road_s[mid] <= s:
			lo = mid
		else:
			hi = mid
	var seg := maxf(_road_s[hi] - _road_s[lo], 0.0001)
	var p := _road[lo].lerp(_road[hi], (s - _road_s[lo]) / seg)
	var a := _road[maxi(lo - 4, 0)]
	var b := _road[mini(hi + 4, _road.size() - 1)]
	var t := (b - a).normalized()
	return [Vector3(p.x, 0, p.y), Vector3(t.x, 0, t.y), Vector3(t.y, 0, -t.x)]


## 2D の y（px）→ 地面からの高さ（m）
func _h(py: float) -> float:
	return (scene._ground - py) * _person_m()


static func _yaw(t: Vector3) -> float:
	return atan2(-t.z, t.x)   # .vox の右（+x）を T に、奥（-z）を N に向ける回し方


# ---------------------------------------------------------------- 毎フレーム

func _process(delta: float) -> void:
	if scene == null or not is_visible_in_tree():
		return
	_slow -= delta
	if _slow <= 0.0:   # 季節と時刻は2秒ごとに見る
		_slow = 2.0
		_sync_season()
		_sync_time()
	_sync_buildings()
	_sync_mirrors()
	_hide_2d()
	_fit_camera(delta)


# ---------------------------------------------------------------- 地形（季節ごと）

func _sync_season() -> void:
	var s: String = GameState.Seasons.season_id(int(GameState.today()["month"]))
	if debug_season != "":
		s = debug_season
	if s == _season:
		return
	_season = s
	for c in _terrain.get_children():
		c.queue_free()
	if _layout.is_empty():
		return
	# 地面：色の板（1画素 = cell m）。下に土の厚み
	var g: Array = _layout["ground"]
	var w: float = g[2] - g[0]
	var d: float = g[3] - g[1]
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	_ground_mat = StandardMaterial3D.new()
	_ground_mat.albedo_texture = load(FIELD + "ground_%s.png" % s)
	_ground_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_ground_mat.roughness = 1.0
	pm.material = _ground_mat
	plane.mesh = pm
	plane.position = Vector3(g[0] + w / 2.0, 0.0, g[1] + d / 2.0)
	_terrain.add_child(plane)
	var soil := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w, 2.0, d)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color8(110, 78, 54)
	box.material = sm
	soil.mesh = box
	soil.position = plane.position - Vector3(0, 1.01, 0)
	_terrain.add_child(soil)
	# 木・杉
	for p in _layout["props"]:
		var name_: String = p["vox"]
		var path := FIELD + "cedar_%s.vox" % s
		if name_.begins_with("tree_"):
			path = FIELD + "tree_%s_%s.vox" % [s, name_.get_slice("_", 1)]
		var m := MeshInstance3D.new()
		m.mesh = VoxMesh.load_mesh(path, float(p["size"]), true)
		m.position = Vector3(p["x"], 0.0, p["z"])
		m.rotation_degrees.y = float(p["rot"])
		_terrain.add_child(m)
	# 町の家並み（町家・蔵・宿・井戸・火の見やぐら…）。冬は屋根に雪の積もった .vox
	for t in _layout.get("town", []):
		var path := VOX + "town/%s.vox" % t["vox"]
		if s == "winter" and FileAccess.file_exists(VOX + "town/%s_winter.vox" % t["vox"]):
			path = VOX + "town/%s_winter.vox" % t["vox"]
		var tm := MeshInstance3D.new()
		tm.mesh = VoxMesh.load_mesh(path, S, true)
		tm.position = Vector3(t["x"], 0.0, t["z"])
		tm.rotation_degrees.y = float(t["rot"])
		_terrain.add_child(tm)
	# まわりの山（奥と左右）
	for mt in _layout.get("mountains", []):
		var mm := MeshInstance3D.new()
		mm.mesh = VoxMesh.load_mesh(FIELD + "mountain_%s.vox" % s, float(mt["size"]))
		mm.position = Vector3(mt["x"], -0.5, mt["z"])
		mm.rotation_degrees.y = float(mt.get("rot", 0))
		_terrain.add_child(mm)


# ---------------------------------------------------------------- 光（パソコンの時刻）

func _sync_time() -> void:
	var tm := Time.get_time_dict_from_system()
	var hour := float(tm["hour"]) + float(tm["minute"]) / 60.0
	if not Settings.get_value("day_night"):
		hour = 12.0
	if debug_hour >= 0.0:
		hour = debug_hour
	var key := str(int(hour * 12.0))   # 5分ごとに入れ替える
	if key == _time_key:
		return
	_time_key = key
	_apply(_light_at(hour))


## 時刻 → 光。夜（19時〜4時半）・夕（16〜19時、4時半〜6時半）・昼。境目はなめらかに
static func _light_at(hour: float) -> Dictionary:
	var stops := [[0.0, "night"], [4.5, "night"], [5.5, "evening"], [6.5, "day"], [16.0, "day"], [17.5, "evening"], [19.0, "night"], [24.0, "night"]]
	for i in stops.size() - 1:
		var a: Array = stops[i]
		var b: Array = stops[i + 1]
		if hour >= a[0] and hour <= b[0]:
			var w: float = 0.0 if b[0] == a[0] else (hour - a[0]) / (b[0] - a[0])
			return _mix(TIMES[a[1]], TIMES[b[1]], w)
	return TIMES["day"]


static func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = a[k].lerp(b[k], w) if a[k] is Color else lerpf(a[k], b[k], w)
	return out


func _apply(d: Dictionary) -> void:
	_sun.light_color = d["sun"]
	_sun.light_energy = d["energy"]
	_sun.rotation_degrees = Vector3(-float(d["elev"]), -35.0, 0)
	_sky.sky_top_color = d["top"]
	_sky.sky_horizon_color = d["hor"]
	_sky.ground_horizon_color = d["hor"]
	_sky.ground_bottom_color = d["hor"]
	_env.ambient_light_color = d["top"].lerp(Color.WHITE, 0.6)
	_env.ambient_light_energy = d["amb"]
	_env.fog_light_color = d["hor"]
	_env.fog_light_energy = 0.55


# ---------------------------------------------------------------- 建物（道の奥側に、道のほうを向けて）

## 2D の絵の幅のまま、道沿いに建てる。depth：道の端から正面までの奥行き（m）
func _place_on_road(node: Node3D, r: Rect2, model_w: float, depth: float) -> float:
	var at := _road_at(r.get_center().x)
	var p: Vector3 = at[0]
	var t: Vector3 = at[1]
	var n: Vector3 = at[2]
	var w := r.size.x * _px_m()
	var road_half: float = _layout.get("road_half", 1.6)
	node.rotation = Vector3(0, _yaw(t), 0)
	node.position = p + n * (road_half + depth) - t * (w / 2.0)
	var sc := w / maxf(model_w, 0.01)
	return sc


func _sync_buildings() -> void:
	for b in BUILDINGS:
		var sp: Sprite2D = scene.get("_" + b)
		var m: MeshInstance3D = _bld[b]
		m.visible = sp != null and sp.visible
		if not m.visible:
			continue
		var sc := _place_on_road(m, scene._rect(sp), m.mesh.get_aabb().size.x, GAP if b != "pool" else 0.3)
		m.scale = Vector3.ONE * sc


## 湯船の中の点（湯の面の高さ）。2D の x を湯船の幅の中の位置にする
func _in_pool(px: float) -> Vector3:
	var m: MeshInstance3D = _bld["pool"]
	var aabb := m.mesh.get_aabb()
	var r: Rect2 = scene._rect(scene._pool)
	var k := clampf((px - r.position.x) / maxf(r.size.x, 1.0), 0.15, 0.85)
	return m.global_transform * Vector3(aabb.size.x * k, 2.0 * S, -aabb.size.z * 0.55)


# ---------------------------------------------------------------- 人・動物・施設（2D の絵を写す）

func _sources() -> Array:
	var out: Array = []
	for g in scene._guests:
		out.append([g, "person"])
	for s in scene._staff_sprites:
		out.append([s, "person"])
	for id in scene._annex_sprites:
		var ad: Dictionary = GameState.Annexes.get_def(id)
		out.append([scene._annex_sprites[id], "back" if int(ad.get("row", 0)) == 1 else "annex", "annex_" + str(id)])
	for id in scene._decos:
		out.append([scene._decos[id], "deco", "deco_" + str(id)])
	out.append([scene._drill, "drill", "drill"])
	for sp in [scene._event_animal, scene._stray]:
		out.append([sp, "thing"])
	for sp in scene._pets.values() + scene._tamed.values() + scene._raiders:
		out.append([sp, "thing"])
	return out


## 道の始まりからの長さ（m）。2D の x から
func _s_at(px: float) -> float:
	return clampf(_village_s0() + (px - scene._left + scene.WIDTH) * _px_m(), 0.0, _road_len)


## 歩く向き：1 右へ・-1 左へ・0 立ち止まり
func _dir(sp: Sprite2D) -> int:
	if sp.has_meta("side_left") and sp.texture == sp.get_meta("side_left"):
		return -1
	if sp.has_meta("side_right") and sp.texture == sp.get_meta("side_right"):
		return 1
	return 0


## 人どうしがぶつからないように、一人ずつ筋を決める。今の筋で前後が空いていればそのまま、
## ふさがっていれば向きに合う筋から空いている所へ。どこも混んでいたら、いちばん間の空く筋
func _assign_lanes(people: Array) -> void:
	var taken: Array = []   # [s, 筋]
	people.sort_custom(func(a, b): return a[0].get_instance_id() < b[0].get_instance_id())
	for item in people:
		var sp: Sprite2D = item[0]
		var e: Dictionary = item[1]
		var s := _s_at(scene._rect(sp).get_center().x)
		var order: Array = LANE_PREF[_dir(sp)]
		var cur: int = e.get("lane_i", -1)
		var cands: Array = ([cur] if cur >= 0 else []) + order
		var best := -1
		var best_room := -1.0
		for li in cands:
			var room := INF
			for t in taken:
				if t[1] == li:
					room = minf(room, absf(t[0] - s))
			if room >= PERSON_GAP:
				best = li
				break
			if room > best_room:
				best_room = room
				best = li
		e["lane_i"] = best
		taken.append([s, best])


func _sync_mirrors() -> void:
	var seen := {}
	var people: Array = []
	for src in _sources():
		var sp0: Sprite2D = src[0]
		if src[1] == "person" and sp0 != null and is_instance_valid(sp0) and sp0.is_visible_in_tree() \
				and not (sp0.has_meta("bath") and sp0.texture == sp0.get_meta("bath")):
			var e0: Dictionary = _mirrors.get(sp0.get_instance_id(), {})
			if not e0.is_empty():
				people.append([sp0, e0])
	_assign_lanes(people)
	var dt := get_process_delta_time()
	for item in people:   # 筋の替え方はなめらかに（横へすっと寄る）
		var e1: Dictionary = item[1]
		var want: float = LANES[int(e1["lane_i"])]
		e1["lane"] = lerpf(float(e1.get("lane", want)), want, minf(1.0, dt * 4.0))
	for src in _sources():
		var sp: Sprite2D = src[0]
		if sp == null or not is_instance_valid(sp) or not sp.is_inside_tree():
			continue
		var id := sp.get_instance_id()
		seen[id] = true
		var kind: String = src[1]
		var vox := _vox_for(sp, src)
		var key := vox if vox != "" else "sprite"
		var e: Dictionary = _mirrors.get(id, {})
		if e.is_empty() or e["key"] != key:
			if not e.is_empty():
				e["node"].queue_free()
			var node: Node3D
			if vox != "":
				node = MeshInstance3D.new()
			else:
				var s3 := Sprite3D.new()
				s3.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				s3.shaded = true
				if kind == "person" or kind == "thing":
					s3.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y   # 2D の絵の人や動物は、いつもこちらを向く
				node = s3
			_world.add_child(node)
			e = {"node": node, "key": key, "sprite": sp, "kind": kind}
			_mirrors[id] = e
		var node: Node3D = e["node"]
		node.visible = sp.is_visible_in_tree()
		if not node.visible:
			continue
		if node is MeshInstance3D:
			_place_vox(node as MeshInstance3D, sp, vox, kind)
		else:
			_place_sprite(node as Sprite3D, sp, kind)
	for id in _mirrors.keys():
		if not seen.has(id):
			_mirrors[id]["node"].queue_free()
			_mirrors.erase(id)


## その絵に使う .vox（なければ ""）。人は guest_<種類> か、従業員の名前の絵（chibi/）
func _vox_for(sp: Sprite2D, src: Array) -> String:
	var name_ := ""
	if src.size() > 2:
		name_ = src[2]
	elif sp.has_meta("vox"):
		name_ = "chibi/" + str(sp.get_meta("vox"))
	if name_ == "":
		return ""
	var path := VOX + name_ + ".vox"
	return path if FileAccess.file_exists(path) else ""


## 人の立つ所：道の上の、その人の筋（_assign_lanes）
func _person_spot(sp: Sprite2D) -> Array:
	var r: Rect2 = scene._rect(sp)
	var at := _road_at(r.get_center().x)
	var lane := float(_mirrors.get(sp.get_instance_id(), {}).get("lane", 0.0))
	var pos: Vector3 = at[0] + at[2] * lane
	pos.y = maxf(0.0, _h(r.end.y))
	return [pos, at[1]]


func _facing(sp: Sprite2D, t: Vector3) -> float:
	var f: Vector3
	if sp.has_meta("side_left") and sp.texture == sp.get_meta("side_left"):
		f = -t
	elif sp.has_meta("side_right") and sp.texture == sp.get_meta("side_right"):
		f = t
	else:   # 正面：カメラのほうを向く
		f = _cam.global_transform.basis.z
		f.y = 0.0
	return atan2(f.x, f.z)


func _place_vox(m: MeshInstance3D, sp: Sprite2D, vox: String, kind: String) -> void:
	if not vox.contains("/chibi/"):   # 施設の .vox：2D の絵の幅で、道沿いに
		m.mesh = VoxMesh.load_mesh(vox, S)
		var depth := GAP + (BACK_ROW if kind == "back" else 0.0)
		if kind == "deco":
			depth = 0.2
		elif kind == "drill":   # 露天風呂の奥
			var pm: MeshInstance3D = _bld["pool"]
			depth = 0.3 + pm.mesh.get_aabb().size.z * pm.scale.z + 0.6
		var sc := _place_on_road(m, scene._rect(sp), m.mesh.get_aabb().size.x, depth)
		m.scale = Vector3.ONE * sc
		return
	var soak: bool = sp.has_meta("bath") and sp.texture == sp.get_meta("bath")
	m.mesh = VoxMesh.load_mesh(vox, S, true, BATH_MIN_Z if soak else -1)
	var full := VoxMesh.load_mesh(vox, S, true)
	var tall := float(sp.get_meta("height_px", 54.0)) * _person_m()
	m.scale = Vector3.ONE * (tall / maxf(full.get_aabb().size.y, 0.01))
	if soak and scene._pool != null:
		m.position = _in_pool(scene._rect(sp).get_center().x) - Vector3(0, 0.08, 0)
		var f := _cam.global_transform.basis.z
		m.rotation.y = atan2(f.x, f.z)
		return
	var spot := _person_spot(sp)
	m.position = spot[0]
	m.rotation.y = _facing(sp, spot[1])


func _place_sprite(s3: Sprite3D, sp: Sprite2D, kind: String) -> void:
	s3.texture = sp.texture
	s3.hframes = sp.hframes
	s3.vframes = sp.vframes
	s3.frame = sp.frame
	s3.flip_h = sp.flip_h
	s3.modulate = sp.modulate * sp.self_modulate
	s3.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if sp.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var gs := sp.get_global_transform().get_scale() / scene.get_global_transform().get_scale()
	s3.pixel_size = absf(gs.x) * (_person_m() if kind == "person" or kind == "thing" else _px_m())
	var r: Rect2 = scene._rect(sp)
	if kind == "person" or kind == "thing":
		s3.centered = true
		s3.offset = Vector2(0, r.size.y / absf(gs.y) / 2.0)   # 足もとを原点に
		var spot := _person_spot(sp)
		s3.position = spot[0]
		return
	s3.centered = false   # 施設・飾り：左下を原点に、道沿いに立てる
	var depth := GAP + (BACK_ROW if kind == "back" else 0.0)
	if kind == "deco":
		depth = 0.2
	_place_on_road(s3, r, r.size.x * _px_m(), depth)


## 2D の景色の絵を描かないようにする（文字と空から降る粒は残す）
func _hide_2d() -> void:
	_mark(scene)


func _mark(n: Node) -> void:
	for c in n.get_children():
		if c is Sprite2D or (c is CPUParticles2D and c != scene._sky_fx) or c is Polygon2D or c is Line2D:
			(c as CanvasItem).visibility_layer = 2
		_mark(c)


func _make_steam() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(1, 1, 1, 0.3)
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var pg := Gradient.new()
	pg.set_color(0, Color(1, 1, 1, 1))
	pg.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = pg
	mat.albedo_texture = puff
	q.material = mat
	p.mesh = q
	p.amount = 16
	p.lifetime = 3.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.4, 0.1, 0.6)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0.05, 0.25, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.6
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.2))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	return p


# ---------------------------------------------------------------- カメラ

## 斜め上から見下ろす。見ている所は、2D の景色で画面の真ん中に来ている横の位置（左右に動かすとついて行く）。
## 大きさは 2D の景色と同じくらい（1px が同じ m）
func _fit_camera(delta: float) -> void:
	var g := scene.get_global_transform()
	var s := g.get_scale().y
	if s <= 0.0 or size.y <= 0.0:
		return
	_zoom_shown = lerpf(_zoom_shown, zoom, minf(1.0, delta * 10.0)) if delta > 0.0 else zoom
	_cam.size = size.y * _person_m() / s * ZOOM * _zoom_shown
	# 引くほど遠くまで見えるので、霞と影の届く所も合わせる
	_env.fog_depth_begin = CAM_DIST + _cam.size * 0.45
	_env.fog_depth_end = CAM_DIST + _cam.size * 2.4
	_sun.directional_shadow_max_distance = maxf(80.0, _cam.size * 3.0)
	var center := (g.affine_inverse() * get_global_rect().get_center()).x
	var at := _road_at(center)
	var target: Vector3 = at[0] + at[2] * 7.0 + Vector3(0, 1.5, 0)   # 道より少し奥（建物）を真ん中に
	if _cam_target == Vector3.INF or delta <= 0.0:
		_cam_target = target
	else:
		_cam_target = _cam_target.lerp(target, minf(1.0, delta * 6.0))
	_cam.position = _cam_target + _cam.global_transform.basis.z * CAM_DIST


## ホイール：寄る（steps < 0）・引く（steps > 0）
func zoom_by(steps: float) -> void:
	zoom = clampf(zoom * pow(ZOOM_STEP, steps), ZOOM_MIN, ZOOM_MAX)


## ドラッグで景色を動かすとき、寄り引きに合わせて動く量を変える（指の下の地面がついてくるように）
func drag_ratio() -> float:
	return ZOOM * _zoom_shown


# ---------------------------------------------------------------- 2D の景色からの問い合わせ（view3d）

## 画面の点 → そこに映っている物の、2D の景色での点（クリック・名前に使う）。何もなければ遠く
func to_2d(screen: Vector2) -> Vector2:
	var far := Vector2(-1e6, -1e6)
	if not is_visible_in_tree():
		return (screen - scene.position) / scene.scale
	var local := screen - get_global_rect().position
	if not Rect2(Vector2.ZERO, size).has_point(local):
		return far
	var from := _cam.project_ray_origin(local)
	var dir := _cam.project_ray_normal(local)
	var best := INF
	var hit: Sprite2D = null
	var cands: Array = []
	for b in _bld:
		cands.append([_bld[b], scene.get("_" + b)])
	for id in _mirrors:
		cands.append([_mirrors[id]["node"], _mirrors[id]["sprite"]])
	for c in cands:
		var node: VisualInstance3D = c[0]
		var sp: Sprite2D = c[1]
		if node == null or not node.visible or sp == null or not is_instance_valid(sp):
			continue
		var box := node.global_transform * node.get_aabb()
		var p = box.intersects_ray(from, dir)
		if p != null:
			var dist := from.distance_to(p)
			# 人は建物より手前にいることが多く、小さいので、少し優先する
			if sp in scene._guests or sp in scene._staff_sprites:
				dist -= 3.0
			if dist < best:
				best = dist
				hit = sp
	if hit == null:
		return far
	return scene._rect(hit).get_center()


## 2D の景色の点 → 文字を置く所（2D の景色の中の座標）。その横の位置の道の上、高さはそのまま
func from_2d(p: Vector2) -> Vector2:
	if not is_visible_in_tree():
		return p
	var at := _road_at(p.x)
	var world: Vector3 = at[0] + at[2] * 2.0 + Vector3(0, maxf(0.0, _h(p.y)), 0)
	var screen := _cam.unproject_position(world) + get_global_rect().position
	return scene.get_global_transform().affine_inverse() * screen
