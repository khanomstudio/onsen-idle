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
]

# 畑・釣り堀：食材が毎秒これだけとれる（その役割の人がいると ×(1 + grow_*)）
const GROW_PER_SEC := 0.02

const AUTO_SHARE := 0.33   # オートは、手持ちの3分の1で建てられるときだけ建てる


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}
