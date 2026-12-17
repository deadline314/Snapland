extends "res://game/tests/arcade_controls.gd"
## Read only the clock and silhouette. No writes to the encounter.
func play(game) -> void:
	if game.section == "lift" and game.since >= game.length * 0.49: tap(game)
	button(game, &"up" if pad else &"right", game.section == "frozen" and not game.warning)


func miss(game) -> void:
	if game.section == "count" and game.since >= 0.2: tap(game)


func frame(game) -> String:
	if not game.ending.is_empty(): return ""
	var moment: float = game.since / game.length
	if moment < 0.31: return ""
	if game.section == "count": return "count"
	if game.section == "feint": return "feint"
	return str(game.section)


func boundaries(game, check: Callable) -> void:
	game.step(2.5)
	button(game, &"right", true)
	game.step(0.17)
	check.call(game.section == "tumble" and game.stride == 0 and game.mistakes == 1, "a running start trips")
	button(game, &"right", false)
	game.step(0.91)
	for tick in 200:
		if game.section == "lift": break
		game.step(0.02)
	tap(game)
	check.call(game.section == "frozen", "a shutter on three stops the parade")
	button(game, &"right", true)
	game.step(1.53)
	check.call(game.stride > 2 and game.warning, "release warning before the stomp")
	game.step(0.65)
	check.call(game.section == "tumble", "running through the brake trips")
	game.step(1.0)
	check.call(game.stride < game.best and game.best == 2, "fallen back, but the same stars cannot be farmed")
	game.clear_input()
	check.call(not game._forward(), "pause releases the walk")
