extends RefCounted
## スキルツリーの定義。GameState から使う（自動読み込みではなく、ただのデータ置き場）。
##
## 4つの枝（経営・施設・おもてなし・自動化）に5つずつ。上から順に覚える。
## 覚えるには「評判ポイント」を使う。評判は、これまでに稼いだ合計額が
## 100円 → 250円 → 625円 …（2.5倍ずつ）に届くたびに1ポイント増える。
##
## effect のキー
##   income        収入 +割合
##   bath_discount 湯船の値段 −割合
##   staff_slots   雇える人数 +人
##   guest_reward  客の報酬 +割合
##   event_gap     イベントの間隔 −割合（よく起きる）
##   feed_discount 餌代 −割合
##   drill_speed   採掘の速さ +割合
##   offline_hours 留守中に進む上限 +時間
##   auto_welcome  客を自動でおもてなし（1 で有効）
##   auto_chase    クマ以外の動物を自動で追い払う（1 で有効）

const BRANCHES := ["経営", "施設", "おもてなし", "自動化"]

const TREE := [
	# 経営
	{"id": "biz1", "branch": "経営", "name": "呼び込み", "desc": "収入 +10%", "cost": 1, "effect": {"income": 0.10}},
	{"id": "biz2", "branch": "経営", "name": "口コミ", "desc": "収入 +10%", "cost": 2, "effect": {"income": 0.10}},
	{"id": "biz3", "branch": "経営", "name": "看板", "desc": "収入 +15%", "cost": 3, "effect": {"income": 0.15}},
	{"id": "biz4", "branch": "経営", "name": "旅行雑誌", "desc": "収入 +15%", "cost": 4, "effect": {"income": 0.15}},
	{"id": "biz5", "branch": "経営", "name": "老舗の風格", "desc": "収入 +25%", "cost": 5, "effect": {"income": 0.25}},
	# 施設
	{"id": "fac1", "branch": "施設", "name": "大工の知り合い", "desc": "湯の質を上げる値段 −5%", "cost": 1, "effect": {"bath_discount": 0.05}},
	{"id": "fac2", "branch": "施設", "name": "檜の湯船", "desc": "湯の質を上げる値段 −5%", "cost": 2, "effect": {"bath_discount": 0.05}},
	{"id": "fac3", "branch": "施設", "name": "離れ", "desc": "雇える人数 +1", "cost": 3, "effect": {"staff_slots": 1}},
	{"id": "fac4", "branch": "施設", "name": "露天風呂", "desc": "湯の質を上げる値段 −10%", "cost": 4, "effect": {"bath_discount": 0.10}},
	{"id": "fac5", "branch": "施設", "name": "大浴場", "desc": "雇える人数 +2", "cost": 5, "effect": {"staff_slots": 2}},
	# おもてなし
	{"id": "hos1", "branch": "おもてなし", "name": "笑顔", "desc": "客の報酬 +25%", "cost": 1, "effect": {"guest_reward": 0.25}},
	{"id": "hos2", "branch": "おもてなし", "name": "名物料理", "desc": "客の報酬 +25%", "cost": 2, "effect": {"guest_reward": 0.25}},
	{"id": "hos3", "branch": "おもてなし", "name": "宣伝", "desc": "イベントが20%よく起きる", "cost": 3, "effect": {"event_gap": 0.20}},
	{"id": "hos4", "branch": "おもてなし", "name": "動物好き", "desc": "餌代 −50%", "cost": 4, "effect": {"feed_discount": 0.50}},
	{"id": "hos5", "branch": "おもてなし", "name": "看板娘", "desc": "客を自動でおもてなし", "cost": 5, "effect": {"auto_welcome": 1}},
	# 自動化
	{"id": "aut1", "branch": "自動化", "name": "新しいドリル", "desc": "採掘 +20%", "cost": 1, "effect": {"drill_speed": 0.20}},
	{"id": "aut2", "branch": "自動化", "name": "掘削班", "desc": "採掘 +30%", "cost": 2, "effect": {"drill_speed": 0.30}},
	{"id": "aut3", "branch": "自動化", "name": "見張り小屋", "desc": "クマ以外の動物を自動で追い払う", "cost": 3, "effect": {"auto_chase": 1}},
	{"id": "aut4", "branch": "自動化", "name": "夜間採掘", "desc": "採掘 +50%", "cost": 4, "effect": {"drill_speed": 0.50}},
	{"id": "aut5", "branch": "自動化", "name": "交代制", "desc": "留守中に進む上限 +8時間", "cost": 5, "effect": {"offline_hours": 8}},
]

const REP_BASE := 100.0
const REP_GROWTH := 2.5


static func get_def(id: String) -> Dictionary:
	for d in TREE:
		if d["id"] == id:
			return d
	return {}


static func in_branch(branch: String) -> Array:
	return TREE.filter(func(d): return d["branch"] == branch)


## そのスキルの1つ前（同じ枝の上の段）。最初の段なら空文字
static func prerequisite(id: String) -> String:
	var def := get_def(id)
	var list := in_branch(def["branch"])
	var i := list.find(def)
	return "" if i <= 0 else list[i - 1]["id"]


## 稼いだ合計額から、これまでにもらった評判ポイントの数
static func reputation_for(total_earned: float) -> int:
	if total_earned < REP_BASE:
		return 0
	return int(floor(log(total_earned / REP_BASE) / log(REP_GROWTH))) + 1


## 次の評判ポイントがもらえる合計額
static func next_reputation_at(total_earned: float) -> float:
	return REP_BASE * pow(REP_GROWTH, reputation_for(total_earned))
