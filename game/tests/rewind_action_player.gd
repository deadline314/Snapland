extends "res://game/tests/arcade_controls.gd"
## Learn from the projected frames only. The next ordinary answer must not
## be available anywhere on the view after the slate closes.
var memory := {}


func play(game) -> void:
	var shot: Dictionary = game.snapshot()
	if shot.section == "rewind":
		memory[shot.cue_number] = shot.show_at
	if shot.section != "shoot" or shot.since < 0.16: return
	var goal: int = memory.get(shot.cue_number, -1)
	if goal < 0: return
	if goal != shot.cursor: tap(game, &"left" if goal < shot.cursor else &"right")
	elif shot.since > 0.42: tap(game)


func miss(game) -> void:
	if game.section == "rewind" and game.since > 0.39: tap(game)


func frame(game) -> String:
	if not game.ending.is_empty() or game.since < 0.32: return ""
	if game.section == "slate" and game.since > 0.5: return "clap"
	if game.section == "rewind" and game.act == 3 and game.since > 0.48: return "third-%d" % game.head
	return game.section


func boundaries(game, check: Callable) -> void:
	game.step(2.5)
	tap(game)
	check.call(game.mistakes == 1 and game.taken == 0, "shutter before slate")
	game.step(1.2)
	var first: int = game.snapshot().show_at
	game.step(2.1)
	var shot: Dictionary = game.snapshot()
	check.call(first != 1 and shot.show_at == -1 and shot.guide == -1 and shot.section == "shoot", "ordinary finder hides target")
	tap(game)
	check.call(game.section == "pie" and game.score == 0, "incorrect frame")
	game.step(1.15)
	check.call(game.snapshot().show_at == first, "retry shows the same mark")
	for i in 440:
		play(game)
		game.step(0.04)
		if game.section == "shoot" and game.taken == 2: break
	check.call(game.taken == 2 and game.developed == 1, "first two shots developed")
	var before: int = game.score
	game.step(3.3)
	check.call(game.section == "pie" and game.score == before, "missing one window keeps earlier film")
	game.step(1.23)
	check.call(game.section == "rewind" and game.snapshot().cue_number == 2, "review unfinished film")
	game.step(1.21)
	check.call(game.section == "slate", "no repeat of finished frames")
	game.clear_input()
	check.call(game.taken == 2, "pausing never fires the shutter")
