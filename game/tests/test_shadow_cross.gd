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
