extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/chocolate_etching_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		var ahead: Vector2 = game.line[posmod(game.reached + 1, game.line.size())]
		steer_to(game, (ahead - game.needle).rotated(game.turned))
		button(game, &"action", game.heat_up < 0.55 and (game.heat_up < 0.2 or pressed.has(&"action")))

	## The needle turns to the nearest of eight directions, like a thumb would.
	func steer_to(game, way: Vector2) -> void:
		var part := wrapi(roundi(way.angle() / (PI * 0.25)), 0, 8)
		button(game, &"right", part in [7, 0, 1])
		button(game, &"down", part in [1, 2, 3])
		button(game, &"left", part in [3, 4, 5])
		button(game, &"up", part in [5, 6, 7])

	func miss(game) -> void:
		var out: Vector2 = game.needle.rotated(game.turned)
		steer_to(game, out)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: gear engraving outline, heat, cracks, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	for frame in 200: game.step(0.01)
	check(game.score == 0 and not game.cut(), "the needle waits for the first push")
	game._press(&"action")
	for frame in 20: game.step(0.01)
	check(game.hot and is_equal_approx(game.speed(), game.pace(game.PACE * (1.0 + 0.18 * game.heat())) * game.HOT_PACE), "heat makes it faster")
	game.heat_up = 0.999
	game.step(0.01)
	check(game.cut() and game.mistakes == 1, "too much of it melts the slab")
	for kind in 4: check(Driver._spaced(Driver.outline(kind)).size() > 60, "outline %d has a length" % kind)
