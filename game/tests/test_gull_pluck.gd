extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/gull_pluck_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Plucks the calmest birds, dresses up as soon as one near stirs, and goes
	## home at five feathers.
	func play(game) -> void:
		var danger := false
		for bird in game.gulls:
			if absf(bird.x - game.thief) < game.SEEN + 30.0 and (bird.state == "look" or (bird.state == "stir" and game.clock - bird.at > 0.2)): danger = true
		var left: float = game.round_seconds - game.play_time
		var full: bool = game.bagged >= 6 or (game.bagged >= 3 and left < 9.0)
		var best = null
		var near := 1e9
		for bird in game.gulls:
			if bird.state != "sleep" and bird.state != "stir": continue
			var cost: float = absf(bird.x - game.thief) / 270.0 + bird.wake * 2.2 - (0.8 if bird.king else 0.0)
			if cost < near:
				near = cost
				best = bird
		var pluck: bool = not danger and not full and best != null and absf(best.x - game.thief) < game.REACH - 6.0
		if game.pulling >= 0 and not danger and not full: pluck = true
		button(game, &"up", danger and not game.down())
		button(game, &"down", pluck)
		var goal: float = game.CRATE if full or best == null else best.x
		steer(game, 0.0 if danger or pluck else goal - game.thief, 8.0)

	func miss(game) -> void:
		button(game, &"up", false)
		button(game, &"down", game.thief > 280.0)
		steer(game, 300.0 - game.thief, 8.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: gull pluck")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 2
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	for bird in game.gulls: bird.wake = -99.0
	game.thief = game.gulls[0].x
	game._held["test"] = &"down"
	for tick in 60: game.step(0.02)
	check(game.bagged == 1 and game.score == 0, "a feather in the pocket pays nothing")
	game.bagged = 3
	game._sell()
	check(game.score > 3 * game.PAY and game.bagged == 0, "three sell with a premium")
	game._held["test"] = &"up"
	game.step(0.2)
	game.gulls[0].state = "look"
	game.gulls[0].at = game.clock
	for tick in 90: game.step(0.02)
	check(game.mistakes == 0 and game.fish_at > 0.0, "a convinced gull shares its fish")
	game._held.clear()
	game.disguised = 0.0
	game.bagged = 2
	game.gulls[0].state = "look"
	game.gulls[0].at = game.clock
	for tick in 8: game.step(0.02)
	check(game.down() and game.bagged == 0, "an unconvinced one calls the others")
