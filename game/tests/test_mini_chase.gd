extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/mini_chase_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		button(game, &"action", game.gap * 4.0 > game.speed - 310)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.68
		return game.count() == 3 and absf(game.lane) > 0.86 and absf(game.gap) < 72


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var alley := false
	for i in 1250:
		pilot.play(game)
		game.step(0.02)
		alley = alley or absf(game.lane) > 0.9
	check(alley and game.count() == 3 and game.misses == 0, "changing pressure can track all three cars in an alley")
	exercise(Game, Pilot, "PASS: mini chase controls, variants, miss, medals and replay")
