extends RefCounted
## 従業員の能力値（5つ）、役割の適性、生まれつきの特技。GameState から使うデータ置き場。
## 仕様は Notion の「パラメータ設計（能力値・特技・施設）」。
##
## 能力値は 1〜100。雇うとき、名前ごとの得意な能力にばらつきを乗せて決まる。
## レベルが上がるたびに少しずつ伸び、伸び方は性格で変わる。
##
## 能力が効くところ
##   体力・器用・胆力 … 湯番の適性
##   器用・知恵       … 料理人の適性
##   愛想・知恵       … 受付の適性
##   知恵             … 経験値のたまりやすさ（50 で等倍、100 で 1.25 倍）
##   愛想             … 受付にいる人のうち一番高い愛想で、おもてなしの報酬が上がる
##   胆力             … 一番度胸のある人の胆力で、動物を追い払ったご褒美が上がる

const STATS := ["体力", "器用", "愛想", "知恵", "胆力"]
const STAT_MIN := 1
const STAT_MAX := 100
const DEFAULT_STAT := 40
const SPREAD := 10            # 雇うときのばらつき（±）

## 名前ごとの得意な能力（書いていない能力は DEFAULT_STAT）
const NAME_BASE := {
	"ゆず": {"愛想": 70, "知恵": 55},
	"こはく": {"知恵": 70, "器用": 55},
	"すず": {"愛想": 65, "器用": 50},
	"はな": {"愛想": 75, "体力": 45},
	"そら": {"体力": 65, "胆力": 55},
	"もも": {"愛想": 70, "体力": 45},
	"りん": {"器用": 65, "知恵": 60},
	"たろう": {"体力": 70, "胆力": 60},
	"げん": {"器用": 75, "胆力": 65},
	"うめ": {"知恵": 70, "器用": 60, "体力": 30},
	"きく": {"器用": 65, "愛想": 55},
	"ぽん": {"体力": 60, "胆力": 70},
	"なぎ": {"胆力": 60, "知恵": 55},
	"ちよ": {"知恵": 65, "愛想": 60},
}

## レベルが1つ上がったときの伸び。全員どの能力も +1、性格の得意な能力はさらに +2
const GROWTH_BASE := 1
const GROWTH_FAVORED := {
	"働き者": "体力",
	"物覚えがいい": "知恵",
	"のんびり": "愛想",
	"ふつう": "",            # ふつうはランダムな能力が1つ +2
}
const GROWTH_EXTRA := 2

## 役割の働きの計算に使う能力の重み
const ROLE_WEIGHTS := {
	"受付": {"愛想": 0.6, "知恵": 0.4},
	"湯番": {"体力": 0.5, "器用": 0.3, "胆力": 0.2},
	"料理人": {"器用": 0.6, "知恵": 0.4},
}

## ランクの境目（この値以上でそのランク）
const RANKS := [[80, "S"], [65, "A"], [50, "B"], [35, "C"], [0, "D"]]

## 生まれつきの特技
##   effect のキーは GameState.member_bonus() で足し合わせる
##     guest_reward / drill_speed / feed_discount / event_gap / power / rating … 従業員スキルと同じ
##     team_xp       ほかの従業員の経験値 +割合
##     cost_discount 湯船・改装・台所の値段 −割合
##     tame          懐くまでの回数 −回数
##     nerve         胆力として足す値（動物の追い払い）
##     bear          1人でクマを追い払える
##   role  … その役割のときだけ効く
##   hours … [始まり, 終わり) の時刻（PCの時計）だけ効く。日をまたいでもよい
const TALENTS := {
	"kanban": {"name": "看板娘", "desc": "受付のとき、客の報酬 +20%", "role": "受付", "effect": {"guest_reward": 0.20}},
	"kairiki": {"name": "怪力", "desc": "胆力 +30 として動物を追い払う。クマも1人で追い払える", "effect": {"nerve": 30, "bear": 1}},
	"mekiki": {"name": "湯の目利き", "desc": "採掘の速さ +25%", "effect": {"drill_speed": 0.25}},
	"houchou": {"name": "包丁一筋", "desc": "料理人のとき、料理の評価 +8", "role": "料理人", "effect": {"rating": 8}},
	"hayaoki": {"name": "早起き", "desc": "朝（5〜9時）は働き +30%", "hours": [5, 9], "effect": {"power": 0.30}},
	"yorugata": {"name": "夜型", "desc": "夜（20〜2時）は働き +30%", "hours": [20, 2], "effect": {"power": 0.30}},
	"doubutsu": {"name": "動物好き", "desc": "餌代 −30%、懐くまでの回数 −1", "effect": {"feed_discount": 0.30, "tame": 1}},
	"monoshiri": {"name": "物知り", "desc": "珍しい客がよく来る（イベントの間隔 −10%）", "effect": {"event_gap": 0.10}},
	"sewayaki": {"name": "世話焼き", "desc": "ほかの従業員の経験値 +10%", "effect": {"team_xp": 0.10}},
	"kenyaku": {"name": "倹約家", "desc": "湯船と改装の値段 −5%", "effect": {"cost_discount": 0.05}},
}
const TWO_TALENTS_CHANCE := 0.3


