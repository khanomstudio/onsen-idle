extends Node2D
## 画面の下に横長の透明ウィンドウを出し、その右側に小さな温泉宿（仮の四角）を置く。
## 宿の部分だけクリックでき、それ以外の透明な部分はクリックが後ろのアプリに抜ける。

const Settings := preload("res://scripts/settings.gd")
const MENU_FONT := preload("res://fonts/YujiSyuku-Regular.ttf")   # 筆文字ふうの文字。見出し・ボタン・看板（OFL、fonts/YujiSyuku-OFL.txt）
const BODY_FONT := preload("res://fonts/ZenMaruGothic-Medium.ttf")   # 小さな文字（15px未満）は筆文字だとつぶれるので、読みやすい丸ゴシック（OFL、fonts/ZenMaruGothic-OFL.txt）
const SMALL_TEXT := 15
const BAR_HEIGHT := 310      # 画面下の帯の高さ（px）
const INN_SIZE := Vector2(740, 196)
const UI_Z := 50   # 画面・宿場・お知らせの z_index。景色の中の物（最大でも 20）より必ず手前
const INN_MARGIN := 24       # 画面右端からの余白
const LEFT_WIDTH := 300      # 宿パネル左側（お金・湯船）の幅
const EVENT_HEIGHT := 64     # 宿の上に出るイベント帯の高さ（左にイベントの絵）
const EVENT_GAP := 8
const BAR_SIZE := Vector2(660, 76)
const BIG_SIZE := Vector2i(1200, 720)   # のれんを押したときの大きな画面（宿場）
const SPRING_EXTRA := 64                # 温泉のタブは、湯船と採掘の行のぶん宿場より背を高く
const MENU_H := 92                      # 大きな画面のいちばん下の、大きなボタンの段の高さ
const TABS := [
	{"id": "inn", "icon": "⌂", "name": "宿", "seal": Color(0.22, 0.3, 0.5), "desc": "宿場：お金・時代・オート・頼みごと・宣伝・評価・スキル・方針・休憩"},
	{"id": "onsen", "icon": "♨", "name": "温泉", "seal": Color(0.72, 0.24, 0.16), "desc": "温泉：湯の質を上げる・源泉を掘る・湯の勢い・湯を混ぜる"},
	{"id": "staff", "icon": "☺", "name": "従業員", "seal": Color(0.25, 0.45, 0.3), "desc": "従業員の顔ぶれ・雇用所・配置・遠征・ペット"},
	{"id": "shop", "icon": "✿", "name": "お店", "seal": Color(0.6, 0.25, 0.45), "desc": "お土産屋：装備の仕入れと、客のお土産"},
	{"id": "records", "icon": "✎", "name": "記録", "seal": Color(0.4, 0.37, 0.33), "desc": "宿の図鑑・女将の日記・宿の日誌・年表"},
]
const STEP_HEIGHT := 44                 # 大きな画面の下の「次にやること」の行   # 景色のときの小さな宿場（お金と、女将の「次にやること」）

var _inn: Panel                     # 宿場（宿パネル）。景色のときはしまって、小さな宿場 _bar を出す
var _bar: Panel
var _bar_coins: Label
var _bar_info: Label
var _bar_step: Label
var _bar_sub: Label
var _bar_action: Button
var _bar_step_action := ""
var _big_step_action := ""   # 大きな画面の女将の帯のボタンが押されたときにすること（帯が隠れていると _bar_step_action は古いままなので別に持つ）
var _desk_open := false              # 宿場（大きな画面）を開いているか。閉じていると画面下の帯
var _big_bg: Control                 # 大きな画面の背景（空・山・地面）
var _scene3d: SubViewportContainer   # 大きな画面の3Dのボクセルの景色（scripts/voxel/scene3d.gd。_big_bg の中、空の上）
var _big_ui: Control                 # 大きな画面の見出し・従業員カード・次にやること
var _big_title: Label
var _big_sub: Label                  # 看板の2行目（代・時代・★・季節・今日）
var _big_coins: Label
var _big_stats: Label
var _goal_rows: Array = []   # 大きな画面の「目標」3段：{label, bar, action}
var _tab := ""                       # 大きな画面で開いている下のボタン（宿・温泉・従業員・お店・設定）
var _tab_buttons: Dictionary = {}
var _review_tween: Tween
var _garden_label: Label
var _staff_hub   # 従業員名簿（Panel、scripts/staff_roster.gd）
var _big_step: Label
var _big_step_button: Button              # 宿場を開いているか（閉じていると景色が主役）
var _open_panel: Panel              # 開業（宿の名前とのれん → 最初の泉 → 最初の従業員）
var _open_box: VBoxContainer
var _open_shown := ""
var _open_name: LineEdit
var _open_noren := "shu"
var _skin_panel: Panel               # 宿の見た目（のれん・浴衣・湯船）。お土産屋から開く
var _shop_panel: Panel               # お土産屋：装備の仕入れと、客のお土産の売り上げ
var _shop_info: Label
var _shop_sales: Label
var _shop_genre_buttons: Dictionary = {}
var _shop_rows: Array = []
var _shop_restock: Button
var _shop_build: Button           # お土産屋がまだないとき：建てるボタン（棚の代わりに出す）
var _shop_body: Array = []        # 棚・仕入れ・下の行（お土産屋がまだないときは隠す）
var _skin_buttons: Dictionary = {}   # "slot|id" → Button
var _policy_panel: Panel            # 宿の方針と名物料理
var _policy_note: Label
var _policy_buttons: Dictionary = {}   # 方針の id → Button
var _policy_desc: Label
var _dish_row: HBoxContainer
var _dish_desc: Label
var _dish_shown := ""
var _spring_panel: Panel             # 湯の帳面：湯の勢い・復活祭・ブレンド
var _vigor_label: Label
var _vigor_bar: ProgressBar
var _rest_spring_button: Button
var _redig_button: Button
var _spring_status: Label
var _blend_buttons: Dictionary = {}  # 源泉の id → Button（押すと選ぶ）
var _blend_pick: Array = []          # 混ぜるために選んだ源泉の id
var _blend_button: Button
var _blend_preview: Label
var _blend_book_label: Label
var _coin_label: Label
var _rate_label: Label
var _notice_label: Label
var _notice_tween: Tween
var _notice_on := false
var _upgrade_button: Button
var _hire_button: Button
var _build_button: Button           # 宿のタブ：次に建てる建物
var _pool_label: Label
var _spring_body: VBoxContainer
var _annex_panel: Panel             # 普請：景色の空き地に建てる施設
var _annex_rows: Array = []
var _record_panel: Panel            # 記録のタブ：図鑑・日記・日誌・年表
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
var _staff_tree: Control               # 技の木（ボタンと、親子をつなぐ線）
var _staff_skill_target := -1          # スキル画面を開いている従業員の番号
var _staff_skill_hover := ""
var _staff_skill_buttons: Dictionary = {}   # スキルid → Button
var _equip_header: Label
var _equip_list: VBoxContainer
var _equip_target := -1                # 装備させる従業員の番号
var _equip_portrait: TextureRect
var _staff_skill_portrait: TextureRect
var _profile_panel: Panel             # 能力・適性・特技の画面（従業員と、雇う前の候補）
var _profile_portrait: TextureRect
var _profile_header: Label
var _profile_target := 0              # 0以上は従業員の番号。負なら雇用所の候補（-1 が1人目）
var _profile_stat_fill: Dictionary = {}   # 能力名 → ColorRect（棒）
var _profile_stat_text: Dictionary = {}   # 能力名 → Label（数値とランク）
var _profile_role: OptionButton       # 役割を選ぶ
var _profile_role_list: Array = []    # OptionButton の並び順の役割
var _profile_best: Label              # 向いている役割
var _filling_roles := false           # 選択肢を作り直している間は、選ばれても付け替えない
var _profile_talents: VBoxContainer
var _profile_hint: Label
var _profile_hire: Button
var _profile_reroll: Button
var _profile_skill: Button
var _profile_career: Button
var _office_panel: Panel             # 雇用所
var _office_header: Label
var _office_cards: HBoxContainer
var _office_hint: Label
var _office_upgrade: Button
var _office_reroll: Button
var _office_shown := ""               # いま並べている候補（変わったら作り直す）
var _rest_button: Button              # 「あなたも宿の客」：作業・休憩の状態と、湯治の記録を開く
var _rest_panel: Panel
var _rest_header: Label
var _rest_body: Label
var _rest_take: Button
var _rest_nudge: OptionButton
var _career_panel: Panel             # 職歴と資格
var _career_portrait: TextureRect
var _career_header: Label
var _career_list: Label
var _license_list: VBoxContainer
var _career_hint: Label
var _career_target := -1
var _era_button: Button              # 何代目・時代。押すと代替わりの画面
var _era_panel: Panel
var _era_header: Label
var _era_tab_era: Button
var _era_tab_hist: Button
var _era_page_era: VBoxContainer     # 時代の目標と、伝説・代を譲る
var _era_page_rule: VBoxContainer    # 家訓を選ぶ（代を譲るとき）
var _era_page_hist: VBoxContainer    # 年表（代々の家訓と記録）
var _era_page_story: VBoxContainer   # この代の歴史（代を譲る前に見せる）
var _story_label: Label
var _era_desc: Label
var _era_rows: Array = []            # [{bar, label}]（★・源泉・稼いだ額）
var _era_legend_row: HBoxContainer   # 伝説にする従業員を選ぶ
var _era_legend_pick: Array = []     # 選んだ従業員の番号
var _era_legend_shown := ""
var _era_succeed: Button
var _era_note: Label
var _rule_cards: HBoxContainer
var _rule_shown := ""
var _heir_row: HBoxContainer        # 時代の遺産を選ぶ札（3つ）
var _heir_pick := ""               # 選んだ時代の遺産（空なら1つ目）
var _hist_label: Label
var _quest_button: Button            # 遠征（採掘・討伐）
var _quest_panel: Panel
var _quest_list: VBoxContainer
var _quest_selected := "d_cave"
var _quest_desc: Label
var _quest_party_row: HFlowContainer
var _quest_pick: Array = []          # 選んだ従業員の番号
var _quest_party_shown := ""
var _quest_estimate: Label
var _quest_repeat: CheckBox
var _quest_go: Button
var _quest_log: Label
var _profile_combat: Label
var _journal_button: Button          # 宿の日誌（留守番日誌・土産話）
var _ad_panel: Panel                 # 宣伝と知名度
var _pet_panel: Panel                # ペット
var _req_panel: Panel                # 頼みごと
var _book_panel: Panel               # 宿の図鑑
var _story_panel: Panel              # 女将の日記（7章の話）
var _story_tabs: Array = []
var _story_text: RichTextLabel
var _story_button: Button
var _story_chapter := 0
var _book_box: VBoxContainer
var _book_summary: Label
var _book_button: Button
var _req_rows: Array = []            # 頼み1つごと {from, text, bar, count, claim, swap}
var _req_button: Button
var _req_summary: Label
var _pet_summary: Label
var _pet_rows: Array = []            # 飼っている子1匹ごと {box, label, bar, name, pet, feed, release}
var _pet_adopt_row: HBoxContainer    # 迎えられる子のボタン
var _pet_button: Button
var _policy_button: Button          # 宿のタブ：方針
var _glow_target: Control = null    # いま朱色の枠で光らせているボタン（女将の「次にやること」と同じ物）
var _glow_tab: Button = null
var _star_bar: ProgressBar          # 看板：次の★までの棒
var _star_label: Label
var _ad_button: Button
var _ad_fame: Label
var _ad_bar: ProgressBar
var _ad_buttons: Array = []
var _post_panel: Panel               # 施設への配置
var _post_summary: Label
var _post_tabs: Dictionary = {}     # 施設 → 上の段のボタン
var _post_sel := "bath"             # 選んでいる施設
var _post_info: Label
var _post_fac_label: Label          # 配置の画面：持ち場のLv（ここで働く人のLvの上限）
var _post_fac_button: Button
var _post_here: VBoxContainer       # その施設で働く人
var _post_others: VBoxContainer     # ここに置ける人
var _post_shown := ""
var _journal_panel: Panel
var _system_panel: Panel             # システム（セーブ・TOPへ・最初から・設定・終了）
var _save_label: Label
var _title_panel: Panel              # TOP画面
var _title_main: VBoxContainer       # TOP画面のボタン（設定を開くと設定に入れ替わる）
var _title_settings: PanelContainer
var _title_save_label: Label         # 「はじめる」の下：いまのデータ（何代目・時代・★）
var _title_fresh: Button
var _title_book: PanelContainer      # TOP画面のお客帳
var _title_book_list: VBoxContainer
var _continue_button: Button
var _setting_checks: Array = []      # 設定のチェック（TOP画面とシステム画面の両方）
var _journal_text: RichTextLabel
var _journal_shown := -1
var _auto_button: Button             # オート（おまかせ）
var _auto_panel: Panel
var _auto_master: CheckButton
var _auto_checks: Dictionary = {}    # 任せること → CheckBox
var _event_panel: Panel
var _event_label: Label
var _event_picture: TextureRect
var _welcome_button: Button
var _chase_button: Button
var _feed_button: Button


## 文字の大きさで書体を分ける：15px未満の文字は丸ゴシック、それより大きい見出し・ボタンは筆文字。
## あとから作られる文字（一覧の行など）もあるので、ノードが増えるたびに見る（子の景色より先に見はじめる）
func _enter_tree() -> void:
	get_tree().node_added.connect(func(n: Node):
		if n is Label or n is Button or n is RichTextLabel or n is LineEdit:
			_fit_font.call_deferred(n))


func _fit_font(n: Control) -> void:
	if not is_instance_valid(n):
		return
	if n is RichTextLabel:
		if n.get_theme_font_size("normal_font_size") < SMALL_TEXT and not n.has_theme_font_override("normal_font"):
			n.add_theme_font_override("normal_font", BODY_FONT)
	elif n.get_theme_font_size("font_size") < SMALL_TEXT and not n.has_theme_font_override("font"):
		n.add_theme_font_override("font", BODY_FONT)


func _ready() -> void:
	_place_window()
	_build_ui()
	_update_click_area()
	get_window().size_changed.connect(_update_click_area)
	GameState.changed.connect(_refresh)
	# レベルアップ・アイテム・資格・遠征の結果などは日誌にまとめる。珍しいものだけ知らせる
	GameState.journal_added.connect(_on_journal_added)
	GameState.bustle_changed.connect(_on_bustle_changed)
	GameState.day_started.connect(func(dl, names):
		var t := "今日は「%s」：%s" % [dl["name"], dl["line"]]
		if not names.is_empty():
			t = "今日は%sの誕生日！　" % "と".join(names) + t
		var ev := GameState.season_event()
		if not ev.is_empty():
			t = "いまは%s！　" % ev["name"] + t
		Sfx.play("furin")   # 新しい一日：風鈴
		_show_notice(t))
	GameState.era_preview.connect(func(t): _show_notice("予告：" + t))
	GameState.title_earned.connect(func(def): _show_notice("宿に「%s」の称号が付いた！ 看板に出ます" % def["name"]))
	GameState.combo_found.connect(func(def): _show_notice("組み合わせ「%s」を見つけた！ そろっている間、収入 +%d%%" % [def["name"], int(round(float(def["value"]) * 100.0))]))
	GameState.story_page.connect(func(c, _p): _show_notice("女将の日記に新しいページ（第%d章「%s」）" % [c + 1, GameState.Story.CHAPTERS[c]["title"]]))
	GameState.book_milestone.connect(func(lv): _show_notice("宿の図鑑が%d件に！ 収入がずっと +%d%%" % [lv * GameState.BOOK_STEP, int(round(GameState.BOOK_BONUS * 100.0 * lv))]))
	GameState.stray_arrived.connect(func(id): _show_notice("%s。ペットの画面で迎えられます" % GameState.Pets.STRAY_LINES.get(id, "迷い子が来た")))
	GameState.raid_changed.connect(_on_raid_changed)
	GameState.bout_ended.connect(func(won, up): _show_notice(("湯比べに勝った！ 番付が%sに上がった" % GameState.Banzuke.RANKS[GameState.banzuke_rank] if up else "湯比べに勝った！ %sの座を守った" % GameState.Banzuke.RANKS[GameState.banzuke_rank]) if won else "湯比べは「%s」の勝ち。次の湯比べがはじまる（何も減りません）" % GameState.Banzuke.rival(GameState.era()["name"])))
	GameState.shard_found.connect(func(def): _show_notice("幻の湯のかけら「%s」を見つけた！（%d/%d）収入がずっと +%d%%" % [def["name"], GameState.shards.size(), GameState.Maboroshi.SHARDS.size(), int(round(GameState.Maboroshi.SHARD_BONUS * 100.0))]))
	GameState.maboroshi_revived.connect(func(): _show_notice("幻の湯がよみがえった！ 復活祭のはじまり。収入がずっと ×%.1f" % GameState.Maboroshi.REVIVED_MULT))
	GameState.festival_started.connect(func(def): _show_notice("湯の勢いが戻った！ 復活祭「%s」：%s" % [def["name"], def["desc"]]))
	GameState.reputation_up.connect(func(_n): _show_notice("評判が上がった！ 評判ポイント +1（「宿スキル」から使えます）"))
	Events.started.connect(func(_ev): _refresh(); _update_click_area())
	Events.ended.connect(_on_event_ended)
	Events.rewarded.connect(func(_a): _pulse_coins())
	get_window().always_on_top = Settings.get_value("always_on_top")
	_refresh()
	if Settings.get_value("show_title"):
		_show_title(true)
	else:
		_enter_game()


## TOP画面から宿へ入るとき（起動時にTOP画面を出さない設定なら、すぐここ）
func _enter_game() -> void:
	_show_title(false)
	if GameState.opening != "":
		_show_opening()
		return
	_show_offline_notice()
	if not GameState.idle_gift.is_empty():   # 放置ボーナス：留守中の特別な客（日誌を開いても、知らせで分かるように）
		var g: Dictionary = GameState.idle_gift
		var t := "おかえりなさい！ 留守中に%sが来ていました：お礼 %s円%s" % [g["name"], _format(float(g["reward"])), "と" + str(g["item"]) if str(g["item"]) != "" else ""]
		GameState.idle_gift = {}
		# 日付が変わった知らせ（今日の出来事）と重ならないように、少し待ってから出す
		get_tree().create_timer(6.0).timeout.connect(func(): _show_notice(t))
	if GameState.offline_away >= GameState.OFFLINE_JOURNAL_SEC and Settings.get_value("open_diary"):
		_open_overlay(_journal_panel, true)   # 戻ってきたら留守番日誌から
	GameState.offline_away = 0.0           # TOPへ戻って入り直したときに、もう一度開かないように
	GameState.offline_earned = 0.0


## ウィンドウを、いまの画面の作業領域（タスクバーやDockを除いた範囲）の一番下に置く
func _place_window() -> void:
	var win := get_window()
	var screen := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen)
	_ui = _ui_scale_for(usable)
	win.content_scale_factor = _ui
	var h := int(ceil(BAR_HEIGHT * _ui))
	win.size = Vector2i(usable.size.x, h)
	win.position = Vector2i(usable.position.x, usable.end.y - h)


# ---------------------------------------------------------------- 画面の大きさ
# 画面の部品は「論理の px」で並べ、ウィンドウの content_scale_factor で拡大して描く。
# MacのRetinaはピクセルが2倍細かいので、そのままだと半分の大きさに見える。自動なら画面の拡大率に合わせる。
# 帯の画面は、景色と宿のパネルが横に並ぶ幅（BAR_MIN_W）と高さが入る大きさまでにする。

const BAR_MIN_W := 1400.0   # 帯の画面に要る横幅（論理の px）
var _ui := 1.0               # いまの拡大率
var _ui_scale_opts: Array = []   # 設定の「画面の大きさ」（TOP画面とシステム画面）


## 設定と画面から、拡大率を決める
func _ui_scale_for(usable: Rect2i) -> float:
	var want := Settings.get_ui_scale()
	if want <= 0.0:
		var screen := DisplayServer.window_get_current_screen()
		want = DisplayServer.screen_get_scale(screen)
		if OS.get_name() == "Windows":   # Windowsの表示スケール（125%など）は dpi でわかる
			want = maxf(want, DisplayServer.screen_get_dpi(screen) / 96.0)
		want = maxf(1.0, snappedf(want, 0.25))
	var fit := minf(usable.size.x / BAR_MIN_W, usable.size.y / float(BIG_SIZE.y + 20))
	return clampf(want, 1.0, maxf(1.0, fit))


## ウィンドウの大きさ（論理の px。並べるときはこちらを使う）
func _win_size() -> Vector2:
	return Vector2(get_window().size) / _ui


## 設定で拡大率を変えたとき：ウィンドウを置き直して並べ直す
func _apply_ui_scale() -> void:
	var open := _desk_open
	_desk_open = not open
	_set_desk(open)
	if not open:
		_place_window()
	_update_click_area.call_deferred()


func _inn_position() -> Vector2:
	var w := _win_size()
	if _desk_open:   # 大きな画面：下のボタンの段のすぐ上、まん中に開く
		return Vector2(round((w.x - INN_SIZE.x) / 2.0), w.y - MENU_H - 16 - INN_SIZE.y - 10)
	return Vector2(w.x - INN_SIZE.x - INN_MARGIN, w.y - INN_SIZE.y - 8)


func _build_ui() -> void:
	_build_big_bg()
	_scene = preload("res://scripts/inn_scene.gd").new()
	add_child(_scene)
	_scene3d = preload("res://scripts/voxel/scene3d.gd").new()
	_scene3d.visible = false
	_big_bg.add_child(_scene3d)
	_scene3d.setup(_scene)
	# 昼と夜：パソコンの時刻で景色の色を少しずつ変える（30秒ごと）
	var light_timer := Timer.new()
	light_timer.wait_time = 30.0
	light_timer.autostart = true
	light_timer.timeout.connect(_apply_daylight)
	add_child(light_timer)
	_apply_daylight.call_deferred()
	_scene.clicked.connect(_on_scene_clicked)
	_build_bar()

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

	# 宿のタブ：左にお金と宿のことのボタン、右に従業員の顔ぶれ。
	# 温泉（湯船・採掘）・従業員（雇用所・遠征・ペット）・記録（図鑑・日記・日誌）のボタンは、それぞれの下のタブへ
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(LEFT_WIDTH, 0)
	left.add_theme_constant_override("separation", 3)
	columns.add_child(left)

	var coin_row := HBoxContainer.new()
	left.add_child(coin_row)
	_coin_label = Label.new()
	_coin_label.add_theme_font_size_override("font_size", 22)
	_coin_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coin_row.add_child(_coin_label)
	_era_button = Button.new()
	_era_button.add_theme_font_size_override("font_size", 12)
	_era_button.tooltip_text = "代替わり：時代の目標と家訓"
	_era_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_era_button.pressed.connect(func(): _open_overlay(_era_panel, not _era_panel.visible))
	coin_row.add_child(_era_button)
	_auto_button = Button.new()
	_auto_button.add_theme_font_size_override("font_size", 12)
	_auto_button.tooltip_text = "オート：イベントや買い物を従業員に任せる"
	_auto_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auto_button.pressed.connect(func(): _open_overlay(_auto_panel, not _auto_panel.visible))
	coin_row.add_child(_auto_button)

	_rate_label = Label.new()
	left.add_child(_rate_label)

	_baths_row = HBoxContainer.new()   # 湯船は1つなので、数の四角はもう出さない（湯の質は文字で出す）
	_baths_row.visible = false
	left.add_child(_baths_row)

	# 次に建てる建物（全部建てたらしまう）
	_build_button = Button.new()
	_build_button.pressed.connect(func(): GameState.build(GameState.next_building()) if GameState.next_building() != "" else _open_overlay(_annex_panel, true))
	left.add_child(_build_button)

	# 宿のことのボタン：3つずつ2段
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 3)
	left.add_child(grid)
	_req_button = Button.new()
	_req_button.tooltip_text = "頼みごと：女将や村の衆、お客さんからの頼み"
	_req_button.pressed.connect(func(): _open_overlay(_req_panel, not _req_panel.visible))
	_ad_button = Button.new()
	_ad_button.tooltip_text = "宣伝：時代に合わせた宣伝で知名度を上げる"
	_ad_button.pressed.connect(func(): _open_overlay(_ad_panel, not _ad_panel.visible))
	_rating_button = Button.new()
	_rating_button.tooltip_text = "宿・温泉・料理の評価。改装・台所・足湯・内湯"
	_rating_button.pressed.connect(func(): _open_overlay(_rating_panel, not _rating_panel.visible))
	_skill_button = Button.new()
	_skill_button.tooltip_text = "宿スキル：評判ポイントで覚える"
	_skill_button.pressed.connect(func(): _set_skills_open(not _skill_panel.visible))
	var policy_button := Button.new()
	_policy_button = policy_button
	policy_button.text = "方針"
	policy_button.tooltip_text = "宿の方針と名物料理（★2から）"
	policy_button.pressed.connect(func(): _open_overlay(_policy_panel, not _policy_panel.visible))
	_rest_button = Button.new()
	_rest_button.tooltip_text = "あなたの作業と休憩。休むと宿がととのう"
	_rest_button.pressed.connect(func(): _open_overlay(_rest_panel, not _rest_panel.visible))
	for b in [_req_button, _ad_button, _rating_button, _skill_button, policy_button, _rest_button]:
		b.add_theme_font_size_override("font_size", 12)
		b.custom_minimum_size = Vector2(0, 28)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		grid.add_child(b)
	# あとから出てくるボタンには、一度押すまで右上に小さな「新」（はじめからあるボタンには付けない）
	for pair in [["req", _req_button], ["ad", _ad_button], ["skill", _skill_button], ["policy", policy_button]]:
		_add_new_mark(pair[1], pair[0])

	# --- 右：従業員の顔ぶれ ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	_staff_title = Label.new()
	_staff_title.clip_text = true
	_staff_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_child(_staff_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_staff_list = VBoxContainer.new()
	_staff_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_staff_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_staff_list)

	# ほかのタブに置くボタン（置き場所の画面を作るときに並べる）
	_upgrade_button = Button.new()
	_upgrade_button.pressed.connect(func(): GameState.buy_bath() if GameState.has_built("pool") else GameState.build("pool"))
	_drill_label = Label.new()
	_drill_label.add_theme_font_size_override("font_size", 13)
	_drill_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drill_label.clip_text = true
	_drill_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_drill_button = Button.new()
	_drill_button.pressed.connect(func(): GameState.start_drill() if not GameState.next_spring().is_empty() else GameState.upgrade_drill())
	_hire_button = Button.new()
	_hire_button.tooltip_text = "人を雇う・雇用所を広げる"
	_hire_button.pressed.connect(func(): _open_overlay(_office_panel, true) if GameState.has_built("office") else GameState.build("office"))
	_quest_button = Button.new()
	_quest_button.tooltip_text = "遠征：採掘と討伐のクエスト"
	_quest_button.pressed.connect(func(): _open_overlay(_quest_panel, true))
	_pet_button = Button.new()
	_pet_button.tooltip_text = "ペット：懐いた動物や迷い子を飼って、名前をつけてかわいがる"
	_pet_button.pressed.connect(func(): _open_overlay(_pet_panel, true))
	_journal_button = Button.new()
	_journal_button.pressed.connect(func(): _open_overlay(_journal_panel, true))
	_book_button = Button.new()
	_book_button.pressed.connect(func(): _open_overlay(_book_panel, true))
	_story_button = Button.new()
	_story_button.pressed.connect(func(): _open_story(true))

	_build_event_bar()
	_build_skill_panel()
	_build_equip_panel()
	_build_staff_skill_panel()
	_build_profile_panel()
	_build_office_panel()
	_build_rest_panel()
	_build_career_panel()
	_build_rating_panel()
	_build_era_panel()
	_build_quest_panel()
	_build_auto_panel()
	_build_journal_panel()
	_build_system_panel()
	_build_title_panel()
	_build_skin_panel()
	_build_shop_panel()
	_build_spring_panel()
	_build_policy_panel()
	_build_post_panel()
	_build_ad_panel()
	_build_pet_panel()
	_build_req_panel()
	_build_book_panel()
	_build_story_panel()
	_build_record_panel()
	_build_annex_panel()
	_build_opening_panel()
	_build_big_ui()
	var theme := _make_theme()
	for c in [_inn, _skill_panel, _equip_panel, _staff_skill_panel, _profile_panel, _office_panel, _rest_panel, _career_panel, _rating_panel, _era_panel, _quest_panel, _auto_panel, _journal_panel, _system_panel, _title_panel, _skin_panel, _shop_panel, _staff_hub, _spring_panel, _policy_panel, _post_panel, _ad_panel, _pet_panel, _req_panel, _book_panel, _story_panel, _open_panel, _record_panel, _annex_panel, _bar, _big_ui, _event_panel]:
		c.theme = theme
		c.z_index = UI_Z   # 景色（湯船の客・浮かぶ金額などは z_index が上がる）より手前に
	# 生成りの札・和紙の画面では、文字の影を付けない（影がにじんで読みにくくなる）
	var light := theme.duplicate() as Theme
	light.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	for p in [_journal_panel, _story_panel]:
		p.theme = light
	for n in ["Sign", "Status", "Goals", "Review"]:
		if _big_ui.has_node(n):
			_big_ui.get_node(n).theme = light
	_staff_hub.z_index = UI_Z + 1   # 名簿は画面いっぱいなので、お知らせの帯よりも手前に

	_notice_label = Label.new()
	_notice_label.add_theme_font_override("font", MENU_FONT)
	_notice_label.size = Vector2(INN_SIZE.x, 24)
	_notice_label.clip_text = true
	_notice_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_notice_label.modulate = Color(1, 1, 1, 0)
	_notice_label.z_index = UI_Z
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
	_equip_header.clip_text = true
	_equip_header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
	var I = GameState.Items
	var m: Dictionary = GameState.staff[_equip_target]
	_equip_portrait.texture = load(_portrait_path(m))
	var current: String = m.get("item", "")
	var now_name := "なし"
	if current != "":
		now_name = "%s（%s）" % [I.display_name(current), I.describe(current)]
	_equip_header.text = "%s（%s）の装備：%s" % [m["name"], m["role"], now_name]
	if current != "":
		var row := HBoxContainer.new()
		_equip_list.add_child(row)
		var off := _equip_row_button("外す", Color(1, 1, 1))
		off.pressed.connect(_on_equip_pressed.bind(""))
		row.add_child(off)
		row.add_child(_enhance_button(current, _equip_target))
	if GameState.items.is_empty():
		var empty := Label.new()
		empty.text = "持ち物はありません。おもてなし・動物の追い払い・源泉の掘り当てで手に入ります。"
		empty.add_theme_font_size_override("font_size", 13)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_equip_list.add_child(empty)
		return
	# ランクの高い順、同じなら強化の高い順
	var keys: Array = GameState.items.keys()
	keys.sort_custom(func(a, b):
		var pa: Dictionary = I.parse(a)
		var pb: Dictionary = I.parse(b)
		return pa["grade"] * 10 + pa["plus"] > pb["grade"] * 10 + pb["plus"])
	for key in keys:
		var n := int(GameState.items[key])
		var row := HBoxContainer.new()
		_equip_list.add_child(row)
		var grade: int = I.parse(key)["grade"]
		var b := _equip_row_button("%s ×%d　%s" % [I.display_name(key), n, I.describe(key)], I.GRADE_COLORS[grade])
		b.tooltip_text = "押すと装備する"
		b.pressed.connect(_on_equip_pressed.bind(key))
		row.add_child(b)
		row.add_child(_enhance_button(key, -1))
		if grade < I.GRADES.size() - 1:
			var c := Button.new()
			c.add_theme_font_size_override("font_size", 12)
			c.text = "合成 %d/%d" % [mini(GameState.combine_count(key), I.COMBINE_COUNT), I.COMBINE_COUNT]
			c.tooltip_text = "同じアイテム・同じランクを%dつで「%s」にする" % [I.COMBINE_COUNT, I.GRADES[grade + 1]]
			c.disabled = not GameState.can_combine(key)
			c.pressed.connect(func():
				var made: String = GameState.combine(key)
				if made != "":
					_show_notice("合成して「%s」ができました！" % I.display_name(made))
				_rebuild_equip_list())
			row.add_child(c)


