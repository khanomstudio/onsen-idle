extends RefCounted
## 景色の左右の空き地に建てる施設（普請）。建てると景色に増え、押さなくてもずっと効く（代を越えて残る）。
## effect の種類：visit（客の来やすさ）・pay_bath / pay_food / pay_stay / pay_shop（各支払い）・vigor_keep（湯の勢いが落ちにくい）
##   vigor_rest（休ませたときの戻りの速さ）・totonoi_bath（ととのい中だけ入浴料）など。値は割合（0.08 = +8%）
## slot は景色の座標（建物の並びの左端が0、右端が WIDTH）。左の空き地は負、右の空き地は WIDTH より先
## art は仮のドット絵（art/placeholder/annex_<id>.png）。art/scene_wc/annex_<id>.png があればそちらを使う

const LIST := [
	# 湯まわり（露天風呂の右の空き地）
	{"id": "mushi", "group": "湯まわり", "name": "蒸し風呂", "cost": 3000, "stars": 2, "need": "pool", "slot": 600.0,
		"desc": "岩室で汗を流す。湯の勢いが落ちにくくなる（−25%）", "effect": {"vigor_keep": 0.25}},
	{"id": "utase", "group": "湯まわり", "name": "打たせ湯", "cost": 6000, "stars": 2, "need": "pool", "slot": 678.0,
		"desc": "高い所から湯を落とす。入浴料 +8%", "effect": {"pay_bath": 0.08}},
	{"id": "kazoku", "group": "湯まわり", "name": "家族風呂", "cost": 12000, "stars": 3, "need": "pool", "slot": 756.0,
		"desc": "家族や二人で入れる貸切の湯。客 +5%", "effect": {"visit": 0.05}},
	{"id": "sunamushi", "group": "湯まわり", "name": "砂むし場", "cost": 20000, "stars": 3, "need": "pool", "slot": 834.0,
		"desc": "温かい砂にうもれる。入浴料 +5%（ととのい中は +10%）", "effect": {"pay_bath": 0.05, "totonoi_bath": 0.05}},
	{"id": "yumomi", "group": "湯まわり", "name": "湯もみ場", "cost": 32000, "stars": 4, "need": "pool", "slot": 912.0,
		"desc": "熱い湯を板でもむ。見物客 +3%、休ませた湯の戻りが1.5倍", "effect": {"visit": 0.03, "vigor_rest": 0.5}},
	{"id": "yunohana", "group": "湯まわり", "name": "湯の花小屋", "cost": 45000, "stars": 4, "need": "shop", "slot": 990.0,
		"desc": "湯の花を育ててお土産に。お土産 +12%", "effect": {"pay_shop": 0.12}},
	# 食と商い（雇用所の左の空き地）
	{"id": "chaya", "group": "食と商い", "name": "茶屋・甘味処", "cost": 4000, "stars": 2, "need": "", "slot": -81.0,
		"desc": "通りがかりの客がひと休み。お食事 +8%・客 +2%", "effect": {"pay_food": 0.08, "visit": 0.02}},
	{"id": "hatake", "group": "食と商い", "name": "畑・田んぼ", "cost": 5000, "stars": 2, "need": "", "slot": -158.0,
		"desc": "宿の裏の畑。野菜が毎分少しずつとれ、農家がいると1.5倍", "effect": {"grow_veg": 0.5}},
	{"id": "ichi", "group": "食と商い", "name": "市の屋台", "cost": 8000, "stars": 2, "need": "shop", "slot": -235.0,
		"desc": "朝市の屋台。お土産 +6%（「市の日」は +16%）", "effect": {"pay_shop": 0.06, "ichi_shop": 0.10}},
	{"id": "tsuribori", "group": "食と商い", "name": "釣り堀・いけす", "cost": 12000, "stars": 3, "need": "", "slot": -312.0,
		"desc": "客も釣りを楽しむ。客 +3%、魚が毎分少しずつとれる（漁師がいると1.5倍）", "effect": {"visit": 0.03, "grow_fish": 0.5}},
	{"id": "sakagura", "group": "食と商い", "name": "酒蔵", "cost": 22000, "stars": 3, "need": "", "slot": -389.0,
		"desc": "地酒を仕込む。料理の評価 +10・お食事 +5%", "effect": {"rating_food": 10.0, "pay_food": 0.05}},
	{"id": "kaji", "group": "食と商い", "name": "鍛冶屋", "cost": 30000, "stars": 3, "need": "", "slot": -466.0,
		"desc": "道具を打ち直す。装備の強化が25%安く、遠征の採掘・討伐 +5%", "effect": {"enhance_discount": 0.25, "quest_power": 0.05}},
	# もてなしと遊び（奥の段・右）
	{"id": "kobo", "group": "もてなしと遊び", "name": "土産物の工房", "cost": 15000, "stars": 3, "need": "shop", "slot": 620.0, "row": 1,
		"desc": "こけしや焼き物を作る。お土産 +10%", "effect": {"pay_shop": 0.10}},
	{"id": "takkyu", "group": "もてなしと遊び", "name": "卓球台", "cost": 9000, "stars": 2, "need": "", "era": 3, "slot": 700.0, "row": 1,
		"desc": "湯上がりのひと勝負。従業員の経験 +8%", "effect": {"xp": 0.08}},
	{"id": "shateki", "group": "もてなしと遊び", "name": "射的・遊技場", "cost": 14000, "stars": 3, "need": "", "era": 2, "slot": 780.0, "row": 1,
		"desc": "家族連れのにぎわい。客 +4%", "effect": {"visit": 0.04}},
	{"id": "shibai", "group": "もてなしと遊び", "name": "舞台・芝居小屋", "cost": 40000, "stars": 4, "need": "", "slot": 860.0, "row": 1,
		"desc": "旅芸人の一座がかかる。大繁盛が起きやすい（間隔 −20%）", "effect": {"bustle": 0.25}},
	{"id": "hanare", "group": "もてなしと遊び", "name": "離れ（特別室）", "cost": 50000, "stars": 4, "need": "", "slot": 940.0, "row": 1,
		"desc": "庭の奥の一軒。宿泊 +12%・名物客が来やすい（+15%）", "effect": {"pay_stay": 0.12, "famous": 0.15}},
	# 景色と縁起（奥の段・左）
	{"id": "jinja", "group": "景色と縁起", "name": "神社・お稲荷さん", "cost": 7000, "stars": 2, "need": "", "slot": -90.0, "row": 1,
		"desc": "白い狐が祀られる。留守中の客のお礼 +25%・名物客 +5%", "effect": {"idle_bonus": 0.25, "famous": 0.05}},
	{"id": "azumaya", "group": "景色と縁起", "name": "東屋", "cost": 6000, "stars": 2, "need": "", "slot": -170.0, "row": 1,
		"desc": "景色を眺めてひと休み。客 +3%（晴れの日は +6%）", "effect": {"visit": 0.03, "hare_visit": 0.03}},
	{"id": "shoro", "group": "景色と縁起", "name": "鐘楼・時の鐘", "cost": 16000, "stars": 3, "need": "", "slot": -250.0, "row": 1,
		"desc": "鐘の音が遠くまで届く。知名度が自然に上がる速さ +20%・経験 +4%", "effect": {"fame_keep": 0.2, "xp": 0.04}},
	{"id": "namiki", "group": "景色と縁起", "name": "桜並木・紅葉の小道", "cost": 20000, "stars": 3, "need": "", "slot": -330.0, "row": 1,
		"desc": "季節が濃くなる。季節・天気・年中行事の効き目 ×1.5", "effect": {"season_boost": 0.5}},
	{"id": "tenbodai", "group": "景色と縁起", "name": "展望台", "cost": 25000, "stars": 3, "need": "", "slot": -410.0, "row": 1, "wc": "deck",
		"desc": "山と湯けむりを見渡す。客 +3%（晴れの日は +6%）", "effect": {"visit": 0.03, "hare_visit": 0.03}},
	# 人と仕事（いちばん外側。右は手前・奥、左は手前・奥）
	{"id": "nagaya", "group": "人と仕事", "name": "従業員の長屋", "cost": 18000, "stars": 3, "need": "office", "slot": 1070.0,
		"desc": "住み込みの部屋。雇える人数 +1", "effect": {"staff_slots": 1.0}},
	{"id": "dojo", "group": "人と仕事", "name": "道場", "cost": 22000, "stars": 3, "need": "", "slot": 1150.0,
		"desc": "腕を磨く。遠征の採掘・討伐 +8%・防衛 +15%", "effect": {"quest_power": 0.08, "defense": 0.15}},
	{"id": "terakoya", "group": "人と仕事", "name": "寺子屋・研修所", "cost": 12000, "stars": 2, "need": "", "slot": 1020.0, "row": 1,
		"desc": "読み書きを教わる。資格の勉強が30%早い", "effect": {"study": 0.3}},
	{"id": "umaya", "group": "人と仕事", "name": "馬小屋・駕籠屋", "cost": 16000, "stars": 3, "need": "", "era": 1, "slot": 1100.0, "row": 1,
		"desc": "足が速くなる。遠征にかかる時間 −20%", "effect": {"quest_fast": 0.2}},
	{"id": "inugoya", "group": "人と仕事", "name": "犬小屋・猫の寝床", "cost": 5000, "stars": 2, "need": "", "slot": -546.0,
		"desc": "動物たちの居場所。ペットのなつき方 +50%", "effect": {"pet_bond": 0.5}},
	# 時代で変わる施設
	{"id": "kanban", "group": "時代で変わる施設", "name": "宿場の看板", "cost": 8000, "stars": 2, "need": "", "slot": -626.0,
		"desc": "街道から目につく大看板。客 +2%・宿泊 +4%", "effect": {"visit": 0.02, "pay_stay": 0.04}},
	{"id": "yagura", "group": "時代で変わる施設", "name": "掘削やぐら", "cost": 10000, "stars": 2, "need": "pool", "slot": -490.0, "row": 1,
		"desc": "掘るための大きなやぐら。採掘の速さ +20%", "effect": {"drill_speed": 0.2}},
	{"id": "hatsuden", "group": "時代で変わる施設", "name": "温泉熱の発電小屋", "cost": 60000, "stars": 4, "need": "", "era": 3, "slot": -570.0, "row": 1,
		"desc": "湯の熱で明かりをともす。夜（18時〜5時）の客 +10%", "effect": {"night_visit": 0.10}},
]

const BACK_SCALE := 0.72   # 奥の段は小さく、少し上に（景色の奥行き）
const BACK_LIFT := 28.0

# 畑・釣り堀：食材が毎秒これだけとれる（その役割の人がいると ×(1 + grow_*)）
const GROW_PER_SEC := 0.02

const AUTO_SHARE := 0.33   # オートは、手持ちの3分の1で建てられるときだけ建てる


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}
