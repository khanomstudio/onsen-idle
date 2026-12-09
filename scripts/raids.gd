extends RefCounted
## 腕試し（もとの襲撃・防衛）の決まりごと。遊んでいる時間で GAP 秒に1回、時代ごとの相手が WAVES 波に分けて挑んでくる。
## 見張りに配置した人がいれば早く見つけて（WARN_SEC）、相手の勢いを削る。防衛に配置した人の攻撃と守りで迎え撃つ。
## 1波ごとに勝ち負けが決まり、勝つとご褒美。負けてもその波で終わるだけで、何も失わない。
## 負けたときは、防衛の人がいい稽古になって経験が少し入る（LOSE_XP_SEC 秒ぶん）。留守中は来ない。

const GAP := [900.0, 1800.0]
const WAVES := 3
const WAVE_SEC := 6.0             # 1波の戦い
const WARN_SEC := 20.0            # 見張りがいるときの準備の時間
const WARN_SEC_NONE := 5.0        # 見張りがいないとき
const NO_WATCH_PENALTY := 1.2     # 見張りがいないと相手が強い
const WATCH_CUT_MAX := 0.3        # 見張りが削れる相手の勢いの上限
const BASE := 40.0                # 戦国・★1の1波目の強さ
const STAR_STEP := 0.35           # ★1つごとに +35%
const ERA_STEP := 1.15            # 時代が1つ進むごとに ×1.15
const WAVE_MULT := [1.0, 1.3, 1.7]
const WIN_SEC := 20.0             # 1波勝つごとのご褒美（収入の目安の秒数 × 波の番号）
const CLEAR_SEC := 30.0           # 全部守りきったときのご褒美
const CLEAR_ITEM := 0.3           # 全部守りきったときにアイテムが見つかる確率
const LOSE_XP_SEC := 120.0        # 負けたとき、防衛の人に入る経験（働いた秒数ぶん）

# 時代ごとの相手。sprite は景色に出す絵、tint は色
const ENEMIES := {
	"戦国": [{"name": "猪の群れ", "sprite": "boar", "tint": Color(1, 1, 1)}, {"name": "野盗", "sprite": "body_guard", "tint": Color(0.45, 0.4, 0.4)}],
	"江戸": [{"name": "狼の群れ", "sprite": "boar", "tint": Color(0.6, 0.62, 0.7)}, {"name": "盗賊", "sprite": "body_guard", "tint": Color(0.35, 0.35, 0.45)}],
	"明治": [{"name": "熊の群れ", "sprite": "bear", "tint": Color(1, 1, 1)}, {"name": "化け狸の一団", "sprite": "tanuki", "tint": Color(0.8, 0.7, 1.0)}],
	"大正・昭和": [{"name": "野犬の群れ", "sprite": "boar", "tint": Color(0.75, 0.65, 0.5)}, {"name": "押し売り", "sprite": "body_guard", "tint": Color(0.5, 0.45, 0.4)}],
	"現代": [{"name": "猿の大群", "sprite": "monkey", "tint": Color(1, 1, 1)}, {"name": "ならず者", "sprite": "body_guard", "tint": Color(0.4, 0.4, 0.4)}],
	"近未来": [{"name": "暴走ロボット", "sprite": "body_engineer", "tint": Color(0.55, 0.7, 1.0)}],
	"宇宙": [{"name": "宇宙クラゲ", "sprite": "monkey", "tint": Color(0.8, 0.55, 1.0)}],
	"時空の果て": [{"name": "時の亡霊", "sprite": "body_guard", "tint": Color(0.9, 0.95, 1.0, 0.6)}],
}


static func pick(era_name: String, rng: RandomNumberGenerator) -> Dictionary:
	var list: Array = ENEMIES.get(era_name, ENEMIES["戦国"])
	return list[rng.randi_range(0, list.size() - 1)]
