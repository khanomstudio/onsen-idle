extends RefCounted
## 従業員ひとりひとりの技（宿のスキルツリーとは別）。GameState から使うデータ置き場。
##
## 役割ごとに、枝分かれする木の形をしている（全部で7つ）。
##
##                 ┌ 腕前 ─┬ 名人
##   〜の心得 ─┤       └ 評判
##                 └ 見て覚える ─┬ その役割ならではの技1
##                               └ その役割ならではの技2
##
## 1つ前（親）の技を覚えると、その先の技が覚えられる。
## 覚えるには「技ポイント」を使う。技ポイントはその従業員がレベルを1つ上げるたびに1つ増える
## （Lv1 は 0、Lv2 で 1、Lv5 で 4 …）。ポイントは従業員ごとで、ほかの人には渡せない。
##
## effect のキー
##   power        本人の働き（役割の効果）+割合
##   xp           本人の育つ速さ +割合
##   rating       本人の役割の評価（Roles の rating）+値
##   guest_reward / event_gap / drill_speed / feed_discount / chase_reward / cost_discount /
##   team_xp / offline_hours  宿全体に効く（GameState.bonus）
##   guard        この動物が来たら自動で追い払う（動物idの配列）

const Roles := preload("res://scripts/roles.gd")

const RATING_NAME := {"inn": "宿", "onsen": "温泉", "food": "料理"}

static var _trees := {}


## 役割の技の木（7つ）。id は「役割の art_枝」の形（例 desk_r, desk_a1）
static func tree(role: String) -> Array:
	if _trees.has(role):
		return _trees[role]
	var def := Roles.get_def(role)
	if def.is_empty():
		return []
	var art: String = def["art"]
	var rating_name: String = RATING_NAME.get(def["rating"], "")
	var sp: Array = def["specials"]
	var list := [
		{"id": art + "_r", "parent": "", "name": role + "の心得", "desc": "本人の働き +20%", "cost": 1, "effect": {"power": 0.20}},
		{"id": art + "_a", "parent": art + "_r", "name": "腕前", "desc": "本人の働き +30%", "cost": 2, "effect": {"power": 0.30}},
		{"id": art + "_a1", "parent": art + "_a", "name": "名人", "desc": "本人の働き +50%", "cost": 3, "effect": {"power": 0.50}},
		{"id": art + "_a2", "parent": art + "_a", "name": "評判", "desc": "%sの評価 +10" % rating_name, "cost": 3, "effect": {"rating": 10}},
		{"id": art + "_b", "parent": art + "_r", "name": "見て覚える", "desc": "本人の育つ速さ +30%", "cost": 2, "effect": {"xp": 0.30}},
		{"id": art + "_b1", "parent": art + "_b", "name": sp[0]["name"], "desc": sp[0]["desc"], "cost": 3, "effect": sp[0]["effect"]},
		{"id": art + "_b2", "parent": art + "_b", "name": sp[1]["name"], "desc": sp[1]["desc"], "cost": 3, "effect": sp[1]["effect"]},
	]
	_trees[role] = list
	return list


static func get_def(id: String) -> Dictionary:
	for role in Roles.names():
		for d in tree(role):
			if d["id"] == id:
				return d
	return {}


## 1つ前（親）の技。最初の技なら空文字
static func prerequisite(_role: String, id: String) -> String:
	return get_def(id).get("parent", "")


## この技の次の技たち
static func children(role: String, id: String) -> Array:
	return tree(role).filter(func(d): return d["parent"] == id)


## 従業員が覚えた技の、ある効果の合計（guard は除く）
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
