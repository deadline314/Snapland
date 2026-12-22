extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/mailbox_hook_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Works out what the rope would meet first and only lets go when that is
	## worth the time; cuts anything it did not mean to hook.
	func play(game) -> void:
		var press := false
		if not game.down():
			if game.state == "swing":
				var first := _first(game, game.angle)
				press = first in ["mailbox", "bottle", "safe_side"]
				if first == "safe_side" and game.heat() > 0.5: press = false
			elif game.state == "haul": press = game.catches.kind in ["boot", "sea_mine"]
		button(game, &"action", press and not game.held(&"action"))

	func _first(game, angle: float) -> String:
		var best := ""
		var near := 1e9
		var way := Vector2(sin(angle), cos(angle))
		for piece in game.goods:
			var along: float = (piece.at - game.TOP).dot(way)
			var at: Vector2 = piece.at + Vector2(piece.way * float(game.variant.drift) * along / game.SHOOT, 0)
			var across: float = absf((at - game.TOP).cross(way))
			var size: float = game.GOODS[piece.kind][0]
			if across < size + game.GRAB - (6.0 if piece.kind != "sea_mine" else -6.0) and along < near:
				near = along
				best = piece.kind
		return best

	func miss(game) -> void:
		var press := false
		if game.state == "swing": press = _first(game, game.angle) == "sea_mine"
		button(game, &"action", press and not game.held(&"action"))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: mailbox hook")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 4
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game.goods.clear()
	game.goods.append({"kind": "mailbox", "at": game.TOP + Vector2(0, 300), "way": 1.0, "born": 0.0})
	game.angle = 0.0
	game._push(&"action")
	while game.state == "out": game.step(0.02)
	check(game.state == "haul" and game.score == 0, "a hooked mailbox pays nothing yet")
	while game.state == "haul": game.step(0.02)
	check(game.score == int(game.GOODS.mailbox[2]), "it pays at the boat")
	game.goods.clear()
	game.catches = {"kind": "sea_mine", "at": Vector2.ZERO, "way": 1.0, "born": 0.0}
	game.state = "haul"
	game.reach = 200.0
	game._push(&"action")
	check(game.catches.is_empty() and game.mistakes == 0, "a mine can be cut loose")
	game.catches = {"kind": "sea_mine", "at": Vector2.ZERO, "way": 1.0, "born": 0.0}
	game.state = "haul"
	game.reach = game.REST + 1.0
	game.step(0.02)
	check(game.down(), "or it goes off in the boat")