func _equip_row_button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 13)
	if color != Color(1, 1, 1):
		b.add_theme_color_override("font_color", color.darkened(0.55))
	return b


## 強化ボタン（member_index >= 0 なら装備中の物）
func _enhance_button(key: String, member_index: int) -> Button:
	var I = GameState.Items
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 12)
	var plus: int = I.parse(key)["plus"]
	if plus >= I.MAX_PLUS:
		b.text = "強化 最大"
		b.disabled = true
		return b
	var cost: int = GameState.enhance_cost(key)
	b.text = "強化 %s円" % _format(cost)
	b.tooltip_text = "+%d にする（成功率 %d%%、失敗してもアイテムは無くならない）" % [plus + 1, int(I.PLUS_SUCCESS[plus] * 100)]
	b.disabled = GameState.coins < cost
	b.pressed.connect(func():
		var made: String = GameState.enhance(key, member_index)
		if made != "":
			_show_notice("強化成功！「%s」になりました" % I.display_name(made))
		else:
			_show_notice("強化に失敗しました……（アイテムはそのまま）")
		_rebuild_equip_list())
	return b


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
	var stats := Button.new()
	stats.text = "能力"
	stats.pressed.connect(func(): _open_profile(_staff_skill_target))
	header.add_child(stats)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_staff_skills(-1))
	header.add_child(back)

	_staff_tree = Control.new()
	_staff_tree.custom_minimum_size = Vector2(0, 134)
	_staff_tree.draw.connect(_draw_staff_tree)
	box.add_child(_staff_tree)

	var hint := Label.new()
	hint.text = "左から順に覚え、先で枝分かれします。技ポイントはレベルが1つ上がるごとに1つ"
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.7)
	box.add_child(hint)


## index 番目の従業員のスキル画面を開く（-1 で閉じる）
func _open_staff_skills(index: int) -> void:
	_staff_skill_target = index
	_staff_skill_hover = ""
	for c in _staff_tree.get_children():
		c.queue_free()
	_staff_skill_buttons.clear()
	if index >= 0 and index < GameState.staff.size():
		_staff_skill_portrait.texture = load(_portrait_path(GameState.staff[index]))
		var role: String = GameState.staff[index]["role"]
		for def in GameState.StaffSkills.tree(role):
			var b := Button.new()
			b.add_theme_font_size_override("font_size", 12)
			b.position = _tree_slot(def["id"])
			b.size = TREE_BUTTON
			b.clip_text = true
			b.tooltip_text = def["desc"]
			var id: String = def["id"]
			b.pressed.connect(func(): GameState.staff_learn(_staff_skill_target, id))
			b.mouse_entered.connect(func(): _staff_skill_hover = "%s：%s（%dポイント）" % [def["name"], def["desc"], def["cost"]]; _refresh_staff_skills())
			b.mouse_exited.connect(func(): _staff_skill_hover = ""; _refresh_staff_skills())
			_staff_tree.add_child(b)
			_staff_skill_buttons[id] = b
	_staff_tree.queue_redraw()
	_open_overlay(_staff_skill_panel, index >= 0)


func _refresh_staff_skills() -> void:
	_staff_skill_panel.position = _inn.position
	if not _staff_skill_panel.visible or _staff_skill_target >= GameState.staff.size():
		return
	var m: Dictionary = GameState.staff[_staff_skill_target]
	if _staff_skill_hover != "":
		_staff_skill_header.text = _staff_skill_hover
	else:
		_staff_skill_header.text = "%s（%s・Lv%d）の技　残り %dポイント" % [m["name"], m["role"], m["level"], GameState.StaffSkills.points_free(m)]
	for id in _staff_skill_buttons:
		var def := GameState.StaffSkills.get_def(id)
		var b: Button = _staff_skill_buttons[id]
		if m["skills"].has(id):
			b.text = "✓ %s" % def["name"]
			b.disabled = true
		else:
			b.text = "%s（%d）" % [def["name"], def["cost"]]
			b.disabled = not GameState.staff_can_learn(_staff_skill_target, id)
	_staff_tree.queue_redraw()


const TREE_BUTTON := Vector2(146, 28)
const TREE_COL_X := [0.0, 168.0, 336.0]

## 技の木の中の位置。id の末尾（_r / _a / _a1 …）で決める
func _tree_slot(id: String) -> Vector2:
	var tail := id.get_slice("_", id.get_slice_count("_") - 1)
	var y: float = {"r": 52.0, "a": 17.0, "b": 87.0, "a1": 0.0, "a2": 34.0, "b1": 70.0, "b2": 104.0}.get(tail, 0.0)
	var col := 0 if tail == "r" else (1 if tail.length() == 1 else 2)
	return Vector2(TREE_COL_X[col], y)


## 親と子をつなぐ線。覚えた技どうしは明るく
func _draw_staff_tree() -> void:
	if _staff_skill_target < 0 or _staff_skill_target >= GameState.staff.size():
		return
	var m: Dictionary = GameState.staff[_staff_skill_target]
	for def in GameState.StaffSkills.tree(m["role"]):
		if def["parent"] == "":
			continue
		var a := _tree_slot(def["parent"]) + Vector2(TREE_BUTTON.x, TREE_BUTTON.y / 2)
		var b := _tree_slot(def["id"]) + Vector2(0, TREE_BUTTON.y / 2)
		var lit: bool = m["skills"].has(def["id"])
		var color := Color(1.0, 0.85, 0.45) if lit else Color(1, 1, 1, 0.3)
		var mid := (a.x + b.x) / 2.0
		_staff_tree.draw_polyline(PackedVector2Array([a, Vector2(mid, a.y), Vector2(mid, b.y), b]), color, 3.0 if lit else 2.0)


## 能力・適性・特技の画面。従業員の詳細と、雇う前の候補の両方で使う
func _build_profile_panel() -> void:
	_profile_panel = Panel.new()
	_profile_panel.size = INN_SIZE
	_profile_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.24, 0.17, 0.14, 0.97)))
	_profile_panel.visible = false
	add_child(_profile_panel)

	_profile_portrait = _make_portrait_frame(_profile_panel)
	var box := VBoxContainer.new()
	box.position = Vector2(164, 8)
	box.size = INN_SIZE - Vector2(176, 16)
	box.add_theme_constant_override("separation", 4)
	_profile_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_profile_header = Label.new()
	_profile_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_header.clip_text = true
	_profile_header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(_profile_header)
	_profile_hire = Button.new()
	_profile_hire.pressed.connect(_on_profile_hire)
	header.add_child(_profile_hire)
	_profile_career = Button.new()
	_profile_career.text = "経歴・資格"
	_profile_career.pressed.connect(func(): _open_career(_profile_target))
	header.add_child(_profile_career)
	_profile_skill = Button.new()
	_profile_skill.pressed.connect(func(): _open_staff_skills(_profile_target))
	header.add_child(_profile_skill)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(_profile_back)
	header.add_child(back)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)

	# 左：5つの能力
	var stats := VBoxContainer.new()
	stats.custom_minimum_size = Vector2(196, 0)
	stats.add_theme_constant_override("separation", 2)
	body.add_child(stats)
	for s in GameState.StaffTraits.STATS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		stats.add_child(row)
		var name_label := Label.new()
		name_label.text = s
		name_label.custom_minimum_size = Vector2(34, 0)
		name_label.add_theme_font_size_override("font_size", 13)
		row.add_child(name_label)
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.35)
		bar.custom_minimum_size = Vector2(100, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		var fill := ColorRect.new()
		fill.size = Vector2(0, 10)
		bar.add_child(fill)
		var value := Label.new()
		value.add_theme_font_size_override("font_size", 13)
		row.add_child(value)
		_profile_stat_fill[s] = fill
		_profile_stat_text[s] = value
	_profile_combat = Label.new()
	_profile_combat.add_theme_font_size_override("font_size", 12)
	_profile_combat.modulate = Color(1, 1, 1, 0.8)
	_profile_combat.tooltip_text = "遠征の能力（攻撃・守りは討伐、掘る力は採掘、素早さで早く帰る）"
	_profile_combat.mouse_filter = Control.MOUSE_FILTER_PASS
	stats.add_child(_profile_combat)

	# 右：適性と特技
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	body.add_child(right)
	var apt_title := Label.new()
	apt_title.text = "役割（選ぶと付け替え）と適性"
	apt_title.add_theme_font_size_override("font_size", 12)
	apt_title.modulate = Color(1, 1, 1, 0.75)
	right.add_child(apt_title)
	_profile_role = OptionButton.new()
	_profile_role.add_theme_font_size_override("font_size", 13)
	_profile_role.fit_to_longest_item = false   # 長い選択肢で画面がはみ出さないように
	_profile_role.clip_text = true
	_profile_role.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_profile_role.custom_minimum_size = Vector2(240, 0)
	_profile_role.item_selected.connect(func(i):
		if not _filling_roles:
			_on_profile_role(_profile_role_list[i]))
	right.add_child(_profile_role)
	_profile_best = Label.new()
	_profile_best.add_theme_font_size_override("font_size", 12)
	_profile_best.clip_text = true
	_profile_best.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_child(_profile_best)
	var talent_title := Label.new()
	talent_title.text = "特技"
	talent_title.add_theme_font_size_override("font_size", 12)
	talent_title.modulate = Color(1, 1, 1, 0.75)
	right.add_child(talent_title)
	_profile_talents = VBoxContainer.new()
	_profile_talents.add_theme_constant_override("separation", 0)
	right.add_child(_profile_talents)

	_profile_hint = Label.new()
	_profile_hint.add_theme_font_size_override("font_size", 12)
	_profile_hint.modulate = Color(1, 1, 1, 0.7)
	_profile_hint.clip_text = true
	_profile_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_profile_hint)


## 能力の画面を開く。index は従業員の番号、負なら雇用所の候補（-1 が1人目）
func _open_profile(index: int) -> void:
	_profile_target = index
	var m := _profile_member()
	if m.is_empty():
		return
	_profile_portrait.texture = load(_portrait_path(m))
	for c in _profile_talents.get_children():
		c.queue_free()
	for id in m.get("talents", []):
		var def := GameState.StaffTraits.talent_def(id)
		var t := Label.new()
		t.text = "%s：%s" % [def["name"], def["desc"]]
		t.add_theme_font_size_override("font_size", 12)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(250, 0)
		_profile_talents.add_child(t)
	_open_overlay(_profile_panel, true)


## 戻る：候補なら雇用所へ、従業員なら宿の画面へ
func _profile_back() -> void:
	if _profile_target < 0:
		_open_overlay(_office_panel, true)
	else:
		_open_overlay(_profile_panel, false)


func _profile_member() -> Dictionary:
	if _profile_target < 0:
		var c := -_profile_target - 1
		return GameState.candidates[c] if c < GameState.candidates.size() else {}
	if _profile_target < GameState.staff.size():
		return GameState.staff[_profile_target]
	return {}


func _on_profile_role(role: String) -> void:
	if _profile_target < 0:
		_profile_member()["role"] = role   # 雇う前なら、どの役割で雇うか選べる
		_open_profile(_profile_target)
	else:
		GameState.staff_set_role(_profile_target, role)
		_open_profile(_profile_target)


func _on_profile_hire() -> void:
	if GameState.hire(-_profile_target - 1):
		_show_notice("%sを雇いました" % GameState.staff[GameState.staff.size() - 1]["name"])
		_open_overlay(_office_panel, true)


func _refresh_profile() -> void:
	_profile_panel.position = _inn.position
	if not _profile_panel.visible:
		return
	var m := _profile_member()
	if m.is_empty():
		_profile_back()
		return
	var traits = GameState.StaffTraits
	var candidate := _profile_target < 0
	if candidate:
		_profile_header.text = "雇える人：%s（%s）" % [m["name"], m["trait"]]
	else:
		_profile_header.text = "%s（%s・Lv%d・誕生日 %s%s）" % [m["name"], m["trait"], m["level"], GameState.birthday_text(m), "🎂" if GameState.is_birthday(m) else ""]
	_profile_hire.visible = candidate
	_profile_skill.visible = not candidate
	_profile_career.visible = not candidate
	if candidate:
		var full := GameState.staff.size() >= GameState.max_staff()
		var idx := -_profile_target - 1
		var missing: Array = GameState.hire_missing(m)
		if full:
			_profile_hire.text = "満員"
		elif not missing.is_empty():
			_profile_hire.text = "条件：%s" % "・".join(missing)
		else:
			_profile_hire.text = "雇う %s円" % _format(GameState.hire_cost(idx))
		_profile_hire.disabled = not GameState.can_hire(-_profile_target - 1)
	else:
		var pts: int = GameState.StaffSkills.points_free(m)
		_profile_skill.text = "技（%d）" % pts if pts > 0 else "技"
	for s in traits.STATS:
		var v: int = traits.stat(m, s)
		var r: String = traits.rank(v)
		var fill: ColorRect = _profile_stat_fill[s]
		fill.size = Vector2(100.0 * v / traits.STAT_MAX, 10)
		fill.color = _rank_color(r)
		var label: Label = _profile_stat_text[s]
		label.text = "%3d %s" % [v, r]
		label.add_theme_color_override("font_color", _rank_color(r))
	var cb := GameState.combat(m)
	_profile_combat.text = "攻撃%d 守り%d 素早さ%d 掘る%d" % [cb["attack"], cb["defense"], cb["speed"], cb["dig"]]
	_fill_role_options(m)
	# 向いている役割（雇える役割の中で上から3つ）
	var unlocked := GameState.unlocked_roles()
	unlocked.sort_custom(func(a, b): return traits.aptitude(m, a) > traits.aptitude(m, b))
	var best := []
	for r in unlocked.slice(0, 3):
		best.append("%s%s" % [r, traits.rank(traits.aptitude(m, r))])
	_profile_best.text = "向いている：" + "・".join(best)
	if candidate:
		_profile_hint.text = "能力は名前ごとに得意なものがあり、レベルが上がると伸びます。役割は雇う前に選べます"
	else:
		_profile_hint.text = _bond_text(m) + "役割を変えると技は覚え直し（使ったポイントは戻ります）。働き ×%.2f" % traits.aptitude_multiplier(m)


## 縁の一言（「♥ ○○と夫婦　」「縁：○○ 60　」）。なければ空
func _bond_text(m: Dictionary) -> String:
	var sp := GameState.spouse_of(m)
	if not sp.is_empty():
		return "♥ %sと夫婦　" % sp["name"]
	var best := GameState.best_bond(m)
	if best.is_empty() or float(best["bond"]) < 30.0:
		return ""
	return "縁：%s %d　" % [best["member"]["name"], int(best["bond"])]


## 雇用所：候補が並び、押すと能力の画面。ランクを上げると良い人が来る
func _build_office_panel() -> void:
	_office_panel = Panel.new()
	_office_panel.size = INN_SIZE
	_office_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.2, 0.24, 0.2, 0.97)))
	_office_panel.visible = false
	add_child(_office_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(12, 8)
	box.size = INN_SIZE - Vector2(24, 16)
	box.add_theme_constant_override("separation", 6)
	_office_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_office_header = Label.new()
	_office_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_office_header.clip_text = true
	_office_header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_office_header.add_theme_font_size_override("font_size", 16)
	_office_header.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	_office_header.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
	_office_header.add_theme_constant_override("outline_size", 4)
	header.add_child(_office_header)
	_office_upgrade = Button.new()
	_office_upgrade.pressed.connect(func(): GameState.upgrade_office())
	header.add_child(_office_upgrade)
	_office_reroll = Button.new()
	_office_reroll.tooltip_text = "今いる人を帰して、新しい人を呼ぶ"
	_office_reroll.pressed.connect(func(): GameState.reroll_candidates())
	header.add_child(_office_reroll)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_office_panel, false))
	header.add_child(back)

	_office_cards = HBoxContainer.new()
	_office_cards.add_theme_constant_override("separation", 8)
	_office_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_office_cards)

	_office_hint = Label.new()
	_office_hint.add_theme_font_size_override("font_size", 13)
	_office_hint.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	_office_hint.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
	_office_hint.add_theme_constant_override("outline_size", 4)
	_office_hint.clip_text = true
	_office_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_office_hint)


func _refresh_office() -> void:
	_office_panel.position = _inn.position
	if not _office_panel.visible:
		return
	var lv := GameState.office_level
	var mins := ceili(GameState.office_refresh_left / 60.0)
	_office_header.text = "雇用所 %s" % _star_text(lv)
	if lv >= GameState.OFFICE_MAX:
		_office_upgrade.text = "最高ランク"
		_office_upgrade.disabled = true
	else:
		_office_upgrade.text = "ランクを上げる %s円" % _format(GameState.office_upgrade_cost())
		_office_upgrade.disabled = not GameState.can_upgrade_office()
	_office_reroll.text = "入れ替え %s円" % _format(GameState.reroll_cost())
	_office_reroll.disabled = not GameState.can_reroll()
	var o := GameState.office()
	var hint := "%d分後に入れ替わり　並ぶ人数 %d人・能力 +%d・特技2つ %d%%" % [mins, o["slots"], o["stat_bonus"], int(o["two_talents"] * 100)]
	if lv < GameState.OFFICE_MAX:
		var n: Dictionary = GameState.OFFICE[lv]
		hint += "　→ 次：%d人・+%d・%d%%" % [n["slots"], n["stat_bonus"], int(n["two_talents"] * 100)]
	if not GameState.has_built("office"):
		hint = "雇用所はまだ建っていません（%s円で建てられます）　" % _format(GameState.build_cost("office")) + hint
	elif GameState.staff.size() >= GameState.max_staff():
		hint = ("全員そろいました（同じ人は来ません）　" if GameState.staff_all_here() else "満員です（湯の質を上げると雇える）　") + hint
	_office_hint.text = hint

	# 候補が変わったときだけカードを作り直す
	var key := ""
	key += "%d/%d/%d/%d|" % [GameState.stars(), GameState.springs.size(), GameState.hire_base_cost(), GameState.staff.size()]
	for c in GameState.candidates:
		key += "%s/%s/%s;" % [c["name"], c["role"], c["talents"]]
	if key == _office_shown:
		return
	_office_shown = key
	for c in _office_cards.get_children():
		c.queue_free()
	if GameState.candidates.is_empty():
		var none := Label.new()
		none.text = "いまは誰も来ていません。入れ替わりを待つか、新しい人を呼んでください"
		_office_cards.add_child(none)
	for i in GameState.candidates.size():
		_office_cards.add_child(_make_candidate_card(GameState.candidates[i], i))


## 雇用所に並ぶ1人ぶんのカード
func _make_candidate_card(m: Dictionary, i: int) -> Button:
	var traits = GameState.StaffTraits
	var card := Button.new()
	card.custom_minimum_size = Vector2(170, 0)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.tooltip_text = "押すと詳しい能力"
	card.pressed.connect(func(): _open_profile(-i - 1))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.position = Vector2(7, 5)
	col.size = Vector2(156, 132)
	col.add_theme_constant_override("separation", 0)
	card.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var face := TextureRect.new()
	face.texture = _face_texture(m)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.custom_minimum_size = Vector2(46, 46)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(face)
	var who := Label.new()
	var rare: bool = m.get("rare_role", "") != ""
	who.text = "%s %s\n%s%s %s" % [m["name"], "★".repeat(traits.rarity(m)), "◆" if rare else "", m["role"], traits.rank(traits.aptitude(m, m["role"]))]
	card.tooltip_text = "★%d・性格：%s（%s）・おすすめ配置：%s。押すと詳しい能力" % [traits.rarity(m), m.get("trait", "ふつう"), traits.personality(m)["desc"], GameState.POSTS[GameState.recommended_posts(m)[0][0]]["name"]]
	if m.get("lineage", "") != "":
		card.tooltip_text = "伝説の%s。押すと詳しい能力" % m["lineage"]
	_card_ink(who, 15, Color(0.5, 0.26, 0.0) if rare else CARD_INK)
	top.add_child(who)
	# 能力は高い順に3つ
	var order: Array = traits.STATS.duplicate()
	order.sort_custom(func(a, b): return traits.stat(m, a) > traits.stat(m, b))
	var line := ""
	for k in 3:
		line += "%s%s " % [order[k], traits.rank(traits.stat(m, order[k]))]
	var stats := Label.new()
	stats.text = line
	_card_ink(stats, 14, CARD_INK)
	col.add_child(stats)
	if m.get("lineage", "") != "":
		var kin := Label.new()
		kin.text = "◇" + m["lineage"]
		_card_ink(kin, 13, Color(0.42, 0.1, 0.34))
		col.add_child(kin)
	for name_ in traits.talent_names(m):
		var t := Label.new()
		t.text = "特技：" + name_   # ★はレア度に使うので、特技は言葉で
		_card_ink(t, 13, Color(0.5, 0.16, 0.04))
		col.add_child(t)
	# 雇う値段と雇用条件（レア度が高いほど高く、条件がつく）
	var price := Label.new()
	var missing: Array = GameState.hire_missing(m)
	var need := GameState.hire_need_text(m)
	if not missing.is_empty():
		price.text = "条件：%s" % "・".join(missing)
		_card_ink(price, 13, Color(0.6, 0.08, 0.06))
	else:
		price.text = "%s円%s" % [_format(GameState.hire_cost(i)), "（条件：%s 達成）" % need if need != "" else ""]
		_card_ink(price, 13, Color(0.1, 0.3, 0.12))
	col.add_child(price)
	return card


## カードの字：濃い墨色に、生成りの縁取りをつけて木目に負けないようにする
const CARD_INK := Color(0.16, 0.09, 0.04)


func _card_ink(l: Label, size: int, c: Color) -> void:
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.86, 0.9))
	l.add_theme_constant_override("outline_size", 4)


## 役割の選択肢を作り直す（選ばれているものと、雇用所のランクで増える役割）
func _fill_role_options(m: Dictionary) -> void:
	var traits = GameState.StaffTraits
	var key := "%s/%s/%d/%s/%s/%s" % [m["name"], m["role"], GameState.office_level, m["stats"], m.get("licenses", []), _career_ranks_key(m)]
	if _profile_role.get_meta("key", "") == key:
		return
	_profile_role.set_meta("key", key)
	_filling_roles = true
	_profile_role.clear()
	_profile_role_list = []
	var unlocked := GameState.unlocked_roles()
	var staff_member := _profile_target >= 0
	for role in GameState.Roles.names():
		var def: Dictionary = GameState.Roles.get_def(role)
		if def.get("advanced", false) and not staff_member:
			continue   # 上級職は雇う前には選べない
		if def.get("rare", false) and m.get("rare_role", "") != role:
			continue   # レア役割はその人だけ
		var i := _profile_role_list.size()
		_profile_role_list.append(role)
		if def.get("rare", false):
			_profile_role.add_item("◆%s（レア）適性%s（働き×%.2f）" % [role, traits.rank(traits.aptitude(m, role)), traits.aptitude_multiplier(m, role)])
		elif def.get("advanced", false):
			var missing: Array = GameState.missing_for_role(m, role)
			if missing.is_empty():
				var apt2: float = traits.aptitude(m, role)
				_profile_role.add_item("%s%s（%s）適性%s（働き×%.2f）" % [_tier_mark(def), role, _tier_name(def), traits.rank(apt2), traits.aptitude_multiplier(m, role)])
			else:
				_profile_role.add_item("%s%s（%s）要：%s" % [_tier_mark(def), role, _tier_name(def), "・".join(missing)])
				_profile_role.set_item_disabled(i, true)
		elif unlocked.has(role):
			var apt: float = traits.aptitude(m, role)
			_profile_role.add_item("%s　適性%s（働き×%.2f）" % [role, traits.rank(apt), traits.aptitude_multiplier(m, role)])
		else:
			_profile_role.add_item("%s　雇用所★%dで解放" % [role, def["unlock"]])
			_profile_role.set_item_disabled(i, true)
		_profile_role.set_item_tooltip(i, def["desc"])
		if role == m["role"]:
			_profile_role.select(i)
	_filling_roles = false


## 湯治の記録：あなたの作業と休憩
func _build_rest_panel() -> void:
	_rest_panel = Panel.new()
	_rest_panel.size = INN_SIZE
	_rest_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.18, 0.22, 0.27, 0.97)))
	_rest_panel.visible = false
	add_child(_rest_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(12, 8)
	box.size = INN_SIZE - Vector2(24, 16)
	box.add_theme_constant_override("separation", 6)
	_rest_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_rest_header = Label.new()
	_rest_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_rest_header)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_rest_panel, false))
	header.add_child(back)

	_rest_body = Label.new()
	_rest_body.add_theme_font_size_override("font_size", 13)
	_rest_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_rest_body)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_rest_take = Button.new()
	_rest_take.text = "一息つく（いまから休憩）"
	_rest_take.pressed.connect(func(): Rhythm.take_break(); _open_overlay(_rest_panel, false))
	row.add_child(_rest_take)
	var nudge_label := Label.new()
	nudge_label.text = "声をかけるまで"
	nudge_label.add_theme_font_size_override("font_size", 12)
	row.add_child(nudge_label)
	_rest_nudge = OptionButton.new()
	_rest_nudge.add_theme_font_size_override("font_size", 12)
	for m in Rhythm.NUDGE_CHOICES:
		_rest_nudge.add_item("%d分" % m if m > 0 else "かけない")
	_rest_nudge.select(maxi(0, Rhythm.NUDGE_CHOICES.find(Rhythm.nudge_min)))
	_rest_nudge.item_selected.connect(func(i): Rhythm.set_nudge_min(Rhythm.NUDGE_CHOICES[i]))
	row.add_child(_rest_nudge)

	var hint := Label.new()
	hint.text = "マウスを%d分動かさないと休憩。戻ると「ととのい」で収入 ×%.1f（10分＋休んだ分、最大%d分）" % [int(Rhythm.BREAK_MIN), Rhythm.TOTONOI_MULT, int(Rhythm.TOTONOI_BASE_MIN + Rhythm.BREAK_CAP_MIN)]
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.7)
	hint.clip_text = true
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(hint)

	Rhythm.nudged.connect(func(m): _show_notice("%d分がんばりましたね。そろそろ一息どうですか（休むと宿がととのいます）" % m))
	Rhythm.break_ended.connect(_on_break_ended)


func _on_break_ended(minutes: int, totonoi_min: int) -> void:
	if totonoi_min > 0:
		_show_notice("おかえりなさい。%d分休んで、ととのいました！ %d分間 収入 ×%.1f" % [minutes, totonoi_min, Rhythm.TOTONOI_MULT])
	_refresh()


func _refresh_rest() -> void:
	if Rhythm.on_break:
		_rest_button.text = "休憩%d分" % int(Rhythm.break_sec / 60.0)
	elif Rhythm.totonoi_left > 0.0:
		_rest_button.text = "♨%d分" % ceili(Rhythm.totonoi_left / 60.0)   # ととのい中（短く出して、帳場の幅に収める）
	else:
		_rest_button.text = "作業%d分" % int(Rhythm.work_sec / 60.0)
	_rest_panel.position = _inn.position
	if not _rest_panel.visible:
		return
	var today := Rhythm.today_record()
	_rest_header.text = "湯治の記録　あなたもこの宿のお客さんです"
	var now := ""
	if Rhythm.on_break:
		now = "いまは休憩中（%d分）" % int(Rhythm.break_sec / 60.0)
	else:
		now = "いまは作業中（続けて %d分）" % int(Rhythm.work_sec / 60.0)
	if Rhythm.totonoi_left > 0.0:
		now += "　♨ ととのい中：あと%d分 収入 ×%.1f" % [ceili(Rhythm.totonoi_left / 60.0), Rhythm.TOTONOI_MULT]
	_rest_body.text = "%s\n今日の作業 %d時間%d分　・　休憩 %d回\n休憩をとれた日が %d日 続いています" % [
		now, int(today["work"]) / 3600, int(today["work"]) / 60 % 60, int(today["breaks"]), Rhythm.streak_days()]
	_rest_take.disabled = Rhythm.on_break


func _tier_mark(def: Dictionary) -> String:
	return "★★" if int(def.get("tier", 2)) >= 3 else "★"


func _tier_name(def: Dictionary) -> String:
	return "最上級職" if int(def.get("tier", 2)) >= 3 else "上級職"


func _career_ranks_key(m: Dictionary) -> String:
	var out := ""
	for r in m.get("career", {}):
		out += "%s%d" % [r, GameState.career_rank(m, r)]
	return out


## 職歴と資格の画面
func _build_career_panel() -> void:
	_career_panel = Panel.new()
	_career_panel.size = INN_SIZE
	_career_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.22, 0.2, 0.16, 0.97)))
	_career_panel.visible = false
	add_child(_career_panel)
	_career_portrait = _make_portrait_frame(_career_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(164, 8)
	box.size = INN_SIZE - Vector2(176, 16)
	box.add_theme_constant_override("separation", 4)
	_career_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_career_header = Label.new()
	_career_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_career_header.clip_text = true
	_career_header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(_career_header)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_profile(_career_target))
	header.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	box.add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(170, 0)
	body.add_child(left)
	var t1 := Label.new()
	t1.text = "職歴"
	t1.add_theme_font_size_override("font_size", 12)
	t1.modulate = Color(1, 1, 1, 0.75)
	left.add_child(t1)
	_career_list = Label.new()
	_career_list.add_theme_font_size_override("font_size", 12)
	left.add_child(_career_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var t2 := Label.new()
	t2.text = "資格（押すと勉強を始める）"
	t2.add_theme_font_size_override("font_size", 12)
	t2.modulate = Color(1, 1, 1, 0.75)
	right.add_child(t2)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_license_list = VBoxContainer.new()
	_license_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_license_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_license_list)
	for id in GameState.Licenses.all():
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 12)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.set_meta("id", id)
		b.pressed.connect(func(): GameState.start_study(_career_target, id))
		_license_list.add_child(b)

	_career_hint = Label.new()
	_career_hint.add_theme_font_size_override("font_size", 12)
	_career_hint.modulate = Color(1, 1, 1, 0.75)
	_career_hint.clip_text = true
	_career_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_career_hint)



