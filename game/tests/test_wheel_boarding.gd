extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/wheel_boarding_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		var seat := int(game.nearest())
		if game.aligned() and seat != game.broken and game.queue.front() == seat % 4:
			tap(game)


	func miss(game) -> void:
		if game.recovering <= 0.0 and game.aligned() and game.nearest() % 4 != game.queue.front():
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 1.0
		return game.play_time > 3.0 and game.aligned() and game.open_seat < 0 and game.nearest() % 4 == game.queue.front()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 12
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	for frame in 1500:
		game.step(0.02)
		if game.broken >= 0 and game.nearest() == game.broken and game.aligned():
			break
	check(game.broken >= 0 and game.aligned(), "late service has a broken gondola")
	pilot.tap(game)
	check(game.misses == 1 and game.score == 0, "a broken cabin never pays")
	exercise(Game, Pilot, "PASS: wheel boarding controls, variants, miss, medals and replay")
