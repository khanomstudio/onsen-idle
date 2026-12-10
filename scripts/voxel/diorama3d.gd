extends Node3D
## 3D の箱庭の試作：.vox をそのまま並べ、斜め上の正射影カメラで見る。今のゲーム（main.tscn）とは別のシーン。
##
## 実行：godot --path . scenes/diorama3d.tscn
## キー：1 昼・2 夕・3 夜・4 時間を流す（1周 60秒）。マウスの左右ドラッグでカメラを回す。ホイールで寄る
## 画面写し：-- --shot=保存先.png [--time=day|evening|night]（2秒後に保存して終わる）

const VOX := "res://art/vox/"
const S := 0.1                    # 1ボクセル＝10cm
## 道の真ん中（ground_autumn.vox の作り方と同じ式）。.vox の y（奥行き）→ x
static func path_x(y: float) -> float:
	return 120.0 + 28.0 * sin(y / 38.0)

## 時間ごとの光：太陽の色・強さ・高さ、空の上と地平の色、まわりの光
const TIMES := {
	"day": {"sun": Color(1.0, 0.96, 0.88), "energy": 0.85, "elev": 50.0, "top": Color8(110, 160, 214), "hor": Color8(214, 228, 236), "amb": 0.38},
	"evening": {"sun": Color(1.0, 0.62, 0.38), "energy": 0.9, "elev": 14.0, "top": Color8(96, 84, 140), "hor": Color8(246, 170, 112), "amb": 0.3},
	"night": {"sun": Color(0.55, 0.65, 1.0), "energy": 0.25, "elev": 40.0, "top": Color8(10, 14, 40), "hor": Color8(40, 50, 92), "amb": 0.18},
}

var _sun: DirectionalLight3D
var _env: Environment
var _sky: ProceduralSkyMaterial
var _cam: Camera3D
var _cam_yaw := -32.0
var _cam_pitch := -30.0
var _walkers: Array = []          # {node, t, speed, dir}
var _cycle := false
var _clock := 0.0
var _cycle_sec := 60.0
var _shot := ""


func _ready() -> void:
	_setup_world()
	_add_vox("ground_autumn.vox", Vector3.ZERO)
	_add_soil(230, 170)
	_add_vox("inn.vox", _at(90, 112, 1))
	for p in [Vector2(20, 50), Vector2(150, 20)]:
		_add_vox("pool.vox", _at(p.x, p.y, 1))
		_add_steam(_at(p.x + 35, p.y + 14, 3))
	# 湯につかる客（湯面まで沈める）
	for b in [["guest_granny", 42, 62], ["guest_toji", 62, 64], ["guest_dad", 174, 32]]:
		var m := _add_chibi(b[0], _at(b[1], b[2], -6), 9)   # 頭と襟だけ
		m.rotation_degrees.y = _cam_yaw + randf_range(-15, 15)   # カメラのほうを向く
	# 道を行き来する人
	var names := ["guest_father", "guest_child", "guest_woman", "guest_traveler", "taro", "guest_mom", "guest_girl", "akane", "guest_tourist"]
	for i in names.size():
		var node := _add_chibi(names[i], Vector3.ZERO)
		_walkers.append({"node": node, "t": 100.0 * i / names.size(), "speed": randf_range(9.0, 14.0), "dir": 1.0 if i % 2 == 0 else -1.0,
			"side": randf_range(-3.0, 3.0), "phase": randf() * TAU})
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		elif a.begins_with("--time="):
			set_time(a.substr(7))
		elif a.begins_with("--cycle="):   # 時間を流す（1周の秒数）
			_cycle = true
			_cycle_sec = float(a.substr(8))
	if _shot != "":
		get_window().size = Vector2i(1600, 620)
		await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot)
		get_tree().quit()


## .vox の座標（ground_autumn.vox の上の位置）→ 3D の位置
func _at(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y) * S


func _add_vox(file: String, pos: Vector3, center := false, min_z := -1) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = VoxMesh.load_mesh(VOX + file, S, center, min_z)
	m.position = pos
	add_child(m)
	return m


