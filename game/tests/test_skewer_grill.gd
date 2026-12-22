extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/skewer_grill_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		for lane in 3:
			var stick: Dictionary = game.sticks[lane]
			var heat: float = stick.heat[stick.side]
			var ripe: bool = heat > 0.86 or (game.flaring(stick) and heat > 0.8)
			if game.freeloader() and stick.side == 1: ripe = heat > game.BLACK + 0.05
			button(game, game.LANES[lane], game.stunned <= 0.0 and stick.cold <= 0.0 and (ripe or (stick.paw > 0.0 and game.clock - stick.paw > 0.25)) and not pressed.has(game.LANES[lane]))

	func miss(game) -> void:
		if game.sticks[0].cold <= 0.0: tap(game, &"left")


func _rules() -> void:
	check(Driver.grade(0.2) == 0 and Driver.grade(0.5) == 1 and Driver.grade(0.9) == 2 and Driver.grade(1.1) == 3, "raw, cooked, golden, burnt")
	var game := _opened()
	game.touched = true
	game.sticks[0] = game._fresh_stick(0)
	game.sticks[0].cold = 0.0
	game.sticks[0].heat = [0.9, 0.9]
	game.sticks[0].side = 1
	game._serve(0)
	check(game.score > 2 * game.SIDE_PAY[2], "two golden sides pay best")
	var before: int = game.score
	game.sticks[1].heat = [1.2, 0.8]
	game._serve(1)
	check(game.score == before and game.mistakes == 1, "a burnt one pays nothing")
	game.free_at = game.clock
	game.sticks[2].heat = [1.2, 0.8]
	game._serve(2)
	check(game.score == before + game.FEE and not game.freeloader(), "unless it goes to the man who never pays")
	game.sticks[0].paw = game.clock
	var side: int = game.sticks[0].side
	game.sticks[0].cold = 0.0
	game._push(&"left")
	check(game.sticks[0].paw < 0.0 and game.sticks[0].side == side, "the same key slaps the cat and leaves the skewer alone")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: skewer grill")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
