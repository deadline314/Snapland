extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/sky_bloom_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if not game.stars.is_empty() and game.stars[0].wait <= 0.016 and game.recovering == 0:
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.57
		return not game.blooms.is_empty() and game.blooms.back().age < 0.51 and game.blooms.back().quality > 0.85 and game.stars.size() == 1 and game.stars[0].wait < 0.131


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	pilot.tap(game)
	check(game.score == 0 and game.blooms[0].quality == 0, "early spark is small and earns no points")
	var pairs := false
	var bent := false
	for i in 1540:
		pilot.play(game)
		game.step(0.02)
		pairs = pairs or game.stars.size() == 2
		bent = bent or (not game.stars.is_empty() and game.stars[0].sway)
		check(game.blooms.size() <= 4, "short-lived trails are bounded")
	check(pairs and bent and game.misses == 0, "a tap per rising star can clear pairs and swaying stars")
	exercise(Game, Pilot, "PASS: sky bloom controls, variants, miss, medals and replay")
