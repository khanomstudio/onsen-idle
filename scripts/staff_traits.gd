extends RefCounted
## 従業員の能力値（5つ）、役割の適性、生まれつきの特技。GameState から使うデータ置き場。
## 仕様は Notion の「パラメータ設計（能力値・特技・施設）」。
##
## 能力値は 1〜100。雇うとき、名前ごとの得意な能力にばらつきを乗せて決まる。
## レベルが上がるたびに少しずつ伸び、伸び方は性格で変わる。
##
## 能力が効くところ
##   役割の適性 … roles.gd の weights（例：受付は愛想と知恵）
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
	"わかば": {"器用": 65, "愛想": 55},
	"しん": {"胆力": 65, "器用": 60},
	"とめ": {"知恵": 70, "愛想": 60, "体力": 30},
	"てつ": {"体力": 65, "器用": 65},
	"さくら": {"愛想": 70, "体力": 50},
	"あかね": {"体力": 60, "愛想": 60},
	"まさ": {"器用": 70, "胆力": 55},
	"ひかり": {"愛想": 75, "知恵": 50},
	"けい": {"知恵": 75, "器用": 55},
	"まつ": {"知恵": 65, "器用": 65, "体力": 30},
	"はやて": {"体力": 70, "胆力": 65},
	"すみれ": {"器用": 60, "知恵": 60},
	"とく": {"胆力": 70, "知恵": 60, "体力": 35},
	"ちとせ": {"知恵": 65, "愛想": 60},
	"ろく": {"器用": 70, "知恵": 60},
	"くるみ": {"愛想": 70, "器用": 50},
	"あおい": {"体力": 65, "器用": 60},
	"こむぎ": {"愛想": 70, "器用": 55},
	"まめ": {"体力": 65, "愛想": 55},
	"ゆき": {"知恵": 75, "愛想": 55, "体力": 30},
	"だいご": {"体力": 70, "胆力": 60},
	"もえ": {"愛想": 70, "体力": 50},
	"しゅう": {"知恵": 65, "胆力": 55},
	"ほのか": {"器用": 65, "愛想": 60},
	"きいち": {"体力": 60, "器用": 60},
	"しず": {"愛想": 70, "知恵": 60},
	"かえで": {"体力": 65, "胆力": 60},
	"ぎん": {"知恵": 70, "器用": 55},
	"へい": {"器用": 70, "胆力": 60, "体力": 35},
	"ふじ": {"愛想": 65, "知恵": 60},
	"いさむ": {"体力": 70, "胆力": 60},
	"つばめ": {"器用": 65, "愛想": 60},
	"げんさい": {"知恵": 70, "胆力": 65, "体力": 35},
	"みかん": {"愛想": 75, "体力": 45},
	"あさひ": {"体力": 65, "胆力": 60},
	"しらゆき": {"知恵": 65, "器用": 60},
	"さよ": {"器用": 70, "愛想": 55},
	"おさむ": {"知恵": 75, "器用": 50},
	"なつ": {"愛想": 75, "体力": 50},
	"たけ": {"体力": 70, "胆力": 65},
	"ふみ": {"愛想": 65, "知恵": 60},
	"りょう": {"体力": 75, "胆力": 55},
	"ちか": {"愛想": 70, "器用": 55},
	"じん": {"胆力": 70, "器用": 60},
	"えま": {"愛想": 70, "知恵": 55},
	"ごろう": {"器用": 70, "体力": 55},
}

## 性格（セーブでは "trait"）。雇うときに決まり、ずっと変わらない
##   mods … 雇うときの能力の上げ下げ
##   grow … レベルが上がったときに大きく伸びる能力（"" ならランダムに1つ）
##   xp   … 経験値のたまりやすさ
##   weight … 来やすさ
const PERSONALITIES := {
	"ふつう": {"mods": {}, "grow": "", "xp": 1.0, "weight": 30, "desc": "どの能力もふつう。伸びる能力はその時しだい"},
	"働き者": {"mods": {"体力": 8, "愛想": -4}, "grow": "体力", "xp": 1.5, "weight": 15, "desc": "体力が高く、経験をよく積む。少し無愛想"},
	"物覚えがいい": {"mods": {"知恵": 8, "体力": -4}, "grow": "知恵", "xp": 2.0, "weight": 7, "desc": "知恵が高く、経験がとてもたまりやすい。体は弱め"},
	"のんびり": {"mods": {"愛想": 10, "胆力": -4}, "grow": "愛想", "xp": 0.7, "weight": 10, "desc": "愛想がよく客に好かれる。経験はゆっくり"},
	"几帳面": {"mods": {"器用": 10, "胆力": -5}, "grow": "器用", "xp": 1.0, "weight": 10, "desc": "器用で仕事がていねい。こわがり"},
	"豪胆": {"mods": {"胆力": 12, "器用": -5}, "grow": "胆力", "xp": 1.0, "weight": 10, "desc": "肝がすわっていて腕試しや動物に強い。手先は大ざっぱ"},
	"人なつこい": {"mods": {"愛想": 8, "知恵": -3}, "grow": "愛想", "xp": 1.1, "weight": 10, "desc": "だれとでもすぐ仲良くなる"},
	"照れ屋": {"mods": {"知恵": 6, "器用": 6, "愛想": -8}, "grow": "知恵", "xp": 1.0, "weight": 8, "desc": "人前は苦手だが、頭も手先もよく回る"},
}

