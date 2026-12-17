extends "res://game/tests/arcade_controls.gd"
## Keep the shutter down while looking, lift it to lock, tap again to save.
func _aim(game) -> void:
	if game.cursor != game.target: tap(game, &"left" if game.cursor > game.target else &"right")


func play(game) -> void:
	match game.section:
		"dark":
			if game.since > 0.45: button(game, &"action", true)
		"peek", "drift":
			if game.since > 0.28: _aim(game)
		"focus":
			if game.cursor != game.target: _aim(game)
			elif game.since > 0.45: button(game, &"action", false)
		"still":
			if game.since > 0.31: tap(game)
		_: button(game, &"action", false)


func miss(game) -> void:
	if game.section == "dark" and game.since > 0.23: tap(game)


func frame(game) -> String:
	if not game.ending.is_empty() or game.since < 0.24: return ""
	if game.taken == 3 and game.section == "focus": return "pillow"
	if game.section == "drift" and game.since < 0.38: return ""
	return str(game.section)


func boundaries(game, check: Callable) -> void:
	game.step(2.5)
	button(game, &"action", true)
	game.step(0.66)
	button(game, &"action", false)
	check.call(game.section == "oops" and not game.score, "wrong window")
	game.step(1.2)
	button(game, &"action", true)
	game.step(0.61)
	_aim(game)
	game.clear_input()
	button(game, &"action", false)
	check.call(game.section == "dark" and game.mistakes == 1, "pause is not a flash")
	button(game, &"action", true)
	game.step(0.2)
	button(game, &"action", false)
	check.call(game.mistakes == 2 and not game.score, "too early")
	game.step(1.2)
	button(game, &"action", true)
	game.step(0.8)
	button(game, &"action", false)
	check.call(game.section == "still" and game.taken == 0, "flash alone is not a photo")
	game.step(1.72)
	check.call(game.mistakes == 3 and not game.score, "the still expires")
