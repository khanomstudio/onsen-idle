extends Node2D
## 画面の下に横長の透明ウィンドウを出し、その右側に小さな温泉宿（仮の四角）を置く。
## 宿の部分だけクリックでき、それ以外の透明な部分はクリックが後ろのアプリに抜ける。

const BAR_HEIGHT := 310      # 画面下の帯の高さ（px）
const INN_SIZE := Vector2(660, 196)
const INN_MARGIN := 24       # 画面右端からの余白
const LEFT_WIDTH := 300      # 宿パネル左側（お金・湯船）の幅
const EVENT_HEIGHT := 64     # 宿の上に出るイベント帯の高さ（左にイベントの絵）
const EVENT_GAP := 8

var _inn: Panel
var _coin_label: Label
var _rate_label: Label
var _notice_label: Label
var _notice_tween: Tween
var _notice_on := false
var _upgrade_button: Button
var _hire_button: Button
var _drill_label: Label
var _drill_button: Button
var _baths_row: HBoxContainer
var _staff_title: Label
var _staff_list: VBoxContainer
var _scene: Node2D
var _skill_button: Button
var _skill_panel: Panel
var _skill_header: Label
var _skill_hover := ""             # マウスを乗せているスキルの説明
var _skill_buttons: Dictionary = {}   # スキルid → Button
var _rating_button: Button
var _rating_panel: Panel
var _rating_header: Label
var _rating_rows: Dictionary = {}     # "inn" / "onsen" / "food" → {bar, label, button}
var _equip_panel: Panel
var _staff_skill_panel: Panel
var _staff_skill_header: Label
var _staff_skill_cols: HBoxContainer
var _staff_skill_target := -1          # スキル画面を開いている従業員の番号
var _staff_skill_hover := ""
var _staff_skill_buttons: Dictionary = {}   # スキルid → Button
var _equip_header: Label
var _equip_list: VBoxContainer
var _equip_target := -1                # 装備させる従業員の番号
var _equip_portrait: TextureRect
var _staff_skill_portrait: TextureRect
var _event_panel: Panel
var _event_label: Label
var _event_picture: TextureRect
var _welcome_button: Button
var _chase_button: Button
var _feed_button: Button


func _ready() -> void:
	_place_window()
	_build_ui()
	_update_click_area()
	get_window().size_changed.connect(_update_click_area)
	GameState.changed.connect(_refresh)
	GameState.staff_leveled.connect(_on_staff_leveled)
	GameState.item_found.connect(func(it): _show_notice("%sを手に入れた！（%s）従業員の「装備」から付けられます" % [it["name"], it["desc"]]))
	GameState.reputation_up.connect(func(_n): _show_notice("評判が上がった！ 評判ポイント +1（「宿スキル」から使えます）"))
	GameState.spring_found.connect(func(sp): _show_notice("%sを掘り当てました！ 収入が×%.2fになります" % [sp["name"], sp["mult"]]))
	Events.started.connect(func(_ev): _refresh(); _update_click_area())
	Events.ended.connect(_on_event_ended)
	Events.rewarded.connect(func(_a): _pulse_coins())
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
	_scene = preload("res://scripts/inn_scene.gd").new()
	add_child(_scene)

	_inn = Panel.new()
	_inn.position = _inn_position()
	_inn.size = INN_SIZE
	var style := _panel_style(Color(0.32, 0.22, 0.17, 0.92))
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

	var drill_row := HBoxContainer.new()
	left.add_child(drill_row)
	_drill_label = Label.new()
	_drill_label.add_theme_font_size_override("font_size", 13)
	_drill_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drill_row.add_child(_drill_label)
	_drill_button = Button.new()
	_drill_button.pressed.connect(func(): GameState.start_drill())
	drill_row.add_child(_drill_button)

	# --- 右：従業員 ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)

	var header := HBoxContainer.new()
	right.add_child(header)

	_staff_title = Label.new()
	_staff_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_staff_title)

	_rating_button = Button.new()
	_rating_button.pressed.connect(func(): _open_overlay(_rating_panel, not _rating_panel.visible))
	header.add_child(_rating_button)

	_skill_button = Button.new()
	_skill_button.pressed.connect(func(): _set_skills_open(not _skill_panel.visible))
	header.add_child(_skill_button)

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

	_build_event_bar()
	_build_skill_panel()
	_build_equip_panel()
	_build_staff_skill_panel()
	_build_rating_panel()
	var theme := _make_theme()
	for c in [_inn, _skill_panel, _equip_panel, _staff_skill_panel, _rating_panel, _event_panel]:
		c.theme = theme

	_notice_label = Label.new()
	_notice_label.size = Vector2(INN_SIZE.x, 24)
	_notice_label.clip_text = true
	_notice_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_notice_label.modulate = Color(1, 1, 1, 0)
	add_child(_notice_label)