func _open_career(index: int) -> void:
	if index < 0 or index >= GameState.staff.size():
		return
	_career_target = index
	_career_portrait.texture = load(_portrait_path(GameState.staff[index]))
	_open_overlay(_career_panel, true)


func _refresh_career() -> void:
	_career_panel.position = _inn.position
	if not _career_panel.visible or _career_target >= GameState.staff.size():
		return
	var m: Dictionary = GameState.staff[_career_target]
	var L = GameState.Licenses
	var apt: Dictionary = m.get("study_apt", {})
	_career_header.text = "%s（%s・Lv%d）　得意◎%s　苦手×%s" % [m["name"], m["role"], m["level"], L.FAMILIES.get(apt.get("good", ""), {}).get("name", "-"), L.FAMILIES.get(apt.get("bad", ""), {}).get("name", "-")]
	# 職歴：長い順
	var roles: Array = m["career"].keys()
	roles.sort_custom(func(a, b): return m["career"][a] > m["career"][b])
	var lines := []
	for r in roles.slice(0, 6):
		var rank: int = GameState.career_rank(m, r)
		lines.append("%s　%s（%.1f時間）%s" % [r, GameState.Roles.CAREER_RANKS[rank]["name"], m["career"][r] / 3600.0, "◀" if r == m["role"] else ""])
	_career_list.text = "\n".join(lines)
	for b in _license_list.get_children():
		var id: String = b.get_meta("id")
		var def: Dictionary = L.get_def(id)
		var block: String = GameState.study_block(_career_target, id)
		if m["licenses"].has(id):
			b.text = "✓ %s：%s" % [def["name"], def["desc"]]
			b.disabled = true
		elif m["study"].get("id", "") == id:
			b.text = "勉強中 %s（あと%d分）" % [def["name"], ceili(m["study"]["left"] / 60.0)]
			b.disabled = true
		else:
			var mins := int(L.study_sec(m, id) / 60.0)
			var fit_mark: String = {1: "◎", -1: "×", 0: ""}[L.fit(m, id)]
			b.text = "%s%s　%s円・%d分・合格%d%%%s" % [fit_mark, def["name"], _format(def["cost"]), mins, int(L.pass_chance(m, id) * 100), "" if block == "" else "（%s）" % block]
			b.disabled = block != ""
		b.tooltip_text = def["desc"]
		if def.get("rare", false):
			b.add_theme_color_override("font_color", Color(0.62, 0.38, 0.05))
			b.text = "◆" + b.text
	var cur: int = GameState.career_rank(m, m["role"])
	var next_text := ""
	if cur + 1 < GameState.Roles.CAREER_RANKS.size():
		var nxt: Dictionary = GameState.Roles.CAREER_RANKS[cur + 1]
		next_text = "　次の「%s」まで あと%.1f時間" % [nxt["name"], (nxt["sec"] - m["career"].get(m["role"], 0.0)) / 3600.0]
	_career_hint.text = "いまの役割の職歴：%s（働き +%d%%）%s" % [GameState.Roles.CAREER_RANKS[cur]["name"], int(GameState.Roles.CAREER_RANKS[cur]["power"] * 100), next_text]


func _rank_color(r: String) -> Color:
	match r:
		"S":
			return Color(1.0, 0.82, 0.3)
		"A":
			return Color(0.6, 0.9, 0.55)
		"B":
			return Color(0.95, 0.9, 0.8)
		"C":
			return Color(0.75, 0.72, 0.68)
	return Color(0.6, 0.55, 0.52)


func _set_skills_open(open: bool) -> void:
	_open_overlay(_skill_panel, open)


## 宿パネルの上に重ねる画面（スキル・装備・評価）を1つだけ開く。open=false で閉じる
func _open_overlay(panel: Panel, open: bool) -> void:
	for p in [_skill_panel, _equip_panel, _rating_panel, _staff_skill_panel, _profile_panel, _office_panel, _rest_panel, _career_panel, _era_panel, _quest_panel, _auto_panel, _journal_panel, _system_panel, _title_panel, _skin_panel, _shop_panel, _staff_hub, _spring_panel, _policy_panel, _post_panel, _ad_panel, _pet_panel, _req_panel, _book_panel, _story_panel, _open_panel, _record_panel, _annex_panel]:
		p.visible = open and p == panel
	if _desk_open and panel != null:
		var hub := _tab_panel(_tab)
		if open:
			for t in TABS:   # 景色の建物から開いたときも、下のボタンを合わせる
				if _tab_panel(t["id"]) == panel:
					_tab = t["id"]
		elif panel == hub:
			_tab = "inn"   # タブの画面を閉じたら、宿のタブ（いつもの画面）に戻る
		elif hub != null:   # 従業員・お店などから開いた画面を閉じたら、その画面へ戻る
			_open_overlay(hub, true)
			return
	# 画面を閉じたら、大きな画面なら「宿」を選んでいるときだけ宿場のパネルを、景色だったなら小さな宿場を出す
	_inn.visible = not open and _desk_open and _tab == "inn"
	_bar.visible = not open and not _desk_open
	_update_click_area()
	_refresh()


## 宿場を開く／閉じる（閉じると景色が主役で、下に小さな宿場だけ）
func _set_desk(open: bool) -> void:
	_tab = "inn" if open else ""   # 大きな画面は、はじめから宿のタブを開いておく（1回押す手間をはぶく）
	if _desk_open != open:
		_desk_open = open
		var win := get_window()
		if open:
			var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			_ui = _ui_scale_for(usable)
			win.content_scale_factor = _ui
			win.size = Vector2i(mini(int(BIG_SIZE.x * _ui), usable.size.x), mini(int(BIG_SIZE.y * _ui), usable.size.y))
			win.position = usable.end - win.size   # 画面の右下に広げる
		else:
			_place_window()
	_open_overlay(null, false)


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
	_rating_header.clip_text = true
	header.add_child(_rating_header)
	var policy_button := Button.new()
	policy_button.text = "方針・名物"
	policy_button.tooltip_text = "宿の方針（★%dから）と名物料理（台所を広げると）" % GameState.Policies.UNLOCK_STARS
	policy_button.pressed.connect(func(): _open_overlay(_policy_panel, true))
	header.add_child(policy_button)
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
		else:   # 温泉の行：足湯 → 内湯をつくる
			button.pressed.connect(func(): GameState.build_bath("uchiyu" if GameState.ashiyu else "ashiyu"))
		row.add_child(button)
		_rating_rows[key] = {"bar": bar, "label": label, "button": button}

	_garden_label = Label.new()
	_garden_label.add_theme_font_size_override("font_size", 12)
	box.add_child(_garden_label)
	var hint := Label.new()
	hint.text = "3つの合計で★が決まり、★1つごとに収入 +5%。近道は低い順に上げること"
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.7)
	box.add_child(hint)


# ---------------------------------------------------------------- 代替わり

## 功績の見せ方（家訓の候補の下に出す）
const FEAT_TEXT := {
	"welcomed": "客を%d人もてなした", "springs": "源泉を%d本掘り当てた", "digs": "採掘に%d回成功",
	"chased": "動物を%d回追い払った", "hunts": "討伐に%d回成功", "licenses": "資格を%d個とった",
	"hires": "%d人雇った", "baths": "湯の質をLv%dに上げた", "earned": "%s円稼いだ", "kitchen": "台所を%d段広げた",
	"totonoi": "%d回ととのった", "levels": "従業員のレベルが合わせて%d上がった",
}


## 「初代」「二代目」…
func _gen_name(n: int) -> String:
	const KANJI := ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
	if n <= 1:
		return "初代"
	return "%s代目" % (KANJI[n] if n < KANJI.size() else str(n))


func _feat_text(key: String, v: float) -> String:
	var f: String = FEAT_TEXT.get(key, key + " %d")
	return f % _format(v) if key == "earned" else f % int(v)


func _build_era_panel() -> void:
	_era_panel = Panel.new()
	_era_panel.size = INN_SIZE
	_era_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.24, 0.17, 0.2, 0.97)))
	_era_panel.visible = false
	add_child(_era_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(12, 8)
	box.size = INN_SIZE - Vector2(24, 16)
	box.add_theme_constant_override("separation", 2)
	_era_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_era_header = Label.new()
	_era_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_era_header.clip_text = true
	_era_header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(_era_header)
	_era_tab_era = Button.new()
	_era_tab_era.text = "時代"
	_era_tab_era.toggle_mode = true
	_era_tab_era.pressed.connect(func(): _set_era_page(_era_page_era))
	header.add_child(_era_tab_era)
	_era_tab_hist = Button.new()
	_era_tab_hist.text = "年表"
	_era_tab_hist.toggle_mode = true
	_era_tab_hist.pressed.connect(func(): _set_era_page(_era_page_hist))
	header.add_child(_era_tab_hist)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_era_panel, false))
	header.add_child(back)

	# --- 時代のページ ---
	_era_page_era = VBoxContainer.new()
	_era_page_era.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_era_page_era.add_theme_constant_override("separation", 0)
	box.add_child(_era_page_era)
	_era_desc = Label.new()
	_era_desc.add_theme_font_size_override("font_size", 12)
	_era_desc.modulate = Color(1, 1, 1, 0.75)
	_era_desc.clip_text = true
	_era_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_era_page_era.add_child(_era_desc)
	for _i in 3:
		var row := HBoxContainer.new()
		_era_page_era.add_child(row)
		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.95, 0.75, 0.35)
		fill.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		bar.custom_minimum_size = Vector2(150, 12)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 12)
		row.add_child(label)
		_era_rows.append({"bar": bar, "label": label})
	var t := Label.new()
	t.text = "伝説にする人（最大%d人。次の代から子や孫が雇用所に来る）" % GameState.Eras.MAX_LEGENDS
	t.add_theme_font_size_override("font_size", 12)
	t.modulate = Color(1, 1, 1, 0.75)
	_era_page_era.add_child(t)
	var legend_scroll := ScrollContainer.new()
	legend_scroll.custom_minimum_size = Vector2(0, 30)
	legend_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_era_page_era.add_child(legend_scroll)
	_era_legend_row = HBoxContainer.new()
	_era_legend_row.add_theme_constant_override("separation", 4)
	legend_scroll.add_child(_era_legend_row)
	var bottom := HBoxContainer.new()
	_era_page_era.add_child(bottom)
	_era_note = Label.new()
	_era_note.add_theme_font_size_override("font_size", 12)
	_era_note.modulate = Color(1, 1, 1, 0.75)
	_era_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_era_note.clip_text = true
	_era_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bottom.add_child(_era_note)
	_era_succeed = Button.new()
	_era_succeed.pressed.connect(func(): _set_era_page(_era_page_story))
	bottom.add_child(_era_succeed)

	# --- この代の歴史のページ（代を譲るとき、家訓を選ぶ前に） ---
	_era_page_story = VBoxContainer.new()
	_era_page_story.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_era_page_story.add_theme_constant_override("separation", 4)
	box.add_child(_era_page_story)
	var ss := ScrollContainer.new()
	ss.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ss.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_era_page_story.add_child(ss)
	_story_label = Label.new()
	_story_label.add_theme_font_size_override("font_size", 12)
	_story_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ss.add_child(_story_label)
	var sb := HBoxContainer.new()
	_era_page_story.add_child(sb)
	var snote := Label.new()
	snote.text = "この代の歴史は年表に残ります。次の代に何を残しますか"
	snote.add_theme_font_size_override("font_size", 12)
	snote.modulate = Color(1, 1, 1, 0.7)
	snote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb.add_child(snote)
	var sback := Button.new()
	sback.text = "やめる"
	sback.pressed.connect(func(): _set_era_page(_era_page_era))
	sb.add_child(sback)
	var snext := Button.new()
	snext.text = "残す家訓を選ぶ"
	snext.pressed.connect(func(): _set_era_page(_era_page_rule))
	sb.add_child(snext)

	# --- 家訓を選ぶページ（代を譲るとき） ---
	_era_page_rule = VBoxContainer.new()
	_era_page_rule.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_era_page_rule.add_theme_constant_override("separation", 4)
	box.add_child(_era_page_rule)
	var rt := Label.new()
	rt.text = "時代の遺産を1つ選び、家訓を1つ選んでください（家訓を選ぶと代を譲ります）"
	rt.add_theme_font_size_override("font_size", 12)
	rt.clip_text = true
	rt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_era_page_rule.add_child(rt)
	_heir_row = HBoxContainer.new()
	_heir_row.add_theme_constant_override("separation", 6)
	_era_page_rule.add_child(_heir_row)
	_rule_cards = HBoxContainer.new()
	_rule_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rule_cards.add_theme_constant_override("separation", 8)
	_era_page_rule.add_child(_rule_cards)
	var rb := HBoxContainer.new()
	_era_page_rule.add_child(rb)
	var rnote := Label.new()
	rnote.text = "お金・湯の質・従業員などは最初から。家訓・時代の遺産・伝説・年表は残ります"
	rnote.add_theme_font_size_override("font_size", 12)
	rnote.modulate = Color(1, 1, 1, 0.7)
	rnote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rb.add_child(rnote)
	var cancel := Button.new()
	cancel.text = "やめる"
	cancel.pressed.connect(func(): _set_era_page(_era_page_era))
	rb.add_child(cancel)

	# --- 年表のページ ---
	_era_page_hist = VBoxContainer.new()
	_era_page_hist.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_era_page_hist)
	var hs := ScrollContainer.new()
	hs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_era_page_hist.add_child(hs)
	_hist_label = Label.new()
	_hist_label.add_theme_font_size_override("font_size", 12)
	_hist_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hist_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hs.add_child(_hist_label)

	GameState.succeeded.connect(func(gen, rule): _show_notice("%sに宿を譲りました。家訓「%s」と「%s」を残し、時代は「%s」へ" % [_gen_name(gen), rule.get("name", ""), GameState.Heirlooms.get_def(str(GameState.heirlooms.back()["id"])).get("name", ""), GameState.era()["name"]]))
	_set_era_page(_era_page_era)


func _set_era_page(page: VBoxContainer) -> void:
	if (page == _era_page_rule or page == _era_page_story) and not GameState.era_goal_met():
		page = _era_page_era
	for p in [_era_page_era, _era_page_story, _era_page_rule, _era_page_hist]:
		p.visible = p == page
	_era_tab_era.button_pressed = page != _era_page_hist
	_era_tab_hist.button_pressed = page == _era_page_hist
	_rule_shown = ""
	_refresh_era()


func _on_rule_chosen(id: String) -> void:
	var picks := _era_legend_pick.duplicate()
	if GameState.succeed(id, picks, _heir_pick):
		_era_legend_pick = []
		_heir_pick = ""
		_era_legend_shown = ""
		_set_era_page(_era_page_era)
		_open_overlay(_era_panel, false)
		_show_opening()   # 新しい代は最初の泉から


func _toggle_legend(i: int) -> void:
	if _era_legend_pick.has(i):
		_era_legend_pick.erase(i)
	elif _era_legend_pick.size() < GameState.Eras.MAX_LEGENDS:
		_era_legend_pick.append(i)
	_era_legend_shown = ""
	_refresh_era()


## 家訓の候補のカード
## 時代の遺産の札：その時代ならではの品3つ。押した物が残る（選ばなければ1つ目）
func _fill_heir_row() -> void:
	for c in _heir_row.get_children():
		c.queue_free()
	var head := Label.new()
	head.text = "時代の遺産："
	head.add_theme_font_size_override("font_size", 12)
	_heir_row.add_child(head)
	var heirs := GameState.heirloom_choices()
	if not heirs.any(func(h): return h["id"] == _heir_pick):
		_heir_pick = heirs[0]["id"]
	for h in heirs:
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = h["id"] == _heir_pick
		b.text = "%s%s（%s）" % ["◉" if b.button_pressed else "○", h["name"], h["desc"]]
		b.add_theme_font_size_override("font_size", 11)
		b.focus_mode = Control.FOCUS_NONE
		var hid: String = h["id"]
		b.pressed.connect(func(): _heir_pick = hid; _refresh_era())
		_heir_row.add_child(b)


func _make_rule_card(id: String, feats: Dictionary) -> Button:
	var d := GameState.Eras.kakun_def(id)
	var card := Button.new()
	card.custom_minimum_size = Vector2(196, 0)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.pressed.connect(func(): _on_rule_chosen(id))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.position = Vector2(8, 6)
	col.size = Vector2(180, 100)
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	var n := GameState.rule_count(id)
	var title := Label.new()
	title.text = "「%s」%s" % [d["name"], "（%d回目）" % (n + 1) if n > 0 else ""]
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.45, 0.12, 0.1))
	col.add_child(title)
	var desc := Label.new()
	desc.text = d["desc"]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(180, 0)
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color(0.25, 0.17, 0.12))
	col.add_child(desc)
	var why := Label.new()
	var fk: String = d["feat"]
	var fv := float(feats.get("earned_yen" if fk == "earned" else fk, 0.0))
	why.text = "功績：" + _feat_text(fk, fv)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.custom_minimum_size = Vector2(180, 0)
	why.add_theme_font_size_override("font_size", 11)
	why.add_theme_color_override("font_color", Color(0.55, 0.38, 0.2))
	col.add_child(why)
	return card


func _refresh_era() -> void:
	var era := GameState.era()
	_era_button.text = "%s・%s" % [_gen_name(GameState.generation), era["name"]]
	if GameState.era_goal_met():
		_era_button.text += " ✦"
	_era_panel.position = _inn.position
	if not _era_panel.visible:
		return
	_era_header.text = "%s　%s「%s」　家訓 %d" % [_gen_name(GameState.generation), era["name"], era["title"], GameState.house_rules.size()]

	if _era_page_era.visible:
		_era_desc.text = era["desc"] + "。この時代の目標："
		var prog := GameState.era_progress()
		for i in prog.size():
			var p: Dictionary = prog[i]
			var row: Dictionary = _era_rows[i]
			row["bar"].value = 100.0 * clampf(p["have"] / maxf(p["need"], 1.0), 0.0, 1.0)
			var have := _format(p["have"]) if i == 2 else str(int(p["have"]))
			var need := _format(p["need"]) if i == 2 else str(int(p["need"]))
			row["label"].text = "%s%s　%s / %s" % ["✓ " if p["done"] else "", p["label"], have, need]
			row["label"].modulate = Color(0.75, 1, 0.7) if p["done"] else Color.WHITE
		_era_legend_pick = _era_legend_pick.filter(func(i): return i < GameState.staff.size())
		var key := "%s|%s|%s" % [_era_legend_pick, GameState.staff.map(func(m): return m["name"]), GameState.spouses]
		if key != _era_legend_shown:
			_era_legend_shown = key
			for c in _era_legend_row.get_children():
				c.queue_free()
			for i in GameState.staff.size():
				var m: Dictionary = GameState.staff[i]
				var b := Button.new()
				b.add_theme_font_size_override("font_size", 12)
				var on := _era_legend_pick.has(i)
				var sp := GameState.spouse_of(m)
				b.text = "%s%s（%s）%s" % ["◆" if on else "", m["name"], m["role"], "♥" if not sp.is_empty() else ""]
				b.tooltip_text = "%sと夫婦：次の代に2人の子が来る" % sp["name"] if not sp.is_empty() else "次の代に弟子が来る"
				if on:
					b.add_theme_color_override("font_color", Color(0.62, 0.38, 0.05))
				b.pressed.connect(func(): _toggle_legend(i))
				_era_legend_row.add_child(b)
			if GameState.staff.is_empty():
				var none := Label.new()
				none.text = "従業員がいません"
				none.add_theme_font_size_override("font_size", 12)
				_era_legend_row.add_child(none)
		var met := GameState.era_goal_met()
		var next_name: String = GameState.Eras.era(GameState.generation + 1)["name"]
		if GameState.is_last_era():
			next_name = "もう一度「%s」" % era["name"]
		_era_succeed.disabled = not met
		_era_succeed.text = "代を譲る → %s（この代の歴史を見る）" % next_name
		var legends: Array = GameState.legends.map(func(l): return l["name"])
		_era_note.text = "伝説：%s　（伝説は弟子を残す。♥夫婦なら2人の子）" % ("、".join(legends) if not legends.is_empty() else "まだいない")
	elif _era_page_story.visible:
		var title := "%s「%s」の歴史" % [_gen_name(GameState.generation), GameState.display_inn_name()]
		_story_label.text = title + "\n" + "\n".join(GameState.generation_story())
	elif _era_page_rule.visible:
		var choices := GameState.rule_choices()
		var key := str(choices) + str(GameState.house_rules.size()) + _heir_pick
		if key != _rule_shown:
			_rule_shown = key
			_fill_heir_row()
			for c in _rule_cards.get_children():
				c.queue_free()
			var feats := GameState.all_feats()
			for id in choices:
				_rule_cards.add_child(_make_rule_card(id, feats))
	else:
		_hist_label.text = _history_text()


## 年表：代々の家訓の効き目と、各代の記録
func _history_text() -> String:
	var lines := ["宿の名前：%s" % GameState.display_inn_name()]
	if GameState.house_rules.is_empty():
		lines.append("まだ家訓はありません。代を譲るときに、その代の功績から1つ選んで残せます。")
	else:
		var counts := {}
		for r in GameState.house_rules:
			counts[r["id"]] = int(counts.get(r["id"], 0)) + 1
		var parts := []
		for id in counts:
			var d := GameState.Eras.kakun_def(id)
			parts.append("「%s」%s（%s）" % [d["name"], "×%d" % counts[id] if counts[id] > 1 else "", d["desc"]])
		lines.append("代々の家訓：" + "　".join(parts))
	if not GameState.heirlooms.is_empty():
		var hs := []
		for o in GameState.heirlooms:
			var hd := GameState.Heirlooms.get_def(str(o["id"]))
			hs.append("%s（%s・%s）" % [hd.get("name", "?"), o.get("era", ""), hd.get("desc", "")])
		lines.append("時代の遺産：" + "　".join(hs))
	for h in GameState.history:
		var rule := GameState.Eras.kakun_def(str(h.get("rule", "")))
		var legends: Array = h.get("legends", [])
		lines.append("%s・%s　%s円　★%d・源泉%d　家訓「%s」%s" % [
			_gen_name(int(h["generation"])), h.get("era", ""), _format(float(h.get("earned", 0))),
			int(h.get("stars", 0)), int(h.get("springs", 0)), rule.get("name", "―"),
			"　伝説：" + "、".join(legends) if not legends.is_empty() else ""])
		for ev in h.get("events", []):
			lines.append("　・" + str(ev))
	lines.append("%s・%s（いま）" % [_gen_name(GameState.generation), GameState.era()["name"]])
	# 泉質図鑑（代を越えて残る）
	var sps := []
	for sp in GameState.SPRINGS:
		sps.append(sp["name"] if GameState.spring_book.has(sp["id"]) else "？？？")
	lines.append("泉質図鑑（%d/%d）：%s" % [GameState.spring_book.size(), GameState.SPRINGS.size(), "、".join(sps)])
	lines.append("湯のブレンド（%d/%d）：%s" % [GameState.blend_book_count(), GameState.Blends.RECIPES.size(), _blend_book_names()])
	# 宿帳と蔵（代を越えて残る）
	var names := []
	for g in GameState.Famous.GUESTS:
		names.append(g["name"] if GameState.guestbook.has(g["id"]) else "？？？")
	lines.append("宿帳（名物客 %d/%d）：%s" % [GameState.guestbook.size(), GameState.Famous.GUESTS.size(), "、".join(names)])
	if not GameState.keepsakes.is_empty():
		var ks := []
		for k in GameState.keepsakes:
			ks.append("%s%s" % [k["name"], "✓" if k.get("found", false) else ""])
		lines.append("蔵の忘れ物：" + "、".join(ks) + "（✓は後の時代の客が気づいた物）")
	return "\n".join(lines)


# ---------------------------------------------------------------- 日誌

func _build_journal_panel() -> void:
	_journal_panel = Panel.new()
	_journal_panel.size = INN_SIZE
	_journal_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.96, 0.92, 0.84, 0.98)))
	_journal_panel.visible = false
	add_child(_journal_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 8)
	box.size = INN_SIZE - Vector2(28, 16)
	box.add_theme_constant_override("separation", 4)
	_journal_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "宿の日誌　留守番日誌と、遠征の土産話"
	title.add_theme_color_override("font_color", Color(0.3, 0.2, 0.14))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := Button.new()
	back.text = "閉じる"
	back.pressed.connect(func(): _open_overlay(_journal_panel, false))
	header.add_child(back)
	_journal_text = RichTextLabel.new()
	_journal_text.bbcode_enabled = true
	_journal_text.scroll_active = true
	_journal_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_journal_text.add_theme_font_size_override("normal_font_size", 13)
	_journal_text.add_theme_color_override("default_color", Color(0.25, 0.17, 0.12))
	box.add_child(_journal_text)


func _on_journal_added(e: Dictionary) -> void:
	if e.get("rare", false):
		_show_notice("✦ " + str(e["text"]) + "（日誌）")


func _refresh_journal() -> void:
	var n := GameState.journal_unread
	_journal_button.text = "日誌 %d" % n if n > 0 else "日誌"
	_journal_button.modulate = Color(1, 0.85, 0.4) if GameState.journal_has_rare() else Color.WHITE
	_journal_panel.position = _inn.position
	if not _journal_panel.visible:
		return
	var unread := GameState.journal_unread
	if unread > 0 or _journal_shown != GameState.journal.size():
		_journal_shown = GameState.journal.size()
		var lines := []
		for i in GameState.journal.size():
			var e: Dictionary = GameState.journal[i]
			var when := Time.get_datetime_string_from_unix_time(int(e["t"]) + _tz_offset(), true).substr(5, 11).replace("-", "/")
			var text := str(e["text"]).replace("[", "［").replace("]", "］")
			if e.get("rare", false):
				text = "[color=#b0700a][b]✦ %s[/b][/color]" % text
			if i < unread:
				text = "[color=#c8463a]●[/color] " + text
			lines.append("[color=#9a8270]%s[/color]　%s" % [when, text])
		if lines.is_empty():
			lines.append("まだ何も書かれていません。従業員の出来事や遠征の土産話がここにたまります。")
		_journal_text.text = "\n".join(lines)
		GameState.read_journal()


## 日誌の時刻をこのPCの時刻にする
func _tz_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


# ---------------------------------------------------------------- オート

func _build_auto_panel() -> void:
	_auto_panel = Panel.new()
	_auto_panel.size = INN_SIZE
	_auto_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.17, 0.22, 0.24, 0.97)))
	_auto_panel.visible = false
	add_child(_auto_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(12, 8)
	box.size = INN_SIZE - Vector2(24, 16)
	box.add_theme_constant_override("separation", 4)
	_auto_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_auto_master = CheckButton.new()
	_auto_master.text = "オート（従業員におまかせ）"
	_auto_master.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_master.toggled.connect(func(on): GameState.set_auto("", on))
	header.add_child(_auto_master)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_auto_panel, false))
	header.add_child(back)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 0)
	box.add_child(grid)
	for k in GameState.AUTO_KINDS:
		var d: Dictionary = GameState.AUTO_KINDS[k]
		var cb := CheckBox.new()
		cb.text = d["name"] + ("（%s）" % d["desc"] if d["desc"] != "" else "")
		cb.add_theme_font_size_override("font_size", 12)
		cb.custom_minimum_size = Vector2(300, 0)
		cb.clip_text = true
		cb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var kind: String = k
		cb.toggled.connect(func(on): GameState.set_auto(kind, on))
		grid.add_child(cb)
		_auto_checks[k] = cb

	var hint := Label.new()
	hint.text = "自分で押すと報酬は満額。オートでも、押したいときはいつでも押せます"
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.7)
	box.add_child(hint)


func _refresh_auto() -> void:
	_auto_button.text = "オート" if GameState.auto_mode else "手動"
	_auto_button.modulate = Color(0.75, 1, 0.75) if GameState.auto_mode else Color.WHITE
	_auto_panel.position = _inn.position
	if not _auto_panel.visible:
		return
	_auto_master.set_pressed_no_signal(GameState.auto_mode)
	for k in _auto_checks:
		var cb: CheckBox = _auto_checks[k]
		cb.set_pressed_no_signal(bool(GameState.auto.get(k, GameState.AUTO_KINDS[k]["default"])))
		cb.disabled = not GameState.auto_mode


# ---------------------------------------------------------------- 遠征

func _build_quest_panel() -> void:
	_quest_panel = Panel.new()
	_quest_panel.size = INN_SIZE
	_quest_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.2, 0.2, 0.26, 0.97)))
	_quest_panel.visible = false
	add_child(_quest_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(12, 8)
	box.size = INN_SIZE - Vector2(24, 16)
	box.add_theme_constant_override("separation", 4)
	_quest_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "遠征　従業員を送り出して、採掘や討伐をしてもらう"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(title)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_quest_panel, false))
	header.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	box.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(250, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_quest_list = VBoxContainer.new()
	_quest_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_quest_list)
	for d in GameState.Quests.LIST:
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 12)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.toggle_mode = true
		var id: String = d["id"]
		b.set_meta("id", id)
		b.pressed.connect(func(): _quest_selected = id; _quest_party_shown = ""; _refresh_quests())
		_quest_list.add_child(b)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	body.add_child(right)
	_quest_desc = Label.new()
	_quest_desc.add_theme_font_size_override("font_size", 12)
	_quest_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_quest_desc)
	var party_scroll := ScrollContainer.new()
	party_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	party_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(party_scroll)
	_quest_party_row = HFlowContainer.new()
	_quest_party_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_party_row.add_theme_constant_override("h_separation", 3)
	_quest_party_row.add_theme_constant_override("v_separation", 2)
	party_scroll.add_child(_quest_party_row)
	_quest_estimate = Label.new()
	_quest_estimate.add_theme_font_size_override("font_size", 12)
	_quest_estimate.clip_text = true
	_quest_estimate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_child(_quest_estimate)
	var go_row := HBoxContainer.new()
	right.add_child(go_row)
	_quest_repeat = CheckBox.new()
	_quest_repeat.text = "くり返す"
	_quest_repeat.add_theme_font_size_override("font_size", 12)
	_quest_repeat.tooltip_text = "帰ってきたら、同じ顔ぶれで自動でまた出発する"
	_quest_repeat.toggled.connect(func(on): GameState.set_quest_repeat(_quest_selected, on))
	go_row.add_child(_quest_repeat)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go_row.add_child(spacer)
	_quest_go = Button.new()
	_quest_go.pressed.connect(_on_quest_go)
	go_row.add_child(_quest_go)

	_quest_log = Label.new()
	_quest_log.add_theme_font_size_override("font_size", 12)
	_quest_log.modulate = Color(1, 1, 1, 0.75)
	_quest_log.clip_text = true
	_quest_log.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_quest_log)



func _quest_result_text(r: Dictionary) -> String:
	var t := "%s：%s　%s円" % [r.get("name", ""), "成功！" if r.get("ok", false) else "うまくいかず", _format(float(r.get("coins", 0)))]
	if str(r.get("item", "")) != "":
		t += "・%s" % r["item"]
	return t


