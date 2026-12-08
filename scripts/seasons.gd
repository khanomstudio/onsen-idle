extends RefCounted
## 季節（パソコンの日付の季節）と「今日の小さな出来事」と、年中行事と天気と、従業員の誕生日。
## どれも、その日に遊べばちょっといいことがあるだけ。続けて遊ぶ必要はなく、逃して損をするものもない。

const SEASONS := {
	"spring": {"name": "春", "effect": "visit", "value": 0.03, "desc": "花見の客 +3%", "line": "桜がほころんで、花見の客がちらほら"},
	"summer": {"name": "夏", "effect": "pay_shop", "value": 0.03, "desc": "お土産 +3%", "line": "冷やしたラムネがよく売れる"},
	"autumn": {"name": "秋", "effect": "pay_food", "value": 0.03, "desc": "お食事 +3%", "line": "きのこに栗。食べ物がおいしい季節"},
	"winter": {"name": "冬", "effect": "pay_bath", "value": 0.03, "desc": "入浴料 +3%", "line": "雪見の湯。湯がいちばんありがたい季節"},
}

## 今日の小さな出来事（日付で1つ決まる）。効き目はその日だけ
const DAILY := [
	{"name": "市の日", "effect": "pay_shop", "value": 0.10, "line": "近くの村で市が立った。お土産がよく売れる"},
	{"name": "湯けむり日和", "effect": "pay_bath", "value": 0.08, "line": "ひんやりした朝。湯けむりがよく立って、湯の客が多い"},
	{"name": "晴れ間", "effect": "visit", "value": 0.06, "line": "からりと晴れた。出歩く人が多い"},
	{"name": "旬の山菜", "effect": "pay_food", "value": 0.10, "line": "裏山で山菜がたくさん採れた"},
	{"name": "大安", "effect": "pay_stay", "value": 0.10, "line": "日柄がいい。泊まりの客が多い"},
	{"name": "湯の花がよく咲く日", "effect": "pay_bath", "value": 0.06, "line": "湯船のふちに白い湯の花が咲いた"},
	{"name": "稽古日和", "effect": "xp", "value": 0.10, "line": "風が気持ちいい。従業員の覚えが早い"},
	{"name": "噂の日", "effect": "visit", "value": 0.05, "line": "旅人が宿の噂を広めてくれたらしい"},
	{"name": "のんびりした日", "effect": "", "value": 0.0, "line": "なにも起きない、いい日"},
	{"name": "猫の集会", "effect": "pay_shop", "value": 0.05, "line": "宿の裏に猫が集まっている。見物の客がお土産を買っていく"},
	{"name": "満月", "effect": "pay_stay", "value": 0.06, "line": "今夜は満月。月見に泊まる客が来る"},
	{"name": "掘りやすい日", "effect": "drill_speed", "value": 0.15, "line": "地面がやわらかい。採掘がはかどる"},
]

const BIRTHDAY_XP := 1.0   # 誕生日の人は、その日の経験 +100%