## スキルツリーの画面（宿パネルの上に重ねて出す）
func _build_skill_panel() -> void:
	_skill_panel = Panel.new()
	_skill_panel.size = INN_SIZE
	var style := _panel_style(Color(0.22, 0.18, 0.15, 0.97))
	_skill_panel.add_theme_stylebox_override("panel", style)
	_skill_panel.visible = false
	add_child(_skill_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(12, 8)
	box.size = INN_SIZE - Vector2(24, 16)
	box.add_theme_constant_override("separation", 2)
	_skill_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_skill_header = Label.new()
	_skill_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_skill_header)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _set_skills_open(false))
	header.add_child(back)


	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 6)
	box.add_child(cols)
	for branch in GameState.Skills.BRANCHES:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		cols.add_child(col)
		var title := Label.new()
		title.text = branch
		title.custom_minimum_size = Vector2(0, 18)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 13)
		col.add_child(title)
		for def in GameState.Skills.in_branch(branch):
			var b := Button.new()
			b.add_theme_font_size_override("font_size", 12)
			b.custom_minimum_size = Vector2(0, 20)
			b.tooltip_text = def["desc"]
			var id: String = def["id"]
			b.pressed.connect(func(): GameState.learn(id))
			b.mouse_entered.connect(func(): _skill_hover = "%s：%s（%dポイント）" % [def["name"], def["desc"], def["cost"]]; _refresh_skills())
			b.mouse_exited.connect(func(): _skill_hover = ""; _refresh_skills())
			col.add_child(b)
			_skill_buttons[id] = b


## 装備の画面（宿パネルの上に重ねて出す）
func _build_equip_panel() -> void:
	_equip_panel = Panel.new()
	_equip_panel.size = INN_SIZE
	var style := _panel_style(Color(0.2, 0.2, 0.17, 0.97))
	_equip_panel.add_theme_stylebox_override("panel", style)
	_equip_panel.visible = false
	add_child(_equip_panel)

	_equip_portrait = _make_portrait_frame(_equip_panel)
	var box := VBoxContainer.new()
	box.position = Vector2(164, 8)
	box.size = INN_SIZE - Vector2(176, 16)
	_equip_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_equip_header = Label.new()
	_equip_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_equip_header)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_equip(-1))
	header.add_child(back)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_equip_list = VBoxContainer.new()
	_equip_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_equip_list)


## index 番目の従業員の装備画面を開く（-1 で閉じる）
func _open_equip(index: int) -> void:
	_equip_target = index
	_rebuild_equip_list()
	_open_overlay(_equip_panel, index >= 0)


