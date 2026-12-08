extends Panel
## 従業員名簿（大きな画面の「従業員」）。左にカードの一覧（★でレア度）、右に選んだ人の詳しい能力。
## 上の段から雇用所・配置・遠征へ。「役割・装備・技」でその人の画面（main の _open_profile）。

const StaffTraits := preload("res://scripts/staff_traits.gd")
const CHIBI := "res://art/chibi_wc/"
const MENU_FONT := preload("res://fonts/YujiSyuku-Regular.ttf")
const BODY_FONT := preload("res://fonts/ZenMaruGothic-Medium.ttf")   # 説明の文字は読みやすい丸ゴシックで
const INK := Color(0.2, 0.12, 0.06)   # 紙の上の文字：濃い焦げ茶
const DETAIL_W := 470
const CARD_SIZE := Vector2(118, 158)
## レア度ごとの枠の色（★1〜★6）
const RARITY_COLORS := [Color(0.62, 0.6, 0.56), Color(0.42, 0.66, 0.42), Color(0.36, 0.56, 0.86), Color(0.66, 0.42, 0.82), Color(0.95, 0.74, 0.24), Color(0.92, 0.3, 0.42)]
const RANK_COLORS := {"S": Color(1.0, 0.72, 0.2), "A": Color(1.0, 0.45, 0.4), "B": Color(0.5, 0.75, 1.0), "C": Color(0.6, 0.85, 0.55), "D": Color(0.7, 0.7, 0.7)}
const SORTS := [["overall", "総合順"], ["rarity", "★順"], ["level", "Lv順"]]

var main: Node                 # main.gd（顔の絵・画面の開け閉め・フォント）
var _title: Label
var _grid: GridContainer
var _detail: VBoxContainer
var _sort := "overall"
var _sort_buttons := {}
var _selected := 0             # GameState.staff の番号
var _sig := ""


func build() -> void:
	add_theme_stylebox_override("panel", main._panel_style(Color(0.22, 0.18, 0.15, 0.97)))
	visible = false
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 12
	box.offset_top = 8
	box.offset_right = -12
	box.offset_bottom = -10
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	box.add_child(header)
	_title = Label.new()
	_title.add_theme_font_override("font", MENU_FONT)
	_title.add_theme_font_size_override("font_size", 22)
	header.add_child(_title)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(16, 0)
	header.add_child(gap)
	for s in SORTS:
		var b := Button.new()
		b.text = s[1]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 12)
		var id: String = s[0]
		b.pressed.connect(func(): _sort = id; _sig = ""; refresh())
		header.add_child(b)
		_sort_buttons[id] = b
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(fill)
	# 雇用所（建てる前は「雇用所を建てる」）・配置・遠征・ペット。文字は main の _refresh で人数などに合わせて変わる
	var post := Button.new()
	post.text = "配置"
	post.tooltip_text = "施設を選んで、そこで働く人を決める"
	post.pressed.connect(func(): main._open_overlay(main._post_panel, true))
	for b in [main._hire_button, post, main._quest_button, main._pet_button]:
		header.add_child(b)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): main._open_overlay(self, false))
	header.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	box.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)
	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(DETAIL_W, 0)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.97, 0.94, 0.86)
	paper.set_corner_radius_all(10)
	paper.set_border_width_all(3)
	paper.border_color = Color(0.5, 0.34, 0.2)
	paper.set_content_margin_all(12)
	detail_panel.add_theme_stylebox_override("panel", paper)
	body.add_child(detail_panel)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 8)
	detail_panel.add_child(_detail)


func select(index: int) -> void:
	_selected = index
	_sig = ""
	refresh()


