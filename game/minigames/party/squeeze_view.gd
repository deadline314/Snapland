extends "res://game/minigames/party/party_round_view.gd"
## A platform in the ring, a viewfinder that wanders over it, and the print of
## what it really caught: whole people, half faces, or nobody at all.

const BACKDROP = preload("res://assets/minigames/backdrops/sets/circus-ring.webp")
const FLOOR := 566.0
const FIGURE := 1.32
const LENS := Vector2(292, 604)


## The print. A child of its own because only a node can cut off what sticks out.
class Print extends Control:
	var view: Control
	var picture: Dictionary = {}

	func _init() -> void:
		clip_contents = true
		mouse_filter = MOUSE_FILTER_IGNORE
		texture_filter = TEXTURE_FILTER_LINEAR

	func _draw() -> void:
		if not picture.is_empty(): view.paint_print(self, picture)

var _print: Print


func _bound() -> void:
	_print = Print.new()
	_print.view = self
	_print.hide()
	add_child(_print)


func _scene() -> void:
	draw_texture_rect(BACKDROP, Rect2(Vector2.ZERO, DESIGN), false, Color(1.25, 1.16, 1.2))
	progress = "第 %d 張，一共 %d 張" % [round_state.shot + 1, round_state.SHOTS]
	for seat in round_state.seats:
		if round_state.rows[seat].fall > 0.0: _falling(seat, round_state.rows[seat])
	_boards()
	for seat in round_state.seats:
		if round_state.rows[seat].fall <= 0.0: _person(seat, round_state.rows[seat])
	_result()


## Planks on top, a velvet skirt with a gold hem below.
func _boards() -> void:
	var from: float = round_state.EDGE.x - 24.0
	var wide: float = round_state.EDGE.y - round_state.EDGE.x + 48.0
	Props.surface(self, Rect2(from + 16, FLOOR + 14, wide - 32, 112), "velvet", Color("#8a2440"), Color("#e0a94a"))
	Props.surface(self, Rect2(from, FLOOR - 12, wide, 34), "planks", Color("#b9793f"))
	Props.surface(self, Rect2(from, FLOOR + 20, wide, 8), "pole", Color("#c9953e"))
	for index in 9: Cast.Stamps.draw_stamp(self, 1, Vector2(from + 70 + index * (wide - 140) / 8.0, FLOOR + 74), 34, 0.1 * (1 if index % 2 else -1))


func _person(seat: int, row: Dictionary) -> void:
	var feet := Vector2(row.x, FLOOR + hop(seat))
	Props.contact_shadow(self, Vector2(row.x, FLOOR), 110.0)
	ring(seat, Vector2(row.x, FLOOR), 48.0)
	Cast.stand(self, _figure(seat, row), feet, FIGURE, _lean(row))
	tag(seat, feet, FIGURE, 186.0)


func _figure(seat: int, row: Dictionary) -> Texture2D:
	if round_state.stage == "show":
		return cast.pose(seat, &"up" if row.inside else &"idle", "tongue" if row.middle else "plain" if row.inside else "sorry")
	if row.stun > 0.0: return cast.pose(seat, &"up", "shocked")
	if row.shove > 0.0: return cast.pose(seat, &"left" if row.face < 0 else &"right", "stinky")
	if absf(row.v) < 30.0: return cast.pose(seat, &"idle", "plain")
	return cast.walk(seat, absf(row.x) if row.v > 0.0 else 4000.0 - row.x, FIGURE, false, row.v < 0.0)


func _lean(row: Dictionary) -> float:
	if still: return 0.0
	if row.shove > 0.0: return 0.22 * row.face
	if row.stun > 0.0: return signf(row.v) * 0.5 * row.stun / round_state.STUN
	return 0.0


## Over the edge head first, and with a big jump back up at the end.
func _falling(seat: int, row: Dictionary) -> void:
	var gone: float = round_state.FALL_SECONDS - row.fall
	var edge: float = round_state.EDGE.x if row.side < 0 else round_state.EDGE.y
	if row.fall < 0.34:
		var part: float = 1.0 - row.fall / 0.34
		Cast.stand(self, cast.pose(seat, &"up", "plain"), Vector2(edge + row.side * lerpf(70.0, -46.0, part), lerpf(860.0, FLOOR, part) - 110.0 * sin(part * PI)), FIGURE)
	elif gone < 0.6:
		Cast.stand(self, cast.pose(seat, &"up", "shocked"), Vector2(edge + row.side * (30.0 + gone * 110.0), FLOOR + gone * gone * 900.0), FIGURE, row.side * gone * 5.0, Vector2.ONE, Color.WHITE, true)


