extends Node2D
## 宿パネルの左に、雇用所・宿・お土産屋・露天風呂・従業員・客・動物を仮のドット絵で並べる。
## 建物をクリックすると clicked を出す（main.gd が宿場の画面を開く）。
## 景色の客をクリックすると「あいさつ」：1人1回、少しお金がもらえる。
## main.gd が位置（右下の角）を決めて place() を呼ぶ。

signal clicked(what: String)   # "office" / "inn" / "shop" / "pool" / "pets"

const SCALE := 3.0
const FONT := preload("res://fonts/YujiSyuku-Regular.ttf")   # 景色に出る文字も筆文字ふう
const WIDTH := 620.0          # この景色の横幅（拡大後のpx）
const OFFICE_X := 0.0         # 建物の左端（景色の左端から、拡大後のpx）
const INN_X := 96.0
const SHOP_X := 270.0
const POOL_X := 366.0
const STEAMS := 3
const MAX_STAFF_SHOWN := 6
const MAX_GUESTS := 10         # 一度に景色に出る客の上限（湯船の数で増える）
const ART := "res://art/placeholder/"
# 水彩の景色（tools/prepare_scene.py で作る）。あれば仮のドット絵の代わりに使う。
# 幅は景色の中での大きさ（拡大後のpx）。高さは絵の縦横比のまま
const WC := "res://art/scene_wc/"
const WC_WIDTH := {"office": 92.0, "inn": 160.0, "shop": 100.0, "pool": 210.0, "deck": 30.0, "drill": 96.0}
## 見張り台：奥の山の霧の中に、頭だけ出す（大きな画面だけ）。景色の左端からの x と、地面からの高さ（てっぺん）
const DECK_AT := Vector2(236.0, 198.0)
const NOREN_AT := Vector2(0.63, 0.655)   # 水彩の宿で、のれんを掛ける位置（宿の絵の幅・高さに対する割合、のれんの上の真ん中）
const NOREN_WIDTH := 0.15               # のれんの幅（宿の絵の幅に対する割合）
# 従業員の水彩の二頭身（tools/prepare_chibi.py で作る）。名前の絵があれば、ドット絵の体＋頭の代わりに使う
const CHIBI := "res://art/chibi_wc/"
const CHIBI_H := 54.0         # 景色の中での背の高さ（拡大後のpx）
const CHIBI_HOP := 2.5        # 歩くときに跳ねる高さ（拡大後のpx）
# 水彩の客（横向きの絵だけ：art/chibi_wc/guest_<種類>_left.png / _right.png）。種類 → 背の高さの倍率
## 水彩の客の種類と大きさ。dad〜traveler は横向きだけの別の5人（正面・湯につかった絵はない。止まっても横向きのまま）
const GUEST_WC := {"father": 1.0, "tourist": 1.0, "toji": 1.0, "woman": 1.0, "child": 0.8,
	"dad": 1.0, "mom": 1.0, "girl": 0.8, "granny": 0.95, "traveler": 0.9}
const SOAK_PART := 0.55       # 水彩の二頭身が湯につかるとき、上から見せる割合（頭と肩）
## 源泉ごとの湯の色。湯船は「いちばん良い源泉」（混ぜ湯ならその源泉の平均）の色に染まる。
## 単純泉はもとの絵のまま（a = 0）。湯口から落ちる湯も、その源泉の色
const SPRING_COLORS := {
	"simple": Color(0.62, 0.8, 0.95, 0.0), "soda": Color(0.6, 0.86, 1.0, 0.35), "enso": Color(0.5, 0.82, 0.74, 0.5),
	"sulfur": Color(0.93, 0.94, 0.86, 0.75), "tetsu": Color(0.78, 0.45, 0.28, 0.7), "nigori": Color(0.96, 0.94, 0.88, 0.85),
	"sansei": Color(0.62, 0.86, 0.55, 0.55), "kinsen": Color(0.86, 0.58, 0.22, 0.75), "ginsen": Color(0.8, 0.86, 0.92, 0.55),
	"radium": Color(0.55, 0.72, 1.0, 0.5), "shinen": Color(0.3, 0.45, 0.78, 0.65),
}
## 竹の湯口を置く場所（水彩の岩風呂の絵の上の座標、640×357）。flip は右側の向き。最初の源泉は絵の木の湯口
const SPOUT_AT := [[165, 152, false], [478, 146, true], [112, 178, false], [530, 172, true], [235, 142, false], [418, 140, true]]   # 竹の口の位置
const SPOUT_SCALE := 0.34   # 竹の湯口の絵（320px）を岩風呂の絵の上でこの倍率に
const SPOUT_MOUTH := Vector2(256, 141)   # 絵の中の竹の口（湯が出るところ）
const BATH_SEATS := [0.0, 0.5, 1.0]   # 湯船の席の横位置（_water_x の 0〜1）。客どうしが近すぎないように3席
const BATH_H := 0.62          # 湯につかった絵（guest_<種類>_bath.png、肩から上）の高さ。歩く背の高さに対する割合
const PERSON_FRAMES := 3      # 従業員の絵のコマ：0 = 正面、1・2 = 横向きで歩く
const GUEST_FRAMES := 4       # 客の絵のコマ：従業員と同じ3つ ＋ 3 = 湯につかる（肩から上）
const SOAK_FRAME := 3

const GREET_LINES := ["ようこそ！", "いらっしゃいませ", "ごゆっくり", "どうぞこちらへ"]
const GUEST_LINES := ["いい湯〜", "ふぅ〜", "極楽", "♪", "♨", "また来よう", "あったまる", "最高！", "ぽかぽか"]
const NUDGE_LINES := ["そろそろ一息どうですか", "お茶でもいかがですか", "肩、こってませんか", "少し休みましょう"]
const STAFF_LINES := ["いらっしゃいませ", "お湯加減どうですか", "♪", "よいしょ", "ごゆっくり"]

var _sky_fx: CPUParticles2D   # 空から降るもの（雨・雪・花びら・紅葉・祭りの灯り）
var _sky_kind := "-"
var _sky_vp := Vector2.ZERO
var _sky_timer := 0.0
var _ground := 0.0            # 地面の y
var _left := 0.0              # 景色の左端の x
var _inn: Sprite2D
var _office: Sprite2D
var _shop: Sprite2D
var _pool: Sprite2D
var _raiders: Array[Sprite2D] = []   # 襲撃の相手（景色の左から来る）
var _noren: Sprite2D          # 水彩の宿の入口に掛けるのれん（ドット絵の宿では隠す）
var _steams: Array[Sprite2D] = []
var _water: Sprite2D                 # 湯の面に重ねる色（源泉の色）
var _shard_dots: Array[Sprite2D] = []   # 幻の湯のかけら（湯の縁に7つ。見つけた分だけ光る）
var _mabo_fx: CPUParticles2D            # よみがえった幻の湯から立ちのぼる金の光
var _spouts: Array = []              # 竹の湯口（2つ目からの源泉）
var _staff_sprites: Array[Sprite2D] = []
var _guests: Array[Sprite2D] = []
var _bath_seats := {}   # 湯船の席（番号 → つかっている客）。間をあけて入るように、1席に1人
var _event_animal: Sprite2D
var _drill: Sprite2D
var _deck: Sprite2D           # 見張り台（遠くの山に頭だけ見える。水彩の絵だけ）
var _tamed: Dictionary = {}   # 動物id → Sprite2D
var wide := false   # 大きな画面（景色を左右に広げている）か。帯のときは空き地の施設を出さない
var _annex_sprites: Dictionary = {}   # 普請の施設 id → Sprite2D（建てると出る。景色の左右の空き地）
var _decos: Dictionary = {}   # 景色の飾り id → Sprite2D（宿が育つと増える）
var _glows: Array[Sprite2D] = []   # 夜の灯り（石灯籠・宿の軒の提灯）。夜だけ灯る
var _night_on := false

## 景色が育つ：宿の評判や代を重ねると、飾りが少しずつ増える。
## x は景色の左端からの位置（拡大後のpx）。need は [種類, 数]：stars（★）/ generation（代）/ book（図鑑の段）
const DECOS := [
	{"id": "toro", "x": 250.0, "need": ["stars", 2], "name": "石灯籠"},
	{"id": "bench", "x": 300.0, "need": ["stars", 3], "name": "縁台"},
	{"id": "nobori", "x": 262.0, "need": ["stars", 4], "name": "のぼり旗"},
	{"id": "sakura", "x": 368.0, "need": ["stars", 5], "name": "桜の木"},
	{"id": "torii", "x": 70.0, "need": ["generation", 2], "name": "小さな鳥居"},
	{"id": "kaki", "x": 540.0, "need": ["generation", 3], "name": "竹垣"},
	{"id": "tanuki", "x": 228.0, "need": ["book", 3], "name": "狸の置物"},
	# 庭（庭師が手入れすると育つ。代を越えて残る）と、足湯・内湯（つくると出る）
	{"id": "hana", "x": 14.0, "need": ["garden", 1], "name": "花壇"},
	{"id": "ishi", "x": 196.0, "need": ["garden", 2], "name": "石庭"},
	{"id": "ike", "x": 150.0, "need": ["garden", 3], "name": "池"},
	{"id": "matsu", "x": 44.0, "need": ["garden", 4], "name": "松"},
	{"id": "momiji", "x": 548.0, "need": ["garden", 5], "name": "紅葉の木"},
	{"id": "ashiyu", "x": 330.0, "need": ["ashiyu", 1], "name": "足湯"},
	{"id": "uchiyu", "x": 578.0, "need": ["uchiyu", 1], "name": "内湯"},
]
var _pets: Dictionary = {}    # 飼っている子の species → Sprite2D（宿の前をうろうろする）
var _stray: Sprite2D          # 軒下で待っている迷い子
var _paid_wait: Dictionary = {}     # 施設 → 次に「+○円」を出せるまでの秒数（たくさん出すぎないように）
var _paid_sum: Dictionary = {}      # 施設 → まだ出していない支払いの合計
const PAID_EVERY := 0.8
var _steam_timer := 0.0
var _rng := RandomNumberGenerator.new()
const Settings := preload("res://scripts/settings.gd")
var _hover: Label             # マウスを乗せた建物・客の名前
## 3D の景色（scripts/voxel/scene3d.gd）が出ているときだけ入る。画面の点 ↔ この景色の点を置き換えてもらう
## （クリック・名前を出す所・浮かぶ文字の位置）。null なら今までどおり
var view3d: Object = null
const HOVER_NAMES := {"office": "雇用所", "inn": "宿場を開く", "shop": "お土産屋（見た目）", "pool": "露天風呂（評価）"}


