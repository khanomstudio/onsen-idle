extends RefCounted
## 代替わり（百年続く宿）。GameState から使うデータ置き場。
## 仕様は Notion の「ゲームの目的：代替わりと『あなたも宿の客』」。
##
## 1代ごとに時代が進む。その時代の目標を達成すると「代を譲る」ができ、次の時代で最初からやり直す。
## 譲るとき、その代の功績から家訓の候補が3つ出て、1つだけ選んで次の代に残す。
## 引き継げるもの：家訓（代々たまっていく）、伝説の従業員（次の代で子や孫が雇用所に来る）、
##                 湯治の記録、代々の記録（年表）。
## 最初からになるもの：お金・湯船・従業員・宿のスキル・アイテム・源泉・改装・食材・雇用所のランク。
##
## 初代は、オートで遊んでおよそ1時間で目標に届くように合わせてある（Steam の2時間以内に代替わりを見せる）。
## 測り方は tools/simulate.tscn（README の「初代の長さを測る」）。

## tint：景色にうすくかける色（時代の空気。戦国は古い紙の色、宇宙は青く暗く）
const ERAS := [
	{"name": "戦国", "tint": Color(1.0, 0.95, 0.86), "title": "戦国の湯治場", "goal": {"stars": 4, "springs": 4, "earned": 6000000.0},
		"desc": "合戦帰りの武将や足軽が傷を癒しに来る"},
	{"name": "江戸", "tint": Color(1.0, 0.97, 0.9), "title": "街道の湯宿", "goal": {"stars": 5, "springs": 5, "earned": 3.0e7},
		"desc": "旅人や飛脚、浮世絵師でにぎわう湯治場ブーム"},
	{"name": "明治", "tint": Color(1.0, 0.96, 0.92), "title": "ハイカラな温泉旅館", "goal": {"stars": 5, "springs": 5, "earned": 3.0e8},
		"desc": "鉄道が通り、文豪やハイカラさんが来る"},
	{"name": "大正・昭和", "tint": Color(0.97, 0.95, 0.9), "title": "銀幕の湯の町", "goal": {"stars": 5, "springs": 5, "earned": 1.0e9},
		"desc": "ラジオと映画の時代。機械で深く掘れるようになる"},
	{"name": "現代", "tint": Color(1, 1, 1), "title": "人気の温泉宿", "goal": {"stars": 5, "springs": 5, "earned": 3.0e9},
		"desc": "家族連れ、会社員、外国人観光客。サウナブーム"},
	{"name": "近未来", "tint": Color(0.92, 0.97, 1.0), "title": "全自動の湯", "goal": {"stars": 5, "springs": 5, "earned": 3.0e10},
		"desc": "ロボットやアンドロイドが働き、泊まりに来る"},
	{"name": "宇宙", "tint": Color(0.8, 0.84, 1.0), "title": "軌道上のスパ", "goal": {"stars": 5, "springs": 5, "earned": 3.0e11},
		"desc": "宇宙人や宇宙飛行士が無重力の湯につかる"},
	{"name": "時空の果て", "tint": Color(0.95, 0.87, 1.0), "title": "最初の源泉", "goal": {"stars": 5, "springs": 5, "earned": 3.0e12},
		"desc": "あらゆる時代の人が集まる。最初の源泉はここにある"},
]

const MAX_LEGENDS := 3        # 代を譲るときに伝説に選べる人数

