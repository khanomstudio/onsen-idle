extends RefCounted
## 季節（パソコンの日付の季節）と「今日の小さな出来事」と、従業員の誕生日。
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
	{"name": "小雨", "effect": "pay_bath", "value": 0.08, "line": "しとしと雨。雨宿りついでの湯の客が多い"},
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