func _on_quest_go() -> void:
	if not GameState.quest_running(_quest_selected).is_empty():
		GameState.recall_quest(_quest_selected)
	elif GameState.start_quest(_quest_selected, _quest_pick, _quest_repeat.button_pressed):
		_quest_pick = []
	_quest_party_shown = ""
	_refresh_quests()


func _toggle_quest_member(i: int) -> void:
	if _quest_pick.has(i):
		_quest_pick.erase(i)
	elif _quest_pick.size() < GameState.Quests.PARTY_MAX:
		_quest_pick.append(i)
	_quest_party_shown = ""
	_refresh_quests()


func _quest_left_text(e: Dictionary) -> String:
	var left := maxf(0.0, float(e["ends_at"]) - Time.get_unix_time_from_system())
	return "あと%d分" % ceili(left / 60.0)


func _refresh_quests() -> void:
	var n := GameState.expeditions.size()
	_quest_button.text = "遠征中 %d" % n if n > 0 else "遠征"
	_quest_panel.position = _inn.position
	if not _quest_panel.visible:
		return
	var Q = GameState.Quests
	for b in _quest_list.get_children():
		var d: Dictionary = Q.get_def(b.get_meta("id"))
		var running := GameState.quest_running(d["id"])
		var open := GameState.quest_unlocked(d)
		var state := ""
		if not running.is_empty():
			state = "（%s）" % _quest_left_text(running)
		elif not open:
			state = "（★%dで行ける）" % d["stars"]
		b.text = "%s %s %d分%s" % ["⛏" if d["type"] == "dig" else "⚔", d["name"], d["min"], state]
		b.button_pressed = d["id"] == _quest_selected
		b.disabled = not open
		b.modulate = Color(0.75, 1, 0.75) if not running.is_empty() else Color.WHITE

	var def: Dictionary = Q.get_def(_quest_selected)
	var run := GameState.quest_running(_quest_selected)
	if def["type"] == "hunt":
		_quest_desc.text = "%s。敵の体力 %d・攻撃 %d。お金 %s円%s" % [def["desc"], def["hp"], def["atk"], _format(def["coins"]), "・肉" if int(def.get("meat", 0)) > 0 else ""]
	else:
		_quest_desc.text = "%s。岩の硬さ %d。お金 %s円・アイテムが出やすい" % [def["desc"], def["hard"], _format(def["coins"])]

	# 顔ぶれ：遠征中ならその人たち、そうでなければ選ぶボタン
	_quest_pick = _quest_pick.filter(func(i): return i < GameState.staff.size() and not GameState.is_away(GameState.staff[i]))
	var key := "%s|%s|%s|%s" % [_quest_selected, _quest_pick, GameState.staff.map(func(m): return m["name"] + str(GameState.is_away(m))), run.get("party", [])]
	if key != _quest_party_shown:
		_quest_party_shown = key
		for c in _quest_party_row.get_children():
			c.queue_free()
		if not run.is_empty():
			var l := Label.new()
			l.text = "出かけている人：" + "、".join(run["party"])
			l.add_theme_font_size_override("font_size", 12)
			_quest_party_row.add_child(l)
		else:
			for i in GameState.staff.size():
				var m: Dictionary = GameState.staff[i]
				var b := Button.new()
				b.add_theme_font_size_override("font_size", 12)
				var away := GameState.is_away(m)
				var on := _quest_pick.has(i)
				var cb := GameState.combat(m)
				var main_v: float = cb["attack"] + cb["defense"] if def["type"] == "hunt" else cb["dig"]
				b.text = "%s%s %d" % ["◆" if on else "", m["name"], int(main_v)]
				b.tooltip_text = "%s　攻撃%d 守り%d 素早さ%d 掘る%d" % [m["role"], cb["attack"], cb["defense"], cb["speed"], cb["dig"]]
				b.disabled = away
				if on:
					b.add_theme_color_override("font_color", Color(0.62, 0.38, 0.05))
				b.pressed.connect(func(): _toggle_quest_member(i))
				_quest_party_row.add_child(b)
			if GameState.staff.is_empty():
				var none := Label.new()
				none.text = "従業員がいません"
				none.add_theme_font_size_override("font_size", 12)
				_quest_party_row.add_child(none)

	var members := []
	if not run.is_empty():
		members = GameState._members_by_name(run["party"])
	else:
		for i in _quest_pick:
			members.append(GameState.staff[i])
	if members.is_empty():
		_quest_estimate.text = "最大%d人まで選べます。出ている人は宿で働きません" % Q.PARTY_MAX
	else:
		var est := GameState.quest_estimate(_quest_selected, members)
		var power := "攻撃 %d / %d・守り %d / %d" % [est["attack"], def["hp"], est["defense"], def["atk"]] if def["type"] == "hunt" else "掘る力 %d / %d" % [est["dig"], def["hard"]]
		_quest_estimate.text = "成功 %d%%・約%d分・%s" % [int(est["chance"] * 100), ceili(est["sec"] / 60.0), power]
	_quest_repeat.set_pressed_no_signal(bool(run.get("repeat", _quest_repeat.button_pressed)))
	if not run.is_empty():
		_quest_go.text = "呼び戻す（%s）" % _quest_left_text(run)
		_quest_go.disabled = false
	else:
		_quest_go.text = "出発"
		_quest_go.disabled = not GameState.can_start_quest(_quest_selected, _quest_pick)
	_quest_log.text = "最近：" + ("　".join(GameState.quest_log.slice(0, 3).map(func(r): return _quest_result_text(r))) if not GameState.quest_log.is_empty() else "まだ遠征に出ていません")


func _star_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(5 - n)


func _refresh_rating() -> void:
	var st := GameState.stars()
	_rating_button.text = "評価★%d" % st
	_rating_panel.position = _inn.position
	if not _rating_panel.visible:
		return
	var total := GameState.param_inn() + GameState.param_onsen() + GameState.param_food()
	var next_text := ""
	if st < 5:
		next_text = "・次の★まで あと%d" % (GameState.STAR_STEPS[st - 1] - total)
	var sp := GameState.star_progress()
	var how := {"inn": "宿", "onsen": "温泉", "food": "料理"}
	if st < 5:
		next_text += "・近道：" + "→".join((sp["order"] as Array).map(func(k): return how[k]))
	_rating_header.text = "宿の評価 %s（合計 %d）%s" % [_star_text(st), total, next_text]
	var rows := {
		"inn": [GameState.param_inn(), "客がよく来る（イベント間隔 ×%.2f）" % GameState.inn_gap_multiplier(), "改装する（%s 円）" % _format(GameState.inn_upgrade_cost()), GameState.inn_upgrade_cost()],
		"onsen": [GameState.param_onsen(), "収入 ×%.2f（湯の質・源泉・湯番で上がる）" % GameState.onsen_multiplier(),
			"足湯をつくる（%s 円）" % _format(GameState.ashiyu_cost()) if not GameState.ashiyu else ("内湯をつくる（%s 円）" % _format(GameState.uchiyu_cost()) if not GameState.uchiyu else ""),
			GameState.ashiyu_cost() if not GameState.ashiyu else GameState.uchiyu_cost()],
		"food": [GameState.param_food(), "客の報酬 ×%.2f　%s" % [GameState.food_multiplier(), _ingredient_text()], "台所を広げる（%s 円）" % _format(GameState.kitchen_upgrade_cost()), GameState.kitchen_upgrade_cost()],
	}
	for key in rows:
		var r: Dictionary = _rating_rows[key]
		var v: Array = rows[key]
		r["bar"].value = v[0]
		r["label"].text = "%d　%s" % [v[0], v[1]]
		r["button"].visible = v[2] != ""
		if v[2] != "":
			r["button"].text = v[2]
			r["button"].disabled = GameState.coins < v[3]
	_rating_rows["onsen"]["button"].tooltip_text = "足湯：客 +6%（晴れの日は +10%）・温泉の評価 +6／内湯：入浴料 +10%（雨の日は +18%）・温泉の評価 +6。その代だけ"
	var gs := GameState.garden_stage()
	var nxt := "" if gs >= GameState.GARDEN.size() else "　次は%s（あと%d%%）" % [GameState.GARDEN[gs]["name"], int(100.0 * (1.0 - GameState.garden_work / float(GameState.GARDEN[gs]["at"])))]
	_garden_label.text = "庭：%s（宿の評価 +%d・客 +%d%%）%s　庭師 %d人%s" % [GameState.garden_name(), gs * GameState.GARDEN_RATING, gs, nxt, GameState.gardeners(), "（庭師がいると早く育つ）" if GameState.gardeners() == 0 else ""]
	_garden_label.text += "　足湯%s・内湯%s" % ["◯" if GameState.ashiyu else "－", "◯" if GameState.uchiyu else "－"]


## 倉庫の食材（とる人がいないものは出さない）
func _ingredient_text() -> String:
	var parts := []
	for id in GameState.Roles.INGREDIENTS:
		var have := float(GameState.ingredients.get(id, 0.0))
		if have >= 1.0 or GameState.role_sum("produce_" + id) > 0.0:
			parts.append("%s%d" % [GameState.Roles.INGREDIENTS[id]["name"], int(have)])
	if parts.is_empty():
		return "（台所・料理人で上がる。農家・漁師などが食材をとると更に）"
	return "食材：" + " ".join(parts)


func _refresh_skills() -> void:
	var free_pts := GameState.reputation_free()
	_skill_button.text = "スキル%d" % free_pts if free_pts > 0 else "スキル"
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
	if _desk_open:
		_layout_big()
		return
	_scene.scale = Vector2.ONE
	_scene.position = Vector2.ZERO
	_scene.wide = false
	_scene._deck.visible = false   # 帯の画面には山がないので、見張り台は出さない
	_big_bg.visible = false
	_big_ui.visible = false
	_set_scene3d(false)
	_scene.place(Vector2(_inn.position.x - 16, _win_size().y - 8))
	_bar.position = Vector2(_inn.position.x, _win_size().y - BAR_SIZE.y - 8)
	var panel_top := _bar.position.y if _bar.visible else _inn.position.y
	_event_panel.position = Vector2(_inn.position.x, panel_top - EVENT_HEIGHT - EVENT_GAP)
	_notice_label.position = _event_panel.position - Vector2(0, 24)
	_notice_label.size = Vector2(INN_SIZE.x, 24)
	_notice_label.remove_theme_stylebox_override("normal")

	# クリックできる範囲（＝Windowsでは描かれる範囲）を、景色・宿パネル・イベント帯・お知らせを囲む1つの多角形にする。
	# この外側は透明で、クリックは後ろのアプリに抜ける。
	var bottom := _win_size().y
	var top := panel_top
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
	for i in pts.size():   # クリックの範囲はウィンドウの本当のピクセルで渡す
		pts[i] *= _ui
	DisplayServer.window_set_mouse_passthrough(pts)


func _refresh() -> void:
	_coin_label.text = "%s 円" % _format(GameState.coins)
	_rate_label.text = "1分で約 %s 円　・　%s" % [_format(GameState.rate() * 60.0), "湯の質 Lv%d" % GameState.baths if GameState.has_built("pool") else "宿場だけ（温泉はまだ）"]
	var best := GameState.best_spring_name()
	if best != "":
		_rate_label.text += "　・　%s" % best
	_refresh_drill()

	var cost := GameState.bath_cost()
	_upgrade_button.text = "湯の質を上げる（%s 円）" % _format(cost)
	_upgrade_button.disabled = not GameState.can_buy_bath()
	_upgrade_button.tooltip_text = "湯で働く人の体力の合計 %d / %d が要ります" % [GameState.bath_power(), GameState.bath_need()]
	if GameState.bath_power() < GameState.bath_need():
		_upgrade_button.text = "湯の質：湯の人の体力 %d / %d" % [GameState.bath_power(), GameState.bath_need()]
	if not GameState.has_built("pool"):   # はじめは宿場だけ：まず温泉を作る
		_upgrade_button.text = "温泉を作る（%s 円）" % _format(GameState.build_cost("pool"))
		_upgrade_button.disabled = not GameState.can_build("pool")

	_skill_button.visible = GameState.shows("deep")   # 宿スキルは2代目から
	var nb := GameState.next_building()
	_build_button.disabled = false
	if nb == "":   # 宿場・温泉・雇用所・お土産屋がそろったら、景色の空き地に建てる施設（普請）へ
		var n := 0
		for d in GameState.Annexes.LIST:
			if GameState.annex_lock(d["id"]) == "":
				n += 1
		_build_button.text = "普請（建てられる施設 %d）" % n if n > 0 else "普請（施設を建てる）"
	if nb != "":
		_build_button.text = "%s（%s 円）" % [{"pool": "温泉を作る", "office": "雇用所を建てる", "shop": "お土産屋を建てる"}.get(nb, nb), _format(GameState.build_cost(nb))]
		_build_button.disabled = not GameState.can_build(nb)
	if not GameState.has_built("office"):
		_hire_button.text = "雇用所を建てる（%s 円）" % _format(GameState.build_cost("office"))
		_hire_button.disabled = not GameState.can_build("office")
	elif GameState.staff.size() >= GameState.max_staff():
		_hire_button.text = "雇用所（満員）"
		_hire_button.disabled = false
	else:
		_hire_button.text = "雇用所（%d人）" % GameState.candidates.size()
		_hire_button.disabled = false

	_refresh_baths()
	_refresh_staff()
	_refresh_skills()
	_refresh_rating()
	_refresh_staff_skills()
	_refresh_profile()
	_refresh_office()
	_refresh_rest()
	_refresh_career()
	_refresh_era()
	_refresh_quests()
	_refresh_auto()
	_refresh_journal()
	_refresh_system()
	_refresh_bar()
	_refresh_big()
	_refresh_skins()
	_refresh_shop()
	_refresh_spring()
	_refresh_policy()
	_refresh_posts()
	_refresh_ads()
	_refresh_pets()
	_refresh_requests()
	_refresh_book()
	_refresh_story()
	_refresh_event()
	_refresh_record()
	_refresh_annex()


func _refresh_drill() -> void:
	var target := GameState.next_spring()
	if not GameState.has_built("pool"):
		_drill_button.visible = false
		_drill_label.text = "採掘：温泉を作ると掘れるようになります"
		return
	if target.is_empty():
		var deeper := GameState.next_spring_any()
		_drill_button.visible = false
		if deeper.is_empty():
			_drill_label.text = "採掘：すべての源泉を掘り当てた"
		elif float(deeper["depth"]) > GameState.era_depth():
			_drill_label.text = "採掘：この時代は%dmまで（次の%sは%dm。次の時代で掘れる）" % [int(GameState.era_depth()), deeper["name"], int(deeper["depth"])]
		else:
			_drill_label.text = "採掘機 Lv%d：%dmまで（次の%sは%dm）" % [GameState.drill_level, int(GameState.depth_cap()), deeper["name"], int(deeper["depth"])]
			_drill_button.visible = true
			_drill_button.text = "採掘機を強化（%s 円）" % _format(GameState.drill_upgrade_cost())
			_drill_button.disabled = not GameState.can_upgrade_drill()
		return
	var left := int(target["depth"] - GameState.depth)
	if GameState.drilling:
		var sec := int(left / GameState.drill_speed())
		_drill_label.text = "採掘中（採掘機 Lv%d）：%sまであと%dm（約%d分）" % [GameState.drill_level, target["name"], left, ceili(sec / 60.0)]
		_drill_button.visible = false
	else:
		_drill_label.text = "次の源泉：%s（%dm）・採掘機 Lv%d" % [target["name"], int(target["depth"]), GameState.drill_level]
		_drill_button.visible = true
		_drill_button.text = "掘る（%s 円）" % _format(GameState.spring_cost(target))
		_drill_button.disabled = not GameState.can_start_drill()


func _refresh_event() -> void:
	var def := Events.current()
	var has_event := not def.is_empty() and not _title_panel.visible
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
	var pic := "res://art/placeholder/event_%s.png" % def.get("pic", Events.active["id"])
	if ResourceLoader.exists(pic):
		_event_picture.texture = load(pic)
	_event_label.text = "%s（あと%d秒）" % [def["title"], left]
	if def.has("line"):
		_event_label.text += "\n「%s」" % def["line"]
	var auto_left := Events.auto_left()
	if auto_left > 0.0 and (kind == "guest" or (kind == "animal" and Events.can_chase())):
		_event_label.text += "　%d秒後おまかせ" % ceili(auto_left)
	_welcome_button.visible = kind == "guest"
	_chase_button.visible = kind == "animal"
	_feed_button.visible = kind == "animal" and not def.get("no_feed", false)
	if kind == "animal":
		var need := int(def.get("need_staff", 0))
		_chase_button.disabled = not Events.can_chase()
		_chase_button.tooltip_text = "従業員が%d人以上（「怪力」の人なら1人）いると追い払える" % need if need > 0 else ""
		var id: String = Events.active["id"]
		_feed_button.text = "餌をあげる %d/%d（%s 円）" % [int(Events.tame.get(id, 0)), Events.tame_goal(), _format(Events.feed_cost())]
		_feed_button.disabled = not Events.can_feed()


func _on_event_ended(def: Dictionary, result: String) -> void:
	var animal: String = def.get("name", "")
	match result:
		"welcomed":
			_show_notice("おもてなしをして、お客さんが喜んでくれました")
		"auto":
			if def["kind"] == "guest":
				_show_notice("従業員がおもてなしをしてくれました（オート）")
			else:
				_show_notice("従業員が%sを追い払ってくれました（オート）" % animal)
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
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.custom_minimum_size = Vector2(22, 22)
		row.add_child(face)
		var index := _staff_list.get_child_count()
		var text := Button.new()   # 押すと能力の画面
		text.flat = true
		text.alignment = HORIZONTAL_ALIGNMENT_LEFT
		text.add_theme_font_size_override("font_size", 13)
		text.add_theme_color_override("font_color", Color(0.97, 0.93, 0.85))
		text.add_theme_color_override("font_hover_color", Color(1.0, 0.85, 0.5))
		text.add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.5))
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.clip_text = true
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.tooltip_text = "能力・適性・特技を見る"
		text.pressed.connect(func(): _open_profile(index))
		row.add_child(text)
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
		skill.visible = GameState.shows("deep")   # 技と装備は2代目から見せる
		var gear: Button = _staff_list.get_child(i).get_child(3)
		gear.visible = GameState.shows("deep")
		var it: String = m.get("item", "")
		gear.text = GameState.Items.display_name(it) if it != "" else "装備"
		gear.tooltip_text = GameState.Items.describe(it) if it != "" else "アイテムを装備する"
		var face: TextureRect = _staff_list.get_child(i).get_child(0)
		var look := "%s/%s" % [m["name"], m["role"]]
		if face.get_meta("look", "") != look:   # 役割が変わると服が変わる
			face.set_meta("look", look)
			face.texture = _face_texture(m)
			face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var row: Button = _staff_list.get_child(i).get_child(1)
		var apt: String = GameState.StaffTraits.rank(GameState.StaffTraits.aptitude(m, m["role"]))
		row.text = "%s　%s%s　Lv%d（%d%%）" % [m["name"], m["role"], apt, m["level"], progress]
		if GameState.is_away(m):
			row.text = "%s　遠征中" % m["name"]


func _show_offline_notice() -> void:
	if GameState.offline_earned < 1.0 or GameState.offline_away >= GameState.OFFLINE_JOURNAL_SEC:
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


# ---------------------------------------------------------------- 景色と小さな宿場

func _build_bar() -> void:
	_bar = Panel.new()
	_bar.size = BAR_SIZE
	_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.32, 0.22, 0.17, 0.92)))
	add_child(_bar)

	var row := HBoxContainer.new()
	row.position = Vector2(14, 4)
	row.size = BAR_SIZE - Vector2(28, 8)
	row.add_theme_constant_override("separation", 12)
	_bar.add_child(row)

	var money := VBoxContainer.new()
	money.custom_minimum_size = Vector2(190, 0)
	money.add_theme_constant_override("separation", 0)
	row.add_child(money)
	_bar_coins = Label.new()
	_bar_coins.add_theme_font_size_override("font_size", 20)
	money.add_child(_bar_coins)
	_bar_info = Label.new()
	_bar_info.add_theme_font_size_override("font_size", 11)
	_bar_info.modulate = Color(1, 1, 1, 0.8)
	_bar_info.clip_text = true
	_bar_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bar_info.custom_minimum_size = Vector2(190, 0)
	money.add_child(_bar_info)

	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.15)
	sep.custom_minimum_size = Vector2(1, 0)
	row.add_child(sep)

	var step := VBoxContainer.new()
	step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step.add_theme_constant_override("separation", -2)
	row.add_child(step)
	var who := Label.new()
	who.text = "女将より：次にやること"
	who.add_theme_font_size_override("font_size", 10)
	who.add_theme_color_override("font_color", Color(1.0, 0.62, 0.5))
	step.add_child(who)
	_bar_step = Label.new()
	_bar_step.add_theme_font_size_override("font_size", 15)
	_bar_step.clip_text = true
	_bar_step.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bar_step.custom_minimum_size = Vector2(120, 0)
	step.add_child(_bar_step)
	_bar_sub = Label.new()
	_bar_sub.add_theme_font_size_override("font_size", 11)
	_bar_sub.modulate = Color(1, 1, 1, 0.75)
	_bar_sub.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY   # 長いときは2行に折り返して、全文を出す
	_bar_sub.max_lines_visible = 2
	_bar_sub.add_theme_constant_override("line_spacing", -2)
	_bar_sub.custom_minimum_size = Vector2(120, 0)
	step.add_child(_bar_sub)

	_bar_action = Button.new()
	_bar_action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar_action.pressed.connect(func(): _do_step(_bar_step_action))
	row.add_child(_bar_action)
	var desk := Button.new()
	desk.text = "宿場 ▲"
	desk.tooltip_text = "宿場を開く（宿の建物をクリックしても開きます）"
	desk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	desk.pressed.connect(_set_desk.bind(true))
	row.add_child(desk)


func _refresh_bar() -> void:
	if not _bar.visible:
		return
	_bar_coins.text = "♨ %s 円" % _format(GameState.coins)
	var info := "1分で約%s円・★%d・%s" % [_format(GameState.rate() * 60.0), GameState.stars(), "オート" if GameState.auto_mode else "手動"]
	var rumor := GameState.rumor_text()
	if rumor != "":
		info += "・噂「%s」" % rumor
	if GameState.fame >= 1.0:
		info += "・知名度%d" % int(GameState.fame)
	_bar_info.text = info
	var st := GameState.next_step()
	_bar_step.text = st["text"]
	_bar_sub.text = st["sub"]
	_bar_step_action = st["action"]
	_bar_action.visible = st["button"] != ""
	_bar_action.text = st["button"]
	_bar_action.disabled = st["action"] == "drill" and not GameState.can_start_drill() or st["action"] == "bath" and not GameState.can_buy_bath() \
		or str(st["action"]).begins_with("build_") and not GameState.can_build(str(st["action"]).trim_prefix("build_"))


## 女将の「次にやること」のボタン
func _do_step(action: String) -> void:
	match action:
		"drill":
			GameState.start_drill()
		"drill_up":
			GameState.upgrade_drill()
		"build_pool", "build_office", "build_shop":
			GameState.build(action.trim_prefix("build_"))
		"bath":
			GameState.buy_bath()
		"office":
			_open_overlay(_office_panel, true)
		"journal":
			_open_overlay(_journal_panel, true)
		"quest":
			_open_overlay(_quest_panel, true)
		"era":
			_open_overlay(_era_panel, true)
		"rest":
			GameState.rest_spring()
		"spring":
			_open_overlay(_spring_panel, true)
		"posts":
			if not GameState.raid.is_empty():   # 襲撃の知らせから来たら、防衛の所を開く
				_post_sel = "defense"
				_post_shown = ""
			_open_overlay(_post_panel, true)
		"ads":
			_open_overlay(_ad_panel, true)
		"requests":
			_open_overlay(_req_panel, true)
		"pets":
			_open_overlay(_pet_panel, true)
		"annex":
			_open_overlay(_annex_panel, true)
		"policy":
			_open_overlay(_policy_panel, true)
		"rating":
			_open_overlay(_rating_panel, true)


## 景色の建物をクリックしたとき
func _on_scene_clicked(what: String) -> void:
	if _title_panel.visible or _open_panel.visible:
		return
	if what == "empty":   # 景色の何もない所を押したら、真ん中の枠をしまって景色を見せる（もう一度タブを押せば出る）
		if _desk_open and _tab != "":
			_tab = ""
			_open_overlay(null, false)
		return
	_drag_from = Vector2.INF   # 建物などを押したときは、景色を動かさない
	if not _desk_open:
		_set_desk(true)   # 帯のときは、まず大きな画面に広げる
	match what:
		"inn":
			_set_desk(true)
			_tab = "inn"   # のれんを押したら宿場（宿）を開く（もう開いていても閉じない）
			_open_overlay(null, false)
		"office":
			_tab = "staff"   # 閉じたら従業員のタブへ戻る
			_open_overlay(_office_panel, true)
		"shop":
			_open_overlay(_shop_panel, true)
		"pets":
			_tab = "staff"
			_open_overlay(_pet_panel, true)
		"pool":
			_open_overlay(_spring_panel, true)
		"annex":
			_tab = "inn"
			_open_overlay(_annex_panel, true)


# ---------------------------------------------------------------- 大きな画面（宿場）
# 帯の「宿場 ▲」か、景色の宿（のれん）を押すと、窓が右下に広がる。
# 上に景色を拡大して出し、下に従業員カード・宿場のパネル・女将の「次にやること」を並べる。

const WC_BACKGROUND := "res://art/scene_wc/background.png"
## 季節×時間の背景（2880×480の横長1枚）。art/scene_wc/bg_<季節>_<時間>.png。なければ background.png
const BG_SEASONAL := "res://art/scene_wc/bg_%s_%s.png"
var _bg_key := ""   # いま敷いている背景（"spring_day" など）


## 時刻 → 背景の時間（昼・夕方・夜）。朝焼けのころは夕方の絵
static func bg_time_of(hour: float) -> String:
	if hour < 4.5 or hour >= 19.0:
		return "night"
	if hour < 6.5 or hour >= 16.0:
		return "evening"
	return "day"


## いまの季節と時刻に合う背景に替える（替わったときだけ、ふわっと）
func _apply_seasonal_bg(hour: float) -> void:
	if _big_bg == null:
		return
	var t := bg_time_of(hour) if Settings.get_value("day_night") else "day"
	var key := "%s_%s" % [GameState.Seasons.season_id(int(GameState.today()["month"])), t]
	if key == _bg_key:
		return
	var path := BG_SEASONAL % Array(key.split("_"))
	if not ResourceLoader.exists(path):
		return
	var first := _bg_key == ""
	_bg_key = key
	var tex: Texture2D = load(path)
	var sky: TextureRect = _big_bg.get_node("Sky")
	sky.texture = tex
	var pans := sky.get_node_or_null("Pans")
	if pans:
		for p in pans.get_children():
			p.texture = tex
	if not first and _big_bg.visible:
		sky.modulate.a = 0.0
		create_tween().tween_property(sky, "modulate:a", 1.0, 1.2)


func _build_big_bg() -> void:
	_big_bg = Control.new()
	_big_bg.visible = false
	_big_bg.z_index = -10   # 景色の奥にいるもの（湯につかる客・やぐら）より後ろに
	_big_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_big_bg)
	var paper := Panel.new()
	paper.name = "Paper"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", _panel_style(Color(0.93, 0.88, 0.78, 1.0)))
	_big_bg.add_child(paper)
	var sky := TextureRect.new()
	sky.name = "Sky"
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.set_color(0, Color(0.62, 0.78, 0.88))
	grad.set_color(1, Color(0.95, 0.9, 0.8))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	sky.texture = tex
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	_big_bg.add_child(sky)
	# 水彩の背景があれば、空の代わりに敷く（季節×時間の横長の絵があればそれを。_apply_seasonal_bg）
	var wc := ""
	for p in [BG_SEASONAL % ["spring", "day"], WC_BACKGROUND]:
		if ResourceLoader.exists(p):
			wc = p
			break
	if wc != "":
		sky.texture = load(wc)
		sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		sky.set_meta("wc", true)
	var hills := ColorRect.new()
	hills.name = "Ground"
	hills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hills.color = Color(0.55, 0.62, 0.45)
	_big_bg.add_child(hills)


