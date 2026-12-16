extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/rain_console_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		button(game, &"action", game.recovering <= 0 and game.umbrella)


	func miss(game) -> void:
		button(game, &"action", true)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.92
		return game.play_time > 1.0 and game.wet and game.umbrella


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var bluffs := 0
	for i in 1500:
		pilot.play(game)
		game.step(0.02)
		if game.snapshot().fake:
			bluffs += 1
			check(game.umbrella and game.wet, "the half fold does not call for a stop")
	check(bluffs > 0 and game.misses == 0, "an alert rain operator sees the bluffs")
	exercise(Game, Pilot, "PASS: rain console controls, variants, miss, medals and replay")
