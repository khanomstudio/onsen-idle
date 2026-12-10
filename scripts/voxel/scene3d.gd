extends SubViewportContainer
## 3D のボクセルの景色（大きな画面）。2D の景色（inn_scene.gd）をそのまま動かし、その様子を 3D に写す。
##
## - ゲームの動き（客の来訪・歩く・湯につかる・施設・動物・クリック）は 2D の景色がこれまでどおり受け持つ。
##   こちらは毎フレーム 2D の絵の位置・向き・見え隠れを読み、3D の物を同じ所に置くだけ。
## - 2D の絵（Sprite2D・粒）は描かない（visibility_layer を 2 にして、main が画面の canvas_cull_mask で隠す）。
##   文字（+○円・吹き出し・名前）は 2D のまま上に出る。
## - 斜投影：世界を斜めにずらす（奥へ1m行くと、画面で左へ OBL.x・上へ OBL.y）。カメラは真横から見る正射影。
##   奥行き REF_D の面が、2D の景色と同じ所・同じ大きさに映るように、カメラを毎フレーム合わせる。
##   なので建物の正面（REF_D）はクリックの範囲とぴったり重なる。
## - ボクセルの絵（art/vox/…）がない物は、2D の絵を板（Sprite3D）にして同じ所に立てる。少しずつ .vox に置き換える。

const Settings := preload("res://scripts/settings.gd")
const VOX := "res://art/vox/"
const S := 0.1                      # 1ボクセル（m）
const K := 0.045                    # 2D の景色の 1px（m）
const OBL := Vector2(-0.3, 0.45)   # 斜投影のずれ（奥へ1mあたり）
const REF_D := 1.0                  # 2D の景色とぴったり重なる奥行き（建物の正面）
const PATH_D := 0.7                 # 人が歩く奥行き（石畳の上）
const BACK_D := 5.0                 # 奥の段の施設
const FIELD_CHUNK := 180
const FIELD_LEFT := 1.2             # 地面の左端：建物の並びの左端から、景色の幅のこの倍だけ左
const BUILDINGS := {"inn": "inn.vox", "office": "office.vox", "shop": "shop.vox", "pool": "pool.vox"}
const BATH_MIN_Z := 9               # 湯につかった人は、このボクセルの高さから上（頭と襟）だけ
const TIMES := {
	"day": {"sun": Color(1.0, 0.96, 0.88), "energy": 0.85, "elev": 50.0, "top": Color8(110, 160, 214), "hor": Color8(214, 228, 236), "amb": 0.42},
	"evening": {"sun": Color(1.0, 0.76, 0.56), "energy": 0.65, "elev": 14.0, "top": Color8(96, 84, 140), "hor": Color8(246, 170, 112), "amb": 0.32},
	"night": {"sun": Color(0.55, 0.65, 1.0), "energy": 0.25, "elev": 40.0, "top": Color8(10, 14, 40), "hor": Color8(40, 50, 92), "amb": 0.2},
}

var scene: Node2D                   # 2D の景色（inn_scene.gd）
var debug_hour := -1.0              # 確かめ用：0 以上なら、この時刻の光にする
var _vp: SubViewport
var _world: Node3D                  # 斜めにずらした世界。物はみなこの下
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _sky: ProceduralSkyMaterial
var _ground: Node3D
var _season := ""
var _time_key := ""
var _bld := {}                      # 建物の名前 → MeshInstance3D
var _mirrors := {}                  # 2D の絵の instance id → {"node": Node3D, "key": String}
var _steams: Array = []


