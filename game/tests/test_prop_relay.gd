extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/prop_relay_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		var index: int = game.closest()
		if game.recovering <= 0 and game.flying == 0 and game.sequence[index] == game.wanted and absf(game.position_of(index) - game.HAND) <= 35:
			tap(game)


	func miss(game) -> void:
		if game.recovering <= 0 and game.sequence[game.closest()] != game.wanted:
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.32
		var i: int = game.closest()
		return game.play_time > 0.5 and game.flying == 0 and game.sequence[i] == game.wanted and absf(game.position_of(i) - game.HAND) < game.margin()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var slowed := false
	for i in 1000:
		if game._change <= 0:
			pilot.play(game)
		game.step(0.02)
		slowed = slowed or game.revised_at > 0
	check(slowed and game.score > 0, "actors can change their order in a live take")
	exercise(Game, Pilot, "PASS: prop relay controls, variants, miss, medals and replay")
