extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/leaf_blower_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		# Waits for a full pile: blowing earlier pays little or costs points.
		var best := -INF
		var dx := 0.0
		var ready := false
		for i in 5:
			var distance := float(game.CENTERS[i]) - float(game.nozzle)
			var value := float(game.beds[i]) * 360.0 - absf(distance)
			if value > best:
				dx = distance
				best = value
				ready = game.beds[i] == game.LIMIT and absf(distance) < 80.0
		steer(game, dx, 12.0)
		button(game, &"action", ready)


	func capture(game, step: int) -> bool:
		return game.recovering > 0.25 and game.recovering < 0.49 if step == 2 else game.play_time > 6.25


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 4
	game.reset(false, "noon")
	game.step(2.41)
	for i in 200:
		game.step(0.05)
	check(game.breeze > 0 and game.score == 0, "gust returns leaves without awarding idle points")
	for i in 500:
		game.step(0.05)
		if game.recovering > 0:
			break
	check(game.beds.min() == game.LIMIT and game.mistakes == 0, "all beds covered triggers free first bush")
	exercise(Game, Pilot, "PASS: leaf blower controls, variants, miss, medals and replay")
