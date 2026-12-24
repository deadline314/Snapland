extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/jelly_trampoline_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	var goal := 0.0
	var planned := false

	## Try a fan of angles on paper and keep the one that meets most bolts.
	func plan(game) -> void:
		planned = true
		var best := -1.0
		for step in 25:
			var angle := -1.1 + step * 2.2 / 24.0
			var at: Vector2 = Driver.CHUTE + Vector2.from_angle(PI * 0.5 - angle) * 46.0
			var speed := Vector2.from_angle(PI * 0.5 - angle) * Driver.SHOT
			var worth := 0.0
			var met := {}
			for bit in 420:
				speed.y += Driver.GRAVITY * 0.01
				at += speed * 0.01
				if at.x < Driver.LEFT_WALL + 19.0 or at.x > Driver.RIGHT_WALL - 19.0:
					speed.x *= -0.86
					at.x = clampf(at.x, Driver.LEFT_WALL + 19.0, Driver.RIGHT_WALL - 19.0)
				for index in game.pegs.size():
					var peg: Dictionary = game.pegs[index]
					if met.has(index) or peg.hit_at > 0.0: continue
					var way: Vector2 = at - peg.at
					if way.length() < 34.0:
						met[index] = true
						worth += {"can": 4.0, "bomb": 5.0, "bolt": 1.0}[peg.kind]
						var face := way.normalized()
						if speed.dot(face) < 0.0: speed -= face * speed.dot(face) * 1.74
				if at.y > Driver.SYRUP: break
			if worth > best:
				best = worth
				goal = angle

	func play(game) -> void:
		button(game, &"action", false)
		if game.flying:
			planned = false
			var ready: bool = game.jumps > 0 and game.ball.y > 575.0 and game.speed.y > 0.0
			# The jump goes where he leans: lean so that he comes down on the hopper.
			var lean := 0.0
			var closest := INF
			if ready:
				for way: float in [0.0, -1.0, 1.0]:
					var wide: float = absf(landing(game, game.speed.x * 0.7 + way * 210.0) - hopper(game))
					if wide < closest:
						closest = wide
						lean = way
			# In the air the same two keys push the jelly toward the hopper.
			var fall: float = (sqrt(game.speed.y * game.speed.y + 2.0 * Driver.GRAVITY * maxf(0.0, Driver.SYRUP - game.ball.y)) - game.speed.y) / Driver.GRAVITY
			var there: float = folded(game.catcher + game.catcher_way * (150.0 + 130.0 * game.heat()) * fall, Driver.LEFT_WALL + Driver.CATCHER, Driver.RIGHT_WALL - Driver.CATCHER)
			var off: float = there - folded(game.ball.x + game.speed.x * fall, Driver.LEFT_WALL + 19.0, Driver.RIGHT_WALL - 19.0)
			if ready and absf(off) < Driver.CATCHER * 0.7: ready = false
			if not ready:
				lean = 0.0 if absf(off) < 26.0 or fall > 1.4 else signf(off)
			button(game, &"left", lean < 0.0)
			button(game, &"right", lean > 0.0)
			if ready: button(game, &"action", true)
			return
		if not planned: plan(game)
		steer(game, (goal - game.aim) * 100.0, 3.0)
		if absf(goal - game.aim) < 0.035: button(game, &"action", true)

	func air(game) -> float:
		return (Driver.JUMP + sqrt(Driver.JUMP * Driver.JUMP + 2.0 * Driver.GRAVITY * (Driver.SYRUP - game.ball.y))) / Driver.GRAVITY

	func landing(game, across: float) -> float:
		return folded(game.ball.x + across * air(game), Driver.LEFT_WALL + 19.0, Driver.RIGHT_WALL - 19.0)

	func hopper(game) -> float:
		return folded(game.catcher + game.catcher_way * (150.0 + 130.0 * game.heat()) * air(game), Driver.LEFT_WALL + Driver.CATCHER, Driver.RIGHT_WALL - Driver.CATCHER)

	## Where something that bounces between two walls ends up.
	func folded(x: float, from: float, to: float) -> float:
		var across := fposmod(x - from, 2.0 * (to - from))
		return from + (across if across < to - from else 2.0 * (to - from) - across)

	func miss(game) -> void:
		button(game, &"action", false)
		button(game, &"left", not game.flying)
		if not game.flying and game.aim < -1.1: button(game, &"action", true)
		if game.flying: game.chain = mini(game.chain, 1)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	tries = 6
	exercise(Driver, Pilot, "PASS: jelly tower shots, one jump, chains, variants, medals, keyboard and pad rounds")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 1
	game.reset(false, "night")
	while game.stage != "play": game.step(0.01)
	game.pegs.assign([{"home": Vector2(640, 420), "at": Vector2(640, 420), "kind": "can", "hit_at": -99.0}, {"home": Vector2(300, 600), "at": Vector2(300, 600), "kind": "can", "hit_at": -99.0}])
	game._press(&"action")
	while game.score == 0 and game.flying: game.step(0.01)
	check(game.score == Driver.CAN_PAY, "a can straight below pays once (%d)" % game.score)
	game._press(&"action")
	check(game.jumps == 0 and game.speed.y < 0.0, "one jump in the air")
	game.speed.y = 100.0
	game._press(&"action")
	check(game.speed.y > 0.0, "and only one")
	game.earned = 20
	game.in_row = 0
	var paid: Array[int] = []
	for turn in 2:
		game.flying = true
		game.ball = Vector2(game.catcher, Driver.SYRUP - 20.0)
		game.speed = Vector2(0, 200)
		var before: int = game.score
		game._fly(0.001)
		paid.append(game.score - before)
	check(paid[0] == Driver.CATCH_PAY + 20 * Driver.CATCH_TIMES and paid[1] == roundi(paid[0] * (1.0 + Driver.ROW_ADD)), "the hopper pays most, and more for the second in a row (%s)" % [paid])
	game.chain = 12
	check(game.worth("bolt") == Driver.PEG_PAY * 3, "a long flight is worth more a bolt")
