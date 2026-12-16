extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/dolly_take_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		steer(game, game.star - game.lens(), 6.2)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0.0 and game.recovering < 0.48
		return game.play_time > 1.02 and game.star < 801 and game.star > 465


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var stayed := false
	var turned := false
	var facing: int = game.facing
	for i in 900:
		pilot.play(game)
		var prev: float = game.star
		game.step(0.03)
		stayed = stayed or prev == game.star
		turned = turned or facing != game.facing
	check(stayed and turned and game.curve() > 0.8, "actor stops, reverses and the track curves")
	exercise(Game, Pilot, "PASS: dolly take controls, variants, miss, medals and replay")
