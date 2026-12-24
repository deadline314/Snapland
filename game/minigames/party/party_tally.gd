extends RefCounted
## Points over the three games. The best of a game gets 3, then 2, 1 and 0; equal
## results share the better place. Whoever has most in the end won; a tie goes to
## the one with more games won, and if that is equal too, they win together.

const POINTS := [3, 2, 1, 0]

var points: Dictionary = {}
var firsts: Dictionary = {}
## Per game: rows as `add` returned them.
var games: Array = []


func _init(seats: Array[int] = []) -> void:
	for seat in seats:
		points[seat] = 0
		firsts[seat] = 0


## `scores`: seat -> number, more is better. Returns {seat, place, points, score}, best first.
func add(scores: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for seat: int in _sorted(points.keys(), func(seat: int) -> Array: return [float(scores.get(seat, 0.0))]):
		var score := float(scores.get(seat, 0.0))
		var place := rows.size()
		if place > 0 and is_equal_approx(rows[-1].score, score): place = rows[-1].place
		rows.append({"seat": seat, "place": place, "points": POINTS[place], "score": score})
	# Nobody did anything: nobody gets anything.
	if rows.all(func(row: Dictionary) -> bool: return row.score <= 0.0):
		for row in rows: row.points = 0
	for row in rows:
		points[row.seat] += row.points
		if row.place == 0 and row.points > 0: firsts[row.seat] += 1
	games.append(rows)
	return rows


## {seat, place, points}, best first.
func standings() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for seat: int in _sorted(points.keys(), func(seat: int) -> Array: return [points[seat], firsts[seat]]):
		var place := rows.size()
		if place > 0 and points[rows[-1].seat] == points[seat] and firsts[rows[-1].seat] == firsts[seat]: place = rows[-1].place
		rows.append({"seat": seat, "place": place, "points": points[seat]})
	return rows


func winners() -> Array[int]:
	var found: Array[int] = []
	for row in standings():
		if row.place == 0: found.append(row.seat)
	return found


static func _sorted(seats: Array, worth: Callable) -> Array:
	var order := seats.duplicate()
	order.sort_custom(func(a: int, b: int) -> bool:
		var left: Array = worth.call(a)
		var right: Array = worth.call(b)
		for index in left.size():
			if not is_equal_approx(left[index], right[index]): return left[index] > right[index]
		return a < b)
	return order
