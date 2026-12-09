extends Node
## 初代（または家訓つきの2代目）が時代の目標に届くまでを、オートで早送りして測る。
## 使い方：
##   SIM_MIN=100 SIM_MODE=default godot --headless res://tools/simulate.tscn
## 自分のセーブは読み込まれるので、測るときは消すか別の場所に移しておく（書き込みはしない）
##   SIM_MODE=all ならオートの項目をすべてオン。SIM_RULES=shinise,hanjou で家訓つきの2代目から
## 1秒ずつ進め、5分ごとの状態と、目標の3つに届いた時間を出す。

func _ready() -> void:
	var gs = GameState
	gs.no_save = true
	if not gs.staff.is_empty() or gs.total_earned > 0.0:
		print("セーブが残っています。消すか移してから測ってください")
		get_tree().quit()
		return
	var mode := OS.get_environment("SIM_MODE")
	gs.set_auto("", true)
	for k in gs.AUTO_KINDS:
		gs.set_auto(k, mode == "all" or bool(gs.AUTO_KINDS[k]["default"]))
	var rules := OS.get_environment("SIM_RULES")
	if rules != "":
		gs.generation = 2
		for r in rules.split(","):
			gs.house_rules.append({"id": r, "generation": 1, "era": "戦国"})
		gs._reset_generation()
	if gs.springs.is_empty() and gs.built.has("pool"):
		gs.opening_dig()   # 開業の「最初の泉を掘る」と同じ（最初の従業員も来る）
		gs.opening = ""
	elif gs.opening == "name":
		gs.opening_set_name("", "")   # 宿場だけで開業（最初の従業員が来る。温泉はオートで建てる）
		gs.opening = ""
	gs.set_process(false)
	Events.set_process(false)
	var t := 0
	var dt := 1.0
	var marks := {}
	while t < 6 * 3600:
		gs._process(dt)
		Events._process(dt)
		t += 1
		if t % 300 == 0:
			var p = gs.era_progress()
			print("%3d min  coins %d rate %.1f baths %d staff %d stars %d (%d/%d/%d) springs %d earned %d inn %d kit %d skills %d" % [t/60, gs.coins, gs.rate(), gs.baths, gs.staff.size(), gs.stars(), gs.param_inn(), gs.param_onsen(), gs.param_food(), gs.springs.size(), gs.total_earned, gs.inn_level, gs.kitchen_level, gs.skills.size()])
		for p in gs.era_progress():
			if p["done"] and not marks.has(p["label"]):
				marks[p["label"]] = t
				print("  done %s at %d min" % [p["label"], t / 60])
		if gs.era_goal_met() and not marks.has("goal"):
			marks["goal"] = t
			print("GOAL at %d min  feats %s  choices %s" % [t / 60, gs.all_feats(), gs.rule_choices()])
		if t >= int(OS.get_environment("SIM_MIN") if OS.get_environment("SIM_MIN") != "" else "120") * 60:
			break
	get_tree().quit()
