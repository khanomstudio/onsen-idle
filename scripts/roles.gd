extends RefCounted
## 従業員の役割。GameState・StaffTraits・StaffSkills から使うデータ置き場。
##
## 1つの役割が持つもの
##   art     立ち絵とドット絵の服（art/portraits/<名前>_<art>.png、art/placeholder/body_<art>.png）
##   hat     ドット絵の帽子（art/placeholder/hat_<hat>.png、なければ空）
##   weights 働きの計算に使う能力の重み（適性）
##   per_lv  レベル1あたりの効果（レベル × 適性 × 装備 × 技 で掛かる）
##   rating  技「〜の評価」が上がる評価（inn / onsen / food）
##   unlock  雇用所のランクがこれ以上になると雇える・付け替えられる
##   specials 技のツリーの右下（その役割ならではの技）2つ
##
## per_lv のキー
##   flat          毎秒 +円
##   bath          湯船の収入 +割合
##   mult          収入全体 +割合
##   rating_inn / rating_onsen / rating_food  評価 +値
##   guest_reward / event_gap / drill_speed / cost_discount / chase_reward / team_xp / offline_hours
##                 GameState.bonus() と同じ（宿全体に効く）
##   produce_veg / produce_fish / produce_meat / produce_sansai  食材を毎秒とる量
##   cook          食材を使う量（料理人）

