extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/sugar_lantern_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		if game.phase != "pour" or game.stunned > 0.0:
			_move(game, Vector2.ZERO)
			return
		_move(game, game.path[mini(game.path.size() - 1, game.reached + 4)] - game.ladle)

	func _move(game, to: Vector2) -> void:
		var way := to.normalized()
		button(game, &"left", way.x < -0.38)
		button(game, &"right", way.x > 0.38)
		button(game, &"up", way.y < -0.38)
		button(game, &"down", way.y > 0.38)

	func miss(game) -> void:
		_move(game, Vector2.UP)


func _rules() -> void:
	for name: String in Driver.BEASTS:
		var path := Driver._smooth(Driver.BEASTS[name])
		check(path.size() > 90 and path[0].distance_to(path[-1]) < 12.0, name + " is one closed stroke")
		for point in path: check(point.y > 160.0 and point.y < 652.0 and point.x > 390.0 and point.x < 890.0, name + " fits the marble")
	var game := _opened()
	game.touched = true
	game._enter_phase("pour")
	game.steps = 100
	game.close_sum = 98.0
	game._finish()
	var fine: int = game.score
	check(game.sold.size() > 0 and fine > game.LIKENESS, "a close likeness pays extra")
	game.close_sum = 50.0
	game._finish()
	check(game.score - fine < fine / 3, "a scrawl pays little")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: sugar lantern")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
