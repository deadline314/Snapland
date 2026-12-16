extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/shadow_cross_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.shade != game.gates[0].bars and game.gates[0].gap < 245:
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering < 0.65 and game.recovering > 0
		return game.score > 0 and game.shade and game.gates[0].bars and game.gates[0].gap > 205 and game.gates[0].gap < 290 and game.gates.size() > 1 and not game.gates[1].bars


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_one_switch_never_farms_points()
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var last := false
	var flips := 0
	for i in 1780:
		pilot.play(game)
		game.step(0.02)
		if game.play_time > 29 and game.shade != last:
			flips += 1
		last = game.shade
	check(flips >= 6 and game.misses == 0, "late run switches frequently and remains traversable")
	exercise(Game, Pilot, "PASS: shadow cross controls, variants, miss, medals and replay")


func _one_switch_never_farms_points() -> void:
	var openings := {}
	for seed_value in 12:
		var game := Game.new()
		var controls := Pilot.new()
		controls.pad = seed_value % 2 == 0
		game.round_seed = seed_value
		game.reset(false, "day")
		openings[game.variant.id] = true
		game.step(2.41)
		controls.tap(game)
		var first_miss_points := -1
		var restarts := 0
		for tick in 820:
			if game.stage == "done":
				break
			var missed := game.recovering > 0
			game.step(0.05)
			if game.misses == 1 and first_miss_points < 0:
				first_miss_points = game.score
			if missed and game.recovering <= 0 and game.stage == "play":
				restarts += 1
				check(game.gates[0].gap >= 500 and game.gates[0].bars != game.shade, "fresh cue and a full approach after recovery")
		check(restarts >= 2 and game.score == first_miss_points and game.medal() == 0, "one switch cannot earn bronze, seed %d" % seed_value)
	check(openings.size() == 2, "one-switch replay covers both openings")