func refresh() -> void:
	if not visible:
		return
	var staff: Array = GameState.staff
	_title.text = "従業員名簿　%d / %d 人" % [staff.size(), GameState.max_staff()]
	_grid.columns = maxi(1, int((size.x - DETAIL_W - 50) / (CARD_SIZE.x + 8)))
	for id in _sort_buttons:
		_sort_buttons[id].set_pressed_no_signal(id == _sort)
	var sig := "%s/%d/%d|" % [_sort, _selected, _grid.columns]
	for m in staff:
		sig += "%s/%s/%d/%d/%s/%s/%s|" % [m["name"], m["role"], int(m["level"]), int(m["xp"]), GameState.is_away(m), m.get("post", ""), str(m.get("skills", []))]
	if sig == _sig:
		return
	_sig = sig
	_selected = clampi(_selected, 0, maxi(0, staff.size() - 1))
	for c in _grid.get_children():
		c.queue_free()
	for c in _detail.get_children():
		c.queue_free()
	if staff.is_empty():
		var l := Label.new()
		l.text = "まだ従業員がいません。雇用所で雇いましょう"
		_grid.add_child(l)
		return
	var order := range(staff.size())
	order.sort_custom(_sort_less)
	for i in order:
		_grid.add_child(_card(i))
	_fill_detail(_selected)


func _sort_less(a: int, b: int) -> bool:
	var ma: Dictionary = GameState.staff[a]
	var mb: Dictionary = GameState.staff[b]
	var ka := StaffTraits.overall(ma)
	var kb := StaffTraits.overall(mb)
	if _sort == "rarity":
		ka = StaffTraits.rarity(ma) * 100000 + ka
		kb = StaffTraits.rarity(mb) * 100000 + kb
	elif _sort == "level":
		ka = int(ma["level"]) * 100000 + ka
		kb = int(mb["level"]) * 100000 + kb
	return ka > kb if ka != kb else a < b


func _chibi(m: Dictionary) -> Texture2D:
	var path := CHIBI + str(GameState.NAME_ART.get(m["name"], "")) + ".png"
	if GameState.NAME_ART.has(m["name"]) and ResourceLoader.exists(path):
		return load(path)
	return main._face_texture(m)


func _stars(n: int) -> String:
	return "★".repeat(n)


## 1枚のカード：レア度の色の枠、★、二頭身、名前とLv
func _card(i: int) -> Button:
	var m: Dictionary = GameState.staff[i]
	var r := StaffTraits.rarity(m)
	var col: Color = RARITY_COLORS[r - 1]
	var b := Button.new()
	b.custom_minimum_size = CARD_SIZE
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "%s（%s）" % [m["name"], m["role"]]
	for st in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.97, 0.94, 0.86) if st != "hover" else Color(1.0, 0.98, 0.92)
		s.set_corner_radius_all(8)
		s.set_border_width_all(5 if i == _selected else 3)
		s.border_color = Color(0.95, 0.45, 0.2) if i == _selected else col
		s.shadow_color = Color(0, 0, 0, 0.3)
		s.shadow_size = 3
		b.add_theme_stylebox_override(st, s)
	b.pressed.connect(func(): select(i))
	var band := ColorRect.new()   # 上の帯：レア度の色
	band.color = Color(col, 0.35)
	band.position = Vector2(3, 3)
	band.size = Vector2(CARD_SIZE.x - 6, 22)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(band)
	var pic := TextureRect.new()
	pic.texture = _chibi(m)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(6, 18)
	pic.size = Vector2(CARD_SIZE.x - 12, 100)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	var stars := Label.new()
	stars.text = _stars(r)
	stars.position = Vector2(8, 2)
	stars.add_theme_font_size_override("font_size", 14)
	stars.add_theme_color_override("font_color", Color(1.0, 0.78, 0.2))
	stars.add_theme_color_override("font_outline_color", Color(0.35, 0.2, 0.08))
	stars.add_theme_constant_override("outline_size", 4)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(stars)
	var name_l := Label.new()
	name_l.text = "%s\nLv%d %s" % [m["name"], int(m["level"]), "遠征中" if GameState.is_away(m) else m["role"]]
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.position = Vector2(4, 116)
	name_l.size = Vector2(CARD_SIZE.x - 8, 40)
	name_l.clip_text = true
	name_l.add_theme_font_override("font", BODY_FONT)
	name_l.add_theme_font_size_override("font_size", 13)
	name_l.add_theme_color_override("font_color", INK)
	name_l.add_theme_constant_override("line_spacing", -2)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(name_l)
	return b


