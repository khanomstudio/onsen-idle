extends Node
## 突発イベント（珍しい客・団体客・野生動物の襲来）を管理する。
## project.godot で「Events」という名前の自動読み込みに登録している。
## GameState より先に読み込まれるので、_ready では GameState を使わないこと。

signal started(ev: Dictionary)
signal ended(ev: Dictionary, result: String)
signal rewarded(amount: float)   # おもてなし・追い払いでお金をもらったとき（演出用）

const Famous := preload("res://scripts/famous.gd")

const FIRST_GAP := Vector2(20.0, 40.0)    # 起動してから最初のイベントまで（秒）
const GAP := Vector2(60.0, 150.0)         # イベントとイベントの間（秒）
const TAME_GOAL := 5                      # 餌をこの回数あげると懐いて名物になる
const TAME_BONUS := 0.05                  # 名物になった動物1種につき収入 +5%
const FEED_COST_SEC := 10.0               # 餌代：いまの収入の10秒ぶん
const GUARD_LEVEL := 5                    # 湯番がこのレベル以上ならサルを自動で追い払う
const AUTO_DELAY := 8.0                   # オートのとき、イベントが始まってから従業員が動くまで（秒）
const AUTO_SHARE := 0.9                   # オートで片づけたときの報酬の割合（自分で押すと満額）

# kind:
#   guest  … 「おもてなし」を押すと報酬。放っておくと帰ってしまう
#   boost  … しばらく収入が増える。押すものはない
#   animal … しばらく収入が下がる。「追い払う」で報酬、「餌をあげる」で懐く
const DEFS := {
	"painter": {"title": "旅の画家が泊まりに来た", "kind": "guest", "weight": 3, "duration": 30.0, "reward_sec": 60.0},
	"regular": {"title": "常連さんがふらっと来た", "kind": "guest", "weight": 4, "duration": 30.0, "reward_sec": 30.0},
	"rumor": {"title": "噂を聞いて、遠くから客が来た", "kind": "guest", "weight": 2, "duration": 40.0, "reward_sec": 90.0, "pic": "regular"},
	"group": {"title": "団体客が来た！ しばらく収入2倍", "kind": "boost", "weight": 2, "duration": 60.0, "mult": 2.0},
	"monkey": {"name": "サル", "title": "サルが湯船に入りこんでいる", "kind": "animal", "weight": 4, "duration": 90.0, "mult": 0.7, "reward_sec": 20.0},
	"boar": {"name": "イノシシ", "title": "イノシシが庭を荒らしている", "kind": "animal", "weight": 3, "duration": 120.0, "mult": 0.8, "reward_sec": 30.0},
	"tanuki": {"name": "タヌキ", "title": "タヌキが食べ物をねらっている", "kind": "animal", "weight": 3, "duration": 60.0, "mult": 0.9, "reward_sec": 15.0},
	"bear": {"name": "クマ", "title": "クマが出た！ 客が寄りつかない", "kind": "animal", "weight": 1, "duration": 60.0, "mult": 0.5, "reward_sec": 120.0, "need_staff": 3, "no_feed": true},
}

var active: Dictionary = {}     # {id, remaining}
var tame: Dictionary = {}       # 動物id → 餌をあげた回数（セーブされる）

var _next := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_next = _rng.randf_range(FIRST_GAP.x, FIRST_GAP.y)


## 最初から遊ぶとき：イベントも始めの状態に戻す
func restart() -> void:
	active = {}
	tame = {}
	_next = _rng.randf_range(FIRST_GAP.x, FIRST_GAP.y)


func _process(delta: float) -> void:
	if active.is_empty():
		_next -= delta
		if _next <= 0.0:
			_start(_pick())
		return
	active["remaining"] -= delta
	active["elapsed"] = float(active.get("elapsed", 0.0)) + delta
	if GameState.auto_on("events") and active["elapsed"] >= AUTO_DELAY:
		_auto_resolve()
		return
	if active["remaining"] <= 0.0:
		_finish("left" if current()["kind"] == "guest" else "timeout")


# ---------------------------------------------------------------- 収入への影響

func income_multiplier() -> float:
	var m := 1.0
	if not active.is_empty():
		m *= float(current().get("mult", 1.0))
	return m * (1.0 + TAME_BONUS * tamed_count())


