extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/cart_call_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.ready_to_throw() and game.phase > 0.35:
			tap(game, &"right" if game.slot else &"left")


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.54
		return game.next != -1 and game.ready_to_throw() and game.phase > 0.3


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var revised := false
	var pairs := false
	for frame in 1520:
		pilot.play(game)
		game.step(0.02)
		revised = revised or game.correction >= 0
		pairs = pairs or game.next >= 0
		check(game.carts[0] != game.carts[1], "two different carts")
	check(revised and pairs and game.errors == 0, "react to the spoken correction and the next order")
	for i in 275:
		game.step(0.02)
		if game.recovering > 0:
			break
	check(game.errors == 3 and game.misses == 1, "three consecutive wrong carts spill the case")
	exercise(Game, Pilot, "PASS: cart call controls, variants, miss, medals and replay")
