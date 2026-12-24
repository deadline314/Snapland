extends SceneTree
## Each challenge supplies a player that reacts to its *visible* targets and
## one that deliberately misses. Use both devices across seeded full rounds.
const Controls = preload("res://game/tests/arcade_controls.gd")
const Base = preload("res://game/minigames/arcade/arcade_driver.gd")
const Session = preload("res://game/minigames/session.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Guard = preload("res://game/core/test_save_guard.gd")
var failures: Array[String] = []
## Games that pay in big lumps get more than one draw per variation: a medal must
## be within reach of a good player, not guaranteed by every draw.
var tries := 1


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func exercise(driver: Script, player: Script, marker: String) -> void:
	var seen := {}
	var game: Base = driver.new()
	for seed_value in 64:
		game.round_seed = seed_value
		game.reset(false, "day")
		var draws: Array = seen.get_or_add(game.variant.id, [])
		if draws.size() < tries: draws.append(seed_value)
		if seen.size() == game.variants.size() and seen.values().all(func(row: Array) -> bool: return row.size() >= tries):
			break
	check(seen.size() >= 2 and seen.size() == game.variants.size(), "all variations reachable")
	for draws: Array in seen.values():
		for test in ["keyboard", "pad", "bronze", "assist", "miss", "idle", "marathon"]:
			var draw := 0
			while draw < draws.size() and not _play(game, player, test, draws[draw], draw == draws.size() - 1):
				draw += 1
	_play_and_reload(driver, player)
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print(marker)
	quit(int(not failures.is_empty()))


## One round. True when it showed what it was played for; only the last draw reports.
func _play(game: Base, player: Script, test: String, seed_value: int, last: bool) -> bool:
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
	var shown := true
	var fault := ""
	match test:
		"idle": check(game.score == 0 and not result.ordinary_eligible, label + " idle pays nothing")
		"miss": check(game.fail_at > 0 and heard, label + " comic miss recorded")
		"assist":
			shown = result.ordinary_eligible and not result.devil
			fault = " assisted round"
		"bronze":
			shown = game.medal() == 1 and result.ordinary_eligible and not result.devil
			fault = " bronze only"
		"marathon":
			shown = result.ordinary_eligible
			fault = " shortened round"
		_:
			shown = result.devil and heard and game.medal() == 3
			fault = " gold with sound"
	if last: check(shown, label + fault)
	return shown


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
	for seed_value in maxi(3, tries):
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
