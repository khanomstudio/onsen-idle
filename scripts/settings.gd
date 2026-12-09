extends RefCounted
## 設定（user://settings.cfg）。セーブデータとは別に持つので「最初から」でも消えない。

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"always_on_top": true,     # ほかの窓より手前に出す
	"show_title": true,        # 起動したらTOP画面から
	"open_diary": true,        # 留守から戻ったら留守番日誌を開く
	"sound": true,             # 効果音を鳴らす
	"day_night": true,         # 時刻で景色の明るさを変える
	"ambient": true,           # 湯の流れる音・夜の虫の声
	"bgm": true,               # BGM（art/bgm/main.ogg があるとき）
	"jackpot": true,           # 珍しい出来事で「大当たり」の演出を出す
}
const LABELS := {
	"always_on_top": "いつも手前に表示する",
	"show_title": "起動したらTOP画面から始める",
	"open_diary": "留守から戻ったら留守番日誌を開く",
	"sound": "効果音を鳴らす",
	"day_night": "昼と夜で景色の明るさを変える",
	"ambient": "環境音（湯の音・夜の虫の声）を流す",
	"bgm": "BGMを流す（曲のファイルがあるとき）",
	"jackpot": "珍しい出来事で「大当たり」の演出を出す",
}


static func get_value(key: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return bool(cfg.get_value("main", key, DEFAULTS[key]))


static func set_value(key: String, on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("main", key, on)
	cfg.save(PATH)
