extends "res://game/tests/job_round_test.gd"
const Driver = preload("res://game/minigames/arcade/packet_run_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Shortest way to the nearest file, going round tracers when it can.
	func play(game) -> void:
		for id: StringName in pressed.keys(): button(game, id, false)
		if game.busy(): return
		var from: Vector2i = game.at + game.heading
		var goals: Array = game.files.filter(func(file: Vector2i) -> bool: return file != from)
		if goals.is_empty(): goals = [game.port]
		var step := route(game, from, goals, true)
		if step == Vector2i.ZERO: step = route(game, from, goals, false)
		if step == Vector2i.ZERO or step == game.wanted: return
		if step == -game.heading and game.started and not _blocked(game): return
		button(game, game.STEPS.find_key(step), true)

	func _blocked(game) -> bool:
		return game.tracers.any(func(t: Dictionary) -> bool: return game.place(t.at, t.to, t.along).distance_to(Vector2(game.at + game.heading)) < 1.3)

	func route(game, from: Vector2i, goals: Array, careful: bool) -> Vector2i:
		var first := {from: Vector2i.ZERO}
		var queue: Array[Vector2i] = [from]
		var cursor := 0
		while cursor < queue.size():
			var node := queue[cursor]
			cursor += 1
			if node != from and node in goals: return first[node]
			for step: Vector2i in game.links[node]:
				var next: Vector2i = node + step
				if first.has(next): continue
				if careful and game.tracers.any(func(t: Dictionary) -> bool: return (next - t.at).length() < 1.5 or (next - t.to).length() < 1.5): continue
				first[next] = step if node == from else first[node]
				queue.append(next)
		return Vector2i.ZERO

	func miss(game) -> void:
		for id: StringName in pressed.keys(): button(game, id, false)
		if not game.started and not game.busy() and not game.links[game.at].is_empty(): button(game, game.STEPS.find_key(game.links[game.at][0]), true)
		elif game.started and game.along < 0.2: button(game, game.STEPS.find_key(-game.heading), true)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_boards()
	exercise(Driver, Pilot, "PASS: packet run")


func _boards() -> void:
	for seed_value in 20:
		var game := Driver.new()
		game.round_seed = seed_value
		game.reset(false, "night")
		var reached: Array[Vector2i] = [game.at]
		var cursor := 0
		while cursor < reached.size():
			for step: Vector2i in game.links[reached[cursor]]:
				if not reached.has(reached[cursor] + step): reached.append(reached[cursor] + step)
			cursor += 1
		check(reached.size() == game.COLUMNS * game.ROWS, "every node of board %d is wired up" % seed_value)
		check(game.files.size() == game.FILES and not game.files.has(game.port), "board %d has four files and a free port" % seed_value)
