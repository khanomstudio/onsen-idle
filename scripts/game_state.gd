extends Node
## ゲーム全体の状態（お金・施設）と、セーブ／ロード、放置中の収入を管理する。
## project.godot で「GameState」という名前の自動読み込み（Autoload）に登録している。

signal changed

const SAVE_PATH := "user://save.json"
const OFFLINE_CAP_SEC := 8 * 3600   # 留守中にたまるのは最大8時間ぶん
const AUTOSAVE_SEC := 30.0

var coins: float = 0.0
var baths: int = 1
var offline_earned: float = 0.0     # 起動時に計算した「留守中の収入」

var _ui_tick := 0.0
var _save_tick := 0.0


func _ready() -> void:
	load_game()


func _process(delta: float) -> void:
	coins += rate() * delta

	_ui_tick += delta
	if _ui_tick >= 0.25:
		_ui_tick = 0.0
		changed.emit()

	_save_tick += delta
	if _save_tick >= AUTOSAVE_SEC:
		_save_tick = 0.0
		save_game()


## 1秒あたりの収入
func rate() -> float:
	return baths * 1.0


## 次の湯船の値段（放置ゲームでよく使う、1.15倍ずつ上がる曲線）
func bath_cost() -> int:
	return int(10.0 * pow(1.15, baths - 1))


func buy_bath() -> bool:
	var cost := bath_cost()
	if coins < cost:
		return false
	coins -= cost
	baths += 1
	save_game()
	changed.emit()
	return true


func save_game() -> void:
	var data := {
		"coins": coins,
		"baths": baths,
		"saved_at": Time.get_unix_time_from_system(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("セーブできませんでした: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	coins = float(data.get("coins", 0.0))
	baths = int(data.get("baths", 1))

	var now := Time.get_unix_time_from_system()
	var away: float = clampf(now - float(data.get("saved_at", now)), 0.0, OFFLINE_CAP_SEC)
	offline_earned = rate() * away
	coins += offline_earned


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
