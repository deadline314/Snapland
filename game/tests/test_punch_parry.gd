extends "res://game/tests/job_round_test.gd"
const Driver = preload("res://game/minigames/arcade/punch_parry_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		button(game, &"action", false)
		if game.act == "wind" and game.strike_at - game.clock <= 0.02: button(game, &"action", true)

	func miss(game) -> void:
		button(game, &"action", false)
		if game.act == "wind" and game.strike_at - game.clock < 0.4: button(game, &"action", true)

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: punch parry")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.act != "wind": game.step(0.01)
	while game.strike_at - game.clock > 0.35: game.step(0.01)
	game._press(&"action")
	check(game.score == 0 and game.clock < game.open_until, "blocking too early leaves the arms open")
	while game.holes == 0: game.step(0.01)
	check(game.mistakes == 1, "and the blow punches a hole")
	while not (game.act == "wind" and game.strike_at - game.clock <= 0.01): game.step(0.01)
	game._press(&"action")
	check(game.score == game.SHARP_POINTS, "blocking on the landing is the sharp block")
