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
	# --place=id:x:z:rot,id2:... 普請の施設を建てて、町のその場所に置く（確かめ用）
	if args.has("place"):
		for item in str(args["place"]).split(","):
			var f := item.split(":")
			if not gs.annexes.has(f[0]):
				gs.annexes.append(f[0])
			if f.size() >= 4:
				gs.annex_place[f[0]] = [float(f[1]), float(f[2]), int(f[3])]
	if args.has("staff"):   # --staff=N 従業員を N 人にする（家が建つかの確かめ用）
		var base: Dictionary = gs.staff[0]
		for nm in gs.NAMES:
			if gs.staff.size() >= int(args["staff"]):
				break
			if not gs._name_taken(nm):
				var m := base.duplicate(true)
				m["name"] = nm
				gs.staff.append(m)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main._set_desk(true)
	if args.has("season"):
		main._scene3d.debug_season = args["season"]
	if args.has("hour"):
		main._scene3d.debug_hour = float(args["hour"])
	main._on_tab("inn")   # 宿のタブをもう一度押す＝枠をしまって景色だけ
	if args.has("look"):   # --look=x:z カメラの見る所
		var f := str(args["look"]).split(":")
		main._scene3d.debug_look = Vector3(float(f[0]), 1.5, float(f[1]))
	if args.has("lookd"):   # --lookd=m 上下のドラッグで奥へずらしたところ
		main._scene3d.look_d = float(args["lookd"])
	if args.has("zoom"):
		main._scene3d.zoom = float(args["zoom"])
	if args.has("scroll"):
		main._scroll = float(args["scroll"])
		main._apply_scroll()
	if args.has("placing"):   # 置き場所を選んでいるところ（--placing=id:画面x:画面y）
		var f := str(args["placing"]).split(":")
		main._begin_place(f[0])
		await get_tree().process_frame
		main._scene3d.place_hover(Vector2(float(f[1]), float(f[2])))
	var until := Time.get_ticks_msec() + int(float(args.get("wait", "8")) * 1000.0)
	var frames := 0
	while Time.get_ticks_msec() < until:   # 実時間で待つ（遅い描画でも止まらないように、ようすを出す）
		await get_tree().process_frame
		frames += 1
		if frames % 60 == 0:
			print("shot3d: %d frames, walkers %d" % [frames, main._scene3d._walkers.size()])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args.get("out", "/tmp/big.png"))
	var kinds := []
	for g in main._scene._guests:   # 同じ人が二人いないか
		if g.has_meta("kind"):
			kinds.append(g.get_meta("kind"))
	var uniq := {}
	for k in kinds:
		uniq[k] = true
	print("shot3d: 客 %d 人 %s 重なり %s" % [kinds.size(), kinds, "なし" if uniq.size() == kinds.size() else "あり"])
	for w in main._scene3d._walkers:   # 町の人
		print("walker %s %s %s %s" % [w["kind"], w["node"].position, w["phase"], w.get("act", "")])
	for w in main._scene3d._locals:   # 町に暮らす人
		print("local %s %s %s" % [w["kind"], w["job"], w["node"].position])
	get_tree().quit()
