extends RefCounted
## 見た目（スキン）：のれん・浴衣・湯船。お土産屋から選ぶ。
## 効果はなく、見た目だけ。代を越えて残る（「最初から」では元に戻る）。
## いまは全部無料。あとで有料の見た目（DLC）を足すときは "free": false にして、持っているかを別に調べる。
## 絵は tools/make_placeholder_sprites.py が作る（inn_<のれん>.png、guest_y_<浴衣>_<n>.png、pool_<湯船>.png）。

const SLOTS := {
	"noren": {"name": "のれん", "default": "shu", "list": [
		{"id": "shu", "name": "朱", "free": true},
		{"id": "ai", "name": "藍", "free": true},
		{"id": "wakaba", "name": "若葉", "free": true},
		{"id": "fuji", "name": "藤", "free": true},
	]},
	"yukata": {"name": "宿の浴衣", "default": "aizome", "list": [
		{"id": "aizome", "name": "藍染め", "free": true},
		{"id": "sakura", "name": "桜", "free": true},
		{"id": "wakatake", "name": "若竹", "free": true},
	]},
	"bath": {"name": "湯船", "default": "iwa", "list": [
		{"id": "iwa", "name": "岩風呂", "free": true},
		{"id": "hinoki", "name": "檜風呂", "free": true},
		{"id": "ishi", "name": "石畳の湯", "free": true},
	]},
}
const YUKATA_GUESTS := 5   # 浴衣1種につき、髪の色ちがいの客の絵の数


static func defaults() -> Dictionary:
	var d := {}
	for slot in SLOTS:
		d[slot] = SLOTS[slot]["default"]
	return d


static func has_skin(slot: String, id: String) -> bool:
	if not SLOTS.has(slot):
		return false
	for s in SLOTS[slot]["list"]:
		if s["id"] == id:
			return true
	return false


static func skin_name(slot: String, id: String) -> String:
	for s in SLOTS.get(slot, {}).get("list", []):
		if s["id"] == id:
			return s["name"]
	return id
