extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/pancake_fold_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Walks a square around the best bunch of goods, giving the roaches room.
	var _corners: Array[Vector2] = []
	var _step := 0
	var _wraps := 0

	func play(game) -> void:
		if game.stunned > 0.0 or game.wraps != _wraps or game.empty_at > game.clock - 0.02:
			_wraps = game.wraps
			_corners.clear()
		if _corners.is_empty() or _step >= _corners.size(): _plan(game)
		while _step < _corners.size() and game.ladle.distance_to(_corners[_step]) < 9.0: _step += 1
		if _step >= _corners.size():
			_corners.clear()
			return
		var to: Vector2 = _corners[_step] - game.ladle
		button(game, &"left", to.x < -5.0)
		button(game, &"right", to.x > 5.0)
		button(game, &"up", to.y < -5.0)
		button(game, &"down", to.y > 5.0)

	func _plan(game) -> void:
		_step = 0
		var best := -1.0
		var pick := Rect2()
		# Where things will have rolled to by the time the ring is half drawn.
		var spots: Array[Vector2] = []
		for item in game.goods: spots.append(game.CENTRE + (item.at + item.drift * 1.1 - game.CENTRE).limit_length(game.PLATE - 26.0))
		for item in spots:
			for other in spots:
				for third in spots:
					var box := Rect2(item, Vector2.ZERO).expand(other).expand(third).grow(30.0)
					box = box.expand(box.get_center() + Vector2(48, 48)).expand(box.get_center() - Vector2(48, 48))
					if box.size.x + box.size.y > 380.0 or not _fits(game, box): continue
					var count := 0
					for any in spots: count += int(box.grow(-14.0).has_point(any))
					var walk: float = (box.size.x + box.size.y) * 2.0 + game.ladle.distance_to(box.get_center())
					var danger := 0.0
					for roach in game.roaches:
						if box.grow(46.0).has_point(roach.at): danger = 1.0
					var value: float = game.WRAP[mini(count, 7)] / (walk + 160.0) * (1.0 - 0.95 * danger)
					if value > best:
						best = value
						pick = box
		if best < 0.0: pick = Rect2(game.CENTRE - Vector2(60, 60), Vector2(120, 120))
		var ring: Array[Vector2] = [pick.position, Vector2(pick.end.x, pick.position.y), pick.end, Vector2(pick.position.x, pick.end.y)]
		var near := 0
		for index in 4:
			if game.ladle.distance_to(ring[index]) < game.ladle.distance_to(ring[near]): near = index
		_corners.clear()
		for index in 5: _corners.append(ring[(near + index) % 4])
		_corners.append(_corners[1].lerp(_corners[0], 0.6))

	func _fits(game, box: Rect2) -> bool:
		for corner in [box.position, box.end, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y)]:
			if corner.distance_to(game.CENTRE) > game.PLATE - 14.0: return false
		return true

	## Draws rings around the nearest roach.
	func miss(game) -> void:
		var roach: Vector2 = game.roaches[0].at
		if _corners.is_empty() or _step >= _corners.size():
			_step = 0
			_corners = [roach + Vector2(-62, -62), roach + Vector2(62, -62), roach + Vector2(62, 62), roach + Vector2(-62, 62), roach + Vector2(-62, -90)]
			for index in 5: _corners[index] = game.CENTRE + (_corners[index] - game.CENTRE).limit_length(game.PLATE - 16.0)
		while _step < _corners.size() and game.ladle.distance_to(_corners[_step]) < 9.0: _step += 1
		if _step >= _corners.size(): return
		var to: Vector2 = _corners[_step] - game.ladle
		button(game, &"left", to.x < -5.0)
		button(game, &"right", to.x > 5.0)
		button(game, &"up", to.y < -5.0)
		button(game, &"down", to.y > 5.0)


func _rules() -> void:
	var game := _opened()
	game.touched = true
	var ring: Array[Vector2] = []
	for index in 24: ring.append(game.CENTRE + Vector2.from_angle(TAU * index / 24.0) * 80.0)
	game.goods.clear()
	for index in 3: game.goods.append({"at": game.CENTRE + Vector2(index * 10.0, 0), "drift": Vector2.ZERO, "kind": 0, "born": 0.0})
	game.roaches[0].at = game.CENTRE + Vector2(200, 0)
	if game.roaches.size() > 1: game.roaches[1].at = game.CENTRE + Vector2(200, 20)
	_draw(game, ring)
	check(game.score == game.WRAP[3] and game.wraps == 1, "three goods in one wrap pay the price of three")
	check(game.WRAP[3] > game.WRAP[1] * 3, "which is far more than three single wraps")
	game.roaches[0].at = game.CENTRE
	_draw(game, ring)
	check(game.stunned > 0.0 and game.wraps == 1, "a roach inside spoils it")


func _draw(game, ring: Array[Vector2]) -> void:
	game.trail.clear()
	for point in ring: game.trail.append({"at": point, "born": game.clock})
	game._close(0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: pancake fold")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
