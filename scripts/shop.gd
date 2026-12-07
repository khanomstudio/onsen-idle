extends RefCounted
## お土産屋：客がお土産を買う所（お土産の収入はいままでどおり）で、従業員の装備も仕入れて売っている。
## どのジャンルを仕入れるかを選ぶと、次の仕入れからそのジャンルの品が棚に並ぶ。
## 棚は STOCK 個。RESTOCK_SEC ごとに入れ替わる。待たずに仕入れ直すこともできる（お金がかかる）。
## 値段は「いまの毎秒の収入 × 秒数」と「最低の値段」の大きいほう。ランクが上がるほど高い。

const STOCK := 3
const RESTOCK_SEC := 600.0

const GENRES := [
	{"id": "omotenashi", "name": "おもてなし", "desc": "役割の効果が上がる品（法被・前掛けなど）", "items": ["happi", "apron", "yudama"]},
	{"id": "shugyo", "name": "修行", "desc": "経験値がたまりやすくなる品（手ぬぐい・下駄など）", "items": ["tenugui", "geta", "yudama"]},
	{"id": "engi", "name": "縁起物", "desc": "宿全体の収入が上がる品（お守りなど）", "items": ["omamori", "yudama"]},
	{"id": "ensei", "name": "遠征", "desc": "遠征で使う装備（木刀・鎖かたびら・つるはし）", "items": ["bokutou", "kusari", "tsuruhashi"]},
]
const DEFAULT_GENRE := "omotenashi"

# rarity ごと：値段の最低（円）と、毎秒の収入の何秒ぶんか
const PRICE_MIN := [300, 1000, 4000]
const PRICE_SEC := [90.0, 300.0, 1000.0]
const RESTOCK_PRICE_SEC := 60.0     # 待たずに仕入れ直す値段（毎秒の収入の何秒ぶんか、最低 100円）
# 棚に並ぶランクの出やすさ（並・上・特上・極）
const GRADE_STOCK := [55, 32, 11, 2]


static func get_genre(id: String) -> Dictionary:
	for g in GENRES:
		if g["id"] == id:
			return g
	return {}


static func price(def: Dictionary, grade: int, rate: float) -> int:
	var r := int(def.get("rarity", 0))
	return int(maxf(PRICE_MIN[r], rate * PRICE_SEC[r]) * (1.0 + grade))


static func restock_price(rate: float) -> int:
	return int(maxf(100.0, rate * RESTOCK_PRICE_SEC))


static func roll_grade(rng: RandomNumberGenerator) -> int:
	var total := 0
	for w in GRADE_STOCK:
		total += w
	var r := rng.randi_range(1, total)
	for g in GRADE_STOCK.size():
		r -= GRADE_STOCK[g]
		if r <= 0:
			return g
	return 0