func _rebuild_equip_list() -> void:
	for c in _equip_list.get_children():
		c.queue_free()
	if _equip_target < 0 or _equip_target >= GameState.staff.size():
		return
	var m: Dictionary = GameState.staff[_equip_target]
	_equip_portrait.texture = load(_portrait_path(m))
	var current: String = m.get("item", "")
	var now_name := "なし"
	if current != "":
		now_name = "%s（%s）" % [GameState.Items.get_def(current)["name"], GameState.Items.get_def(current)["desc"]]
	_equip_header.text = "%s（%s）の装備：%s" % [m["name"], m["role"], now_name]
	if current != "":
		_add_equip_button("外す", "")
	if GameState.items.is_empty():
		var empty := Label.new()
		empty.text = "持ち物はありません。おもてなし・動物の追い払い・源泉の掘り当てで手に入ります。"
		empty.add_theme_font_size_override("font_size", 13)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_equip_list.add_child(empty)
		return
	for d in GameState.Items.LIST:
		var n := int(GameState.items.get(d["id"], 0))
		if n > 0:
			_add_equip_button("%s ×%d　%s" % [d["name"], n, d["desc"]], d["id"])


func _add_equip_button(text: String, id: String) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(_on_equip_pressed.bind(id))
	_equip_list.add_child(b)


func _on_equip_pressed(id: String) -> void:
	GameState.equip(_equip_target, id)
	_rebuild_equip_list()


## 従業員ひとりのスキル画面（宿のスキルとは別）
func _build_staff_skill_panel() -> void:
	_staff_skill_panel = Panel.new()
	_staff_skill_panel.size = INN_SIZE
	var style := _panel_style(Color(0.16, 0.19, 0.25, 0.97))
	_staff_skill_panel.add_theme_stylebox_override("panel", style)
	_staff_skill_panel.visible = false
	add_child(_staff_skill_panel)

	_staff_skill_portrait = _make_portrait_frame(_staff_skill_panel)
	var box := VBoxContainer.new()
	box.position = Vector2(164, 8)
	box.size = INN_SIZE - Vector2(176, 16)
	box.add_theme_constant_override("separation", 4)
	_staff_skill_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_staff_skill_header = Label.new()
	_staff_skill_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_staff_skill_header.clip_text = true
	_staff_skill_header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(_staff_skill_header)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_staff_skills(-1))
	header.add_child(back)

	_staff_skill_cols = HBoxContainer.new()
	_staff_skill_cols.add_theme_constant_override("separation", 12)
	box.add_child(_staff_skill_cols)

	var hint := Label.new()
	hint.text = "技ポイントはレベルが1つ上がるごとに1つ。ほかの従業員には使えません"
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.7)
	box.add_child(hint)


## index 番目の従業員のスキル画面を開く（-1 で閉じる）
func _open_staff_skills(index: int) -> void:
	_staff_skill_target = index
	_staff_skill_hover = ""
	for c in _staff_skill_cols.get_children():
		c.queue_free()
	_staff_skill_buttons.clear()
	if index >= 0 and index < GameState.staff.size():
		_staff_skill_portrait.texture = load(_portrait_path(GameState.staff[index]))
		var role: String = GameState.staff[index]["role"]
		for branch in GameState.StaffSkills.branches(role):
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.add_theme_constant_override("separation", 3)
			_staff_skill_cols.add_child(col)
			var title := Label.new()
			title.text = branch
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title.add_theme_font_size_override("font_size", 13)
			col.add_child(title)
			for def in GameState.StaffSkills.in_branch(role, branch):
				var b := Button.new()
				b.add_theme_font_size_override("font_size", 12)
				b.custom_minimum_size = Vector2(0, 24)
				b.tooltip_text = def["desc"]
				var id: String = def["id"]
				b.pressed.connect(func(): GameState.staff_learn(_staff_skill_target, id))
				b.mouse_entered.connect(func(): _staff_skill_hover = "%s：%s（%dポイント）" % [def["name"], def["desc"], def["cost"]]; _refresh_staff_skills())
				b.mouse_exited.connect(func(): _staff_skill_hover = ""; _refresh_staff_skills())
				col.add_child(b)
				_staff_skill_buttons[id] = b
	_open_overlay(_staff_skill_panel, index >= 0)


