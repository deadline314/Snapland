extends "res://game/tests/arcade_round_test.gd"
const Driver = preload("res://game/minigames/arcade/stall_loadout_driver.gd")


class Pilot extends "res://game/tests/arcade_controls.gd":
	var _turn := 0
	var _column := 0
	var _seen := -1
	var _rest := 0.0

	func play(game) -> void:
		for id: StringName in pressed.keys(): button(game, id, false)
		if game.away or game.stunned > 0.0 or game.clock < _rest and game.clock > _rest - 1.0: return
		_rest = game.clock + 0.085
		var stamp: int = game.cargo.size() + game.trucks * 100 + game.mistakes * 10000
		if stamp != _seen:
			_seen = stamp
			if _plan(game) or (game.wave_left() < 1.4 and game.cargo.size() > 0):
				tap(game, &"action")
				return
		if game.wave_left() < 1.0 and game.cargo.size() > 0: tap(game, &"action")
		elif game.turn != _turn: tap(game, &"up")
		elif game.column < _column: tap(game, &"right")
		elif game.column > _column: tap(game, &"left")
		else: tap(game, &"down")

	## The lowest, flattest place; true when the truck should leave first.
	func _plan(game) -> bool:
		var best := 1e9
		var highest := 0
		for turn in 4:
			for column in game.WIDE - game.width(game.shape, turn) + 1:
				var row: int = game.rest_row(game.shape, turn, column)
				var price := 0.0
				var top := 0
				var cells: Array[Vector2i] = game.cells(game.shape, turn)
				for cell in cells:
					var place: Vector2i = cell + Vector2i(column, row)
					top = maxi(top, place.y)
					price += place.y * 2.0
					if place.y > 0 and not game.taken(place - Vector2i(0, 1)) and not cells.has(cell - Vector2i(0, 1)): price += 9.0
				price += top * 3.0
				if price < best:
					best = price
					_turn = turn
					_column = column
					highest = top
		return highest >= game.TALL

	func miss(game) -> void:
		button(game, &"down", not pressed.has(&"down"))


func _rules() -> void:
	for which in Driver.SHAPES.size():
		for turns in 4:
			var cells := Driver.cells(which, turns)
			check(cells.size() == (Driver.SHAPES[which] as Array).size() and cells.all(func(cell: Vector2i) -> bool: return cell.x >= 0 and cell.y >= 0), "a turned thing keeps its cells")
	var game := _opened()
	game.touched = true
	game.cargo.clear()
	var floor_cells: Array[Vector2i] = []
	for x in game.WIDE: floor_cells.append(Vector2i(x, 0))
	game.cargo.append({"shape": 4, "cells": floor_cells, "at": 0.0, "turn": 0, "from": 0})
	check(game.full_rows() == 1 and game.worth() == game.ROWS[1] + game.WIDE * game.CELL, "a full row is worth its bonus")
	check(game.rest_row(3, 0, 2) == 1, "things rest on what is already there")
	check(game.ROWS[4] > game.ROWS[1] * 4, "four rows at once pay more than four trips")
	game._drive()
	check(game.trucks == 1 and game.cargo.is_empty() and game.score == game.paid, "driving off banks the truck")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_rules()
	exercise(Driver, Pilot, "PASS: stall loadout")


func _opened(seed_value := 3) -> Driver:
	var game := Driver.new()
	game.round_seed = seed_value
	game.reset(false, "night")
	while game.stage != "play": game.step(0.02)
	return game
