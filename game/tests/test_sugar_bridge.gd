extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/sugar_bridge_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Picture the flight if he let go right now, and what it would bring.
	func worth(game) -> float:
		var at: Vector2 = game.at
		var speed: Vector2 = game.speed
		var gain := 0.0
		var met := {}
		for bit in 45:
			speed.y += Driver.GRAVITY * 0.02
			at += speed * 0.02
			if at.y > game.syrup() - 60.0: return -100.0
			for index in range(maxi(0, game.balls.size() - 24), game.balls.size()):
				if game.balls[index].taken or met.has(index) or at.distance_to(game.balls[index].at) > 40.0: continue
				met[index] = true
				gain += 12.0 if game.armful < Driver.ARMS else 0.0
			for hopper in game.hoppers:
				if not hopper.used and not met.has(hopper) and absf(at.x - hopper.at.x) < 30.0 and absf(at.y - hopper.at.y) < 100.0:
					met[hopper] = true
					gain += 14.0 * game.armful
			# The next hook has to be in reach while he is still above it all.
			if speed.y > -40.0:
				for index in range(game.last_hook + 1, game.hooks.size()):
					var way: Vector2 = game.hooks[index].at - at
					if game.hooks[index].broke_at < 0.0 and way.y < -60.0 and way.length() < Driver.REACH - 25.0 and way.x > -30.0: return gain + at.x * 0.02 - game.at.x * 0.02
		return -100.0

	func play(game) -> void:
		if game.idle_hang:
			button(game, &"action", game.speed.x > 0.0 or pressed.has(&"action"))
		elif game.tied >= 0:
			var patience: float = 16.0 - 12.0 * (game.clock - game.tied_at)
			button(game, &"action", worth(game) < patience)
		else:
			button(game, &"action", game.speed.y > -40.0 and game.aim() > game.last_hook)

	func miss(game) -> void:
		button(game, &"action", game.idle_hang and not pressed.has(&"action"))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: sugar rope swing, armful, hopper pay, dunk, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	for frame in 300: game.step(0.01)
	check(game.score == 0 and not game.cut(), "he hangs safely until the first press")
	check(Driver.pay(6) > 2 * Driver.pay(3), "a full armful is worth more than two small ones")
	game.armful = 4
	game.tied = -1
	game.idle_hang = false
	game.at.y = game.syrup() + 5.0
	game.speed = Vector2.ZERO
	game.step(0.01)
	check(game.armful == 0 and game.cut() and game.mistakes == 1, "falling in costs the armful")
	while game.cut(): game.step(0.01)
	game.step(0.01)
	check(game.tied >= 0 and game.idle_hang, "and he comes back on a hook")
