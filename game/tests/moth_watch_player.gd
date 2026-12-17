extends "res://game/tests/arcade_controls.gd"
## Match the moon and wait for folded wings. A sustained shutter must
## produce a single photo regardless of how many input sources are held.
func _aim(game) -> void:
	if game.target != game.cursor: tap(game, &"left" if game.cursor > game.target else &"right")


func play(game) -> void:
	if game.section != "hold": button(game, &"action", false)
	if game.section in ["invite", "switch"] and game.since >= 0.32:
		if game.target != game.cursor: _aim(game)
		elif game.section == "invite" and game.since >= 0.66: tap(game)
	elif game.section == "rest" and game.since >= 0.32:
		button(game, &"action", true)


func miss(game) -> void:
	if game.section == "invite" and game.since >= 0.25: tap(game)


func frame(game) -> String:
	if not game.ending.is_empty(): return ""
	if game.since < 0.3: return ""
	return str(game.section)


func boundaries(game, check: Callable) -> void:
	game.step(2.5)
	_aim(game)
	tap(game)
	game.step(0.72)
	tap(game)
	check.call(game.section == "sneeze" and game.score == 0, "bright light scares the airborne queen")
	game.step(1.1)
	button(game, &"action", true)
	game.step(1.61)
	check.call(game.section == "rest" and game.score == 0, "an unbroken press never takes a photo")
	button(game, &"action", false)
	tap(game)
	check.call(game.mistakes == 2 and game.score == 0, "exposure cut short")
	game.step(1.1)
	tap(game)
	game.step(1.65)
	button(game, &"action", true)
	game.step(0.3)
	game.clear_input()
	button(game, &"action", false)
	check.call(game.section == "rest" and game.mistakes == 2, "pause cancels exposure safely")
	button(game, &"action", true)
	game.step(2.4)
	check.call(game.taken == 1 and game.section == "invite", "one negative per hold")
