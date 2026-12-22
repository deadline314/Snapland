extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/filling_press_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		var goal: Vector2 = game.at
		var locked := false
		for press in game.presses:
			if press.act == "lock" and game.under(press, game.at, 24.0): locked = true
		if locked:
			# Out by the nearest edge that is not under the other press.
			var best := INF
			for way in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				for far in [40.0, 90.0, 150.0, 220.0]:
					var spot: Vector2 = game.at + way * far
					if not game.FLOOR.grow(-22.0).has_point(spot): continue
					if game.presses.any(func(press) -> bool: return press.act == "lock" and game.under(press, spot, 26.0)): continue
					if far < best:
						best = far
						goal = spot
					break
		else:
			var most := -INF
			for biscuit in game.biscuits:
				var here := 0.0
				for other in game.biscuits:
					var way: Vector2 = (Vector2(other.at) - Vector2(biscuit.at)).abs()
					if way.x < game.HALF.x and way.y < game.HALF.y: here += 1.0
				here -= Vector2(biscuit.at).distance_to(game.at) / 260.0
				if game.presses.any(func(press) -> bool: return press.act == "lock" and game.under(press, biscuit.at, 26.0)): here -= 20.0
				if here > most:
					most = here
					goal = biscuit.at
			for press in game.presses:
				if press.act == "lock" and game.under(press, goal, 26.0): goal = game.at
		steer(game, (goal - game.at).x, 9.0)
		steer(game, (goal - game.at).y, 9.0, &"up", &"down")

	## Walks about where nothing lies and stands still when it locks.
	func miss(game) -> void:
		var locked: bool = game.presses.any(func(press) -> bool: return press.act == "lock")
		button(game, &"left", not locked)
		game.biscuits.clear()
		game.robots.clear()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: bait the press stamps, flattening, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	check(Driver.pay(6) > 3 * Driver.pay(2), "six under one stamp beat three stamps of two")
	game.presses.assign([{"at": Vector2(640, 400), "act": "lock", "since": -99.0, "count": 0}])
	game.biscuits.assign([{"at": Vector2(600, 380), "fall_at": -9.0, "kind": 0}, {"at": Vector2(690, 420), "fall_at": -9.0, "kind": 0}, {"at": Vector2(900, 400), "fall_at": -9.0, "kind": 0}])
	game.next_biscuit = 99.0
	# Paid only to someone who has walked; the arcade suite covers rounds left alone.
	game.walked = 1.0
	game.at = Vector2(400, 400)
	game._press(&"up")
	game._release(&"up")
	game.step(0.01)
	check(game.score == Driver.pay(2) and game.biscuits.size() == 1, "only what lies in the square is stamped (%d)" % game.score)
	game.presses.assign([{"at": game.at, "act": "lock", "since": -99.0, "count": 0}])
	game.step(0.01)
	check(game.cut() and game.mistakes == 1, "and so is he")
