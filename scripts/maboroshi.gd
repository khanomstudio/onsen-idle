extends RefCounted
## 幻の湯：ゲーム全体の最後の目標。時代ごとに「かけら」が1つずつあり、
## その時代の宿で条件（need）を満たすと自然に見つかる（押さなくても進む）。
## 見つけ損ねたかけらは、最後の時代「時空の果て」でも見つけられる。
## 7つそろうと「幻の湯の復活祭」が起き、収入がずっと REVIVED_MULT 倍になる。
## need のキーは名物客と同じ（GameState.need_met）：stars / springs / spring / baths / kitchen / blend

const SHARD_BONUS := 0.03      # かけら1つにつき、収入 +3%（ずっと）
const FOUND_SEC := 120.0       # かけらを見つけたお祝い：収入の秒数ぶん
const REVIVED_MULT := 1.5      # 幻の湯がよみがえったあとの収入の倍率
const REVIVED_SEC := 1800.0    # 復活祭のご祝儀：収入の秒数ぶん

const SHARDS := [
	{"id": "shizuku", "era": "戦国", "name": "最初のしずく", "need": {"springs": 3, "stars": 3},
		"line": "三つめの泉の底で、ひとしずくだけ色のちがう湯が光っていた"},
	{"id": "yufuda", "era": "江戸", "name": "古い湯札", "need": {"spring": "sulfur", "stars": 4},
		"line": "硫黄の湯けむりの奥から、見たことのない宿の名が入った湯札が出てきた"},
	{"id": "komonjo", "era": "明治・大正", "name": "湯の古文書", "need": {"blend": 1, "stars": 4},
		"line": "湯を混ぜていた番頭が、蔵の奥で『幻の湯』と書かれた古文書を見つけた"},
	{"id": "kiroku", "era": "現代", "name": "泉質の記録", "need": {"springs": 5},
		"line": "五つの泉を調べると、どれにも同じ、名前のない成分がわずかに混じっていた"},
	{"id": "sekkeizu", "era": "近未来", "name": "湯の設計図", "need": {"stars": 5, "springs": 4},
		"line": "ロボット執事が、昔の湯の流れを計算して設計図に起こした"},
	{"id": "hoshinomoto", "era": "宇宙", "name": "星の湯の素", "need": {"spring": "kinsen", "stars": 5},
		"line": "金泉を宇宙で沸かすと、星の光と同じ色に変わった"},
	{"id": "kagi", "era": "時空の果て", "name": "最初の源泉の鍵", "need": {"stars": 5, "springs": 5},
		"line": "すべての時代の湯が、ここで一つの流れに戻ろうとしている"},
]


static func get_def(id: String) -> Dictionary:
	for s in SHARDS:
		if s["id"] == id:
			return s
	return {}
