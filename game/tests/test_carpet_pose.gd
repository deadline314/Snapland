extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/carpet_pose_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.pose < 0 and game.until <= -0.052:
			tap(game, Game.POSE_KEYS[game.request])


	func miss(game) -> void:
		if game.pose < 0 and game.until < 0:
			tap(game, Game.POSE_KEYS[(game.request + 1) % 3])


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.52
		return game.partner >= 0 and game.pose < 0 and game.until < 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	pilot.tap(game, Game.POSE_KEYS[game.request])
	check(game.recovering > 0 and game.score == 0, "premature pose misses")
	var revised := false
	var pair := false
	for i in 1800:
		pilot.play(game)
		game.step(0.02)
		revised = revised or game.previous >= 0
		pair = pair or game.partner >= 0
	check(revised and pair and game.misses == 1, "a late correction and a two-pose sequence are both readable")
	exercise(Game, Pilot, "PASS: carpet pose controls, variants, miss, medals and replay")