## 懐くまでの回数（「動物好き」の従業員がいれば減る。最低2回）
func tame_goal() -> int:
	return maxi(2, TAME_GOAL - int(GameState.bonus("tame")))


func is_tamed(id: String) -> bool:
	return int(tame.get(id, 0)) >= tame_goal()


func tamed_count() -> int:
	var n := 0
	for id in tame:
		if is_tamed(id):
			n += 1
	return n


# ---------------------------------------------------------------- プレイヤーの操作

func current() -> Dictionary:
	if active.is_empty():
		return {}
	return active["def"]


func can_chase() -> bool:
	var def := current()
	if def.is_empty() or def["kind"] != "animal":
		return false
	if def.get("need_staff", 0) > 0 and GameState.can_face_bear():
		return true   # 「怪力」の人がいれば1人で追い払える
	return GameState.staff.size() >= int(def.get("need_staff", 0))


func chase(share: float = 1.0) -> void:
	if not can_chase():
		return
	_reward(share * GameState.rate() * float(current()["reward_sec"]) * (1.0 + GameState.bonus("chase_reward")) * GameState.nerve_multiplier())
	_finish("chased" if share >= 1.0 else "auto")
	if _rng.randf() < 0.3 + GameState.bonus("item_luck"):
		GameState.give_item()


func feed_cost() -> int:
	return int(GameState.rate() * FEED_COST_SEC * (1.0 - GameState.bonus("feed_discount")))


func can_feed() -> bool:
	var def := current()
	if def.is_empty() or def["kind"] != "animal" or def.get("no_feed", false):
		return false
	return GameState.coins >= feed_cost()


func feed() -> void:
	if not can_feed():
		return
	GameState.coins -= feed_cost()
	var id: String = active["id"]
	tame[id] = int(tame.get(id, 0)) + 1
	_finish("tamed" if is_tamed(id) else "fed")


func welcome(share: float = 1.0) -> void:
	var def := current()
	if def.is_empty() or def["kind"] != "guest":
		return
	var mult := Famous.RECOGNIZE_BONUS if def.has("recognize") else 1.0
	_reward(share * mult * GameState.rate() * float(def["reward_sec"]) * (1.0 + GameState.bonus("guest_reward")) * GameState.food_multiplier() * GameState.charm_multiplier())
	_finish("welcomed" if share >= 1.0 else "auto")
	if _rng.randf() < 0.4 + GameState.bonus("item_luck"):
		GameState.give_item()


# ---------------------------------------------------------------- 留守中

## 留守中に起きたイベントをまとめて計算する。
## 受付か仲居がいれば客は半分の報酬でもてなし、動物の被害は留守中の収入の最大10%まで。
func simulate_offline(away_sec: float, earned: float) -> Dictionary:
	var visits := mini(int(away_sec / 300.0), 24)
	var has_desk := false
	for m in GameState.staff:
		if m["role"] == "受付" or m["role"] == "仲居":
			has_desk = true
	var guests := 0
	var animals := 0
	var bonus := 0.0
	for _i in visits:
		var id := _pick(false)
		var def: Dictionary = DEFS[id]
		var auto := GameState.auto_on("events")
		if def["kind"] == "guest" and (has_desk or auto):
			guests += 1
			bonus += GameState.rate() * float(def["reward_sec"]) * (AUTO_SHARE if auto else 0.5)
		elif def["kind"] == "animal":
			animals += 1
	var loss := earned * minf(0.10, 0.02 * animals)
	return {"guests": guests, "animals": animals, "bonus": bonus, "loss": loss}


# ---------------------------------------------------------------- 内部

