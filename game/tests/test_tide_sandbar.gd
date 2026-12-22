extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/tide_sandbar_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Goes out to thirty metres, drops markers on the way back, and only
	## believes a horn that takes the water with it.
	func play(game) -> void:
		button(game, &"action", false)
		if game.down():
			steer(game, 0.0)
			return
		var leave: bool = game.tide == "rush" or game.tide == "in"
		if game.tide == "horn" and game.real and game.clock - game.tide_at > 0.3: leave = true
		if game.loaded or game.flags.size() >= 8: leave = true
		if game.tide == "horn" and game.runner < 2.0: leave = true
		var goal := 27.0
		if game.chest > 0.0: goal = game.chest
		var clear := true
		for spot in game.flags:
			if absf(spot - game.runner) < game.APART + 0.05: clear = false
		if clear and game.runner > game.FIRST + 0.2 and (not leave or game.tide != "rush"): button(game, &"action", true)
		if leave: goal = 0.0
		elif game.runner > 24.0 and game.chest < 0.0: goal = 0.0 if game.flags.size() >= 5 else 27.0
		steer(game, goal - game.runner, 0.3)

	func miss(game) -> void:
		button(game, &"action", false)
		steer(game, 30.0 - game.runner, 0.3)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: tide sandbar")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 2
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game.tide = "calm"
	game.tide_at = game.clock
	game.sea = game.FAR
	game.runner = 20.0
	game._push(&"action")
	game._push(&"action")
	check(game.flags.size() == 1 and game.score == 0, "a marker needs room and pays nothing out there")
	game.runner = 0.2
	game.planted_at = -9.0
	game.step(0.02)
	check(game.score == game.worth(20.0), "it pays on the steps")
	game.runner = 30.0
	game.tide = "rush"
	game.sea = 29.0
	game.step(0.02)
	check(game.down() and game.flags.is_empty(), "the tide takes whoever is late")