func _label(text: String, size_: int, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", BODY_FONT)
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	return l


func _bar(value: float, max_value: float, color: Color, height := 10) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = max_value
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(4)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.45, 0.35, 0.25, 0.25)
	back.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	return bar


## 右の詳しい能力：二頭身・役割と名前・★・性格・総合・5つの能力・Lv と次まで・特技と技
func _fill_detail(i: int) -> void:
	var m: Dictionary = GameState.staff[i]
	var r := StaffTraits.rarity(m)
	var col: Color = RARITY_COLORS[r - 1]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_detail.add_child(top)
	var pic_back := PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(col, 0.22)
	ps.set_corner_radius_all(10)
	ps.set_border_width_all(2)
	ps.border_color = col
	pic_back.add_theme_stylebox_override("panel", ps)
	top.add_child(pic_back)
	var pic := TextureRect.new()
	pic.texture = _chibi(m)
	pic.custom_minimum_size = Vector2(150, 200)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic_back.add_child(pic)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	top.add_child(info)
	info.add_child(_label(m["role"] + ("・" + str(m["lineage"]) if m.has("lineage") else ""), 15, Color(0.55, 0.24, 0.1)))
	var name_l := _label(m["name"], 28)
	name_l.add_theme_font_override("font", MENU_FONT)
	info.add_child(name_l)
	var stars := _label("%s　%s" % [_stars(r), StaffTraits.RARITY_NAMES[r - 1]], 18, Color(0.95, 0.66, 0.1))
	stars.add_theme_color_override("font_outline_color", Color(0.45, 0.28, 0.1))
	stars.add_theme_constant_override("outline_size", 3)
	info.add_child(stars)
	var pers := StaffTraits.personality(m)
	var trait_l := _label("性格：%s" % m.get("trait", "ふつう"), 16)
	info.add_child(trait_l)
	var more := GameState.shows("stats")   # 初代の★3までは、体力と愛想とLvだけ見せる
	trait_l.visible = more
	var desc := _label(str(pers["desc"]), 14, Color(0.32, 0.22, 0.13))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(250, 0)
	info.add_child(desc)
	desc.visible = more
	var total_row := HBoxContainer.new()
	info.add_child(total_row)
	total_row.add_child(_label("総合", 16, Color(0.4, 0.26, 0.14)))
	var total := _label("  %d" % StaffTraits.overall(m), 26, Color(0.75, 0.3, 0.1))
	total.add_theme_font_override("font", MENU_FONT)
	total_row.add_child(total)
	var lv_row := HBoxContainer.new()
	lv_row.add_theme_constant_override("separation", 6)
	info.add_child(lv_row)
	lv_row.add_child(_label("Lv %d" % int(m["level"]), 17))
	var need := GameState.xp_to_next(int(m["level"]))
	lv_row.add_child(_bar(float(m["xp"]), need, Color(0.35, 0.7, 0.4), 12))
	lv_row.add_child(_label("あと %d" % int(ceil(need - float(m["xp"]))), 14, Color(0.32, 0.22, 0.13)))

	# 5つの能力：名前・ランク・数値・棒。性格で上がっている能力は ▲、下がっている能力は ▼
	var mods: Dictionary = pers["mods"]
	# Lvの上限：いまの持ち場のLvまで
	var cap := GameState.level_cap(m)
	var fac := GameState.fac_of_post(str(m.get("post", "")))
	var cap_l := Label.new()
	cap_l.add_theme_font_override("font", main.BODY_FONT)
	cap_l.add_theme_font_size_override("font_size", 14)
	cap_l.add_theme_color_override("font_color", Color(0.65, 0.25, 0.1) if int(m["level"]) >= cap else Color(0.3, 0.2, 0.12))
	cap_l.text = "Lvの上限 %d（%s）%s" % [cap, GameState.FACS[fac]["name"] + "のLv" if fac != "" else "裏方：いちばん高い持ち場のLv", "　上限です。配置の画面で持ち場のLvを上げると、また育ちます" if int(m["level"]) >= cap else ""]
	_detail.add_child(cap_l)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_detail.add_child(grid)
	for s in StaffTraits.STATS:
		if not more and not s in ["体力", "愛想"]:
			continue
		var v := StaffTraits.stat(m, s)
		var mark := ""
		if int(mods.get(s, 0)) > 0:
			mark = "▲"
		elif int(mods.get(s, 0)) < 0:
			mark = "▼"
		var nl := _label(s + mark, 16)
		nl.custom_minimum_size = Vector2(66, 0)
		grid.add_child(nl)
		var rk := StaffTraits.rank(v)
		var rl := _label(rk, 18, RANK_COLORS.get(rk, Color.WHITE))
		rl.add_theme_color_override("font_outline_color", Color(0.3, 0.2, 0.12))
		rl.add_theme_constant_override("outline_size", 3)
		grid.add_child(rl)
		var vl := _label(str(v), 16)
		vl.custom_minimum_size = Vector2(34, 0)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(vl)
		var bar := _bar(v, StaffTraits.STAT_MAX, RANK_COLORS.get(rk, Color.WHITE).darkened(0.1))
		bar.custom_minimum_size = Vector2(300, 14)
		grid.add_child(bar)

	if not more:
		_detail.add_child(_label("★3になると、ほかの能力・性格・特技も見えるようになります", 14, Color(0.45, 0.32, 0.2)))
	# 特技と技
	var skills := PanelContainer.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(0.9, 0.84, 0.72)
	ss.set_corner_radius_all(6)
	ss.set_content_margin_all(6)
	skills.add_theme_stylebox_override("panel", ss)
	_detail.add_child(skills)
	var sk := VBoxContainer.new()
	sk.add_theme_constant_override("separation", 1)
	skills.add_child(sk)
	var tals := []
	for id in m.get("talents", []):
		var def := StaffTraits.talent_def(id)
		if not def.is_empty():
			tals.append("%s（%s）" % [def["name"], def["desc"]])
	var t := _label("特技：" + ("、".join(tals) if not tals.is_empty() else "なし"), 15)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sk.add_child(t)
	t.visible = more
	var learned := []
	for id in m.get("skills", []):
		var def: Dictionary = GameState.StaffSkills.get_def(id)
		if not def.is_empty():
			learned.append(def["name"])
	var place: String = "遠征中" if GameState.is_away(m) else "%sで仕事中" % GameState.POSTS.get(m.get("post", ""), {"name": "宿"})["name"]
	var k := _label(("技：%s　　%s" % ["、".join(learned) if not learned.is_empty() else "まだ覚えていない", place]) if GameState.shows("deep") else place, 15)
	k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sk.add_child(k)
	# おすすめの配置先：効く能力がいちばん高い施設と、その次。いまと違えば、押してそこへ置ける
	var rec: Array = GameState.recommended_posts(m)
	var rec_row := HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 6)
	_detail.add_child(rec_row)
	var best: String = rec[0][0]
	var parts := []
	for n in mini(2, rec.size()):
		var p: String = rec[n][0]
		var st: String = GameState.POSTS[p]["stat"]
		parts.append("%s%s（%s%s）" % ["◎" if n == 0 else "○", GameState.POSTS[p]["name"], st, StaffTraits.rank(rec[n][1])])
	var rl := _label("おすすめ配置：" + "　".join(parts), 15, Color(0.5, 0.2, 0.06))
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_row.add_child(rl)
	if m.get("post", "") != best:
		var put := Button.new()
		put.text = "%sに置く" % GameState.POSTS[best]["name"]
		put.add_theme_font_size_override("font_size", 14)
		put.pressed.connect(func(): GameState.set_post(i, best))
		rec_row.add_child(put)
	else:
		rec_row.add_child(_label("いまここ", 14, Color(0.2, 0.45, 0.2)))
	var prof := Button.new()
	prof.text = "役割・装備・技を見る"
	prof.pressed.connect(func(): main._open_profile(i))
	prof.visible = GameState.shows("deep")   # 装備と技は2代目から
	_detail.add_child(prof)
