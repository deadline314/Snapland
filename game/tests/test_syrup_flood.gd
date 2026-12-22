extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/syrup_flood_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		for side in [&"left", &"right", &"up", &"down"]: button(game, side, false)
		if game.ladder < 0 and game.nearest() >= 0:
			button(game, &"action", true)
			return
		button(game, &"action", false)
		var best := {}
		var cost := INF
		for leak in game.leaks:
			if leak.seal_at > 0.0: continue
			var way: float = absf(leak.spot - game.feet.x) + 300.0 * absi(leak.storey - game.storey) - 90.0 * Driver.grade(leak)
			if way < cost:
				cost = way
				best = leak
		if best.is_empty(): return
		if game.ladder >= 0 or best.storey != game.storey:
			var goal: float = Driver.FLOORS[best.storey]
			if game.ladder < 0:
				var ladder: float = Driver.LADDERS[0] if absf(game.feet.x - Driver.LADDERS[0]) < absf(game.feet.x - Driver.LADDERS[1]) else Driver.LADDERS[1]
				if absf(game.feet.x - ladder) > 12.0:
					steer(game, ladder - game.feet.x, 8.0)
					return
			if absf(goal - game.feet.y) > 12.0: button(game, &"up" if goal < game.feet.y else &"down", true)
			else: steer(game, float(best.spot) - game.feet.x, 8.0)
			return
		steer(game, float(best.spot) - game.feet.x, 20.0)

	func miss(game) -> void:
		button(game, &"left", true)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: leaking gantry ladders, welding, flood, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	game.leaks.assign([{"storey": 2, "spot": 640.0, "age": 0.0, "work": 0.0, "seal_at": -99.0}])
	game.next_leak = 99.0
	game._press(&"action")
	for frame in 50: game.step(0.01)
	check(game.score == Driver.PAY[0], "a fresh leak pays little (%d)" % game.score)
	game.leaks.assign([{"storey": 2, "spot": 640.0, "age": 9.0, "work": 0.0, "seal_at": -99.0}])
	for frame in 125: game.step(0.01)
	check(game.score == Driver.PAY[0] + Driver.PAY[2], "an old one pays six times as much (%d)" % game.score)
	game._release(&"action")
	game.feet.x = Driver.LADDERS[0]
	game._press(&"up")
	for frame in 50: game.step(0.01)
	game._release(&"up")
	game.step(0.01)
	check(game.storey <= 1 and (game.ladder < 0 or game.feet.y < Driver.FLOORS[2]), "up goes up the ladder")
	game.flood = 99.99
	game.leaks.assign([{"storey": 0, "spot": 170.0, "age": 9.0, "work": 0.0, "seal_at": -99.0}])
	for frame in 20: game.step(0.01)
	check(game.cut() and game.mistakes == 1, "a full floor gives way")
