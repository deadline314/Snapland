extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/crab_marbles_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Raises a paddle when the pearl comes down onto its outer half.
	func play(game) -> void:
		for side in 2:
			var key: StringName = &"left" if side == 0 else &"right"
			var pivot: Vector2 = game.PIVOTS[side]
			var across: float = (game.ball.x - pivot.x) * (1.0 if side == 0 else -1.0)
			var plank: float = pivot.y + sin(game.REST) * across
			var high: float = plank - game.ball.y
			var falling: bool = game.pace_of.y > -60.0
			button(game, key, not game.down() and falling and across > 34.0 and across < game.PADDLE + 22.0 and high < 30.0 + game.pace_of.y * 0.03 and high > -30.0)

	func miss(game) -> void:
		button(game, &"left", not game.touched)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: crab marbles")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 5
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	for crab in game.crabs: crab.lit = crab != game.crabs[0]
	game.live = false
	game.ball = game.crabs[0].at + Vector2(0, -50)
	game.pace_of = Vector2(0, 300)
	game.step(0.02)
	check(game.score == 0, "a crab pays nothing before a paddle touched the pearl")
	game.live = true
	game.swung_at = game.clock
	game.ball = game.crabs[0].at + Vector2(0, -50)
	game.pace_of = Vector2(0, 300)
	game.step(0.02)
	check(game.score > 0 and game.hole_open(), "three lamps open the hole")
	var before: int = game.score
	game.ball = game.HOLE
	game.step(0.02)
	check(game.score - before == game.HOLE_PAY and not game.hole_open(), "the hole pays once")
	game.ball = Vector2(640, game.MOUTH + 4)
	game.pace_of = Vector2(0, 100)
	game._spat = false
	game.step(0.02)
	check(game.down() and game.mistakes == 1, "whatever gets past is eaten")
