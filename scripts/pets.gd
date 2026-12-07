extends RefCounted
## ペット：懐いた動物や、時代ごとに軒下へ来る珍しい子を飼う。
## 名前をつけ、なでたりごはんをあげたりすると「なつき度」が上がり、その子の得意な助けが強くなる。
## なつき度は下がらず、代を譲っても宿に残る（取り逃がしもない：迷い子は迎えるまで軒下で待つ）。

const MAX := 3                 # 一度に飼える数
const BOND_MAX := 100.0
const PET_GAIN := 4.0          # なでる
const PET_SEC := 300.0         # なでてから次になでられるまで（秒）
const FEED_GAIN := 9.0         # ごはん
const FEED_SEC := 900.0
const FEED_COST_SEC := 20.0    # ごはん代：いまの収入の20秒ぶん
const BASE_SHARE := 0.3        # なつき度0でも、助けの3割は出る
const STRAY_GAP := Vector2(600.0, 1500.0)   # 迷い子が軒下に来るまで（秒、その代でまだ来ていなければ）

## species → 名前・絵・助け（effect の種類と、なつき度最大のときの値）・説明・名前の候補
## era が空でない子は、その時代にだけ迷い子として来る（懐いた動物は餌づけで飼えるようになる）
const SPECIES := {
	"tanuki": {"name": "タヌキ", "sprite": "tanuki", "era": "", "effect": "pay_shop", "value": 0.15,
		"text": "お土産屋の売上", "names": ["ぽん太", "まめ", "たぬ吉"]},
	"monkey": {"name": "サル", "sprite": "monkey", "era": "", "effect": "pay_bath", "value": 0.10,
		"text": "入浴料", "names": ["もん吉", "さる助", "こざる"]},
	"boar": {"name": "イノシシ", "sprite": "boar", "era": "", "effect": "defense", "value": 0.25,
		"text": "防衛の力", "names": ["うり坊", "ぼたん", "猪之助"]},
	"taka": {"name": "鷹", "sprite": "pet_taka", "era": "戦国", "effect": "watch", "value": 0.10,
		"text": "見張り（相手の勢いを削る）", "names": ["疾風", "隼丸", "そらまる"]},
	"neko": {"name": "三毛猫", "sprite": "pet_neko", "era": "江戸", "effect": "visit", "value": 0.10,
		"text": "客の来やすさ", "names": ["たま", "みけ", "こまち"]},
	"inu": {"name": "洋犬", "sprite": "pet_inu", "era": "明治・大正", "effect": "xp", "value": 0.15,
		"text": "従業員の経験", "names": ["ジョン", "ポチ", "ハチ"]},
	"shiba": {"name": "柴犬", "sprite": "pet_shiba", "era": "現代", "effect": "fame", "value": 0.30,
		"text": "宣伝の効き目", "names": ["こむぎ", "きなこ", "まる"]},
	"robo": {"name": "ロボ犬", "sprite": "pet_robo", "era": "近未来", "effect": "drill_speed", "value": 0.20,
		"text": "採掘の速さ", "names": ["アイボー", "テツ", "ピコ"]},
	"hoshi": {"name": "星ねこ", "sprite": "pet_hoshi", "era": "宇宙", "effect": "pay_stay", "value": 0.15,
		"text": "宿泊料", "names": ["ほしまる", "ルナ", "きらら"]},
	"kitsune": {"name": "白狐", "sprite": "pet_kitsune", "era": "時空の果て", "effect": "famous", "value": 0.30,
		"text": "名物客の来やすさ", "names": ["しろ", "こん", "ゆきみ"]},
}

## 迷い子が来たときの書き出し
const STRAY_LINES := {
	"taka": "けがをした鷹が、宿の軒先で羽を休めている",
	"neko": "三毛猫が、帳場の座布団で丸くなっている",
	"inu": "異人さんの置いていった洋犬が、門の前で待っている",
	"shiba": "首輪のない柴犬が、玄関でしっぽを振っている",
	"robo": "迷子のロボ犬が、充電させてほしそうにしている",
	"hoshi": "星くずをまとった猫が、窓の外にふわふわ浮いている",
	"kitsune": "白い狐が、源泉のそばでこちらを見ている",
}


static func get_def(species: String) -> Dictionary:
	return SPECIES.get(species, {})


## その時代に迷い子として来る子（いなければ空）
static func stray_for_era(era_name: String) -> String:
	for id in SPECIES:
		if SPECIES[id]["era"] == era_name:
			return id
	return ""


## なつき度に応じた助けの値
static func effect_value(pet: Dictionary) -> float:
	var def := get_def(str(pet.get("species", "")))
	if def.is_empty():
		return 0.0
	var share := BASE_SHARE + (1.0 - BASE_SHARE) * clampf(float(pet.get("bond", 0.0)) / BOND_MAX, 0.0, 1.0)
	return float(def["value"]) * share


## なつき度のことば
static func bond_word(bond: float) -> String:
	if bond >= BOND_MAX:
		return "家族"
	if bond >= 60.0:
		return "大の仲よし"
	if bond >= 30.0:
		return "なついてきた"
	return "まだ様子見"
