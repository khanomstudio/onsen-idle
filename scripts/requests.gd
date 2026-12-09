extends RefCounted
## 頼みごと：女将・村の衆・常連さん・旅の人から、いつも3つの頼みが来ている。
## 片づけるとお礼（お金・知名度・ペットのなつき度）がもらえる。期限はなく、取り逃がしもない。
## 気が乗らない頼みは取り替えられる（少し待つ）。

const SLOTS := 3
const SWAP_SEC := 300.0        # 取り替えたあと、次に取り替えられるまで（秒）
const NEXT_SEC := 20.0         # お礼を受け取ってから、次の頼みが来るまで（秒）

const FROM := {
	"okami": "女将",
	"mura": "村の衆",
	"joren": "常連さん",
	"tabi": "旅の人",
}

## key：数える物（GameState.tally で増える）
## need：必要な数 [最小, 最大]（"scale" が rate のときは、いまの収入のその秒数ぶんの円）
## reward：お礼（いまの収入の秒数ぶん）。fame / bond があれば知名度・ペットのなつき度も
## needs：出せる条件（GameState.request_allowed が見る）
const LIST := [
	{"id": "visits", "from": "okami", "key": "visits", "need": [15, 40], "reward": 90.0,
		"text": "お客さんを%d組お迎えして", "line": "今日はたくさんお迎えしたいね"},
	{"id": "shop", "from": "mura", "key": "shop_yen", "need": [60, 150], "scale": "rate", "reward": 80.0, "needs": "shop",
		"text": "お土産屋で%s円売って", "line": "村の品をもっと売ってほしい"},
	{"id": "greet", "from": "joren", "key": "greet", "need": [3, 8], "reward": 60.0, "fame": 3.0,
		"text": "景色のお客さんに%d回あいさつして", "line": "声をかけてもらうとうれしいもんだ"},
	{"id": "chase", "from": "mura", "key": "chased", "need": [2, 4], "reward": 100.0,
		"text": "畑を荒らす動物を%d回追い払って", "line": "また畑がやられたんだ"},
	{"id": "levels", "from": "okami", "key": "levels", "need": [3, 8], "reward": 120.0,
		"text": "従業員のレベルを合わせて%d上げて", "line": "みんなの成長が楽しみだよ"},
	{"id": "bath", "from": "tabi", "key": "baths", "need": [1, 3], "reward": 90.0, "needs": "pool",
		"text": "湯の質を%d上げて", "line": "もっといい湯につかりたいんだ"},
	{"id": "ads", "from": "okami", "key": "ads", "need": [1, 2], "reward": 70.0, "fame": 5.0, "needs": "ads",
		"text": "宿を%d回宣伝して", "line": "もっと宿の名前を広めたいね"},
	{"id": "pet", "from": "joren", "key": "pet", "need": [2, 4], "reward": 60.0, "bond": 5.0, "needs": "pets",
		"text": "ペットを%d回かわいがって", "line": "あの子に会いに来たんだよ"},
	{"id": "raid", "from": "mura", "key": "raid", "need": [1, 1], "reward": 180.0, "needs": "raids",
		"text": "腕試しを%d回守りきって", "line": "宿が無事なら村も安心だ"},
	{"id": "blend", "from": "tabi", "key": "blend", "need": [1, 2], "reward": 120.0, "needs": "blend",
		"text": "湯を%d回混ぜて", "line": "めずらしい湯につかってみたい"},
	{"id": "expedition", "from": "mura", "key": "expedition", "need": [1, 2], "reward": 150.0, "needs": "expedition",
		"text": "遠征から%d回無事に帰って", "line": "山の向こうの話を聞かせて"},
]


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}


static func from_name(def: Dictionary) -> String:
	return FROM.get(def.get("from", ""), "")