## レベルが1つ上がったときの伸び。全員どの能力も +1、性格の得意な能力はさらに +2（レア度が高いと、もっと伸びる）
const GROWTH_BASE := 1
const GROWTH_EXTRA := 2

## レア度（★1〜★6）。雇うときに決まる。高いほど能力が高く、よく伸びる。雇用所のランクが高いほど、高いレア度が来やすい
const RARITY_WEIGHTS := [52.0, 30.0, 13.0, 4.0, 1.0, 0.25]
const RARITY_STAT := [0, 4, 8, 13, 20, 28]       # 雇うときに全部の能力に足す
const RARITY_GROWTH := [0, 0, 1, 1, 2, 3]       # レベルが上がったとき、得意な能力にさらに足す
const RARITY_LUCK_PER_OFFICE := 0.25            # 雇用所のランク1つごとに、★2以上の来やすさが（1+これ）^(★-1) 倍
const RARITY_NAMES := ["並", "良", "上", "特上", "伝説", "幻"]

## 役割の働きの計算に使う能力の重みは roles.gd の weights
const Roles := preload("res://scripts/roles.gd")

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
	"kenyaku": {"name": "倹約家", "desc": "湯の質と改装の値段 −5%", "effect": {"cost_discount": 0.05}},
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
	var fav: String = personality(member)["grow"]
	if fav == "":
		fav = STATS[rng.randi_range(0, STATS.size() - 1)]
	for s in STATS:
		var add := GROWTH_BASE + (GROWTH_EXTRA + int(RARITY_GROWTH[rarity(member) - 1]) if s == fav else 0)
		stats[s] = mini(STAT_MAX, int(stats.get(s, DEFAULT_STAT)) + add)


# ---------------------------------------------------------------- 性格とレア度

static func personality(member: Dictionary) -> Dictionary:
	return PERSONALITIES.get(str(member.get("trait", "ふつう")), PERSONALITIES["ふつう"])


static func roll_personality(rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in PERSONALITIES:
		total += float(PERSONALITIES[k]["weight"])
	var x := rng.randf() * total
	for k in PERSONALITIES:
		x -= float(PERSONALITIES[k]["weight"])
		if x <= 0.0:
			return k
	return "ふつう"


static func roll_rarity(rng: RandomNumberGenerator, office_level: int) -> int:
	var luck := 1.0 + RARITY_LUCK_PER_OFFICE * maxi(0, office_level - 1)
	var w := []
	var total := 0.0
	for i in RARITY_WEIGHTS.size():
		var v: float = RARITY_WEIGHTS[i] * pow(luck, i)
		w.append(v)
		total += v
	var x := rng.randf() * total
	for i in w.size():
		x -= w[i]
		if x <= 0.0:
			return i + 1
	return 1


## 雇うときの能力に、性格とレア度の分を足す
static func apply_birth(member: Dictionary) -> void:
	var stats: Dictionary = member["stats"]
	var mods: Dictionary = personality(member)["mods"]
	var plus: int = RARITY_STAT[rarity(member) - 1]
	for s in STATS:
		stats[s] = clampi(int(stats.get(s, DEFAULT_STAT)) + int(mods.get(s, 0)) + plus, STAT_MIN, STAT_MAX)


## レア度（★の数）。レア度がない古いセーブの人は、能力の平均から決める
static func rarity(member: Dictionary) -> int:
	if member.has("rarity"):
		return clampi(int(member["rarity"]), 1, RARITY_NAMES.size())
	var avg := 0.0
	for s in STATS:
		avg += stat(member, s)
	avg /= STATS.size()
	return 4 if avg >= 70 else 3 if avg >= 60 else 2 if avg >= 50 else 1


## 総合力：能力の合計に、レベルの分を掛けたもの（一覧の並び替えと「総合」の表示用）
static func overall(member: Dictionary) -> int:
	var sum := 0
	for s in STATS:
		sum += stat(member, s)
	return int(sum * (1.0 + 0.05 * (int(member.get("level", 1)) - 1)))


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
	var weights: Dictionary = Roles.get_def(role).get("weights", {})
	for s in weights:
		total += stat(member, s) * float(weights[s])
	return total


## 適性による働きの倍率。適性 50 で等倍、80 で 1.3 倍、20 で 0.7 倍
static func aptitude_multiplier(member: Dictionary, role: String = "") -> float:
	return 0.5 + aptitude(member, role if role != "" else member["role"]) / 100.0


## いちばん向いている役割（roles の中から）
static func best_role(member: Dictionary, roles: Array) -> String:
	var best := ""
	var best_v := -1.0
	for role in roles:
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
