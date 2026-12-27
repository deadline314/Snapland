extends "res://game/minigames/party/party_round_view.gd"
## Rubber ducks on the harbour at sunset. They sit in the water, lean as far as they
## are rocked, and float upside down with somebody spluttering next to them.

const BACKDROP = preload("res://assets/minigames/harbor/swell_bg.webp")
const DUCK = preload("res://assets/ui/photo/extra_duck.webp")
const SEA = preload("res://assets/ui/photo/bg_harbor.webp")
## A crest of the painted sea, cut along its foam.
const CREST: PackedVector2Array = [Vector2(446, 694), Vector2(451, 680), Vector2(470, 672), Vector2(492, 678), Vector2(508, 692), Vector2(520, 706), Vector2(527, 722), Vector2(530, 742), Vector2(442, 742), Vector2(452, 726), Vector2(463, 712), Vector2(457, 699)]
const START_X := 130.0
const END_X := 840.0
## Every lane starts this much further right than the one in front of it, so that
## nobody sits behind somebody else.
const LEAN := 1.05
const FRONT := 678.0
const BOAT := 110.0
const FIGURE := 0.83
const BUOY := 18


func _lane(index: int) -> float:
	var count := round_state.seats.size()
	return FRONT - (count - 1 - index) * (72.0 if count > 2 else 100.0)


func _along(x: float, y: float) -> float: return lerpf(START_X, END_X, x / round_state.GOAL) + (FRONT - y) * LEAN


func _scene() -> void:
	draw_texture_rect(BACKDROP, Rect2(Vector2.ZERO, DESIGN), false)
	progress = ""
	for index in round_state.seats.size():
		var y := _lane(index)
		_boat(round_state.seats[index], Vector2(_along(round_state.rows[round_state.seats[index]].x, y), y))
		if round_state.wave >= 0.0: _swell(Vector2(_along(round_state.wave, y), y + 12.0), index)
	# After the ducks: the water they sit in is painted over what lies behind it.
	_finish_line()


## A string of life buoys across the water.
func _finish_line() -> void:
	var from := _lane(0) - 34.0
	var ends: Array[Vector2] = []
	for y: float in [from, 712.0]: ends.append(Vector2(_along(round_state.GOAL, y) + 120.0, y))
	Props.rope(self, ends[0], ends[1], 5.0)
	var count := maxi(2, roundi(ends[0].distance_to(ends[1]) / 66.0))
	for index in count + 1:
		var at := ends[0].lerp(ends[1], index / float(count))
		var bob := 0.0 if still else 3.0 * sin(age * 2.0 + index)
		Cast.Stamps.draw_stamp(self, BUOY, at + Vector2(0, bob), 46.0 + index * 3.0, 0.1 * sin(age + index) if not still else 0.0)


func _boat(seat: int, at: Vector2) -> void:
	var row: Dictionary = round_state.rows[seat]
	var bob := 0.0 if still else 3.0 * sin(age * 2.6 + seat * 1.7)
	at.y += bob
	Props.oval_shadow(self, at + Vector2(0, 6), Vector2(80, 14), 0.4, Color("#081a3c"))
	if row.state == "over": _overboard(seat, at, round_state.clock - row.at)
	else:
		var lean := 0.0 if still else sin(age * 15.0) * 0.3 * float(row.rock)
		var home: bool = row.state == "home"
		var seat_at := at + Vector2(-17, 0).rotated(lean)
		var which := &"up" if home else &"idle" if row.strokes == 0 else &"left" if row.strokes % 2 else &"right"
		Cast.stand(self, cast.pose(seat, which, "tongue" if home else "shocked" if row.rock > 0.72 else "plain"), seat_at, FIGURE, lean)
		_duck(at, lean, false)
		_mark_over(seat, at + Vector2(-17, -146).rotated(lean), 36.0)
		if row.speed > 1.0: _wake(at, row.speed)
	_waterline(at, 100.0 if row.state == "over" else 70.0)


