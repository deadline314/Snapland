extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/rain_courier_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Runs when the way to the next tarp is clear of the sheets it can see, with room to spare.
	const ROOM := 70.0

	func play(game) -> void:
		if game.stunned > 0.0:
			steer(game, 0.0)
			return
		var under: int = game.roof_over(game.at)
		var next := {}
		for roof in game.roofs:
			if game.shelters(roof) and not (roof.folds and roof.fold < -90.0) and roof.x + 20.0 > game.at + (0.0 if under < 0 else 1.0) and (under < 0 or roof.x > game.roofs[under].x + 5.0):
				next = roof
				break
		if next.is_empty():
			steer(game, 1.0, 0.0)
			return
		var enter: float = next.x + 40.0
		if under >= 0:
			var home: Dictionary = game.roofs[under]
			var away: float = (enter - game.at) / game.RUN + 0.16
			var clear := true
			for left in game.sheets:
				var out: float = (home.x + home.wide - game.at) / game.RUN
				for part in 13:
					var t: float = lerpf(out, away, part / 12.0)
					var spot: float = game.at + game.RUN * t
					var sheet: float = left - game.sheet_speed() * t
					if spot > sheet - ROOM and spot < sheet + game.SHEET_WIDE + ROOM and spot > home.x + home.wide - 10.0 and spot < next.x + 10.0: clear = false
			if clear or home.load > 0.86: steer(game, 1.0, 0.0)
			else: steer(game, clampf(home.x + home.wide * 0.5 - game.at, -20.0, 20.0), 8.0)
			return
		steer(game, 1.0, 0.0)

	func miss(game) -> void:
		var under: int = game.roof_over(game.at)
		steer(game, 1.0 if under >= 0 or not game.touched else 0.0, 0.5)


func _rules() -> void:
	var game := _opened()
	game.touched = true
	var roof: Dictionary = game.roofs[2]
	game.at = roof.x + roof.wide * 0.5
	check(game.roof_over(game.at) == 2, "a tarp covers whoever stands under it")
	roof.load = 0.99
	game._fill(roof, 0.05)
	check(roof.burst and game.box < 0.6 and game.roof_over(game.at) < 0, "a full tarp bursts over him and covers nobody after that")
	game.box = 1.0
	game.sheets.clear()
	game.sheets.append(game.at - 60.0)
	game._shelter(0.2)
	check(game.box < 0.75, "a sheet of rain soaks the box in the open")
	game._wet(2.0)
	check(game.spilled and game.box == 0.0, "a soaked box drops the soup")
	game._recover()
	var before: int = game.score
	while not game.roofs.any(func(row: Dictionary) -> bool: return row.door):
		game.at += 200.0
		game._build()
	for index in game.roofs.size():
		if game.roofs[index].door and not game.roofs[index].served:
			game.stage = "play"
			game.at = game.roofs[index].x + game.roofs[index].wide * 0.7
			break
	game._serve()
	check(game.score == before and not game.spilled and game.box == 1.0, "a spilled bowl pays nothing and the next one is fresh")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	tries = 6
	exercise(Driver, Pilot, "PASS: rain courier")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
