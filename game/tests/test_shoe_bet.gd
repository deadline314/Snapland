extends "res://game/tests/job_round_test.gd"
const Driver = preload("res://game/minigames/arcade/shoe_bet_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		button(game, &"action", false)
		button(game, &"second", false)
		if game.busy() or game.clock - game.flip_at < game.FLIP + 0.12: return
		var risk := float(game.deck.count(true)) / maxf(1.0, game.deck.size())
		var face: String = game.face()
		if game.shown.is_empty() or face == "sweat" or (face != "smirk" and game.shown.size() < 4 and risk < 0.3): button(game, &"action", true)
		else: button(game, &"second", true)

	func miss(game) -> void:
		button(game, &"action", false)
		if not game.busy(): button(game, &"action", true)

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: shoe bet")


func _rules() -> void:
	for seed_value in 20:
		var game := Driver.new()
		game.round_seed = seed_value
		game.reset(false, "night")
		check(game.deck.size() == game.GUESTS + 3 and game.deck.count(true) == 3 and not game.deck[-1], "twelve photos, three inspectors, a guest on top")
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game._press(&"second")
	check(game.score == 0, "an empty table pays nothing")
	game._press(&"action")
	while game.busy(): game.step(0.02)
	check(game.pot == game.POT[1], "a guest raises the pot")
	game._press(&"second")
	check(game.score == game.POT[1] and game.pot == 0, "taking it moves the pot to the score")
	while game.busy(): game.step(0.02)
	game._press(&"action")
	while game.busy(): game.step(0.02)
	game.deck[-1] = true
	game._press(&"action")
	check(game.pot == 0 and game.lost == 1 and game.score == game.POT[1], "an inspector takes the pot, never the money already won")
