extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/buoy_sling_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Throws the rope as the post comes level and lets go a touch before the
	## bow is straight. Early on a straight, it corrects by hanging on longer.
	func play(game) -> void:
		var hold := false
		if not game.down():
			var post: Dictionary = game.posts[game.leg]
			var next: Vector2 = game.leg_way(game.leg + 1)
			if game.roped:
				var off: float = game.aim.angle_to(next) * post.turn
				var lateral: float = (game.boat - game.points[game.leg + 1]).cross(next) * post.turn
				hold = off > 0.05 + clampf(-lateral * 0.002, -0.12, 0.12)
			else:
				var ahead: float = (post.at - game.boat).dot(game.aim)
				hold = ahead < 30.0 and game.boat.distance_to(post.at) < game.REACH and game.aim.dot(next) < 0.7
		button(game, &"action", hold)

	func miss(game) -> void:
		button(game, &"action", not game.touched)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: buoy sling")


func _rules() -> void:
	var game := Driver.new()
	game.round_seed = 6
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	game.touched = true
	game.boat = game.posts[0].at - game.aim * 40.0 - game.aim.rotated(PI / 2.0) * game.posts[0].turn * game.ARM
	var was: Vector2 = game.aim
	game._held["test"] = &"action"
	for tick in 24: game.step(0.02)
	check(game.roped and game.aim.angle_to(was) != 0.0, "a taut rope turns the boat")
	check(is_equal_approx(signf(was.angle_to(game.aim)), game.posts[0].turn), "round the inside of the corner")
	game._held.clear()
	game.roped = false
	game.gap = 1.0
	var before: int = game.score
	game.step(0.001)
	check(game.caught == 1 and game.score - before >= game.PRIZE, "drawing level catches the lantern boat")
	game.boat = Vector2(9000, 9000)
	game.step(0.001)
	check(game.down(), "land stops a boat")
