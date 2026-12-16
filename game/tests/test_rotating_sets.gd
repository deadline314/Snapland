extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/rotating_sets_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.aligned() and game.frozen <= 0 and game.recovering == 0:
			tap(game)


	func miss(game) -> void:
		if game.travel > 0.62 and not game.aligned():
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0.43 and game.recovering < 0.55
		return game.duo and game.frozen > 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var original := game.direction
	var reverse := false
	var pairs := false
	var pilot := Pilot.new()
	for frame in 1760:
		pilot.play(game)
		game.step(0.02)
		reverse = reverse or original != game.direction
		pairs = pairs or game.duo
	check(game.misses == 0 and reverse and pairs, "two actors stay aligned even through reverse and index wrap")
	exercise(Game, Pilot, "PASS: rotating sets controls, variants, miss, medals and replay")
