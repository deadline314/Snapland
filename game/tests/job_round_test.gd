extends "res://game/tests/arcade_round_test.gd"
## The arcade round rules for a side job, which has no sticker: a gold round is
## filed as a medal instead and must survive a reload.
const Jobs = preload("res://game/core/side_jobs.gd")


func _play_and_reload(driver: Script, player: Script) -> void:
	var error := Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir())
	if not error.is_empty():
		failures.append(error)
		return
	var job := Jobs.find(driver.resource_path.get_file().trim_suffix("_driver.gd"))
	if job.is_empty():
		failures.append("Missing side job")
		return
	check(Catalog.find(str(job.id)).is_empty(), "a side job stays outside the 128")
	var session := Session.new()
	session.encounter = job
	root.add_child(session)
	session.set_process(false)
	var results: Array[Dictionary] = []
	session.finished.connect(func(row: Dictionary) -> void: results.append(row))
	session.start(str(job.id))
	var game: Base = session.active_driver
	if game == null:
		failures.append("%s did not open" % job.id)
		return
	game.round_seed = 0
	session.reset_round()
	session.reduced_motion = true
	var pilot: Controls = player.new()
	pilot.pad = true
	pilot.input_sink = session._unhandled_input
	for frame in 5200:
		if session.ended: break
		if game.stage == "play": pilot.play(game)
		session._process(1.0 / 60.0)
	session.free()
	if results.size() != 1:
		failures.append("Session %s emitted %d results" % [job.id, results.size()])
		return
	var progress := root.get_node("Progress")
	var medal := int(results[0].score_summary.get("medal", 0))
	check(medal == 3, "%s: a real session reaches gold (%d points)" % [job.id, results[0].score])
	var pay := Jobs.settle(progress, str(job.id), int(results[0].score), medal)
	check(pay.saved and pay.first and pay.gold, "the first medal and the first gold are both noticed")
	var again := Jobs.settle(progress, str(job.id), int(results[0].score), medal)
	check(not again.first and not again.gold and int(again.coins) == 0, "and pay only once")
	progress.load_progress()
	check(Jobs.medal_of(progress, str(job.id)) == 3, "the medal survives a reload")
