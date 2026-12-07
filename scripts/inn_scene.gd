extends Node2D
## 宿パネルの左に、宿の建物・湯船・従業員・客・動物を仮のドット絵で並べる。
## 見た目だけの部分なので、クリックは受けない（後ろのアプリに抜ける）。
## main.gd が位置（右下の角）を決めて place() を呼ぶ。

const SCALE := 3.0
const WIDTH := 620.0          # この景色の横幅（拡大後のpx）
const MAX_TUBS := 5
const MAX_STAFF_SHOWN := 6
const MAX_GUESTS := 10         # 一度に景色に出る客の上限（湯船の数で増える）
const ART := "res://art/placeholder/"
const PERSON_FRAMES := 3      # 従業員の絵のコマ：0 = 正面、1・2 = 横向きで歩く
const GUEST_FRAMES := 4       # 客の絵のコマ：従業員と同じ3つ ＋ 3 = 湯につかる（肩から上）
const SOAK_FRAME := 3

const GUEST_TEX := ["guest_yukata", "guest_yukata2", "guest_yukata3", "guest_yukata4", "guest_yukata5", "guest_elder"]
const GUEST_LINES := ["いい湯〜", "ふぅ〜", "極楽", "♪", "♨", "また来よう", "あったまる", "最高！", "ぽかぽか"]
const NUDGE_LINES := ["そろそろ一息どうですか", "お茶でもいかがですか", "肩、こってませんか", "少し休みましょう"]
const STAFF_LINES := ["いらっしゃいませ", "お湯加減どうですか", "♪", "よいしょ", "ごゆっくり"]

var _ground := 0.0            # 地面の y
var _left := 0.0              # 景色の左端の x
var _inn: Sprite2D
var _tubs: Array[Sprite2D] = []
var _steams: Array[Sprite2D] = []
var _staff_sprites: Array[Sprite2D] = []
var _guests: Array[Sprite2D] = []
var _event_animal: Sprite2D
var _drill: Sprite2D
var _tamed: Dictionary = {}   # 動物id → Sprite2D
var _guest_timer := 3.0
var _steam_timer := 0.0
var _coin_timer := 0.0
const COIN_EVERY := 2.5       # 湯船の上に「+○円」を出す間隔（秒）
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_inn = _sprite("inn")
	add_child(_inn)
	_drill = _sprite("drill")
	_drill.visible = false
	add_child(_drill)
	GameState.changed.connect(_sync)
	Events.started.connect(func(_ev): _sync_event())
	Events.ended.connect(func(_ev, _r): _sync_event(); _sync_tamed())
	Events.rewarded.connect(_on_rewarded)
	GameState.staff_leveled.connect(_on_staff_leveled)
	Rhythm.nudged.connect(func(_m): _staff_say(NUDGE_LINES[_rng.randi_range(0, NUDGE_LINES.size() - 1)]))
	Rhythm.break_ended.connect(_on_break_ended)


## 景色の右下の角（ウィンドウ内の座標）を受け取って並べ直す
func place(bottom_right: Vector2) -> void:
	_ground = bottom_right.y
	_left = bottom_right.x - WIDTH
	_inn.position = Vector2(_left, _ground) + Vector2(0, -_inn.texture.get_height() * SCALE)
	_drill.position = Vector2(_left + WIDTH - 16 * SCALE, _ground - _drill.texture.get_height() * SCALE)
	for i in _tubs.size():
		_tubs[i].position = _tub_pos(i)
		_steams[i].position = _tub_pos(i) + Vector2(20, -30)
	_sync()
	_sync_tamed()
	_sync_event()


