extends RefCounted
## 湯のブレンドと、湯の勢い・復活祭の決まりごと。
## ブレンド：その代に掘り当てた源泉を2つか3つ混ぜる。レシピに当たれば名前つきの湯になり、図鑑に載る（代を越えて残る）。
##   外れても「名もなき湯」として少しだけ効く。混ぜた湯は1つだけ使え、混ぜ直すと入れ替わる。
## 湯の勢い：客が湯を使うほど少しずつ下がり、入浴料が減る（最低 MIN まで。止まることはない）。
##   休ませる（しばらく入浴料が入らない）か、掘り直す（お金）で戻る。勢いが落ちてから全快すると復活祭。

# 効果の種類
#   income：収入 +%  visit：客の来る頻度 +%  rating_onsen：温泉の評価 +  xp：従業員の経験値 +%
#   drill_speed：採掘の速さ +%  vigor_keep：湯の勢いが落ちにくい（減り方 -%）
const RECIPES := {
	"simple+soda": {"name": "さわやか湯", "effect": "visit", "value": 0.10, "line": "しゅわっと軽い。湯上がりに散歩したくなる"},
	"simple+sulfur": {"name": "やわらぎ硫黄", "effect": "income", "value": 0.06, "line": "硫黄のにおいが丸くなって、だれでも入りやすい"},
	"simple+nigori": {"name": "絹の湯", "effect": "rating_onsen", "value": 10.0, "line": "肌ざわりが絹のよう"},
	"simple+kinsen": {"name": "こがね湯", "effect": "income", "value": 0.10, "line": "うすい金色。縁起がいいと評判"},
	"soda+nigori": {"name": "雪見の湯", "effect": "xp", "value": 0.15, "line": "白い湯に泡がのぼる。ぼんやり考えごとがはかどる"},
	"soda+kinsen": {"name": "黄金の泡湯", "effect": "drill_speed", "value": 0.20, "line": "掘り手が入ると、なぜか次の泉が近く感じる"},
	"sulfur+nigori": {"name": "湯治の白湯", "effect": "vigor_keep", "value": 0.40, "line": "濃くて長持ちする湯"},
	"nigori+kinsen": {"name": "月光の湯", "effect": "income", "value": 0.12, "line": "夜になると、ほのかに光って見える"},
	"simple+soda+sulfur": {"name": "三つ湯", "effect": "income", "value": 0.08, "line": "はじまりの三つの泉を合わせた湯"},
	"simple+soda+kinsen": {"name": "福の湯", "effect": "visit", "value": 0.12, "line": "入ると良いことがある、と噂が立つ"},
	"simple+sulfur+nigori": {"name": "山里の湯", "effect": "vigor_keep", "value": 0.50, "line": "ひなびた山の宿の味"},
	"simple+nigori+kinsen": {"name": "錦の湯", "effect": "rating_onsen", "value": 20.0, "line": "白と金がまだらに混ざる、目にも楽しい湯"},
	"soda+sulfur+nigori": {"name": "霧の湯", "effect": "xp", "value": 0.25, "line": "湯けむりが濃く、霧の中にいるよう"},
	"sulfur+nigori+kinsen": {"name": "秘湯・三彩", "effect": "income", "value": 0.18, "line": "三つの名湯の色が重なる、幻の湯"},
}
# レシピに当たらなかったとき
## 混ぜられる泉（RECIPES に出てくるもの）
const BASE := ["simple", "soda", "sulfur", "nigori", "kinsen"]
const NAMELESS := {"name": "名もなき湯", "effect": "income", "value": 0.02, "line": "とくに名前はないが、悪くない"}
const EFFECT_TEXT := {
	"income": "収入 +%d%%", "visit": "客がよく来る +%d%%", "rating_onsen": "温泉の評価 +%d",
	"xp": "従業員の経験値 +%d%%", "drill_speed": "採掘が速い +%d%%", "vigor_keep": "湯の勢いが落ちにくい -%d%%",
}
const COST_SHARE := 0.5   # 混ぜる値段：材料の源泉の採掘費 × これ

# 湯の勢い
const VIGOR_MIN := 0.7          # ここより下がらない
const VIGOR_USE := 0.0012       # 客が1組湯を使うたびに下がる量
const VIGOR_REGEN := 0.0001     # ふだんから1秒に戻る量
const REST_REGEN := 0.006       # 休ませている間に1秒に戻る量（7割から1分ほどで全快）
const REDIG_SEC := 45.0         # 掘り直す値段：収入の目安のこの秒数ぶん
const FESTIVAL_BELOW := 0.85    # ここより落ちてから全快すると復活祭
const AUTO_REST_AT := 0.75      # オートで休ませる勢い

# 復活祭（4種類。1つがランダムに起きる）
const FESTIVAL_SEC := 90.0
const FESTIVALS := [
	{"id": "matsuri", "name": "湯開き祭り", "desc": "収入 ×1.5", "line": "湯が戻ったお祝いに、屋台が並んだ"},
	{"id": "odori", "name": "湯けむり踊り", "desc": "客が2倍来る", "line": "湯けむりの中で踊りの輪ができた。客がどんどん集まってくる"},
	{"id": "kagura", "name": "湯守の神楽", "desc": "従業員の経験値 ×2", "line": "従業員が湯の神さまに神楽を奉納した。身が引きしまる"},
	{"id": "mikoshi", "name": "湯の神輿", "desc": "ご祝儀（収入2分ぶん）", "line": "湯の神輿が村をまわり、ご祝儀が集まった"},
]


## 源泉の id の並び（SPRINGS の順）から、ブレンドの鍵を作る
static func key_of(ids: Array, order: Array) -> String:
	var sorted := []
	for id in order:
		if ids.has(id):
			sorted.append(id)
	return "+".join(sorted)


## 鍵 → ブレンドの中身（当たらなければ名もなき湯）
static func get_def(key: String) -> Dictionary:
	return RECIPES.get(key, NAMELESS)


static func is_named(key: String) -> bool:
	return RECIPES.has(key)


static func effect_text(def: Dictionary) -> String:
	var v := float(def["value"])
	var n := int(round(v)) if def["effect"] == "rating_onsen" else int(round(v * 100.0))
	return EFFECT_TEXT[def["effect"]] % n


static func festival_def(id: String) -> Dictionary:
	for f in FESTIVALS:
		if f["id"] == id:
			return f
	return {}
