extends Node
## 大きな画面の景色を写す（3D の景色の確かめ用）。オートで少し早送りしてから、大きな画面を開いて保存する。
## 使い方：
##   godot --path . res://tools/shot3d.tscn -- --out=/tmp/big.png [--min=40] [--hour=12] [--2d]
## 自分のセーブは読まれる。確かめるときは user:// を空にしておく（書き込みはしない）

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var Settings := preload("res://scripts/settings.gd")
	Settings.set_value("show_title", false)
	Settings.set_value("scene_3d", not args.has("2d"))
	var gs = GameState
	gs.no_save = true
	if gs.springs.is_empty() and gs.built.has("pool"):
		gs.opening_dig()
		gs.opening = ""
	elif gs.opening == "name":
		gs.opening_set_name("", "")
		gs.opening = ""
	gs.set_auto("", true)
	for k in gs.AUTO_KINDS:
		gs.set_auto(k, true)
	for i in int(args.get("min", "40")) * 60:
		gs._process(1.0)
		Events._process(1.0)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main._set_desk(true)
	if args.has("season"):
		main._scene3d.debug_season = args["season"]
	if args.has("hour"):
		main._scene3d.debug_hour = float(args["hour"])
	main._on_tab("inn")   # 宿のタブをもう一度押す＝枠をしまって景色だけ
	if args.has("scroll"):
		main._scroll = float(args["scroll"])
		main._apply_scroll()
	await get_tree().create_timer(float(args.get("wait", "8"))).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args.get("out", "/tmp/big.png"))
	get_tree().quit()
