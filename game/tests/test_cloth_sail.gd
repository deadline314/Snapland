extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/cloth_sail_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		button(game, &"down", game.gull)
		if not game.gull and game.timer > -0.04 and not game.jumped:
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering < 0.55 and game.recovering > 0
		return game.timer >= -0.054 and not game.gull and not game.jumped


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	pilot.tap(game)
	for i in 100:
		game.step(0.02)
	check(game.recovering > 0, "premature jump cannot coast through the rock")
	game.reset(false, "day")
	game.step(2.41)
	for i in 1650:
		if not game.gull:
			pilot.play(game)
		game.step(0.02)
		if game.recovering > 0:
			break
	check(game.gull and game.recovering > 0, "standing under a suspended gull tips the paper boat")
	exercise(Game, Pilot, "PASS: cloth sail controls, variants, miss, medals and replay")
