extends RefCounted
## 代替わり（百年続く宿）。GameState から使うデータ置き場。
## 仕様は Notion の「ゲームの目的：代替わりと『あなたも宿の客』」。
##
## 1代ごとに時代が進む。その時代の目標を達成すると「代を譲る」ができ、次の時代で最初からやり直す。
## 引き継げるもの：宿の格（家訓の木に使う）、伝説の従業員（次の代で子や孫が雇用所に来る）、
##                 湯治の記録、代々の記録。
## 最初からになるもの：お金・湯船・従業員・宿のスキル・アイテム・源泉・改装・食材・雇用所のランク。

const ERAS := [
	{"name": "戦国", "title": "戦国の湯治場", "goal": {"stars": 3, "springs": 1, "earned": 20000.0},
		"desc": "合戦帰りの武将や足軽が傷を癒しに来る"},
	{"name": "江戸", "title": "街道の湯宿", "goal": {"stars": 4, "springs": 2, "earned": 200000.0},
		"desc": "旅人や飛脚、浮世絵師でにぎわう湯治場ブーム"},
	{"name": "明治・大正", "title": "ハイカラな温泉旅館", "goal": {"stars": 4, "springs": 3, "earned": 2000000.0},
		"desc": "鉄道が通り、文豪やハイカラさんが来る"},
	{"name": "現代", "title": "人気の温泉宿", "goal": {"stars": 5, "springs": 4, "earned": 20000000.0},
		"desc": "家族連れ、会社員、外国人観光客。サウナブーム"},
	{"name": "近未来", "title": "全自動の湯", "goal": {"stars": 5, "springs": 5, "earned": 200000000.0},
		"desc": "ロボットやアンドロイドが働き、泊まりに来る"},
	{"name": "宇宙", "title": "軌道上のスパ", "goal": {"stars": 5, "springs": 5, "earned": 2000000000.0},
		"desc": "宇宙人や宇宙飛行士が無重力の湯につかる"},
	{"name": "時空の果て", "title": "最初の源泉", "goal": {"stars": 5, "springs": 5, "earned": 20000000000.0},
		"desc": "あらゆる時代の人が集まる。最初の源泉はここにある"},
]

const MAX_LEGENDS := 3        # 代を譲るときに伝説に選べる人数

## 家訓の木（宿の格で覚える。代を越えてずっと残る）
##   income        収入 +割合
##   event_gap / team_xp / drill_speed  GameState.bonus と同じ
##   start_baths   代の始めの湯船 +数
##   start_office  代の始めの雇用所のランク +数
##   legend_bonus  伝説の子や孫の能力 +値
##   spring_discount 採掘の値段 −割合
##   totonoi       ととのいの収入の倍率 +値
const KAKUN := [
	{"id": "k_r", "parent": "", "name": "創業の心", "desc": "収入 +10%", "cost": 1, "effect": {"income": 0.10}},
	{"id": "k_a", "parent": "k_r", "name": "商売繁盛", "desc": "収入 +20%", "cost": 2, "effect": {"income": 0.20}},
	{"id": "k_a1", "parent": "k_a", "name": "千客万来", "desc": "イベントが10%よく起きる", "cost": 3, "effect": {"event_gap": 0.10}},
	{"id": "k_a2", "parent": "k_a", "name": "老舗の看板", "desc": "代の始めから湯船 +5", "cost": 3, "effect": {"start_baths": 5}},
	{"id": "k_b", "parent": "k_r", "name": "人を大事に", "desc": "従業員の経験値 +20%", "cost": 2, "effect": {"team_xp": 0.20}},
	{"id": "k_b1", "parent": "k_b", "name": "口入れの縁", "desc": "代の始めから雇用所★+1", "cost": 3, "effect": {"start_office": 1}},
	{"id": "k_b2", "parent": "k_b", "name": "名人の血筋", "desc": "伝説の子や孫の能力 +10", "cost": 3, "effect": {"legend_bonus": 10}},
	{"id": "k_c", "parent": "k_r", "name": "湯を守る", "desc": "採掘 +30%", "cost": 2, "effect": {"drill_speed": 0.30}},
	{"id": "k_c1", "parent": "k_c", "name": "源泉の地図", "desc": "採掘の値段 −50%", "cost": 3, "effect": {"spring_discount": 0.50}},
	{"id": "k_c2", "parent": "k_c", "name": "湯治の極意", "desc": "ととのいの収入 ×1.5 → ×1.75", "cost": 3, "effect": {"totonoi": 0.25}},
]


static func era(generation: int) -> Dictionary:
	return ERAS[clampi(generation - 1, 0, ERAS.size() - 1)]


static func kakun_def(id: String) -> Dictionary:
	for d in KAKUN:
		if d["id"] == id:
			return d
	return {}


static func kakun_sum(learned: Array, key: String) -> float:
	var total := 0.0
	for id in learned:
		total += float(kakun_def(id).get("effect", {}).get(key, 0.0))
	return total


## 代を譲るときにもらえる宿の格
static func kaku_gain(earned: float, stars: int, springs: int) -> int:
	return int(sqrt(earned / 1000.0)) + stars * 2 + springs * 3