func _build_big_ui() -> void:
	_big_ui = Control.new()
	_big_ui.visible = false
	_big_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_big_ui)
	move_child(_big_ui, _inn.get_index())   # 宿場のパネルより下に描く

	# 左上：宿の名前の看板（木の板）
	var sign := Panel.new()
	sign.name = "Sign"
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.add_theme_stylebox_override("panel", _wood_style(Color(0.86, 0.72, 0.52, 0.96)))
	_big_ui.add_child(sign)
	var sign_box := VBoxContainer.new()
	sign_box.name = "Box"
	sign_box.add_theme_constant_override("separation", 0)
	sign.add_child(sign_box)
	_big_title = Label.new()
	_big_title.add_theme_font_override("font", MENU_FONT)
	_big_title.add_theme_font_size_override("font_size", 30)
	_big_title.add_theme_color_override("font_color", Color(0.24, 0.15, 0.08))
	_big_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_box.add_child(_big_title)
	_big_sub = Label.new()
	_big_sub.add_theme_font_size_override("font_size", 13)
	_big_sub.add_theme_color_override("font_color", Color(0.36, 0.24, 0.14))
	_big_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_box.add_child(_big_sub)
	# 看板の下の段：次の★までの棒と、いちばん低い評価（何を上げればいいか）
	var star_row := HBoxContainer.new()
	star_row.add_theme_constant_override("separation", 6)
	sign_box.add_child(star_row)
	_star_bar = ProgressBar.new()
	_star_bar.show_percentage = false
	_star_bar.custom_minimum_size = Vector2(120, 10)
	_star_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sfill := StyleBoxFlat.new()
	sfill.bg_color = Color(0.95, 0.66, 0.1)
	sfill.set_corner_radius_all(4)
	var sback := StyleBoxFlat.new()
	sback.bg_color = Color(0.45, 0.32, 0.2, 0.3)
	sback.set_corner_radius_all(4)
	_star_bar.add_theme_stylebox_override("fill", sfill)
	_star_bar.add_theme_stylebox_override("background", sback)
	star_row.add_child(_star_bar)
	_star_label = Label.new()
	_star_label.add_theme_font_override("font", BODY_FONT)
	_star_label.add_theme_font_size_override("font_size", 12)
	_star_label.add_theme_color_override("font_color", Color(0.36, 0.2, 0.1))
	_star_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_star_label.clip_text = true
	_star_label.mouse_filter = Control.MOUSE_FILTER_PASS
	star_row.add_child(_star_label)
	# 看板の右上に、宿の称号の札（朱色の印）
	var tag := Label.new()
	tag.name = "Title"
	tag.add_theme_font_override("font", MENU_FONT)
	tag.add_theme_font_size_override("font_size", 15)
	tag.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	var seal := StyleBoxFlat.new()
	seal.bg_color = Color(0.72, 0.22, 0.15)
	seal.set_corner_radius_all(4)
	seal.set_border_width_all(2)
	seal.border_color = Color(0.98, 0.84, 0.55)
	seal.content_margin_left = 8
	seal.content_margin_right = 8
	seal.shadow_color = Color(0, 0, 0, 0.3)
	seal.shadow_size = 2
	tag.add_theme_stylebox_override("normal", seal)
	tag.visible = false
	tag.mouse_filter = Control.MOUSE_FILTER_PASS   # マウスを乗せると説明
	sign.add_child(tag)

	# 右上：お金・毎分・従業員・★（和紙の札）と、帯に戻すボタン
	var status := Panel.new()
	status.name = "Status"
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_stylebox_override("panel", _wood_style(Color(0.97, 0.93, 0.84, 0.94)))
	_big_ui.add_child(status)
	var st_box := VBoxContainer.new()
	st_box.name = "Box"
	st_box.add_theme_constant_override("separation", 0)
	status.add_child(st_box)
	_big_coins = Label.new()
	_big_coins.add_theme_font_size_override("font_size", 22)
	_big_coins.add_theme_color_override("font_color", Color(0.3, 0.19, 0.1))
	_big_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	st_box.add_child(_big_coins)
	_big_stats = Label.new()
	_big_stats.add_theme_font_size_override("font_size", 13)
	_big_stats.add_theme_color_override("font_color", Color(0.38, 0.27, 0.17))
	_big_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	st_box.add_child(_big_stats)
	var close := Button.new()
	close.name = "Close"
	close.text = "▼ 帯に戻す"
	close.tooltip_text = "画面の下の帯に戻す（景色だけ）"
	close.add_theme_font_size_override("font_size", 12)
	close.pressed.connect(_set_desk.bind(false))
	_big_ui.add_child(close)
	var system := Button.new()
	system.name = "System"
	system.text = "≡"
	system.tooltip_text = "システム：セーブ・設定・TOP画面に戻る・最初から・終了"
	system.add_theme_font_size_override("font_size", 14)
	system.pressed.connect(func(): _open_overlay(_system_panel, not _system_panel.visible))
	_big_ui.add_child(system)

	# 右上の札の下：目標の段（今日・次・この代・いつか＝幻の湯）。押すとその画面が開く
	var goals := Panel.new()
	goals.name = "Goals"
	goals.add_theme_stylebox_override("panel", _wood_style(Color(0.97, 0.93, 0.84, 0.9)))
	_big_ui.add_child(goals)
	var g_box := VBoxContainer.new()
	g_box.name = "Box"
	g_box.add_theme_constant_override("separation", 2)
	goals.add_child(g_box)
	var tier_colors := [Color(0.75, 0.38, 0.22), Color(0.3, 0.45, 0.62), Color(0.45, 0.32, 0.55), Color(0.62, 0.5, 0.18), Color(0.3, 0.5, 0.35)]
	for i in tier_colors.size():
		var btn := Button.new()
		btn.flat = true
		btn.custom_minimum_size = Vector2(0, 36)
		btn.focus_mode = Control.FOCUS_NONE
		g_box.add_child(btn)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.add_theme_constant_override("separation", 8)
		btn.add_child(row)
		var tier := Label.new()
		tier.custom_minimum_size = Vector2(44, 0)
		tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tier.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tier.add_theme_font_size_override("font_size", 14)
		tier.add_theme_color_override("font_color", tier_colors[i])
		row.add_child(tier)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)
		var text := Label.new()
		text.add_theme_font_size_override("font_size", 13)
		text.add_theme_color_override("font_color", Color(0.18, 0.11, 0.06))   # 生成りの札の上でくっきり読めるよう、濃い墨色
		text.clip_text = true
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(text)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.0
		bar.custom_minimum_size = Vector2(0, 6)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		fill.bg_color = tier_colors[i]
		fill.set_corner_radius_all(3)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.5, 0.4, 0.3, 0.25)
		back.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		col.add_child(bar)
		var entry := {"tier": tier, "text": text, "bar": bar, "button": btn, "action": ""}
		btn.pressed.connect(func(): _on_goal_pressed(str(entry["action"])))
		_goal_rows.append(entry)

	# 目標の下に、口コミの札（ときどき客の感想が流れてくる）
	var review := Panel.new()
	review.name = "Review"
	review.mouse_filter = Control.MOUSE_FILTER_IGNORE
	review.add_theme_stylebox_override("panel", _wood_style(Color(0.97, 0.93, 0.84, 0.88)))
	review.modulate.a = 0.0
	_big_ui.add_child(review)
	var rv_box := VBoxContainer.new()
	rv_box.name = "Box"
	rv_box.add_theme_constant_override("separation", 0)
	rv_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	review.add_child(rv_box)
	var rv_head := Label.new()
	rv_head.name = "Head"
	rv_head.add_theme_font_size_override("font_size", 11)
	rv_head.add_theme_color_override("font_color", Color(0.55, 0.35, 0.2))
	rv_box.add_child(rv_head)
	var rv_text := Label.new()
	rv_text.name = "Text"
	rv_text.add_theme_font_size_override("font_size", 13)
	rv_text.add_theme_color_override("font_color", Color(0.3, 0.2, 0.12))
	rv_text.clip_text = true
	rv_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rv_box.add_child(rv_text)
	GameState.review_posted.connect(_on_review)

	# 景色の上のほう（空のところ）に、女将の「次にやること」。下に置くと歩いている人が隠れるので上に
	var step := Panel.new()
	step.name = "Step"
	step.add_theme_stylebox_override("panel", _panel_style(Color(0.24, 0.16, 0.11, 0.96)))
	_big_ui.add_child(step)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 10)
	step.add_child(row)
	var who := Label.new()
	who.text = "女将より"
	who.add_theme_font_size_override("font_size", 14)
	who.add_theme_color_override("font_color", Color(1.0, 0.72, 0.55))
	who.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.04))
	who.add_theme_constant_override("outline_size", 4)
	row.add_child(who)
	_big_step = Label.new()
	_big_step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_big_step.add_theme_font_override("font", BODY_FONT)   # 読みやすい丸ゴシックで
	_big_step.add_theme_font_size_override("font_size", 16)
	_big_step.add_theme_color_override("font_color", Color(1.0, 0.96, 0.87))
	_big_step.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.04))
	_big_step.add_theme_constant_override("outline_size", 4)
	_big_step.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY   # 長いときは2行に折り返して、全文を出す
	_big_step.max_lines_visible = 2
	_big_step.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_big_step)
	_big_step_button = Button.new()
	_big_step_button.pressed.connect(func(): _do_step(_big_step_action))
	row.add_child(_big_step_button)

	# いちばん下：大きなボタン5つ（宿・温泉・従業員・お店・設定）
	var menu := HBoxContainer.new()
	menu.name = "Menu"
	menu.add_theme_constant_override("separation", 14)
	_big_ui.add_child(menu)
	for t in TABS:
		var b := _menu_button(t)
		b.pressed.connect(_on_tab.bind(t["id"]))
		menu.add_child(b)
		_tab_buttons[t["id"]] = b

	_build_staff_hub()
	_build_minimap()


## 従業員：名簿（カードの一覧と、選んだ人の詳しい能力）。雇用所・配置・遠征へも（scripts/staff_roster.gd）
func _build_staff_hub() -> void:
	_staff_hub = preload("res://scripts/staff_roster.gd").new()
	_staff_hub.main = self
	add_child(_staff_hub)
	_staff_hub.build()


## 口コミが1つ流れてきた：目標の下の札にふわっと出して、しばらくしたら消す
func _on_review(rv: Dictionary) -> void:
	var review: Panel = _big_ui.get_node("Review")
	review.get_node("Box/Head").text = "%s　%s　— %s" % [rv["board"], "★".repeat(int(rv["stars"])) + "☆".repeat(5 - int(rv["stars"])), rv["who"]]
	review.get_node("Box/Text").text = "「%s」" % rv["text"]
	if _review_tween:
		_review_tween.kill()
	_review_tween = create_tween()
	_review_tween.tween_property(review, "modulate:a", 1.0, 0.6)
	_review_tween.tween_interval(14.0)
	_review_tween.tween_property(review, "modulate:a", 0.0, 1.2)


## 下のボタンを押した：同じボタンならしまう。宿は宿場のパネル、ほかはそれぞれの画面
func _on_tab(id: String) -> void:
	if _tab == id:   # 選んでいるタブをもう一度押したら、枠をしまって景色だけにする
		_tab = ""
		_open_overlay(null, false)
		return
	_tab = id
	var panel := _tab_panel(id)
	if panel == null:
		_open_overlay(null, false)   # 宿：宿場のパネルを出す
	else:
		_open_overlay(panel, true)


func _tab_panel(id: String) -> Panel:
	match id:
		"onsen":
			return _spring_panel
		"staff":
			return _staff_hub
		"shop":
			return _shop_panel
		"records":
			return _record_panel
	return null


func _wood_style(bg: Color) -> StyleBoxFlat:
	var st := _flat_style(bg)
	st.set_corner_radius_all(8)
	st.border_color = Color(0.45, 0.3, 0.17)
	st.set_border_width_all(3)
	st.content_margin_left = 14
	st.content_margin_right = 14
	return st


## 下の大きなボタン1つ：木目の札（art/ui/menu_*.png）に、色つきの丸い印（アイコン）と、筆文字ふうの名前
func _menu_button(t: Dictionary) -> Button:
	var b := Button.new()
	b.tooltip_text = t["desc"]
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, _menu_plank(st))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -6   # 札の下の厚みのぶん、上に寄せる
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var seal := Label.new()
	seal.text = t["icon"]
	seal.custom_minimum_size = Vector2(44, 44)
	seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.add_theme_font_size_override("font_size", 24)
	seal.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	var circle := StyleBoxFlat.new()
	circle.bg_color = t["seal"]
	circle.set_corner_radius_all(22)
	circle.set_border_width_all(2)
	circle.border_color = Color(0.98, 0.86, 0.6, 0.9)
	circle.shadow_color = Color(0, 0, 0, 0.3)
	circle.shadow_size = 2
	circle.shadow_offset = Vector2(0, 2)
	seal.add_theme_stylebox_override("normal", circle)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(seal)
	var label := Label.new()
	label.text = t["name"]
	label.add_theme_font_override("font", MENU_FONT)
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color(0.27, 0.15, 0.07))
	label.add_theme_color_override("font_outline_color", Color(1.0, 0.93, 0.78, 0.85))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	b.toggled.connect(func(on: bool): row.offset_top = 3 if on else 0; row.offset_bottom = -3 if on else -6)   # 押したら少し沈む
	# 右上の朱色の点：そのタブに見てほしいもの（片づいた頼み・新しい日誌など）があるとき
	var dot := Panel.new()
	dot.name = "Dot"
	var red := StyleBoxFlat.new()
	red.bg_color = Color(0.85, 0.2, 0.14)
	red.set_corner_radius_all(9)
	red.set_border_width_all(2)
	red.border_color = Color(1.0, 0.93, 0.8)
	dot.add_theme_stylebox_override("panel", red)
	dot.anchor_left = 1.0
	dot.anchor_right = 1.0
	dot.offset_left = -30
	dot.offset_right = -12
	dot.offset_top = 6
	dot.offset_bottom = 24
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	b.add_child(dot)
	return b


func _menu_plank(state: String) -> StyleBoxTexture:
	return _plank_style(state, false)


## 木の看板（A案）：角の丸い横長の板。ふだんは明るい木、選んでいる・押したときは金の板。
## small = true は小さなボタン用（板の端の丸みが小さい絵）
func _plank_style(state: String, small: bool) -> StyleBoxTexture:
	var gold := state == "pressed" or state == "hover_pressed"
	var st := StyleBoxTexture.new()
	st.texture = load("res://art/ui/%s%s.png" % ["plank_gold" if gold else "plank", "_s" if small else ""])
	var m := 15.0 if small else 34.0
	st.texture_margin_left = m
	st.texture_margin_right = m
	st.texture_margin_top = 11.0 if small else 26.0
	st.texture_margin_bottom = 11.0 if small else 26.0
	# 小さなボタンは左右の余白を前の和紙のボタン（8px）とそろえ、宿場などの決まった幅に収まるようにする
	st.content_margin_left = 8.0 if small else 24.0
	st.content_margin_right = 8.0 if small else 24.0
	st.content_margin_top = 1.0 if small else 3.0
	st.content_margin_bottom = 2.0 if small else 4.0
	match state:
		"hover":
			st.modulate_color = Color(1.1, 1.08, 1.04)
		"hover_pressed":
			st.modulate_color = Color(1.08, 1.06, 1.0)
		"disabled":
			st.modulate_color = Color(0.72, 0.68, 0.64, 0.85)   # 押せないボタン：くすんだ板。文字は読めるまま
	return st


## 大きな画面の並べ方（窓の大きさから決める）
## 上いっぱいに景色。左上に宿の看板、右上にお金の札。景色の下のほうに女将のひと言1行。いちばん下に大きなボタン5つ
func _layout_big() -> void:
	var w := _win_size()
	var menu_top := w.y - MENU_H - 12
	var scene_rect := Rect2(12, 12, w.x - 24, menu_top - 24)
	_big_bg.visible = true
	_big_ui.visible = true
	var paper: Panel = _big_bg.get_node("Paper")
	paper.position = Vector2.ZERO
	paper.size = w
	var sky: TextureRect = _big_bg.get_node("Sky")
	sky.position = scene_rect.position
	sky.size = scene_rect.size
	var ground: ColorRect = _big_bg.get_node("Ground")
	ground.position = Vector2(scene_rect.position.x, scene_rect.end.y - 18)
	ground.size = Vector2(scene_rect.size.x, 18)
	ground.visible = not sky.has_meta("wc")   # 水彩の背景には地面が描いてある
	sky.clip_contents = true
	# 景色：帯のときの座標のまま、拡大して真ん中に置く（上は看板のぶん空ける）
	var span: float = _scene.WIDTH
	var s := minf((scene_rect.size.x - 20) / span, (scene_rect.size.y - 110) / (175.0 if sky.has_meta("wc") else 130.0))
	_scene.scale = Vector2(s, s)
	var left: float = _scene._left
	_scene._deck.visible = sky.has_meta("wc") and _bg_key == ""   # 見張り台は、元の水彩の背景の山にだけ（季節の背景は山が低くて浮くので出さない）
	var ground_y: float = _scene._ground
	var target := Vector2(scene_rect.position.x + (scene_rect.size.x - span * s) / 2.0, scene_rect.end.y - 12)
	_big_base = target - Vector2(left, ground_y) * s
	_big_scale = s
	_big_view = scene_rect
	_layout_sky_pans(sky, scene_rect)
	_layout_scene3d(scene_rect)
	_apply_scroll()
	var sign: Panel = _big_ui.get_node("Sign")
	sign.position = scene_rect.position + Vector2(10, 10)
	sign.size = Vector2(420, 96)
	var sign_box: VBoxContainer = sign.get_node("Box")
	sign_box.position = Vector2(10, 6)
	sign_box.size = sign.size - Vector2(20, 12)
	var status: Panel = _big_ui.get_node("Status")
	status.size = Vector2(300, 62)
	status.position = Vector2(scene_rect.end.x - status.size.x - 10, scene_rect.position.y + 10)
	var st_box: VBoxContainer = status.get_node("Box")
	st_box.position = Vector2(12, 4)
	st_box.size = status.size - Vector2(24, 8)
	var close: Button = _big_ui.get_node("Close")
	close.position = Vector2(scene_rect.end.x - 110, status.position.y + status.size.y + 6)
	close.size = Vector2(100, 26)
	var system: Button = _big_ui.get_node("System")
	system.size = Vector2(40, 26)
	system.position = close.position - Vector2(system.size.x + 6, 0)
	var goals: Panel = _big_ui.get_node("Goals")
	goals.size = Vector2(420, _goal_rows.size() * 36 + (_goal_rows.size() - 1) * 2 + 12)
	goals.position = Vector2(scene_rect.end.x - goals.size.x - 10, close.position.y + close.size.y + 6)
	var g_box: VBoxContainer = goals.get_node("Box")
	g_box.position = Vector2(8, 6)
	g_box.size = goals.size - Vector2(16, 12)
	_minimap.size = Vector2(minf(300.0, status.position.x - sign.position.x - sign.size.x - 40), 30)
	_minimap.position = Vector2((sign.position.x + sign.size.x + status.position.x - _minimap.size.x) / 2.0, sign.position.y + 4)
	var review: Panel = _big_ui.get_node("Review")
	review.size = Vector2(goals.size.x, 50)
	review.position = Vector2(goals.position.x, goals.position.y + goals.size.y + 6)
	var rv_box: VBoxContainer = review.get_node("Box")
	rv_box.position = Vector2(14, 4)
	rv_box.size = review.size - Vector2(28, 8)
	var menu: HBoxContainer = _big_ui.get_node("Menu")
	menu.position = Vector2(28, menu_top)
	menu.size = Vector2(w.x - 56, MENU_H)
	_place_top_left()
	_notice_label.add_theme_stylebox_override("normal", _notice_style())
	DisplayServer.window_set_mouse_passthrough(PackedVector2Array())   # 大きな画面は全体がクリックできる


## 看板の下に、上から「女将のひと言」「出来事」「お知らせ」を積む（空のところなので、歩いている人を隠さない）
func _place_top_left() -> void:
	var sign: Panel = _big_ui.get_node("Sign")
	var goals: Panel = _big_ui.get_node("Goals")
	var step: Panel = _big_ui.get_node("Step")
	var y := sign.position.y + sign.size.y + 8
	step.size = Vector2(maxf(360.0, goals.position.x - 10 - sign.position.x), STEP_HEIGHT + 14)
	step.position = Vector2(sign.position.x, y)
	step.get_node("Row").position = Vector2(14, 4)
	step.get_node("Row").size = step.size - Vector2(28, 8)
	if step.visible:
		y += step.size.y + 6
	_event_panel.position = Vector2(sign.position.x, y)
	if _event_panel.visible:
		y += EVENT_HEIGHT + 6
	_notice_label.position = Vector2(sign.position.x, y)
	_notice_label.size = Vector2(minf(760.0, goals.position.x - 10 - sign.position.x), 26)


## ボタンの右上の「新」。一度押したら消える（押したかどうかはセーブに残る）
func _add_new_mark(b: Button, id: String) -> void:
	var l := Label.new()
	l.name = "New"
	l.text = "新"
	l.add_theme_font_override("font", BODY_FONT)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.9))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.85, 0.27, 0.15)
	st.set_corner_radius_all(6)
	st.content_margin_left = 3
	st.content_margin_right = 3
	l.add_theme_stylebox_override("normal", st)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	l.position += Vector2(-18, -4)
	b.add_child(l)
	b.set_meta("new_id", id)
	b.pressed.connect(func(): GameState.mark_seen(id); l.visible = false)
	l.visible = not GameState.seen_buttons.has(id)


## 女将の「次にやること」と同じボタンを朱色の枠で光らせる（ほかは光らせない）。そのボタンがあるタブも光る
func _step_target(action: String) -> Control:
	match action:
		"drill", "drill_up":
			return _drill_button
		"build_pool", "build_office", "build_shop", "annex":
			return _build_button
		"bath":
			return _upgrade_button
		"office":
			return _hire_button
		"journal":
			return _journal_button
		"quest":
			return _quest_button
		"era":
			return _era_button
		"ads":
			return _ad_button
		"requests":
			return _req_button
		"pets":
			return _pet_button
		"policy":
			return _policy_button
		"rating":
			return _rating_button
		"book":
			return _book_button
	return null


func _glow(c: Control, on: bool) -> void:
	if c == null:
		return
	var g := c.get_node_or_null("Glow")
	if g == null:
		if not on:
			return
		g = Panel.new()
		g.name = "Glow"
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.draw_center = false
		st.set_border_width_all(3)
		st.border_color = Color(0.92, 0.33, 0.16)
		st.set_corner_radius_all(9)
		st.expand_margin_left = 3
		st.expand_margin_right = 3
		st.expand_margin_top = 3
		st.expand_margin_bottom = 3
		g.add_theme_stylebox_override("panel", st)
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.add_child(g)
		var tw := g.create_tween().set_loops()   # ゆっくり明るくなったり暗くなったり
		tw.tween_property(g, "modulate:a", 0.35, 0.9)
		tw.tween_property(g, "modulate:a", 1.0, 0.9)
	g.visible = on


func _refresh_glow(action: String) -> void:
	# 宿のタブのボタンは、使えるようになってから出す（評価と作業はいつも）
	_req_button.visible = GameState.requests_done > 0 or GameState.requests.any(func(r): return not r.has("wait"))
	_ad_button.visible = GameState.stars() >= 2 or GameState.ad_points > 0
	_policy_button.visible = GameState.policy_unlocked()
	var target := _step_target(action)
	if target != _glow_target:
		_glow(_glow_target, false)
		_glow_target = target
	_glow(target, target != null and target.is_visible_in_tree() and not (target is Button and target.disabled))
	var tab_b: Button = null
	if target != null:
		for id in _tab_buttons:
			var p := _tab_panel(id) if id != "inn" else _inn
			if p != null and p.is_ancestor_of(target):
				tab_b = _tab_buttons[id]
	if tab_b != _glow_tab:
		_glow(_glow_tab, false)
		_glow_tab = tab_b
	_glow(tab_b, tab_b != null and _tab != _tab_id_of(tab_b))


func _tab_id_of(b: Button) -> String:
	for id in _tab_buttons:
		if _tab_buttons[id] == b:
			return id
	return ""


## 目標の段を押したとき：その目標の画面を開く
func _on_goal_pressed(action: String) -> void:
	match action:
		"requests":
			_open_overlay(_req_panel, true)
		"rating":
			_open_overlay(_rating_panel, true)
		"book":
			_open_overlay(_book_panel, true)
		"era":
			_open_overlay(_era_panel, true)


func _notice_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.16, 0.12, 0.1, 0.72)
	s.set_corner_radius_all(6)
	s.content_margin_left = 10
	s.content_margin_right = 10
	return s


func _refresh_big() -> void:
	if not _desk_open:
		return
	_big_title.text = "♨ %s" % GameState.display_inn_name()
	var w := GameState.weather()
	var ev := GameState.season_event()
	var tag: Label = _big_ui.get_node("Sign/Title")
	tag.visible = GameState.title_name() != ""
	tag.text = GameState.title_name()
	tag.tooltip_text = "宿の称号。図鑑の「称号」でほかの称号も見られる"
	tag.reset_size()
	tag.position = Vector2(_big_ui.get_node("Sign").size.x - tag.size.x - 12, -14)
	var sp := GameState.star_progress()
	var low_name := {"inn": "宿", "onsen": "温泉", "food": "料理"}
	if int(sp["next"]) > 0:
		_star_bar.max_value = float(sp["to"] - sp["from"])
		_star_bar.value = float(sp["total"] - sp["from"])
		_star_label.text = "★%d まで あと%d点・上げどき：%s" % [sp["next"], int(sp["to"]) - int(sp["total"]), low_name[sp["order"][0]]]
		_star_label.tooltip_text = "★が1つ上がるごとに収入 +5%。いちばん低い評価から上げると近道です"
	else:
		_star_bar.max_value = 1.0
		_star_bar.value = 1.0
		_star_label.text = "★5（いちばん上）　収入 +20%"
	_big_sub.text = "%s・%s　★%d　　%s・%s%s%s・今日は「%s」" % [_gen_name(GameState.generation), GameState.era()["name"], GameState.stars(), GameState.season()["name"], w["icon"], w["name"], ("・" + str(ev["name"])) if not ev.is_empty() else "", GameState.daily()["name"]]
	var odds := GameState.guest_type_odds()
	var parts := []
	for k in odds:
		parts.append("%s %d%%" % [GameState.GuestTypes.get_def(k)["name"], int(round(float(odds[k]) * 100.0))])
	_big_sub.tooltip_text = "%s\n%s%s\nいま来やすい客：%s" % [GameState.season()["desc"], w["line"], ("\n%s：%s" % [ev["name"], ev["line"]]) if not ev.is_empty() else "", "・".join(parts)]
	_big_sub.mouse_filter = Control.MOUSE_FILTER_PASS
	_big_coins.text = "%s 円" % _format(GameState.coins)
	_big_stats.text = "1分で約 %s 円　・　従業員 %d/%d" % [_format(GameState.rate() * 60.0), GameState.staff.size(), GameState.max_staff()]
	var goals := GameState.goals()
	for i in mini(goals.size(), _goal_rows.size()):
		var r: Dictionary = _goal_rows[i]
		var g: Dictionary = goals[i]
		r["tier"].text = g["tier"]
		r["text"].text = g["text"]
		r["button"].tooltip_text = g["text"]
		r["bar"].value = g["frac"]
		r["action"] = g["action"]
	var st := GameState.next_step()
	_big_step.text = st["text"] + ("　" + st["sub"] if st["sub"] != "" else "")
	_big_step_action = st["action"]
	_refresh_glow(st["action"])
	_big_step_button.visible = st["button"] != ""
	_big_step_button.text = st["button"]
	_big_step_button.disabled = st["action"] == "drill" and not GameState.can_start_drill() or st["action"] == "bath" and not GameState.can_buy_bath() \
		or str(st["action"]).begins_with("build_") and not GameState.can_build(str(st["action"]).trim_prefix("build_"))
	# パネルが開いているあいだは、女将のひと言はしまう（重なるので）
	var panel_open := false
	for id in _tab_buttons:
		_tab_buttons[id].set_pressed_no_signal(_tab == id)
		_tab_buttons[id].get_node("Dot").visible = _tab_badge(id) != ""
		_tab_buttons[id].tooltip_text = _tab_desc(id) + ("\n● " + _tab_badge(id) if _tab_badge(id) != "" else "")
	for p in [_skill_panel, _equip_panel, _rating_panel, _staff_skill_panel, _profile_panel, _office_panel, _rest_panel, _career_panel, _era_panel, _quest_panel, _auto_panel, _journal_panel, _system_panel, _skin_panel, _shop_panel, _staff_hub, _spring_panel, _policy_panel, _post_panel, _ad_panel, _pet_panel, _req_panel, _book_panel, _story_panel, _record_panel, _annex_panel]:
		if p.visible:
			panel_open = true
	# 女将のひと言：看板のすぐ下（空のところ）に。ほかの画面を開いたらしまう（重なるので）
	_big_ui.get_node("Step").visible = not panel_open
	_place_top_left()
	panel_open = panel_open or _inn.visible
	_big_ui.get_node("Review").visible = not panel_open
	# 名簿は景色の所いっぱいに（下の大きなボタンの段の上まで）
	var win := _win_size()
	_staff_hub.position = Vector2(12, 12)
	_staff_hub.size = Vector2(win.x - 24, win.y - MENU_H - 36)
	_staff_hub.refresh()


# ---------------------------------------------------------------- 開業

func _build_opening_panel() -> void:
	_open_panel = Panel.new()
	_open_panel.size = INN_SIZE
	_open_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.24, 0.2, 0.16, 0.98)))
	_open_panel.visible = false
	add_child(_open_panel)
	_open_box = VBoxContainer.new()
	_open_box.position = Vector2(16, 10)
	_open_box.size = INN_SIZE - Vector2(32, 20)
	_open_box.add_theme_constant_override("separation", 8)
	_open_panel.add_child(_open_box)


## 開業の画面を出す（いまの段階の中身を作り直す）。終わっていれば閉じる
func _show_opening() -> void:
	_open_panel.position = _inn.position
	if GameState.opening == "":
		Events.process_mode = Node.PROCESS_MODE_INHERIT
		_open_shown = ""
		_open_overlay(_open_panel, false)
		return
	Events.process_mode = Node.PROCESS_MODE_DISABLED   # 開業のあいだはイベントを止める
	_open_overlay(_open_panel, true)
	if _open_shown == GameState.opening:
		return
	_open_shown = GameState.opening
	for c in _open_box.get_children():
		c.queue_free()
	match GameState.opening:
		"name":
			_opening_name_page()
		"spring":
			_opening_spring_page()
		"staff":
			_opening_staff_page()


func _opening_title(text: String, sub: String) -> void:
	var t := Label.new()
	t.text = text
	t.add_theme_font_size_override("font_size", 18)
	_open_box.add_child(t)
	var s2 := Label.new()
	s2.text = sub
	s2.add_theme_font_size_override("font_size", 12)
	s2.modulate = Color(1, 1, 1, 0.75)
	_open_box.add_child(s2)


func _opening_name_page() -> void:
	_opening_title("開業：宿の名前と、のれんを決めましょう", "名前は代替わりしても残ります。のれんはあとでお土産屋から変えられます")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_open_box.add_child(row)
	var l := Label.new()
	l.text = "宿の名前"
	l.custom_minimum_size = Vector2(80, 0)
	row.add_child(l)
	_open_name = LineEdit.new()
	_open_name.text = GameState.random_inn_name()
	_open_name.max_length = GameState.INN_NAME_MAX
	_open_name.custom_minimum_size = Vector2(220, 0)
	row.add_child(_open_name)
	var dice := Button.new()
	dice.text = "おまかせ"
	dice.pressed.connect(func(): _open_name.text = GameState.random_inn_name())
	row.add_child(dice)

	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 6)
	_open_box.add_child(nrow)
	var nl := Label.new()
	nl.text = "のれん"
	nl.custom_minimum_size = Vector2(80, 0)
	nrow.add_child(nl)
	_open_noren = GameState.skin("noren")
	var group := ButtonGroup.new()
	for sk in GameState.Skins.SLOTS["noren"]["list"]:
		var b := Button.new()
		b.text = sk["name"]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(70, 0)
		b.button_pressed = sk["id"] == _open_noren
		b.pressed.connect(_on_opening_noren.bind(sk["id"]))
		nrow.add_child(b)

	var go := Button.new()
	go.text = "この名前で開業する"
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.pressed.connect(func():
		GameState.opening_set_name(_open_name.text, _open_noren)
		_show_opening()
		if GameState.opening == "" and not GameState.has_built("pool"):
			_show_notice("開業しました！ いまは宿場だけ。%d円たまったら温泉を作りましょう" % GameState.build_cost("pool")))
	_open_box.add_child(go)


## のれんを選んだら、景色の宿にもすぐ反映する
func _on_opening_noren(id: String) -> void:
	_open_noren = id
	GameState.set_skin("noren", id)


func _opening_spring_page() -> void:
	var era: Dictionary = GameState.era()
	_opening_title("%s：最初の泉を掘りましょう" % GameState.display_inn_name(),
		"%sの地面の下に、どんな湯が眠っているか。たいてい単純泉、たまに炭酸泉、まれに硫黄泉" % era["name"])
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 18)
	bar.show_percentage = false
	bar.max_value = 100.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.45, 0.75, 0.9)
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	_open_box.add_child(bar)
	var result := Label.new()
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_open_box.add_child(result)
	var dig := Button.new()
	dig.text = "掘る！"
	dig.size_flags_horizontal = Control.SIZE_SHRINK_END
	_open_box.add_child(dig)
	dig.pressed.connect(_on_opening_dig.bind(dig, bar, result))


