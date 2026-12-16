extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/slipper_seek_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if not game.caught and game.recovering <= 0:
			button(game, &"action", game.reach < game.slipper - 8.0)


	func miss(game) -> void:
		button(game, &"action", game.reach < game.trap)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0.0 and game.recovering < 0.36
		return game.play_time > 1.7 and game.extending and game.reach > 420 and game.slipper - game.reach > 80


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 6
	game.reset(false, "day")
	game.step(2.5)
	var start := game.slipper
	game.step(0.4)
	check(not is_equal_approx(start, game.slipper), "the shoe moves")
	var pilot := Pilot.new()
	for frame in 180:
		pilot.miss(game)
		game.step(1.0 / 60.0)
		if game.recovering > 0:
			break
	check(game.misses == 1 and game.mistakes == 0 and not game.caught, "trap starts a free cat leap")
	exercise(Game, Pilot, "PASS: slipper seek controls, variants, miss, medals and replay")
