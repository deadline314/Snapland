extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/teacup_waltz_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.stop == 0.0 and game.speed < game.target - 0.04:
			tap(game, game.next)


	func miss(game) -> void:
		if game.recovering == 0.0:
			tap(game, game.next)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 1.12
		return game.play_time > 2.0 and absf(sin(game.turn)) > 0.93


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 2
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	pilot.tap(game, &"left")
	var start := game.speed
	pilot.tap(game, &"left")
	check(game.speed == start, "same side cannot pump twice")
	var margin := game.margin
	for frame in 600:
		game.step(0.02)
		if game.stop > 0.0:
			break
	check(game.stop > 0 and game.margin < margin, "tempo pauses and band tightens")
	pilot.tap(game, game.next)
	check(game.misses == 1 and game.mistakes == 0, "a tap into silence spills the tea")
	exercise(Game, Pilot, "PASS: teacup waltz controls, variants, miss, medals and replay")
