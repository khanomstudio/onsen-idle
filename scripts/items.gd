extends RefCounted
## アイテム（従業員に1つ装備できる）の定義。GameState から使う。
##
## 手に入れ方：客をおもてなしする（40%）、動物を追い払う（30%）、源泉を掘り当てる（必ず1つ）。
##
## effect のキー
##   xp      経験値のたまる速さ +割合
##   role    その人の役割の効果 +割合（受付なら毎秒の収入、湯番なら湯船の収入、料理人なら全体の倍率）
##   income  宿全体の収入 +割合
##
## ランクと強化
##   1つ1つのアイテムは「ランク」（並・上・特上・極・伝説）と「強化」（+0〜+5）を持つ。
##   持ち物や装備では "id|ランク|強化" の形の文字（キー）で区別する（例 "happi|1|3" = 上・法被+3）。
##   効き目 = 元の効き目 ×（1 + ランク×0.5）×（1 + 強化×0.1）
##   強化：お金を払って +1。+3 までは必ず成功、その先は成功しにくい（失敗してもアイテムは無くならない）
##   合成：同じアイテム・同じランクを3つ集めると、1つ上のランク（+0）になる。伝説は合成でしか作れない

const LIST := [
	{"id": "tenugui", "name": "手ぬぐい", "desc": "経験値 +20%", "rarity": 0, "effect": {"xp": 0.20}},
	{"id": "happi", "name": "法被", "desc": "役割の効果 +20%", "rarity": 0, "effect": {"role": 0.20}},
	{"id": "geta", "name": "下駄", "desc": "経験値 +35%", "rarity": 1, "effect": {"xp": 0.35}},
	{"id": "apron", "name": "名入りの前掛け", "desc": "役割の効果 +35%", "rarity": 1, "effect": {"role": 0.35}},
	{"id": "omamori", "name": "招き猫のお守り", "desc": "宿全体の収入 +3%", "rarity": 2, "effect": {"income": 0.03}},
	{"id": "yudama", "name": "金の湯玉", "desc": "役割の効果 +50%・経験値 +50%", "rarity": 2, "effect": {"role": 0.50, "xp": 0.50}},
	# 遠征の装備（遠征でだけ手に入る）
	{"id": "bokutou", "name": "木刀", "desc": "遠征の攻撃 +30%", "rarity": 1, "effect": {"attack": 0.30}, "quest": true},
	{"id": "kusari", "name": "鎖かたびら", "desc": "遠征の守り +30%", "rarity": 1, "effect": {"defense": 0.30}, "quest": true},
	{"id": "tsuruhashi", "name": "つるはし", "desc": "遠征の掘る力 +30%", "rarity": 1, "effect": {"dig": 0.30}, "quest": true},
]

# 出やすさ（rarity 0 / 1 / 2）
const WEIGHTS := [6, 3, 1]

const GRADES := ["並", "上", "特上", "極", "伝説"]
const GRADE_COLORS := [Color(0.9, 0.86, 0.8), Color(0.6, 0.9, 0.55), Color(1.0, 0.8, 0.3), Color(1.0, 0.68, 0.25), Color(1.0, 0.9, 0.45)]   # 特上から上は金色（特別な品）
const GOLD_FROM := 2   # このランクから上は「特別な品」：お土産屋の和紙の札でも金色で目立たせる
const GRADE_DROP := [60, 28, 10, 2]          # 手に入るときのランクの出やすさ（伝説は出ない）
const MAX_PLUS := 5
const PLUS_SUCCESS := [1.0, 1.0, 1.0, 0.8, 0.6]   # +0→+1 … +4→+5 の成功率
const ENHANCE_BASE := [300, 800, 2500]       # 強化の値段のもと（rarity ごと）
const COMBINE_COUNT := 3


static func make_key(id: String, grade: int = 0, plus: int = 0) -> String:
	return "%s|%d|%d" % [id, grade, plus]


## キーを {id, grade, plus} に分ける。古いセーブの "happi" だけのものは 並+0
static func parse(key: String) -> Dictionary:
	var parts := key.split("|")
	return {
		"id": parts[0],
		"grade": clampi(int(parts[1]), 0, GRADES.size() - 1) if parts.size() > 1 else 0,
		"plus": clampi(int(parts[2]), 0, MAX_PLUS) if parts.size() > 2 else 0,
	}


static func normalize(key: String) -> String:
	var p := parse(key)
	return make_key(p["id"], p["grade"], p["plus"])


static func multiplier(key: String) -> float:
	var p := parse(key)
	return (1.0 + 0.5 * p["grade"]) * (1.0 + 0.1 * p["plus"])


## 表示名（例「上・法被+3」）
static func display_name(key: String) -> String:
	var p := parse(key)
	var def := get_def(key)
	if def.is_empty():
		return ""
	return "%s・%s%s" % [GRADES[p["grade"]], def["name"], "+%d" % p["plus"] if p["plus"] > 0 else ""]


## 効き目の説明（ランクと強化を掛けた数字）
static func describe(key: String) -> String:
	var def := get_def(key)
	var m := multiplier(key)
	var parts := []
	var names := {"xp": "経験値", "role": "役割の効果", "income": "宿全体の収入", "attack": "攻撃", "defense": "守り", "dig": "掘る力"}
	for k in def.get("effect", {}):
		parts.append("%s +%d%%" % [names.get(k, k), int(round(float(def["effect"][k]) * m * 100.0))])
	return "・".join(parts)


static func enhance_cost(key: String) -> int:
	var p := parse(key)
	var def := get_def(key)
	return int(ENHANCE_BASE[int(def.get("rarity", 0))] * pow(p["plus"] + 1, 2) * (1 + p["grade"]))


static func roll_grade(rng: RandomNumberGenerator) -> int:
	var total := 0
	for w in GRADE_DROP:
		total += w
	var r := rng.randi_range(1, total)
	for g in GRADE_DROP.size():
		r -= GRADE_DROP[g]
		if r <= 0:
			return g
	return 0


## アイテムの定義（キーでも id でもよい）
static func get_def(key: String) -> Dictionary:
	var id := key.get_slice("|", 0)
	for d in LIST:
		if d["id"] == id:
			return d
	return {}


## 効き目（ランクと強化を掛けたもの）
static func effect(item_key: String, key: String) -> float:
	if item_key == "":
		return 0.0
	return float(get_def(item_key).get("effect", {}).get(key, 0.0)) * multiplier(item_key)


## ふつうに手に入るアイテムを1つ選ぶ（遠征の装備は quest=true のときだけ）
static func roll(rng: RandomNumberGenerator, quest: bool = false) -> String:
	var pool := LIST.filter(func(d): return d.get("quest", false) == quest)
	var total := 0
	for d in pool:
		total += WEIGHTS[d["rarity"]]
	var r := rng.randi_range(1, total)
	for d in pool:
		r -= WEIGHTS[d["rarity"]]
		if r <= 0:
			return d["id"]
	return LIST[0]["id"]
