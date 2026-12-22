extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/cotton_wind_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	var slip := 0.0
	var since := 0.0
	var far := Vector2.ZERO
	var avoid := Vector2.ZERO

	func play(game) -> void:
		var goal: Vector2 = game.HALL * 0.5
		var best := -INF
		for thing in game.things:
			if not game.fits(thing.size) or Vector2(thing.at).distance_to(avoid) < 130.0 and game.clock < slip: continue
			var way: Vector2 = Vector2(thing.at) - game.at
			var worth: float = float(thing.pay) / (way.length() + 60.0)
			if worth > best:
				best = worth
				goal = thing.at
		# Pushing against a crate for a while: give this one up for the next.
		if game.clock - since > 1.6:
			if far.distance_to(game.at) < 60.0 and game.play_time > 2.0:
				avoid = goal
				slip = game.clock + 4.0
			since = game.clock
			far = game.at
		var pull: Vector2 = (goal - game.at).normalized()
		for thing in game.things:
			if game.fits(thing.size): continue
			var way: Vector2 = game.at - Vector2(thing.at)
			var gap: float = way.length() - game.girth - float(thing.size)
			if gap < 80.0:
				var side := way.normalized().orthogonal()
				if side.dot(pull) < 0.0: side = -side
				pull += (way.normalized() + side * 0.8) * (80.0 - gap) / 70.0
		if game.bear_on:
			var way: Vector2 = game.at - game.bear
			if game.fits(game.BEAR_SIZE): pull = -way.normalized()
			elif way.length() < game.girth + 300.0: pull += way.normalized() * 2.0
		steer(game, pull.x, 0.3)
		steer(game, pull.y, 0.3, &"up", &"down")

	func miss(game) -> void:
		var goal: Vector2 = game.at + Vector2.RIGHT
		var best := INF
		for thing in game.things:
			var way: Vector2 = Vector2(thing.at) - game.at
			if not game.fits(thing.size) and way.length() < best:
				best = way.length()
				goal = thing.at
		steer(game, (goal - game.at).x, 4.0)
		steer(game, (goal - game.at).y, 4.0, &"up", &"down")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: wool ball growth, bumps, bear, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	game.touched = true
	game.things.assign([{"kind": "bolt", "at": game.at + Vector2(20, 0), "size": 9.0, "pay": 4, "turn": 0.0, "way": Vector2.RIGHT}])
	game._press(&"right")
	game.step(0.01)
	check(game.score == 4 and game.girth > Driver.START and game.stuck.size() == 1, "small things stick")
	game.things.assign([{"kind": "forklift", "at": game.at + Vector2(130, 0), "size": 92.0, "pay": 160, "turn": 0.0, "way": Vector2.RIGHT}])
	var before: float = game.girth
	for frame in 90: game.step(0.01)
	check(game.girth < before and game.mistakes >= 1 and game.score == 4, "big ones knock a bit off")
	game.girth = 130.0
	for frame in 60: game.step(0.01)
	check(game.score == 164, "until the ball is bigger (%d)" % game.score)