func setup(scene_2d: Node2D) -> void:
	scene = scene_2d
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # クリックは 2D の景色が受ける
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)
	_world = Node3D.new()
	_world.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(-OBL.x, -OBL.y, 1.0)), Vector3.ZERO)
	_vp.add_child(_world)
	_env = Environment.new()
	_sky = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# 奥ほど空の色に溶ける（カメラは z=60 から見る。手前の地面がおよそ 59〜60、奥の山が 65〜71）
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 63.0
	_env.fog_depth_end = 74.0
	_env.fog_depth_curve = 1.0
	_env.fog_density = 1.0
	_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	_vp.add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 120.0
	_vp.add_child(_sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.near = 0.1
	_cam.far = 400.0
	_vp.add_child(_cam)
	_ground = Node3D.new()
	_world.add_child(_ground)
	for b in BUILDINGS:
		var m := MeshInstance3D.new()
		m.mesh = VoxMesh.load_mesh(VOX + BUILDINGS[b], S)
		m.visible = false
		_world.add_child(m)
		_bld[b] = m
	for i in 2:   # 露天風呂の湯気
		var st := _make_steam()
		_bld["pool"].add_child(st)
		st.position = Vector3(2.0 + 2.8 * i, 0.3, -1.4)
		_steams.append(st)


## 2D の景色の x（px）→ 3D の x（m）。建物の並びの左端が 0
func _x(px: float) -> float:
	return (px - scene._left) * K


## 2D の景色の y（px）→ 地面からの高さ（m）
func _h(py: float) -> float:
	return (scene._ground - py) * K


var _slow := 0.0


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
	_fit_camera()


# ---------------------------------------------------------------- 地面（季節ごと）

func _sync_season() -> void:
	var s: String = GameState.Seasons.season_id(int(GameState.today()["month"]))
	if s == _season:
		return
	_season = s
	for c in _ground.get_children():
		c.queue_free()
	var t0 := Time.get_ticks_msec()
	var i := 0
	while FileAccess.file_exists(VOX + "field3d_%s_%d.vox" % [s, i]):
		var m := MeshInstance3D.new()
		m.mesh = VoxMesh.load_mesh(VOX + "field3d_%s_%d.vox" % [s, i], S)
		m.position = Vector3(i * FIELD_CHUNK * S, -S, 0.0)
		_ground.add_child(m)
		i += 1
	_ground.position.x = -scene.WIDTH * FIELD_LEFT * K
	print_verbose("scene3d: 地面 %s を %d ms で作った" % [s, Time.get_ticks_msec() - t0])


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
	_env.fog_light_color = d["hor"]
	_env.fog_light_energy = 0.55
	_env.ambient_light_energy = d["amb"]


# ---------------------------------------------------------------- 建物

func _sync_buildings() -> void:
	for b in BUILDINGS:
		var sp: Sprite2D = scene.get("_" + b)
		var m: MeshInstance3D = _bld[b]
		m.visible = sp != null and sp.visible
		if not m.visible:
			continue
		var r: Rect2 = scene._rect(sp)
		var w := m.mesh.get_aabb().size.x
		var sc := r.size.x * K / maxf(w, 0.01)
		m.scale = Vector3.ONE * sc
		m.position = Vector3(_x(r.position.x), 0.0, -REF_D)


## 湯船の湯の面の高さと、奥行きの真ん中（湯につかる人を置く所）
func _pool_spot() -> Vector2:
	var m: MeshInstance3D = _bld["pool"]
	var aabb := m.mesh.get_aabb()
	return Vector2(2.0 * S * m.scale.y, -REF_D - aabb.size.z * m.scale.z * 0.55)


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
		out.append([scene._decos[id], "annex"])
	for sp in [scene._event_animal, scene._stray, scene._drill]:
		out.append([sp, "thing"])
	for sp in scene._pets.values() + scene._tamed.values() + scene._raiders:
		out.append([sp, "thing"])
	return out


func _sync_mirrors() -> void:
	var seen := {}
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
				node = Sprite3D.new()
				(node as Sprite3D).alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				(node as Sprite3D).shaded = true
			_world.add_child(node)
			e = {"node": node, "key": key}
			_mirrors[id] = e
		var node: Node3D = e["node"]
		node.visible = sp.is_visible_in_tree()
		if not node.visible:
			continue
		if node is MeshInstance3D:
			_place_person(node as MeshInstance3D, sp, vox)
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


func _place_person(m: MeshInstance3D, sp: Sprite2D, vox: String) -> void:
	var soak: bool = sp.has_meta("bath") and sp.texture == sp.get_meta("bath")
	var is_person := vox.contains("/chibi/")
	if not is_person:   # 施設の .vox：2D の絵の幅に合わせる
		m.mesh = VoxMesh.load_mesh(vox, S)
		var r0: Rect2 = scene._rect(sp)
		m.scale = Vector3.ONE * (r0.size.x * K / maxf(m.mesh.get_aabb().size.x, 0.01))
		var back: bool = r0.end.y < float(scene._ground) - 10.0
		m.position = Vector3(_x(r0.position.x), 0.0, -(BACK_D if back else REF_D))
		return
	m.mesh = VoxMesh.load_mesh(vox, S, true, BATH_MIN_Z if soak else -1)
	var full := VoxMesh.load_mesh(vox, S, true)
	var tall := float(sp.get_meta("height_px", 54.0))
	m.scale = Vector3.ONE * (tall * K / maxf(full.get_aabb().size.y, 0.01))
	var r: Rect2 = scene._rect(sp)
	var cx := _x(r.position.x + r.size.x / 2.0)
	if soak:
		var spot := _pool_spot()
		m.position = Vector3(cx, spot.x - 0.08, spot.y)
		m.rotation.y = deg_to_rad(-10.0)
		return
	m.position = Vector3(cx, maxf(0.0, _h(r.end.y)), -PATH_D)
	var tex := sp.texture
	if sp.has_meta("side_left") and tex == sp.get_meta("side_left"):
		m.rotation.y = -PI / 2.0
	elif sp.has_meta("side_right") and tex == sp.get_meta("side_right"):
		m.rotation.y = PI / 2.0
	else:
		m.rotation.y = 0.0


func _place_sprite(s3: Sprite3D, sp: Sprite2D, kind: String) -> void:
	s3.texture = sp.texture
	s3.hframes = sp.hframes
	s3.vframes = sp.vframes
	s3.frame = sp.frame
	s3.flip_h = sp.flip_h
	s3.modulate = sp.modulate * sp.self_modulate
	s3.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if sp.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var gs := sp.get_global_transform().get_scale() / scene.get_global_transform().get_scale()
	s3.pixel_size = absf(gs.x) * K
	s3.centered = false
	var r: Rect2 = scene._rect(sp)
	var d := REF_D
	var y := 0.0   # 施設は地面に立てる（2D で奥の段を持ち上げていた分は、奥行きで上がって見える）
	if kind == "person" or kind == "thing":
		d = PATH_D
		y = maxf(0.0, _h(r.end.y))   # 跳ねる・飛ぶ高さはそのまま
	elif kind == "back":
		d = BACK_D
	# 2D の絵の左下を、その奥行きの地面に（centered = false のとき、Sprite3D は左下が原点）
	s3.position = Vector3(_x(r.position.x), y, -d)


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

## 奥行き REF_D の面が、2D の景色と同じ所・同じ大きさに映るように
func _fit_camera() -> void:
	var g := scene.get_global_transform()
	var s := g.get_scale().y
	if s <= 0.0 or size.y <= 0.0:
		return
	_cam.size = size.y * K / s
	var center := get_global_rect().get_center()
	var p := g.affine_inverse() * center
	var x := _x(p.x) + OBL.x * REF_D
	var y := _h(p.y) + OBL.y * REF_D
	_cam.position = Vector3(x, y, 60.0)