func _process(delta: float) -> void:
	# 湯気をゆらす
	_steam_timer += delta
	if _steam_timer >= 0.35:
		_steam_timer = 0.0
		for s in _steams:
			s.frame = (s.frame + 1) % 3

	# 湯船の上に、稼いだお金をふわっと出す
	_coin_timer += delta
	if _coin_timer >= COIN_EVERY and not _tubs.is_empty():
		_coin_timer = 0.0
		var tub: Sprite2D = _tubs[_rng.randi_range(0, _tubs.size() - 1)]
		_float_text("+%s円" % _short(GameState.rate() * COIN_EVERY), tub.position + Vector2(6, -44), Color(1.0, 0.86, 0.35), 14)

	# 客をどんどん入口から送り出す（湯船が多いほど、宿の★が高いほどにぎやか）
	_guest_timer -= delta
	if _guest_timer <= 0.0:
		_guest_timer = _rng.randf_range(1.5, 4.0) / (1.0 + 0.15 * (GameState.stars() - 1))
		if _guests.size() < _max_guests() and not _tubs.is_empty():
			if _rng.randf() < 0.3:   # 2〜3人連れ
				var tex: String = GUEST_TEX[_rng.randi_range(0, GUEST_TEX.size() - 1)]
				for i in _rng.randi_range(2, 3):
					_spawn_guest(tex if i == 0 else "", 0.5 * i)
			else:
				_spawn_guest()

	# 事件中の動物はぴょこぴょこ動かす
	if _drill.visible and GameState.drilling:
		_drill.offset.y = sin(Time.get_ticks_msec() / 90.0) * 0.6

	if _event_animal:
		_event_animal.offset.y = -absf(sin(Time.get_ticks_msec() / 150.0)) * 2.0


## 景色が描かれる範囲の外形（左下から時計回りに、景色の右端まで）。
## Windows では「クリックできる範囲」の外は描かれないので、main.gd がこれを範囲に含める。
func outline_points() -> PackedVector2Array:
	var bottom := _ground + 8
	var inn_w := _inn.texture.get_width() * SCALE
	var inn_h := _inn.texture.get_height() * SCALE + 4
	var strip := 96.0                                   # 人・湯船・湯気・浮かぶ文字が収まる高さ
	var drill_w := _drill.texture.get_width() * SCALE
	var drill_h := _drill.texture.get_height() * SCALE + 4
	var right := _left + WIDTH
	return PackedVector2Array([
		Vector2(_left, bottom),
		Vector2(_left, _ground - inn_h),
		Vector2(_left + inn_w, _ground - inn_h),
		Vector2(_left + inn_w, _ground - strip),
		Vector2(right - drill_w, _ground - strip),
		Vector2(right - drill_w, _ground - drill_h),
		Vector2(right, _ground - drill_h),
	])


# ---------------------------------------------------------------- 同期

func _sync() -> void:
	_sync_tubs()
	_sync_staff()
	_sync_equipment()
	_drill.visible = GameState.drilling or not GameState.springs.is_empty()


func _sync_tubs() -> void:
	var want := mini(GameState.baths, MAX_TUBS)
	# 代を譲ると湯船が減る
	while _tubs.size() > want:
		_tubs.pop_back().queue_free()
		_steams.pop_back().queue_free()
	while _tubs.size() < want:
		var i := _tubs.size()
		var tub := _sprite("tub")
		tub.position = _tub_pos(i)
		add_child(tub)
		_tubs.append(tub)
		var steam := _sprite("steam", 3)
		steam.frame = i % 3
		steam.position = _tub_pos(i) + Vector2(20, -30)
		add_child(steam)
		_steams.append(steam)


func _sync_staff() -> void:
	var staff: Array = GameState.staff
	var want := mini(staff.size(), MAX_STAFF_SHOWN)
	# 代を譲ると従業員がいなくなる
	while _staff_sprites.size() > want:
		var gone: Sprite2D = _staff_sprites.pop_back()
		var tw = gone.get_meta("tween", null)
		if tw is Tween:
			tw.kill()
		gone.queue_free()
	# 役割が変わった人は、服を替えた絵に描き直す
	for i in mini(_staff_sprites.size(), staff.size()):
		var old := _staff_sprites[i]
		var look := "%s/%s" % [staff[i]["name"], staff[i]["role"]]
		if old.get_meta("look", look) == look:
			old.set_meta("look", look)
			continue
		var sp := _staff_sprite(staff[i])
		sp.set_meta("look", look)
		sp.position = old.position
		add_child(sp)
		_staff_sprites[i] = sp
		var old_tw = old.get_meta("tween", null)
		if old_tw is Tween:
			old_tw.kill()
		old.queue_free()
		_wander(sp)
	while _staff_sprites.size() < want:
		var m: Dictionary = staff[_staff_sprites.size()]
		var sp := _staff_sprite(m)
		sp.position = Vector2(_area_x(_rng.randf()), _ground - sp.texture.get_height() * SCALE)
		add_child(sp)
		_staff_sprites.append(sp)
		_wander(sp)


