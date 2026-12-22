extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/bean_seesaw_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	func play(game) -> void:
		for side in 2:
			var key: StringName = &"left" if side == 0 else &"right"
			button(game, key, false)
			var first := {}
			for drop in game.drops:
				if drop.side != side or drop.gone: continue
				if first.is_empty() or drop.y > first.y + 4.0 or (absf(drop.y - first.y) <= 4.0 and drop.kind != "iron"): first = drop
			if first.is_empty(): continue
			var want: int = 1 - int(first.lane) if first.kind == "iron" else int(first.lane)
			if want != game.pans[side]: button(game, key, true)

	func miss(game) -> void:
		for side in 2:
			var key: StringName = &"left" if side == 0 else &"right"
			button(game, key, false)
			for drop in game.drops:
				if drop.side != side or drop.gone or drop.y < 440.0: continue
				var want: int = int(drop.lane) if drop.kind == "iron" else 1 - int(drop.lane)
				if want != game.pans[side]: button(game, key, true)
				break


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: two pans pairs, iron weights, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	game._press(&"left")
	game._release(&"left")
	check(game.pans[0] == 1 and game.pans[1] == 1, "each key owns one pan")
	game.touched = true
	game.next_beat = 99.0
	game.drops.assign([
		{"side": 0, "lane": 1, "kind": "bean", "y": 560.0, "beat": 9, "gone": false, "disguised": false},
		{"side": 1, "lane": 1, "kind": "bean", "y": 560.0, "beat": 9, "gone": false, "disguised": false},
	])
	for frame in 20: game.step(0.01)
	check(game.score == 2 * Driver.BEAN_PAY + Driver.PAIR_PAY, "both at once pay extra (%d)" % game.score)
	game.drops.assign([{"side": 1, "lane": 1, "kind": "iron", "y": 560.0, "beat": 10, "gone": false, "disguised": true}])
	for frame in 20: game.step(0.01)
	check(game.cut() and game.mistakes == 1, "iron is iron, whatever it is wrapped in")
