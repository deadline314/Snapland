extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/pillow_toss_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if not game.hidden and absf(game.pillow - game.BEDS[game.slot]) < 54:
			tap(game)


	func miss(game) -> void:
		if game.recovering <= 0.0 and absf(game.pillow - game.BEDS[game.slot]) > 130:
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.38
		return game.play_time > 2.5 and game.flight == 0 and not game.hidden and game.snapshot().pop > 0.26 and game.slot != 2 and absf(game.pillow - game.BEDS[game.slot]) < 69


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 9
	game.reset(false, "noon")
	game.step(2.5)
	var pilot := Pilot.new()
	for frame in 1500:
		game.step(0.02)
		if game.hidden:
			break
	check(game.hidden, "ghost can hide behind a post")
	pilot.tap(game)
	check(game.misses == 1 and not game.hit, "the post blocks a throw")
	exercise(Game, Pilot, "PASS: pillow toss controls, variants, miss, medals and replay")
