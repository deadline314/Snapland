extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/soft_landing_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		steer(game, game.pad_x - game.feet.x, 6)
		button(game, &"action", game.feet.y > 440)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.48
		return game.canopy and game.gentle() and game.feet.y > 503


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 1
	game.reset(false, "day")
	game.step(2.41)
	var initial_width := game.radius()
	var pilot := Pilot.new()
	for i in 62:
		pilot.steer(game, game.pad_x - game.feet.x)
		game.step(0.02)
	check(game.cracked and game.misses == 1 and game.score == 0, "no parachute cracks an egg even over the pad")
	game.step(2)
	pilot.button(game, &"action", true)
	pilot.button(game, &"left", true)
	for i in 150:
		game.step(0.02)
	check(not game.cracked and game.misses == 2 and game.radius() < initial_width, "gentle touchdown outside moving target also misses")
	exercise(Game, Pilot, "PASS: soft landing controls, variants, miss, medals and replay")
