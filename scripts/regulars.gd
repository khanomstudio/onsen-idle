extends RefCounted
## 常連客：5つの家の人が、代をまたいで宿に通ってくる（宿の代が替わると、向こうも子や孫になる）。
## 「常連さんがふらっと来た」をおもてなしするたびに親しさが上がり、
## 親しさに応じて心づけ（お礼）が増え、その人の得意なことで宿を助けてくれる。親しさは下がらない。

const GAIN := 12.0          # おもてなし1回で上がる親しさ（オートは9割）
const MAX := 100.0
const TIP_MAX := 0.5        # 親しさ100で、心づけ（報酬）+50%

const LIST := [
	{"id": "gonbe", "name": "きこりの権兵衛", "short": "権兵衛", "effect": "drill_speed", "value": 0.08, "text": "採掘の速さ",
		"lines": ["山で木を切っとる権兵衛だ。いい湯だと聞いてな", "この湯につかると、斧が軽くなる", "わしの家は、代々この宿の湯で育ったようなもんだ"]},
	{"id": "ofuji", "name": "薬売りのお藤", "short": "お藤", "effect": "pay_bath", "value": 0.06, "text": "入浴料",
		"lines": ["旅の薬売り、お藤と申します。湯の効き目を見に来ました", "この湯は、どの薬よりよく効きますね。お客さんにも勧めておきます", "母も祖母も、この湯の話ばかりしていました"]},
	{"id": "soemon", "name": "ご隠居の宗右衛門", "short": "宗右衛門", "effect": "pay_stay", "value": 0.06, "text": "宿泊料",
		"lines": ["隠居の身でな。のんびりできる宿を探しておった", "ここの布団は、家のより寝心地がいい", "孫にも、この宿のことは言い残してある"]},
	{"id": "taichi", "name": "絵描きの太一", "short": "太一", "effect": "fame", "value": 0.15, "text": "宣伝の効き目",
		"lines": ["湯けむりを描きに来ました。太一です", "宿の絵を描いて、町で見せたら評判でしたよ", "うちの家の絵には、いつもこの宿が出てくるんです"]},
	{"id": "matakichi", "name": "猟師の又吉", "short": "又吉", "effect": "defense", "value": 0.15, "text": "防衛の力",
		"lines": ["猟師の又吉だ。獣の通り道を見回りに来た", "あやしい足あとがあったら、知らせてやる", "この宿を守るのは、わしの家の役目みたいなもんだ"]},
]

const WORDS := [[0.0, "はじめて"], [1.0, "お客さん"], [30.0, "顔なじみ"], [60.0, "なじみ客"], [100.0, "家族同然"]]


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}


static func word(friend: float) -> String:
	var w := ""
	for p in WORDS:
		if friend >= float(p[0]):
			w = p[1]
	return w


## 親しさに応じたひと言（はじめて・なじみ・家族同然）
static func line(def: Dictionary, friend: float) -> String:
	var lines: Array = def["lines"]
	if friend >= MAX:
		return lines[2]
	if friend >= 30.0:
		return lines[1]
	return lines[0]
