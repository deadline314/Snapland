extends "res://game/tests/job_round_test.gd"
const Driver = preload("res://game/minigames/arcade/pin_pick_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Plays by the tremble alone, like a hand would.
	func play(game) -> void:
		var state: Dictionary = game.snapshot()
		var quiet: bool = game.clock < state.guard_at - 0.9 or game.clock > state.guard_at + state.guard_stay
		if float(state.tremble) >= 1.0: button(game, &"action", false)
		else: button(game, &"action", quiet and game.lift <= 0.0 or pressed.has(&"action") and quiet)

	func miss(game) -> void:
		button(game, &"action", not game.spent)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_guard_rule()
	exercise(Driver, Pilot, "PASS: pin pick")


func _guard_rule() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.seated = 2
	game.guard_at = game.clock
	game._press(&"action")
	for step in 30: game.step(0.02)
	check(game.seated == 0 and game.mistakes == 1, "scratching under the torch loses the whole lock")