## 年中行事：日付（月-日、両端を含む。年をまたいでもよい）の間、自動で起きる。押さなくても効く。
##   effects … [[効き目, 値], ...]（季節料金も、ここで「その時期は宿泊料が高め」として入る）
##   min_era … この時代（0＝戦国）より前には起きない
##   fx … 景色に降らせるもの（petals / leaves / lanterns / ""）
const EVENTS := [
	{"id": "shogatsu", "name": "正月", "from": "12-31", "to": "01-07", "min_era": 0, "effects": [["visit", 0.15], ["pay_stay", 0.10]], "fx": "", "line": "初湯の客で宿がにぎわう。年末年始は宿泊料も少し高め"},
	{"id": "yukimatsuri", "name": "雪祭り", "from": "02-01", "to": "02-14", "min_era": 0, "effects": [["pay_bath", 0.10], ["visit", 0.05]], "fx": "", "line": "雪像を見に来た客が、冷えた体を湯で温めていく"},
	{"id": "hanami", "name": "花見", "from": "03-25", "to": "04-15", "min_era": 0, "effects": [["visit", 0.12], ["pay_shop", 0.05]], "fx": "petals", "line": "桜が満開。花見の客がお団子を片手にやってくる"},
	{"id": "natsumatsuri", "name": "夏祭り", "from": "07-20", "to": "08-12", "min_era": 0, "effects": [["pay_shop", 0.12], ["visit", 0.08]], "fx": "lanterns", "line": "提灯が灯って、浴衣の客が夜店のついでに寄っていく"},
	{"id": "obon", "name": "お盆", "from": "08-13", "to": "08-16", "min_era": 0, "effects": [["pay_stay", 0.15], ["visit", 0.10]], "fx": "lanterns", "line": "里帰りの客で部屋が埋まる。お盆は宿泊料も少し高め"},
	{"id": "tsukimi", "name": "お月見", "from": "09-15", "to": "09-30", "min_era": 0, "effects": [["pay_stay", 0.08], ["pay_food", 0.05]], "fx": "", "line": "縁側にすすきと月見団子。月を見に泊まる客が来る"},
	{"id": "momiji", "name": "紅葉狩り", "from": "10-25", "to": "11-25", "min_era": 0, "effects": [["visit", 0.10], ["pay_food", 0.05]], "fx": "leaves", "line": "山が赤く染まった。紅葉狩りの客が湯で一息つく"},
	{"id": "christmas", "name": "クリスマス", "from": "12-20", "to": "12-25", "min_era": 2, "effects": [["pay_shop", 0.10], ["pay_stay", 0.08]], "fx": "", "line": "ハイカラな飾りつけ。贈り物を探す客がお土産屋に寄っていく"},
]

## 天気：日付と時刻（6時間ごと）で決まる。季節で出やすさが違う。雪は冬だけ
const WEATHERS := {
	"hare": {"name": "晴れ", "icon": "☀", "effect": "pay_bath", "value": 0.05, "fx": "", "line": "晴れ。露天風呂が人気"},
	"kumori": {"name": "くもり", "icon": "☁", "effect": "", "value": 0.0, "fx": "", "line": "くもり。のんびりした空"},
	"ame": {"name": "雨", "icon": "☂", "effect": "pay_food", "value": 0.08, "fx": "rain", "line": "雨。客が屋根の下に集まって、食事処が混む"},
	"yuki": {"name": "雪", "icon": "❄", "effect": "pay_bath", "value": 0.12, "fx": "snow", "line": "雪。雪見風呂を目当ての客が来る"},
}
const WEATHER_ODDS := {
	"spring": {"hare": 45, "kumori": 30, "ame": 25},
	"summer": {"hare": 50, "kumori": 20, "ame": 30},
	"autumn": {"hare": 50, "kumori": 30, "ame": 20},
	"winter": {"hare": 35, "kumori": 25, "ame": 10, "yuki": 30},
}


## いまの年中行事（なければ空）。md は "月-日"
static func event_for(md: String, era_index: int) -> Dictionary:
	for e in EVENTS:
		if era_index < int(e["min_era"]):
			continue
		var from: String = e["from"]
		var to: String = e["to"]
		var inside := (md >= from and md <= to) if from <= to else (md >= from or md <= to)
		if inside:
			return e
	return {}


## 日付と時刻の区切り（0〜3）で決まる天気（だれが遊んでも同じ時なら同じ）
static func weather_for(year: int, month: int, day: int, block: int) -> String:
	var odds: Dictionary = WEATHER_ODDS[season_id(month)]
	var total := 0
	for k in odds:
		total += int(odds[k])
	var h := ((year * 372 + month * 31 + day) * 4 + block) * 2246822519 + 7
	var x := posmod(h >> 9, total)
	for k in odds:
		x -= int(odds[k])
		if x < 0:
			return k
	return "hare"


static func season_id(month: int) -> String:
	if month >= 3 and month <= 5:
		return "spring"
	if month >= 6 and month <= 8:
		return "summer"
	if month >= 9 and month <= 11:
		return "autumn"
	return "winter"


## 日付で決まる今日の出来事（だれが遊んでも同じ日なら同じ）
static func daily_for(year: int, month: int, day: int) -> Dictionary:
	var h := (year * 372 + month * 31 + day) * 2654435761
	return DAILY[posmod(h >> 7, DAILY.size())]


static func today_key(d: Dictionary) -> String:
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


static func md_key(d: Dictionary) -> String:
	return "%02d-%02d" % [int(d["month"]), int(d["day"])]
