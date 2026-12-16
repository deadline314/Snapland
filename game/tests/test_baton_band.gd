extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/baton_band_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.notes[0].wait <= 0.01 and game.recovering <= 0:
			tap(game)


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering < 0.48 and game.recovering > 0
		return game.members() == 10 and game.notes[0].wait < 0.04 and game.heat() > 0.55


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var voices := {}
	var pair := false
	for frame in 1580:
		pilot.play(game)
		game.step(0.02)
		pair = pair or game.notes[1].wait - game.notes[0].wait < 0.3
		var hits := game.consume_notes()
		check(hits.size() <= 4, "no more than four concurrent parts")
		for cue: int in hits:
			if Game.Pit.accepts(cue):
				voices[int((cue - Game.Pit.BASE) / 16.0)] = true
	check(voices.size() == 10 and game.members() == 10 and pair, "all instruments and fast pairs enter through play")
	if absf(game.notes[0].wait) <= game.tolerance():
		pilot.tap(game)
	pilot.tap(game)
	check(game.misses == 1, "off-beat input breaks the phrase")
	exercise(Game, Pilot, "PASS: baton band controls, variants, miss, medals and replay")