## `over` is a duck with its feet in the air, if it had any.
func _duck(at: Vector2, lean: float, over: bool) -> void:
	var tall := BOAT * DUCK.get_height() / DUCK.get_width()
	draw_set_transform(at, lean, Vector2(-1, -1 if over else 1))
	draw_texture_rect(DUCK, Rect2(-BOAT * 0.5, -tall + 24.0 if not over else -tall * 0.62, BOAT, tall), false)
	draw_set_transform(Vector2.ZERO)


## The picture's own water over whatever is below the surface.
func _waterline(at: Vector2, deep: float) -> void:
	var wide := 76.0 if deep < 90.0 else 108.0
	var edge := PackedVector2Array()
	for step in 17:
		var x := at.x + wide * (step - 8.0) / 8.0
		edge.append(Vector2(x, at.y + 4.0 + 5.0 * absf(step - 8.0) / 8.0 + (0.0 if still else 2.4 * sin(age * 4.0 + x * 0.09))))
	edge.append(at + Vector2(wide, deep))
	edge.append(at + Vector2(-wide, deep))
	var cut := PackedVector2Array()
	for point in edge: cut.append((point / DESIGN).clamp(Vector2.ZERO, Vector2.ONE))
	draw_polygon(edge, PackedColorArray([Color.WHITE]), cut, BACKDROP) # flat: mark
	_foam(edge)


## Flat: particle
func _foam(edge: PackedVector2Array) -> void:
	for step in range(2, 15):
		var wide := 4.0 + 3.0 * absf(sin(step * 2.3 + (0.0 if still else age * 2.0)))
		draw_rect(Rect2(edge[step] - Vector2(wide, 1.5), Vector2(wide * 2.0, 3.0)), Color(0.85, 0.95, 1.0, 0.75))


## Flat: particle
func _wake(at: Vector2, speed: float) -> void:
	for index in int(speed * 2.0):
		var part := fposmod(age * 1.6 + index * 0.23, 1.0)
		var big := 5.0 * (1.0 - part)
		draw_rect(Rect2(at + Vector2(-70.0 - part * 60.0, -2.0 - 34.0 * sin(part * PI) + (index % 3) * 6.0), Vector2(big, big)), Color(0.88, 0.97, 1.0, 0.9))


func _overboard(seat: int, at: Vector2, since: float) -> void:
	var turn := 1.0 if still else clampf(since / 0.28, 0.0, 1.0)
	var climbs := clampf((since - round_state.OVER_SECONDS + 0.3) / 0.3, 0.0, 1.0)
	if turn < 1.0:
		_duck(at, turn * PI, false)
		Cast.stand(self, cast.pose(seat, &"up", "shocked"), at + Vector2(-30.0 - 60.0 * turn, -10.0 - 60.0 * sin(turn * PI)), FIGURE)
	else:
		_duck(at + Vector2(26, 0), 0.0 if still else 0.06 * sin(age * 5.0), true)
		# Only the head and two arms are above the water.
		var dip := 92.0 - 78.0 * climbs + (0.0 if still else 5.0 * sin(age * 9.0))
		Cast.stand(self, cast.pose(seat, &"up", "soaked"), at + Vector2(-56, dip), FIGURE)
	if turn >= 1.0: Cast.mark(self, seat, at + Vector2(26, -34), 40.0)
	if since < 0.7 and not still: _spray(at, since)


## Flat: particle
func _spray(from: Vector2, since: float) -> void:
	for index in 18:
		var way := Vector2.from_angle(-PI * (0.1 + 0.8 * index / 17.0))
		var at := from + way * (190.0 + 24.0 * (index % 4)) * since + Vector2(0, 520.0 * since * since)
		if at.y > from.y + 8.0: continue
		draw_rect(Rect2(at, Vector2.ONE * (9.0 - 6.0 * since)), Color("#e8f9ff") if index % 2 else Color("#7cc9ee"))


## The crest runs ahead of its own water.
func _swell(at: Vector2, index: int) -> void:
	var out := PackedVector2Array()
	var cut := PackedVector2Array()
	for point in CREST:
		out.append(at + (point - Vector2(486, 742)) * (0.92 + index * 0.06))
		cut.append(point / SEA.get_size())
	draw_polygon(out, PackedColorArray([Color(0.86, 0.9, 1.0)]), cut, SEA) # flat: mark
