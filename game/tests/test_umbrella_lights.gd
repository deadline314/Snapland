extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/umbrella_lights_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	const STEP := 0.2
	const DEPTH := 7
	var _way := Vector2.ZERO
	var _until := -1.0

	func play(game) -> void:
		if game.stunned > 0.0:
			_move(game, Vector2.ZERO)
			return
		if game.clock > _until or game.clock < _until - 1.0:
			_way = _choose(game)
			_until = game.clock + STEP - 0.01
		_move(game, _way)

	func _move(game, to: Vector2) -> void:
		button(game, &"left", to.x < -0.1)
		button(game, &"right", to.x > 0.1)
		button(game, &"up", to.y < -0.1)
		button(game, &"down", to.y > 0.1)

	## A beam of the likeliest futures, a second and a half deep.
	func _choose(game) -> Vector2:
		var goal: float = game.RIGHT_KERB + 20.0 if game.goal_right else game.LEFT_KERB - 20.0
		var front: Array = [[0.0, game.player, game.exposure, Vector2.ZERO]]
		for depth in range(1, DEPTH + 1):
			var grown: Array = []
			var seen := {}
			for node: Array in front:
				for x in [-1, 0, 1]:
					for y in [-1, 0, 1]:
						var way := Vector2(x, y).normalized()
						var spot: Vector2 = (node[1] + way * game.WALK * STEP).clamp(Vector2(60, game.TOP + 14), Vector2(1220, game.BOTTOM - 8))
						var key := Vector2i((spot / 16.0).round())
						var bare: float = node[2]
						for half in [0.5, 1.0]:
							var mid: Vector2 = node[1].lerp(spot, half)
							var dry: bool = game.safe(mid) or game.cover(mid, STEP * (depth - 1 + half)) >= 0
							bare = clampf(bare + (-0.2 if dry else STEP * 0.5 / game.window(game.NOTICE)), 0.0, 9.0)
						var price: float = absf(goal - spot.x) + bare * bare * 420.0 + (4000.0 if bare > 0.86 else 0.0)
						if game.reel.is_finite() and spot.distance_to(game.reel) < 30.0: price -= 60.0
						if seen.has(key) and seen[key] <= price: continue
						seen[key] = price
						grown.append([price, spot, bare, way if depth == 1 else node[3]])
			grown.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			front = grown.slice(0, 9)
		return front[0][3]

	func miss(game) -> void:
		_move(game, Vector2(1 if game.player.x < 420.0 else 0, 0))


func _rules() -> void:
	var game := _opened()
	game.touched = true
	var host: Dictionary = game.walkers[0]
	host.y = 400.0
	check(game.cover(Vector2(host.x, 420.0)) >= 0, "an open umbrella covers him")
	game._shut(host)
	check(game.cover(Vector2(host.x, 420.0)) != 0, "a closed one does not")
	check(game.safe(Vector2(100, 400)) and not game.safe(Vector2(640, 400)), "only the pavements are safe without one")
	game.player = Vector2(game.RIGHT_KERB + 4.0, 400)
	game.step(0.01)
	check(game.crossings == 1 and not game.goal_right and game.score >= game.CROSS, "reaching the far pavement pays and turns him round")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: umbrella lights")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
