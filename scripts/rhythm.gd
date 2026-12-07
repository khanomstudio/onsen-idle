extends Node
## 「あなたも宿の客」：プレイヤー本人の作業と休憩のリズムを宿とつなぐ。
## project.godot で「Rhythm」という名前の自動読み込みに登録している（Events のすぐあと、GameState より前）。
## _ready では GameState を使わないこと。
##
## しくみ
##   マウスが動いているあいだは「作業中」。作業が続くと、宿の従業員が「一息どうですか」と声をかける。
##   マウスを BREAK_MIN 分動かさない（または「一息つく」を押す）と「休憩中」。PC のスリープも休憩に入る。
##   休憩から戻ると「ととのった！」：しばらく収入が増える。休憩が長いほど長く続く。
##   休まなくても罰はない。休むと得をするだけ。
##   1日ごとの作業時間・休憩の回数を「湯治の記録」に残す。
##
## マウスの位置はゲームの窓を触っていなくても DisplayServer.mouse_get_position() で読める。
## キーボードは読めないので、キーボードだけで作業する人のために「一息つく」ボタンがある。

signal nudged(work_min: int)                 # そろそろ休憩を、と声をかけるとき
signal break_started
signal break_ended(minutes: int, totonoi_min: int)   # 休憩から戻ったとき（ととのいが続く分数）

const SAVE_PATH := "user://rhythm.json"
const POLL_SEC := 0.5
const BREAK_MIN := 5.0            # マウスがこの分数動かなければ休憩
const BREAK_CAP_MIN := 30.0       # ととのいの長さに数える休憩の上限
const MANUAL_GRACE_SEC := 60.0    # 「一息つく」を押してから、マウスが動いても休憩を続ける秒数
const SLEEP_GAP_SEC := 60.0       # 1コマの間がこれより長ければ PC がスリープしていたとみなす
const TOTONOI_BASE_MIN := 10.0    # ととのいの長さ：10分 ＋ 休憩した分数（最大 BREAK_CAP_MIN）
const TOTONOI_MULT := 1.5         # ととのっている間の収入の倍率
const NUDGE_CHOICES := [25, 50, 90, 0]   # 声をかけるまでの作業の分数（0 = かけない）
const NUDGE_REPEAT_MIN := 20.0    # 1度声をかけたあと、休まなければこの分数ごとにもう一度

var nudge_min: int = 50
var work_sec := 0.0               # 前の休憩から続けて作業している秒数
var idle_sec := 0.0               # マウスが動いていない秒数
var on_break := false
var break_sec := 0.0
var totonoi_left := 0.0           # ととのいが残っている秒数
var records: Dictionary = {}      # "2026-12-07" → {"work": 秒, "breaks": 回数, "totonoi": 回数}

var _manual_grace := 0.0
var _last_mouse := Vector2i(-99999, -99999)
var _poll := 0.0
var _next_nudge := 0.0
var _save_tick := 0.0


func _ready() -> void:
	_load()
	_next_nudge = nudge_min * 60.0


func _process(delta: float) -> void:
	if totonoi_left > 0.0:
		totonoi_left = maxf(0.0, totonoi_left - delta)

	# PC がスリープしていた（1コマの間がとても長い）なら、その時間は休憩
	if delta >= SLEEP_GAP_SEC:
		if not on_break:
			_start_break()
		break_sec += delta
		idle_sec += delta
		return

	_poll += delta
	if _poll < POLL_SEC:
		return
	var dt := _poll
	_poll = 0.0
	if _manual_grace > 0.0:
		_manual_grace -= dt

	var pos := DisplayServer.mouse_get_position()
	var moved := pos != _last_mouse
	_last_mouse = pos

	if on_break:
		break_sec += dt
		if moved and _manual_grace <= 0.0:
			_end_break()
		return

	if moved:
		idle_sec = 0.0
		work_sec += dt
		_today()["work"] = float(_today()["work"]) + dt
		if nudge_min > 0 and work_sec >= _next_nudge:
			_next_nudge = work_sec + NUDGE_REPEAT_MIN * 60.0
			nudged.emit(int(work_sec / 60.0))
	else:
		idle_sec += dt
		if idle_sec >= BREAK_MIN * 60.0:
			_start_break()
			break_sec = idle_sec

	_save_tick += dt
	if _save_tick >= 30.0:
		_save_tick = 0.0
		save()


# ---------------------------------------------------------------- 外から使う

## 「一息つく」：いますぐ休憩を始める
func take_break() -> void:
	if on_break:
		return
	_start_break()
	_manual_grace = MANUAL_GRACE_SEC


## 収入にかかる倍率（ととのっている間は ×1.5）
func multiplier() -> float:
	return TOTONOI_MULT if totonoi_left > 0.0 else 1.0


func set_nudge_min(m: int) -> void:
	nudge_min = m
	_next_nudge = maxf(work_sec + 60.0, m * 60.0)
	save()


func today_record() -> Dictionary:
	return _today().duplicate()


## 休憩をとれた日が今日まで何日続いているか（今日まだ休んでいなければ昨日まで）
func streak_days() -> int:
	var n := 0
	var day := Time.get_unix_time_from_system()
	if int(records.get(_date(day), {}).get("breaks", 0)) == 0:
		day -= 86400
	while int(records.get(_date(day), {}).get("breaks", 0)) > 0:
		n += 1
		day -= 86400
	return n


# ---------------------------------------------------------------- 内部

func _start_break() -> void:
	on_break = true
	break_sec = 0.0
	break_started.emit()


func _end_break() -> void:
	on_break = false
	var minutes := break_sec / 60.0
	var t := 0
	if minutes >= BREAK_MIN:
		t = int(TOTONOI_BASE_MIN + minf(minutes, BREAK_CAP_MIN))
		totonoi_left = maxf(totonoi_left, t * 60.0)
		_today()["breaks"] = int(_today()["breaks"]) + 1
		_today()["totonoi"] = int(_today()["totonoi"]) + 1
		work_sec = 0.0
		_next_nudge = nudge_min * 60.0
	idle_sec = 0.0
	break_sec = 0.0
	break_ended.emit(int(minutes), t)
	save()


func _today() -> Dictionary:
	var key := _date(Time.get_unix_time_from_system())
	if not records.has(key):
		records[key] = {"work": 0.0, "breaks": 0, "totonoi": 0}
	return records[key]


func _date(unix: float) -> String:
	return Time.get_date_string_from_unix_time(int(unix + Time.get_time_zone_from_system()["bias"] * 60))


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"nudge_min": nudge_min, "totonoi_left": totonoi_left, "records": records}))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	nudge_min = int(data.get("nudge_min", 50))
	totonoi_left = float(data.get("totonoi_left", 0.0))
	var rec = data.get("records", {})
	if typeof(rec) == TYPE_DICTIONARY:
		for k in rec:
			if typeof(rec[k]) == TYPE_DICTIONARY:
				records[str(k)] = {"work": float(rec[k].get("work", 0.0)), "breaks": int(rec[k].get("breaks", 0)), "totonoi": int(rec[k].get("totonoi", 0))}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()