## 装備が変わった従業員の絵を付け替える（遠征に出ている人は見えなくする）
func _sync_equipment() -> void:
	for i in _staff_sprites.size():
		var sp := _staff_sprites[i]
		sp.visible = not GameState.is_away(GameState.staff[i])
		var item: String = GameState.staff[i].get("item", "")
		if sp.get_meta("item", "") == item:
			continue
		sp.set_meta("item", item)
		var equip: Sprite2D = sp.get_node_or_null("Equip")
		if equip == null:
			equip = Sprite2D.new()
			equip.name = "Equip"
			equip.centered = false
			sp.add_child(equip)
		equip.texture = load(ART + "equip_" + item.get_slice("|", 0) + ".png") if item != "" else null
		equip.hframes = PERSON_FRAMES
		equip.flip_h = sp.flip_h
		_pose(sp, sp.frame)


func _sync_event() -> void:
	if _event_animal:
		_event_animal.queue_free()
		_event_animal = null
	var def := Events.current()
	if def.is_empty():
		return
	var id: String = Events.active["id"]
	if id == "group":
		_spawn_group()
		return
	var tex := ""
	if def["kind"] == "animal":
		tex = id
	elif id == "painter":
		tex = "guest_painter"
	elif id == "regular":
		tex = "guest_regular"
	elif def.has("pic"):
		tex = "guest_" + str(def["pic"])   # 名物客・元従業員
	if tex == "":
		return
	_event_animal = _sprite(tex, GUEST_FRAMES if tex.begins_with("guest_") else 1)
	_pop_in(_event_animal)
	var h := _event_animal.texture.get_height() * SCALE
	if id == "monkey" and not _tubs.is_empty():
		_event_animal.position = _tubs[0].position + Vector2(18, -h + 12)   # 湯船につかるサル
	else:
		_event_animal.position = Vector2(_area_x(0.6), _ground - h)
	add_child(_event_animal)


func _sync_tamed() -> void:
	for id in ["monkey", "boar", "tanuki"]:
		if Events.is_tamed(id) and not _tamed.has(id):
			var sp := _sprite(id)
			var h := sp.texture.get_height() * SCALE
			if id == "monkey" and not _tubs.is_empty():
				sp.position = _tubs[mini(1, _tubs.size() - 1)].position + Vector2(26, -h + 12)
			else:
				sp.position = Vector2(_left + 4 + 40 * _tamed.size(), _ground - h)
			add_child(sp)
			_tamed[id] = sp


# ---------------------------------------------------------------- 動き

func _max_guests() -> int:
	return mini(MAX_GUESTS, 3 + GameState.baths / 2 + GameState.stars())


## 従業員を湯船のあたりで行ったり来たりさせる。立ち止まると正面を向き、ときどきひと言
func _wander(sp: Sprite2D) -> void:
	if not is_instance_valid(sp):
		return
	var target := _area_x(_rng.randf())
	var tw := create_tween()
	sp.set_meta("tween", tw)   # 描き直すときに止める
	_walk(tw, sp, sp.position.x, target, 40.0)
	tw.tween_callback(func():
		if _rng.randf() < 0.25:
			_say(sp, STAFF_LINES[_rng.randi_range(0, STAFF_LINES.size() - 1)]))
	tw.tween_interval(_rng.randf_range(1.5, 4.0))
	tw.tween_callback(func(): _wander(sp))


