extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/sugar_draw_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	var hub := Vector2.ZERO
	var wide := 160.0
	var spin := 1.0

	## A circle that starts where he stands and has the most robots in it.
	func pick(game) -> void:
		var best := -INF
		for step in 24:
			for size_now in [120.0, 165.0]:
				var middle: Vector2 = game.at + Vector2.from_angle(step * TAU / 24.0) * size_now
				if not game.FLOOR.grow(-size_now - 2.0).has_point(middle): continue
				var worth: float = -size_now / 160.0
				for robot in game.robots:
					var soon: Vector2 = Vector2(robot.at) + Vector2(robot.way) * float(robot.speed) * 0.7
					if soon.distance_to(middle) < size_now - 12.0: worth += 1.0 + game.BONUS[robot.kind] / 90.0
				if worth > best:
					best = worth
					hub = middle
					wide = size_now
		if best == -INF: hub = game.FLOOR.get_center()
		spin = 1.0 if int(game.clock * 7.0) % 2 == 0 else -1.0

	func play(game) -> void:
		if game.thread.size() < 2: pick(game)
		var out: Vector2 = game.at - hub
		var goal := hub + Vector2.from_angle(out.angle() + 0.42 * spin) * wide
		var pull: Vector2 = (goal - game.at).normalized()
		for robot in game.robots:
			var way: Vector2 = game.at - Vector2(robot.at)
			if way.length() < 60.0: pull += way.normalized() * (60.0 - way.length()) / 14.0
		steer(game, pull.x, 0.38)
		steer(game, pull.y, 0.38, &"up", &"down")

	## Runs straight into the nearest one.
	func miss(game) -> void:
		var goal: Vector2 = game.at + Vector2.RIGHT
		var best := INF
		for robot in game.robots:
			if Vector2(robot.at).distance_to(game.at) < best:
				best = Vector2(robot.at).distance_to(game.at)
				goal = robot.at
		steer(game, (goal - game.at).x, 4.0)
		steer(game, (goal - game.at).y, 4.0, &"up", &"down")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: sugar lasso loops, saws, wound up, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	check(Driver.pay(4) > 3 * Driver.pay(2) / 2 and Driver.pay(4) > 4 * Driver.pay(1), "four in one loop beat four loops")
	var ring := PackedVector2Array([Vector2(500, 300), Vector2(700, 300), Vector2(700, 500), Vector2(500, 500)])
	game.robots.assign([
		{"at": Vector2(600, 400), "way": Vector2.RIGHT, "speed": 0.0, "kind": "sweeper", "turn_at": 99.0},
		{"at": Vector2(900, 400), "way": Vector2.RIGHT, "speed": 0.0, "kind": "sweeper", "turn_at": 99.0},
	])
	game._pull(ring)
	check(game.score == Driver.pay(1) and game.robots.size() == 1, "only what is inside gets tied (%d)" % game.score)
	game.thread = PackedVector2Array()
	for step in 20: game.thread.append(Vector2(300 + step * 11, 600))
	game.robots.assign([{"at": Vector2(355, 600), "way": Vector2.RIGHT, "speed": 0.0, "kind": "saw", "turn_at": 99.0}])
	game._meet()
	check(game.thread.size() > 8 and game.thread.size() < 18 and not game.cut(), "a saw cuts the old end off")
	game.robots[0].at = game.at
	game._meet()
	check(game.cut() and game.mistakes == 1, "touching one ties him up")
