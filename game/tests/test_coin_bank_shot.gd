extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/coin_bank_shot_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	var _goal := 0.0
	var _hold := 0.0
	var _seen := -1

	func play(game) -> void:
		if game.phase == "aim":
			if _seen != game.turn + game.hands * 10:
				_seen = game.turn + game.hands * 10
				_plan(game)
			steer(game, _goal - game.aim, 7.0)
			if absf(_goal - game.aim) <= 7.0: button(game, &"action", true)
			return
		steer(game, 0.0)
		if game.phase == "load": button(game, &"action", game.power < _hold)
		else: button(game, &"action", false)

	## A free lane, just short of the gutter; or his coin when it lies on the brink.
	func _plan(game) -> void:
		var drag: float = game.variant.drag
		var depth: float = game.EDGE - 38.0
		# A crooked table carries the coin sideways for as long as it rolls.
		var drift: float = game.variant.lean * depth / drag * 0.93
		var best := -1e9
		for step in 11:
			var lane := lerpf(-game.HALF + 36.0, game.HALF - 36.0, step / 10.0)
			var from := lane - drift
			if from < -game.HALF + game.COIN: continue
			var room := 200.0
			for coin in game.coins:
				if coin.gone: continue
				var part: float = clampf(coin.z / depth, 0.0, 1.0)
				room = minf(room, absf(coin.x - lerpf(from, lane, part * part)) - game.COIN * 2.0)
			var value: float = minf(room, 26.0) - absf(lane) * 0.06
			if value > best:
				best = value
				_goal = from
		_hold = (sqrt(2.0 * drag * depth) - game.WEAK) / (game.STRONG - game.WEAK) * game.FULL - 0.008

	func miss(game) -> void:
		button(game, &"action", game.phase == "aim" or (game.phase == "load" and game.power < 1.5))


func _rules() -> void:
	var game := _opened()
	game.touched = true
	var coin := {"x": 0.0, "z": game.EDGE - 20.0, "gone": false}
	check(game.zone(coin) == 100, "the brink pays most")
	coin.z = 300.0
	check(game.zone(coin) == 0, "a timid coin pays nothing")
	game.coins.clear()
	game.coins.append({"x": 0.0, "z": game.EDGE - 60.0, "vx": 0.0, "vz": 0.0, "mine": false, "gone": false, "hop": -99.0, "fell": -99.0})
	game._shoot(4.0, 1540.0, true)
	for index in 160: game._slide(0.02)
	game._after_shot()
	check(game.coins[0].gone and game.knocked == 1 and game.score == game.KNOCK, "knocking his coin into the gutter pays")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: coin bank shot")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