## 入口から出てくる客。湯船につかる客と、ぶらぶら歩いて景色を眺める客がいる
func _spawn_guest(tex := "", delay := 0.0) -> void:
	if tex == "":
		tex = GUEST_TEX[_rng.randi_range(0, GUEST_TEX.size() - 1)]
	var sp := _sprite(tex, GUEST_FRAMES)
	sp.visible = delay <= 0.0
	var door := _inn.position.x + 28 * SCALE - 15
	var y := _ground - sp.texture.get_height() * SCALE
	sp.position = Vector2(door + _rng.randf_range(-6, 6), y)
	add_child(sp)
	_guests.append(sp)
	var speed := _rng.randf_range(40.0, 60.0)
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.tween_callback(func(): sp.visible = true)
	if _rng.randf() < 0.65:
		# 湯船につかる：湯船の後ろに沈んで、肩から上だけ見える
		var tub: Sprite2D = _tubs[_rng.randi_range(0, _tubs.size() - 1)]
		var spot := tub.position.x + _rng.randf_range(4.0, 40.0)
		_walk(tw, sp, sp.position.x, spot, speed)
		tw.tween_callback(func(): sp.z_index = -1; _pose(sp, SOAK_FRAME))
		tw.tween_property(sp, "position:y", y + 3 * SCALE, 0.4).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): _say(sp, GUEST_LINES[_rng.randi_range(0, GUEST_LINES.size() - 1)]))
		tw.tween_interval(_rng.randf_range(5.0, 10.0))
		tw.tween_property(sp, "position:y", y, 0.4).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): sp.z_index = 0; _pose(sp, 0))
		_walk(tw, sp, spot, door, speed)
	else:
		# ぶらぶら：2か所くらい寄り道して、立ち止まって眺める
		var x := sp.position.x
		for _i in _rng.randi_range(1, 2):
			var stop := _area_x(_rng.randf())
			_walk(tw, sp, x, stop, speed * 0.8)
			if _rng.randf() < 0.5:
				tw.tween_callback(func(): _say(sp, GUEST_LINES[_rng.randi_range(0, GUEST_LINES.size() - 1)]))
			tw.tween_interval(_rng.randf_range(1.0, 3.0))
			x = stop
		_walk(tw, sp, x, door, speed)
	tw.tween_callback(_remove_guest.bind(sp))


## from から to まで横向きで歩き、着いたら正面を向く（tween に足す）
func _walk(tw: Tween, sp: Sprite2D, from: float, to: float, speed: float) -> void:
	tw.tween_callback(func(): _set_flip(sp, to < from))
	tw.tween_method(func(x): _step(sp, x), from, to, maxf(0.1, absf(to - from) / speed))
	tw.tween_callback(func(): _pose(sp, 0))


func _on_break_ended(_minutes: int, totonoi_min: int) -> void:
	if totonoi_min > 0:
		_staff_say("おかえりなさい、ととのいましたね")


## 従業員のだれか1人がしゃべる（いなければ宿の入口から）
func _staff_say(text: String) -> void:
	var pos := Vector2(_inn.position.x + 60, _ground - 70)
	if not _staff_sprites.is_empty():
		var sp := _staff_sprites[_rng.randi_range(0, _staff_sprites.size() - 1)]
		pos = sp.position + Vector2(-20, -24)
	_float_text(text, pos, Color(1.0, 0.92, 0.7), 15, 4.0)


## 頭の上に、ひと言の吹き出し
func _say(sp: Sprite2D, text: String) -> void:
	if not is_instance_valid(sp):
		return
	_float_text(text, sp.position + Vector2(-8, -22), Color(1, 1, 1), 12)


## 団体客：旗を持った添乗員のあとに、浴衣の客がぞろぞろ続く
func _spawn_group() -> void:
	if _tubs.is_empty():
		return
	_spawn_guest("guest_guide")
	for i in 5:
		_spawn_guest("", 0.6 * (i + 1))


func _remove_guest(sp: Sprite2D) -> void:
	_guests.erase(sp)
	sp.queue_free()


## 歩く1コマ：位置を動かし、横向きの足のコマを交互に切り替える
func _step(sp: Sprite2D, x: float) -> void:
	if not is_instance_valid(sp):
		return
	sp.position.x = x
	_pose(sp, 1 + posmod(int(x / 8.0), 2))


