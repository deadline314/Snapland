extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/banner_cart_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		button(game, &"action", false)
		if game.stunned > 0.0 or game.clock - game.flip_at < 0.12: return
		var danger := false
		for person in game.people:
			if person.kind == "guest": continue
			var ahead: float = (game.DOOR - person.x) * person.dir
			if ahead > -34.0 and ahead < game.SIGHT + 8.0: danger = true
			if person.state == "turn" and game.clock - person.at > 0.35: danger = true
		if game.real == danger: button(game, &"action", true)

	func miss(game) -> void:
		button(game, &"action", false)
		if not game.real and game.stunned <= 0.0: button(game, &"action", true)


func _rules() -> void:
	var game := _opened()
	game.touched = true
	game.people.clear()
	game._walk_in("cop", 1.0, 150.0, 0.0)
	var cop: Dictionary = game.people[0]
	cop.x = game.DOOR - 200.0
	check(game.sees(cop), "an inspector sees the stall in front of him")
	cop.x = game.DOOR + 80.0
	check(not game.sees(cop), "and not once he has passed it")
	game.real = true
	game.flip_at = -9.0
	cop.x = game.DOOR - 200.0
	cop.pace = 0.0
	game._next = 9.0
	for index in 40: game.step(0.02)
	check(game.torn_at > 0.0 and not game.real, "caught with the real sign up, he takes it")
	var buyer := {"kind": "guest", "state": "deal", "at": game.clock, "deal": 0.6, "x": game.DOOR, "dir": 1.0, "pace": 0.0, "missed": false}
	game._guest(buyer, 0.02)
	check(buyer.deal == 0.0 and buyer.state == "deal", "a sign that turns away starts the bargain over")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: banner cart")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
