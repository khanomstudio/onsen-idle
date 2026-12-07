extends RefCounted
## アイテム（従業員に1つ装備できる）の定義。GameState から使う。
##
## 手に入れ方：客をおもてなしする（40%）、動物を追い払う（30%）、源泉を掘り当てる（必ず1つ）。
##
## effect のキー
##   xp      経験値のたまる速さ +割合
##   role    その人の役割の効果 +割合（受付なら毎秒の収入、湯番なら湯船の収入、料理人なら全体の倍率）
##   income  宿全体の収入 +割合

const LIST := [
	{"id": "tenugui", "name": "手ぬぐい", "desc": "経験値 +20%", "rarity": 0, "effect": {"xp": 0.20}},
	{"id": "happi", "name": "法被", "desc": "役割の効果 +20%", "rarity": 0, "effect": {"role": 0.20}},
	{"id": "geta", "name": "下駄", "desc": "経験値 +35%", "rarity": 1, "effect": {"xp": 0.35}},
	{"id": "apron", "name": "名入りの前掛け", "desc": "役割の効果 +35%", "rarity": 1, "effect": {"role": 0.35}},
	{"id": "omamori", "name": "招き猫のお守り", "desc": "宿全体の収入 +3%", "rarity": 2, "effect": {"income": 0.03}},
	{"id": "yudama", "name": "金の湯玉", "desc": "役割の効果 +50%・経験値 +50%", "rarity": 2, "effect": {"role": 0.50, "xp": 0.50}},
]

# 出やすさ（rarity 0 / 1 / 2）
const WEIGHTS := [6, 3, 1]


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}


static func effect(id: String, key: String) -> float:
	return float(get_def(id).get("effect", {}).get(key, 0.0))


static func roll(rng: RandomNumberGenerator) -> String:
	var total := 0
	for d in LIST:
		total += WEIGHTS[d["rarity"]]
	var r := rng.randi_range(1, total)
	for d in LIST:
		r -= WEIGHTS[d["rarity"]]
		if r <= 0:
			return d["id"]
	return LIST[0]["id"]