## 家訓。代を譲るとき、その代の功績（feat）が多いものから3つ候補に出る。
## 同じ家訓を別の代でもう一度選ぶと、効き目が重なる。
##   feat  功績の名前（GameState.feats のキー。baths / springs / kitchen / levels は譲るときの値、
##         earned は「稼いだ額 ÷ その時代の目標」）
##   norm  「ふつうの初代」くらいの功績の量。功績 ÷ norm が大きいほど候補に出やすい
## effect のキー
##   income          収入 +割合
##   event_gap / guest_reward / chase_reward / team_xp / drill_speed   GameState.bonus と同じ
##   rating_onsen / rating_food   温泉・料理の評価 +値
##   quest_power     遠征の能力 +割合
##   start_baths     代の始めの湯船 +数
##   start_office    代の始めの雇用所のランク +数
##   legend_bonus    伝説の子や孫の能力 +値
##   spring_discount 採掘の値段 −割合
##   totonoi         ととのいの収入の倍率 +値
const KAKUN := [
	{"id": "matasenai", "name": "客を待たせない", "feat": "welcomed", "norm": 20.0,
		"desc": "客がよく来て、おもてなしの報酬 +30%", "effect": {"event_gap": 0.15, "guest_reward": 0.30}},
	{"id": "yu_taisetsu", "name": "湯を大切に", "feat": "springs", "norm": 4.0,
		"desc": "温泉の評価 +20", "effect": {"rating_onsen": 20}},
	{"id": "horeba", "name": "掘れば湧く", "feat": "digs", "norm": 4.0,
		"desc": "採掘 +30%・採掘の値段 −30%", "effect": {"drill_speed": 0.30, "spring_discount": 0.30}},
	{"id": "kemono", "name": "獣と共に生きる", "feat": "chased", "norm": 35.0,
		"desc": "動物を追い払ったご褒美 +50%", "effect": {"chase_reward": 0.50}},
	{"id": "bumon", "name": "武門の誉れ", "feat": "hunts", "norm": 4.0,
		"desc": "遠征の能力 +20%", "effect": {"quest_power": 0.20}},
	{"id": "manabi", "name": "学びを尊ぶ", "feat": "licenses", "norm": 3.0,
		"desc": "従業員の経験値 +25%", "effect": {"team_xp": 0.25}},
	{"id": "hito_shiro", "name": "人は城", "feat": "hires", "norm": 10.0,
		"desc": "代の始めから雇用所★+1", "effect": {"start_office": 1}},
	{"id": "shinise", "name": "老舗の看板", "feat": "baths", "norm": 60.0,
		"desc": "代の始めから湯の質 +10", "effect": {"start_baths": 10}},
	{"id": "hanjou", "name": "商売繁盛", "feat": "earned", "norm": 1.2,
		"desc": "収入 +30%", "effect": {"income": 0.30}},
	{"id": "ryouri", "name": "料理自慢", "feat": "kitchen", "norm": 3.0,
		"desc": "料理の評価 +20", "effect": {"rating_food": 20}},
	{"id": "toji", "name": "湯治の心", "feat": "totonoi", "norm": 2.0,
		"desc": "ととのいの収入 ×1.5 → ×1.75", "effect": {"totonoi": 0.25}},
	{"id": "chisuji", "name": "名人の血筋", "feat": "levels", "norm": 80.0,
		"desc": "伝説の子や孫の能力 +10", "effect": {"legend_bonus": 10}},
]

const CHOICES := 3   # 代を譲るときに出る家訓の候補の数


static func era(generation: int) -> Dictionary:
	return ERAS[clampi(generation - 1, 0, ERAS.size() - 1)]


static func kakun_def(id: String) -> Dictionary:
	for d in KAKUN:
		if d["id"] == id:
			return d
	return {}


## 代々の家訓 [{id, generation, era}] の効き目の合計
static func kakun_sum(rules: Array, key: String) -> float:
	var total := 0.0
	for r in rules:
		total += float(kakun_def(str(r.get("id", ""))).get("effect", {}).get(key, 0.0))
	return total


## 功績から家訓の候補を選ぶ（多い順。同点や功績がないものは乱数で決める）
static func choices(feats: Dictionary, rng: RandomNumberGenerator) -> Array:
	var scored := []
	for d in KAKUN:
		var v := float(feats.get(d["feat"], 0.0)) / float(d["norm"])
		scored.append({"id": d["id"], "score": v + rng.randf() * 0.05})
	scored.sort_custom(func(a, b): return a["score"] > b["score"])
	return scored.slice(0, CHOICES).map(func(x): return x["id"])
