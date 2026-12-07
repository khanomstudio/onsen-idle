extends Node2D
## 画面の下に横長の透明ウィンドウを出し、その右側に小さな温泉宿（仮の四角）を置く。
## 宿の部分だけクリックでき、それ以外の透明な部分はクリックが後ろのアプリに抜ける。

const BAR_HEIGHT := 180      # 画面下の帯の高さ（px）
const INN_SIZE := Vector2(660, 160)
const INN_MARGIN := 24       # 画面右端からの余白
const LEFT_WIDTH := 300      # 宿パネル左側（お金・湯船）の幅

var _inn: Panel
var _coin_label: Label
var _rate_label: Label
var _notice_label: Label
var _notice_tween: Tween
var _upgrade_button: Button
var _hire_button: Button
var _baths_row: HBoxContainer
var _staff_title: Label
var _staff_list: VBoxContainer


func _ready() -> void:
	_place_window()
	_build_ui()
	_update_click_area()
	get_window().size_changed.connect(_update_click_area)
	GameState.changed.connect(_refresh)
	GameState.staff_leveled.connect(_on_staff_leveled)
	_refresh()
	_show_offline_notice()


## ウィンドウを、いまの画面の作業領域（タスクバーやDockを除いた範囲）の一番下に置く
func _place_window() -> void:
	var win := get_window()
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	win.size = Vector2i(usable.size.x, BAR_HEIGHT)
	win.position = Vector2i(usable.position.x, usable.end.y - BAR_HEIGHT)


func _inn_position() -> Vector2:
	var w := get_window().size
	return Vector2(w.x - INN_SIZE.x - INN_MARGIN, w.y - INN_SIZE.y - 8)


func _build_ui() -> void:
	_inn = Panel.new()
	_inn.position = _inn_position()
	_inn.size = INN_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.32, 0.22, 0.17, 0.92)   # 木の色（仮）
	style.set_corner_radius_all(10)
	_inn.add_theme_stylebox_override("panel", style)
	add_child(_inn)

	var columns := HBoxContainer.new()
	columns.position = Vector2(16, 10)
	columns.size = INN_SIZE - Vector2(32, 20)
	columns.add_theme_constant_override("separation", 16)
	_inn.add_child(columns)

	# --- 左：お金と湯船 ---
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(LEFT_WIDTH, 0)
	columns.add_child(left)

	_coin_label = Label.new()
	_coin_label.add_theme_font_size_override("font_size", 22)
	left.add_child(_coin_label)

	_rate_label = Label.new()
	left.add_child(_rate_label)

	_baths_row = HBoxContainer.new()
	_baths_row.custom_minimum_size = Vector2(0, 16)
	left.add_child(_baths_row)

	_upgrade_button = Button.new()
	_upgrade_button.pressed.connect(func(): GameState.buy_bath())
	left.add_child(_upgrade_button)

	_hire_button = Button.new()
	_hire_button.pressed.connect(func(): GameState.hire())
	left.add_child(_hire_button)

	# --- 右：従業員 ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)

	var header := HBoxContainer.new()
	right.add_child(header)

	_staff_title = Label.new()
	_staff_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_staff_title)

	var quit_button := Button.new()
	quit_button.text = "×"
	quit_button.tooltip_text = "セーブして終了"
	quit_button.pressed.connect(_on_quit_pressed)
	header.add_child(quit_button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)

	_staff_list = VBoxContainer.new()
	_staff_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_staff_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_staff_list)

	_notice_label = Label.new()
	_notice_label.position = _inn_position() + Vector2(0, -24)
	_notice_label.modulate = Color(1, 1, 1, 0)
	add_child(_notice_label)


## 宿の四角だけをクリックできる範囲にする（ほかは後ろのアプリにクリックが抜ける）
func _update_click_area() -> void:
	if _inn == null:
		return
	_inn.position = _inn_position()
	_notice_label.position = _inn.position + Vector2(0, -24)
	var p := _inn.position
	var s := _inn.size
	DisplayServer.window_set_mouse_passthrough(PackedVector2Array([
		p, p + Vector2(s.x, 0), p + s, p + Vector2(0, s.y),
	]))


func _refresh() -> void:
	_coin_label.text = "%s 円" % _format(GameState.coins)
	_rate_label.text = "毎秒 %.1f 円　・　湯船 %d" % [GameState.rate(), GameState.baths]

	var cost := GameState.bath_cost()
	_upgrade_button.text = "湯船を増やす（%s 円）" % _format(cost)
	_upgrade_button.disabled = GameState.coins < cost

	if GameState.staff.size() >= GameState.max_staff():
		_hire_button.text = "満員（湯船を増やすと雇える）"
		_hire_button.disabled = true
	else:
		_hire_button.text = "従業員を雇う（%s 円）" % _format(GameState.hire_cost())
		_hire_button.disabled = not GameState.can_hire()

	_refresh_baths()
	_refresh_staff()


## 湯船の数だけ小さな青い四角を並べる（あとで絵に差し替える）
func _refresh_baths() -> void:
	var shown := mini(GameState.baths, 20)
	if _baths_row.get_child_count() == shown:
		return
	for c in _baths_row.get_children():
		c.queue_free()
	for _i in shown:
		var tub := ColorRect.new()
		tub.color = Color(0.45, 0.75, 0.9)
		tub.custom_minimum_size = Vector2(12, 12)
		_baths_row.add_child(tub)


func _refresh_staff() -> void:
	var staff: Array = GameState.staff
	_staff_title.text = "従業員 %d / %d" % [staff.size(), GameState.max_staff()]

	# 人数が変わったときだけ行を足し引きし、文字はいつも更新する
	while _staff_list.get_child_count() < staff.size():
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 13)
		_staff_list.add_child(row)
	while _staff_list.get_child_count() > staff.size():
		var last := _staff_list.get_child(_staff_list.get_child_count() - 1)
		_staff_list.remove_child(last)
		last.queue_free()

	for i in staff.size():
		var m: Dictionary = staff[i]
		var progress := int(100.0 * m["xp"] / GameState.xp_to_next(m["level"]))
		var row: Label = _staff_list.get_child(i)
		row.text = "%s　%s・%s　Lv%d（%d%%）" % [m["name"], m["role"], m["trait"], m["level"], progress]


func _on_staff_leveled(member: Dictionary) -> void:
	_show_notice("%s（%s）が Lv%d になりました" % [member["name"], member["role"], member["level"]])


func _show_offline_notice() -> void:
	if GameState.offline_earned < 1.0:
		return
	var text := "留守中に %s 円たまりました" % _format(GameState.offline_earned)
	if GameState.offline_levelups > 0:
		text += "　従業員のレベルが %d 上がりました" % GameState.offline_levelups
	_show_notice(text)


func _show_notice(text: String) -> void:
	_notice_label.text = text
	if _notice_tween:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_property(_notice_label, "modulate:a", 1.0, 0.3)
	_notice_tween.tween_interval(4.0)
	_notice_tween.tween_property(_notice_label, "modulate:a", 0.0, 0.8)


func _on_quit_pressed() -> void:
	GameState.save_game()
	get_tree().quit()


## 1234567 → "1,234,567"
func _format(value: float) -> String:
	var s := str(int(value))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return out
