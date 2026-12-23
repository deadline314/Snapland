extends SceneTree
## Each challenge supplies a player that reacts to its *visible* targets and
## one that deliberately misses. Use both devices across seeded full rounds.
const Controls = preload("res://game/tests/arcade_controls.gd")
const Base = preload("res://game/minigames/arcade/arcade_driver.gd")
const Session = preload("res://game/minigames/session.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Guard = preload("res://game/core/test_save_guard.gd")
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func exercise(driver: Script, player: Script, marker: String) -> void:
	var seen := {}
	var game: Base = driver.new()
	for seed_value in 64:
		game.round_seed = seed_value
		game.reset(false, "day")
		if not seen.has(game.variant.id):
			seen[game.variant.id] = seed_value
		if seen.size() == game.variants.size():
			break
	check(seen.size() >= 2 and seen.size() == game.variants.size(), "all variations reachable")
	for seed_value: int in seen.values():
		for test in ["keyboard", "pad", "bronze", "assist", "miss", "idle", "marathon"]:
			game.round_seed = seed_value
			game.round_scale = 0.5 if test == "marathon" else 1.0
			game.reset(test == "assist", "day")
			var controls: Controls = player.new()
			controls.pad = test == "pad" or test == "marathon"
			var heard := false
			var stopped := false
			for frame in 5000:
				if game.stage == "done":
					break
				if game.stage == "play" and not stopped:
					match test:
						"idle": pass
						"miss": controls.miss(game)
						"bronze":
							if game.medal() >= 1:
								game.clear_input()
								stopped = true
							else:
								controls.play(game)
						_: controls.play(game)
				game.step(1.0 / 60.0 if not controls.pad else (0.026 if frame % 2 == 0 else 0.014))
				if not game.consume_notes().is_empty():
					heard = true
			var result := game.snapshot()
			var label := "%s / %s / %d points" % [game.variant.id, test, game.score]
			check(result.ended and game.clock <= 65.0, label + " ends on time")
			check(result.success == (result.medal >= 1) and result.ordinary_eligible == result.success, label + " artwork preserves the earned result")
			check(is_zero_approx(result.remaining), label + " round clock reaches zero")
			match test:
				"idle": check(game.score == 0 and not result.ordinary_eligible, label + " idle pays nothing")
				"miss": check(game.fail_at > 0 and heard, label + " comic miss recorded")
				"bronze": check(game.medal() == 1 and result.ordinary_eligible and not result.devil, label + " bronze only")
				"assist": check(result.ordinary_eligible and not result.devil, label + " assisted round")
				"marathon": check(result.ordinary_eligible, label + " shortened round")
				_: check(result.devil and heard and game.medal() == 3, label + " gold with sound")
	_play_and_reload(driver, player)
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print(marker)
	quit(int(not failures.is_empty()))


func _play_and_reload(driver: Script, player: Script) -> void:
	var error := Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir())
	if not error.is_empty():
		failures.append(error)
		return
	var identity := Catalog.identity(driver.resource_path.get_file().trim_suffix("_driver.gd"))
	if identity.is_empty():
		failures.append("Missing game identity")
		return
	var session := Session.new()
	root.add_child(session)
	session.set_process(false)
	var results: Array[Dictionary] = []
	session.finished.connect(func(row: Dictionary) -> void: results.append(row))
	session.start(identity.id)
	var game: Base = session.active_driver
	session.reduced_motion = true
	# This is about a gold round reaching the save file. One draw can be a bad one
	# even for a good player, who then plays again.
	for seed_value in 3:
		results.clear()
		game.round_seed = seed_value
		session.reset_round()
		var pilot: Controls = player.new()
		pilot.pad = true
		pilot.input_sink = session._unhandled_input
		for frame in 4500:
			if session.ended:
				break
			if game.stage == "play":
				pilot.play(game)
			session._process(1.0 / 60.0)
		if results.size() != 1 or results[0].devil: break
	session.free()
	if results.size() != 1 or not results[0].ordinary_eligible or not results[0].devil:
		failures.append("Session %s emitted %d results after %s, score %d, misses %d, expected both rewards" % [identity.id, results.size(), game.stage, game.score, game.mistakes])
		return
	var progress := root.get_node("Progress")
	check(progress.complete_game(identity.id, results[0].devil), "save the earned stickers")
	progress.load_progress()
	check(progress.photos.has(identity.photo_id) and progress.photos.has(identity.devil_photo_id), "both stickers survive reload")
