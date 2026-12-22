extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/ice_slide_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Look for the best shove within a short walk; run from guards meanwhile.
	func play(game) -> void:
		for side in [&"left", &"right", &"up", &"down", &"action"]: button(game, side, false)
		if game.stepped < 1.0: return
		var known := {game.cell: [Vector2i.ZERO, 0]}
		var line: Array[Vector2i] = [game.cell]
		var best := -INF
		var first := Vector2i.ZERO
		var shove := false
		while not line.is_empty():
			var spot: Vector2i = line.pop_front()
			var steps: int = known[spot][1]
			for way: Vector2i in game.WAYS.values():
				if game.blocks.has(spot + way):
					var worth := value(game, spot + way, way) - steps * 14.0
					if worth > best:
						best = worth
						first = way if spot == game.cell else known[spot][0]
						shove = spot == game.cell
				var next := spot + way
				if known.has(next) or not game.open(next) or game.blocks.has(next) or danger(game, next) < 1.6: continue
				known[next] = [way if spot == game.cell else known[spot][0], steps + 1]
				if steps < 7: line.append(next)
		if danger(game, game.cell) < 1.7 and not (shove and best > 40.0):
			var far := -INF
			for way: Vector2i in game.WAYS.values():
				if game.open(game.cell + way) and not game.blocks.has(game.cell + way) and danger(game, game.cell + way) > far:
					far = danger(game, game.cell + way)
					first = way
			shove = false
		if first == Vector2i.ZERO: return
		for side: StringName in game.WAYS:
			if game.WAYS[side] == first:
				if shove:
					game._press(side)
					game._release(side)
					button(game, &"action", true)
				else: button(game, side, true)

	func danger(game, spot: Vector2i) -> float:
		var near := 99.0
		for guard in game.guards: near = minf(near, minf(game.place(guard).distance_to(spot), Vector2(guard.cell).distance_to(spot)))
		return near

	func value(game, spot: Vector2i, way: Vector2i) -> float:
		var hit := 0
		var next := spot + way
		while game.open(next) and not game.blocks.has(next):
			for guard in game.guards:
				if Vector2i(guard.cell) == next: hit += 1
			next += way
		var worth: float = [0.0, 60.0, 200.0, 420.0, 700.0][mini(hit, 4)]
		for lock in game.locks:
			if lock.cell == next and lock.open_at < 0.0: worth += 130.0
		return worth if worth > 0.0 else -60.0

	func miss(game) -> void:
		for side in [&"left", &"right", &"up", &"down"]: button(game, side, false)
		if game.guards.is_empty() or game.stepped < 1.0: return
		var goal: Vector2i = game.guards[0].cell
		var way: Vector2i = goal - game.cell
		var side: StringName = (&"right" if way.x > 0 else &"left") if way.x != 0 else (&"down" if way.y > 0 else &"up")
		var other: StringName = (&"down" if way.y >= 0 else &"up") if way.x != 0 else &"right"
		button(game, other if game.blocks.has(game.cell + game.WAYS[side]) else side, true)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: ice blocks chains, padlocks, freezing, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	game.variant = {"blocks": 0, "guards": 0}
	game.blocks.clear()
	game.blocks[Vector2i(7, 3)] = true
	game.next_guard = 99.0
	game.locks.assign([{"cell": Vector2i(Driver.COLUMNS, 3), "way": Vector2i.RIGHT, "open_at": -99.0}])
	game.guards.assign([
		{"cell": Vector2i(9, 3), "from": Vector2i(9, 3), "share": 1.0, "alive_at": 99.0, "came": Vector2i.ZERO},
		{"cell": Vector2i(11, 3), "from": Vector2i(11, 3), "share": 1.0, "alive_at": 99.0, "came": Vector2i.ZERO},
	])
	game._press(&"action")
	for frame in 80: game.step(0.01)
	check(game.score == Driver.GUARD_PAY[2] + Driver.LOCK_PAY, "one block, two guards and a lock (%d)" % game.score)
	check(not game.blocks.has(Vector2i(12, 3)), "the block breaks on the lock")
	game.guards.assign([{"cell": game.cell, "from": game.cell, "share": 1.0, "alive_at": game.clock, "came": Vector2i.ZERO}])
	game.step(0.01)
	check(game.cut() and game.mistakes == 1, "a guard that reaches him freezes him")
