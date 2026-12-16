extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/wind_chimes_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if not game.listening and game.answer < game.phrase.size():
			tap(game, game.KEYS_BY_BELL[game.phrase[game.answer]])


	func miss(game) -> void:
		if not game.listening and game.recovering <= 0:
			tap(game, game.KEYS_BY_BELL[(game.phrase[0] + 1) % 3])


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.45
		return game.false_note and game.clock - game.struck < 0.12


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 4
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	pilot.tap(game)
	check(game.answer == 0, "premature taps are ignored")
	var seen := false
	var notes := {}
	for frame in 2200:
		pilot.play(game)
		game.step(0.02)
		for note in game.consume_notes():
			notes[note] = true
		seen = seen or game.false_note
	check(seen and game.phrase.size() == 6 and notes.size() == 4, "longer melodies include a distinct false chime")
	exercise(Game, Pilot, "PASS: wind chimes controls, variants, miss, medals and replay")
