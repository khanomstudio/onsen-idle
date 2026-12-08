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
]

const AUTO_SHARE := 0.33   # オートは、手持ちの3分の1で建てられるときだけ建てる


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}
