extends RefCounted
## 放置ボーナス：長く留守にして戻ってくると、特別な客が来ていて、お礼を置いていってくれている。
## 留守の長さ（最大8時間の上限とは別に、本当に留守にした長さ）で、来る客が変わる。押さなくても受け取れる。
##   min_h  … この時間以上の留守で来る
##   sec    … お礼：収入の何秒ぶん
##   fame   … 知名度に足す
##   item   … アイテムを1つくれる（ランダム）

const LIST := [
	{"id": "souryo", "name": "旅のお坊さん", "min_h": 1.0, "sec": 240.0, "fame": 0.0, "item": false,
		"line": "旅のお坊さんが一晩泊まって、湯のお礼にとお布施を置いていった"},
	{"id": "gyosho", "name": "行商人", "min_h": 1.0, "sec": 240.0, "fame": 0.0, "item": false,
		"line": "雨宿りの行商人が、帳場に品物の売り上げを少し分けていった"},
	{"id": "nagatoji", "name": "長逗留の湯治客", "min_h": 3.0, "sec": 480.0, "fame": 0.0, "item": false,
		"line": "長逗留の湯治客が「すっかりよくなった」と、心づけをはずんでくれた"},
	{"id": "eshi", "name": "旅の絵師", "min_h": 3.0, "sec": 300.0, "fame": 12.0, "item": false,
		"line": "旅の絵師が宿の絵を描いて、行く先々で見せて回ってくれるそうだ"},
	{"id": "yoake", "name": "夜明けの客", "min_h": 8.0, "sec": 900.0, "fame": 0.0, "item": true,
		"line": "夜明け前に着いた不思議な客が、朝風呂のあと、贈り物を置いて霧の中へ帰っていった"},
	{"id": "kitsune", "name": "白い狐", "min_h": 8.0, "sec": 600.0, "fame": 8.0, "item": true,
		"line": "朝、湯船のふちに白い狐の足あとと、小さな包みが残っていた"},
]


## 留守の時間（秒）で来る客を1人選ぶ。来なければ空
static func pick(away_sec: float, rng: RandomNumberGenerator) -> Dictionary:
	var hours := away_sec / 3600.0
	var best_h := -1.0
	for d in LIST:
		if hours >= float(d["min_h"]):
			best_h = maxf(best_h, float(d["min_h"]))
	if best_h < 0.0:
		return {}
	var pool := LIST.filter(func(d): return float(d["min_h"]) == best_h)   # いちばん長い段の客から
	return pool[rng.randi_range(0, pool.size() - 1)]
