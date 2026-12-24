extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/cargo_balance_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Runs to where its own weight cancels the rest, out from under the hook,
	## and kicks a safe when running is no longer enough.
	func play(game) -> void:
		button(game, &"action", false)
		if game.down() or game.flat():
			steer(game, 0.0)
			return
		var rest: float = game.moment() - game.sailor * game.HEFT + game.tilt * 500.0 + game.roll * 260.0
		if not game.hanging.is_empty() and game.clock - game.hanging.from_at > 0.7: rest += game.hanging.x * game.weight_of(game.hanging.kind) * 0.7
		var goal := clampf(-rest / game.HEFT, -410.0, 410.0)
		if not game.hanging.is_empty():
			var under: float = game.hanging.x
			if absf(goal - under) < 62.0 or (absf(game.sailor - under) < 62.0 and game.clock - game.hanging.from_at > 0.75):
				goal = under + (70.0 if (goal > under or under < -350.0) and under < 350.0 else -70.0)
		# Too much for one man: walk up to the outermost heavy piece and kick it.
		var coming: float = game.moment() - game.sailor * game.HEFT
		if not game.hanging.is_empty(): coming += game.hanging.x * game.weight_of(game.hanging.kind)
		if absf(coming) > 400.0 * game.HEFT:
			var side := signf(coming)
			for piece in game.cargo:
				if piece.x * side < 60.0 or absf(game.tilt) > 0.2: continue
				goal = piece.x - side * 44.0
				if absf(game.sailor - goal) < 34.0:
					goal = piece.x
					if game.facing == int(side): button(game, &"action", true)
				break
		steer(game, goal - game.sailor, 7.0)

	func miss(game) -> void:
		steer(game, 430.0 - game.sailor, 5.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	tries = 6
	exercise(Driver, Pilot, "PASS: cargo balance")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 2
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game._next = 99.0
	game.sailor = 400.0
	for tick in 30: game.step(0.02)
	check(game.tilt > 0.02, "the deck dips under the player")
	game.cargo = [{"kind": "crate", "x": 0.0, "v": 0.0, "landed_at": 0.0}, {"kind": "crate", "x": 10.0, "v": 0.0, "landed_at": 0.0}] as Array[Dictionary]
	var pay: int = game.worth()
	var pair: float = pay / 2.0
	game.cargo.append({"kind": "crate", "x": 20.0, "v": 0.0, "landed_at": 0.0})
	check(game.worth() / 3.0 > pair, "a fuller deck pays more per piece")
	pay = game.worth()
	game.walked += game.EFFORT
	game.count_at = 0.01
	game.step(0.02)
	check(game.score == pay and game.cargo.is_empty(), "the captain pays for what is on deck")
	game.tilt = 0.5
	game.step(0.02)
	check(game.down() and game.mistakes == 1, "too far over is over")