func _ready() -> void:
	_rng.randomize()
	# 水彩の絵（人・建物）は大きく描いて小さく出すので、なめらかに縮める（にじみ・ギザギザを出さない）。
	# ドット絵の仮の絵だけは _sprite() でくっきり（NEAREST）のまま
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_deck = Sprite2D.new()
	_deck.centered = false
	_deck.texture = load(WC + "watchtower.png")
	var ds := WC_WIDTH["deck"] / float(_deck.texture.get_width())
	_deck.scale = Vector2(ds, ds)
	_deck.z_index = -9   # 景色の絵（-10）のすぐ手前、建物より奥
	_deck.visible = false   # 背景の絵がある大きな画面だけ（main.gd が出す）
	var mat := ShaderMaterial.new()   # 下のほうは霧に溶かして、頭だけ見せる。遠いので少しかすませる
	mat.shader = Shader.new()
	mat.shader.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	c.rgb = mix(c.rgb, vec3(0.72, 0.7, 0.76), 0.35);
	c.a *= (1.0 - smoothstep(0.42, 0.62, UV.y)) * 0.9;
	COLOR = c;
}"""
	_deck.material = mat
	add_child(_deck)
	_inn = _sprite("inn_" + GameState.skin("noren"))
	add_child(_inn)
	_office = _sprite("office")
	add_child(_office)
	_shop = _sprite("shop")
	add_child(_shop)
	_drill = _sprite("drill")
	_set_tex(_drill, "drill", WC_WIDTH["drill"], "drill")   # 水彩の採掘機（なければドット絵）
	_drill.visible = false
	_drill.z_index = -2   # 露天風呂の奥に立つ
	add_child(_drill)
	_pool = _sprite("pool_" + GameState.skin("bath"))
	add_child(_pool)
	_noren = Sprite2D.new()
	_noren.centered = false
	_noren.visible = false
	add_child(_noren)
	for d in GameState.Annexes.LIST:   # 普請の施設（建てると出る）
		var asp := Sprite2D.new()
		asp.centered = false
		var back := int(d.get("row", 0)) == 1
		var wc_name: String = "annex_" + str(d["id"]) if not d.has("wc") else str(d["wc"])
		# 景色に出る幅は施設ごとに決めてある（w。奥の段は小さめの値）。水彩の絵もドット絵もこの幅に合わせる
		var aw: float = float(d.get("w", 72.0 * (GameState.Annexes.BACK_SCALE if back else 1.0)))
		_set_tex(asp, wc_name, aw, "annex_" + d["id"])
		if not _is_wc(asp):
			asp.scale = Vector2.ONE * aw / float(asp.texture.get_width())
		if back:
			asp.z_index = -1   # 奥の段は手前の施設より後ろに
		asp.visible = false
		add_child(asp)
		_annex_sprites[d["id"]] = asp
	for d in DECOS:   # 建物の手前、人より奥に描く（人はあとから足すので上に重なる）
		var dsp := _sprite("deco_" + d["id"])
		dsp.visible = false
		add_child(dsp)
		_decos[d["id"]] = dsp
	_sync_skins()
	# 夜の灯り：石灯籠の火袋と、宿の提灯・行灯。足し算で光らせ、夜だけふわっと灯す
	_glows.append(_make_glow(_decos["toro"], 0.5, 0.3, 26.0, Color(1.0, 0.7, 0.35)))
	_glows.append(_make_glow(_inn, 0.14, 0.64, 22.0, Color(1.0, 0.6, 0.3)))   # 入口の左の提灯
	_glows.append(_make_glow(_inn, 0.93, 0.66, 22.0, Color(1.0, 0.6, 0.3)))   # 右の提灯
	_glows.append(_make_glow(_inn, 0.44, 0.30, 18.0, Color(1.0, 0.7, 0.4)))   # 二階の行灯
	_hover = Label.new()
	_hover.add_theme_font_size_override("font_size", 13)
	_hover.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.08))
	_hover.add_theme_constant_override("outline_size", 5)
	_hover.z_index = 20
	_hover.visible = false
	add_child(_hover)
	for i in STEAMS:
		var steam := _sprite("steam", 3)
		steam.frame = i % 3
		add_child(steam)
		_steams.append(steam)
	GameState.changed.connect(_sync)
	GameState.guest_visit.connect(_on_guest_visit)
	GameState.facility_paid.connect(_on_facility_paid)
	GameState.festival_started.connect(func(def): _float_text("復活祭！ %s" % def["name"], _pool.position + Vector2(40, -60), Color(1.0, 0.6, 0.4), 16, 3.0))
	Events.started.connect(func(_ev): _sync_event(); Sfx.play("pop"))
	GameState.bustle_changed.connect(_on_bustle_changed)
	GameState.raid_changed.connect(_on_raid_changed)
	GameState.journal_added.connect(func(e): if e.get("rare", false): jackpot(str(e["text"])))
	Events.ended.connect(func(_ev, _r): _sync_event(); _sync_tamed())
	Events.rewarded.connect(_on_rewarded)
	GameState.staff_leveled.connect(_on_staff_leveled)
	GameState.shard_found.connect(func(_def): _sync_maboroshi())
	GameState.maboroshi_revived.connect(func(): _sync(); _float_text("幻の湯がよみがえった！", _pool.position + Vector2(10, -40), Color(1.0, 0.85, 0.35), 20, 4.0))
	Rhythm.nudged.connect(func(_m): _staff_say(NUDGE_LINES[_rng.randi_range(0, NUDGE_LINES.size() - 1)]))
	Rhythm.break_ended.connect(_on_break_ended)
	_sky_fx = CPUParticles2D.new()
	_sky_fx.z_index = 30   # 人や建物より手前、画面（UI_Z）より奥
	_sky_fx.top_level = true   # 景色の拡大（大きな画面）にかかわらず、ウィンドウの座標で降らせる
	_sky_fx.emitting = false
	add_child(_sky_fx)


## 景色の右下の角（ウィンドウ内の座標）を受け取って並べ直す
func place(bottom_right: Vector2) -> void:
	_ground = bottom_right.y
	_left = bottom_right.x - WIDTH
	for pair in [[_office, OFFICE_X], [_inn, INN_X], [_shop, SHOP_X], [_pool, POOL_X]]:
		var sp: Sprite2D = pair[0]
		sp.position = Vector2(_left + float(pair[1]), _ground - _size(sp).y)
	_deck.position = Vector2(_left + DECK_AT.x, _ground - DECK_AT.y)
	_drill.position = Vector2(_left + WIDTH - _size(_drill).x + 6, _ground - _size(_drill).y - 6)
	for id in _annex_sprites:
		var asp: Sprite2D = _annex_sprites[id]
		var ad: Dictionary = GameState.Annexes.get_def(id)
		var lift: float = GameState.Annexes.BACK_LIFT if int(ad.get("row", 0)) == 1 else 0.0
		asp.position = Vector2(_left + float(ad["slot"]), _ground - _size(asp).y - lift)
	_place_noren()
	for i in _steams.size():
		if _is_wc(_pool):
			_steams[i].position = _pool.position + Vector2(_size(_pool).x * (0.2 + 0.22 * i), _size(_pool).y * 0.15 - 30)
		else:
			_steams[i].position = _pool.position + Vector2(30 + i * 75, -30)
	_sync()
	_sync_tamed()
	_sync_event()


func _process(delta: float) -> void:
	_update_hover()
	if GameState.maboroshi and _water != null and _water.visible:   # 幻の湯：金色のゆらめき
		_sync_springs()
	_sky_timer -= delta
	if _sky_timer <= 0.0:
		_sky_timer = 10.0
		_sync_sky()
		_sync_night()
	if _night_on:   # 灯りのゆらぎ
		var tm := Time.get_ticks_msec() / 1000.0
		for k in _glows.size():
			var g := _glows[k]
			if g.visible:
				var f := 0.85 + 0.1 * sin(tm * 2.3 + k * 1.7) + 0.05 * sin(tm * 7.1 + k)
				g.scale = Vector2.ONE * float(g.get_meta("base", 1.0)) * f
	# 湯気をゆらす
	_steam_timer += delta
	if _steam_timer >= 0.35:
		_steam_timer = 0.0
		# 湯気の濃さは湯の勢い。休ませている間は消える
		var a := 0.0 if GameState.resting else clampf((GameState.vigor - 0.6) / 0.4, 0.25, 1.0)
		for s in _steams:
			s.frame = (s.frame + 1) % 3
			s.modulate.a = a
		for sp in _spouts:   # 湯口から落ちる湯をちらちらさせる
			sp.get_child(0).self_modulate.a = _rng.randf_range(0.8, 1.0)

	for f in _paid_wait.keys():
		_paid_wait[f] = float(_paid_wait[f]) - delta

	# 事件中の動物はぴょこぴょこ動かす
	if _drill.visible and GameState.drilling:
		_drill.offset.y = sin(Time.get_ticks_msec() / 90.0) * 0.6

	if _event_animal:
		_event_animal.offset.y = -absf(sin(Time.get_ticks_msec() / 150.0)) * 2.0


## 空から降るもの：天気（雨・雪）を先に、なければ年中行事（花びら・紅葉・祭りの灯り）、
## それもなければ季節の小さなもの（春は花びら・夏の夜は蛍・秋は落ち葉・冬は小雪を少しだけ）。見た目だけ
func _sync_sky() -> void:
	var kind: String = GameState.weather().get("fx", "")
	if kind == "":
		kind = str(GameState.season_event().get("fx", ""))
	if kind == "":
		kind = _season_ambient()
	_apply_sky(kind)


## 季節のふだんの粒（少なめ）。夏は夜だけ蛍、昼はなし
func _season_ambient() -> String:
	match GameState.Seasons.season_id(int(GameState.today()["month"])):
		"spring":
			return "petals_lite"
		"summer":
			return "fireflies" if _is_night() else ""
		"autumn":
			return "leaves_lite"
		_:
			return "snow_lite"


func _is_night() -> bool:
	if not Settings.get_value("day_night"):
		return false
	var tm := Time.get_time_dict_from_system()
	var h := float(tm["hour"]) + float(tm["minute"]) / 60.0
	return h >= 18.5 or h < 5.0


## 夜の灯りをつける・消す（ふわっと）
func _sync_night() -> void:
	var on := _is_night()
	for g in _glows:
		var parent := g.get_parent() as Sprite2D
		_place_glow(g, parent)
		var show := on and parent != null and parent.visible
		if show and not g.visible:
			g.visible = true
			g.modulate.a = 0.0
			create_tween().tween_property(g, "modulate:a", 1.0, 2.0)
		elif not show and g.visible:
			g.visible = false
	_night_on = on


var _glow_sh: Shader


func _glow_shader() -> Shader:
	if _glow_sh == null:
		_glow_sh = Shader.new()
		_glow_sh.code = "shader_type canvas_item;\nuniform vec4 glow : source_color;\nvoid fragment() {\n\tCOLOR = vec4(glow.rgb, texture(TEXTURE, UV).a * glow.a * COLOR.a);\n}\n"
	return _glow_sh


## 灯りを親の絵の上の決まった割合の所に置く（絵の差し替え・拡大縮小に合わせて毎回はかり直す）
func _place_glow(g: Sprite2D, parent: Sprite2D) -> void:
	if parent == null or parent.texture == null:
		return
	var at: Vector3 = g.get_meta("at")
	var tex_size := parent.texture.get_size()
	tex_size.x /= maxi(1, parent.hframes)
	var pos := Vector2(tex_size.x * at.x, tex_size.y * at.y)
	if parent.centered:
		pos -= tex_size / 2.0
	g.position = pos
	var sc := maxf(0.001, absf(parent.scale.x))
	var base := at.z * 2.0 / 64.0 / sc
	g.set_meta("base", base)
	g.scale = Vector2.ONE * base


## 灯りの光（中が明るく、外へ薄れる丸）。景色を暗くする色（夜）がかかっても灯って見えるよう、色は self_modulate に。parent の絵の (fx, fy) 割合の所に、半径 r で置く
func _make_glow(parent: Sprite2D, fx: float, fy: float, r: float, color: Color) -> Sprite2D:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2(x - size / 2.0, y - size / 2.0).length() / (size / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	var g := Sprite2D.new()
	g.texture = ImageTexture.create_from_image(img)
	# 夜は景色ぜんたいに暗い色がかかる（main.gd）。灯りまで暗くならないよう、かかった色を無視して描く
	var mat := ShaderMaterial.new()
	mat.shader = _glow_shader()
	mat.set_shader_parameter("glow", Color(color.r, color.g, color.b, 0.85))
	g.material = mat
	g.set_meta("at", Vector3(fx, fy, r))
	g.visible = false
	g.z_index = 1
	parent.add_child(g)
	return g


func _apply_sky(kind: String) -> void:
	var vp := get_viewport_rect().size
	if kind == _sky_kind and vp == _sky_vp:
		return
	_sky_kind = kind
	_sky_vp = vp
	var p := _sky_fx
	p.emitting = kind != ""
	if kind == "":
		return
	p.position = Vector2(vp.x / 2.0, -20.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(vp.x / 2.0 + 40.0, 4.0)
	var lite := kind.ends_with("_lite")   # 季節のふだんの粒：少なめに
	if lite:
		kind = kind.trim_suffix("_lite")
	p.texture = _sky_tex(kind)
	p.local_coords = false
	p.color_ramp = null
	match kind:
		"rain":
			p.amount = 160
			p.lifetime = vp.y / 520.0 + 0.2
			p.direction = Vector2(-0.25, 1.0)
			p.spread = 2.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 520.0
			p.initial_velocity_max = 600.0
			p.rotation = 0.0
			p.angle_min = -14.0
			p.angle_max = -14.0
			p.scale_amount_min = 0.8
			p.scale_amount_max = 1.2
			p.color = Color(0.85, 0.9, 1.0, 0.6)
		"snow":
			p.amount = 120
			p.lifetime = vp.y / 45.0
			p.direction = Vector2(0.1, 1.0)
			p.spread = 20.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 35.0
			p.initial_velocity_max = 60.0
			p.angle_min = 0.0
			p.angle_max = 0.0
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.2
			p.color = Color(1, 1, 1, 0.85)
		"petals", "leaves":
			p.amount = 40
			p.lifetime = vp.y / 50.0
			p.direction = Vector2(0.5, 1.0)
			p.spread = 30.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 70.0
			p.angular_velocity_min = -90.0
			p.angular_velocity_max = 90.0
			p.angle_min = 0.0
			p.angle_max = 360.0
			p.scale_amount_min = 0.7
			p.scale_amount_max = 1.3
			p.color = Color(1.0, 0.75, 0.85, 0.9) if kind == "petals" else Color(0.95, 0.45, 0.15, 0.9)
		"lanterns":   # 祭りの灯り：下から、ゆっくり上る温かい光
			p.position = Vector2(vp.x / 2.0, vp.y + 10.0)
			p.amount = 40
			p.lifetime = vp.y / 30.0
			p.direction = Vector2(0.0, -1.0)
			p.spread = 15.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 22.0
			p.initial_velocity_max = 38.0
			p.angle_min = 0.0
			p.angle_max = 0.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 1.6
			p.color = Color(1.0, 0.75, 0.4, 0.9)
		"fireflies":   # 蛍：景色の下のほうを、ふわふわ明滅しながら漂う
			p.position = Vector2(vp.x / 2.0, vp.y - 40.0)
			p.emission_rect_extents = Vector2(vp.x / 2.0, 30.0)
			p.amount = 18
			p.lifetime = 6.0
			p.direction = Vector2(0.0, -1.0)
			p.spread = 180.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 12.0
			p.angle_min = 0.0
			p.angle_max = 0.0
			p.scale_amount_min = 0.5
			p.scale_amount_max = 0.9
			p.color = Color(0.75, 1.0, 0.45, 1.0)
			var ramp := Gradient.new()   # ふっと灯って、消える
			ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.45, 0.6, 0.85, 1.0])
			ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
			p.color_ramp = ramp
	if lite:
		p.amount = maxi(6, p.amount / 4)
	p.preprocess = p.lifetime   # 切り替えたときから、空いっぱいに降っている
	p.restart()


## 降るものの小さな絵（その場で作る）
func _sky_tex(kind: String) -> Texture2D:
	var img: Image
	match kind:
		"rain":
			img = Image.create(2, 18, false, Image.FORMAT_RGBA8)
			img.fill(Color(1, 1, 1, 1))
		"snow", "lanterns", "fireflies":
			var r := 3 if kind != "lanterns" else 5
			img = Image.create(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8)
			for y in r * 2 + 1:
				for x in r * 2 + 1:
					var d := Vector2(x - r, y - r).length() / float(r)
					img.set_pixel(x, y, Color(1, 1, 1, clampf(1.2 - d, 0.0, 1.0)))
		_:   # 花びら・葉：小さなだ円
			img = Image.create(9, 6, false, Image.FORMAT_RGBA8)
			for y in 6:
				for x in 9:
					var d := Vector2((x - 4) / 4.5, (y - 2.5) / 3.0).length()
					img.set_pixel(x, y, Color(1, 1, 1, 1.0 if d < 1.0 else 0.0))
	return ImageTexture.create_from_image(img)


## 景色が描かれる範囲の外形（左下から時計回りに、景色の右端まで）。
## Windows では「クリックできる範囲」の外は描かれないので、main.gd がこれを範囲に含める。
func outline_points() -> PackedVector2Array:
	var bottom := _ground + 8
	var inn_x0 := _left + INN_X
	var inn_x1 := inn_x0 + _size(_inn).x
	var inn_h := _size(_inn).y + 4
	var strip := 104.0                                  # 人・建物・湯気・浮かぶ文字が収まる高さ
	for sp in [_office, _shop, _pool]:                 # 水彩の建物や湯船が高いときは、そのぶん上げる
		strip = maxf(strip, _size(sp).y + 30.0)
	var right := _left + WIDTH
	return PackedVector2Array([
		Vector2(_left, bottom),
		Vector2(_left, _ground - strip),
		Vector2(inn_x0, _ground - strip),
		Vector2(inn_x0, _ground - inn_h),
		Vector2(inn_x1, _ground - inn_h),
		Vector2(inn_x1, _ground - strip),
		Vector2(right, _ground - strip),
	])


# ---------------------------------------------------------------- クリック

func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var p := _mouse_to_scene(mb.position)
	# 客にあいさつ（1人1回）
	for g in _guests:
		if is_instance_valid(g) and g.visible and not g.get_meta("greeted", false) and _rect(g).has_point(p):
			g.set_meta("greeted", true)
			var amount := GameState.greet()
			_say(g, GREET_LINES[_rng.randi_range(0, GREET_LINES.size() - 1)])
			if amount >= 1.0:   # 1円に満たないときは出さない（小数点は出さない）
				_float_text("+%s円" % _short(amount), g.position + Vector2(0, -40), Color(1.0, 0.8, 0.25), 14)
			get_viewport().set_input_as_handled()
			return
	# ペットをなでる（なでられないときは名前を呼ぶだけ）
	for i in GameState.pets.size():
		var sp: Sprite2D = _pets.get(GameState.pets[i]["species"])
		if sp and _rect(sp).has_point(p):
			if GameState.pet_pet(i):
				Sfx.play("pop", -6.0)
				_float_text("♥", sp.position + Vector2(4, -18), Color(1.0, 0.55, 0.65), 16)
			else:
				_say(sp, GameState.pets[i]["name"])
			get_viewport().set_input_as_handled()
			return
	if _stray and _stray.visible and _rect(_stray).has_point(p):
		clicked.emit("pets")
		get_viewport().set_input_as_handled()
		return
	for pair in [[_office, "office"], [_inn, "inn"], [_shop, "shop"], [_pool, "pool"]]:
		if pair[0].visible and _rect(pair[0]).has_point(p):
			clicked.emit(pair[1])
			get_viewport().set_input_as_handled()
			return
	for id in _annex_sprites:
		if _annex_sprites[id].visible and _rect(_annex_sprites[id]).has_point(p):
			clicked.emit("annex")
			get_viewport().set_input_as_handled()
			return
	# 何もない所（景色）を押したときは main が受け取る（離したときにドラッグでなければ、枠をしまう）


## 建物や客にマウスを乗せると、名前を出す
## 画面の点 → この景色の中の点（大きな画面では景色を拡大している）。3D のときは、そこに映っている物の点
func _mouse_to_scene(screen: Vector2) -> Vector2:
	if view3d != null:
		return view3d.to_2d(screen)
	return (screen - position) / scale


## この景色の点 → 文字を置く所。3D のときは、その物が 3D で映っている所
func _label_at(p: Vector2) -> Vector2:
	return view3d.from_2d(p) if view3d != null else p


func _update_hover() -> void:
	var p := _mouse_to_scene(get_viewport().get_mouse_position())
	var text := ""
	var at := Vector2.ZERO
	for g in _guests:
		if is_instance_valid(g) and g.visible and not g.get_meta("greeted", false) and _rect(g).has_point(p):
			text = "あいさつ" + ("（%s）" % g.get_meta("gtype") if g.has_meta("gtype") else "")
			at = g.position + Vector2(-10, -20)
			break
	if text == "":
		for pet in GameState.pets:
			var sp: Sprite2D = _pets.get(pet["species"])
			if sp and _rect(sp).has_point(p):
				text = "%s（なでる）" % pet["name"] if float(pet["pet_wait"]) <= 0.0 else str(pet["name"])
				at = sp.position + Vector2(-10, -20)
				break
	if text == "":   # 従業員：名前と配置先（足もとの色と同じ色の名前）
		for k in _staff_sprites.size():
			var ssp := _staff_sprites[k]
			if k < GameState.staff.size() and ssp.visible and _rect(ssp).has_point(p):
				var m: Dictionary = GameState.staff[k]
				var post := str(m.get("post", "back"))
				text = "%s（%s・%s）" % [m["name"], m["role"], GameState.POSTS.get(post, {}).get("name", "")]
				at = ssp.position + Vector2(-10, -20)
				break
	if text == "" and _stray and _stray.visible and _rect(_stray).has_point(p):
		text = "迷い子（迎える？）"
		at = _stray.position + Vector2(-10, -20)
	if text == "":
		for pair in [[_office, "office"], [_inn, "inn"], [_shop, "shop"], [_pool, "pool"]]:
			if pair[0].visible and _rect(pair[0]).has_point(p):
				text = HOVER_NAMES[pair[1]]
				if pair[1] == "pool" and (GameState.maboroshi or not GameState.shards.is_empty()):
					text = "幻の湯（よみがえった）" if GameState.maboroshi else "露天風呂（幻の湯のかけら %d/%d）" % [GameState.shards.size(), GameState.Maboroshi.SHARDS.size()]
				at = pair[0].position + Vector2(4, -20)
				break
	if text == "":
		for id in _annex_sprites:
			var asp: Sprite2D = _annex_sprites[id]
			if asp.visible and _rect(asp).has_point(p):
				var d: Dictionary = GameState.Annexes.get_def(id)
				text = "%s：%s" % [d["name"], d["desc"]]
				at = asp.position + Vector2(-10, -20)
				break
	_hover.visible = text != ""
	_hover.text = text
	_hover.position = _label_at(at)


## 絵が描かれている四角（拡大後、ウィンドウ内の座標）
func _rect(sp: Sprite2D) -> Rect2:
	return Rect2(sp.position + sp.offset * sp.scale, _size(sp))


## 絵の大きさ（拡大後）。ドット絵は SCALE 倍、水彩は WC_WIDTH に合わせた倍率
func _size(sp: Sprite2D) -> Vector2:
	if sp.region_enabled:
		return sp.region_rect.size * sp.scale
	return Vector2(sp.texture.get_width() / float(sp.hframes), sp.texture.get_height()) * sp.scale


func _is_wc(sp: Sprite2D) -> bool:
	return sp.texture.resource_path.begins_with(WC)


## 水彩の絵があればそれを、なければドット絵を使う
func _set_tex(sp: Sprite2D, wc_name: String, wc_width: float, pixel_name: String) -> void:
	var wc_path := WC + wc_name + ".png"
	var path := wc_path if ResourceLoader.exists(wc_path) else ART + pixel_name + ".png"
	if sp.texture == null or sp.texture.resource_path != path:
		sp.texture = load(path)
	var s := wc_width / float(sp.texture.get_width()) if path == wc_path else SCALE
	sp.scale = Vector2(s, s)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE if path == wc_path else CanvasItem.TEXTURE_FILTER_NEAREST


func _place_noren() -> void:
	if not _noren.visible:
		return
	var size := _size(_inn)
	var s := size.x * NOREN_WIDTH / float(_noren.texture.get_width())
	_noren.scale = Vector2(s, s)
	_noren.position = _inn.position + Vector2(size.x * NOREN_AT.x - _noren.texture.get_width() * s / 2.0, size.y * NOREN_AT.y)


## 湯につかる人・サルの頭の上の y（h はその絵の高さ）
func _water_y(h: float) -> float:
	if _is_wc(_pool):
		return _pool.position.y + _size(_pool).y * 0.58 - h * 0.55
	return _pool.position.y - 5 * SCALE   # ドット絵：湯船の後ろに沈んで、肩から上が出る


## 湯につかるサルの y
func _monkey_y(h: float) -> float:
	return _water_y(h) if _is_wc(_pool) else _pool.position.y - h + 15


## 湯につかる横位置（t は 0〜1）
## 空いている湯船の席を1つ選ぶ（なければ -1）。いなくなった客の席は空きにする
func _free_seat() -> int:
	var free: Array[int] = []
	for i in BATH_SEATS.size():
		if not is_instance_valid(_bath_seats.get(i)):
			_bath_seats.erase(i)
			free.append(i)
	return free[_rng.randi_range(0, free.size() - 1)] if not free.is_empty() else -1


func _water_x(t: float) -> float:
	if _is_wc(_pool):
		return _pool.position.x + _size(_pool).x * lerpf(0.18, 0.72, t)
	return _pool.position.x + lerpf(6.0, _size(_pool).x - 36.0, t)


# ---------------------------------------------------------------- 幻の湯（決まりは maboroshi.gd）

## 湯の奥の岩に、かけらの数だけ小さな光（見つけた分は金色に光り、まだの分はうっすら）。
## 7つそろって幻の湯がよみがえると、湯が金色にゆらめき、光の粒が立ちのぼる。見るだけ
func _sync_maboroshi() -> void:
	var total: int = GameState.Maboroshi.SHARDS.size()
	var got: int = GameState.shards.size()
	var show := _pool.visible and (got > 0 or GameState.maboroshi)
	if _shard_dots.is_empty():
		var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
		for y in 9:
			for x in 9:
				var d := Vector2(x - 4, y - 4).length() / 4.5
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
		var tex := ImageTexture.create_from_image(img)
		for k in total:
			var dot := Sprite2D.new()
			dot.texture = tex
			dot.z_index = 2
			add_child(dot)
			_shard_dots.append(dot)
	var ps := _size(_pool)
	for k in _shard_dots.size():
		var dot := _shard_dots[k]
		dot.visible = show
		var t := (float(k) + 0.5) / float(total)   # 湯の奥の縁に、弧を描いて並べる
		dot.position = _pool.position + Vector2(lerpf(0.18, 0.82, t) * ps.x, ps.y * (0.2 - 0.08 * sin(PI * t)))
		var lit := GameState.maboroshi or k < got
		dot.modulate = Color(1.0, 0.85, 0.35, 1.0) if lit else Color(0.9, 0.95, 1.0, 0.3)
		dot.scale = Vector2.ONE * (1.2 if lit else 0.8)
	if GameState.maboroshi and _pool.visible:
		if _mabo_fx == null:
			_mabo_fx = CPUParticles2D.new()
			_mabo_fx.z_index = 3
			_mabo_fx.amount = 24
			_mabo_fx.lifetime = 2.5
			_mabo_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			_mabo_fx.direction = Vector2(0, -1)
			_mabo_fx.spread = 15.0
			_mabo_fx.gravity = Vector2.ZERO
			_mabo_fx.initial_velocity_min = 10.0
			_mabo_fx.initial_velocity_max = 22.0
			_mabo_fx.texture = _shard_dots[0].texture
			_mabo_fx.scale_amount_min = 0.4
			_mabo_fx.scale_amount_max = 0.9
			var ramp := Gradient.new()
			ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
			ramp.colors = PackedColorArray([Color(1, 0.9, 0.5, 0), Color(1, 0.9, 0.5, 0.9), Color(1, 0.95, 0.8, 0)])
			_mabo_fx.color_ramp = ramp
			add_child(_mabo_fx)
		_mabo_fx.position = _pool.position + Vector2(ps.x * 0.5, ps.y * 0.5)
		_mabo_fx.emission_rect_extents = Vector2(ps.x * 0.3, ps.y * 0.12)
		_mabo_fx.emitting = true
		_mabo_fx.visible = true
	elif _mabo_fx:
		_mabo_fx.emitting = false
		_mabo_fx.visible = false


## よみがえった幻の湯は、湯の色が金色にゆらめく（_sync_springs の色に重ねる）
func _mabo_water(c: Color) -> Color:
	if not GameState.maboroshi:
		return c
	var tm := Time.get_ticks_msec() / 1000.0
	var gold := Color(1.0, 0.82, 0.4, 0.55 + 0.1 * sin(tm * 1.3))
	return gold if c.a <= 0.0 else c.lerp(gold, 0.6 + 0.15 * sin(tm * 0.9))


# ---------------------------------------------------------------- 同期

## 湯の色と竹の湯口を、いまの源泉に合わせる（水彩の岩風呂のときだけ）
func _sync_springs() -> void:
	var iwa := _pool.texture != null and _pool.texture.resource_path == WC + "pool_iwa.png"
	if _water == null:
		_water = Sprite2D.new()
		_water.centered = false
		_water.texture = load(WC + "pool_water.png")
		_pool.add_child(_water)
	var ids: Array = GameState.blend.split("+") if GameState.blend != "" else []
	if ids.is_empty():
		for sp in GameState.SPRINGS:   # いちばん良い（深い）源泉
			if GameState.springs.has(sp["id"]):
				ids = [sp["id"]]
	var c := Color(0, 0, 0, 0)
	for id in ids:
		c += SPRING_COLORS.get(id, Color(0, 0, 0, 0))
	if not ids.is_empty():
		c /= float(ids.size())
	c = _mabo_water(c)
	_water.visible = iwa and c.a > 0.0
	_water.modulate = c
	# 湯口：最初の源泉は絵の木の湯口。2つ目からは竹の湯口が1本ずつ増える
	var want: int = mini(maxi(GameState.springs.size() - 1, 0), SPOUT_AT.size()) if iwa else 0
	while _spouts.size() < want:
		var at: Array = SPOUT_AT[_spouts.size()]
		var s := Sprite2D.new()
		s.centered = false
		s.texture = load(WC + "spout.png")
		s.scale = Vector2(-SPOUT_SCALE if at[2] else SPOUT_SCALE, SPOUT_SCALE)
		s.position = Vector2(float(at[0]) + (SPOUT_MOUTH.x if at[2] else -SPOUT_MOUTH.x) * SPOUT_SCALE, float(at[1]) - SPOUT_MOUTH.y * SPOUT_SCALE)
		var stream := Sprite2D.new()
		stream.centered = false
		stream.texture = load(WC + "spout_stream.png")
		stream.position = Vector2.ZERO   # 湯の流れは竹と同じ大きさの絵（流れだけを抜き出したもの）
		s.add_child(stream)
		_pool.add_child(s)
		_spouts.append(s)
	while _spouts.size() > want:
		_spouts.pop_back().queue_free()
	var order: Array = []
	for sp in GameState.SPRINGS:
		if GameState.springs.has(sp["id"]):
			order.append(sp["id"])
	for i in _spouts.size():
		var sc: Color = SPRING_COLORS.get(order[i + 1] if i + 1 < order.size() else "simple", Color.WHITE)
		_spouts[i].get_child(0).modulate = Color(sc.r, sc.g, sc.b, 0.9).lerp(Color.WHITE, 0.25)


func _sync() -> void:
	_sync_springs()
	# まだ建てていない施設は景色に出さない（はじめは宿場だけ）
	_office.visible = GameState.has_built("office")
	_shop.visible = GameState.has_built("shop")
	_pool.visible = GameState.has_built("pool")
	for st in _steams:
		st.visible = _pool.visible
	_sync_skins()
	_sync_staff()
	_sync_equipment()
	_sync_maboroshi()
	_drill.visible = GameState.drilling   # 採掘機は掘っているあいだだけ出す
	_sync_pets()
	_sync_decos()
	for id in _annex_sprites:
		var asp: Sprite2D = _annex_sprites[id]
		var on := GameState.annexes.has(id)
		if on and not asp.visible and asp.get_meta("ready", false):
			_float_text("%sができた" % GameState.Annexes.get_def(id)["name"], asp.position + Vector2(-10, -18), Color(1.0, 0.95, 0.7), 13, 2.5)
		asp.set_meta("ready", true)
		asp.visible = on and wide


## のれんと湯船の見た目（お土産屋で選ぶ）
func _sync_skins() -> void:
	var noren := GameState.skin("noren")
	var before := _size(_inn)
	_set_tex(_inn, "inn", WC_WIDTH["inn"], "inn_" + noren)
	_set_tex(_shop, "shop", WC_WIDTH["shop"], "shop")
	_set_tex(_office, "office", WC_WIDTH["office"], "office")
	_set_tex(_pool, "pool_" + GameState.skin("bath"), WC_WIDTH["pool"], "pool_" + GameState.skin("bath"))
	# 水彩の宿には、のれんを別の絵として掛ける（ドット絵の宿は、のれんが描きこんである）
	var noren_path := WC + "noren_" + noren + ".png"
	_noren.visible = _is_wc(_inn) and ResourceLoader.exists(noren_path)
	if _noren.visible and (_noren.texture == null or _noren.texture.resource_path != noren_path):
		_noren.texture = load(noren_path)
	if _size(_inn) != before and _ground > 0.0:
		place(Vector2(_left + WIDTH, _ground))   # 絵が替わって大きさが変わったら並べ直す
	_place_noren()


## 景色を歩く客の絵：宿の浴衣（お土産屋で選ぶ）で、髪の色ちがい。たまにおじいさん
## 同じ人（同じ種類の水彩の客）は、景色に一度に一人まで。空いている人がいなければ ""（その客は絵を出さない）
func _guest_tex(soak := false, gtype := "") -> String:
	var busy := {}
	for g in _guests:
		if is_instance_valid(g) and g.has_meta("kind"):
			busy[g.get_meta("kind")] = true
	var kinds: Array = []
	var wanted: Array = GameState.GuestTypes.get_def(gtype).get("kinds", [])   # 客のタイプに合う絵から選ぶ（なければだれでも）
	for k in wanted:
		if busy.has(k) or (soak and not ResourceLoader.exists(CHIBI + "guest_%s_bath.png" % k)):
			continue
		if GUEST_WC.has(k) and ResourceLoader.exists(CHIBI + "guest_%s_left.png" % k):
			kinds.append(k)
	if not kinds.is_empty():
		return "wc:" + str(kinds[_rng.randi_range(0, kinds.size() - 1)])
	var any_wc := false
	for k in GUEST_WC:
		if not ResourceLoader.exists(CHIBI + "guest_%s_left.png" % k):
			continue
		any_wc = true
		if busy.has(k) or (soak and not ResourceLoader.exists(CHIBI + "guest_%s_bath.png" % k)):   # 湯につかる客は、湯につかった絵のある人から
			continue
		kinds.append(k)
	if not kinds.is_empty():   # 水彩の客がいれば、景色はそちらで
		return "wc:" + str(kinds[_rng.randi_range(0, kinds.size() - 1)])
	if any_wc:
		return ""   # 水彩の客はみな景色に出ている
	if _rng.randf() < 0.15:
		return "guest_elder"
	return "guest_y_%s_%d" % [GameState.skin("yukata"), _rng.randi_range(0, GameState.Skins.YUKATA_GUESTS - 1)]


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
		sp.position = Vector2(_area_x(_rng.randf()), _ground - _size(sp).y)
		add_child(sp)
		_staff_sprites.append(sp)
		_wander(sp)


## 足もとの色の丸（配置先の色。game_state.gd の POSTS の color）
var _mark_tex: Texture2D


func _post_mark(sp: Sprite2D, post: String) -> void:
	var mark: Sprite2D = sp.get_node_or_null("PostMark")
	if mark == null:
		if _mark_tex == null:
			var w := 48
			var h := 14
			var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
			for y in h:
				for x in w:
					var d := Vector2((x - w / 2.0) / (w / 2.0), (y - h / 2.0) / (h / 2.0)).length()
					img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 2.0, 0.0, 1.0)))
			_mark_tex = ImageTexture.create_from_image(img)
		mark = Sprite2D.new()
		mark.name = "PostMark"
		mark.texture = _mark_tex
		mark.show_behind_parent = true
		sp.add_child(mark)
	var tex_w := float(sp.get_meta("base_w", sp.texture.get_width() / maxi(1, sp.hframes)))
	var tex_h := float(sp.texture.get_height() / maxi(1, sp.vframes))
	var s := maxf(0.001, absf(sp.scale.x))
	mark.scale = Vector2.ONE * (CHIBI_H * 0.55 / 48.0) / s
	mark.position = Vector2(tex_w / 2.0, tex_h - 2.0 / s)
	mark.modulate = GameState.POSTS.get(post, {}).get("color", Color(0.7, 0.7, 0.7))
	mark.modulate.a = 0.7
	mark.set_meta("post", post)


## 装備が変わった従業員の絵を付け替える（遠征に出ている人は見えなくする）。足もとの色も配置に合わせる
func _sync_equipment() -> void:
	for i in _staff_sprites.size():
		var sp := _staff_sprites[i]
		sp.visible = not GameState.is_away(GameState.staff[i])
		_post_mark(sp, str(GameState.staff[i].get("post", "back")))
		var item: String = GameState.staff[i].get("item", "")
		if sp.get_meta("item", "") == item:
			continue
		sp.set_meta("item", item)
		if sp.get_meta("chibi", false):   # 水彩の二頭身には、ドット絵の装備は重ねない
			continue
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
	if id == "monkey":
		_event_animal.position = Vector2(_water_x(0.1), _monkey_y(h))   # 湯につかるサル
	else:
		_event_animal.position = Vector2(_area_x(0.6), _ground - h)
	add_child(_event_animal)


func _sync_tamed() -> void:
	for id in ["monkey", "boar", "tanuki"]:
		if _tamed.has(id) and GameState.has_pet(id):   # 飼うことにした子は、ペットとして歩く
			_tamed[id].queue_free()
			_tamed.erase(id)
		if Events.is_tamed(id) and not _tamed.has(id) and not GameState.has_pet(id):
			var sp := _sprite(id)
			var h := sp.texture.get_height() * SCALE
			if id == "monkey":
				sp.position = Vector2(_water_x(0.95), _monkey_y(h))
			else:
				sp.position = Vector2(_left + 4 + 40 * _tamed.size(), _ground - h)
			add_child(sp)
			_tamed[id] = sp


## 飼っている子を出す・しまう。軒下の迷い子は宿の入口に座らせる
func _sync_pets() -> void:
	_sync_tamed()
	for id in _pets.keys():
		if not GameState.has_pet(id):
			var tw = _pets[id].get_meta("tween", null)
			if tw is Tween:
				tw.kill()
			_pets[id].queue_free()
			_pets.erase(id)
	for pet in GameState.pets:
		var id: String = pet["species"]
		if _pets.has(id):
			_pets[id].position.y = _ground - _size(_pets[id]).y   # 景色の位置が変わったとき
			continue
		var sp := _sprite(GameState.Pets.get_def(id)["sprite"])
		sp.position = Vector2(_pet_x(), _ground - _size(sp).y)
		add_child(sp)
		_pets[id] = sp
		_pet_wander(sp)
	var want := GameState.stray
	if want == "":
		if _stray:
			_stray.visible = false
		return
	var tex: String = GameState.Pets.get_def(want)["sprite"]
	if _stray == null or _stray.get_meta("species", "") != want:
		if _stray:
			_stray.queue_free()
		_stray = _sprite(tex)
		_stray.set_meta("species", want)
		add_child(_stray)
	_stray.visible = true
	_stray.position = Vector2(_inn.position.x + _size(_inn).x * 0.45, _ground - _size(_stray).y)


## 景色が育つ：条件を満たした飾りを出す。はじめて出たときは名前を浮かべる
func _sync_decos() -> void:
	for d in DECOS:
		var sp: Sprite2D = _decos[d["id"]]
		var need: Array = d["need"]
		var have := 0
		match str(need[0]):
			"stars":
				have = GameState.stars()
			"generation":
				have = GameState.generation
			"book":
				have = GameState.book_level
			"garden":
				have = GameState.garden_stage()
			"ashiyu":
				have = 1 if GameState.ashiyu else 0
			"uchiyu":
				have = 1 if GameState.uchiyu else 0
		var on := have >= int(need[1])
		sp.position = Vector2(_left + float(d["x"]), _ground - _size(sp).y)
		if on and not sp.visible and _ground > 0.0 and sp.get_meta("shown", false) == false and is_inside_tree():
			if sp.get_meta("ready", false):
				_float_text("%sができた" % d["name"], sp.position + Vector2(-10, -18), Color(1.0, 0.95, 0.7), 13, 2.5)
		sp.set_meta("ready", true)
		sp.visible = on


## ペットがうろうろする横位置：雇用所から宿の前まで
func _pet_x() -> float:
	return lerpf(_left + 10.0, _inn.position.x + _size(_inn).x * 0.9, _rng.randf())


func _pet_wander(sp: Sprite2D) -> void:
	if not is_instance_valid(sp):
		return
	var from := sp.position.x
	var to := _pet_x()
	var tw := create_tween()
	sp.set_meta("tween", tw)
	tw.tween_callback(func(): sp.flip_h = to > from)   # 絵は左向き
	tw.tween_method(func(x): _pet_step(sp, x), from, to, maxf(0.1, absf(to - from) / 28.0))
	tw.tween_callback(func(): sp.offset.y = 0.0)
	tw.tween_interval(_rng.randf_range(2.0, 7.0))
	tw.tween_callback(func(): _pet_wander(sp))


func _pet_step(sp: Sprite2D, x: float) -> void:
	if not is_instance_valid(sp):
		return
	sp.position.x = x
	sp.offset.y = -1.0 if posmod(int(x / 6.0), 2) == 0 else 0.0


# ---------------------------------------------------------------- 動き

func _max_guests() -> int:
	var n := mini(MAX_GUESTS, 3 + GameState.baths / 2 + GameState.stars())
	return n * 2 if GameState.bustle_left > 0.0 else n   # 大繁盛のときは景色に出る客も倍


## 従業員を湯船のあたりで行ったり来たりさせる。立ち止まると正面を向き、ときどきひと言
func _wander(sp: Sprite2D) -> void:
	if not is_instance_valid(sp):
		return
	var target := _post_x(sp)
	var tw := create_tween()
	sp.set_meta("tween", tw)   # 描き直すときに止める
	_walk(tw, sp, sp.position.x, target, 40.0)
	tw.tween_callback(func():
		if _rng.randf() < 0.25:
			_say(sp, STAFF_LINES[_rng.randi_range(0, STAFF_LINES.size() - 1)]))
	tw.tween_interval(_rng.randf_range(1.5, 4.0))
	tw.tween_callback(func(): _wander(sp))


## 客が来た（GameState が決める）。1組を景色に出す。多すぎるときは絵だけ省く（支払いは同じ）
func _on_guest_visit(visit: Dictionary) -> void:
	if _guests.size() >= _max_guests():
		return
	var shop: bool = visit["uses"].has("shop")
	var gtype := str(visit.get("type", ""))
	var tex := _guest_tex(true, gtype)
	if tex == "":
		tex = _guest_tex(false, gtype)   # 湯につかる絵のある人が出払っていたら、ほかの人で
	if tex == "":
		return   # みな景色に出ている（支払いは同じ）
	var side := -1 if _rng.randf() < 0.5 else 1   # 左右どちらの街道から来るか（連れも同じ側から）
	_spawn_guest(tex, 0.0, visit["uses"].has("bath"), shop, side)
	_tag_guest(gtype)
	for i in range(1, int(visit.get("party", 1))):   # 連れ（いっしょに歩くだけ）
		var t2 := _guest_tex(false, gtype)
		if t2 == "":
			break
		_spawn_guest(t2, 0.6 * i, false, false, side)
		_tag_guest(gtype)


## いま出した客に、客のタイプ（マウスを乗せると「あいさつ（家族連れ）」）を付ける
func _tag_guest(gtype: String) -> void:
	if gtype != "" and not _guests.is_empty():
		_guests[_guests.size() - 1].set_meta("gtype", str(GameState.GuestTypes.get_def(gtype).get("name", "")))


## 客が施設を使って払った：その建物の上に「+○円 入浴料」
func _on_facility_paid(facility: String, amount: float) -> void:
	_paid_sum[facility] = float(_paid_sum.get(facility, 0.0)) + amount
	if float(_paid_wait.get(facility, 0.0)) > 0.0 or float(_paid_sum[facility]) < 1.0:
		return   # 1円にならないうちは出さずにためておく（小数点は出さない）
	_paid_wait[facility] = PAID_EVERY * (0.4 if GameState.bustle_left > 0.0 else 1.0)
	Sfx.play("coin", -4.0 if GameState.bustle_left > 0.0 else -8.0)
	var total: float = floorf(_paid_sum[facility])
	_paid_sum[facility] = float(_paid_sum[facility]) - total   # 端数は次にまわす
	var at := _inn.position + Vector2(_rng.randf_range(20, 110), -16)
	match facility:
		"bath":
			at = Vector2(_water_x(_rng.randf()), _pool.position.y - 44)
		"shop":
			at = _shop.position + Vector2(10, -16)
	_float_text("+%s円 %s" % [_short(total), GameState.FACILITIES[facility]["name"]], at, Color(1.0, 0.86, 0.35), 13)


## 客が来るところ・帰っていくところ：景色の左右の外（街道）。side は -1 が左、1 が右。
## 大きな画面では左右に広げた景色の端のほう。帯では景色の端から出入りする
func _entry_x(side: int) -> float:
	if side > 0:
		return _left + WIDTH + WIDTH * 0.6 if wide else _left + WIDTH - 4.0
	return _left - WIDTH * 0.6 if wide else _left + 4.0


## 街道から来た客。まず宿場（宿の受付）に入り、しばらくして出てくる。それから
## 湯につかる客（soak）と、ぶらぶら歩いて景色を眺める客がいる。shop ならお土産屋に寄る。最後は街道へ帰っていく
func _spawn_guest(tex := "", delay := 0.0, soak := false, shop := false, side := 0) -> void:
	if tex == "":
		tex = _guest_tex(soak)
	if tex == "":
		return
	var sp := _wc_guest(tex.substr(3)) if tex.begins_with("wc:") else _sprite(tex, GUEST_FRAMES)
	sp.visible = false
	var door := _inn.position.x + _size(_inn).x * (NOREN_AT.x if _is_wc(_inn) else 0.5) - 15
	var y := _ground - _size(sp).y
	if side == 0:
		side = -1 if _rng.randf() < 0.5 else 1
	var entry := _entry_x(side) + side * _rng.randf_range(0, 20)   # 来た側へ帰る
	sp.position = Vector2(entry, y)
	add_child(sp)
	_guests.append(sp)
	var speed := _rng.randf_range(40.0, 60.0)
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func(): sp.visible = true)
	# 街道から宿場の入口へ歩き、受付に入る（少しのあいだ見えなくなる）
	_walk(tw, sp, entry, door + _rng.randf_range(-6, 6), speed * 1.2)
	tw.tween_callback(func(): sp.visible = false)
	tw.tween_interval(_rng.randf_range(1.2, 2.5) + delay * 0.5)   # 連れは少しずつずれて出てくる
	tw.tween_callback(func(): sp.position.x = door + _rng.randf_range(-6, 6); sp.visible = true)
	var seat := _free_seat() if (soak or _rng.randf() < 0.5) and _pool.visible else -1   # 温泉ができるまでは、ぶらぶら歩くだけ
	if seat >= 0:
		# 湯船につかる：空いている席に入って、肩から上だけ見える（席が埋まっていたら、ぶらぶらする）
		_bath_seats[seat] = sp
		var spot := _water_x(BATH_SEATS[seat] + _rng.randf_range(-0.03, 0.03))
		_walk(tw, sp, door, spot, speed)
		tw.tween_callback(func(): sp.z_index = 1 if _is_wc(_pool) else -1; _pose(sp, SOAK_FRAME))   # 水彩の湯船は湯の面ごと描いてあるので、その手前に
		var soak_h := _size(sp).y * (SOAK_PART if sp.get_meta("chibi", false) else 1.0)
		var soak_y := _water_y(soak_h)
		if sp.has_meta("bath"):   # 肩から上の絵は、下の端が湯の面に来るように（手前の岩にかからない）
			soak_h = sp.get_meta("bath").get_height() * float(sp.get_meta("bath_scale"))
			soak_y = _water_y(soak_h) - soak_h * 0.3
		tw.tween_property(sp, "position:y", soak_y, 0.4).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): _say(sp, GUEST_LINES[_rng.randi_range(0, GUEST_LINES.size() - 1)]))
		tw.tween_interval(_rng.randf_range(5.0, 10.0))
		tw.tween_property(sp, "position:y", y, 0.4).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): sp.z_index = 0; _pose(sp, 0); _bath_seats.erase(seat))
		if shop:
			var shop_x := _shop.position.x + 30
			_walk(tw, sp, spot, shop_x, speed)
			tw.tween_interval(_rng.randf_range(1.0, 2.0))
			_walk(tw, sp, shop_x, entry, speed * 1.2)
		else:
			_walk(tw, sp, spot, entry, speed * 1.2)
	else:
		# ぶらぶら：2か所くらい寄り道して、立ち止まって眺める
		var x := door
		for _i in _rng.randi_range(1, 2):
			var stop := _area_x(_rng.randf())
			_walk(tw, sp, x, stop, speed * 0.8)
			if _rng.randf() < 0.5:
				tw.tween_callback(func(): _say(sp, GUEST_LINES[_rng.randi_range(0, GUEST_LINES.size() - 1)]))
			tw.tween_interval(_rng.randf_range(1.0, 3.0))
			x = stop
		if shop:   # 湯船が埋まっていても、お土産は買っていく
			var shop_x2 := _shop.position.x + 30
			_walk(tw, sp, x, shop_x2, speed)
			tw.tween_interval(_rng.randf_range(1.0, 2.0))
			x = shop_x2
		_walk(tw, sp, x, entry, speed * 1.2)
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
	if sp.get_meta("chibi", false):   # 水彩の二頭身。歩くときは横向きの絵（あれば）で、ぴょこぴょこ跳ねる
		var walking := frame == 1 or frame == 2
		var left: bool = sp.get_meta("facing_left", false)
		if sp.has_meta("walk_scale"):
			var ws: float = sp.get_meta("walk_scale")
			sp.scale = Vector2(ws, ws)
			if frame == SOAK_FRAME and sp.has_meta("bath"):   # 湯につかった絵（肩から上）があれば、それに替える
				var bath: Texture2D = sp.get_meta("bath")
				var bs: float = sp.get_meta("bath_scale")
				sp.texture = bath
				sp.flip_h = false
				sp.scale = Vector2(bs, bs)
				sp.region_enabled = false
				sp.offset = Vector2((float(sp.get_meta("base_w")) * ws / bs - float(bath.get_width())) / 2.0, 0.0)
				return
		var key := "side_left" if left else "side_right"
		var side = sp.get_meta(key) if sp.has_meta(key) else null
		var front = sp.get_meta("front") if sp.has_meta("front") else null   # 正面の絵がなければ、止まっても横向きのまま
		if side is Texture2D and (walking or not front is Texture2D):
			sp.texture = side
			sp.flip_h = false
		else:
			sp.texture = front
			sp.flip_h = left and walking
		# 絵の幅がちがっても、足もとの真ん中がずれないように
		sp.offset.x = (float(sp.get_meta("base_w")) - float(sp.texture.get_width())) / 2.0
		sp.offset.y = 0.0 if frame != 1 else -CHIBI_HOP / sp.scale.y
		# 湯につかるときは、頭と肩だけ（下は切る）
		sp.region_enabled = frame == SOAK_FRAME
		if sp.region_enabled:
			sp.region_rect = Rect2(0, 0, sp.texture.get_width(), sp.texture.get_height() * SOAK_PART)
		return
	sp.frame = frame
	for c in sp.get_children():
		if c is Sprite2D and c.texture != null:
			c.frame = mini(frame, c.hframes - 1) if c.name == "Equip" else (0 if frame == 0 else 1)


# ---------------------------------------------------------------- 演出

const JACKPOT_SYMBOLS := ["湯", "福", "宝", "桜", "月", "鶴", "富"]
const JACKPOT_GAP := 45.0           # 続けて出さない間隔（秒）
var _jackpot_last := -1000.0


## 大当たり：珍しい出来事（日誌の ✦）があると、宿の上で3つの札がくるくる回り、
## 左から順に止まってそろう。そろったら「大当たり！」と出来事を出す。見るだけの演出で、押さなくてよい
func jackpot(text: String) -> void:
	if not Settings.get_value("jackpot"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _jackpot_last < JACKPOT_GAP:
		return
	_jackpot_last = now
	var win: String = JACKPOT_SYMBOLS[_rng.randi_range(0, JACKPOT_SYMBOLS.size() - 1)]
	var box := Control.new()
	box.z_index = 20
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = _inn.position + Vector2(_size(_inn).x * 0.5 - 66, -84)
	add_child(box)
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.1, 0.06, 0.92)
	sb.border_color = Color(1.0, 0.8, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	bg.add_theme_stylebox_override("panel", sb)
	bg.size = Vector2(132, 52)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bg)
	var reels: Array[Label] = []
	for k in 3:
		var l := Label.new()
		l.text = JACKPOT_SYMBOLS[_rng.randi_range(0, JACKPOT_SYMBOLS.size() - 1)]
		l.add_theme_font_size_override("font_size", 28)
		l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
		l.add_theme_color_override("font_outline_color", Color(0.5, 0.15, 0.05))
		l.add_theme_constant_override("outline_size", 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(40, 44)
		l.position = Vector2(6 + 41 * k, 2)
		box.add_child(l)
		reels.append(l)
	box.scale = Vector2(0.6, 0.6)
	box.pivot_offset = Vector2(66, 26)
	var tw := create_tween()
	tw.tween_property(box, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var stops := [0.9, 1.4, 2.1]   # 左から止まる。最後の札は少しためる
	var t := 0.0
	while t < stops[2]:
		var at := t
		tw.parallel().tween_callback(func():
			for k in 3:
				if at < stops[k] and is_instance_valid(reels[k]):
					reels[k].text = JACKPOT_SYMBOLS[_rng.randi_range(0, JACKPOT_SYMBOLS.size() - 1)]
			Sfx.play("tick", -10.0)).set_delay(at)
		t += 0.07 if t < 1.6 else 0.14
	for k in 3:
		var kk := k
		tw.parallel().tween_callback(func():
			if is_instance_valid(reels[kk]):
				reels[kk].text = win
				reels[kk].add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
			Sfx.play("pop")).set_delay(stops[k])
	tw.chain().tween_callback(func():
		Sfx.play("jackpot")
		sb.border_color = Color(1.0, 0.4, 0.3)
		_float_text("大当たり！", box.position + Vector2(18, -26), Color(1.0, 0.85, 0.3), 20, 2.5)
		_float_text(text if text.length() <= 26 else text.substr(0, 25) + "…", box.position + Vector2(-60, 56), Color(1.0, 0.95, 0.85), 13, 3.5)
		_confetti(box.position + Vector2(66, 26)))
	tw.tween_interval(1.6)
	tw.tween_property(box, "modulate:a", 0.0, 0.6)
	tw.tween_callback(box.queue_free)


## 紙吹雪（大当たりのとき）
func _confetti(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.z_index = 21
	p.one_shot = true
	p.amount = 40
	p.lifetime = 1.4
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 160.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	grad.colors = PackedColorArray([Color(1, 0.4, 0.4), Color(1, 0.85, 0.3), Color(0.5, 0.85, 1.0), Color(1, 0.6, 0.85)])
	p.color_initial_ramp = grad
	add_child(p)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)

## ふわっと浮かんで消える文字
func _float_text(text: String, pos: Vector2, color: Color, size: int, life := 1.4) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.08))
	label.add_theme_constant_override("outline_size", 5)
	pos = _label_at(pos)
	label.position = pos
	label.z_index = 10
	add_child(label)
	var tw := create_tween().set_parallel()
	tw.tween_property(label, "position:y", pos.y - 16, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(label, "modulate:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(label.queue_free)


## 腕試し：見張りが見つける → 相手が左から来る → 勝てば逃げていき、負けても相手は満足して帰っていく（宿は何も失わない）
func _on_raid_changed(phase: String) -> void:
	var enemy: Dictionary = GameState.raid.get("enemy", {})
	var at := Vector2(_left + 20, _ground - 90)
	match phase:
		"warn":
			Sfx.play("taiko")
			_float_text("⚠ %s！" % enemy.get("name", "襲撃"), at, Color(1.0, 0.5, 0.4), 18, 3.0)
			for sp in _staff_sprites:   # 防衛の人は持ち場へ
				var tw = sp.get_meta("tween", null)
				if tw is Tween:
					tw.kill()
				_wander(sp)
		"wave":
			var wave := int(GameState.raid.get("wave", 0))
			for i in 2 + wave:
				_spawn_raider(enemy, 0.35 * i)
		"won", "clear":
			Sfx.play("chime")
			_float_text("守りきった！" if phase == "clear" else "撃退！", at, Color(0.7, 1.0, 0.6), 18 if phase == "clear" else 15, 2.5)
			_clear_raiders(true)
		"lost":
			_float_text("今回は相手の勝ち。いい稽古になった", at, Color(0.85, 0.85, 1.0), 14, 2.5)
			_clear_raiders(true)


func _spawn_raider(enemy: Dictionary, delay: float) -> void:
	var tex: String = enemy.get("sprite", "boar")
	var person := tex.begins_with("body_")
	var sp := _sprite(tex, PERSON_FRAMES if person else 1)
	if person:   # 人の相手は、顔をかくした頭をのせる
		var head := Sprite2D.new()
		head.texture = load(ART + "head_taro.png")
		head.hframes = 2
		head.centered = false
		sp.add_child(head)
	sp.modulate = enemy.get("tint", Color.WHITE)
	sp.position = Vector2(_left - 40, _ground - _size(sp).y)
	sp.visible = false
	add_child(sp)
	_raiders.append(sp)
	var target := _left + _rng.randf_range(20.0, 60.0)
	var tw := create_tween()
	sp.set_meta("tween", tw)
	tw.tween_interval(delay)
	tw.tween_callback(func(): sp.visible = true)
	if person:
		_walk(tw, sp, sp.position.x, target, 50.0)
	else:
		tw.tween_property(sp, "position:x", target, 1.2)
	for k in 4:   # 構えて、ぶつかる
		tw.tween_property(sp, "position:x", target + 8.0, 0.25)
		tw.tween_property(sp, "position:x", target, 0.25)


func _clear_raiders(fled: bool) -> void:
	for sp in _raiders:
		if not is_instance_valid(sp):
			continue
		var old = sp.get_meta("tween", null)
		if old is Tween:
			old.kill()
		var tw := create_tween()
		var to := _left - 60.0 if fled else _inn.position.x + _size(_inn).x * 0.6
		if fled:
			_set_flip(sp, true)
		tw.tween_property(sp, "position:x", to, 1.0)
		tw.parallel().tween_property(sp, "modulate:a", 0.0, 1.0)
		tw.tween_callback(sp.queue_free)
	_raiders.clear()


## 大繁盛：大きな文字と太鼓・鈴。終わったら「ありがとうございました」
func _on_bustle_changed(on: bool) -> void:
	var at := _inn.position + Vector2(_size(_inn).x * 0.2, -36)
	if on:
		Sfx.play("taiko", 2.0)
		Sfx.play("chime")
		var label := Label.new()
		label.add_theme_font_override("font", FONT)
		label.text = "大繁盛！"
		label.add_theme_font_size_override("font_size", 30)
		label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.3))
		label.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.05))
		label.add_theme_constant_override("outline_size", 8)
		label.position = at
		label.z_index = 12
		label.pivot_offset = Vector2(60, 20)
		add_child(label)
		label.scale = Vector2.ZERO
		var tw := create_tween()
		tw.tween_property(label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(2.2)
		tw.tween_property(label, "modulate:a", 0.0, 0.8)
		tw.tween_callback(label.queue_free)
		for i in 4:   # 景色の客もどっと出す
			_spawn_guest("", 0.4 * i, i % 2 == 0, i == 3)
	else:
		_float_text("ありがとうございました！", at + Vector2(0, 10), Color(1.0, 0.86, 0.5), 16, 2.5)


## ぽんっと出てくる（大きさ0から少し行き過ぎて戻る）
func _pop_in(sp: Node2D) -> void:
	var full := sp.scale
	sp.scale = Vector2.ZERO
	create_tween().tween_property(sp, "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_rewarded(amount: float) -> void:
	if amount < 1.0:
		return
	_float_text("+%s円" % _short(amount), Vector2(_area_x(0.45), _ground - 80), Color(1.0, 0.8, 0.25), 20)


## レベルが上がった従業員がぴょんと跳ねて「Lv UP!」
func _on_staff_leveled(member: Dictionary) -> void:
	var i := GameState.staff.find(member)
	if i < 0 or i >= _staff_sprites.size():
		return
	var sp := _staff_sprites[i]
	var y := sp.offset.y
	var tw := create_tween()
	tw.tween_property(sp, "offset:y", y - 4.0 * SCALE / sp.scale.y, 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "offset:y", y, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	_float_text("Lv UP!", sp.position + Vector2(-6, -22), Color(0.55, 0.95, 1.0), 14)


## 大きな数を短く（12,345 → 1.2万）
## 浮かぶお金の表示：小数点は出さない（1億からは「○億」、それより下は 12,345 のように）
func _short(v: float) -> String:
	if v >= 100000000.0:
		return "%d億" % int(v / 100000000.0)
	var s := str(int(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


# ---------------------------------------------------------------- 道具

## 従業員の絵：水彩の二頭身があればそれを。なければ役割の体の上に、その人の頭と、役割の帽子を重ねる
func _staff_sprite(member: Dictionary) -> Sprite2D:
	var sp := _staff_sprite_2d(member)
	sp.set_meta("vox", str(GameState.NAME_ART.get(member["name"], "")))   # 3D の景色で使うボクセル（art/vox/chibi/<名前>.vox）
	sp.set_meta("height_px", CHIBI_H)
	return sp


func _staff_sprite_2d(member: Dictionary) -> Sprite2D:
	var chibi_path := CHIBI + str(GameState.NAME_ART.get(member["name"], "")) + ".png"
	if ResourceLoader.exists(chibi_path):
		var sp := Sprite2D.new()
		sp.texture = load(chibi_path)
		sp.centered = false
		var s := CHIBI_H / float(sp.texture.get_height())
		sp.scale = Vector2(s, s)
		sp.set_meta("chibi", true)
		sp.set_meta("front", sp.texture)
		sp.set_meta("base_w", sp.texture.get_width())
		var base := chibi_path.get_basename()
		for side in ["left", "right"]:   # 横向きの絵（name_left / name_right）があれば、歩くときに使う
			if ResourceLoader.exists(base + "_" + side + ".png"):
				sp.set_meta("side_" + side, load(base + "_" + side + ".png"))
		return sp
	var art: Array = GameState.role_art(member["role"])
	var body := _sprite("body_" + art[0], PERSON_FRAMES)
	var head := Sprite2D.new()
	head.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # ドット絵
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


## 水彩の客：左右の横向きの絵と、あれば正面の絵（guest_<種類>.png）。子どもは小さめ
func _wc_guest(kind: String) -> Sprite2D:
	var sp := Sprite2D.new()
	var right: Texture2D = load(CHIBI + "guest_%s_right.png" % kind)
	sp.texture = right
	sp.centered = false
	var s := CHIBI_H * float(GUEST_WC.get(kind, 1.0)) / float(right.get_height())
	sp.scale = Vector2(s, s)
	sp.set_meta("chibi", true)
	sp.set_meta("base_w", right.get_width())
	sp.set_meta("side_right", right)
	sp.set_meta("side_left", load(CHIBI + "guest_%s_left.png" % kind))
	var front_path := CHIBI + "guest_%s.png" % kind
	if ResourceLoader.exists(front_path):   # 正面の絵があれば、止まったときは正面を向く
		var front: Texture2D = load(front_path)
		sp.set_meta("front", front)
		sp.set_meta("base_w", front.get_width())
	sp.set_meta("walk_scale", s)
	sp.set_meta("kind", kind)   # 同じ人が二人同時に出ないように（_guest_tex）
	sp.set_meta("vox", "guest_" + kind)   # 3D の景色で使うボクセル（art/vox/chibi/guest_<種類>.vox）
	sp.set_meta("height_px", CHIBI_H * float(GUEST_WC.get(kind, 1.0)))
	var bath_path := CHIBI + "guest_%s_bath.png" % kind
	if ResourceLoader.exists(bath_path):   # 湯につかった絵があれば、湯船ではそれを出す
		var bath: Texture2D = load(bath_path)
		sp.set_meta("bath", bath)
		sp.set_meta("bath_scale", CHIBI_H * float(GUEST_WC.get(kind, 1.0)) * BATH_H / float(bath.get_height()))
	return sp


## 左右の向き。重ねた絵（頭・帽子・装備）も一緒に向きを変える
func _set_flip(sp: Sprite2D, flip: bool) -> void:
	if not is_instance_valid(sp):
		return
	if sp.get_meta("chibi", false):   # 水彩の二頭身は、次のコマで向きの絵を選ぶ
		sp.set_meta("facing_left", flip)
		return
	sp.flip_h = flip
	for c in sp.get_children():
		if c is Sprite2D:
			c.flip_h = flip


func _sprite(tex_name: String, hframes := 1) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(ART + tex_name + ".png")
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # ドット絵
	sp.hframes = hframes
	sp.centered = false
	sp.scale = Vector2(SCALE, SCALE)
	return sp


## 人が歩くあたりの横位置（0〜1 → x）。宿の前から露天風呂の端まで
## 従業員が行ったり来たりする横位置：配置された施設のそば（見張りは雇用所と宿のあいだ、裏方はどこでも）
func _post_x(sp: Sprite2D) -> float:
	var i := _staff_sprites.find(sp)
	var post := ""
	if i >= 0 and i < GameState.staff.size():
		post = str(GameState.staff[i].get("post", ""))
	var t := _rng.randf()
	match post:
		"bath":
			return _water_x(t)
		"food", "stay":
			return _inn.position.x + _size(_inn).x * lerpf(0.15, 0.9, t)
		"shop":
			return _shop.position.x + _size(_shop).x * lerpf(0.0, 0.8, t)
		"guard":
			return lerpf(_left + 10.0, _inn.position.x + 20.0, t)
		"defense":
			if not GameState.raid.is_empty():   # 襲撃の最中は、景色の左端で構える
				return lerpf(_left + 70.0, _left + 110.0, t)
			return lerpf(_left + 30.0, _inn.position.x + 40.0, t)
	return _area_x(t)


func _area_x(t: float) -> float:
	var x0 := _left + INN_X + 8
	var x1 := _left + WIDTH - 40
	return lerpf(x0, x1, t)
