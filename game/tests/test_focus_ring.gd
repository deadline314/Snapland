extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/focus_ring_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		steer(game, game.aim - game.focus, 0.056)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.52
		return game.score >= 15 and game.moth == 0 and absf(game.aim - game.focus) < 0.1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	for frame in 530:
		pilot.play(game)
		game.step(0.02)
		if game.moth > 0:
			break
	var position := game.focus
	var total := game.score
	pilot.steer(game, 9)
	game.step(0.21)
	check(game.moth > 0 and game.focus == position and game.score == total, "moth pauses drift, input and scoring")
	exercise(Game, Pilot, "PASS: focus ring controls, variants, miss, medals and replay")
