extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/paper_glide_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func safe(game, spot: Vector2) -> bool:
		for boss in game.bosses:
			var soon: Dictionary = boss.duplicate()
			if game.sees(boss, spot): return false
			soon.at = Vector2(boss.at) + Vector2(float(boss.way) * 60.0, 0)
			if game.sees(soon, spot): return false
		return true

	func play(game) -> void:
		for side in [&"left", &"right", &"up", &"down"]: button(game, side, false)
		if game.flight < 1.0 or game.held_for < 0.25: return
		if game.crew[game.holder] == "sleep" and game.held_for < 0.95: return
		if game.holder.x == Driver.COLUMNS - 1:
			if safe(game, game.plane()) or game.nerve() - game.held_for < 0.5: button(game, &"right", true)
			return
		# Cheapest chain to the window, counting lamps and sleepers.
		var cost := {}
		var line: Array[Vector2i] = []
		for y in Driver.ROWS:
			var end := Vector2i(Driver.COLUMNS - 1, y)
			if game.crew[end] == "snitch": continue
			cost[end] = 0.0
			line.append(end)
		while not line.is_empty():
			var spot: Vector2i = line.pop_front()
			for way: Vector2i in Driver.WAYS.values():
				for far in [1, 2]:
					var from: Vector2i = spot - way * far
					if not game.crew.has(from) or game.crew[from] == "snitch": continue
					var price: float = float(cost[spot]) + 1.0 + (3.0 if game.crew[spot] == "sleep" else 0.0)
					if not cost.has(from) or price < float(cost[from]):
						cost[from] = price
						line.append(from)
		var best := INF
		var pick: StringName = &""
		var long := false
		for side: StringName in Driver.WAYS:
			for far in [1, 2]:
				var next: Vector2i = game.holder + Driver.WAYS[side] * far
				if not cost.has(next): continue
				var price: float = float(cost[next]) - (0.4 if far == 2 else 0.0)
				if not safe(game, Driver.desk(next) + Vector2(0, -74)): price += 6.0
				if price < best:
					best = price
					pick = side
					long = far == 2
		var now_safe := safe(game, game.plane())
		if pick == &"" or (best >= 6.0 and now_safe and game.nerve() - game.held_for > 0.4): return
		button(game, &"action", long)
		button(game, pick, true)

	func miss(game) -> void:
		button(game, &"up", not pressed.has(&"up") and game.holder.y == 1 and game.crew[game.holder + Vector2i.UP] == "snitch")
		if not game.touched:
			button(game, &"action", true)
			button(game, &"action", false)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: paper plane throws, foreman sight, snitch, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	game.bosses.assign([{"at": Vector2(1100, 330), "way": 1.0, "aisle": 0, "look_at": 99.0}])
	for spot in game.crew: game.crew[spot] = "calm"
	game.holder = Vector2i(0, 2)
	game._press(&"right")
	game._release(&"right")
	for frame in 40: game.step(0.01)
	check(game.holder == Vector2i(1, 2) and game.score == Driver.PASS_PAY, "next door pays little")
	game._press(&"action")
	game._press(&"right")
	game._release(&"right")
	game._release(&"action")
	for frame in 40: game.step(0.01)
	check(game.holder == Vector2i(3, 2) and game.score == Driver.PASS_PAY + Driver.LONG_PAY, "over a head pays more (%d)" % game.score)
	var boss := {"at": Vector2(600, 484), "way": 1.0}
	check(game.sees(boss, Driver.desk(Vector2i(3, 2)) + Vector2(0, -74)) and not game.sees({"at": Vector2(900, 484), "way": 1.0}, Driver.desk(Vector2i(3, 2)) + Vector2(0, -74)), "he sees ahead, never behind")
	game.crew[Vector2i(4, 2)] = "snitch"
	game._press(&"right")
	for frame in 40: game.step(0.01)
	check(game.cut() and game.mistakes == 1, "a snitch ends it")
