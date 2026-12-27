extends "res://game/minigames/party/party_round_view.gd"
## The sweet factory drops its goods. Towers on people's heads swing after them when
## they run, and a lump of iron comes down in the prettiest wrapper of all.

const BACKDROP = preload("res://assets/minigames/candy/mould_bg.webp")
const IRON = preload("res://assets/minigames/candy/weight_wrapped.webp")
const BISCUIT = preload("res://assets/minigames/candy/biscuit_big.webp")
const SANDWICH = preload("res://assets/minigames/candy/sandwich.webp")
const CREAM = preload("res://assets/minigames/candy/cream.webp")
const STAMPS = preload("res://assets/ui/photo/st_sea.webp")
## The doughnut out of its white sticker edge.
const DOUGHNUT := Rect2(338, 499, 123, 121)
const FIGURE := 1.26
## Picture, part of it, size on the head.
var _kinds: Array[Array] = [
	[BISCUIT, Rect2(Vector2.ZERO, BISCUIT.get_size()), Vector2(92, 46)],
	[STAMPS, DOUGHNUT, Vector2(88, 48)],
	[SANDWICH, Rect2(Vector2.ZERO, SANDWICH.get_size()), Vector2(82, 52)],
	[CREAM, Rect2(Vector2.ZERO, CREAM.get_size()), Vector2(84, 48)],
]


func _scene() -> void:
	draw_texture_rect(BACKDROP, Rect2(Vector2.ZERO, DESIGN), false)
	progress = "還有 %d 秒" % ceili(maxf(0.0, round_state.SECONDS - round_state.play_time))
	for piece: Dictionary in round_state.falling: _landing(piece)
	for seat in round_state.seats: _person(seat, round_state.rows[seat])
	for piece: Dictionary in round_state.falling: _piece(piece)
	for spill: Dictionary in round_state.spills: _spill(spill, round_state.clock - spill.at)


func _feet(seat: int) -> Vector2:
	# One behind the other when they meet, so that everybody can still be seen.
	return Vector2(round_state.rows[seat].x, round_state.FLOOR + (round_state.seats.find(seat) - 1.5) * 9.0)


## Where something is going to land.
func _landing(piece: Dictionary) -> void:
	if piece.out >= 0.0: return
	var near := clampf(piece.y / round_state.FLOOR, 0.0, 1.0)
	Props.oval_shadow(self, Vector2(piece.x, round_state.FLOOR + 4), Vector2(lerpf(18.0, 50.0, near), 11), lerpf(0.12, 0.5, near) * (1.5 if piece.kind < 0 else 1.0))


func _piece(piece: Dictionary) -> void:
	var since: float = round_state.clock - piece.out if piece.out >= 0.0 else -1.0
	var fade := clampf((0.7 - since) * 3.0, 0.0, 1.0) if since >= 0.0 else 1.0
	if piece.kind < 0:
		draw_texture_rect(IRON, Rect2(piece.x - 58, piece.y - 92, 116, 95), false, Color(1, 1, 1, fade))
		if since >= 0.0: Props.dust_puffs(self, Vector2(piece.x, piece.y), since, 90.0)
		return
	var row: Array = _kinds[piece.kind]
	_sweet(row, Vector2(piece.x, piece.y - row[2].y * 0.5), fade)


func _person(seat: int, row: Dictionary) -> void:
	var feet := _feet(seat) + Vector2(0, hop(seat))
	Props.contact_shadow(self, _feet(seat), 108.0)
	ring(seat, _feet(seat), 50.0)
	var art := cast.pose(seat, &"idle", "plain")
	if row.stun > 0.0: art = cast.pose(seat, &"idle", "stinky")
	elif round_state.phase in ["closing", "over"]: art = cast.pose(seat, &"idle", "tongue" if row.stack.size() > 0 else "sorry")
	elif absf(row.v) > 30.0: art = cast.walk(seat, row.x if row.v > 0.0 else 8000.0 - row.x, FIGURE, false, row.v < 0.0)
	elif round_state.clock - row.got < 0.25: art = cast.pose(seat, &"idle", "tongue")
	Cast.stand(self, art, feet, FIGURE)
	var head := feet + Vector2(0, -round_state.HEAD + 6.0)
	for index in row.stack.size(): _layer(row.stack[index], head + Vector2(_sway(row, index), -index * round_state.PIECE), index)
	tag(seat, head + Vector2(_sway(row, row.stack.size()), -row.stack.size() * round_state.PIECE + 6.0), 1.0, 40.0)


## The top of a tower lags behind the boots.
func _sway(row: Dictionary, index: int) -> float:
	var wobble := 0.0 if still else sin(age * 5.0 + index * 0.35) * 0.35 * index
	return -row.v * 0.00035 * pow(index, 1.45) + wobble


func _layer(kind: int, at: Vector2, index: int) -> void:
	var row: Array = _kinds[kind]
	_sweet(row, at + Vector2(3.0 * sin(index * 2.1), -row[2].y * 0.12))


## The doughnut is cut round, out of its sticker; the others are pictures already.
func _sweet(row: Array, middle: Vector2, fade := 1.0) -> void:
	if row[0] != STAMPS:
		draw_texture_rect_region(row[0], Rect2(middle - row[2] * 0.5, row[2]), row[1], Color(1, 1, 1, fade))
		return
	var edge := PackedVector2Array()
	var cut := PackedVector2Array()
	for step in 24:
		var way := Vector2.from_angle(step * TAU / 24.0) * 0.5
		edge.append(middle + way * row[2])
		cut.append((row[1].get_center() + way * row[1].size) / STAMPS.get_size())
	draw_polygon(edge, PackedColorArray([Color(1, 1, 1, fade)]), cut, STAMPS) # flat: mark


## Half a tower in the air, piece by piece, and the iron rolls off.
func _spill(spill: Dictionary, since: float) -> void:
	for index in spill.kinds.size():
		var row: Array = _kinds[spill.kinds[index]]
		var way: float = (-1.0 if index % 2 else 1.0) * (120.0 + 37.0 * (index % 5))
		var at := Vector2(spill.x + way * since, spill.y + index * 6.0 - 330.0 * since + 900.0 * since * since)
		_sweet(row, at, clampf((1.4 - since) * 3.0, 0.0, 1.0))
	var iron := Vector2(spill.x + 130.0 * since, minf(round_state.FLOOR, _feet(spill.seat).y - round_state.HEAD + 760.0 * since * since - 160.0 * since))
	draw_texture_rect(IRON, Rect2(iron - Vector2(58, 92), Vector2(116, 95)), false, Color(1, 1, 1, clampf((1.4 - since) * 3.0, 0.0, 1.0)))
