extends RefCounted
## 組み合わせの発見：泉質・湯のブレンド・名物料理・季節・宿の方針がそろうと、名前のついた「組み合わせ」が見つかる。
## 見つけるとお祝い（収入の2分ぶん）と図鑑への記録。そろっている間は収入が少し上がる。
## 季節はパソコンの日付なので、その季節が来ればいつでも見つけられる（取り逃がしはない）。

const FOUND_SEC := 120.0   # 見つけたときのお祝い（いまの収入の秒数ぶん）

## need の鍵：spring（持っている源泉）/ blend（いまの湯）/ dish（名物料理）/ season（季節）/ policy（宿の方針）
const LIST := [
	{"id": "yukimizake", "name": "雪見酒", "need": {"blend": "soda+nigori", "dish": "sake", "season": "winter"}, "value": 0.06,
		"hint": "冬・雪見の湯・お酒", "line": "雪を眺めながら白い湯で一杯。これ以上の冬はない"},
	{"id": "hanami", "name": "花見だんご", "need": {"season": "spring", "dish": "manju", "policy": "inn"}, "value": 0.06,
		"hint": "春・まんじゅう・くつろぎ", "line": "桜の下で、湯上がりのまんじゅう"},
	{"id": "toji", "name": "湯治三昧", "need": {"policy": "onsen", "blend": "sulfur+nigori"}, "value": 0.06,
		"hint": "湯治の宿・湯治の白湯", "line": "朝も昼も夜も湯。体のしんまでほどける"},
	{"id": "tamago_teishoku", "name": "温泉たまご定食", "need": {"dish": "tamago", "spring": "simple", "policy": "food"}, "value": 0.04,
		"hint": "食の宿・温泉たまご", "line": "源泉でゆでた、とろとろのたまご"},
	{"id": "irori_yuki", "name": "雪の囲炉裏", "need": {"dish": "irori", "season": "winter"}, "value": 0.04,
		"hint": "冬・囲炉裏", "line": "外は雪、炉端はぽかぽか"},
	{"id": "yamazato_aki", "name": "山里の秋", "need": {"dish": "kyodo", "season": "autumn", "blend": "simple+sulfur+nigori"}, "value": 0.06,
		"hint": "秋・郷土料理・山里の湯", "line": "きのこ汁と紅葉と、ふるさとの湯"},
	{"id": "natsu_tansan", "name": "夏のしゅわしゅわ", "need": {"spring": "soda", "season": "summer", "dish": "manju"}, "value": 0.04,
		"hint": "夏・炭酸泉・まんじゅう", "line": "炭酸泉で冷やしたまんじゅうが、夏の名物に"},
	{"id": "tsukimi", "name": "月見の宴", "need": {"blend": "nigori+kinsen", "dish": "sake"}, "value": 0.06,
		"hint": "月光の湯・お酒", "line": "湯に映る月を肴に"},
	{"id": "makanai", "name": "掘り屋のまかない", "need": {"policy": "dig", "dish": "kamameshi"}, "value": 0.04,
		"hint": "掘り屋の宿・釜めし", "line": "掘り終えたあとの釜めしは格別"},
	{"id": "ougon", "name": "黄金づくし", "need": {"blend": "simple+kinsen", "policy": "inn", "dish": "kamameshi"}, "value": 0.06,
		"hint": "こがね湯・くつろぎ・釜めし", "line": "金色の湯に、金色のおこげ。縁起がいい"},
	{"id": "ninjo_nabe", "name": "人情鍋", "need": {"policy": "staff", "dish": "irori"}, "value": 0.04,
		"hint": "人情の宿・囲炉裏", "line": "従業員もお客さんも、ひとつの鍋をかこむ"},
	{"id": "sakamori", "name": "用心棒の酒盛り", "need": {"policy": "guard", "dish": "sake"}, "value": 0.04,
		"hint": "用心棒の宿・お酒", "line": "見張りのあとの一杯で、宿はますます安心"},
	{"id": "haru_mitsuyu", "name": "春の三つ湯", "need": {"blend": "simple+soda+sulfur", "season": "spring"}, "value": 0.04,
		"hint": "春・三つ湯", "line": "三つの湯の香りに、花の香りがまじる"},
	{"id": "kinshu", "name": "錦秋の湯", "need": {"blend": "simple+nigori+kinsen", "season": "autumn"}, "value": 0.06,
		"hint": "秋・錦の湯", "line": "紅葉が湯に映って、錦の色に"},
]


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}
