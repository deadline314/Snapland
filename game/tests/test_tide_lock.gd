extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/tide_lock_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Lifts for smugglers, holds until the stern is clear and drops the gate on
	## a patrol boat once its bow is well under.
	func play(game) -> void:
		var hold := false
		var speed: float = game.boat_speed()
		for boat in game.boats:
			if boat.state != "run" and boat.state != "wait": continue
			var half: float = game._half(boat.kind)
			var bow: float = boat.x + half
			var stern: float = boat.x - half
			if stern > game.GATE + 6.0: continue
			if boat.kind == "patrol":
				# Under the gate far enough to be hit, but only if it was open.
				hold = game.lift > 0.5 and bow < game.GATE + 52.0
				if bow < game.GATE - speed * 0.6: hold = game.lift > 0.5 and false
			else: hold = bow > game.GATE - speed * 0.55
			break
		if game.level > 0.8 and not hold:
			var first: float = 9999.0
			for boat in game.boats:
				if boat.state == "run": first = minf(first, absf(boat.x - game.GATE))
			hold = first > 260.0
		button(game, &"action", hold and not game.down())

	func miss(game) -> void:
		var hold := false
		for boat in game.boats:
			if boat.state == "run" and boat.kind == "smuggler" and boat.x < game.GATE - 20.0 and boat.x > game.GATE - 330.0: hold = true
		button(game, &"action", hold)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: tide lock")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 2
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game._next = 99.0
	game.boats = [{"kind": "patrol", "x": 640.0, "state": "run", "at": 0.0, "sly": false}] as Array[Dictionary]
	game.lift = 1.0
	game.step(0.02)
	check(game.boats[0].state == "smashed" and game.score > game.SMASH_PAY, "a dropped gate flattens a patrol boat")
	game.boats = [{"kind": "smuggler", "x": 640.0, "state": "run", "at": 0.0, "sly": false}] as Array[Dictionary]
	game.lift = 1.0
	game.step(0.02)
	check(game.down() and game.mistakes == 1, "and a smuggler just as well")
	game.down_at = -99.0
	game.boats.clear()
	game.level = 0.9999
	game.step(0.02)
	check(game.flood_at > 0.0, "a gate kept shut is carried off by the tide")
