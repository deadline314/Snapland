extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/cloud_carpet_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.recovering == 0 and game.crossed <= 0:
			button(game, &"action", game.length_px < game.ORIGIN.distance_to(game.island) - 4.0)


	func miss(game) -> void:
		if game.recovering <= 0:
			button(game, &"action", game.length_px < 220.0)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.45
		return game.play_time > 1.05 and game.unrolling and game.length_px > 460


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 3
	game.reset(false, "noon")
	game.step(2.41)
	var pilot := Pilot.new()
	pilot.button(game, &"action", true)
	for i in 150:
		game.step(0.02)
	pilot.button(game, &"action", false)
	check(game.misses == 1 and not game.short and game.score == 0, "overshoot springs the carpet up")
	for i in 85:
		game.step(0.02)
	pilot.tap(game)
	check(game.short and game.mistakes == 1, "short roll has its own hanging miss")
	exercise(Game, Pilot, "PASS: cloud carpet controls, variants, miss, medals and replay")
