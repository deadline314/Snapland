extends "res://game/tests/arcade_round_test.gd"

const Game = preload("res://game/minigames/arcade/lost_drawers_driver.gd")


class Pilot extends Controls:
	func play(game) -> void:
		_choose(game, true)


	func miss(game) -> void:
		_choose(game, false)


	func _choose(game, match_pair: bool) -> void:
		if game.show_for > 0 or game.recovering > 0:
			return
		var i := int(game.cursor)
		if game.cards[i] < 0 or game.first == i:
			tap(game, &"right")
		elif game.first < 0 or (game.cards[game.first] == game.cards[i]) == match_pair:
			tap(game)
		else:
			tap(game, &"right")


	func capture(game, step: int) -> bool:
		if step == 2:
			return game.recovering > 0 and game.recovering < 0.42
		return game.columns >= 3 and game.first >= 0 and game.second >= 0 and game.cards.min() >= 0 and game.show_for < 0.31


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := Game.new()
	game.round_seed = 5
	game.reset(false, "day")
	game.step(2.41)
	var pilot := Pilot.new()
	pilot.tap(game)
	pilot.tap(game)
	check(game.first == 0 and game.second == -1 and game.score == 0, "one item cannot be paired with itself")
	for frame in 600:
		game.step(0.03)
	check(game.shuffle_at > 0 and game.first == 0, "swaps spare the held drawer")
	exercise(Game, Pilot, "PASS: lost drawers controls, variants, miss, medals and replay")