func _add_chibi(name_: String, pos: Vector3, min_z := -1) -> MeshInstance3D:
	var m := _add_vox("chibi/" + name_ + ".vox", pos, true, min_z)
	if name_.begins_with("guest_child") or name_.begins_with("guest_girl"):
		m.scale = Vector3.ONE * 0.85
	return m


## 箱庭の土台（地面の下の土の層）
func _add_soil(w: int, d: int) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(w * S, 1.2, d * S)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(110, 78, 54)
	mat.roughness = 1.0
	box.material = mat
	m.mesh = box
	m.position = Vector3(w * S / 2.0, -0.6, -d * S / 2.0)
	add_child(m)


func _add_steam(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(1, 1, 1, 0.3)
	var puff := GradientTexture2D.new()   # ふんわりした丸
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
	p.amount = 24
	p.lifetime = 3.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.2, 0.1, 0.8)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0.05, 0.25, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.6
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var curve := Curve.new()   # 出てすぐふくらみ、消えるときは小さく
	curve.add_point(Vector2(0.0, 0.2))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curve
	p.position = pos
	add_child(p)


func _setup_world() -> void:
	get_viewport().transparent_bg = false   # 常駐の透明ウィンドウの設定を、この試作では切る
	_env = Environment.new()
	_sky = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	add_child(_sun)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 14.0
	_cam.far = 200.0
	add_child(_cam)
	_place_camera()
	set_time("day")


func _place_camera() -> void:
	var target := _at(115, 85, 0)
	var basis := Basis.from_euler(Vector3(deg_to_rad(_cam_pitch), deg_to_rad(_cam_yaw), 0))
	_cam.position = target + basis.z * 60.0
	_cam.look_at(target)


func set_time(t: String) -> void:
	if not TIMES.has(t):
		return
	_apply(TIMES[t])


func _apply(d: Dictionary) -> void:
	_sun.light_color = d["sun"]
	_sun.light_energy = d["energy"]
	_sun.rotation_degrees = Vector3(-float(d["elev"]), -60.0, 0)
	_sky.sky_top_color = d["top"]
	_sky.sky_horizon_color = d["hor"]
	_sky.ground_horizon_color = d["hor"]
	_sky.ground_bottom_color = d["hor"].darkened(0.3)
	var a: float = d["amb"]
	_env.ambient_light_color = d["top"].lerp(Color.WHITE, 0.6)
	_env.ambient_light_energy = a


## 昼 → 夕 → 夜 → 昼 をなめらかにつなぐ
func _blend(k: float) -> Dictionary:
	var keys := ["day", "evening", "night", "day"]
	var f := fposmod(k, 1.0) * 3.0
	var i := int(f)
	var w := f - i
	var a: Dictionary = TIMES[keys[i]]
	var b: Dictionary = TIMES[keys[i + 1]]
	var out := {}
	for key in a:
		out[key] = a[key].lerp(b[key], w) if a[key] is Color else lerpf(a[key], b[key], w)
	return out


func _process(delta: float) -> void:
	if _cycle:
		_clock += delta / _cycle_sec
		_apply(_blend(_clock))
	for w in _walkers:
		w["t"] += delta * w["speed"] * w["dir"]
		if w["t"] > 108.0 or w["t"] < 0.0:      # 宿の前と、手前の端で折り返す
			w["dir"] = -w["dir"]
			w["t"] = clampf(w["t"], 0.0, 108.0)
		var y: float = w["t"]
		var node: Node3D = w["node"]
		var hop := absf(sin(y * 0.9 + w["phase"])) * 0.06
		node.position = _at(path_x(y) + w["side"], y, 1) + Vector3(0, hop, 0)
		var ahead := _at(path_x(y + w["dir"]) + w["side"], y + w["dir"], 1)
		var dir := ahead - _at(path_x(y) + w["side"], y, 1)
		node.rotation.y = atan2(dir.x, dir.z)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_1: _cycle = false; set_time("day")
			KEY_2: _cycle = false; set_time("evening")
			KEY_3: _cycle = false; set_time("night")
			KEY_4: _cycle = not _cycle
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_cam_yaw -= e.relative.x * 0.3
		_cam_pitch = clampf(_cam_pitch - e.relative.y * 0.2, -70.0, -10.0)
		_place_camera()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam.size = maxf(6.0, _cam.size * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam.size = minf(40.0, _cam.size * 1.1)
