extends SceneTree
## Run both game variants through real controls. Unattended runs never receive
## a medal. Photos and coins use the real persistence boundary in a private save.
const Guard = preload("res://game/core/test_save_guard.gd")
const Shows = preload("res://game/core/rift_catalog.gd")
const Scripts = preload("res://game/core/arcade_scripts.gd")
const StageDriver = preload("res://game/minigames/arcade/curtain_driver.gd")
const ProgressScript = preload("res://game/core/progress.gd")
const CAST := ["toy", "garden", "hotel", "sky", "cinema"]
var errors: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, text: String) -> void:
	if not condition and errors.size() < 16: errors.append(text)


func _run() -> void:
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		push_error("Rehearsals need a private save")
		quit(2)
		return
	var progress := ProgressScript.new()
	root.add_child(progress)
	progress.reset_progress()
	for zone: String in CAST:
		var mode: String = Shows.SHOWS[zone].mode
		var script := Scripts.resolve(mode)
		var controls := load("res://game/tests/%s_player.gd" % mode) as Script
		if script == null or controls == null:
			_check(false, "missing player or action " + mode)
			continue
		var driver: StageDriver = script.new()
		var tested := {}
		for seed_id in 32:
			driver.round_seed = seed_id
			driver.reset(false, "day")
			if tested.has(driver.variant.id): continue
			tested[driver.variant.id] = true
			for assist in [false, true]:
				driver.reset(assist, "night")
				var visitor = controls.new()
				visitor.pad = assist
				_round(driver, visitor, "hit", 1.0 / (30.0 if assist else 60.0), mode)
			if tested.size() == driver.variants.size(): break
		_check(tested.size() == driver.variants.size(), "all variants " + mode)
		driver.round_scale = 0.15
		for pattern in ["idle", "miss"]:
			driver.reset(false, "day")
			_check(driver.ending == "" and driver.score == 0 and driver.mistakes == 0, "nothing carried from retry " + mode)
			_round(driver, controls.new(), pattern, 0.05, mode)
		driver.round_scale = 1
		driver.reset(false, "day")
		controls.new().boundaries(driver, _check)
		_awards(progress, zone)
		await _view(driver)
	progress.queue_free()
	await process_frame
	for error in errors: push_error(error)
	if errors.is_empty(): print("PASS: later district finales, input, counterplay, photos, medals, reduced motion and persistent rewards")
	quit(int(not errors.is_empty()))


func _round(game: StageDriver, visitor, pattern: String, dt: float, mode: String) -> void:
	var frames := 0
	var photo := false
	var notes := 0
	var label := "%s %s %s assist=%s" % [mode, game.variant.id, pattern, game.assisted]
	while game.stage != "done" and frames < 180 * int(1 / dt + 1):
		if game.stage == "play" and game.ending == "":
			if pattern == "hit": visitor.play(game)
			elif pattern == "miss": visitor.miss(game)
		var shot := game.step(dt)
		photo = photo or bool(shot.photo_ready)
		notes += game.consume_notes().size()
		frames += 1
	_check(photo and game.stage == "done", "curtain and still " + label)
	_check(not game.snapshot().ordinary_eligible and not game.snapshot().devil, "no cards " + label)
	if pattern == "hit":
		_check(game.ending == "bow" and game.medal() == 3 and game.touched and notes > 3, "gold and music " + label + " score " + str(game.score))
		_check(game.score_summary(false).medal == 3, "summary " + label)
	else:
		_check(game.ending == "gag" and game.medal() == 0 and game.score == 0, "loss " + label)
		if pattern == "miss": _check(game.mistakes > 0, "notice the mistake " + label)
		else: _check(not game.touched, "no input " + label)


func _awards(progress: Node, zone: String) -> void:
	for i in range(1, 12): progress.photos["photo-%s-devil-%d" % [zone, i]] = {}
	var before := int(progress.coins)
	var ordinary := int(progress.normal_count())
	_check(not progress.record_rift_result(zone, true, 1000, 1).saved, "not yet " + zone)
	progress.photos["photo-%s-devil-12" % zone] = {}
	var first: Dictionary = progress.record_rift_result(zone, true, 1000, 1)
	var best: Dictionary = progress.record_rift_result(zone, true, 1200, 2)
	var gag: Dictionary = progress.record_rift_result(zone, false, 0, 0)
	var repeat: Dictionary = progress.record_rift_result(zone, false, 0, 0)
	_check(first.first and first.coins == 80 and best.coins == 30 and gag.kept and not repeat.kept, "first and repeat " + zone)
	progress.load_progress()
	var record: Dictionary = progress.photos.get(Shows.photo_id(zone), {})
	_check(record.get("best") == 1200 and record.get("medal") == 2 and progress.photos.has(Shows.photo_id(zone, true)), "both photos " + zone)
	_check(progress.coins == before + 110 and progress.normal_count() == ordinary and progress.devil_count(zone) == 12, "counters " + zone)


func _view(game: StageDriver) -> void:
	_check(game.create_view() == null, "no display resources for rules")
	var view = game.view_script.new()
	root.add_child(view)
	view.present(game.snapshot(), true)
	await process_frame
	if view.keeper == null:
		_check(false, "keeper asset")
	else:
		_check(view.keeper.reduced_motion, "reduce idle")
		var same: Array = view.wings.solved.duplicate(true)
		view.present(game.snapshot(), true)
		_check(same == view.wings.solved and same.size() >= 3, "repeatable assembled pose")
		for part in same: _check(part.xform.is_finite(), "finite registered pose")
	view.queue_free()
	await process_frame
