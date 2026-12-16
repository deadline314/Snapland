extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/finale_queue_driver.gd")


class Pilot extends Controls:
	var last := -1.0


	func play(game) -> void:
		if game.waiting > 0 or game.recovering > 0 or game.elapsed < 0.45 or game.clock - last < 0.37:
			return
		var available: int = game.goal - game.cast.size()
		var side := 0 if game.lines[0].size() == 1 else 1
		if game.lines[1-side].size() <= available:
			side = 1-side
		tap(game, &"right" if side else &"left")
		last = game.clock


	func miss(game) -> void:
		if game.waiting > 0 or game.recovering > 0 or game.clock - last < 0.26:
			return
		var side := 0 if game.lines[0].size() == 1 else 1
		if game.goal - game.cast.size() <= 1:
			side = 1 - side
		tap(game, &"right" if side else &"left")
		last = game.clock


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.51 and game.cast.size() > game.goal
		return game.goal >= 5 and game.goal - game.cast.size() == 2 and game.clock - game._entrance > 0.2


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var changes := {}
	for i in 1630:
		if game.elapsed > 0.91:
			pilot.play(game)
		game.step(0.02)
		if game.changed:
			changes[game.surprise] = true
		check(game.lines[0].size() == 1 or game.lines[1].size() == 1, "there is always a way to fill the last spot")
	check(changes.size() == 2 and game.misses == 0, "both a departing and a cutting actor leave solvable groups")
	exercise(Game, Pilot, "PASS: finale queue controls, variants, miss, medals and replay")
