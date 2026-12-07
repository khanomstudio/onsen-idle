extends RefCounted
## 従業員ひとりひとりのスキル（宿のスキルツリーとは別）。GameState から使うデータ置き場。
##
## 役割（受付・湯番・料理人）ごとに2つの枝、3段ずつ。上から順に覚える。
## 覚えるには「技ポイント」を使う。技ポイントはその従業員がレベルを1つ上げるたびに1つ増える
## （Lv1 は 0、Lv2 で 1、Lv5 で 4 …）。ポイントは従業員ごとで、ほかの人には渡せない。
##
## effect のキー
##   power        本人の働き（役割の効果）+割合
##   xp           本人の育つ速さ +割合
##   rating       本人の役割の評価（受付→宿、湯番→温泉、料理人→料理）+値
##   guest_reward 客の報酬 +割合（宿全体）
##   event_gap    イベントの間隔 −割合（宿全体）
##   drill_speed  採掘の速さ +割合（宿全体）
##   feed_discount 餌代 −割合（宿全体）
##   chase_reward 動物を追い払ったご褒美 +割合（宿全体）
##   guard        この動物が来たら自動で追い払う（動物idの配列）

const TREES := {
	"受付": [
		{"id": "d_a1", "branch": "接客", "name": "笑顔の出迎え", "desc": "本人の働き +30%", "cost": 1, "effect": {"power": 0.30}},
		{"id": "d_a2", "branch": "接客", "name": "名前を覚える", "desc": "客の報酬 +15%", "cost": 2, "effect": {"guest_reward": 0.15}},
		{"id": "d_a3", "branch": "接客", "name": "女将の心得", "desc": "宿の評価 +10", "cost": 3, "effect": {"rating": 10}},
		{"id": "d_b1", "branch": "段取り", "name": "予約帳", "desc": "イベントが5%よく起きる", "cost": 1, "effect": {"event_gap": 0.05}},
		{"id": "d_b2", "branch": "段取り", "name": "見て覚える", "desc": "本人の育つ速さ +30%", "cost": 2, "effect": {"xp": 0.30}},
		{"id": "d_b3", "branch": "段取り", "name": "看板受付", "desc": "本人の働き +50%", "cost": 3, "effect": {"power": 0.50}},
	],
	"湯番": [
		{"id": "b_a1", "branch": "湯守", "name": "湯加減", "desc": "本人の働き +30%", "cost": 1, "effect": {"power": 0.30}},
		{"id": "b_a2", "branch": "湯守", "name": "源泉の目利き", "desc": "採掘 +15%", "cost": 2, "effect": {"drill_speed": 0.15}},
		{"id": "b_a3", "branch": "湯守", "name": "名湯守", "desc": "温泉の評価 +10", "cost": 3, "effect": {"rating": 10}},
		{"id": "b_b1", "branch": "見張り", "name": "追い払い上手", "desc": "動物のご褒美 +50%", "cost": 1, "effect": {"chase_reward": 0.50}},
		{"id": "b_b2", "branch": "見張り", "name": "見張り番", "desc": "サルとタヌキを自動で追い払う", "cost": 2, "effect": {"guard": ["monkey", "tanuki"]}},
		{"id": "b_b3", "branch": "見張り", "name": "山の主", "desc": "イノシシも自動で追い払う", "cost": 3, "effect": {"guard": ["boar"]}},
	],
	"料理人": [
		{"id": "c_a1", "branch": "包丁", "name": "包丁さばき", "desc": "本人の働き +30%", "cost": 1, "effect": {"power": 0.30}},
		{"id": "c_a2", "branch": "包丁", "name": "名物料理", "desc": "料理の評価 +10", "cost": 2, "effect": {"rating": 10}},
		{"id": "c_a3", "branch": "包丁", "name": "板長", "desc": "本人の働き +50%", "cost": 3, "effect": {"power": 0.50}},
		{"id": "c_b1", "branch": "まかない", "name": "残り物の工夫", "desc": "餌代 −25%", "cost": 1, "effect": {"feed_discount": 0.25}},
		{"id": "c_b2", "branch": "まかない", "name": "仕込み上手", "desc": "客の報酬 +15%", "cost": 2, "effect": {"guest_reward": 0.15}},
		{"id": "c_b3", "branch": "まかない", "name": "味見係", "desc": "本人の育つ速さ +30%", "cost": 3, "effect": {"xp": 0.30}},
	],
}


static func tree(role: String) -> Array:
	return TREES.get(role, [])


static func branches(role: String) -> Array:
	var out := []
	for d in tree(role):
		if not out.has(d["branch"]):
			out.append(d["branch"])
	return out


static func in_branch(role: String, branch: String) -> Array:
	return tree(role).filter(func(d): return d["branch"] == branch)


static func get_def(id: String) -> Dictionary:
	for role in TREES:
		for d in TREES[role]:
			if d["id"] == id:
				return d
	return {}


## 同じ枝の1つ上の段。最初の段なら空文字
static func prerequisite(role: String, id: String) -> String:
	var def := get_def(id)
	var list := in_branch(role, def.get("branch", ""))
	var i := list.find(def)
	return "" if i <= 0 else list[i - 1]["id"]


## 従業員が覚えたスキルの、ある効果の合計（guard は除く）
static func member_sum(member: Dictionary, key: String) -> float:
	var total := 0.0
	for id in member.get("skills", []):
		var v = get_def(id).get("effect", {}).get(key, 0.0)
		if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
			total += float(v)
	return total


static func points_total(member: Dictionary) -> int:
	return maxi(0, int(member["level"]) - 1)


static func points_spent(member: Dictionary) -> int:
	var n := 0
	for id in member.get("skills", []):
		n += int(get_def(id).get("cost", 0))
	return n


static func points_free(member: Dictionary) -> int:
	return points_total(member) - points_spent(member)
