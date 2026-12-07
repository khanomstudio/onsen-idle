extends RefCounted
## 従業員の資格（架空のもの）。勉強して取ると、ずっと効くバフになる。上級職への転職に要るものもある。
##
## 勉強にはお金と時間（現実の時間、留守中も進む）がかかる。知恵が高いほど早く終わる。
## 勉強中も、いつもどおり働く。1人が同時に勉強できる資格は1つ。
## 「〜二級」を取ると「〜一級」が受けられる、のように段階のあるものもある。
##
##   need   勉強を始められる条件。能力の下限（例 {"器用": 50}）と、先に要る資格（"license"）
##   min    勉強にかかる分数（知恵 50 のとき。知恵 100 で半分、知恵 0 で1.5倍）
##   cost   勉強代（円）
##   effect 効き目。キーは従業員の技・特技と同じ（GameState.member_bonus で足す）。guard は自動で追い払う動物
##   roles  効き目がその役割のときだけ効く（書いていなければいつでも）

const DEFS := {
	"egao2": {"name": "笑顔二級", "desc": "客の報酬 +5%", "need": {"愛想": 40}, "min": 15, "cost": 500, "effect": {"guest_reward": 0.05}},
	"egao1": {"name": "笑顔一級", "desc": "客の報酬 +12%", "need": {"愛想": 60, "license": "egao2"}, "min": 40, "cost": 4000, "effect": {"guest_reward": 0.12}},
	"houchou2": {"name": "包丁二段", "desc": "料理人・板長のとき働き +20%", "need": {"器用": 50}, "min": 30, "cost": 1500, "roles": ["料理人", "板長"], "effect": {"power": 0.20}},
	"houchou_hiden": {"name": "包丁秘伝", "desc": "料理人・板長のとき料理の評価 +10", "need": {"器用": 70, "license": "houchou2"}, "min": 60, "cost": 12000, "roles": ["料理人", "板長"], "effect": {"rating": 10}},
	"yukagen": {"name": "湯加減マイスター", "desc": "湯番・湯守のとき働き +20%、温泉の評価 +5", "need": {"器用": 45}, "min": 30, "cost": 1500, "roles": ["湯番", "湯守"], "effect": {"power": 0.20, "rating": 5}},
	"soroban": {"name": "そろばん名人", "desc": "湯船と改装の値段 −3%", "need": {"知恵": 55}, "min": 30, "cost": 2000, "effect": {"cost_discount": 0.03}},
	"yamaaruki": {"name": "山歩き免許", "desc": "動物のご褒美 +20%、イノシシを自動で追い払う", "need": {"胆力": 50}, "min": 30, "cost": 2500, "effect": {"chase_reward": 0.20, "guard": ["boar"]}},
	"funakogi": {"name": "舟こぎ検定", "desc": "漁師のとき働き +30%", "need": {"体力": 45}, "min": 30, "cost": 3000, "roles": ["漁師"], "effect": {"power": 0.30}},
	"hatake": {"name": "畑の目利き", "desc": "農家・料理人・板長のとき働き +15%", "need": {"知恵": 40}, "min": 20, "cost": 1200, "roles": ["農家", "料理人", "板長"], "effect": {"power": 0.15}},
	"anahori": {"name": "穴掘り許可証", "desc": "採掘 +15%", "need": {"体力": 50}, "min": 30, "cost": 3000, "effect": {"drill_speed": 0.15}},
	"karakuri": {"name": "からくり技術士", "desc": "留守中に進む時間 +1時間、イベントが3%よく起きる", "need": {"知恵": 65}, "min": 45, "cost": 6000, "effect": {"offline_hours": 1.0, "event_gap": 0.03}},
	"hayagake": {"name": "早がけ免許", "desc": "送迎ができる：客の報酬 +5%、イベントが3%よく起きる", "need": {}, "min": 15, "cost": 1000, "effect": {"guest_reward": 0.05, "event_gap": 0.03}},
	"niwa": {"name": "庭いじり師範", "desc": "庭師のとき働き +25%、宿の評価 +5", "need": {"器用": 55}, "min": 40, "cost": 4000, "roles": ["庭師"], "effect": {"power": 0.25, "rating": 5}},
	"kimottama": {"name": "肝っ玉認定", "desc": "胆力 +15 として動物を追い払う", "need": {"胆力": 40}, "min": 20, "cost": 1500, "effect": {"nerve": 15}},
	"osewa": {"name": "お世話係認定", "desc": "ほかの従業員の経験値 +5%", "need": {"愛想": 45}, "min": 25, "cost": 2000, "effect": {"team_xp": 0.05}},
}


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, {})


## 勉強にかかる秒数（知恵で変わる）
static func study_sec(id: String, chie: int) -> float:
	return float(get_def(id).get("min", 30)) * 60.0 * (1.5 - chie / 100.0)


## 資格の効き目の合計
static func member_sum(member: Dictionary, key: String) -> float:
	var total := 0.0
	for id in member.get("licenses", []):
		var def := get_def(id)
		if def.is_empty():
			continue
		if def.has("roles") and not (def["roles"] as Array).has(member["role"]):
			continue
		var v = def["effect"].get(key, 0.0)
		if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
			total += float(v)
	return total


## 資格で自動で追い払える動物
static func guards(member: Dictionary) -> Array:
	var out := []
	for id in member.get("licenses", []):
		out.append_array(get_def(id).get("effect", {}).get("guard", []))
	return out
