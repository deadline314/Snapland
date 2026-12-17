extends "res://game/tests/arcade_controls.gd"


func play(game) -> void:
	if game.section != "fly" or game.since < 0.5: return
	if absf(game.lane - game.helm) > 0.08: return
	if game.open and game.height >= 0.89:
		tap(game)
	elif not game.open:
		var goal: int = game.target if game.height >= 0.66 else game.wind
		if goal != game.helm: tap(game, &"right" if goal > game.helm else &"left")


func miss(game) -> void:
	if game.section == "fly" and game.since > 0.37: tap(game)


func frame(game) -> String:
	if not game.ending.is_empty(): return ""
	if game.section != "fly": return str(game.section) if game.since > 0.18 else ""
	if game.open and game.taken == 1: return "camera"
	if game.taken == 4 and absf(game.lane - 1) < 0.16 and game.height > 0.64: return "flight"
	if game.taken == 3 and game.clear and game.helm == game.wind: return "flags"
	if game.taken == 2 and game.since > 0.32: return "wind"
	return ""


func boundaries(game, check: Callable) -> void:
	game.step(2.5)
	var way := &"left" if game.wind == 0 else &"right"
	button(game, way, true)
	game.clear_input()
	button(game, way, false)
	game.step(0.4)
	tap(game)
	check.call(game.mistakes == 1 and not game.score and game.section == "oops", "right lane below the lens")
	game.step(1.1)
	game.step(1.7)
	check.call(game.open and game.lane == game.target and game.taken == 0, "wind alone cannot take a photo")
	tap(game)
	tap(game)
	check.call(game.taken == 1 and game.score > 0 and game.mistakes == 1, "one print per flyby")
	game.step(1.2)
	var second := &"right" if game.wind == 2 else &"left"
	button(game, second, true)
	game.clear_input()
	button(game, second, false)
	game.step(1.2)
	check.call(game.helm == 1 and game.height < 0.01, "pause cancels auto repeat, cannot rise in still air")
	tap(game, second)
	game.step(1.49)
	tap(game)
	game.step(1.02)
	check.call(game.taken == 2 and game.target != game.wind, "next whale needs lateral motion")
	tap(game, way)
	game.step(1.23)
	var height: float = game.height
	tap(game, way)
	game.step(0.23)
	check.call(absf(game.lane - game.wind) > 0.25 and game.height > height and game.lift > 0.0,
		"boat keeps rising after leaving a gust")
	game.step(2.4)
	check.call(game.height == 0 and not game.open and game.taken == 2, "gliding past is recoverable and scores nothing")
