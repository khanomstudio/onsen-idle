extends RefCounted
## 客のタイプ。1組の客が来るたびに1つ決まり、好きな施設にお金を多めに使う（1組が使う合計は変わらない）。
## 時代・宿の方針・年中行事・天気で、来やすいタイプが変わる。押さなくても、宿の様子に合った客が来る。
##   pref   … 施設ごとの好み（支払いの割り振りに掛ける）
##   party  … 何人で来るか [最小, 最大]
##   kinds  … 景色を歩く水彩の客の種類（inn_scene.gd の GUEST_WC）
##   min_era … この時代（0＝戦国）より前には来ない

const TYPES := {
	"family": {"name": "家族連れ", "weight": 25.0, "pref": {"bath": 0.9, "food": 1.3, "stay": 0.8, "shop": 1.4}, "party": [3, 3], "kinds": ["dad", "mom", "girl", "father", "woman", "child"], "min_era": 0,
		"desc": "食事とお土産が好き"},
	"couple": {"name": "カップル", "weight": 18.0, "pref": {"bath": 1.1, "food": 1.0, "stay": 1.5, "shop": 0.7}, "party": [2, 2], "kinds": ["woman", "father", "mom", "dad"], "min_era": 0,
		"desc": "泊まりが好き"},
	"solo": {"name": "一人旅", "weight": 25.0, "pref": {"bath": 1.3, "food": 1.1, "stay": 1.0, "shop": 0.6}, "party": [1, 1], "kinds": ["tourist", "traveler", "father"], "min_era": 0,
		"desc": "湯と食事が好き"},
	"foreign": {"name": "外国からの客", "weight": 12.0, "pref": {"bath": 0.9, "food": 1.2, "stay": 0.9, "shop": 1.6}, "party": [1, 2], "kinds": ["traveler", "tourist"], "min_era": 2,
		"desc": "お土産が大好き"},
	"toji": {"name": "湯治客", "weight": 20.0, "pref": {"bath": 1.7, "food": 0.8, "stay": 1.2, "shop": 0.4}, "party": [1, 1], "kinds": ["toji", "granny"], "min_era": 0,
		"desc": "湯が大好きで、長く泊まる"},
}

## 来やすさの倍率：宿の方針（policies.gd の id）
const BY_POLICY := {
	"onsen": {"toji": 2.0, "solo": 1.3},
	"food": {"family": 1.6, "foreign": 1.3},
	"inn": {"couple": 1.8},
	"staff": {"family": 1.3, "solo": 1.3},
	"dig": {"solo": 1.6},
	"guard": {"family": 1.3, "toji": 1.3},
}
## 年中行事（seasons.gd の EVENTS の id）
const BY_EVENT := {
	"shogatsu": {"family": 1.8}, "obon": {"family": 2.0}, "natsumatsuri": {"family": 1.5, "couple": 1.3},
	"hanami": {"couple": 1.5, "foreign": 1.3}, "momiji": {"solo": 1.5, "couple": 1.3}, "tsukimi": {"couple": 1.5},
	"christmas": {"couple": 2.0}, "yukimatsuri": {"toji": 1.5, "foreign": 1.4},
}
## 時代（eras.gd の順。0＝戦国）。時代が進むと、来る客の顔ぶれが変わる
const BY_ERA := [
	{"toji": 2.0, "solo": 1.3, "couple": 0.6},              # 戦国：傷を癒す湯治客
	{"solo": 1.8, "toji": 1.3},                             # 江戸：街道の旅人
	{"foreign": 1.6, "couple": 1.2},                        # 明治：ハイカラな客・外国人
	{"family": 1.6, "couple": 1.5},                         # 大正・昭和：家族旅行・新婚旅行
	{"family": 1.3, "foreign": 1.5, "solo": 1.2},           # 現代：家族連れ・観光客・サウナ好き
	{"foreign": 1.8, "toji": 0.7},                          # 近未来：ロボットやアンドロイド
	{"foreign": 2.5, "family": 0.8},                        # 宇宙：宇宙人や飛行士
	{"toji": 1.3, "solo": 1.3, "foreign": 1.3, "family": 1.3, "couple": 1.3},   # 時空の果て：あらゆる時代の人
]
## 天気（seasons.gd の WEATHERS の id）
const BY_WEATHER := {"yuki": {"toji": 1.5}, "ame": {"solo": 1.2}, "hare": {"family": 1.2}}


static func get_def(id: String) -> Dictionary:
	return TYPES.get(id, {})


## いま来やすいタイプの重み（id → 重み）
static func weights(era_index: int, policy: String, event_id: String, weather_id: String) -> Dictionary:
	var out := {}
	for id in TYPES:
		var t: Dictionary = TYPES[id]
		if era_index < int(t["min_era"]):
			continue
		var w := float(t["weight"])
		w *= float(BY_POLICY.get(policy, {}).get(id, 1.0))
		w *= float(BY_EVENT.get(event_id, {}).get(id, 1.0))
		w *= float(BY_WEATHER.get(weather_id, {}).get(id, 1.0))
		w *= float(BY_ERA[clampi(era_index, 0, BY_ERA.size() - 1)].get(id, 1.0))
		out[id] = w
	return out


static func pick(w: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in w:
		total += float(w[k])
	var x := rng.randf() * total
	for k in w:
		x -= float(w[k])
		if x <= 0.0:
			return k
	return "solo"


## 好きな施設を言葉で（「食事とお土産が好き」）
static func pref_text(id: String) -> String:
	return str(TYPES.get(id, {}).get("desc", ""))