const DEFS := {
	"受付": {
		"art": "desk", "hat": "", "unlock": 1, "rating": "inn",
		"desc": "客を迎える。収入と宿の評価が上がる",
		"weights": {"愛想": 0.6, "知恵": 0.4},
		"per_lv": {"flat": 0.5, "rating_inn": 3},
		"specials": [
			{"name": "名前を覚える", "desc": "客の報酬 +15%", "effect": {"guest_reward": 0.15}},
			{"name": "予約帳", "desc": "イベントが5%よく起きる", "effect": {"event_gap": 0.05}},
		],
	},
	"仲居": {
		"art": "nakai", "hat": "", "unlock": 1, "rating": "inn",
		"desc": "客室のお世話。客の報酬と宿の評価が上がる",
		"weights": {"愛想": 0.5, "器用": 0.3, "体力": 0.2},
		"per_lv": {"flat": 0.3, "guest_reward": 0.02, "rating_inn": 2},
		"specials": [
			{"name": "心づくし", "desc": "客の報酬 +20%", "effect": {"guest_reward": 0.20}},
			{"name": "気配り", "desc": "ほかの従業員の経験値 +5%", "effect": {"team_xp": 0.05}},
		],
	},
	"湯番": {
		"art": "bath", "hat": "band", "unlock": 1, "rating": "onsen",
		"desc": "湯船の番。湯船の収入と温泉の評価が上がる",
		"weights": {"体力": 0.5, "器用": 0.3, "胆力": 0.2},
		"per_lv": {"bath": 0.10, "rating_onsen": 3},
		"specials": [
			{"name": "見張り番", "desc": "サルとタヌキを自動で追い払う", "effect": {"guard": ["monkey", "tanuki"]}},
			{"name": "源泉の目利き", "desc": "採掘 +15%", "effect": {"drill_speed": 0.15}},
		],
	},
	"料理人": {
		"art": "cook", "hat": "cook", "unlock": 1, "rating": "food",
		"desc": "料理を作る。収入全体と料理の評価が上がり、食材を使う",
		"weights": {"器用": 0.6, "知恵": 0.4},
		"per_lv": {"mult": 0.05, "rating_food": 3, "cook": 1.0},
		"specials": [
			{"name": "仕込み上手", "desc": "客の報酬 +15%", "effect": {"guest_reward": 0.15}},
			{"name": "残り物の工夫", "desc": "餌代 −25%", "effect": {"feed_discount": 0.25}},
		],
	},
	"番頭": {
		"art": "banto", "hat": "", "unlock": 2, "rating": "inn",
		"desc": "宿を取り仕切る。収入全体とほかの人の育ちが上がる",
		"weights": {"知恵": 0.6, "愛想": 0.4},
		"per_lv": {"mult": 0.02, "team_xp": 0.02},
		"specials": [
			{"name": "そろばん", "desc": "湯船と改装の値段 −5%", "effect": {"cost_discount": 0.05}},
			{"name": "人を育てる", "desc": "ほかの従業員の経験値 +10%", "effect": {"team_xp": 0.10}},
		],
	},
	"庭師": {
		"art": "niwashi", "hat": "straw", "unlock": 2, "rating": "onsen",
		"desc": "庭を手入れする。宿と温泉の評価が上がる",
		"weights": {"器用": 0.6, "体力": 0.4},
		"per_lv": {"rating_inn": 2, "rating_onsen": 1},
		"specials": [
			{"name": "四季の庭", "desc": "イベントが5%よく起きる", "effect": {"event_gap": 0.05}},
			{"name": "見事な松", "desc": "客の報酬 +10%", "effect": {"guest_reward": 0.10}},
		],
	},
	"農家": {
		"art": "farmer", "hat": "straw", "unlock": 2, "rating": "food",
		"desc": "畑で野菜を育てる。料理人が使う",
		"weights": {"体力": 0.5, "知恵": 0.5},
		"per_lv": {"produce_veg": 0.02},
		"specials": [
			{"name": "畑の残り", "desc": "餌代 −20%", "effect": {"feed_discount": 0.20}},
			{"name": "自給自足", "desc": "湯船と改装の値段 −3%", "effect": {"cost_discount": 0.03}},
		],
	},
	"漁師": {
		"art": "fisher", "hat": "band", "unlock": 2, "rating": "food",
		"desc": "川や海で魚をとる。料理人が使う",
		"weights": {"体力": 0.5, "胆力": 0.5},
		"per_lv": {"produce_fish": 0.02},
		"specials": [
			{"name": "朝獲れ", "desc": "客の報酬 +10%", "effect": {"guest_reward": 0.10}},
			{"name": "海の男", "desc": "動物のご褒美 +30%", "effect": {"chase_reward": 0.30}},
		],
	},
	"掘削師": {
		"art": "digger", "hat": "helmet", "unlock": 3, "rating": "onsen",
		"desc": "源泉を掘る。採掘が速くなる",
		"weights": {"体力": 0.6, "胆力": 0.4},
		"per_lv": {"drill_speed": 0.08},
		"specials": [
			{"name": "掘り当て名人", "desc": "採掘 +30%", "effect": {"drill_speed": 0.30}},
			{"name": "安上がり", "desc": "湯船と改装の値段 −3%", "effect": {"cost_discount": 0.03}},
		],
	},
	"猟師": {
		"art": "hunter", "hat": "cap", "unlock": 3, "rating": "food",
		"desc": "山で猪や鹿をとる。料理人が使い、動物のご褒美も上がる",
		"weights": {"胆力": 0.5, "器用": 0.5},
		"per_lv": {"produce_meat": 0.02, "chase_reward": 0.03},
		"specials": [
			{"name": "猪撃ち", "desc": "イノシシを自動で追い払う", "effect": {"guard": ["boar"]}},
			{"name": "山の知恵", "desc": "動物のご褒美 +50%", "effect": {"chase_reward": 0.50}},
		],
	},
	"山菜採り": {
		"art": "forager", "hat": "kasa", "unlock": 3, "rating": "food",
		"desc": "山できのこや山菜をとる。料理人が使う",
		"weights": {"知恵": 0.6, "体力": 0.4},
		"per_lv": {"produce_sansai": 0.02},
		"specials": [
			{"name": "山の噂", "desc": "イベントが5%よく起きる", "effect": {"event_gap": 0.05}},
			{"name": "薬草", "desc": "留守中に進む時間 +1時間", "effect": {"offline_hours": 1.0}},
		],
	},
	"用心棒": {
		"art": "guard", "hat": "", "unlock": 3, "rating": "inn",
		"desc": "宿を守る。レベル3でサルとタヌキ、6でイノシシ、10でクマを追い払う",
		"weights": {"胆力": 0.7, "体力": 0.3},
		"per_lv": {"chase_reward": 0.05},
		"specials": [
			{"name": "仁王立ち", "desc": "サル・タヌキ・イノシシを自動で追い払う", "effect": {"guard": ["monkey", "tanuki", "boar"]}},
			{"name": "クマよけ", "desc": "クマも自動で追い払う", "effect": {"guard": ["bear"]}},
		],
	},
	"エンジニア": {
		"art": "engineer", "hat": "goggles", "unlock": 4, "rating": "onsen",
		"desc": "設備を直す。値段が下がり、温泉の評価が上がる",
		"weights": {"知恵": 0.5, "器用": 0.5},
		"per_lv": {"cost_discount": 0.01, "rating_onsen": 2},
		"specials": [
			{"name": "掘削機の改造", "desc": "採掘 +20%", "effect": {"drill_speed": 0.20}},
			{"name": "省エネ", "desc": "湯船と改装の値段 −5%", "effect": {"cost_discount": 0.05}},
		],
	},
	"広報": {
		"art": "pr", "hat": "", "unlock": 4, "rating": "inn",
		"desc": "宿を宣伝する。イベントがよく起き、収入全体が少し上がる",
		"weights": {"愛想": 0.6, "知恵": 0.4},
		"per_lv": {"event_gap": 0.015, "mult": 0.01},
		"specials": [
			{"name": "バズる", "desc": "イベントが8%よく起きる", "effect": {"event_gap": 0.08}},
			{"name": "口コミ", "desc": "客の報酬 +15%", "effect": {"guest_reward": 0.15}},
		],
	},
	"SE": {
		"art": "se", "hat": "headset", "unlock": 5, "rating": "inn",
		"desc": "予約の仕組みを作る。留守中に進む時間が延び、イベントもよく起きる",
		"weights": {"知恵": 0.8, "器用": 0.2},
		"per_lv": {"offline_hours": 0.25, "event_gap": 0.01},
		"specials": [
			{"name": "自動化", "desc": "留守中に進む時間 +2時間", "effect": {"offline_hours": 2.0}},
			{"name": "勉強会", "desc": "ほかの従業員の経験値 +10%", "effect": {"team_xp": 0.10}},
		],
	},
	# ---- 上級職：職歴（その役割で働いた長さ）と資格がそろうと転職できる。雇用所には来ない
	"女将": {
		"art": "okami", "hat": "", "unlock": 1, "rating": "inn", "advanced": true,
		"requires": {"career": {"受付": 2, "仲居": 2}, "license": "egao1"},
		"desc": "宿の顔。収入・客の報酬・宿の評価がまとめて上がる",
		"weights": {"愛想": 0.6, "知恵": 0.2, "器用": 0.2},
		"per_lv": {"flat": 1.0, "guest_reward": 0.04, "rating_inn": 5, "mult": 0.02},
		"specials": [
			{"name": "女将の挨拶", "desc": "客の報酬 +25%", "effect": {"guest_reward": 0.25}},
			{"name": "宿の顔", "desc": "イベントが8%よく起きる", "effect": {"event_gap": 0.08}},
		],
	},
	"板長": {
		"art": "itacho", "hat": "", "unlock": 1, "rating": "food", "advanced": true,
		"requires": {"career": {"料理人": 3}, "license": "houchou2"},
		"desc": "台所の長。収入全体と料理の評価が大きく上がる",
		"weights": {"器用": 0.7, "知恵": 0.3},
		"per_lv": {"mult": 0.08, "rating_food": 5, "cook": 1.5},
		"specials": [
			{"name": "名物の献立", "desc": "客の報酬 +25%", "effect": {"guest_reward": 0.25}},
			{"name": "弟子を育てる", "desc": "ほかの従業員の経験値 +10%", "effect": {"team_xp": 0.10}},
		],
	},
	"湯守": {
		"art": "yumori", "hat": "band", "unlock": 1, "rating": "onsen", "advanced": true,
		"requires": {"career": {"湯番": 3}, "license": "yukagen"},
		"desc": "源泉を守る名人。湯船の収入と温泉の評価が大きく上がる",
		"weights": {"体力": 0.4, "器用": 0.4, "知恵": 0.2},
		"per_lv": {"bath": 0.18, "rating_onsen": 5},
		"specials": [
			{"name": "湯の声を聞く", "desc": "採掘 +30%", "effect": {"drill_speed": 0.30}},
			{"name": "山の守り", "desc": "サル・タヌキ・イノシシを自動で追い払う", "effect": {"guard": ["monkey", "tanuki", "boar"]}},
		],
	},
	"支配人": {
		"art": "shihainin", "hat": "", "unlock": 1, "rating": "inn", "advanced": true,
		"requires": {"career": {"番頭": 2, "広報": 1}, "license": "soroban"},
		"desc": "宿の経営。収入全体・値引き・ほかの人の育ちが上がる",
		"weights": {"知恵": 0.7, "愛想": 0.3},
		"per_lv": {"mult": 0.05, "team_xp": 0.03, "cost_discount": 0.005},
		"specials": [
			{"name": "経営の才", "desc": "湯船と改装の値段 −8%", "effect": {"cost_discount": 0.08}},
			{"name": "人事の目", "desc": "ほかの従業員の経験値 +15%", "effect": {"team_xp": 0.15}},
		],
	},
	"マタギ": {
		"art": "matagi", "hat": "kasa", "unlock": 1, "rating": "food", "advanced": true,
		"requires": {"career": {"猟師": 2, "山菜採り": 1}, "license": "yamaaruki"},
		"desc": "山の達人。肉と山菜をとり、クマも追い払う",
		"weights": {"胆力": 0.5, "体力": 0.3, "知恵": 0.2},
		"per_lv": {"produce_meat": 0.03, "produce_sansai": 0.02, "chase_reward": 0.06},
		"specials": [
			{"name": "クマ撃ち", "desc": "クマを自動で追い払う", "effect": {"guard": ["bear", "boar"]}},
			{"name": "山の恵み", "desc": "客の報酬 +15%", "effect": {"guest_reward": 0.15}},
		],
	},
	"技師長": {
		"art": "gishi", "hat": "goggles", "unlock": 1, "rating": "onsen", "advanced": true,
		"requires": {"career": {"エンジニア": 2, "SE": 1}, "license": "karakuri"},
		"desc": "設備と仕組みの長。値引き・採掘・留守中の時間が上がる",
		"weights": {"知恵": 0.6, "器用": 0.4},
		"per_lv": {"cost_discount": 0.015, "drill_speed": 0.06, "offline_hours": 0.25, "rating_onsen": 2},
		"specials": [
			{"name": "全自動化", "desc": "留守中に進む時間 +3時間", "effect": {"offline_hours": 3.0}},
			{"name": "最新設備", "desc": "採掘 +40%", "effect": {"drill_speed": 0.40}},
		],
	},
}

