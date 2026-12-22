extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/anchor_chain_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	const PER_ARROW := 0.12
	var last := -9.0

	## Loads the chain to about three quarters just before the swell, then
	## cranks as fast as eight arrows a second.
	func play(game) -> void:
		var want := false
		if not game.down():
			if game.lifted(): want = game.strain < 88.0
			else:
				var left: float = game.span - (game.clock - game.phase_at)
				want = game.strain < 68.0 and left < 1.9
		_crank(game, want)

	func miss(game) -> void:
		_crank(game, not game.down())

	func _crank(game, want: bool) -> void:
		var next: StringName = game.ORDER[(game.hand + 1) % 4] if game.hand >= 0 else &"up"
		if not want or game.clock < last: last = minf(last, game.clock - PER_ARROW)
		if want and game.clock - last >= PER_ARROW:
			last = game.clock
			for key in game.ORDER: button(game, key, false)
			button(game, next, true)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: anchor chain")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 2
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game._push(&"up")
	game._sea("calm")
	game._push(&"right")
	var still: float = game.ship
	check(game.strain > 0.0 and game.turned > 0.0, "a turn in calm water loads the chain")
	game._sea("lift")
	game._push(&"down")
	check(game.ship - still > still * 3.0, "the same turn on a swell moves the ship")
	var before: float = game.turned
	game._push(&"right")
	check(game.turned < before, "backwards lets chain out")
	game.strain = 101.0
	game.step(0.02)
	check(game.down() and game.mistakes == 1, "a full strain breaks it")