## Flat: mark
func _finder(area: Rect2, tone: Color) -> void:
	for corner in 4:
		var side := Vector2(corner % 2, corner >> 1)
		var at := area.position + area.size * side
		var way := Vector2(1.0 - 2.0 * side.x, 1.0 - 2.0 * side.y)
		for layer: Array in [[Color("#1a0f16"), 13.0], [tone, 7.0]]:
			draw_line(at - Vector2(way.x * 3.5, 0), at + Vector2(46.0 * way.x, 0), layer[0], layer[1])
			draw_line(at - Vector2(0, way.y * 3.5), at + Vector2(0, 46.0 * way.y), layer[0], layer[1])


## Flat: shadow
func _outside(area: Rect2) -> void:
	var shade := Color(0.05, 0.02, 0.08, 0.38)
	draw_rect(Rect2(0, 0, area.position.x, DESIGN.y), shade)
	draw_rect(Rect2(area.end.x, 0, DESIGN.x - area.end.x, DESIGN.y), shade)


func _result() -> void:
	var half: float = round_state.view_half
	var area := Rect2(round_state.view_x - half, LENS.x, half * 2.0, LENS.y - LENS.x)
	var shown: float = round_state.stage_time if round_state.stage == "show" else -1.0
	_print.visible = shown > 0.18 and not round_state.pictures.is_empty()
	if shown < 0.0:
		if round_state.phase != "play": return
		var left: float = round_state.COUNT - round_state.stage_time
		_outside(area)
		_finder(area, Color("#ff5f5f") if left < 1.0 and fposmod(left, 0.3) < 0.15 else Color("#fff4e6"))
		if left < 3.0: Caption.draw(self, Vector2(area.get_center().x, 250), str(ceili(left)), 84, true, fposmod(3.0 - left, 1.0), still)
		return
	_finder(area, Color("#fff4e6"))
	if _print.visible: _hang_print(shown - 0.18)
	flash(1.0 - shown * 3.2)


## Flat: mark
func _hang_print(since: float) -> void:
	var picture: Dictionary = round_state.pictures[-1]
	var tall := 262.0
	var wide: float = tall * picture.half * 2.0 / (LENS.y - LENS.x)
	var slide := 1.0 if still else 1.0 - pow(1.0 - clampf(since * 4.0, 0.0, 1.0), 3.0)
	# On the side with more room, so that it does not cover the people.
	var middle := 300.0 if picture.x > 640.0 else 980.0
	var at := Vector2(middle - wide * 0.5, lerpf(-400.0, 160.0, slide))
	draw_rect(Rect2(at + Vector2(-10, -6), Vector2(wide + 28, tall + 72)), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(at - Vector2(14, 14), Vector2(wide + 28, tall + 72)), Paper.TICKET)
	Kit.tape(self, at + Vector2(wide * 0.5, -14), 90, -0.04, Color("#ea8a55"))
	_print.position = at
	_print.size = Vector2(wide, tall)
	_print.picture = picture
	_print.queue_redraw()
	var text: String = "沒有人" if picture.middle < 0 else "%s站中間" % Cast.title(picture.middle)
	words(text, at + Vector2(-30, tall + 38), 26, INK if picture.middle < 0 else Cast.deep(picture.middle), wide + 60, HORIZONTAL_ALIGNMENT_CENTER)


## Called by the print: the same scene, cut to what the lens saw.
func paint_print(canvas: CanvasItem, picture: Dictionary) -> void:
	var zoom: float = _print.size.y / (LENS.y - LENS.x)
	var corner := Vector2(picture.x - picture.half, LENS.x)
	canvas.draw_texture_rect(BACKDROP, Rect2(-corner * zoom, DESIGN * zoom), false, Color(1.5, 1.4, 1.45))
	Props.surface(canvas, Rect2((round_state.EDGE.x - 24.0 - corner.x) * zoom, (FLOOR - 12 - corner.y) * zoom, (round_state.EDGE.y - round_state.EDGE.x + 48.0) * zoom, 60), "planks", Color("#b9793f"))
	for one: Dictionary in picture.people:
		var inside: bool = one.seat in picture.inside
		var which := &"up" if one.stun or one.seat == picture.middle else &"idle"
		Cast.stand(canvas, cast.pose(one.seat, which, "shocked" if one.stun else "tongue" if one.seat == picture.middle else "plain" if inside else "shocked"), (Vector2(one.x, FLOOR) - corner) * zoom, FIGURE * zoom)
