extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/caption_catch_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.recovering > 0 or game.strips.is_empty():
			steer(game, 0.0)
			return
		var line: Dictionary = game.strips[0]
		steer(game, game.speaker_x(line.speaker) - line.x, 19)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.6
		return game.strips.size() == 3 and game.strips[2].y > 185


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var chorus := false
	for i in 1500:
		pilot.play(game)
		game.step(0.025)
		if game.strips.size() == 3:
			var seen := {}
			for strip in game.strips:
				seen[strip.speaker] = true
			chorus = chorus or seen.size() == 3
	check(chorus and game.misses == 0, "three simultaneous speakers can be matched without dropping a subtitle")
	exercise(Game, Pilot, "PASS: caption catch controls, variants, miss, medals and replay")