## 次のイベントを選ぶ。special なら名物客・元従業員の来訪も混ぜる（"famous:<id>" / "legend:<番号>"）
func _pick(special: bool = true) -> String:
	if special:
		var r0 := _rng.randf()
		var famous := GameState.famous_now()   # 来てもらう条件を満たした名物客だけ
		var famous_chance: float = Famous.CHANCE * GameState.fame_famous()   # 知名度が高いと名物客が来やすい
		var fresh := famous.filter(func(g): return not GameState.guestbook.has(g["id"]))
		if not fresh.is_empty():   # まだ宿帳にない人が待っていたら、来やすく、その人が選ばれやすく
			famous_chance *= Famous.READY_BOOST
			famous = fresh
		if r0 < famous_chance and not famous.is_empty():
			return "famous:" + str(famous[_rng.randi_range(0, famous.size() - 1)]["id"])
		var old := GameState.visiting_legends()
		if r0 < famous_chance + Famous.LEGEND_CHANCE and not old.is_empty():
			return "legend:%d" % int(old[_rng.randi_range(0, old.size() - 1)])
	var total := 0
	var pool := []
	for id in DEFS:
		# 懐いた動物はもう襲ってこない
		if DEFS[id]["kind"] == "animal" and is_tamed(id):
			continue
		# 噂がまだ広まっていなければ、遠方の客は来ない
		if id == "rumor" and GameState.rumor() == "":
			continue
		pool.append(id)
		total += int(DEFS[id]["weight"])
	var r := _rng.randi_range(1, total)
	for id in pool:
		r -= int(DEFS[id]["weight"])
		if r <= 0:
			return id
	return pool[0]


func def_of(id: String) -> Dictionary:
	if id.begins_with("famous:"):
		var g := Famous.get_def(id.substr(7))
		var d := Famous.event_def(g)
		var k := GameState.recognizable_keepsake(g)
		if k != "":
			d["recognize"] = k
		return d
	if id.begins_with("legend:"):
		var i := int(id.substr(7))
		return Famous.legend_event_def(GameState.legends[i], i)
	if id == "regular":
		var d: Dictionary = DEFS[id].duplicate()
		var rid := GameState.pick_regular()
		var rd := GameState.Regulars.get_def(rid)
		var f := GameState.regular_friend(rid)
		d["regular"] = rid
		d["title"] = "常連の%sが来た（%s）「%s」" % [GameState.regular_name(rid), GameState.Regulars.word(f), GameState.Regulars.line(rd, f)]
		d["reward_sec"] = float(d["reward_sec"]) * GameState.regular_tip(rid)
		return d
	if id == "rumor":
		var d: Dictionary = DEFS[id].duplicate()
		d["title"] = "「%s」の噂を聞いて、遠くから客が来た" % GameState.rumor_text()
		return d
	return DEFS[id]


func _start(id: String) -> void:
	var def := def_of(id)
	active = {"id": id, "remaining": float(def["duration"]), "def": def}
	started.emit(def)
	# スキル「看板娘」：客を自動でおもてなし
	if def["kind"] == "guest" and GameState.skill_sum("auto_welcome") > 0.0:
		welcome()
		return
	# スキル「見張り小屋」：クマ以外の動物を自動で追い払う
	if def["kind"] == "animal" and id != "bear" and GameState.skill_sum("auto_chase") > 0.0:
		_reward(GameState.rate() * float(def["reward_sec"]))
		_finish("guarded")
		return
	# 従業員スキル「見張り番」「山の主」
	if def["kind"] == "animal" and GameState.is_guarded(id):
		_reward(GameState.rate() * float(def["reward_sec"]) * (1.0 + GameState.bonus("chase_reward")) * GameState.nerve_multiplier())
		_finish("guarded")
		return
	# 湯番が育っていれば、サルは自動で追い払う
	if id == "monkey":
		for m in GameState.staff:
			if m["role"] == "湯番" and int(m["level"]) >= GUARD_LEVEL:
				_reward(GameState.rate() * float(def["reward_sec"]))
				_finish("guarded")
				return


## オート：従業員が客をもてなし、動物を追い払う（報酬は少し減る）。追い払えない動物はそのまま
func _auto_resolve() -> void:
	var def := current()
	if def["kind"] == "guest":
		welcome(AUTO_SHARE)
	elif def["kind"] == "animal" and can_chase():
		chase(AUTO_SHARE)
	elif active["remaining"] <= 0.0:
		_finish("timeout")


## オートで従業員が動くまでの秒数（オートでなければ -1）
func auto_left() -> float:
	if active.is_empty() or not GameState.auto_on("events"):
		return -1.0
	return maxf(0.0, AUTO_DELAY - float(active.get("elapsed", 0.0)))


func _reward(amount: float) -> void:
	GameState.earn(amount)
	rewarded.emit(amount)


func _finish(result: String) -> void:
	var def := current()
	active = {}
	_next = _rng.randf_range(GAP.x, GAP.y) * (1.0 - GameState.bonus("event_gap")) * GameState.inn_gap_multiplier()
	GameState.save_game()
	ended.emit(def, result)
