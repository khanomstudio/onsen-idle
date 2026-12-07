extends RefCounted
## 宿の方針と名物料理の決まりごと。
## 宿の方針：★2で選べる。選んだ方針の噂が広まりやすくなり（噂の点数 ×RUMOR_BOOST）、小さな効果がつく。
##   1回目は無料、変えるときは収入 CHANGE_SEC 秒ぶん。その代だけ（代替わりで選び直し）。
## 名物料理：台所をはじめて広げたときに、3つの候補から1つ選ぶ。その代だけ。

const UNLOCK_STARS := 2
const RUMOR_BOOST := 1.5
const CHANGE_SEC := 120.0

# effect の種類
#   pay_<施設>：その施設の支払い +%（bath / food / stay / shop）
#   xp：従業員の経験値 +%  drill_speed：採掘 +%  nerve：動物を追い払ったご褒美 +%  rating_food：料理の評価 +
const POLICIES := [
	{"id": "onsen", "name": "湯治の宿", "effect": "pay_bath", "value": 0.10, "desc": "湯の噂が広まりやすい。入浴料 +10%"},
	{"id": "food", "name": "食の宿", "effect": "pay_food", "value": 0.15, "desc": "料理の噂が広まりやすい。お食事 +15%"},
	{"id": "inn", "name": "くつろぎの宿", "effect": "pay_stay", "value": 0.15, "desc": "居心地の噂が広まりやすい。宿泊 +15%"},
	{"id": "staff", "name": "人情の宿", "effect": "xp", "value": 0.10, "desc": "人の噂が広まりやすい。従業員の経験値 +10%"},
	{"id": "dig", "name": "掘り屋の宿", "effect": "drill_speed", "value": 0.20, "desc": "掘る噂が広まりやすい。採掘 +20%"},
	{"id": "guard", "name": "用心棒の宿", "effect": "nerve", "value": 0.20, "desc": "用心棒の噂が広まりやすい。動物を追い払ったご褒美 +20%"},
]

const DISHES := [
	{"id": "manju", "name": "温泉まんじゅう", "effect": "pay_shop", "value": 0.30, "desc": "お土産 +30%", "line": "湯気で蒸した、ほかほかのまんじゅう"},
	{"id": "irori", "name": "囲炉裏料理", "effect": "pay_food", "value": 0.15, "desc": "お食事 +15%", "line": "炉端で焼く串と鍋。話がはずむ"},
	{"id": "kyodo", "name": "山里の郷土料理", "effect": "rating_food", "value": 12.0, "desc": "料理の評価 +12", "line": "山菜と川魚の、その土地ならではの膳"},
	{"id": "tamago", "name": "温泉たまご", "effect": "pay_bath", "value": 0.08, "desc": "入浴料 +8%", "line": "源泉でゆでた、とろりとした卵"},
	{"id": "kamameshi", "name": "釜めし", "effect": "pay_stay", "value": 0.15, "desc": "宿泊 +15%", "line": "一人ずつの釜で炊く。泊まりの客に評判"},
	{"id": "sake", "name": "地酒と肴", "effect": "xp", "value": 0.10, "desc": "従業員の経験値 +10%", "line": "仕事終わりの一杯で、明日もがんばれる"},
]


static func policy_def(id: String) -> Dictionary:
	for p in POLICIES:
		if p["id"] == id:
			return p
	return {}


static func dish_def(id: String) -> Dictionary:
	for d in DISHES:
		if d["id"] == id:
			return d
	return {}
