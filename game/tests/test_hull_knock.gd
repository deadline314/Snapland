extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/hull_knock_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Knocks the heard rhythm back and holds still for the police.
	func play(game) -> void:
		var press := false
		if not game.down() and game.phase == "reply" and not game.held(&"action"):
			if game.who == "arms": press = true
			elif game.who == "friend":
				var index: int = game.answered.size()
				if index == 0: press = game.clock - game.phase_at > 0.15
				elif index < game.rhythm.size(): press = game.clock - game.answered[0] >= game.beat_of(index) - 0.02
		button(game, &"action", press)

	func miss(game) -> void:
		button(game, &"action", not game.held(&"action") and game.who == "police")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: hull knock")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 2
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game.who = "friend"
	game.rhythm = [0, 2, 3]
	while game.phase != "reply": game.step(0.01)
	for beat in 3:
		while game.answered.size() == beat:
			if beat == 0 or game.clock - game.answered[0] >= game.beat_of(beat): game._push(&"action")
			game.step(0.01)
	check(game.opened and game.score == game.PAY + game.PER_KNOCK * 3, "the right spacing opens the hatch")
	game.who = "police"
	game._turn("reply")
	var before: int = game.score
	while game.phase == "reply": game.step(0.02)
	check(game.score - before == game.QUIET_PAY, "silence pays when it is the police")
	game.who = "police"
	game._turn("reply")
	game._push(&"action")
	check(game.down() and game.mistakes == 1, "an answer does not")
