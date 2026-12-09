extends RefCounted
## 宣伝と知名度の決まりごと。
## 知名度（0〜MAX）は下がらない。宿を開けているだけで、自然に上がる上限（NATURAL_BASE + ★×NATURAL_STAR）まで
## ゆっくり上がり（1分に GROW。留守の間も上がる）、宣伝を打てば上限を越えて MAX まで上げられる。代を越えても残る。
## 知名度が高いほど客がよく来て（最大 +VISIT_MAX）、名物客も来やすい。宣伝のしかたは時代ごとに3つ。
## 値段は「収入の目安 × sec 秒ぶん」、同じ宣伝は COOLDOWN 秒たたないと打てない。

const MAX := 100.0
const GROW := 1.0                # 1分に自然に上がる量
const NATURAL_BASE := 25.0       # 自然に上がる上限：これ + ★×NATURAL_STAR
const NATURAL_STAR := 10.0
const VISIT_MAX := 0.5
const FAMOUS_MAX := 1.0          # 知名度100で名物客の来る確率 ×2
const COOLDOWN := 180.0

# 宣伝Lv：宣伝を打つたびに宣伝の腕（点）がたまり、Lvが上がる。下がらず、代を越えて残る。
# Lv1つごとに、宣伝で知名度の上がる量 +LV_FAME、自然に上がる速さ +LV_GROW
const POINTS := [1, 2, 4]          # 安い宣伝・ふつう・高い宣伝で、たまる点
const LEVEL_AT := [0, 3, 8, 15, 25, 40, 60, 85, 115, 150]   # この点でLv1, 2, … 10
const LV_FAME := 0.1
const LV_GROW := 0.15


static func level(points: int) -> int:
	var lv := 1
	for i in LEVEL_AT.size():
		if points >= int(LEVEL_AT[i]):
			lv = i + 1
	return lv


## 次のLvまでに要る点（最高Lvなら -1）
static func next_at(points: int) -> int:
	var lv := level(points)
	return int(LEVEL_AT[lv]) if lv < LEVEL_AT.size() else -1

# 時代 → [{name, sec（値段）, fame（上がる量）, line（日誌）}] 安い順
const METHODS := {
	"戦国": [
		{"name": "立て札", "sec": 30.0, "fame": 8.0, "line": "街道の辻に立て札を立てた"},
		{"name": "辻の口上", "sec": 90.0, "fame": 18.0, "line": "市の立つ日に、口上で湯の良さを触れまわった"},
		{"name": "旅芸人に頼む", "sec": 240.0, "fame": 35.0, "line": "旅芸人の一座が、行く先々で宿の歌を歌ってくれる"},
	],
	"江戸": [
		{"name": "瓦版", "sec": 30.0, "fame": 8.0, "line": "瓦版に宿のことが載った"},
		{"name": "浮世絵", "sec": 90.0, "fame": 18.0, "line": "絵師に宿の浮世絵を描いてもらい、江戸で売り出した"},
		{"name": "道中案内記", "sec": 240.0, "fame": 35.0, "line": "評判の道中案内記に、名湯として載った"},
	],
	"明治": [
		{"name": "新聞広告", "sec": 30.0, "fame": 8.0, "line": "新聞に小さな広告を出した"},
		{"name": "駅のポスター", "sec": 90.0, "fame": 18.0, "line": "鉄道の駅に、ハイカラなポスターを貼った"},
		{"name": "絵はがき", "sec": 240.0, "fame": 35.0, "line": "宿の絵はがきが、土産物として全国に広まった"},
	],
	"大正・昭和": [
		{"name": "ラジオの宣伝", "sec": 30.0, "fame": 8.0, "line": "ラジオで宿の名前が読み上げられた"},
		{"name": "映画のロケ", "sec": 90.0, "fame": 18.0, "line": "映画のロケに宿が使われた"},
		{"name": "観光バスの案内", "sec": 240.0, "fame": 35.0, "line": "観光バスの行き先に、宿が入った"},
	],
	"現代": [
		{"name": "SNSに投稿", "sec": 30.0, "fame": 8.0, "line": "湯けむりの写真をSNSに投稿した"},
		{"name": "旅行サイト", "sec": 90.0, "fame": 18.0, "line": "旅行サイトの特集に載った"},
		{"name": "テレビCM", "sec": 240.0, "fame": 35.0, "line": "テレビで宿のCMが流れた"},
	],
	"近未来": [
		{"name": "ホログラム看板", "sec": 30.0, "fame": 8.0, "line": "空中にホログラムの看板を浮かべた"},
		{"name": "AI旅行案内", "sec": 90.0, "fame": 18.0, "line": "AIの旅行案内が、宿をすすめてくれるようになった"},
		{"name": "仮想空間の体験会", "sec": 240.0, "fame": 35.0, "line": "仮想空間で、湯けむり体験会を開いた"},
	],
	"宇宙": [
		{"name": "星間ガイド", "sec": 30.0, "fame": 8.0, "line": "星間ガイドに宿の項目が増えた"},
		{"name": "流れ星広告", "sec": 90.0, "fame": 18.0, "line": "流れ星に宿の名前をのせて飛ばした"},
		{"name": "銀河放送", "sec": 240.0, "fame": 35.0, "line": "銀河放送で、軌道上の湯が紹介された"},
	],
	"時空の果て": [
		{"name": "時を越える噂", "sec": 30.0, "fame": 8.0, "line": "どの時代にも、この宿の噂が流れはじめた"},
		{"name": "夢枕に立つ", "sec": 90.0, "fame": 18.0, "line": "旅人の夢枕に、湯けむりが立った"},
		{"name": "歴史書に載る", "sec": 240.0, "fame": 35.0, "line": "宿の名前が、歴史書に書き加えられた"},
	],
}


static func methods(era_name: String) -> Array:
	return METHODS.get(era_name, METHODS["戦国"])
