extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/cart_passing_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		if game.stunned > 0.0 or game.phase != "come":
			button(game, &"action", game.phase != "come" and game.stunned <= 0.0)
			return
		var stare: bool = game.tell() < 0
		button(game, &"action", not (stare and game.gap < game.CRASH + game.closing() * 0.13))

	func miss(game) -> void:
		button(game, &"action", true)


func _rules() -> void:
	var game := _opened()
	game.touched = true
	check(game.kind == "clerk" and not game.stubborn, "the first driver always gives way")
	game._tried = true
	game.stubborn = true
	game.gap = 60.0
	game._dodge()
	var late: int = game.score
	check(late > game.DODGE + 60, "dodging a stubborn one at the last moment pays")
	game.gap = 500.0
	game._dodge()
	check(game.score - late <= game.DODGE + 1, "dodging early pays next to nothing")
	late = game.score
	game.stubborn = false
	game.gap = 100.0
	game._dodge()
	check(game.score == late, "giving way to someone about to stop pays nothing")
	game._meet()
	game.gap = game.CRASH
	game._crash()
	check(game.stunned > 0.0 and game.mistakes == 1, "two who will not stop have a crash")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: cart passing")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
