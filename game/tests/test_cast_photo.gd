extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/cast_photo_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.freeze <= 0 and game.ready_count() == game.cast.size():
			tap(game)


	func miss(game) -> void:
		if game.cast.size() < 10:
			play(game)
		elif game.freeze <= 0:
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.51
		return game.cast.size() == 10 and game.freeze <= 0 and game.ready_count() == 10


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var moods := {}
	var people := {}
	for frame in 1560:
		for mood in game.moods:
			moods[mood] = true
		for actor in game.cast:
			people[actor] = true
		pilot.play(game)
		game.step(0.02)
	check(people.size() == 10 and moods.size() == 5, "all districts arrive and each expression appears")
	check(game.misses == 0 and game.shot >= 10, "a real shutter press is possible for each complete group")
	exercise(Game, Pilot, "PASS: cast photo controls, variants, miss, medals and replay")
