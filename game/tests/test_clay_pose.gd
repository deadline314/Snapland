extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/clay_pose_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		var i: int = game.arm
		var ready: bool = absf(game.angles[i] - game.targets[i]) < 0.067
		button(game, &"action", game.printed <= 0 and game.recovering <= 0 and not ready)


	func miss(game) -> void:
		if game.recovering <= 0:
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering < 0.34 and game.recovering > 0
		return game.double_arm and game.rolling and absf(game.angles[game.arm] - game.targets[game.arm]) < 0.18


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	for i in 800:
		pilot.play(game)
		game.step(0.03)
	check(game.double_arm and game.misses == 0 and game.frame > 5, "later frames ask for both arms")
	game.clear_input()
	check(not game.rolling and game.misses == 0, "suspending input stops an arm without taking a picture")
	exercise(Game, Pilot, "PASS: clay pose controls, variants, miss, medals and replay")