# ---------------------------------------------------------------- 能力値

## 名前に合わせて能力値を作る
static func roll_stats(name_: String, rng: RandomNumberGenerator) -> Dictionary:
	var base: Dictionary = NAME_BASE.get(name_, {})
	var out := {}
	for s in STATS:
		out[s] = clampi(int(base.get(s, DEFAULT_STAT)) + rng.randi_range(-SPREAD, SPREAD), STAT_MIN, STAT_MAX)
	return out


## レベルが1つ上がったときに能力を伸ばす
static func grow(member: Dictionary, rng: RandomNumberGenerator) -> void:
	var stats: Dictionary = member["stats"]
	var fav: String = GROWTH_FAVORED.get(member.get("trait", "ふつう"), "")
	if fav == "":
		fav = STATS[rng.randi_range(0, STATS.size() - 1)]
	for s in STATS:
		var add := GROWTH_BASE + (GROWTH_EXTRA if s == fav else 0)
		stats[s] = mini(STAT_MAX, int(stats.get(s, DEFAULT_STAT)) + add)


static func stat(member: Dictionary, s: String) -> int:
	return int(member.get("stats", {}).get(s, DEFAULT_STAT))


static func rank(value: float) -> String:
	for r in RANKS:
		if value >= r[0]:
			return r[1]
	return "D"


# ---------------------------------------------------------------- 適性

## 役割の適性の値（1〜100）
static func aptitude(member: Dictionary, role: String) -> float:
	var total := 0.0
	var weights: Dictionary = ROLE_WEIGHTS.get(role, {})
	for s in weights:
		total += stat(member, s) * float(weights[s])
	return total


## 適性による働きの倍率。適性 50 で等倍、80 で 1.3 倍、20 で 0.7 倍
static func aptitude_multiplier(member: Dictionary, role: String = "") -> float:
	return 0.5 + aptitude(member, role if role != "" else member["role"]) / 100.0


## いちばん向いている役割
static func best_role(member: Dictionary) -> String:
	var best := ""
	var best_v := -1.0
	for role in ROLE_WEIGHTS:
		var v := aptitude(member, role)
		if v > best_v:
			best_v = v
			best = role
	return best


## 知恵による経験値の倍率（50 で等倍）
static func xp_multiplier(member: Dictionary) -> float:
	return 0.75 + stat(member, "知恵") / 200.0


# ---------------------------------------------------------------- 特技

static func roll_talents(rng: RandomNumberGenerator, two_chance: float = TWO_TALENTS_CHANCE) -> Array:
	var pool := TALENTS.keys()
	var out := []
	var count := 2 if rng.randf() < two_chance else 1
	for _i in count:
		var id: String = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(id)
		out.append(id)
	return out


static func talent_def(id: String) -> Dictionary:
	return TALENTS.get(id, {})


static func talent_names(member: Dictionary) -> Array:
	var out := []
	for id in member.get("talents", []):
		out.append(talent_def(id).get("name", id))
	return out


## 特技の効果の合計。hour はいまの時刻（0〜23）
static func talent_sum(member: Dictionary, key: String, hour: int) -> float:
	var total := 0.0
	for id in member.get("talents", []):
		var def := talent_def(id)
		if def.is_empty():
			continue
		if def.has("role") and def["role"] != member["role"]:
			continue
		if def.has("hours") and not in_hours(hour, def["hours"]):
			continue
		total += float(def["effect"].get(key, 0.0))
	return total


static func in_hours(hour: int, span: Array) -> bool:
	var a := int(span[0])
	var b := int(span[1])
	if a <= b:
		return hour >= a and hour < b
	return hour >= a or hour < b
