extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/zoom_match_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		button(game, &"action", game.recovering <= 0 and game.flashed == 0 and game.size_now < game.HEIGHT)


	func miss(game) -> void:
		button(game, &"action", true)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.53
		return game.subject == 2 and game.focused > 0.7 and game.flashed == 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var subjects := {}
	var moved := false
	for i in 1600:
		pilot.play(game)
		game.step(0.02)
		subjects[game.subject] = true
		moved = moved or absf(game.drift) > 26
	check(subjects.size() == 3 and moved, "all three subjects cycle and later drift")
	exercise(Game, Pilot, "PASS: zoom match controls, variants, miss, medals and replay")
