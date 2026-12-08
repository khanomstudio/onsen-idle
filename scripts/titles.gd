extends RefCounted
## 宿の称号（二つ名）。宿の様子がそろうと押さなくても自動で付き、代を越えて残る。
## いちばん新しく付いた称号が、宿の看板の下に「〈名湯宿〉」のように出る。条件の判定は GameState._title_met()。

const LIST := [
	{"id": "meito", "name": "名湯宿", "hint": "温泉の評価 80"},
	{"id": "meiten", "name": "料理の名店", "hint": "料理の評価 80"},
	{"id": "kutsurogi", "name": "くつろぎの名宿", "hint": "宿の評価 80"},
	{"id": "gosei", "name": "五つ星の宿", "hint": "宿の★5"},
	{"id": "senkyaku", "name": "千客万来", "hint": "お客さん3000組"},
	{"id": "family", "name": "家族の宿", "hint": "家族連れ300組"},
	{"id": "couple", "name": "恋人たちの宿", "hint": "カップル200組"},
	{"id": "toji", "name": "湯治の名所", "hint": "湯治客300組"},
	{"id": "kokusai", "name": "世界に知られた宿", "hint": "外国からの客100組"},
	{"id": "yokozuna", "name": "横綱の宿", "hint": "湯の番付で横綱"},
	{"id": "jojuku", "name": "名物客の常宿", "hint": "名物客を8人もてなす"},
	{"id": "ninjo", "name": "人情の宿", "hint": "常連客と家族同然になる"},
	{"id": "ohjotai", "name": "大所帯", "hint": "従業員10人"},
	{"id": "shinise", "name": "老舗", "hint": "3代目になる"},
	{"id": "hyakunen", "name": "百年の宿", "hint": "5代目になる"},
	{"id": "maboroshi", "name": "幻の湯の宿", "hint": "幻の湯をよみがえらせる"},
	{"id": "sekaiichi", "name": "世界一深い湯", "hint": "305mの源泉を掘り当てる"},
]


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}
