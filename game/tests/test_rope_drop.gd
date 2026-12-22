extends "res://game/tests/job_round_test.gd"
const Driver = preload("res://game/minigames/arcade/rope_drop_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		if game.busy():
			button(game, &"action", false)
			return
		var stop: float = game.speed * game.speed / (2.0 * game.brake()) + game.speed * 0.06
		var go := true
		var gap_down: float = game.ground() - game.depth
		if gap_down < stop + 1.6 and game.speed > game.SOFT * 0.75: go = false
		for index in game.floors:
			var top: float = game.middle(index) - game.SEEN_HALF
			var bottom: float = game.middle(index) + game.SEEN_HALF
			if game.depth > bottom: continue
			if game.windows[index].can and game.middle(index) - game.depth < stop + 1.2 and game.speed > game.GRAB_SPEED * 0.7: go = false
			var reach: float = top - game.depth
			if reach > stop + 0.5: break
			var pace: float = maxf(2.5, game.speed)
			for part in 14:
				var when: float = game.clock + maxf(0.0, reach) / pace + part * 0.07
				if game.glow_at(index, when) == "lit":
					if reach > 0.0: go = false
			break
		button(game, &"action", go)

	func miss(game) -> void:
		button(game, &"action", not game.busy())

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: rope drop")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 5
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.windows[0].merge({"lit": 1.0, "period": 3.0}, true)
	game.depth = game.middle(0)
	for step in 20: game.step(0.02)
	check(game.mistakes == 1 and game.clock - game.yell_at < game.YELL, "hanging in front of a lit window gets a slipper")
	while game.busy(): game.step(0.02)
	game.depth = game.ground() - 0.05
	game.speed = 3.0
	var before: int = game.score
	game.step(0.02)
	check(game.score - before >= game.LAND_POINTS, "a soft landing pays")
