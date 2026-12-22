extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/soup_tray_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Eases off instead of stopping dead, and waits short of a falling stool.
	func play(game) -> void:
		if game.stunned > 0.0:
			steer(game, 0.0)
			button(game, &"down", false)
			return
		var way := 1.0 if game.goal_right else -1.0
		var duck := false
		for flier in game.fliers:
			var away: float = (game.at - flier.x) * flier.way
			if away > -30.0 and away < game.FLY_PACE * 0.17 + absf(game.speed) * 0.2: duck = true
		button(game, &"down", duck)
		var go := 1.0
		for thing in game.falling:
			var left: float = game.fall_seconds() - (game.clock - thing.born)
			var ahead: float = (thing.x - game.at) * way
			if left < 0.0: continue
			var there: float = maxf(absf(game.speed), 190.0) * left
			# Past it in time, or stop before it.
			if ahead > -64.0 and ahead < there + 64.0 and ahead + 66.0 > there: go = 0.0 if ahead > 52.0 else (1.0 if ahead < 14.0 else -1.0)
		var finish: float = absf((game.RIGHT if game.goal_right else game.LEFT) - game.at)
		var lean: float = game.lean * way
		if go > 0.0 and lean < -0.44 and finish > 10.0: go = 0.0 if absf(game.speed) > 90.0 else go
		steer(game, go * way, 0.5)

	func miss(game) -> void:
		button(game, &"right", fmod(game.clock, 0.7) < 0.35)
		button(game, &"left", fmod(game.clock, 0.7) >= 0.35)


func _rules() -> void:
	var game := _opened()
	game.touched = true
	game.at = 600.0
	game.falling.append({"x": 600.0, "born": game.clock - 5.0, "kind": 0})
	game._strike()
	check(game.bowls[2] == 0.0 and game.bowls[0] == 1.0 and game.mistakes == 1, "a stool costs one bowl")
	game._hurt = 0.0
	game.ducking = true
	game.fliers.append({"x": 600.0, "way": 1.0, "born": game.clock, "past": false})
	game._strike()
	check(game.bowls[1] == 1.0, "a crouching waiter is not hit by a flying man")
	var calm: float = game.lean
	for index in 30: game._slosh(560.0, 1.0 / 60.0)
	check(absf(game.lean) > absf(calm) + 0.1, "speeding up moves the soup")
	game.bowls = [1.0, 1.0, 1.0]
	game.at = game.RIGHT
	var before: int = game.score
	game._serve()
	check(game.score == before + 3 * game.BOWL_PAY + game.ALL_PAY and not game.goal_right, "three full bowls pay in full and the next order goes back")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: soup tray")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