func _refresh_staff_skills() -> void:
	_staff_skill_panel.position = _inn.position
	if not _staff_skill_panel.visible or _staff_skill_target >= GameState.staff.size():
		return
	var m: Dictionary = GameState.staff[_staff_skill_target]
	if _staff_skill_hover != "":
		_staff_skill_header.text = _staff_skill_hover
	else:
		_staff_skill_header.text = "%s（%s・Lv%d）のスキル　技ポイント 残り %d" % [m["name"], m["role"], m["level"], GameState.StaffSkills.points_free(m)]
	for id in _staff_skill_buttons:
		var def := GameState.StaffSkills.get_def(id)
		var b: Button = _staff_skill_buttons[id]
		if m["skills"].has(id):
			b.text = "✓ %s　%s" % [def["name"], def["desc"]]
			b.disabled = true
		else:
			b.text = "%s（%d）　%s" % [def["name"], def["cost"], def["desc"]]
			b.disabled = not GameState.staff_can_learn(_staff_skill_target, id)


func _set_skills_open(open: bool) -> void:
	_open_overlay(_skill_panel, open)


## 宿パネルの上に重ねる画面（スキル・装備・評価）を1つだけ開く。open=false で閉じる
func _open_overlay(panel: Panel, open: bool) -> void:
	for p in [_skill_panel, _equip_panel, _rating_panel, _staff_skill_panel]:
		p.visible = open and p == panel
	_inn.visible = not open
	_refresh()


## 宿・温泉・料理の評価の画面
func _build_rating_panel() -> void:
	_rating_panel = Panel.new()
	_rating_panel.size = INN_SIZE
	var style := _panel_style(Color(0.17, 0.21, 0.2, 0.97))
	_rating_panel.add_theme_stylebox_override("panel", style)
	_rating_panel.visible = false
	add_child(_rating_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(12, 8)
	box.size = INN_SIZE - Vector2(24, 16)
	box.add_theme_constant_override("separation", 6)
	_rating_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_rating_header = Label.new()
	_rating_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_rating_header)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_rating_panel, false))
	header.add_child(back)

	for key in ["inn", "onsen", "food"]:
		var row := HBoxContainer.new()
		box.add_child(row)
		var name_label := Label.new()
		name_label.text = {"inn": "宿", "onsen": "温泉", "food": "料理"}[key]
		name_label.custom_minimum_size = Vector2(44, 0)
		row.add_child(name_label)
		var bar := ProgressBar.new()
		bar.max_value = 150
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(150, 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 12)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(label)
		var button := Button.new()
		button.add_theme_font_size_override("font_size", 12)
		if key == "inn":
			button.pressed.connect(func(): GameState.upgrade_inn())
		elif key == "food":
			button.pressed.connect(func(): GameState.upgrade_kitchen())
		else:
			button.visible = false
		row.add_child(button)
		_rating_rows[key] = {"bar": bar, "label": label, "button": button}

	var hint := Label.new()
	hint.text = "3つの合計で★が決まり、★1つごとに収入 +5%"
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.7)
	box.add_child(hint)


func _star_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(5 - n)