## 体のコマを決め、重ねた絵（頭・帽子は 0 = 正面 / 1 = 横、装備は体と同じ）も合わせる
func _pose(sp: Sprite2D, frame: int) -> void:
	if not is_instance_valid(sp):
		return
	sp.frame = frame
	for c in sp.get_children():
		if c is Sprite2D and c.texture != null:
			c.frame = mini(frame, c.hframes - 1) if c.name == "Equip" else (0 if frame == 0 else 1)


# ---------------------------------------------------------------- 演出

## ふわっと浮かんで消える文字
func _float_text(text: String, pos: Vector2, color: Color, size: int, life := 1.4) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.08))
	label.add_theme_constant_override("outline_size", 5)
	label.position = pos
	label.z_index = 10
	add_child(label)
	var tw := create_tween().set_parallel()
	tw.tween_property(label, "position:y", pos.y - 16, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(label, "modulate:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(label.queue_free)


## ぽんっと出てくる（大きさ0から少し行き過ぎて戻る）
func _pop_in(sp: Node2D) -> void:
	var full := sp.scale
	sp.scale = Vector2.ZERO
	create_tween().tween_property(sp, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_rewarded(amount: float) -> void:
	_float_text("+%s円" % _short(amount), Vector2(_area_x(0.45), _ground - 80), Color(1.0, 0.8, 0.25), 20)


## レベルが上がった従業員がぴょんと跳ねて「Lv UP!」
func _on_staff_leveled(member: Dictionary) -> void:
	var i := GameState.staff.find(member)
	if i < 0 or i >= _staff_sprites.size():
		return
	var sp := _staff_sprites[i]
	var y := sp.offset.y
	var tw := create_tween()
	tw.tween_property(sp, "offset:y", y - 4.0, 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "offset:y", y, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	_float_text("Lv UP!", sp.position + Vector2(-6, -22), Color(0.55, 0.95, 1.0), 14)


## 大きな数を短く（12,345 → 1.2万）
func _short(v: float) -> String:
	if v >= 100000000.0:
		return "%.1f億" % (v / 100000000.0)
	if v >= 10000.0:
		return "%.1f万" % (v / 10000.0)
	if v >= 10.0:
		return str(int(v))
	return "%.1f" % v


# ---------------------------------------------------------------- 道具

## 従業員の絵：役割の体の上に、その人の頭と、役割の帽子を重ねる
func _staff_sprite(member: Dictionary) -> Sprite2D:
	var art: Array = GameState.role_art(member["role"])
	var body := _sprite("body_" + art[0], PERSON_FRAMES)
	var head := Sprite2D.new()
	head.texture = load(ART + "head_" + GameState.NAME_ART.get(member["name"], "taro") + ".png")
	head.hframes = 2
	head.centered = false
	body.add_child(head)
	if art[1] != "":
		var hat := Sprite2D.new()
		hat.texture = load(ART + "hat_" + art[1] + ".png")
		hat.hframes = 2
		hat.centered = false
		body.add_child(hat)
	return body


## 左右の向き。重ねた絵（頭・帽子・装備）も一緒に向きを変える
func _set_flip(sp: Sprite2D, flip: bool) -> void:
	if not is_instance_valid(sp):
		return
	sp.flip_h = flip
	for c in sp.get_children():
		if c is Sprite2D:
			c.flip_h = flip


func _sprite(tex_name: String, hframes := 1) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(ART + tex_name + ".png")
	sp.hframes = hframes
	sp.centered = false
	sp.scale = Vector2(SCALE, SCALE)
	return sp


func _tub_pos(i: int) -> Vector2:
	var x0 := _left + 56 * SCALE + 16
	return Vector2(x0 + i * (22 * SCALE + 8), _ground - 8 * SCALE)


## 湯船が並ぶあたりの横位置（0〜1 → x）
func _area_x(t: float) -> float:
	var x0 := _left + 56 * SCALE + 8
	var x1 := _left + WIDTH - 40
	return lerpf(x0, x1, t)
