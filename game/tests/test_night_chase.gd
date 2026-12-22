extends "res://game/tests/job_round_test.gd"
const Driver = preload("res://game/minigames/arcade/night_chase_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Looks one and a half seconds ahead for the lane with the most room.
	func play(game) -> void:
		button(game, &"left", false)
		button(game, &"right", false)
		if game.crashed() or game.clock - game.hop_at < 0.16: return
		var best: int = game.lane
		var worth := -1e9
		for way in [0, -1, 1]:
			var next: int = game.lane + way
			if next < 0 or next >= game.LANES: continue
			var value := -absf(way) * 4.0
			for thing in game.things:
				if thing.gone or thing.z < -2.6: continue
				var seconds: float = thing.z / game.closing(thing.kind)
				if thing.kind == "can":
					if thing.lane == next and seconds < 1.1: value += 9.0
				elif thing.lane == next and seconds < 1.5: value -= 60.0 * (1.6 - seconds)
				elif thing.lane == next and seconds < 2.4: value -= 5.0
			if value > worth:
				worth = value
				best = next
		if best != game.lane: button(game, &"right" if best > game.lane else &"left", true)

	func miss(game) -> void:
		button(game, &"left", false)
		button(game, &"right", false)
		for thing in game.things:
			if thing.kind == "can" or thing.gone or thing.z < 6.0 or thing.z > 60.0: continue
			if thing.lane != game.lane: button(game, &"right" if thing.lane > game.lane else &"left", true)
			elif not game.touched: button(game, &"right" if game.lane == 0 else &"left", true)
			return

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: night chase")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 3
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	for index in 400:
		game.step(0.02)
		var row := {}
		for thing in game.things:
			if thing.kind != "can" and not thing.gone and thing.z > game.FAR - 1.0: row[thing.lane] = true
		check(row.size() < game.LANES, "every row leaves a lane open")
	game.things = [{"kind": "barrier", "lane": game.lane, "z": 6.0, "gone": false}]
	var before: int = game.score
	game._press(&"right" if game.lane < 2 else &"left")
	check(game.score == before + game.GRAZE_POINTS, "leaving the lane at the last moment pays")