func _refresh_rating() -> void:
	var st := GameState.stars()
	_rating_button.text = "★%d" % st
	_rating_panel.position = _inn.position
	if not _rating_panel.visible:
		return
	var total := GameState.param_inn() + GameState.param_onsen() + GameState.param_food()
	var next_text := ""
	if st < 5:
		next_text = "　・　次の★まで あと %d" % (GameState.STAR_STEPS[st - 1] - total)
	_rating_header.text = "宿の評価 %s（合計 %d）%s" % [_star_text(st), total, next_text]
	var rows := {
		"inn": [GameState.param_inn(), "客がよく来る（イベント間隔 ×%.2f）" % GameState.inn_gap_multiplier(), "改装する（%s 円）" % _format(GameState.inn_upgrade_cost()), GameState.inn_upgrade_cost()],
		"onsen": [GameState.param_onsen(), "収入 ×%.2f（湯船・源泉・湯番で上がる）" % GameState.onsen_multiplier(), "", 0],
		"food": [GameState.param_food(), "客の報酬 ×%.2f（台所・料理人で上がる）" % GameState.food_multiplier(), "台所を広げる（%s 円）" % _format(GameState.kitchen_upgrade_cost()), GameState.kitchen_upgrade_cost()],
	}
	for key in rows:
		var r: Dictionary = _rating_rows[key]
		var v: Array = rows[key]
		r["bar"].value = v[0]
		r["label"].text = "%d　%s" % [v[0], v[1]]
		if v[2] != "":
			r["button"].text = v[2]
			r["button"].disabled = GameState.coins < v[3]


func _refresh_skills() -> void:
	var free_pts := GameState.reputation_free()
	_skill_button.text = "宿スキル（%d）" % free_pts if free_pts > 0 else "宿スキル"
	_skill_panel.position = _inn.position
	_equip_panel.position = _inn.position
	_rating_panel.position = _inn.position
	if not _skill_panel.visible:
		return
	var next_at := GameState.Skills.next_reputation_at(GameState.total_earned)
	if _skill_hover != "":
		_skill_header.text = _skill_hover
	else:
		_skill_header.text = "宿のスキル　評判ポイント 残り %d　・　次の1ポイントまで あと %s 円" % [free_pts, _format(next_at - GameState.total_earned)]
	for id in _skill_buttons:
		var def := GameState.Skills.get_def(id)
		var b: Button = _skill_buttons[id]
		if GameState.has_skill(id):
			b.text = "✓ %s" % def["name"]
			b.disabled = true
		else:
			b.text = "%s（%d）" % [def["name"], def["cost"]]
			b.disabled = not GameState.can_learn(id)


## 宿の上に出るイベントの帯（イベントがないときは隠す）
func _build_event_bar() -> void:
	_event_panel = Panel.new()
	_event_panel.size = Vector2(INN_SIZE.x, EVENT_HEIGHT)
	var style := _panel_style(Color(0.18, 0.2, 0.26, 0.92))
	_event_panel.add_theme_stylebox_override("panel", style)
	_event_panel.visible = false
	add_child(_event_panel)

	var row := HBoxContainer.new()
	row.position = Vector2(6, 5)
	row.size = Vector2(INN_SIZE.x - 20, EVENT_HEIGHT - 10)
	row.add_theme_constant_override("separation", 10)
	_event_panel.add_child(row)

	# イベントの一枚絵（32x18 のドット絵を3倍で）
	_event_picture = TextureRect.new()
	_event_picture.custom_minimum_size = Vector2(96, 54)
	_event_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_event_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_event_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_event_picture)

	_event_label = Label.new()
	_event_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_event_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_event_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_event_label)

	_welcome_button = Button.new()
	_welcome_button.text = "おもてなし"
	_welcome_button.pressed.connect(func(): Events.welcome())
	row.add_child(_welcome_button)

	_chase_button = Button.new()
	_chase_button.text = "追い払う"
	_chase_button.pressed.connect(func(): Events.chase())
	row.add_child(_chase_button)

	_feed_button = Button.new()
	_feed_button.pressed.connect(func(): Events.feed())
	row.add_child(_feed_button)


