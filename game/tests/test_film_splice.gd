extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/film_splice_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		if game.recovering <= 0:
			for cut in game.splices:
				if cut.kind == "tear" and absf(cut.x - game.HEAD) < 12:
					tap(game)
					return


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 1.31
		for cut in game.splices:
			if cut.kind == "tear" and cut.x > game.HEAD and cut.x < game.HEAD + 54:
				return true
		return false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var frames := {}
	for step in 8:
		var texture := Game.View.Hero.walk(step, "shocked")
		check(texture == Game.View.Hero.walk(step + 8, "shocked"), "walk atlas is bounded")
		frames[hash(texture.get_image().get_data())] = true
	check(frames.size() >= 6, "rewind changes feet and opposite arms")
	frames.clear()
	var guest := Game.View.Visitor.new()
	var period := Game.View.Visitor.STRIDE * 3.1
	for step in Game.View.Visitor.Steps.KEYS:
		var offset := (step + 0.5) * period / Game.View.Visitor.Steps.KEYS
		var cel := guest.walk(offset, 3.1, false)
		check(cel == guest.walk(offset - period, 3.1, false), "reverse travel finds the same exposure")
		check(cel != guest.walk(0, 3.1, true, "shocked"), "still reaction never collides with last walking exposure")
		frames[hash(cel.get_image().get_data())] = true
	check(frames.size() == Game.View.Visitor.Steps.KEYS, "all sixteen island exposures reach the film")
	check(guest.walk(19, 3.1, true) == guest.walk(-140, 3.1, true), "reduced motion keeps a fixed pose")
	var game := Game.new()
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	var checked := false
	for i in 1950:
		for cut in game.splices:
			if cut.kind == "scratch" and absf(cut.x - game.HEAD) < 8 and not checked:
				var score: int = game.score
				pilot.tap(game)
				check(game.score == score and game.damage == 1, "a scratch is never a tear")
				checked = true
		pilot.play(game)
		game.step(0.02)
	check(checked and game.splices.size() < 11, "later film includes decoys and spent frames leave the queue")
	exercise(Game, Pilot, "PASS: film splice controls, variants, miss, medals and replay")