func _on_opening_dig(dig: Button, bar: ProgressBar, result: Label) -> void:
	dig.disabled = true
	dig.text = "掘っています…"
	var tw := create_tween()
	tw.tween_property(bar, "value", 100.0, 6.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		var sp := GameState.opening_dig()
		result.text = "%sが湧いた！ 収入 ×%.2f\n%s" % [sp["name"], sp["mult"], GameState.SPRING_FLAVOR.get(sp["id"], "")]
		var opened := GameState.opening == ""   # 初代は、最初の従業員が決まっていて、ここで開業
		if opened:
			var first: Dictionary = GameState.staff[0]
			result.text += "\n最初の従業員の%s（★1・%s）が来てくれた" % [first["name"], first["role"]]
		dig.text = "開業する" if opened else "次へ"
		dig.disabled = false
		for c in dig.pressed.get_connections():
			dig.pressed.disconnect(c["callable"])
		dig.pressed.connect(func():
			_show_opening()
			if opened:
				_show_notice("開業しました！ 女将の「次にやること」を見てみましょう")))


func _opening_staff_page() -> void:
	_opening_title("最初の従業員を1人選びましょう（無料）", "だれと宿を始めるか。残りの人は雇用所に来ることもあります")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_open_box.add_child(row)
	for i in GameState.opening_choices.size():
		var m: Dictionary = GameState.opening_choices[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _panel_style(Color(0.36, 0.27, 0.2, 1.0)))
		row.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		card.add_child(h)
		var face := TextureRect.new()
		face.texture = _face_texture(m)
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.custom_minimum_size = Vector2(54, 54)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(face)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var name_label := Label.new()
		name_label.text = "%s%s" % [m["name"], "（%s）" % m["lineage"] if m.has("lineage") else ""]
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(name_label)
		var info := Label.new()
		var tals: Array = GameState.StaffTraits.talent_names(m)
		info.text = "%s・%s\n%s" % [m["role"], m["trait"], "特技：" + "・".join(tals) if not tals.is_empty() else ""]
		info.add_theme_font_size_override("font_size", 12)
		info.modulate = Color(1, 1, 1, 0.85)
		v.add_child(info)
		var pick := Button.new()
		pick.text = "この人と始める"
		pick.add_theme_font_size_override("font_size", 12)
		pick.pressed.connect(func(): GameState.opening_hire(i); _show_opening(); _show_notice("開業しました！ 女将の「次にやること」を見てみましょう"))
		v.add_child(pick)


# ---------------------------------------------------------------- お土産屋（装備の仕入れ・客の買い物）

func _build_shop_panel() -> void:
	_shop_panel = Panel.new()
	_shop_panel.size = INN_SIZE
	_shop_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.3, 0.2, 0.2, 0.97)))
	_shop_panel.visible = false
	add_child(_shop_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = INN_SIZE - Vector2(28, 12)
	box.add_theme_constant_override("separation", 4)
	_shop_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "お土産屋"
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	_shop_sales = Label.new()
	_shop_sales.add_theme_font_size_override("font_size", 12)
	_shop_sales.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_sales.tooltip_text = "お客さんは湯のあとにお土産を買っていきます。お土産屋に置いた従業員の知恵が高いほど売れます"
	_shop_sales.mouse_filter = Control.MOUSE_FILTER_PASS
	header.add_child(_shop_sales)
	var look := Button.new()
	look.text = "宿の見た目"
	look.tooltip_text = "のれん・浴衣・湯船の見た目を選ぶ（効果はありません）"
	look.pressed.connect(func(): _open_overlay(_skin_panel, true))
	header.add_child(look)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_shop_panel, false))
	header.add_child(back)

	# 仕入れるジャンル
	var genres := HBoxContainer.new()
	genres.add_theme_constant_override("separation", 4)
	box.add_child(genres)
	var gl := Label.new()
	gl.text = "仕入れ"
	gl.add_theme_font_size_override("font_size", 12)
	genres.add_child(gl)
	for g in GameState.Shop.GENRES:
		var b := Button.new()
		b.text = g["name"]
		b.toggle_mode = true
		b.tooltip_text = g["desc"]
		b.add_theme_font_size_override("font_size", 12)
		b.custom_minimum_size = Vector2(84, 0)
		b.pressed.connect(GameState.set_shop_genre.bind(g["id"]))
		genres.add_child(b)
		_shop_genre_buttons[g["id"]] = b
	_shop_info = Label.new()
	_shop_info.add_theme_font_size_override("font_size", 11)
	_shop_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_info.modulate = Color(1, 1, 1, 0.8)
	genres.add_child(_shop_info)

	# 棚：和紙の札に品を並べる（A案）。特上から上は金色
	var card := PanelContainer.new()
	var paper: StyleBox = _panel_style(Color(0.96, 0.92, 0.84, 1.0))
	paper.content_margin_left = 12
	paper.content_margin_right = 8
	paper.content_margin_top = 3
	paper.content_margin_bottom = 3
	card.add_theme_stylebox_override("panel", paper)
	box.add_child(card)
	var shelf := VBoxContainer.new()
	shelf.add_theme_constant_override("separation", 1)
	card.add_child(shelf)
	for i in GameState.Shop.STOCK:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		shelf.add_child(row)
		var name_label := Label.new()
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.custom_minimum_size = Vector2(170, 0)
		name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		name_label.add_theme_color_override("font_outline_color", Color(0.42, 0.24, 0.02))
		row.add_child(name_label)
		var desc := Label.new()
		desc.add_theme_font_size_override("font_size", 13)
		desc.add_theme_color_override("font_color", Color(0.24, 0.15, 0.08))
		desc.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.clip_text = true
		row.add_child(desc)
		var buy := Button.new()
		buy.custom_minimum_size = Vector2(120, 0)
		buy.add_theme_font_size_override("font_size", 12)
		buy.pressed.connect(func(): GameState.buy_shop(i))
		row.add_child(buy)
		_shop_rows.append({"name": name_label, "desc": desc, "buy": buy})

	var foot := HBoxContainer.new()
	box.add_child(foot)
	var hint := Label.new()
	hint.text = "買った品は持ち物に入ります。従業員の「装備」から付けられます"
	hint.add_theme_font_size_override("font_size", 11)
	hint.modulate = Color(1, 1, 1, 0.7)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(hint)
	_shop_restock = Button.new()
	_shop_restock.add_theme_font_size_override("font_size", 12)
	_shop_restock.tooltip_text = "待たずに、選んだジャンルで棚を並べ直す"
	_shop_restock.pressed.connect(func(): GameState.restock_shop_now())
	foot.add_child(_shop_restock)
	_shop_body = [genres, card, foot]
	_shop_build = Button.new()
	_shop_build.add_theme_font_size_override("font_size", 16)
	_shop_build.custom_minimum_size = Vector2(320, 40)
	_shop_build.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_shop_build.size_flags_vertical = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	_shop_build.pressed.connect(func(): GameState.build("shop"))
	box.add_child(_shop_build)


func _refresh_shop() -> void:
	_shop_panel.position = _inn.position
	if not _shop_panel.visible:
		return
	var has_shop := GameState.has_built("shop")
	for c in _shop_body:
		c.visible = has_shop
	_shop_build.visible = not has_shop
	if not has_shop:
		_shop_sales.text = "　まだお土産屋はありません。" + GameState.BUILDINGS["shop"]["desc"]
		_shop_build.text = "お土産屋を建てる（%s 円）" % _format(GameState.build_cost("shop"))
		_shop_build.disabled = not GameState.can_build("shop")
		return
	var sellers := []
	for m in GameState.staff:
		if str(m.get("post", "")) == "shop":
			sellers.append(str(m["name"]))
	_shop_sales.text = "　お客さんのお土産の売り上げ %s円%s" % [_format(float(GameState.tally.get("shop_yen", 0.0))), "（係：%s）" % "・".join(sellers) if not sellers.is_empty() else "（係はいません）"]
	for id in _shop_genre_buttons:
		_shop_genre_buttons[id].set_pressed_no_signal(GameState.shop_genre == id)
	var left := int(ceil(GameState.shop_restock_left))
	_shop_info.text = "次の仕入れまで %d:%02d" % [left / 60, left % 60]
	for i in _shop_rows.size():
		var r: Dictionary = _shop_rows[i]
		if i >= GameState.shop_stock.size():
			r["name"].text = ""
			r["desc"].text = ""
			r["buy"].visible = false
			continue
		var s: Dictionary = GameState.shop_stock[i]
		var key := str(s["key"])
		var grade := int(GameState.Items.parse(key)["grade"])
		r["name"].text = GameState.Items.display_name(key)
		var special := grade >= GameState.Items.GOLD_FROM   # 特上から上：金の文字に焦げ茶の縁で目立たせる
		r["name"].add_theme_color_override("font_color", Color(0.93, 0.68, 0.12) if special else Color(0.22, 0.13, 0.06))
		r["name"].add_theme_constant_override("outline_size", 4 if special else 0)
		r["desc"].text = GameState.Items.describe(key)
		r["buy"].visible = true
		if s["sold"]:
			r["buy"].text = "売り切れ"
			r["buy"].disabled = true
		else:
			r["buy"].text = "買う %s円" % _format(float(s["price"]))
			r["buy"].disabled = GameState.coins < float(s["price"])
	var cost := GameState.shop_restock_price()
	_shop_restock.text = "今すぐ仕入れる %s円" % _format(float(cost))
	_shop_restock.disabled = GameState.coins < cost


# ---------------------------------------------------------------- 宿の見た目

func _build_skin_panel() -> void:
	_skin_panel = Panel.new()
	_skin_panel.size = INN_SIZE
	_skin_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.3, 0.2, 0.2, 0.97)))
	_skin_panel.visible = false
	add_child(_skin_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 8)
	box.size = INN_SIZE - Vector2(28, 16)
	box.add_theme_constant_override("separation", 6)
	_skin_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "宿の見た目"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_shop_panel, true))   # お土産屋へ戻る
	header.add_child(back)

	for slot in GameState.Skins.SLOTS:
		var def: Dictionary = GameState.Skins.SLOTS[slot]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var name_label := Label.new()
		name_label.text = def["name"]
		name_label.custom_minimum_size = Vector2(90, 0)
		row.add_child(name_label)
		for sk in def["list"]:
			var b := Button.new()
			b.text = sk["name"]
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(84, 0)
			b.pressed.connect(GameState.set_skin.bind(slot, sk["id"]))
			row.add_child(b)
			_skin_buttons["%s|%s" % [slot, sk["id"]]] = b

	var hint := Label.new()
	hint.text = "見た目だけで、効果はありません。代替わりしても残ります（いまは全部無料）"
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(1, 1, 1, 0.7)
	box.add_child(hint)


func _refresh_skins() -> void:
	_skin_panel.position = _inn.position
	if not _skin_panel.visible:
		return
	for key in _skin_buttons:
		var parts: PackedStringArray = key.split("|")
		_skin_buttons[key].set_pressed_no_signal(GameState.skin(parts[0]) == parts[1])


# ---------------------------------------------------------------- 宣伝と知名度

## 小さな色の丸（配置先の色の印）
func _dot_icon(c: Color) -> Texture2D:
	var n := 10
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length() / (n / 2.0)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, clampf((1.0 - d) * 3.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _build_ad_panel() -> void:
	_ad_panel = Panel.new()
	_ad_panel.size = INN_SIZE
	_ad_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.27, 0.2, 0.22, 0.97)))
	_ad_panel.visible = false
	add_child(_ad_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = INN_SIZE - Vector2(28, 12)
	box.add_theme_constant_override("separation", 4)
	_ad_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "宣伝"
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	_ad_fame = Label.new()
	_ad_fame.add_theme_font_size_override("font_size", 12)
	_ad_fame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_ad_fame)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_ad_panel, false))
	header.add_child(back)
	_ad_bar = ProgressBar.new()
	_ad_bar.custom_minimum_size = Vector2(0, 12)
	_ad_bar.show_percentage = false
	_ad_bar.max_value = GameState.Ads.MAX
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.65, 0.4)
	fill.set_corner_radius_all(3)
	_ad_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(_ad_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for i in 3:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func(): GameState.advertise(i))
		row.add_child(b)
		_ad_buttons.append(b)
	var hint := Label.new()
	hint.text = "知名度が高いほど客がよく来て（最大+50%）、名物客も来やすくなります。知名度は下がりません。宿を開けているだけで（留守の間も）★に応じた所まで少しずつ上がり、宣伝を打つとその先まで上げられます。代を譲ってもそのまま残ります。宣伝を打つと「腕」がたまって宣伝Lvが上がり、宣伝の効き目と自然に上がる速さが増えます（Lvも下がらず、代を越えて残る）"
	hint.add_theme_font_size_override("font_size", 11)
	hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	hint.modulate = Color(1, 1, 1, 0.75)
	box.add_child(hint)


func _refresh_ads() -> void:
	_ad_button.text = "宣伝Lv%d" % GameState.ad_level()
	_ad_button.tooltip_text = "宣伝：時代に合わせた宣伝で知名度を上げる（いまの知名度 %d）" % int(GameState.fame)
	_ad_panel.position = _inn.position
	if not _ad_panel.visible:
		return
	var lv := GameState.ad_level()
	var nxt := GameState.Ads.next_at(GameState.ad_points)
	_ad_fame.text = "　宣伝Lv%d%s　知名度 %d / %d（客 +%d%%・名物客 ×%.2f）" % [lv, "（次まであと%d）" % (nxt - GameState.ad_points) if nxt > 0 else "（最高）", int(GameState.fame), int(GameState.Ads.MAX), int(round(GameState.fame_visit() * 100.0)), GameState.fame_famous()]
	_ad_fame.tooltip_text = "宣伝Lvは宣伝を打つほど上がり、下がりません（代を越えて残る）。Lv1つごとに、宣伝の効き目 +10%%・自然に上がる速さ +15%%\nいま：宣伝の効き目 +%d%%・自然に %d まで、1分に %.1f ずつ上がる" % [int(GameState.Ads.LV_FAME * (lv - 1) * 100), int(GameState.fame_natural_cap()), GameState.fame_grow_per_min()]
	_ad_fame.mouse_filter = Control.MOUSE_FILTER_PASS
	_ad_bar.value = GameState.fame
	var list := GameState.ad_methods()
	for i in _ad_buttons.size():
		var b: Button = _ad_buttons[i]
		b.visible = i < list.size()
		if not b.visible:
			continue
		var def: Dictionary = list[i]
		var wait := GameState.ad_wait(def)
		var tail := "あと%d秒" % ceili(wait) if wait > 0.0 else "%s 円" % _format(GameState.ad_cost(def))
		b.text = "%s\n知名度 +%d・腕 +%d\n%s" % [def["name"], int(float(def["fame"]) * (1.0 + GameState.Ads.LV_FAME * (GameState.ad_level() - 1))), int(GameState.Ads.POINTS[i]), tail]
		b.disabled = not GameState.can_advertise(i)


# ---------------------------------------------------------------- 昼と夜

## 時刻（0〜24）→ 景色にかける色。あいだは線でつなぐ
const DAYLIGHT := [
	[0.0, Color(0.58, 0.62, 0.84)],    # 夜
	[4.5, Color(0.58, 0.62, 0.84)],
	[6.0, Color(1.0, 0.86, 0.8)],      # 朝焼け
	[8.0, Color(1, 1, 1)],             # 昼
	[16.0, Color(1, 1, 1)],
	[17.5, Color(1.0, 0.84, 0.68)],    # 夕焼け
	[19.0, Color(0.74, 0.7, 0.88)],    # 夕暮れ
	[20.5, Color(0.58, 0.62, 0.84)],
	[24.0, Color(0.58, 0.62, 0.84)],
]


static func daylight_at(hour: float) -> Color:
	for i in DAYLIGHT.size() - 1:
		var a: Array = DAYLIGHT[i]
		var b: Array = DAYLIGHT[i + 1]
		if hour >= float(a[0]) and hour <= float(b[0]):
			var t := (hour - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0]))
			return (a[1] as Color).lerp(b[1], t)
	return Color(1, 1, 1)


func _apply_daylight() -> void:
	var c := Color(1, 1, 1)
	var tm := Time.get_time_dict_from_system()
	var hour := float(tm["hour"]) + float(tm["minute"]) / 60.0
	Sfx.set_night(hour >= 19.5 or hour < 5.0)
	if Settings.get_value("day_night"):
		c = daylight_at(hour)
	var tint: Color = GameState.era().get("tint", Color(1, 1, 1))   # 時代の空気（eras.gd の tint）
	_scene.modulate = c * tint
	_apply_seasonal_bg(hour)
	if _big_bg:
		# 季節×時間の背景は絵そのものが夕方・夜なので、時刻の色はかけない（時代の色だけ）
		_big_bg.modulate = tint if _bg_key != "" else c * tint


# ---------------------------------------------------------------- 女将の日記

const KANJI_NUM := ["一", "二", "三", "四", "五", "六", "七", "八"]


func _build_story_panel() -> void:
	_story_panel = Panel.new()
	_story_panel.size = INN_SIZE
	_story_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.93, 0.89, 0.8, 0.98)))
	_story_panel.visible = false
	add_child(_story_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = INN_SIZE - Vector2(28, 12)
	box.add_theme_constant_override("separation", 4)
	_story_panel.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	box.add_child(header)
	var title := Label.new()
	title.text = "女将の日記"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.3, 0.2, 0.15))
	header.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(10, 0)
	header.add_child(spacer)
	for i in GameState.Story.CHAPTERS.size():
		var b := Button.new()
		b.text = KANJI_NUM[i]
		b.custom_minimum_size = Vector2(30, 0)
		b.toggle_mode = true
		b.pressed.connect(func():
			_story_chapter = i
			_story_text.set_meta("sig", ""))
		header.add_child(b)
		_story_tabs.append(b)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(fill)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_story(false))
	header.add_child(back)
	_story_text = RichTextLabel.new()
	_story_text.bbcode_enabled = true
	_story_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_text.add_theme_color_override("default_color", Color(0.25, 0.18, 0.12))
	_story_text.add_theme_font_size_override("normal_font_size", 13)
	box.add_child(_story_text)


## 開くときは、いまの時代の章から
func _open_story(on: bool) -> void:
	if on:
		_story_chapter = maxi(0, GameState.Story.chapter_of(str(GameState.era()["name"])))
		_story_text.set_meta("sig", "")
		GameState.story_read()
	_open_overlay(_story_panel, on)


func _refresh_story() -> void:
	_story_button.text = "日記！" if GameState.story_unread > 0 else "日記"
	_story_panel.position = _inn.position
	if not _story_panel.visible:
		return
	var S := GameState.Story
	for i in _story_tabs.size():
		var open := GameState.story_pages.has(S.key(i, 0))
		_story_tabs[i].disabled = not open
		_story_tabs[i].button_pressed = i == _story_chapter
		_story_tabs[i].tooltip_text = S.CHAPTERS[i]["title"] if open else "まだ読めません（%sの時代に着くと）" % S.CHAPTERS[i]["era"]
	var sig := "%d|%d" % [_story_chapter, GameState.story_pages.size()]
	if _story_text.get_meta("sig", "") == sig:
		return
	_story_text.set_meta("sig", sig)
	var ch: Dictionary = S.CHAPTERS[_story_chapter]
	var lines := ["[b]第%s章　%s[/b]（%s）" % [KANJI_NUM[_story_chapter], ch["title"], ch["era"]]]
	var hints := ["", "（この時代で★%dになると読めます）" % S.PAGE_STARS, "（この時代の目標を果たすと読めます）"]
	for p in 3:
		if GameState.story_pages.has(S.key(_story_chapter, p)):
			lines.append("　" + str(ch["pages"][p]))
		else:
			lines.append("[color=#8a7a66]　……%s[/color]" % hints[p])
	var clues := GameState.story_clues(_story_chapter)
	if not clues.is_empty():
		var names := []
		for k in clues:
			names.append(str(k["name"]) + ("（気づいた人がいた）" if k.get("found", false) else ""))
		lines.append("[color=#6a5a46]蔵の手がかり：%s[/color]" % "、".join(names))
	_story_text.text = "\n".join(lines)


# ---------------------------------------------------------------- 宿の図鑑

func _build_book_panel() -> void:
	_book_panel = Panel.new()
	_book_panel.size = INN_SIZE
	_book_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.2, 0.24, 0.22, 0.97)))
	_book_panel.visible = false
	add_child(_book_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = INN_SIZE - Vector2(28, 12)
	box.add_theme_constant_override("separation", 3)
	_book_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "宿の図鑑"
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	_book_summary = Label.new()
	_book_summary.add_theme_font_size_override("font_size", 12)
	_book_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_book_summary)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_book_panel, false))
	header.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_book_box = VBoxContainer.new()
	_book_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_box.add_theme_constant_override("separation", 2)
	scroll.add_child(_book_box)


func _refresh_book() -> void:
	var c := GameState.book_count()
	_book_button.text = "図鑑 %d" % c.x
	_book_panel.position = _inn.position
	if not _book_panel.visible:
		return
	var next := (c.x / GameState.BOOK_STEP + 1) * GameState.BOOK_STEP
	_book_summary.text = "　%d / %d 件・収入 +%d%%（あと%d件で +%d%%）" % [c.x, c.y, int(round((GameState.book_multiplier() - 1.0) * 100.0)), maxi(0, next - c.x), int(round(GameState.BOOK_BONUS * 100.0))]
	var sig := "%d|%s|%d" % [c.x, ",".join(GameState.combos_on), GameState.generation]
	if _book_box.get_meta("sig", "") == sig:
		return
	_book_box.set_meta("sig", sig)
	for ch in _book_box.get_children():
		ch.queue_free()
	var later := []
	for sec in GameState.book_sections():
		if not GameState.shows("book") and sec["name"] in BOOK_LATER:
			later.append(sec["name"])
			continue
		var got := 0
		var names := []
		for en in sec["entries"]:
			if en["got"]:
				got += 1
				names.append(en["name"])
			elif en.has("hint"):
				names.append("？（%s）" % en["hint"])
			else:
				names.append("？？？")
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 12)
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		l.text = "%s（%d/%d）：%s" % [sec["name"], got, sec["entries"].size(), "、".join(names)]
		if got == sec["entries"].size():
			l.modulate = Color(1.0, 0.9, 0.6)
		_book_box.add_child(l)
	if not later.is_empty():
		var lt := Label.new()
		lt.add_theme_font_size_override("font_size", 12)
		lt.modulate = Color(1, 1, 1, 0.6)
		lt.text = "3代目から開く頁：%s" % "・".join(later)
		_book_box.add_child(lt)


# ---------------------------------------------------------------- 頼みごと

const BOOK_LATER := ["湯のブレンド", "組み合わせ", "復活祭"]   # 3代目から見せる図鑑の頁


func _build_req_panel() -> void:
	_req_panel = Panel.new()
	_req_panel.size = INN_SIZE
	_req_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.22, 0.2, 0.26, 0.97)))
	_req_panel.visible = false
	add_child(_req_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = INN_SIZE - Vector2(28, 12)
	box.add_theme_constant_override("separation", 3)
	_req_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "頼みごと"
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	_req_summary = Label.new()
	_req_summary.add_theme_font_size_override("font_size", 12)
	_req_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_req_summary)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_req_panel, false))
	header.add_child(back)
	for i in GameState.Requests.SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		var text := Label.new()
		text.add_theme_font_size_override("font_size", 12)
		text.clip_text = true
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(text)
		var line := HBoxContainer.new()
		col.add_child(line)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 8)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.6, 0.8, 1.0)
		fill.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		line.add_child(bar)
		var count := Label.new()
		count.add_theme_font_size_override("font_size", 11)
		count.custom_minimum_size = Vector2(150, 0)
		line.add_child(count)
		var claim := Button.new()
		claim.custom_minimum_size = Vector2(96, 0)
		claim.add_theme_font_size_override("font_size", 12)
		claim.pressed.connect(func(): GameState.claim_request(i))
		row.add_child(claim)
		var swap := Button.new()
		swap.add_theme_font_size_override("font_size", 11)
		swap.tooltip_text = "ほかの頼みに取り替える（取り替えたら5分待ちます）"
		swap.pressed.connect(func(): GameState.swap_request(i))
		row.add_child(swap)
		_req_rows.append({"text": text, "bar": bar, "count": count, "claim": claim, "swap": swap})
	var hint := Label.new()
	hint.text = "頼みごとに期限はありません。片づけたらお礼を受け取ると、少しして次の頼みが来ます"
	hint.add_theme_font_size_override("font_size", 11)
	hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	hint.modulate = Color(1, 1, 1, 0.75)
	box.add_child(hint)


func _refresh_requests() -> void:
	var n_ready := 0
	for i in GameState.requests.size():
		if GameState.request_done(i):
			n_ready += 1
	_req_button.text = "頼み！%d" % n_ready if n_ready > 0 else "頼み"
	_req_panel.position = _inn.position
	if not _req_panel.visible:
		return
	_req_summary.text = "　これまでに %d 件" % GameState.requests_done
	var sw := GameState.swap_wait()
	for i in _req_rows.size():
		var r: Dictionary = _req_rows[i]
		var def := GameState.request_def(i)
		r["claim"].visible = not def.is_empty()
		r["swap"].visible = not def.is_empty()
		r["bar"].visible = not def.is_empty()
		if def.is_empty():
			r["text"].text = "（次の頼みを待っています）"
			r["count"].text = ""
			continue
		r["text"].text = "%s「%s」　%s" % [GameState.Requests.from_name(def), def["line"], GameState.request_text(i)]
		var need := float(GameState.requests[i]["need"])
		var got := GameState.request_progress(i)
		r["bar"].max_value = need
		r["bar"].value = got
		var extra := ""
		if def.has("fame"):
			extra += "・知名度+%d" % int(def["fame"])
		if def.has("bond"):
			extra += "・なつき度+%d" % int(def["bond"])
		if def.get("scale", "") == "rate":
			r["count"].text = "%s / %s円" % [_format(got), _format(need)]
		else:
			r["count"].text = "%d / %d" % [int(got), int(need)]
		var done := GameState.request_done(i)
		r["claim"].text = "お礼 %s円%s" % [_format(GameState.request_reward(i)), extra] if done else "お礼 %s円" % _format(GameState.request_reward(i))
		r["claim"].disabled = not done
		r["swap"].text = "取替" if sw <= 0.0 else "取替 %d分" % ceili(sw / 60.0)
		r["swap"].disabled = not GameState.can_swap_request(i)


# ---------------------------------------------------------------- ペット

func _build_pet_panel() -> void:
	_pet_panel = Panel.new()
	_pet_panel.size = INN_SIZE
	_pet_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.24, 0.24, 0.18, 0.97)))
	_pet_panel.visible = false
	add_child(_pet_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = INN_SIZE - Vector2(28, 12)
	box.add_theme_constant_override("separation", 3)
	_pet_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "ペット"
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	_pet_summary = Label.new()
	_pet_summary.add_theme_font_size_override("font_size", 12)
	_pet_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pet_summary.clip_text = true
	header.add_child(_pet_summary)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_pet_panel, false))
	header.add_child(back)
	for i in GameState.Pets.MAX:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		box.add_child(row)
		var name_edit := LineEdit.new()
		name_edit.custom_minimum_size = Vector2(84, 0)
		name_edit.max_length = 8
		name_edit.add_theme_font_size_override("font_size", 12)
		name_edit.tooltip_text = "名前を変えられます（Enter で決定）"
		name_edit.text_submitted.connect(func(t):
			GameState.rename_pet(i, t)
			name_edit.release_focus())
		name_edit.focus_exited.connect(func(): GameState.rename_pet(i, name_edit.text))
		row.add_child(name_edit)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 11)
		label.clip_text = true
		col.add_child(label)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 7)
		bar.show_percentage = false
		bar.max_value = GameState.Pets.BOND_MAX
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(1.0, 0.6, 0.7)
		fill.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		col.add_child(bar)
		var pet_b := Button.new()
		pet_b.add_theme_font_size_override("font_size", 12)
		pet_b.pressed.connect(func(): GameState.pet_pet(i))
		row.add_child(pet_b)
		var feed_b := Button.new()
		feed_b.add_theme_font_size_override("font_size", 12)
		feed_b.pressed.connect(func(): GameState.feed_pet(i))
		row.add_child(feed_b)
		var rel := Button.new()
		rel.text = "見送る"
		rel.add_theme_font_size_override("font_size", 11)
		rel.tooltip_text = "里に帰す（懐いた動物はまた迎えられ、迷い子は先の代でまた来ることがあります）"
		rel.pressed.connect(func(): GameState.release_pet(i))
		row.add_child(rel)
		_pet_rows.append({"box": row, "label": label, "bar": bar, "name": name_edit, "pet": pet_b, "feed": feed_b})
	_pet_adopt_row = HBoxContainer.new()
	_pet_adopt_row.add_theme_constant_override("separation", 6)
	box.add_child(_pet_adopt_row)
	var hint := Label.new()
	hint.text = "なでる・ごはんで、なつき度が上がり、その子の得意な助けが強くなります（下がりません）。代を譲っても宿に残ります。景色の中の子をクリックしてもなでられます"
	hint.add_theme_font_size_override("font_size", 11)
	hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	hint.modulate = Color(1, 1, 1, 0.75)
	box.add_child(hint)


func _refresh_pets() -> void:
	var waiting := GameState.adoptable().size()
	_pet_button.text = "ペット！" if waiting > 0 and GameState.pets.size() < GameState.Pets.MAX else "ペット"
	_pet_panel.position = _inn.position
	if not _pet_panel.visible:
		return
	_pet_summary.text = "　%d / %d 匹" % [GameState.pets.size(), GameState.Pets.MAX]
	for i in _pet_rows.size():
		var r: Dictionary = _pet_rows[i]
		r["box"].visible = i < GameState.pets.size()
		if not r["box"].visible:
			continue
		var pet: Dictionary = GameState.pets[i]
		var def := GameState.Pets.get_def(pet["species"])
		if not r["name"].has_focus():
			r["name"].text = pet["name"]
		r["label"].text = "%s・%s　%s +%d%%" % [def["name"], GameState.Pets.bond_word(float(pet["bond"])), def["text"], int(round(GameState.Pets.effect_value(pet) * 100.0))]
		r["bar"].value = float(pet["bond"])
		var pw := float(pet["pet_wait"])
		r["pet"].text = "なでる" if pw <= 0.0 else "なでる %d分" % ceili(pw / 60.0)
		r["pet"].disabled = not GameState.can_pet(i)
		var fw := float(pet["feed_wait"])
		r["feed"].text = "ごはん %s円" % _format(GameState.pet_feed_cost()) if fw <= 0.0 else "ごはん %d分" % ceili(fw / 60.0)
		r["feed"].disabled = not GameState.can_feed_pet(i)
	# 迎えられる子（数が変わったときだけ作り直す）
	var list := GameState.adoptable()
	var sig := "%s|%d" % [",".join(list), GameState.pets.size()]
	if _pet_adopt_row.get_meta("sig", "") == sig:
		return
	_pet_adopt_row.set_meta("sig", sig)
	for c in _pet_adopt_row.get_children():
		c.queue_free()
	if list.is_empty():
		var none := Label.new()
		none.text = "餌づけで懐いた動物や、時代ごとに軒下へ来る迷い子を迎えられます"
		none.add_theme_font_size_override("font_size", 11)
		none.modulate = Color(1, 1, 1, 0.6)
		_pet_adopt_row.add_child(none)
		return
	for id in list:
		var def := GameState.Pets.get_def(id)
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 12)
		b.text = "%sを迎える（%s）" % [def["name"], def["text"]]
		b.disabled = GameState.pets.size() >= GameState.Pets.MAX
		if b.disabled:
			b.tooltip_text = "いっぱいです。だれかを見送ると迎えられます"
		b.pressed.connect(func(): GameState.adopt(id))
		_pet_adopt_row.add_child(b)
		if id == GameState.stray:
			var no := Button.new()
			no.text = "見送る"
			no.add_theme_font_size_override("font_size", 11)
			no.pressed.connect(func(): GameState.decline_stray())
			_pet_adopt_row.add_child(no)