## 宿の四角だけをクリックできる範囲にする（ほかは後ろのアプリにクリックが抜ける）
func _update_click_area() -> void:
	if _inn == null:
		return
	_inn.position = _inn_position()
	_scene.place(Vector2(_inn.position.x - 16, get_window().size.y - 8))
	_event_panel.position = _inn.position - Vector2(0, EVENT_HEIGHT + EVENT_GAP)
	_notice_label.position = _event_panel.position - Vector2(0, 24)

	# クリックできる範囲（＝Windowsでは描かれる範囲）を、景色・宿パネル・イベント帯・お知らせを囲む1つの多角形にする。
	# この外側は透明で、クリックは後ろのアプリに抜ける。
	var bottom := float(get_window().size.y)
	var top := _inn.position.y
	if _event_panel.visible:
		top = _event_panel.position.y
	if _notice_on:
		top = _notice_label.position.y
	var x0 := _inn.position.x
	var x1 := _inn.position.x + INN_SIZE.x
	var pts: PackedVector2Array = _scene.outline_points()
	var scene_top: float = pts[pts.size() - 1].y
	pts.append(Vector2(x0, scene_top))
	pts.append(Vector2(x0, top))
	pts.append(Vector2(x1, top))
	pts.append(Vector2(x1, bottom))
	DisplayServer.window_set_mouse_passthrough(pts)


func _refresh() -> void:
	_coin_label.text = "%s 円" % _format(GameState.coins)
	_rate_label.text = "毎秒 %.1f 円　・　湯船 %d" % [GameState.rate(), GameState.baths]
	var best := GameState.best_spring_name()
	if best != "":
		_rate_label.text += "　・　%s" % best
	_refresh_drill()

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
	_refresh_skills()
	_refresh_rating()
	_refresh_staff_skills()
	_refresh_event()


func _refresh_drill() -> void:
	var target := GameState.next_spring()
	if target.is_empty():
		_drill_label.text = "採掘：すべての源泉を掘り当てた"
		_drill_button.visible = false
		return
	var left := int(target["depth"] - GameState.depth)
	if GameState.drilling:
		var sec := int(left / GameState.drill_speed())
		_drill_label.text = "採掘中：%sまであと%dm（約%d分）" % [target["name"], left, ceili(sec / 60.0)]
		_drill_button.visible = false
	else:
		_drill_label.text = "次の源泉：%s（%dm）" % [target["name"], int(target["depth"])]
		_drill_button.visible = true
		_drill_button.text = "掘る（%s 円）" % _format(target["cost"])
		_drill_button.disabled = not GameState.can_start_drill()


func _refresh_event() -> void:
	var def := Events.current()
	var has_event := not def.is_empty()
	if _event_panel.visible != has_event:
		_event_panel.visible = has_event
		_update_click_area()
		if has_event:   # ふわっと出す
			_event_panel.modulate.a = 0.0
			create_tween().tween_property(_event_panel, "modulate:a", 1.0, 0.3)
	if not has_event:
		return
	var left := int(ceil(float(Events.active["remaining"])))
	var kind: String = def["kind"]
	var pic := "res://art/placeholder/event_%s.png" % Events.active["id"]
	if ResourceLoader.exists(pic):
		_event_picture.texture = load(pic)
	_event_label.text = "%s（あと%d秒）" % [def["title"], left]
	_welcome_button.visible = kind == "guest"
	_chase_button.visible = kind == "animal"
	_feed_button.visible = kind == "animal" and not def.get("no_feed", false)
	if kind == "animal":
		var need := int(def.get("need_staff", 0))
		_chase_button.disabled = not Events.can_chase()
		_chase_button.tooltip_text = "従業員が%d人以上いると追い払える" % need if need > 0 else ""
		var id: String = Events.active["id"]
		_feed_button.text = "餌をあげる %d/%d（%s 円）" % [int(Events.tame.get(id, 0)), Events.TAME_GOAL, _format(Events.feed_cost())]
		_feed_button.disabled = not Events.can_feed()