## 職歴：その役割で働いた時間（秒）でランクが上がる。ランクが高いほどその役割での働き +
const CAREER_RANKS := [
	{"name": "見習い", "sec": 0.0, "power": 0.0},
	{"name": "一人前", "sec": 1800.0, "power": 0.10},
	{"name": "熟練", "sec": 7200.0, "power": 0.25},
	{"name": "達人", "sec": 21600.0, "power": 0.50},
]


static func career_rank(sec: float) -> int:
	var r := 0
	for i in CAREER_RANKS.size():
		if sec >= float(CAREER_RANKS[i]["sec"]):
			r = i
	return r


static func is_advanced(role: String) -> bool:
	return bool(get_def(role).get("advanced", false))

## 用心棒がこのレベル以上なら、その動物を自動で追い払う
const GUARD_LEVELS := {"monkey": 3, "tanuki": 3, "boar": 6, "bear": 10}

## 食材
const INGREDIENTS := {
	"veg": {"name": "野菜"},
	"fish": {"name": "魚"},
	"meat": {"name": "肉"},
	"sansai": {"name": "山菜"},
}
const INGREDIENT_CAP := 100.0       # 1種類あたり倉庫にためられる量
const COOK_USE := 0.01              # 料理人レベル1が1種類につき毎秒使う量
const INGREDIENT_RATING := 8        # 食材が1種類そろうごとに料理の評価 +8


static func names() -> Array:
	return DEFS.keys()


static func get_def(role: String) -> Dictionary:
	return DEFS.get(role, {})


## 雇用所のランクで解放される役割（上級職は入らない）
static func unlocked(office_level: int) -> Array:
	return DEFS.keys().filter(func(r): return not DEFS[r].get("advanced", false) and int(DEFS[r]["unlock"]) <= office_level)


## 上級職の一覧
static func advanced() -> Array:
	return DEFS.keys().filter(func(r): return DEFS[r].get("advanced", false))
