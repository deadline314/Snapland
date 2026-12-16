extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/hide_flats_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.recovering > 0:
			return
		for index in 3:
			var panel: Dictionary = game.windows[index]
			if panel.kind >= 0 and panel.kind != game.CAT and panel.age > 0.36:
				tap(game, game.KEYS_BY_FLAT[index])


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0.0 and game.recovering < 1.06
		var cat := false
		var worker := false
		for panel in game.windows:
			cat = cat or (panel.kind == 2 and panel.age > 0.29)
			worker = worker or (panel.kind in [0,1] and panel.age > 0.29)
		return cat and worker


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var saw_cat := false
	for i in 640:
		pilot.play(game)
		game.step(0.02)
		for index in 3:
			if game.windows[index].kind == game.CAT:
				pilot.tap(game, game.KEYS_BY_FLAT[index])
				check(game.windows[index].kind == game.CAT and game.leaks == 1, "a cat cannot be pushed through the set")
				saw_cat = true
				break
		if saw_cat:
			break
	check(saw_cat and game.score > 0, "cat joins a real take")
	exercise(Game, Pilot, "PASS: hide flats controls, variants, miss, medals and replay")
