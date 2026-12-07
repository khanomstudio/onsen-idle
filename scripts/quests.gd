extends RefCounted
## 遠征（採掘・討伐のクエスト）。GameState から使うデータ置き場。
##
## 従業員を最大3人選んで送り出す。出ている間は宿で働かない（留守中も時間は進む）。
## 帰ってくると、成功ならお金・アイテム・食材・経験値、失敗でも少しもらえる（罰はない）。
## 「くり返す」にしておくと、帰ってきた同じ顔ぶれで自動でまた出発する。
##
## 遠征の能力（体力・器用・愛想・知恵・胆力とレベル・役割・装備から計算する）
##   攻撃   胆力と体力。討伐で敵の体力を削る
##   守り   体力と胆力。討伐で敵の攻撃に耐える
##   素早さ 器用と知恵。遠征が早く終わる（最大 −30%）
##   掘る力 体力と器用。採掘で岩の硬さに勝つ
##   目利き 知恵。採掘でアイテムが見つかりやすい

const PARTY_MAX := 3
const FAIL_REWARD := 0.25          # 失敗したときにもらえる割合
const SPEED_CUT_MAX := 0.30        # 素早さで縮む時間の上限
const XP_PER_MIN := 6.0            # 遠征1分あたりの経験値（成功時。失敗は半分）

## 役割ごとの得意（討伐 / 採掘の能力の倍率）
const ROLE_HUNT := {
	"用心棒": 1.5, "猟師": 1.3, "マタギ": 1.7, "山神": 2.2, "忍者": 1.9, "陰陽師": 1.5,
}
const ROLE_DIG := {
	"掘削師": 1.5, "エンジニア": 1.2, "技師長": 1.5, "時空技師": 1.9, "錬金術師": 1.6, "ロボット執事": 1.4,
}

## type: hunt（討伐）/ dig（採掘）
## hunt は hp（攻撃で削る）と atk（守りで耐える）、dig は hard（掘る力で勝つ）
## coins はもらえるお金、meat は手に入る肉、item はアイテムが出る確率
## stars は出せるようになる宿のランク
const LIST := [
	{"id": "d_cave", "type": "dig", "name": "裏山の洞窟", "min": 10, "hard": 80, "coins": 800, "item": 0.25, "stars": 1,
		"desc": "湯の花や古い銭が眠っている"},
	{"id": "h_boar", "type": "hunt", "name": "大イノシシ退治", "min": 10, "hp": 90, "atk": 70, "coins": 900, "meat": 30, "item": 0.2, "stars": 1,
		"desc": "畑を荒らす大きなイノシシ"},
	{"id": "d_mine", "type": "dig", "name": "廃坑の奥", "min": 30, "hard": 200, "coins": 6000, "item": 0.4, "stars": 2,
		"desc": "昔の金山。崩れやすい"},
	{"id": "h_bandit", "type": "hunt", "name": "山賊の砦", "min": 30, "hp": 200, "atk": 160, "coins": 7000, "meat": 0, "item": 0.35, "stars": 2,
		"desc": "街道の旅人をおそう山賊"},
	{"id": "h_bear", "type": "hunt", "name": "人食いグマ", "min": 45, "hp": 320, "atk": 280, "coins": 15000, "meat": 60, "item": 0.4, "stars": 3,
		"desc": "里に下りてきた大グマ"},
	{"id": "d_crystal", "type": "dig", "name": "水晶の谷", "min": 60, "hard": 420, "coins": 40000, "item": 0.6, "stars": 3,
		"desc": "光る石が採れる深い谷"},
	{"id": "h_oni", "type": "hunt", "name": "鬼ヶ岳の鬼", "min": 90, "hp": 600, "atk": 540, "coins": 120000, "meat": 0, "item": 0.6, "stars": 4,
		"desc": "山の上に住む赤鬼と青鬼"},
	{"id": "d_dragon", "type": "dig", "name": "竜の寝床", "min": 120, "hard": 850, "coins": 400000, "item": 0.8, "stars": 5,
		"desc": "眠る竜の下に金銀の鉱脈"},
	{"id": "h_ufo", "type": "hunt", "name": "空飛ぶ円盤", "min": 180, "hp": 1100, "atk": 1000, "coins": 1500000, "meat": 0, "item": 0.9, "stars": 5,
		"desc": "時空のすき間から来た侵略者"},
]


static func get_def(id: String) -> Dictionary:
	for d in LIST:
		if d["id"] == id:
			return d
	return {}


static func type_name(def: Dictionary) -> String:
	return "討伐" if def.get("type", "") == "hunt" else "採掘"