func _on_event_ended(def: Dictionary, result: String) -> void:
	var animal: String = def.get("name", "")
	match result:
		"welcomed":
			_show_notice("おもてなしをして、お客さんが喜んでくれました")
		"left":
			_show_notice("お客さんは帰ってしまいました")
		"chased":
			_show_notice("%sを追い払いました！ ご褒美をもらいました" % animal)
		"guarded":
			_show_notice("見張りの従業員が%sを追い払ってくれました" % animal)
		"fed":
			_show_notice("%sに餌をあげました。少し懐いたようです" % animal)
		"tamed":
			_show_notice("%sが懐いて、宿の名物になりました！ 収入が少し増えます" % animal)
		"timeout":
			if def["kind"] == "animal":
				_show_notice("%sは去っていきました" % animal)
			else:
				_show_notice("団体客が満足して帰っていきました")
	_refresh()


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
		var m: Dictionary = staff[_staff_list.get_child_count()]
		var row := HBoxContainer.new()
		var face := TextureRect.new()
		face.texture = _face_texture(m)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.custom_minimum_size = Vector2(22, 22)
		row.add_child(face)
		var text := Label.new()
		text.add_theme_font_size_override("font_size", 13)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.clip_text = true
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(text)
		var index := _staff_list.get_child_count()
		var skill := Button.new()
		skill.add_theme_font_size_override("font_size", 11)
		skill.tooltip_text = "この従業員のスキル"
		skill.pressed.connect(func(): _open_staff_skills(index))
		row.add_child(skill)
		var gear := Button.new()
		gear.add_theme_font_size_override("font_size", 11)
		gear.pressed.connect(func(): _open_equip(index))
		row.add_child(gear)
		_staff_list.add_child(row)
	while _staff_list.get_child_count() > staff.size():
		var last := _staff_list.get_child(_staff_list.get_child_count() - 1)
		_staff_list.remove_child(last)
		last.queue_free()

	for i in staff.size():
		var m: Dictionary = staff[i]
		var progress := int(100.0 * m["xp"] / GameState.xp_to_next(m["level"]))
		var skill: Button = _staff_list.get_child(i).get_child(2)
		var pts := GameState.StaffSkills.points_free(m)
		skill.text = "技（%d）" % pts if pts > 0 else "技"
		var gear: Button = _staff_list.get_child(i).get_child(3)
		var it: String = m.get("item", "")
		gear.text = GameState.Items.get_def(it)["name"] if it != "" else "装備"
		gear.tooltip_text = GameState.Items.get_def(it)["desc"] if it != "" else "アイテムを装備する"
		var row: Label = _staff_list.get_child(i).get_child(1)
		row.text = "%s　%s・%s　Lv%d（%d%%）" % [m["name"], m["role"], m["trait"], m["level"], progress]


func _on_staff_leveled(member: Dictionary) -> void:
	_show_notice("%s（%s）が Lv%d になりました。技ポイント +1（名前の横の「技」から）" % [member["name"], member["role"], member["level"]])


func _show_offline_notice() -> void:
	if GameState.offline_earned < 1.0:
		return
	var text := "留守中に %s 円たまりました" % _format(GameState.offline_earned)
	if GameState.offline_levelups > 0:
		text += "　従業員のレベルが %d 上がりました" % GameState.offline_levelups
	if GameState.offline_spring != "":
		text += "　%sを掘り当てました" % GameState.offline_spring
	var ev := GameState.offline_events
	if int(ev.get("guests", 0)) > 0:
		text += "　受付がお客さん%d組をもてなしました" % int(ev["guests"])
	if int(ev.get("animals", 0)) > 0:
		text += "　動物が%d回来ました" % int(ev["animals"])
	_show_notice(text)


func _show_notice(text: String) -> void:
	_notice_label.text = text
	_notice_on = true
	_update_click_area()
	if _notice_tween:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_property(_notice_label, "modulate:a", 1.0, 0.3)
	_notice_tween.tween_interval(4.0)
	_notice_tween.tween_property(_notice_label, "modulate:a", 0.0, 0.8)
	_notice_tween.tween_callback(_hide_notice)


func _hide_notice() -> void:
	_notice_on = false
	_update_click_area()


func _on_quit_pressed() -> void:
	GameState.save_game()
	get_tree().quit()