# ---------------------------------------------------------------- 施設への配置

func _build_post_panel() -> void:
	_post_panel = Panel.new()
	_post_panel.size = INN_SIZE
	_post_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.2, 0.22, 0.27, 0.97)))
	_post_panel.visible = false
	add_child(_post_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = INN_SIZE - Vector2(28, 12)
	box.add_theme_constant_override("separation", 3)
	_post_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "施設への配置"
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	_post_summary = Label.new()
	_post_summary.add_theme_font_size_override("font_size", 12)
	_post_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_post_summary.clip_text = true
	_post_summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(_post_summary)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_post_panel, false))
	header.add_child(back)

	# 施設を選ぶ（上の段）→ その施設で働く人（左）と、ここに置ける人（右）
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	box.add_child(tabs)
	for p in GameState.POSTS:
		var t := Button.new()
		t.toggle_mode = true
		t.focus_mode = Control.FOCUS_NONE
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_font_size_override("font_size", 12)
		t.add_theme_color_override("font_pressed_color", Color(0.75, 0.3, 0.1))   # 選んでいる施設は文字の色を変える
		t.tooltip_text = "%s：%s（景色では、ここに置いた人の足もとにこの色の丸が出ます）" % [GameState.POSTS[p]["name"], GameState.POSTS[p]["desc"]]
		t.icon = _dot_icon(GameState.POSTS[p].get("color", Color(0.7, 0.7, 0.7)))   # 景色の足もとの色と同じ
		var post: String = p
		t.pressed.connect(func(): _post_sel = post; _post_shown = ""; _refresh_posts())
		tabs.add_child(t)
		_post_tabs[p] = t
	_post_info = Label.new()
	_post_info.add_theme_font_size_override("font_size", 11)
	_post_info.modulate = Color(1, 1, 1, 0.75)
	_post_info.clip_text = true
	box.add_child(_post_info)
	var fac_row := HBoxContainer.new()
	fac_row.add_theme_constant_override("separation", 8)
	box.add_child(fac_row)
	_post_fac_label = Label.new()
	_post_fac_label.add_theme_font_override("font", BODY_FONT)
	_post_fac_label.add_theme_font_size_override("font_size", 13)
	_post_fac_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	_post_fac_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_post_fac_label.clip_text = true
	fac_row.add_child(_post_fac_label)
	_post_fac_button = Button.new()
	_post_fac_button.focus_mode = Control.FOCUS_NONE
	_post_fac_button.add_theme_font_size_override("font_size", 12)
	_post_fac_button.pressed.connect(func(): GameState.upgrade_fac(GameState.fac_of_post(_post_sel)))
	fac_row.add_child(_post_fac_button)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8)
	box.add_child(cols)
	_post_here = _post_column(cols)
	_post_others = _post_column(cols)


## 配置の画面の1列（スクロールする縦の並び）
func _post_column(parent: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 1)
	scroll.add_child(list)
	return list


func _post_heading(list: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	list.add_child(l)


## 1人ぶんの行：名前・役割・その施設で効く能力のランク・Lv、右にボタン
func _post_member_row(list: VBoxContainer, i: int, button_text: String, to_post: String, note: String) -> void:
	var m: Dictionary = GameState.staff[i]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	list.add_child(row)
	var l := Label.new()
	var stat: String = GameState.POSTS[_post_sel]["stat"]
	var power := ""
	if stat != "":
		power = "　%s%s" % [stat, GameState.StaffTraits.rank(GameState.StaffTraits.stat(m, stat))]
	l.text = "%s（%s）Lv%d%s%s" % [m["name"], m["role"], int(m["level"]), power, note]
	l.add_theme_font_size_override("font_size", 12)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(l)
	if button_text == "":
		return
	var b := Button.new()
	b.text = button_text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	b.pressed.connect(func(): GameState.set_post(i, to_post))
	row.add_child(b)


func _refresh_posts() -> void:
	_post_panel.position = _inn.position
	if not _post_panel.visible:
		return
	var parts := []
	for p in ["bath", "food", "stay", "shop"]:
		parts.append("%s+%d%%" % [GameState.POSTS[p]["name"], int(round(GameState.post_bonus(p) * 100.0))])
	_post_summary.text = "　" + "・".join(parts) + "・防衛の力 %d" % int(GameState.defense_power())
	if not GameState.raid.is_empty():
		_post_summary.text = "　腕試し：%s（%d波目・強さ%d）こちら%d" % [GameState.raid["enemy"]["name"], int(GameState.raid["wave"]) + 1, int(GameState.raid_strength(int(GameState.raid["wave"]))), int(GameState.defense_power())]
	# 持ち場のLv：ここで働く人は、このLvまでしか上がらない
	var fac := GameState.fac_of_post(_post_sel)
	_post_fac_button.visible = fac != ""
	if fac == "":
		_post_fac_label.text = "裏方の人のLvは、いちばん高い持ち場のLv（%d）まで上がります" % GameState.level_cap({"post": "back"})
	else:
		var capped := GameState.fac_capped(fac)
		_post_fac_label.text = "%s Lv%d：ここで働く人はLv%dまで%s" % [GameState.FACS[fac]["name"], GameState.fac_level(fac), GameState.fac_level(fac), ("（%d人が上限で止まっています）" % capped) if capped > 0 else ""]
		_post_fac_button.text = "%sのLvを上げる（%s 円）" % [GameState.FACS[fac]["name"], _format(GameState.fac_cost(fac))]
		_post_fac_button.disabled = not GameState.can_upgrade_fac(fac)
	var key := _post_sel + str(GameState.staff.map(func(m): return [m["name"], m["role"], m["level"], m.get("post", ""), GameState.is_away(m)]))
	if key == _post_shown:
		return
	_post_shown = key
	# 施設の段：人数と上乗せ
	for p in _post_tabs:
		var n := 0
		for m in GameState.staff:
			if m.get("post", "") == p:
				n += 1
		var t: Button = _post_tabs[p]
		t.button_pressed = p == _post_sel
		var eff := ""
		if p in ["bath", "food", "stay", "shop"]:
			eff = " +%d%%" % int(round(GameState.post_bonus(p) * 100.0))
		t.text = "%s %d人%s" % [GameState.POSTS[p]["name"], n, eff]
	var def: Dictionary = GameState.POSTS[_post_sel]
	var stat: String = def["stat"]
	_post_info.text = "%s：%s。%s" % [def["name"], def["desc"], ("%sが高い人ほど効きます（S〜D）" % stat) if stat != "" else "配置の効果はなく、役割の仕事だけします"]
	if _post_sel == "bath" or _post_sel == "food" or _post_sel == "stay" or _post_sel == "shop":
		_post_info.text += "。上限 +%d%%" % int(GameState.POST_CAP * 100.0)
	for list in [_post_here, _post_others]:
		for c in list.get_children():
			c.queue_free()
	if GameState.staff.is_empty():
		_post_heading(_post_here, "従業員がいません。雇用所で雇いましょう")
		return
	# 左：この施設で働いている人（外すと裏方へ）
	var here := []
	var others := []
	for i in GameState.staff.size():
		(here if GameState.staff[i].get("post", "") == _post_sel else others).append(i)
	_post_heading(_post_here, "%sで働く人（%d人）" % [def["name"], here.size()])
	if here.is_empty():
		var none := Label.new()
		none.text = "　まだ誰もいません。右から選んでください"
		none.add_theme_font_size_override("font_size", 11)
		none.modulate = Color(1, 1, 1, 0.6)
		_post_here.add_child(none)
	for i in here:
		var away := "・遠征中" if GameState.is_away(GameState.staff[i]) else ""
		_post_member_row(_post_here, i, "" if _post_sel == "back" else "外す", "back", away)
	# 右：ほかの人。この施設で効く能力の高い順
	if stat != "":
		others.sort_custom(func(a, b): return GameState.StaffTraits.stat(GameState.staff[a], stat) > GameState.StaffTraits.stat(GameState.staff[b], stat))
	_post_heading(_post_others, "ここに置く" + ("（%sの高い順）" % stat if stat != "" else ""))
	for i in others:
		var m: Dictionary = GameState.staff[i]
		var now: String = GameState.POSTS.get(m.get("post", ""), {"name": "宿"})["name"]
		var rec := "◎" if _post_sel != "back" and GameState.recommended_posts(m)[0][0] == _post_sel else ""   # ここがおすすめの人
		_post_member_row(_post_others, i, "ここへ", _post_sel, "・いま%s%s%s" % [now, "・遠征中" if GameState.is_away(m) else "", "・◎おすすめ" if rec != "" else ""])


# ---------------------------------------------------------------- 宿の方針と名物料理

func _build_policy_panel() -> void:
	_policy_panel = Panel.new()
	_policy_panel.size = INN_SIZE
	_policy_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.26, 0.2, 0.16, 0.97)))
	_policy_panel.visible = false
	add_child(_policy_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = INN_SIZE - Vector2(28, 12)
	box.add_theme_constant_override("separation", 3)
	_policy_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "宿の方針と名物料理"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_policy_note = Label.new()
	_policy_note.add_theme_font_size_override("font_size", 12)
	_policy_note.modulate = Color(1, 1, 1, 0.75)
	header.add_child(_policy_note)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_policy_panel, false))
	header.add_child(back)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 4)
	box.add_child(grid)
	for p in GameState.Policies.POLICIES:
		var b := Button.new()
		b.text = p["name"]
		b.toggle_mode = true
		b.tooltip_text = p["desc"]
		b.add_theme_font_size_override("font_size", 12)
		b.custom_minimum_size = Vector2(96, 0)
		var id: String = p["id"]
		b.pressed.connect(func(): GameState.set_policy(id))
		grid.add_child(b)
		_policy_buttons[id] = b
	_policy_desc = Label.new()
	_policy_desc.add_theme_font_size_override("font_size", 12)
	_policy_desc.clip_text = true
	_policy_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_policy_desc)

	var sep := HSeparator.new()
	box.add_child(sep)
	_dish_row = HBoxContainer.new()
	_dish_row.add_theme_constant_override("separation", 6)
	box.add_child(_dish_row)
	_dish_desc = Label.new()
	_dish_desc.add_theme_font_size_override("font_size", 12)
	_dish_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_dish_desc.modulate = Color(1, 1, 1, 0.85)
	box.add_child(_dish_desc)


func _refresh_policy() -> void:
	_policy_panel.position = _inn.position
	if not _policy_panel.visible:
		return
	var P := GameState.Policies
	var unlocked := GameState.policy_unlocked()
	var cost := GameState.policy_cost()
	if not unlocked:
		_policy_note.text = "★%dになると選べます　" % P.UNLOCK_STARS
	elif cost == 0:
		_policy_note.text = "1回目は無料　"
	else:
		_policy_note.text = "変えるのに %s 円　" % _format(cost)
	for id in _policy_buttons:
		var b: Button = _policy_buttons[id]
		b.set_pressed_no_signal(GameState.policy == id)
		b.disabled = not unlocked or (GameState.policy != id and GameState.coins < cost)
	var cur := P.policy_def(GameState.policy)
	_policy_desc.text = "いまの方針：%s（%s）" % [cur["name"], cur["desc"]] if not cur.is_empty() else "方針を選ぶと、その噂が広まりやすくなり、小さな効果がつきます（代替わりで選び直し）"

	var key := "%s|%s|%d" % [GameState.dish, GameState.dish_choices, GameState.kitchen_level]
	if key == _dish_shown:
		return
	_dish_shown = key
	for c in _dish_row.get_children():
		c.queue_free()
	var label := Label.new()
	label.text = "名物料理："
	_dish_row.add_child(label)
	if GameState.dish != "":
		var d := P.dish_def(GameState.dish)
		var name_label := Label.new()
		name_label.text = d["name"]
		name_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
		_dish_row.add_child(name_label)
		_dish_desc.text = "%s。%s" % [d["line"], d["desc"]]
		if GameState.dish_choices.size() == 2:   # 開発で新しい料理ができた：入れ替えるか選べる
			var nd := P.dish_def(GameState.dish_choices[1])
			var swap := Button.new()
			swap.text = "「%s」に替える" % nd["name"]
			swap.tooltip_text = "%s。%s" % [nd["line"], nd["desc"]]
			swap.pressed.connect(func(): GameState.choose_dish(1); _show_notice("名物料理を「%s」に替えました" % nd["name"]))
			_dish_row.add_child(swap)
			var keep := Button.new()
			keep.text = "このまま"
			keep.pressed.connect(func(): GameState.choose_dish(0))
			_dish_row.add_child(keep)
			_dish_desc.text += "　／新しい料理「%s」：%s" % [nd["name"], nd["desc"]]
	elif not GameState.dish_choices.is_empty():
		var lines := []
		for i in GameState.dish_choices.size():
			var d := P.dish_def(GameState.dish_choices[i])
			var b := Button.new()
			b.text = d["name"]
			b.tooltip_text = "%s。%s" % [d["line"], d["desc"]]
			b.pressed.connect(func(): GameState.choose_dish(i); _show_notice("名物料理を「%s」に決めました" % d["name"]))
			_dish_row.add_child(b)
			lines.append("%s：%s" % [d["name"], d["desc"]])
		_dish_desc.text = "看板メニューを1つ選んでください（この代のあいだ）。" + "　".join(lines)
	else:
		var none := Label.new()
		none.text = "まだありません"
		_dish_row.add_child(none)
		_dish_desc.text = "台所をはじめて広げると、看板メニューを3つの候補から選べます"


# ---------------------------------------------------------------- 湯の帳面（湯の勢い・復活祭・ブレンド）

func _build_spring_panel() -> void:
	_spring_panel = Panel.new()
	_spring_panel.size = INN_SIZE + Vector2(0, SPRING_EXTRA)
	_spring_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.16, 0.24, 0.26, 0.97)))
	_spring_panel.visible = false
	add_child(_spring_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = _spring_panel.size - Vector2(28, 12)
	box.add_theme_constant_override("separation", 3)
	_spring_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "温泉"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_spring_panel, false))
	header.add_child(back)

	# 湯の勢い
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 6)
	box.add_child(vrow)
	_vigor_label = Label.new()
	_vigor_label.custom_minimum_size = Vector2(150, 0)
	vrow.add_child(_vigor_label)
	_vigor_bar = ProgressBar.new()
	_vigor_bar.custom_minimum_size = Vector2(0, 14)
	_vigor_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vigor_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_vigor_bar.show_percentage = false
	_vigor_bar.min_value = GameState.Blends.VIGOR_MIN * 100.0
	_vigor_bar.max_value = 100.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.45, 0.75, 0.9)
	fill.set_corner_radius_all(3)
	_vigor_bar.add_theme_stylebox_override("fill", fill)
	vrow.add_child(_vigor_bar)
	_rest_spring_button = Button.new()
	_rest_spring_button.text = "休ませる"
	_rest_spring_button.tooltip_text = "勢いが戻るまで、入浴料は入りません（7割から1分ほど）"
	_rest_spring_button.pressed.connect(func(): GameState.rest_spring())
	vrow.add_child(_rest_spring_button)
	_redig_button = Button.new()
	_redig_button.tooltip_text = "お金を払って、すぐに勢いを戻す"
	_redig_button.pressed.connect(func(): GameState.redig_spring())
	vrow.add_child(_redig_button)
	_spring_status = Label.new()
	_spring_status.add_theme_font_size_override("font_size", 12)
	_spring_status.clip_text = true
	_spring_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_spring_status)

	# ブレンド
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 4)
	box.add_child(brow)
	var bl := Label.new()
	bl.text = "混ぜる："
	brow.add_child(bl)
	for sp in GameState.SPRINGS:
		if not GameState.Blends.BASE.has(sp["id"]):
			continue   # 混ぜられるのは、はじまりの5つの泉だけ
		var b := Button.new()
		b.text = sp["name"]
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 12)
		var id: String = sp["id"]
		b.toggled.connect(func(on): _toggle_blend_pick(id, on))
		brow.add_child(b)
		_blend_buttons[id] = b
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(spacer)
	_blend_button = Button.new()
	_blend_button.pressed.connect(_on_blend_pressed)
	brow.add_child(_blend_button)
	_blend_preview = Label.new()
	_blend_preview.add_theme_font_size_override("font_size", 12)
	_blend_preview.clip_text = true
	_blend_preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(_blend_preview)
	_blend_book_label = Label.new()
	_blend_book_label.add_theme_font_size_override("font_size", 11)
	_blend_book_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_blend_book_label.modulate = Color(1, 1, 1, 0.8)
	box.add_child(_blend_book_label)

	# 上に、湯船と採掘の行（宿のタブから移した）。湯の勢いから下は、温泉ができてから
	var pool_row := HBoxContainer.new()
	pool_row.add_theme_constant_override("separation", 6)
	_pool_label = Label.new()
	_pool_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pool_row.add_child(_pool_label)
	pool_row.add_child(_upgrade_button)
	var drill_row := HBoxContainer.new()
	drill_row.add_theme_constant_override("separation", 6)
	drill_row.add_child(_drill_label)
	drill_row.add_child(_drill_button)
	_spring_body = VBoxContainer.new()
	_spring_body.add_theme_constant_override("separation", 3)
	for c in box.get_children().slice(1):
		box.remove_child(c)
		_spring_body.add_child(c)
	for c in [pool_row, drill_row, _spring_body]:
		box.add_child(c)


func _toggle_blend_pick(id: String, on: bool) -> void:
	_blend_pick.erase(id)
	if on:
		_blend_pick.append(id)
		if _blend_pick.size() > 3:
			var oldest: String = _blend_pick.pop_front()
			_blend_buttons[oldest].set_pressed_no_signal(false)
	_refresh_spring()


func _on_blend_pressed() -> void:
	var def := GameState.make_blend(_blend_pick)
	if def.is_empty():
		return
	for id in _blend_pick:
		_blend_buttons[id].set_pressed_no_signal(false)
	_blend_pick = []
	_show_notice("「%s」ができました：%s" % [def["name"], GameState.Blends.effect_text(def)])
	_refresh_spring()


## ブレンド図鑑の名前（まだのものは ？？？）
func _blend_book_names() -> String:
	var names := []
	for k in GameState.Blends.RECIPES:
		names.append(GameState.Blends.RECIPES[k]["name"] if GameState.blend_book.has(k) else "？？？")
	return "、".join(names)


func _refresh_spring() -> void:
	_spring_panel.position = _inn.position - Vector2(0, SPRING_EXTRA)
	if not _spring_panel.visible:
		return
	var has_pool := GameState.has_built("pool")
	_spring_body.visible = has_pool
	_pool_label.text = "湯の質 Lv%d・%s" % [GameState.baths, GameState.best_spring_name()] if has_pool else "温泉はまだありません。作ると最初の源泉が湧きます"
	var B := GameState.Blends
	var v := GameState.vigor
	_vigor_label.text = "湯の勢い %d%%" % int(round(v * 100.0))
	_vigor_bar.value = v * 100.0
	_rest_spring_button.disabled = GameState.resting or v >= 1.0
	_rest_spring_button.text = "休ませ中" if GameState.resting else "休ませる"
	_redig_button.text = "掘り直す（%s 円）" % _format(GameState.redig_cost())
	_redig_button.disabled = not GameState.can_redig()
	var fest := GameState.festival_def()
	if not fest.is_empty():
		_spring_status.text = "復活祭「%s」の最中：%s（あと%d秒）" % [fest["name"], fest["desc"], int(GameState.festival.get("left", 0.0))]
	elif GameState.resting:
		_spring_status.text = "湯を休ませています。入浴料は入りません。全快すると復活祭が起きます"
	else:
		_spring_status.text = "入浴料 ×%.2f。客が湯を使うほど下がります（7割より下がりません）" % v

	for id in _blend_buttons:
		var b: Button = _blend_buttons[id]
		b.disabled = not GameState.springs.has(id)
		if b.disabled and _blend_pick.has(id):
			_blend_pick.erase(id)
			b.set_pressed_no_signal(false)
	var cur := ""
	if GameState.blend != "":
		var d := B.get_def(GameState.blend)
		cur = "いまの湯：%s（%s）　" % [d["name"], B.effect_text(d)]
	if _blend_pick.size() < 2:
		_blend_preview.text = cur + ("掘り当てた源泉を2つか3つ選んでください" if GameState.springs.size() >= 2 else "源泉を2つ掘り当てると、混ぜられます")
		_blend_button.text = "混ぜる"
		_blend_button.disabled = true
	else:
		var key := B.key_of(_blend_pick, GameState.spring_order())
		var known := GameState.blend_book.has(key)
		var what := "？？？（混ぜてみるまでわからない）"
		if known:
			var d := B.get_def(key)
			what = "%s：%s。%s" % [d["name"], B.effect_text(d), d["line"]]
		_blend_preview.text = cur + "できる湯：" + what
		_blend_button.text = "混ぜる（%s 円）" % _format(GameState.blend_cost(_blend_pick))
		_blend_button.disabled = not GameState.can_blend(_blend_pick)
	_blend_book_label.text = "湯のブレンド図鑑（%d/%d）：%s" % [GameState.blend_book_count(), B.RECIPES.size(), _blend_book_names()]


# ---------------------------------------------------------------- システム画面とTOP画面

func _build_system_panel() -> void:
	_system_panel = Panel.new()
	_system_panel.size = INN_SIZE
	_system_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.2, 0.18, 0.16, 0.97)))
	_system_panel.visible = false
	add_child(_system_panel)

	var box := VBoxContainer.new()
	box.position = Vector2(14, 8)
	box.size = INN_SIZE - Vector2(28, 16)
	box.add_theme_constant_override("separation", 6)
	_system_panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "システム"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_system_panel, false))
	header.add_child(back)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var save := Button.new()
	save.text = "セーブ"
	save.pressed.connect(_on_save_pressed)
	row.add_child(save)
	var top := Button.new()
	top.text = "TOP画面に戻る"
	top.pressed.connect(_on_top_pressed)
	row.add_child(top)
	var reset := Button.new()
	reset.text = "最初から"
	reset.tooltip_text = "家訓・伝説・宿帳・日誌もすべて消えます（湯治の記録と設定は残ります）"
	reset.pressed.connect(_confirm.bind(reset, _on_new_game))
	row.add_child(reset)
	var quit := Button.new()
	quit.text = "ゲームを終了"
	quit.tooltip_text = "セーブして終了"
	quit.pressed.connect(_on_quit_pressed)
	row.add_child(quit)

	_save_label = Label.new()
	_save_label.add_theme_font_size_override("font_size", 12)
	_save_label.modulate = Color(1, 1, 1, 0.75)
	box.add_child(_save_label)

	# 設定が増えて縦に収まらなくなったので、2列に並べる
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 0)
	box.add_child(grid)
	_add_settings(grid)


## 設定のチェックを並べる（TOP画面とシステム画面で同じものを使う）
func _add_settings(box: Container) -> void:
	for key in Settings.DEFAULTS:
		var cb := CheckBox.new()
		cb.text = Settings.LABELS[key]
		cb.add_theme_font_size_override("font_size", 13)
		cb.button_pressed = Settings.get_value(key)
		cb.set_meta("key", key)
		cb.toggled.connect(_on_setting_toggled.bind(key))
		if box is GridContainer:
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(cb)
		_setting_checks.append(cb)
	# 画面の大きさ（文字やボタンをまとめて大きくする）
	var row := HBoxContainer.new()
	var lab := Label.new()
	lab.text = "画面の大きさ"
	lab.add_theme_font_size_override("font_size", 13)
	row.add_child(lab)
	var opt := OptionButton.new()
	opt.add_theme_font_size_override("font_size", 13)
	for i in Settings.UI_SCALES.size():
		var name_: String = Settings.UI_SCALE_NAMES[i]
		if i == 0:
			name_ += "（いま%d%%）" % int(round(_ui * 100.0))
		opt.add_item(name_)
	opt.select(maxi(0, Settings.UI_SCALES.find(Settings.get_ui_scale())))
	opt.tooltip_text = "文字やボタンをまとめて大きくします。自動は画面に合わせます（MacのRetinaなら200%）。入りきらない大きさは、入るところまでになります"
	opt.item_selected.connect(func(i: int):
		Settings.set_ui_scale(float(Settings.UI_SCALES[i]))
		_apply_ui_scale()
		for o in _ui_scale_opts:
			o.select(i)
			o.set_item_text(0, "自動（いま%d%%）" % int(round(_ui * 100.0))))
	row.add_child(opt)
	_ui_scale_opts.append(opt)
	box.add_child(row)


func _on_raid_changed(phase: String) -> void:
	var name_: String = GameState.raid.get("enemy", {}).get("name", "")
	match phase:
		"warn":
			_show_notice("%sが来ます！ 防衛に人を回しましょう（「配置」から）" % name_)
		"clear":
			_show_notice("腕試しで守りきった！ ご褒美が入りました")
		"lost":
			_show_notice("腕試しは相手の勝ち。何も失わず、防衛の人のいい稽古になりました")


func _on_bustle_changed(on: bool) -> void:
	if on:
		_show_notice("大繁盛！ 30秒のあいだ、客が3倍やって来ます")


func _on_setting_toggled(on: bool, key: String) -> void:
	Settings.set_value(key, on)
	if key == "day_night":
		_apply_daylight()
	if key == "scene_3d":
		_update_click_area()
	if key == "ambient" or key == "bgm":
		Sfx.refresh_loops()
	if key == "sound":
		Sfx.set_enabled(on)
	if key == "always_on_top":
		get_window().always_on_top = on
	for cb in _setting_checks:   # もう片方の画面のチェックもそろえる
		if cb.get_meta("key") == key:
			cb.set_pressed_no_signal(on)


func _refresh_system() -> void:
	_system_panel.position = _inn.position
	_title_panel.position = Vector2.ZERO
	_title_panel.size = _win_size()
	if _system_panel.visible:
		if GameState.last_saved > 0.0:
			var t := Time.get_datetime_dict_from_unix_time(int(GameState.last_saved) + _tz_offset_sec())
			_save_label.text = "最後のセーブ：%d:%02d:%02d（30秒ごとに自動でセーブしています）" % [t["hour"], t["minute"], t["second"]]
		else:
			_save_label.text = "まだセーブしていません（30秒ごとに自動でセーブします）"
	if _title_panel.visible:
		_refresh_title()


func _tz_offset_sec() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


## 消える操作は2回押しで確かめる（ダイアログを出さない）。4秒たつと元に戻る
func _confirm(button: Button, action: Callable) -> void:
	if button.has_meta("armed"):
		button.remove_meta("armed")
		button.text = button.get_meta("label")
		action.call()
		return
	button.set_meta("label", button.text)
	button.set_meta("armed", true)
	button.text = "本当に消す？ もう一度押す"
	get_tree().create_timer(4.0).timeout.connect(_disarm.bind(button))


func _disarm(button: Button) -> void:
	if button.has_meta("armed"):
		button.remove_meta("armed")
		button.text = button.get_meta("label")


func _on_save_pressed() -> void:
	GameState.save_game()
	_show_notice("セーブしました")
	_refresh()


func _on_top_pressed() -> void:
	GameState.save_game()
	_show_title(true)


func _on_new_game() -> void:
	GameState.new_game()
	_enter_game()
	_open_overlay(_system_panel, false)
	_show_notice("最初から始めました。まずは宿の名前を決めて、宿場から開業しましょう")


## TOP画面（A案）：窓いっぱいの和紙の絵に、題字の札と、暗い木の看板のボタン5つ
func _build_title_panel() -> void:
	_title_panel = Panel.new()
	_title_panel.size = BIG_SIZE
	_title_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_title_panel.visible = false
	add_child(_title_panel)
	var bg := TextureRect.new()
	bg.texture = load("res://art/ui/title_bg.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_panel.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_panel.add_child(center)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(400, 0)
	col.add_theme_constant_override("separation", 10)
	center.add_child(col)

	# 題字の札：生成りの板に、焦げ茶の二重の縁
	var sign := PanelContainer.new()
	var sst := _flat_style(Color(0.95, 0.9, 0.79, 0.97))
	sst.set_corner_radius_all(14)
	sst.border_color = Color(0.36, 0.22, 0.12)
	sst.set_border_width_all(4)
	sst.content_margin_top = 6
	sst.content_margin_bottom = 8
	sst.content_margin_left = 30
	sst.content_margin_right = 30
	sign.add_theme_stylebox_override("panel", sst)
	sign.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(sign)
	var name_label := Label.new()
	name_label.text = "♨ " + str(ProjectSettings.get_setting("application/config/name"))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 46)
	name_label.add_theme_color_override("font_color", Color(0.2, 0.11, 0.05))
	name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	sign.add_child(name_label)
	var sub := Label.new()
	sub.text = "百年つづく湯の宿を、あなたの画面の下で"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.3, 0.2, 0.12))
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	col.add_child(sub)

	# ボタン（はじめる／設定を開くと、ここが設定に入れ替わる）
	_title_main = VBoxContainer.new()
	_title_main.add_theme_constant_override("separation", 8)
	col.add_child(_title_main)
	_continue_button = _title_plank("続きから", _on_title_start)
	_title_main.add_child(_continue_button)
	_title_save_label = Label.new()
	_title_save_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_save_label.add_theme_font_size_override("font_size", 14)
	_title_save_label.add_theme_color_override("font_color", Color(0.3, 0.2, 0.12))
	_title_save_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	_title_main.add_child(_title_save_label)
	var fresh := _title_plank("はじめから", func(): pass, "セーブがあるときは、いまのデータ（家訓・伝説・宿帳も）が消えます")
	fresh.pressed.connect(_on_title_new_game.bind(fresh))
	_title_main.add_child(fresh)
	_title_fresh = fresh
	_title_main.add_child(_title_plank("お客帳", _show_title_page.bind("book"), "これまでに来てくれた名物客と常連客"))
	_title_main.add_child(_title_plank("設定", _show_title_page.bind("settings")))
	var small := HBoxContainer.new()
	small.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_main.add_child(small)
	var quit := Button.new()
	quit.text = "終了"
	quit.add_theme_font_size_override("font_size", 18)
	quit.custom_minimum_size = Vector2(140, 38)
	quit.pressed.connect(_on_quit_pressed)
	small.add_child(quit)

	# 設定：木の板の上にチェックを並べる
	_title_settings = PanelContainer.new()
	var board: StyleBox = _panel_style(Color(0.22, 0.18, 0.15, 0.97))
	board.content_margin_left = 22
	board.content_margin_right = 22
	board.content_margin_top = 14
	board.content_margin_bottom = 14
	_title_settings.add_theme_stylebox_override("panel", board)
	_title_settings.visible = false
	col.add_child(_title_settings)
	var sbox := VBoxContainer.new()
	sbox.add_theme_constant_override("separation", 4)
	_title_settings.add_child(sbox)
	var st := Label.new()
	st.text = "設定"
	st.add_theme_font_size_override("font_size", 22)
	sbox.add_child(st)
	_add_settings(sbox)
	var back := Button.new()
	back.text = "戻る"
	back.add_theme_font_size_override("font_size", 16)
	back.custom_minimum_size = Vector2(140, 36)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_show_title_page.bind("main"))
	sbox.add_child(back)

	# お客帳：名物客（宿帳）と常連客。代を越えて残る記録を、木の板に並べる
	_title_book = PanelContainer.new()
	var bboard: StyleBox = _panel_style(Color(0.22, 0.18, 0.15, 0.97))
	bboard.content_margin_left = 22
	bboard.content_margin_right = 22
	bboard.content_margin_top = 14
	bboard.content_margin_bottom = 14
	_title_book.add_theme_stylebox_override("panel", bboard)
	_title_book.visible = false
	col.add_child(_title_book)
	var bbox := VBoxContainer.new()
	bbox.add_theme_constant_override("separation", 6)
	_title_book.add_child(bbox)
	var bt := Label.new()
	bt.text = "お客帳"
	bt.add_theme_font_size_override("font_size", 24)
	bbox.add_child(bt)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bbox.add_child(scroll)
	_title_book_list = VBoxContainer.new()
	_title_book_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_book_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_title_book_list)
	var bback := Button.new()
	bback.text = "戻る"
	bback.add_theme_font_size_override("font_size", 16)
	bback.custom_minimum_size = Vector2(140, 36)
	bback.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bback.pressed.connect(_show_title_page.bind("main"))
	bbox.add_child(bback)


