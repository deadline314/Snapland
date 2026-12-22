extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/lantern_crossing_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Lets go when the flight it can picture ends within reach of another hook.
	func play(game) -> void:
		if game.stunned > 0.0:
			button(game, &"action", false)
			return
		if game.perched:
			button(game, &"action", not pressed.has(&"action"))
			return
		if game.grabbed < 0:
			button(game, &"action", game.clock - game.fly_at > 0.05)
			return
		var rust: float = game.hooks[game.grabbed].held / game.window(float(game.variant.hold))
		button(game, &"action", not (game.speed.x > 120.0 and _lands(game, rust)))

	func _lands(game, rust: float) -> bool:
		for index in range(game.grabbed + 1, game.hooks.size()):
			if not game.alive(game.hooks[index]): continue
			if game.hooks[index].x - game.spot.x > 900.0: break
			for part in range(4, 60):
				var t := part * 0.025
				var spot: Vector2 = game.spot + game.speed * t + Vector2(0, game.FALL * t * t * 0.5)
				if spot.y > 560.0: break
				var place: Vector2 = game.hook_spot(index, t)
				if place.y < spot.y - 24.0 and spot.distance_to(place) < game.reach() * (0.84 if rust < 0.6 else 0.97): return true
		return false

	func miss(game) -> void:
		button(game, &"action", game.perched and not pressed.has(&"action"))


func _rules() -> void:
	var game := _opened()
	game.touched = true
	check(game.perched and game.grabbed < 0, "the round opens on the roof, not on a hook")
	game.perched = false
	game.spot = game.hook_spot(0) + Vector2(-40, 120)
	game._grab()
	check(game.grabbed == 0 and game.score == game.PAY and game.hooks[0].lit, "the first hook lights and pays")
	game._let_go()
	game.spot = game.hook_spot(2) + Vector2(-30, 110)
	game._grab()
	check(game.score == game.PAY * 2 + game.SKIP, "flying past a hook pays extra")
	var before: int = game.score
	game.last = -1
	game.grabbed = -1
	game.spot = game.hook_spot(0) + Vector2(0, 120)
	game._grab()
	check(game.score == before, "a lit hook never pays twice")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: lantern crossing")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