## 1234567 → "1,234,567"
# ---------------------------------------------------------------- 見た目

## パネルの見た目：角丸に、明るい木の縁取りと影
func _panel_style(bg: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(10)
	style.set_border_width_all(2)
	style.border_color = Color(0.72, 0.53, 0.33)
	style.shadow_color = Color(0, 0, 0, 0.3)
	style.shadow_size = 4
	return style


## ボタンと文字の見た目（和紙のような生成り色のボタン）
func _make_theme() -> Theme:
	var t := Theme.new()
	var states := {
		"normal": Color(0.96, 0.9, 0.77),
		"hover": Color(1.0, 0.96, 0.86),
		"pressed": Color(0.86, 0.76, 0.6),
		"disabled": Color(0.55, 0.5, 0.45, 0.55),
		"focus": Color(0, 0, 0, 0),
	}
	for st in states:
		var box := StyleBoxFlat.new()
		box.bg_color = states[st]
		box.set_corner_radius_all(6)
		box.content_margin_left = 8
		box.content_margin_right = 8
		box.content_margin_top = 2
		box.content_margin_bottom = 2
		if st != "focus":
			box.set_border_width_all(1)
			box.border_color = Color(0.55, 0.37, 0.23, 0.9 if st != "disabled" else 0.4)
		if st == "normal" or st == "hover":
			box.border_width_bottom = 3     # 下だけ太くして、押せる感じに
		t.set_stylebox(st, "Button", box)
	var ink := Color(0.3, 0.19, 0.12)
	t.set_color("font_color", "Button", ink)
	t.set_color("font_hover_color", "Button", ink)
	t.set_color("font_pressed_color", "Button", ink)
	t.set_color("font_focus_color", "Button", ink)
	t.set_color("font_disabled_color", "Button", Color(0.95, 0.9, 0.82, 0.6))
	t.set_color("font_color", "Label", Color(0.99, 0.96, 0.9))
	return t


## お金が増えたときに、所持金の文字をぽんっと大きくする
func _pulse_coins() -> void:
	_coin_label.pivot_offset = Vector2(0, _coin_label.size.y / 2)
	var tw := create_tween()
	tw.tween_property(_coin_label, "scale", Vector2(1.15, 1.15), 0.1)
	tw.tween_property(_coin_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


## 従業員の立ち絵（役割で服が変わる）
func _portrait_path(member: Dictionary) -> String:
	var art: Array = GameState.ROLE_ART.get(member["role"], ["desk", ""])
	var art_name: String = GameState.NAME_ART.get(member["name"], "taro")
	var path := "res://art/portraits/%s_%s.png" % [art_name, art[0]]
	if not ResourceLoader.exists(path):
		path = "res://art/portraits/%s_desk.png" % art_name   # その役割の絵がなければ受付の絵を使う
	return path


## 一覧用の顔アイコン：立ち絵の顔のまわりを切り抜く（絵の大きさに合わせて割合で）
func _face_texture(member: Dictionary) -> Texture2D:
	var src: Texture2D = load(_portrait_path(member))
	var w := float(src.get_width())
	var h := float(src.get_height())
	var face := AtlasTexture.new()
	face.atlas = src
	face.region = Rect2(w * 40.0 / 240.0, h * 20.0 / 300.0, w * 160.0 / 240.0, w * 160.0 / 240.0)
	return face


## 立ち絵を出す枠（重ねる画面の左側）
func _make_portrait_frame(parent: Control) -> TextureRect:
	var frame := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.93, 0.89, 0.82)
	style.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", style)
	frame.position = Vector2(8, 8)
	frame.size = Vector2(144, INN_SIZE.y - 16)
	frame.clip_contents = true
	parent.add_child(frame)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.position = Vector2(-8, 0)
	pic.size = Vector2(160, 200)
	frame.add_child(pic)
	return pic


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
