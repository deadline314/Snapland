extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/cookie_mold_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		if game.act == "rest":
			button(game, &"action", game.clock - game.act_at > 0.15)
			return
		if game.act != "fly": return
		var left: float = (1.0 - (game.clock - game.act_at) / game.flight()) * game.flight()
		var spare: float = left * game.pace(game.DRIFT)
		var turned: float = game.angle + spare
		var gap: float = ceilf(turned / 360.0) * 360.0 - turned
		var need: float = gap / (game.spin_speed() - game.pace(game.DRIFT))
		# Another turn only if there is time for it.
		button(game, &"action", need > 0.012 and need < left)

	func miss(game) -> void:
		if game.act == "rest": button(game, &"action", game.clock - game.act_at > 0.15)
		elif game.act == "fly": button(game, &"action", game.angle < 150.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: mould flip turns, level landing, bite, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	for frame in 20: game.step(0.01)
	game._press(&"action")
	game._release(&"action")
	while game.act == "fly": game.step(0.01)
	check(game.score == 0 and game.mistakes == 0, "a mould that never turned drops nothing")
	while game.act != "rest": game.step(0.01)
	for frame in 20: game.step(0.01)
	game._press(&"action")
	game._release(&"action")
	game.angle = 360.0
	while game.act == "fly":
		game.angle = 360.0
		game.step(0.01)
	check(game.score == 60, "one clean turn, dead level (%d)" % game.score)
	check(game.TURN_PAY[3] > 3 * game.TURN_PAY[1], "three turns beat three singles")
