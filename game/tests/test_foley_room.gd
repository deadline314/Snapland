extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/foley_room_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.recovering <= 0 and game.after <= 0 and absf(game.remaining) < 0.06:
			for prop in game.cues:
				tap(game, game.KEYS_BY_PROP[prop])


	func miss(game) -> void:
		if game.recovering <= 0 and game.remaining < 0.12:
			tap(game, game.KEYS_BY_PROP[(game.cues[0] + 1) % 3])


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.48
		return game.cues.size() == 2 and game.remaining < 0.075 and game.after == 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	game.consume_notes()
	var pilot := Pilot.new()
	pilot.tap(game, game.KEYS_BY_PROP[game.cues[0]])
	check(game.misses == 1 and game.consume_notes().has(game.Foley.QUACK), "early sound gets a duck")
	game.step(0.46)
	check(game.consume_notes().has(game.Foley.LAUGH), "audience follows the quack")
	var pairs := 0
	for i in 2100:
		if game.cues.size() == 2 and game.after <= 0 and absf(game.remaining) < 0.06:
			var score: int = game.score
			pilot.tap(game, game.KEYS_BY_PROP[game.cues[0]])
			check(score == game.score, "one sound cannot complete a pair")
			pairs += 1
		pilot.play(game)
		game.step(0.02)
	check(pairs > 2 and game.misses == 1, "matching both sounds scores the later double cues")
	exercise(Game, Pilot, "PASS: foley room controls, variants, miss, medals and replay")
