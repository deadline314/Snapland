extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/rowing_cargo_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Rows on until the lamp starts to hum, then settles into the next trough.
	func play(game) -> void:
		if game.busy():
			steer(game, 0.0)
			return
		var danger: bool = game.warned() or game.clock - game.sweep_at < game.SWEEP
		var goal: float = game.PIER + 60.0
		if danger and game.boat > game.SHELTER - 60.0:
			var trough: float = game.crest_x(roundi((game.boat - game.drift) / game.LONG - 0.5)) + game.LONG * 0.5
			var passed: bool = game.light() > game.boat + game.HALF + 30.0 and not game.back and game.heat() < 0.5
			if not passed: goal = trough
		steer(game, goal - game.boat - game.push * 0.25, 8.0)

	func miss(game) -> void:
		var crest: float = game.crest_x(roundi((maxf(400.0, game.boat) - game.drift) / game.LONG))
		steer(game, crest - game.boat - game.push * 0.2, 5.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	tries = 6
	exercise(Driver, Pilot, "PASS: rowing cargo")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 4
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game.boat = game.crest_x(1)
	game.sweep_at = game.clock - game.SWEEP * (game.boat + 120.0) / 1520.0
	check(game.lit(game.boat), "a boat on the crest is in the light")
	check(not game.lit(game.boat + game.LONG * 0.5), "a boat in the trough is not")
	game.cargo = 3
	game.boat = game.PIER + 1.0
	var before: int = game.score
	game.sweep_at = -99.0
	game.step(0.02)
	check(game.score - before >= game.PAY[3] and game.cargo == 0, "three crates pay more than three single ones")
