extends RefCounted
## 時代の遺産。代を譲るとき、終えた時代ならではの品を3つの中から1つ選んで、ずっと残す。
## 選ばなかったときは1つ目が残る（放置でも進む）。効き目のキーは家訓（eras.gd の KAKUN）と同じで、
## GameState.kakun_sum() に家訓と一緒に足される。
##   start_coins  代の始めのお金 +円

## 時代の番号（0 = 戦国）→ その時代を終えたときに選べる3つ。最後の時代はくり返し選べる
const BY_ERA := [
	[   # 戦国
		{"id": "meitou", "name": "名刀「湯切丸」", "desc": "遠征の能力 +20%", "effect": {"quest_power": 0.20}},
		{"id": "kakushiyu", "name": "隠し湯の地図", "desc": "採掘 +20%・採掘の値段 −20%", "effect": {"drill_speed": 0.20, "spring_discount": 0.20}},
		{"id": "kanjou", "name": "武将の感状", "desc": "おもてなしの報酬 +20%", "effect": {"guest_reward": 0.20}},
	],
	[   # 江戸
		{"id": "senryou", "name": "千両箱", "desc": "代の始めのお金 +1000円", "effect": {"start_coins": 1000.0}},
		{"id": "ukiyoe", "name": "浮世絵「湯けむり八景」", "desc": "客がよく来る（間隔 −10%）", "effect": {"event_gap": 0.10}},
		{"id": "daifuku", "name": "宿場の大福帳", "desc": "代の始めの雇用所のランク +1", "effect": {"start_office": 1}},
	],
	[   # 明治
		{"id": "jikokuhyo", "name": "汽車の時刻表", "desc": "客がよく来る（間隔 −8%）・報酬 +10%", "effect": {"event_gap": 0.08, "guest_reward": 0.10}},
		{"id": "youshoku", "name": "洋食のレシピ帳", "desc": "料理の評価 +15", "effect": {"rating_food": 15}},
		{"id": "shikishi", "name": "文豪の色紙", "desc": "収入 +5%", "effect": {"income": 0.05}},
	],
	[   # 大正・昭和
		{"id": "kasshaki", "name": "上総掘りの滑車", "desc": "採掘 +25%", "effect": {"drill_speed": 0.25}},
		{"id": "radio", "name": "真空管ラジオ", "desc": "客がよく来る（間隔 −10%）", "effect": {"event_gap": 0.10}},
		{"id": "ginmaku", "name": "銀幕スターのサイン", "desc": "おもてなしの報酬 +20%", "effect": {"guest_reward": 0.20}},
	],
	[   # 現代
		{"id": "sauna", "name": "サウナ小屋の設計図", "desc": "ととのいの収入 +0.5倍", "effect": {"totonoi": 0.5}},
		{"id": "tate", "name": "口コミの金の盾", "desc": "おもてなしの報酬 +25%", "effect": {"guest_reward": 0.25}},
		{"id": "kenshu", "name": "研修の手引き", "desc": "従業員の経験値 +25%", "effect": {"team_xp": 0.25}},
	],
	[   # 近未来
		{"id": "robo", "name": "自動湯番ロボ", "desc": "代の始めの湯の質 +3", "effect": {"start_baths": 3}},
		{"id": "jinkou", "name": "人工源泉の装置", "desc": "温泉の評価 +20", "effect": {"rating_onsen": 20}},
		{"id": "ai_bantou", "name": "AI番頭", "desc": "収入 +8%", "effect": {"income": 0.08}},
	],
	[   # 宇宙
		{"id": "inseki", "name": "隕石の湯の花", "desc": "温泉の評価 +25", "effect": {"rating_onsen": 25}},
		{"id": "mujuryoku", "name": "無重力の湯船", "desc": "代の始めの湯の質 +5", "effect": {"start_baths": 5}},
		{"id": "meishi", "name": "宇宙人の名刺", "desc": "伝説の子や孫の能力 +8", "effect": {"legend_bonus": 8}},
	],
	[   # 時空の果て（何度でも）
		{"id": "sunadokei", "name": "時の砂時計", "desc": "収入 +10%", "effect": {"income": 0.10}},
		{"id": "hitoshizuku", "name": "最初の一滴", "desc": "温泉の評価 +30", "effect": {"rating_onsen": 30}},
		{"id": "noren", "name": "百年の暖簾", "desc": "おもてなしの報酬 +30%", "effect": {"guest_reward": 0.30}},
	],
]


## その時代（0 = 戦国）を終えたときに選べる3つ
static func choices(era_index: int) -> Array:
	return BY_ERA[clampi(era_index, 0, BY_ERA.size() - 1)]


static func get_def(id: String) -> Dictionary:
	for list in BY_ERA:
		for h in list:
			if h["id"] == id:
				return h
	return {}


## 持っている遺産（[{id, generation, era}]）の効き目の合計
static func sum(owned: Array, key: String) -> float:
	var total := 0.0
	for o in owned:
		total += float(get_def(str(o.get("id", ""))).get("effect", {}).get(key, 0.0))
	return total
