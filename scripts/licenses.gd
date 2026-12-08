extends RefCounted
## 従業員の資格（架空のもの）。勉強して取ると、ずっと効くバフになる。上級職への転職に要るものもある。
##
## ふつうの資格は 3級 → 2級 → 1級 の3段。下の級を持っていると上の級が受けられる。
## 効き目は 3級を1として、2級 ×2、1級 ×3.5（同じ資格の級は重ならず、一番上の級だけ効く）。
## レア資格は、決まった1級を2つと、高い能力がそろったときだけ受けられる。効き目がとても大きい。
##
## 勉強にはお金と時間（現実の時間、留守中も進む）がかかる。知恵が高いほど早く終わる。
## 勉強中も、いつもどおり働く。1人が同時に勉強できる資格は1つ。
##
##   need   勉強を始められる条件。能力の下限（例 {"器用": 50}）と、先に要る資格（"license"、配列も可）
##   min    勉強にかかる分数（知恵 50 のとき。知恵 100 で半分、知恵 0 で1.5倍）
##   cost   勉強代（円）
##   effect 効き目。キーは従業員の技・特技と同じ（GameState.member_bonus で足す）。guard は自動で追い払う動物
##   roles  効き目がその役割のときだけ効く（書いていなければいつでも）
##   family 同じ資格の級（効くのは一番上の級だけ）

## ふつうの資格（3級の効き目）。stat はその資格に要る能力、price は値段の倍率
const FAMILIES := {
	"egao": {"name": "笑顔", "stat": "愛想", "price": 1.0, "desc": "客の報酬 +%d%%", "effect": {"guest_reward": 0.04}},
	"houchou": {"name": "包丁", "stat": "器用", "price": 1.2, "desc": "料理人・板長のとき働き +%d%%", "roles": ["料理人", "板長"], "effect": {"power": 0.08}},
	"yukagen": {"name": "湯加減", "stat": "器用", "price": 1.2, "desc": "湯番・湯守のとき働き +%d%%", "roles": ["湯番", "湯守"], "effect": {"power": 0.08}},
	"soroban": {"name": "そろばん", "stat": "知恵", "price": 1.5, "desc": "湯の質と改装の値段 −%d%%", "effect": {"cost_discount": 0.01}},
	"yamaaruki": {"name": "山歩き", "stat": "胆力", "price": 1.3, "desc": "動物のご褒美 +%d%%", "effect": {"chase_reward": 0.08}, "top": {"guard": ["boar"]}, "top_desc": "、イノシシを自動で追い払う"},
	"funakogi": {"name": "舟こぎ", "stat": "体力", "price": 1.3, "desc": "漁師・マタギのとき働き +%d%%", "roles": ["漁師", "マタギ"], "effect": {"power": 0.10}},
	"hatake": {"name": "畑仕事", "stat": "知恵", "price": 1.0, "desc": "農家・料理人・板長のとき働き +%d%%", "roles": ["農家", "料理人", "板長"], "effect": {"power": 0.06}},
	"anahori": {"name": "穴掘り", "stat": "体力", "price": 1.4, "desc": "採掘 +%d%%", "effect": {"drill_speed": 0.06}},
	"karakuri": {"name": "からくり", "stat": "知恵", "price": 2.0, "desc": "イベントが%d%%よく起きる", "effect": {"event_gap": 0.012}, "top": {"offline_hours": 1.0}, "top_desc": "、留守中に進む時間 +1時間"},
	"hayagake": {"name": "早がけ", "stat": "体力", "price": 0.8, "desc": "送迎で客の報酬 +%d%%", "effect": {"guest_reward": 0.02}},
	"niwa": {"name": "庭いじり", "stat": "器用", "price": 1.5, "desc": "庭師のとき働き +%d%%", "roles": ["庭師"], "effect": {"power": 0.10}},
	"kimottama": {"name": "肝っ玉", "stat": "胆力", "price": 1.0, "desc": "胆力 +%d として動物を追い払う", "effect": {"nerve": 6}},
	"osewa": {"name": "お世話", "stat": "愛想", "price": 1.2, "desc": "ほかの従業員の経験値 +%d%%", "effect": {"team_xp": 0.02}},
}
const GRADES := [
	{"suffix": "3", "label": "3級", "mult": 1.0, "need": 35, "min": 15, "cost": 500},
	{"suffix": "2", "label": "2級", "mult": 2.0, "need": 50, "min": 30, "cost": 2500},
	{"suffix": "1", "label": "1級", "mult": 3.5, "need": 65, "min": 60, "cost": 12000},
]

## レア資格
const RARE := {
	"r_yugami": {"name": "湯の神様の弟子", "desc": "湯番・湯守のとき働き +60%、温泉の評価 +10", "need": {"器用": 80, "license": ["yukagen1", "kimottama1"]}, "min": 120, "cost": 100000, "roles": ["湯番", "湯守"], "effect": {"power": 0.60, "rating": 10}},
	"r_egao": {"name": "天下一の笑顔", "desc": "客の報酬 +40%", "need": {"愛想": 85, "license": ["egao1", "osewa1"]}, "min": 120, "cost": 100000, "effect": {"guest_reward": 0.40}},
	"r_houchou": {"name": "黄金の包丁", "desc": "料理人・板長のとき働き +60%、料理の評価 +15", "need": {"器用": 85, "license": ["houchou1", "hatake1"]}, "min": 120, "cost": 120000, "roles": ["料理人", "板長"], "effect": {"power": 0.60, "rating": 15}},
	"r_jikuu": {"name": "時空渡りの免許", "desc": "留守中に進む時間 +3時間、イベントが10%よく起きる", "need": {"知恵": 85, "license": ["karakuri1", "hayagake1"]}, "min": 180, "cost": 200000, "effect": {"offline_hours": 3.0, "event_gap": 0.10}},
	"r_hyakujuu": {"name": "百獣の王", "desc": "胆力 +40、動物のご褒美 +50%、クマも自動で追い払う", "need": {"胆力": 85, "license": ["yamaaruki1", "kimottama1"]}, "min": 150, "cost": 150000, "effect": {"nerve": 40, "chase_reward": 0.50, "guard": ["bear", "boar", "monkey", "tanuki"]}},
}

