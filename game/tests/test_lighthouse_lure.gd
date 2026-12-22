extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/lighthouse_lure_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	const STEP := 40.0
	var path: Array[Vector2] = []
	var planned := -9.0

	## Finds a way over open water for the boat nearest home and keeps the lamp
	## a little ahead of it on that way.
	func play(game) -> void:
		var leader = null
		for hull in game.hulls:
			if hull.gone or hull.kind != "boat": continue
			if leader == null or hull.at.x < leader.at.x: leader = hull
		if leader == null:
			_go(game, Vector2(900, 380))
			return
		if game.clock - planned > 0.35:
			planned = game.clock
			path = _way(game, leader.at, Vector2(180, 550))
		var goal := Vector2(180, 550)
		for spot in path:
			if spot.distance_to(leader.at) > 72.0:
				goal = spot
				break
		_go(game, goal)

	func miss(game) -> void:
		for hull in game.hulls:
			if hull.gone: continue
			var best = null
			for rock in game.rocks:
				if best == null or rock.at.distance_to(hull.at) < best.at.distance_to(hull.at): best = rock
			_go(game, best.at)
			return

	func _go(game, goal: Vector2) -> void:
		var gap: Vector2 = goal - game.lamp
		steer(game, gap.x, 8.0)
		button(game, &"up", gap.y < -8.0)
		button(game, &"down", gap.y > 8.0)

	func _way(game, from: Vector2, to: Vector2) -> Array[Vector2]:
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(0, 3, 33, 13)
		grid.cell_size = Vector2(STEP, STEP)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		for x in range(0, 33):
			for y in range(3, 16):
				for rock in game.rocks:
					var gap: float = Vector2(x, y).distance_to(rock.at / STEP) * STEP - rock.size
					if gap < 34.0: grid.set_point_solid(Vector2i(x, y))
					elif gap < 80.0: grid.set_point_weight_scale(Vector2i(x, y), 3.0)
		var start := Vector2i((from / STEP).round()).clamp(Vector2i(0, 3), Vector2i(32, 15))
		grid.set_point_solid(start, false)
		var out: Array[Vector2] = []
		for point in grid.get_point_path(start, Vector2i((to / STEP).round())): out.append(point)
		return out


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: lighthouse lure")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 3
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game.hulls.clear()
	game.rocks.clear()
	game.hulls.append({"kind": "boat", "at": Vector2(700, 400), "aim": Vector2.RIGHT, "sunk_at": -99.0, "gone": false})
	game.lamp = Vector2(500, 400)
	for tick in 60: game.step(0.02)
	check(game.hulls[0].at.x < 690.0, "a boat turns towards the lamp")
	game.rocks.append({"at": game.hulls[0].at + Vector2(-20, 0), "size": 40.0, "turn": 0.0})
	game.step(0.02)
	check(game.sunk == 1 and game.mistakes == 1, "and trusts it onto a rock")
	game.hulls.append({"kind": "cutter", "at": game.rocks[0].at + Vector2(20, 0), "aim": Vector2.LEFT, "sunk_at": -99.0, "gone": false})
	var before: int = game.score
	game.step(0.02)
	check(game.score - before == game.CUTTER_PAY, "a patrol boat on the reef pays")
