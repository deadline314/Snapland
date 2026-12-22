extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/bubble_lift_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		for side in [&"left", &"right", &"up", &"down"]: button(game, side, false)
		if game.target >= 0 or game.clock - game.given_at < 0.35: return
		var best := -INF
		var pick := -1
		for index in 3:
			if game.lifts[index].act != "wait": continue
			var room: int = game.left(index) - game.weight
			if room < 0: continue
			var worth := 100.0 if room == 0 else (40.0 if room == game.following else (12.0 - absf(room - 3.5) if room <= 6 else 5.0))
			if worth > best:
				best = worth
				pick = index
		if pick < 0:
			if game.tips > 0: button(game, &"down", true)
			return
		button(game, [&"left", &"up", &"right"][pick], true)

	## Puts everything in the same lift.
	func miss(game) -> void:
		button(game, &"up", not pressed.has(&"up") and game.target < 0 and game.lifts[1].act == "wait" and game.left(1) != game.weight)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: exact load lifts, plunge, tipping, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	game.lifts[0].limit = 10
	game.weight = 4
	game._press(&"left")
	for frame in 30: game.step(0.01)
	game.weight = 6
	game._press(&"left")
	for frame in 30: game.step(0.01)
	check(game.lifts[0].act == "leave" and game.streak == 1 and game.score == Driver.FULL_PAY + 24, "exactly full leaves (%d)" % game.score)
	game.lifts[1].load = [6, 3]
	game.weight = 6
	game._press(&"up")
	for frame in 30: game.step(0.01)
	check(game.cut() and game.lifts[1].act == "fall" and game.streak == 0, "over the limit falls")
	while game.cut(): game.step(0.01)
	for time in 4:
		game._press(&"down")
		for frame in 30: game.step(0.01)
	check(game.tips == 0, "the acid takes three")