static var _defs := {}


## すべての資格（ふつう3段 ＋ レア）。並びは資格ごとに 3級・2級・1級、最後にレア
static func all() -> Dictionary:
	if not _defs.is_empty():
		return _defs
	for fam in FAMILIES:
		var f: Dictionary = FAMILIES[fam]
		for gi in GRADES.size():
			var g: Dictionary = GRADES[gi]
			var effect := {}
			for k in f["effect"]:
				var v = f["effect"][k] * g["mult"]
				effect[k] = int(round(v)) if k == "nerve" else v
			var desc_v: float = f["effect"].values()[0] * g["mult"]
			var desc: String = f["desc"] % (int(round(desc_v)) if f["effect"].has("nerve") else int(round(desc_v * 100.0)))
			if gi == GRADES.size() - 1 and f.has("top"):
				effect.merge(f["top"])
				desc += f["top_desc"]
			var need := {f["stat"]: g["need"]}
			if gi > 0:
				need["license"] = fam + GRADES[gi - 1]["suffix"]
			var def := {"name": "%s%s" % [f["name"], g["label"]], "desc": desc, "need": need, "min": g["min"],
				"cost": int(g["cost"] * f["price"]), "effect": effect, "family": fam, "grade": gi}
			if f.has("roles"):
				def["roles"] = f["roles"]
			_defs[fam + g["suffix"]] = def
	for id in RARE:
		var def: Dictionary = RARE[id].duplicate()
		def["rare"] = true
		_defs[id] = def
	return _defs


static func get_def(id: String) -> Dictionary:
	return all().get(id, {})


static func is_rare(id: String) -> bool:
	return get_def(id).get("rare", false)


## 向き不向き：人ごとに、得意な資格と苦手な資格が1つずつある（雇うときに決まる）
##   得意：勉強が早く（×0.6）、受かりやすい（+25%）
##   苦手：勉強が遅く（×1.5）、受かりにくい（−25%）
## 勉強が終わると試験。受かる確率は、その資格に要る能力が条件をどれだけ上回っているかで決まる。
## 落ちても勉強代は戻らないが、何度でも受け直せる。

static func roll_aptitude(rng: RandomNumberGenerator) -> Dictionary:
	var fams := FAMILIES.keys()
	var good: String = fams[rng.randi_range(0, fams.size() - 1)]
	fams.erase(good)
	return {"good": good, "bad": fams[rng.randi_range(0, fams.size() - 1)]}


## その資格の向き不向き：1 = 得意、-1 = 苦手、0 = ふつう
static func fit(member: Dictionary, id: String) -> int:
	var fam: String = get_def(id).get("family", "")
	var apt: Dictionary = member.get("study_apt", {})
	if fam == "":
		return 0
	if apt.get("good", "") == fam:
		return 1
	if apt.get("bad", "") == fam:
		return -1
	return 0


## その資格に要る能力（いちばん大事なもの）と、その条件の値
static func main_need(id: String) -> Array:
	var need: Dictionary = get_def(id).get("need", {})
	for k in need:
		if k != "license":
			return [k, int(need[k])]
	return ["知恵", 0]


static func _stat(member: Dictionary, s: String) -> int:
	return int(member.get("stats", {}).get(s, 40))


## 勉強にかかる秒数（知恵と、その資格に要る能力と、向き不向きで変わる）
static func study_sec(member: Dictionary, id: String) -> float:
	var n := main_need(id)
	var ability := (_stat(member, "知恵") + _stat(member, n[0])) / 2.0
	var f := fit(member, id)
	var mult := 0.6 if f > 0 else (1.5 if f < 0 else 1.0)
	return float(get_def(id).get("min", 30)) * 60.0 * (1.5 - ability / 100.0) * mult


## 試験に受かる確率
static func pass_chance(member: Dictionary, id: String) -> float:
	var n := main_need(id)
	var margin := _stat(member, n[0]) - int(n[1])
	var base := 0.35 if is_rare(id) else 0.55
	return clampf(base + margin / 40.0 + 0.25 * fit(member, id), 0.05, 0.98)


## 効いている資格（同じ資格は一番上の級だけ）
static func active(member: Dictionary) -> Array:
	var best := {}
	var out := []
	for id in member.get("licenses", []):
		var def := get_def(id)
		if def.is_empty():
			continue
		if def.has("family"):
			var fam: String = def["family"]
			if not best.has(fam) or int(get_def(best[fam])["grade"]) < int(def["grade"]):
				best[fam] = id
		else:
			out.append(id)
	out.append_array(best.values())
	return out


## 資格の効き目の合計
static func member_sum(member: Dictionary, key: String) -> float:
	var total := 0.0
	for id in active(member):
		var def := get_def(id)
		if def.has("roles") and not (def["roles"] as Array).has(member["role"]):
			continue
		var v = def["effect"].get(key, 0.0)
		if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
			total += float(v)
	return total


## 資格で自動で追い払える動物
static func guards(member: Dictionary) -> Array:
	var out := []
	for id in active(member):
		out.append_array(get_def(id).get("effect", {}).get("guard", []))
	return out
