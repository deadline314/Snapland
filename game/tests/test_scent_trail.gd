extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/scent_trail_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	## Walks between the stalls the way the smoke came; the smell only tells it which one.
	const CELL := 22.0
	var _grid := AStarGrid2D.new()

	func _init() -> void:
		_grid.region = Rect2i(0, 0, 58, 32)
		_grid.cell_size = Vector2(CELL, CELL)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		for x in 58:
			for y in 32:
				var spot := Vector2(x, y) * CELL
				var shut := not Driver.FIELD.has_point(spot)
				for index in Driver.PLACES.size(): shut = shut or Driver._to_stall(spot, index) < Driver.BODY + 7.0
				_grid.set_point_solid(Vector2i(x, y), shut)

	func _toward(game, index: int) -> Vector2:
		var goal: Vector2 = game.PLACES[index] + Vector2(0, 56)
		var from := _free(game.player)
		var to := _free(goal)
		var way := _grid.get_point_path(from, to)
		for spot in way:
			if spot.distance_to(game.player) > 15.0 and (spot != way[0] or way.size() < 2): return spot - game.player
		return goal - game.player

	func _free(spot: Vector2) -> Vector2i:
		var best := Vector2i.ZERO
		var near := 1e9
		for x in range(int(spot.x / CELL) - 2, int(spot.x / CELL) + 4):
			for y in range(int(spot.y / CELL) - 2, int(spot.y / CELL) + 4):
				var cell := Vector2i(x, y)
				if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell): continue
				var far := (Vector2(cell) * CELL).distance_to(spot)
				if far < near:
					near = far
					best = cell
		return best

	func play(game) -> void:
		button(game, &"action", false)
		if game.near_door == game.target and game.stunned <= 0.0:
			_move(game, Vector2.ZERO)
			button(game, &"action", true)
			return
		_move(game, _toward(game, game.target))

	func _move(game, to: Vector2) -> void:
		button(game, &"left", to.x < -5.0)
		button(game, &"right", to.x > 5.0)
		button(game, &"up", to.y < -5.0)
		button(game, &"down", to.y > 5.0)

	func miss(game) -> void:
		button(game, &"action", false)
		var door := 5 if game.target != 5 else 4
		if game.near_door >= 0 and game.near_door != game.target:
			_move(game, Vector2.ZERO)
			button(game, &"action", true)
		else: _move(game, _toward(game, door))


func _rules() -> void:
	var game := _opened()
	game.touched = true
	var food := 0
	for puff in game.puffs: food += int(puff.kind == "food")
	check(food > 20, "the street already smells of cooking")
	game.player = game.PLACES[game.target] + Vector2(0, 60)
	game._play(0.01)
	check(game.near_door >= 0 and game.PLACES[game.near_door].distance_to(game.player) < 90.0, "a stall in reach can be knocked on")
	game.near_door = game.target
	var old: int = game.target
	game._push(&"action")
	check(game.found == 1 and game.score >= game.FOUND and game.target != old, "the right stall pays and the next one is elsewhere")
	game.near_door = (game.target + 1) % game.PLACES.size()
	game._push(&"action")
	check(game.mistakes == 1 and game.stunned > 0.0, "the wrong door opens on somebody")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: scent trail")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
