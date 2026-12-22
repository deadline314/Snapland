extends "res://game/tests/job_round_test.gd"
const Driver = preload("res://game/minigames/arcade/wire_cut_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		for id in [&"left", &"right", &"action"]: button(game, id, false)
		if game.busy() or game.clock - game.case_at < 1.3 or game.clock - game.cut_at < 0.8: return
		var want: int = game.ends.find(game.target)
		if game.cursor == want: button(game, &"action", true)
		else: button(game, &"right" if want > game.cursor else &"left", true)

	func miss(game) -> void:
		for id in [&"left", &"right", &"action"]: button(game, id, false)
		if game.busy(): return
		if game.ends[game.cursor] == game.target: button(game, &"right", true)
		else: button(game, &"action", true)

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: wire cut")


func _rules() -> void:
	for seed_value in 12:
		var game := Driver.new()
		game.round_seed = seed_value
		game.reset(false, "night")
		var clamps := game.ends.duplicate()
		clamps.sort()
		check(clamps == range(game.ends.size()), "every wire has its own clamp")
		while game.stage != "play": game.step(0.02)
		while game.busy(): game.step(0.02)
		game.cursor = game.ends.find(game.target)
		game._press(&"action")
		check(game.cases == 1 and game.score > game.CUT_POINTS, "the blinking wire opens the case")
	var slow := Driver.new()
	slow.round_seed = 1
	slow.reset(false, "night")
	while slow.party_at < 0.0 and slow.stage != "done": slow.step(0.05)
	check(slow.mistakes == 1 and slow.score == 0, "a fuse that burns down is a party too")
