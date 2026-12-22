extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/rope_tug_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Tries the three rudder positions in its head and keeps the best one.
	func play(game) -> void:
		if not game.touched:
			steer(game, 10.0)
			return
		if game.down():
			steer(game, 0.0)
			return
		var home: bool = game.string.size() >= 4 or (game.string.size() >= 2 and game.round_seconds - game.play_time < 9.0)
		for man in game.owners:
			if game.string.size() >= 2 and game.clock - man.busy_at > 2.2 and man.at.distance_to(game.towed(game.string.size() - 1)) < 130.0: home = true
		var goal: Vector2 = game.PIER.get_center()
		if not home:
			var near := 1e9
			for raft in game.loose:
				var gap: float = raft.at.distance_to(game.tug) + absf(game.aim.angle_to(raft.at - game.tug)) * 90.0
				if gap < near:
					near = gap
					goal = raft.at
		var best := 0
		var worth := -1e9
		for first in [0, -1, 1]:
			for second in [0, -1, 1]:
				var value := _imagine(game, first, second, goal) - absf(first) * 2.0
				if value > worth:
					worth = value
					best = first
		steer(game, best * 10.0)

	func _imagine(game, first: int, second: int, goal: Vector2) -> float:
		var at: Vector2 = game.tug
		var way: Vector2 = game.aim
		var step := 0.06
		var closest := 1e9
		for tick in 26:
			way = way.rotated((first if tick < 8 else second) * game.TURN * step)
			at += way * game.speed() * step
			closest = at.distance_to(goal)
			if closest < 40.0: return 900.0 - tick * 5.0
			if game.PIER.grow(8).has_point(at): return 900.0 - tick * 5.0 if game.PIER.has_point(goal) else -200.0 - closest
			if not game.BASIN.grow(-14).has_point(at): return -5000.0 + tick * 60.0
			for buoy in game.buoys:
				if buoy.distance_to(at) < 54.0: return -5000.0 + tick * 60.0
			for index in range(2, game.string.size()):
				if tick < 14 and game.towed(maxi(0, index - tick / 4)).distance_to(at) < 44.0: return -3000.0 + tick * 60.0
		return -closest - absf(way.angle_to(goal - at)) * 40.0

	func miss(game) -> void:
		steer(game, 0.0 if game.touched else 10.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: rope tug")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game.string = ["raft", "raft", "raft"] as Array[String]
	check(game.worth() == game.PER * 6, "three in a row pay as one, two and three")
	game.tug = game.PIER.get_center()
	game.step(0.02)
	check(game.score == game.PER * 6 and game.string.is_empty(), "the pier takes the whole string")
	game.string = ["raft", "sofa"] as Array[String]
	game.tug = game.BASIN.end + Vector2(5, 5)
	game.step(0.02)
	check(game.down() and game.string.is_empty() and game.score == game.PER * 6, "a wall costs the string")
