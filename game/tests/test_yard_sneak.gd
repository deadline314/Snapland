extends "res://game/tests/job_round_test.gd"
const Driver = preload("res://game/minigames/arcade/yard_sneak_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## A stride is what a player covers between two glances at the lamps.
	const CELL := 38.0
	const DEPTH := 7
	const WAYS: Array[Vector2i] = [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	var _aim := Vector2.INF
	var _until := -9.0
	var _solid := {}
	var _far := {}
	var _far_key := ""

	func play(game) -> void:
		if game.frozen():
			_stop(game)
			return
		var want := 3 if not game.drone_on else 2
		if game.round_seconds - game.play_time < 9.0: want = 1
		var goals: Array = [game.HOLE]
		if game.carried < want and not game.crates.is_empty(): goals = game.crates.duplicate()
		_travel(game, goals)

	func miss(game) -> void:
		if game.frozen(): _stop(game)
		else: _travel(game, [Vector2(640, 550)], false)

	func _stop(game) -> void:
		_aim = Vector2.INF
		for id: StringName in pressed.keys(): button(game, id, false)

	func _travel(game, goals: Array, careful := true) -> void:
		if _aim == Vector2.INF or game.clock > _until or game.clock < _until - 1.0 or game.player.distance_to(_aim) < 6.0:
			_aim = _choose(game, goals, careful)
			_until = game.clock + 0.2
		var way: Vector2 = _aim - game.player
		button(game, &"left", way.x < -5.0)
		button(game, &"right", way.x > 5.0)
		button(game, &"up", way.y < -5.0)
		button(game, &"down", way.y > 5.0)

	func _open(game, place: Vector2) -> bool:
		if not _solid.has(place): _solid[place] = game.FIELD.has_point(place) and not game.walls().any(func(wall: Rect2) -> bool: return wall.grow(game.BODY + 1.0).has_point(place))
		return _solid[place]

	func _step_open(game, node: Vector2i, way: Vector2i) -> bool:
		var place := Vector2(node) * CELL
		return _open(game, place + Vector2(way) * CELL) and _open(game, place + Vector2(way) * CELL * 0.5)

	## Strides to the nearest goal from everywhere, refreshed when the goals change.
	func _measure(game, goals: Array) -> void:
		var key := str(goals)
		if key == _far_key: return
		_far_key = key
		_far.clear()
		var queue: Array[Vector2i] = []
		for goal: Vector2 in goals:
			var base := Vector2i((goal / CELL).round())
			for x in range(-1, 2):
				for y in range(-1, 2):
					var node := base + Vector2i(x, y)
					if (Vector2(node) * CELL).distance_to(goal) < 32.0 and _open(game, Vector2(node) * CELL):
						_far[node] = 0
						queue.append(node)
		var index := 0
		while index < queue.size():
			var node := queue[index]
			index += 1
			for way in WAYS:
				if way == Vector2i.ZERO or _far.has(node + way) or not _step_open(game, node + way, -way) or not _open(game, Vector2(node + way) * CELL): continue
				_far[node + way] = _far[node] + 1
				queue.append(node + way)

	## Looks one second ahead, knowing where the lamps will point by then.
	func _choose(game, goals: Array, careful: bool) -> Vector2:
		_measure(game, goals)
		var start := Vector2i((game.player / CELL).round())
		if not _open(game, Vector2(start) * CELL):
			for way in WAYS:
				if _open(game, Vector2(start + way) * CELL): return Vector2(start + way) * CELL
		var stride: float = CELL / (game.WALK * (1.0 - 0.09 * game.carried))
		var front := {start: [0.0, start]}
		var best := 1e9
		var pick := start
		for depth in range(1, DEPTH + 1):
			var next_front := {}
			for node: Vector2i in front:
				var so_far: Array = front[node]
				if _far.get(node, 99) == 0:
					if so_far[0] - 0.5 * (DEPTH - depth) < best:
						best = so_far[0] - 0.5 * (DEPTH - depth)
						pick = so_far[1]
					continue
				for way in WAYS:
					var next := node + way
					if way != Vector2i.ZERO and not _step_open(game, node, way): continue
					var known: Variant = next_front.get(next)
					var price: float = so_far[0]
					if known != null and known[0] <= price: continue
					var place := Vector2(next) * CELL
					if careful:
						if game.seen(place, stride * depth): price += 5.0 + 30.0 * game.exposure
						if game.drone_on and place.distance_to(game.drone) < game.DRONE_SIGHT + game.DRONE_PACE * stride * depth + 10.0: price += 7.0
						if known != null and known[0] <= price: continue
					next_front[next] = [price, next if depth == 1 else so_far[1]]
			front = next_front
		for node: Vector2i in front:
			var value: float = front[node][0] + _far.get(node, 99)
			if value < best:
				best = value
				pick = front[node][1]
		return Vector2(pick) * CELL


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: yard sneak")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 2
	game.reset(false, "night")
	for lamp in game.lamps:
		for wall: Rect2 in game.walls():
			var behind: Vector2 = wall.get_center() + (wall.get_center() - lamp.at).normalized() * 70.0
			check(game.shaded(lamp.at, behind), "a box throws a shadow behind itself")
	check(not game.seen(game.HOLE), "the hole in the fence is always dark")
	while game.stage != "play": game.step(0.02)
	game.carried = 3
	game.touched = true
	var before: int = game.score
	game.step(0.02)
	check(game.score - before == game.PAY[3] and game.PAY[3] > game.PAY[1] * 3, "three crates at once pay more than three trips")