## TOP画面の大きなボタン：暗い木の看板（art/ui/plank_dark.png）に、生成りの筆文字
func _title_plank(text: String, action: Callable, tip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(400, 66)
	b.add_theme_font_size_override("font_size", 30)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var st := StyleBoxTexture.new()
		st.texture = load("res://art/ui/plank_dark.png")
		st.texture_margin_left = 60
		st.texture_margin_right = 60
		st.texture_margin_top = 30
		st.texture_margin_bottom = 30
		st.content_margin_top = 4
		st.content_margin_bottom = 10
		match state:
			"hover":
				st.modulate_color = Color(1.25, 1.18, 1.1)
			"pressed", "hover_pressed":
				st.modulate_color = Color(0.85, 0.8, 0.75)
			"disabled":
				st.modulate_color = Color(0.7, 0.7, 0.7, 0.7)
		b.add_theme_stylebox_override(state, st)
	var cream := Color(0.98, 0.93, 0.82)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, cream)
	b.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03))
	b.add_theme_constant_override("outline_size", 4)
	b.pressed.connect(action)
	return b


## 「続きから」：セーブの続きを、帯（画面の下）で遊ぶ
func _on_title_start() -> void:
	if GameState.has_save():
		_enter_game()
	else:
		_on_new_game()
	if GameState.opening == "":
		_set_desk(false)


## TOP画面の中のページ："main"（ボタン）/ "settings" / "book"（お客帳）
func _show_title_page(page: String) -> void:
	_title_main.visible = page == "main"
	_title_settings.visible = page == "settings"
	_title_book.visible = page == "book"
	if page == "book":
		_fill_title_book()


## お客帳の中身：名物客は会えた人だけ名前と台詞、まだの人は「？？？」と来る時代・条件。常連客は親しさ
func _fill_title_book() -> void:
	for c in _title_book_list.get_children():
		c.queue_free()
	var met := 0
	for g in GameState.Famous.GUESTS:
		if GameState.guestbook.has(g["id"]):
			met += 1
	_title_book_row("名物客　%d / %d人" % [met, GameState.Famous.GUESTS.size()], 19, Color(1.0, 0.84, 0.45))
	var era := ""
	for g in GameState.Famous.GUESTS:
		if str(g["era"]) != era:
			era = str(g["era"])
			_title_book_row("― %s ―" % era, 15, Color(0.85, 0.78, 0.66))
		var n := int(GameState.guestbook.get(g["id"], 0))
		if n > 0:
			_title_book_row("%s　（もてなした %d回）\n　「%s」" % [g["name"], n, g["line"]], 15, Color(0.99, 0.96, 0.9))
		else:
			var need := GameState.Famous.need_text(g)
			_title_book_row("？？？　（%sで来る）" % (need if need != "" else "いつか"), 15, Color(0.99, 0.96, 0.9, 0.55))
	_title_book_row("", 8, Color.WHITE)
	_title_book_row("常連客", 19, Color(1.0, 0.84, 0.45))
	for d in GameState.Regulars.LIST:
		var r: Dictionary = GameState.regulars.get(d["id"], {})
		var friend := float(r.get("friend", 0.0))
		if r.is_empty():
			_title_book_row("？？？　（まだ来ていない）", 15, Color(0.99, 0.96, 0.9, 0.55))
		else:
			_title_book_row("%s　%s（親しさ %d）　%s +%d%%" % [d["name"], GameState.Regulars.word(friend), int(friend), d["text"], int(round(float(d["value"]) * friend / GameState.Regulars.MAX * 100.0))], 15, Color(0.99, 0.96, 0.9))


func _title_book_row(text: String, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	_title_book_list.add_child(l)


func _on_title_new_game(button: Button) -> void:
	if GameState.has_save():
		_confirm(button, _on_new_game)
	else:
		_on_new_game()


func _refresh_title() -> void:
	var has := GameState.has_save()
	_continue_button.visible = has   # 続きからは、セーブがあるときだけ
	_title_save_label.visible = has
	if has:
		_title_save_label.text = "%s・%s　★%d" % [_gen_name(GameState.generation), GameState.era()["name"], GameState.stars()]


## TOP画面を出す／しまう。出ているあいだはゲーム全体が止まっている
func _show_title(on: bool) -> void:
	if on and not _desk_open:
		_set_desk(true)   # TOP画面は大きな画面いっぱいに出す
	_open_overlay(_title_panel, on)
	# TOP画面のあいだは宿を止める（はじめる・宿を管理などを押してから動き出す）。
	# 遠征・講習など、終わる時刻が決まっているものは時計どおりに進む
	# 出ているあいだはゲーム全体を止める（TOP画面だけ動く）。続きから・はじめからを押すと動き出す
	get_tree().paused = on
	_title_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_title_panel.move_to_front()   # いちばん手前（下のボタンより前）で押せるように
	_refresh_system()
	Events.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if on:
		_show_title_page("main")
	_update_click_area()


## 1234567 → "1,234,567"
# ---------------------------------------------------------------- 見た目

## パネルの見た目（A案）：暗い色の画面は木の板（縁つき）、明るい色の画面は和紙。
## 板は画面ごとの色を少しだけ乗せて、どの画面か見分けやすくする
func _panel_style(bg: Color) -> StyleBox:
	var light := bg.get_luminance() > 0.6
	var st := StyleBoxTexture.new()
	st.texture = load("res://art/ui/paper.png" if light else "res://art/ui/board.png")
	st.set_texture_margin_all(16)
	st.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	st.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	var hue := Color(1, 1, 1)
	if not light:
		var top := maxf(maxf(bg.r, bg.g), maxf(bg.b, 0.01))
		hue = Color(1, 1, 1).lerp(Color(bg.r / top, bg.g / top, bg.b / top), 0.35)
	st.modulate_color = Color(hue, bg.a)
	return st


## 色だけの角丸の板（大きな画面の看板・札など）
func _flat_style(bg: Color) -> StyleBoxFlat:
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
	t.default_font = MENU_FONT   # 文字はすべて筆文字ふう
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(st, "Button", _plank_style(st, true))   # ボタンはすべて木の看板
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for cls in ["CheckBox", "CheckButton"]:   # チェックは板にせず、木の上に文字だけ
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var e := StyleBoxEmpty.new()
			e.content_margin_left = 2
			e.content_margin_right = 2
			t.set_stylebox(st, cls, e)
		for c in ["font_color", "font_pressed_color", "font_focus_color"]:
			t.set_color(c, cls, Color(0.99, 0.96, 0.9))
		t.set_color("font_hover_color", cls, Color(1.0, 0.88, 0.55))
		t.set_color("font_hover_pressed_color", cls, Color(1.0, 0.88, 0.55))
		t.set_color("font_disabled_color", cls, Color(0.99, 0.96, 0.9, 0.5))
	var ink := Color(0.24, 0.13, 0.05)   # 墨に近い焦げ茶
	t.set_color("font_color", "Button", ink)
	t.set_color("font_hover_color", "Button", ink)
	t.set_color("font_pressed_color", "Button", Color(0.3, 0.15, 0.0))
	t.set_color("font_hover_pressed_color", "Button", Color(0.3, 0.15, 0.0))
	t.set_color("font_focus_color", "Button", ink)
	t.set_color("font_disabled_color", "Button", Color(0.26, 0.18, 0.12, 0.8))
	t.set_color("font_color", "Label", Color(0.99, 0.96, 0.9))
	t.set_color("font_shadow_color", "Label", Color(0.08, 0.04, 0.02, 0.6))   # 木の板の上でも読めるよう、薄い影
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	return t


## お金が増えたときに、所持金の文字をぽんっと大きくする
func _pulse_coins() -> void:
	_coin_label.pivot_offset = Vector2(0, _coin_label.size.y / 2)
	var tw := create_tween()
	tw.tween_property(_coin_label, "scale", Vector2(1.15, 1.15), 0.1)
	tw.tween_property(_coin_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


## 水彩の立ち絵（art/portraits_wc/<名前>_<服>.png）。服は4つで、ほかの役割はいちばん近い服を使う
const WC_DIR := "res://art/portraits_wc/"
const OUTFITS := ["desk", "bath", "cook", "work"]
const OUTFIT := {
	"desk": "desk", "nakai": "desk", "okami": "desk", "banto": "desk", "shihainin": "desk", "oodanna": "desk",
	"pr": "desk", "bard": "desk", "zashiki": "desk",
	"bath": "bath", "yumori": "bath", "yunokami": "bath", "niwashi": "bath",
	"cook": "cook", "itacho": "cook", "houchougami": "cook",
}


## 従業員の立ち絵。水彩の絵があればそれ（その役割の服 → なければその人のほかの服）、なければ仮の絵
func _portrait_path(member: Dictionary) -> String:
	var art: Array = GameState.role_art(member["role"])
	var art_name: String = GameState.NAME_ART.get(member["name"], "taro")
	var outfit: String = OUTFIT.get(art[0], "work")
	for o in [outfit] + OUTFITS:
		var wc := "%s%s_%s.png" % [WC_DIR, art_name, o]
		if ResourceLoader.exists(wc):
			return wc
	var path := "res://art/portraits/%s_%s.png" % [art_name, art[0]]
	if not ResourceLoader.exists(path):
		path = "res://art/portraits/%s_desk.png" % art_name   # その役割の絵がなければ受付の絵を使う
	return path


## 一覧用の顔アイコン：立ち絵の顔のまわりを切り抜く（絵の大きさに合わせて割合で）
## 水彩の顔アイコンの切り抜き [左, 上, 大きさ]（絵の幅・高さに対する割合）。顔が下寄り・大きめの絵だけ書く。
## 書いていない絵は [0.2, 0.05, 0.6]（Bスタイルの14人は頭の上端・真ん中がそろっているので、みなこの位置）
const WC_FACE := {}


func _face_texture(member: Dictionary) -> Texture2D:
	var path := _portrait_path(member)
	var src: Texture2D = load(path)
	var w := float(src.get_width())
	var h := float(src.get_height())
	var face := AtlasTexture.new()
	face.atlas = src
	if path.begins_with(WC_DIR):
		# 水彩：胸から上の絵。顔は上の真ん中で、髪の先まで入るよう広めに切り抜く。顔が下寄り・大きめの絵は WC_FACE で切り抜く位置を変える
		var box: Array = WC_FACE.get(path.get_file().get_basename(), [0.1, 0.0, 0.8])   # 頭の上から顎まで全部入る
		face.region = Rect2(w * box[0], h * box[1], w * box[2], w * box[2])
	else:
		face.region = Rect2(w * 40.0 / 240.0, h * 20.0 / 300.0, w * 160.0 / 240.0, w * 160.0 / 240.0)
	return face


## 立ち絵を出す枠（重ねる画面の左側）
func _make_portrait_frame(parent: Control) -> TextureRect:
	var frame := Panel.new()
	var style := StyleBoxFlat.new()   # 和紙のカード：水彩の白い紙と地続きに見えるよう、生成りに茶の縁
	style.bg_color = Color(0.97, 0.96, 0.93)
	style.border_color = Color(0.62, 0.48, 0.32)
	style.set_border_width_all(2)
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


# ---------------------------------------------------------------- 記録のタブ

## 記録：宿の図鑑・女将の日記・宿の日誌・年表を1か所に
func _build_record_panel() -> void:
	_record_panel = Panel.new()
	_record_panel.size = INN_SIZE
	_record_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.26, 0.24, 0.22, 0.97)))
	_record_panel.visible = false
	add_child(_record_panel)
	var box := VBoxContainer.new()
	box.position = Vector2(16, 8)
	box.size = INN_SIZE - Vector2(32, 16)
	box.add_theme_constant_override("separation", 4)
	_record_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "宿の記録"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_record_panel, false))
	header.add_child(back)
	var hist := Button.new()
	hist.text = "年表"
	hist.pressed.connect(func():
		_open_overlay(_era_panel, true)
		_set_era_page(_era_page_hist))
	var rows := [
		[_book_button, "泉質・湯・名物客・ペット・料理・称号。10件ごとに収入 +2%"],
		[_story_button, "代々の女将が書きついだ話（時代ごとに1章）"],
		[_journal_button, "遠征の土産話・珍しい出来事・留守番日誌"],
		[hist, "代々の家訓・時代の遺産・宿帳"],
	]
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var b: Button = r[0]
		b.custom_minimum_size = Vector2(150, 0)
		row.add_child(b)
		var desc := Label.new()
		desc.text = r[1]
		desc.add_theme_font_size_override("font_size", 13)
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.clip_text = true
		desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(desc)


func _refresh_record() -> void:
	_record_panel.position = _inn.position


func _tab_desc(id: String) -> String:
	for t in TABS:
		if t["id"] == id:
			return t["desc"]
	return ""


## 下のタブの朱色の点：見てほしいものがあれば、その説明（なければ空）
func _tab_badge(id: String) -> String:
	match id:
		"inn":
			if _req_button.text.begins_with("頼み！"):
				return "片づいた頼みごとがあります"
			if GameState.next_building() != "" and GameState.can_build(GameState.next_building()):
				return "新しい建物を建てられます"
		"onsen":
			if not GameState.has_built("pool"):
				return ""
			if not GameState.drilling and not GameState.next_spring().is_empty() and GameState.can_start_drill():
				return "次の源泉を掘れます"
		"staff":
			if _pet_button.text == "ペット！":
				return "迷い子が軒下で待っています"
		"records":
			if _story_button.text == "日記！":
				return "女将の日記に新しいページがあります"
			if GameState.journal_has_rare():
				return "日誌に珍しい出来事があります"
	return ""


# ---------------------------------------------------------------- 3Dのボクセルの景色（大きな画面）

## 景色の枠いっぱいに3Dの景色を出す（設定で切れる）。帯の画面ではいままでの2Dのまま
func _layout_scene3d(rect: Rect2) -> void:
	_scene3d.position = rect.position - _big_bg.position
	_scene3d.size = rect.size
	_set_scene3d(Settings.get_value("scene_3d"))


## 3D のとき、2D の景色の絵（visibility_layer 2）を画面に描かない。文字は残る
func _set_scene3d(on: bool) -> void:
	if _scene3d == null:
		return
	_scene3d.visible = on
	_scene.view3d = _scene3d if on else null   # クリック・名前・浮かぶ文字の位置を 3D に合わせる
	get_viewport().canvas_cull_mask = 0xFFFFFFFF & ~2 if on else 0xFFFFFFFF


# ---------------------------------------------------------------- 景色を左右に動かす（大きな画面）
# 景色の世界は、いまの建物の並び（_scene.WIDTH）の左右に SCROLL_EXTRA ずつ広い。
# ドラッグ・マウスホイール・画面の端にマウスを寄せる・上の小さな地図で動かす。帯のときは動かさない。

const SCROLL_EXTRA := 1.0      # 左右に広げる幅（建物の並びの幅に対する割合）
const SCROLL_EDGE := 28.0       # 景色の左右の端から、この幅にマウスがあると動く
const SCROLL_EDGE_SPEED := 520.0   # 端に寄せたときの速さ（画面のpx/秒）
const SCROLL_WHEEL := 90.0      # ホイール1目盛りで動く量（画面のpx）
const SKY_PARALLAX := 0.8       # 背景は景色より少しゆっくり動く（奥行き）

var _scroll := 0.0              # 景色を左右に動かした量（景色の座標。0＝建物が真ん中）
var _big_base := Vector2.ZERO   # 動かしていないときの景色の位置
var _big_scale := 1.0
var _big_view := Rect2()
var _drag_from := Vector2.INF   # 景色をドラッグしはじめた所（押していなければ INF）
var _dragged := false
var _minimap: Panel


func _scroll_max() -> float:
	return _scene.WIDTH * SCROLL_EXTRA


func _apply_scroll() -> void:
	_scroll = clampf(_scroll, -_scroll_max(), _scroll_max())
	_scene.scale = Vector2(_big_scale, _big_scale)
	_scene.position = _big_base - Vector2(_scroll * _big_scale, 0)
	_scene.wide = true
	var sky: TextureRect = _big_bg.get_node("Sky")
	var pans := sky.get_node_or_null("Pans")
	if pans:
		pans.position.x = -_big_view.size.x - _scroll * _big_scale * SKY_PARALLAX
	_refresh_minimap()


## 水彩の背景を、真ん中に元の絵、左右に裏返した絵の3枚つなぎにする（横長の絵が届いたら1枚で差し替わる）
func _layout_sky_pans(sky: TextureRect, view: Rect2) -> void:
	if not sky.has_meta("wc"):
		return
	var pans := sky.get_node_or_null("Pans")
	if pans == null:
		pans = Control.new()
		pans.name = "Pans"
		pans.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky.add_child(pans)
		var tex: Texture2D = sky.texture
		var wide := tex.get_width() >= tex.get_height() * 5   # 横長の絵（5:1より広い）なら1枚で
		sky.set_meta("wide", wide)
		for i in (1 if wide else 3):
			var t := TextureRect.new()
			t.texture = tex
			t.flip_h = i != 1
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pans.add_child(t)
		sky.self_modulate.a = 0.0   # 元の1枚は隠して、つないだ絵だけ見せる
	var n := pans.get_child_count()
	for i in n:
		var t: TextureRect = pans.get_child(i)
		t.size = Vector2(view.size.x * (3.0 if n == 1 else 1.0), view.size.y)
		t.position = Vector2(view.size.x * i, 0)


func _unhandled_input(event: InputEvent) -> void:
	if not _desk_open or _title_panel.visible or _open_panel.visible:
		return
	var mb := event as InputEventMouseButton
	if mb:
		var in_3d := _scene3d != null and _scene3d.visible
		if in_3d and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and mb.pressed:
			if _big_view.has_point(mb.position):   # 3D の景色では、ホイールの上下で寄る・引く（左右は動かす）
				var st: float = mb.factor if mb.factor > 0.0 else 1.0
				_scene3d.zoom_by(-st if mb.button_index == MOUSE_BUTTON_WHEEL_UP else st)
		elif mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT] and mb.pressed:
			_scroll_by(-SCROLL_WHEEL)
		elif mb.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT] and mb.pressed:
			_scroll_by(SCROLL_WHEEL)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag_from = mb.position if _big_view.has_point(mb.position) else Vector2.INF
				_dragged = false
			else:
				if _drag_from != Vector2.INF and not _dragged:
					_on_scene_clicked("empty")   # ドラッグでなければ、何もない所を押した
				_drag_from = Vector2.INF
		return
	var mm := event as InputEventMouseMotion
	if mm and _drag_from != Vector2.INF and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT):
		if not _dragged and mm.position.distance_to(_drag_from) > 6.0:
			_dragged = true
		if _dragged:
			var k: float = _scene3d.drag_ratio() if _scene3d != null and _scene3d.visible else 1.0
			_scroll_by(-mm.relative.x * k)
			if _scene3d != null and _scene3d.visible:   # 3D では上下にも動かせる（奥の住まいの通りまで）
				_scene3d.pan_depth(mm.relative.y)


## 画面のpxで景色を動かす（正なら右の方を見る）
func _scroll_by(px: float) -> void:
	_scroll += px / maxf(_big_scale, 0.01)
	_apply_scroll()


func _process(delta: float) -> void:
	if not _desk_open or _title_panel.visible or _open_panel.visible or _drag_from != Vector2.INF:
		return
	if not get_window().has_focus():
		return
	var m := get_viewport().get_mouse_position()
	if m.y < _big_view.position.y + 80 or m.y > _big_view.end.y:
		return   # 上の看板や地図のあたりでは動かさない
	if get_viewport().gui_get_hovered_control() != null and get_viewport().gui_get_hovered_control() != _minimap:
		return   # 画面やボタンの上では動かさない
	if m.x < _big_view.position.x + SCROLL_EDGE and m.x >= 0.0:
		_scroll_by(-SCROLL_EDGE_SPEED * delta)
	elif m.x > _big_view.end.x - SCROLL_EDGE and m.x <= _win_size().x:
		_scroll_by(SCROLL_EDGE_SPEED * delta)


# 上の真ん中の小さな地図：景色全体と、いま見ている範囲・建物の位置。押すとそこへ動く
func _build_minimap() -> void:
	_minimap = Panel.new()
	_minimap.name = "Minimap"
	_minimap.tooltip_text = "景色の地図：押すとその場所へ。ドラッグ・ホイール・画面の端でも動かせます"
	_minimap.add_theme_stylebox_override("panel", _wood_style(Color(0.97, 0.93, 0.84, 0.85)))
	_big_ui.add_child(_minimap)
	var view := Panel.new()
	view.name = "View"
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := StyleBoxFlat.new()
	vs.bg_color = Color(0.85, 0.55, 0.3, 0.25)
	vs.border_color = Color(0.7, 0.35, 0.15)
	vs.set_border_width_all(2)
	vs.set_corner_radius_all(3)
	view.add_theme_stylebox_override("panel", vs)
	_minimap.add_child(view)
	for b in ["office", "inn", "shop", "pool"]:
		var mark := ColorRect.new()
		mark.name = b
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.color = Color(0.45, 0.3, 0.2) if b != "pool" else Color(0.35, 0.6, 0.8)
		_minimap.add_child(mark)
	_minimap.gui_input.connect(func(ev: InputEvent):
		var e := ev as InputEventMouseButton
		var drag := ev as InputEventMouseMotion
		var x := -1.0
		if e and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			x = e.position.x
		elif drag and (drag.button_mask & MOUSE_BUTTON_MASK_LEFT):
			x = drag.position.x
		if x >= 0.0:
			var frac := clampf((x - 6.0) / maxf(1.0, _minimap.size.x - 12.0), 0.0, 1.0)
			var world: float = _scene.WIDTH * (1.0 + 2.0 * SCROLL_EXTRA)
			_scroll = frac * world - world / 2.0
			_apply_scroll())


func _refresh_minimap() -> void:
	if _minimap == null or _big_scale <= 0.0:
		return
	var inner := _minimap.size - Vector2(12, 10)
	var world: float = _scene.WIDTH * (1.0 + 2.0 * SCROLL_EXTRA)
	var k: float = inner.x / world
	# 景色の座標 → 地図の x（世界の左端が0）
	var to_map := func(scene_x: float) -> float: return 6.0 + (scene_x - (_scene._left - _scene.WIDTH * SCROLL_EXTRA)) * k
	var view: Panel = _minimap.get_node("View")
	var vw := _big_view.size.x / _big_scale
	var vx: float = _scene._left + _scene.WIDTH / 2.0 + _scroll - vw / 2.0
	view.position = Vector2(to_map.call(vx), 3)
	view.size = Vector2(vw * k, _minimap.size.y - 6)
	for b in ["office", "inn", "shop", "pool"]:
		var mark: ColorRect = _minimap.get_node(b)
		var sp: Sprite2D = _scene.get("_" + b)
		mark.visible = sp != null and sp.visible
		if mark.visible:
			var w: float = _scene._size(sp).x
			mark.position = Vector2(to_map.call(sp.position.x), inner.y * 0.35 + 5)
			mark.size = Vector2(maxf(3.0, w * k), inner.y * 0.65)
	for id in _scene._annex_sprites:   # 普請の施設は緑の印
		var asp: Sprite2D = _scene._annex_sprites[id]
		var am: ColorRect = _minimap.get_node_or_null("a_" + id)
		if am == null:
			am = ColorRect.new()
			am.name = "a_" + id
			am.mouse_filter = Control.MOUSE_FILTER_IGNORE
			am.color = Color(0.35, 0.55, 0.3)
			_minimap.add_child(am)
		am.visible = GameState.annexes.has(id)
		am.position = Vector2(to_map.call(asp.position.x), inner.y * 0.45 + 5)
		am.size = Vector2(maxf(3.0, _scene._size(asp).x * k), inner.y * 0.55)


# ---------------------------------------------------------------- 普請（景色の空き地に建てる施設）

func _build_annex_panel() -> void:
	_annex_panel = Panel.new()
	_annex_panel.size = INN_SIZE + Vector2(0, SPRING_EXTRA)
	_annex_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.3, 0.24, 0.18, 0.97)))
	_annex_panel.visible = false
	add_child(_annex_panel)
	var box := VBoxContainer.new()
	box.position = Vector2(14, 6)
	box.size = _annex_panel.size - Vector2(28, 12)
	box.add_theme_constant_override("separation", 4)
	_annex_panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title := Label.new()
	title.text = "普請　景色の空き地に施設を建てる（建てるとずっと効き、代を越えて残る）"
	title.add_theme_font_size_override("font_size", 16)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	header.add_child(title)
	var back := Button.new()
	back.text = "戻る"
	back.pressed.connect(func(): _open_overlay(_annex_panel, false))
	header.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	var group := ""
	for d in GameState.Annexes.LIST:
		if d["group"] != group:
			group = d["group"]
			var g := Label.new()
			g.text = "― %s ―" % group
			g.add_theme_font_size_override("font_size", 13)
			g.add_theme_color_override("font_color", Color(1.0, 0.8, 0.55))
			list.add_child(g)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var name := Label.new()
		name.text = d["name"]
		name.custom_minimum_size = Vector2(110, 0)
		name.add_theme_font_size_override("font_size", 15)
		row.add_child(name)
		var desc := Label.new()
		desc.text = d["desc"]
		desc.add_theme_font_size_override("font_size", 12)
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.clip_text = true
		desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc.tooltip_text = d["desc"]
		desc.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(desc)
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 0)
		b.add_theme_font_size_override("font_size", 12)
		var id: String = d["id"]
		b.pressed.connect(func():
			if GameState.annexes.has(id):   # 建てた施設：3D の町で置き場所を変える
				_begin_place(id)
			elif GameState.build_annex(id):
				if _in_3d():
					_begin_place(id)   # 建てたら、町のどこに建てるか選ぶ
				else:
					_scroll_to_annex(id))
		row.add_child(b)
		_annex_rows.append({"id": id, "button": b, "name": name})


func _refresh_annex() -> void:
	_annex_panel.position = _inn.position - Vector2(0, SPRING_EXTRA)
	if not _annex_panel.visible:
		return
	for r in _annex_rows:
		var id: String = r["id"]
		var b: Button = r["button"]
		var lock := GameState.annex_lock(id)
		if GameState.annexes.has(id):
			b.text = "置き場所を変える" if _in_3d() else "建てました"
			b.disabled = not _in_3d()
			r["name"].modulate = Color(1.0, 0.85, 0.45)
		elif lock != "":
			b.text = lock
			b.disabled = true
			r["name"].modulate = Color(1, 1, 1, 0.55)
		else:
			b.text = "建てる（%s 円）" % _format(GameState.annex_cost(id))
			b.disabled = not GameState.can_build_annex(id)
			r["name"].modulate = Color.WHITE


# ---------------------------------------------------------------- 普請の施設を町の好きな所に建てる（3D の景色）

var _place_hint: Label


func _in_3d() -> bool:
	return _desk_open and _scene3d != null and _scene3d.visible


func _begin_place(id: String) -> void:
	if not _in_3d():
		return
	_open_overlay(_annex_panel, false)
	_scene3d.begin_place(id)
	if _place_hint == null:
		_place_hint = Label.new()
		_place_hint.add_theme_font_size_override("font_size", 18)
		_place_hint.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
		_place_hint.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.08))
		_place_hint.add_theme_constant_override("outline_size", 6)
		_place_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_place_hint)
	_place_hint.text = "%sを建てる場所をクリック（ホイール・R で回す／右クリック・Esc でやめる）" % GameState.Annexes.get_def(id)["name"]
	_place_hint.visible = true
	_place_hint.position = _big_view.position + Vector2(16, _big_view.size.y - 40)
	_scene3d.place_hover(get_viewport().get_mouse_position())


func _end_place() -> void:
	if _place_hint:
		_place_hint.visible = false


## 置き場所を選んでいるあいだは、マウスとキーをここで受ける（ほかの操作より先に）
func _input(event: InputEvent) -> void:
	if _scene3d == null or _scene3d.placing == "":
		return
	if not _in_3d():
		_scene3d.place_cancel()
		_end_place()
		return
	var mm := event as InputEventMouseMotion
	if mm:
		_scene3d.place_hover(mm.position)
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed:
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_scene3d.place_rotate(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_scene3d.place_rotate(-1)
			MOUSE_BUTTON_LEFT:
				_scene3d.place_hover(mb.position)
				if _scene3d.place_confirm():
					_end_place()
			MOUSE_BUTTON_RIGHT:
				_scene3d.place_cancel()
				_end_place()
		get_viewport().set_input_as_handled()
		return
	if mb:
		get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if k and k.pressed and not k.echo:
		if k.keycode == KEY_R:
			_scene3d.place_rotate(1)
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_ESCAPE:
			_scene3d.place_cancel()
			_end_place()
			get_viewport().set_input_as_handled()


## 建てた施設が見えるところまで景色を動かす（大きな画面のとき）
func _scroll_to_annex(id: String) -> void:
	var d := GameState.Annexes.get_def(id)
	if d.is_empty() or not _desk_open:
		return
	_scroll = float(d["slot"]) + 40.0 - _scene.WIDTH / 2.0
	_apply_scroll()
