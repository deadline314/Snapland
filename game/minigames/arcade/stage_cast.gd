extends RefCounted
## The painted people of the circus games (ART-137): the clown, the announcer and
## the actor who plays the king, plus the heads of the audience in the front row.
## One sheet and one clown for every game he is in. Packed by tools/art/pack_cast.py.

const Homecomers = preload("res://game/world/homecomers.gd")
const SHEET := "res://assets/minigames/cast/stage-cast"
## An audience head: screen pixels per sheet pixel, and the room each one takes.
const HEAD := 0.86
const SEAT := 74.0

static var _cells: Dictionary = {}
## Held here: the canvas does not keep a picture it has drawn.
static var _sheet: Texture2D
static var _heads: Array = []


## Draws `pose` with the soles at the origin of the canvas transform (moved by
## `at`); a standing figure is `tall` design pixels high. `top` and `end` keep only
## that share of the picture, measured from the head down.
static func draw(canvas: CanvasItem, pose: String, tall: float, tint := Color.WHITE, at := Vector2.ZERO, top := 0.0, end := 1.0) -> void:
	if _cells.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SHEET + ".json"))
		if parsed is Dictionary: _cells = parsed.get("cells", {})
		_sheet = load(SHEET + ".webp")
	if not _cells.has(pose):
		push_error("Stage cast has no pose named " + pose)
		return
	var cell: Array = _cells[pose]
	var size := tall / float(cell[5])
	var source := Rect2(cell[0], cell[1] + cell[3] * top, cell[2], cell[3] * (end - top))
	canvas.draw_texture_rect_region(_sheet, Rect2(at + Vector2(-float(cell[4]), float(cell[3]) * (top - 1.0)) * size, source.size * size), source, tint)


## The front row seen from behind: the heads of the island's visitors as dark
## shapes along the lower edge. `hop` is how high they bounce.
static func front_row(canvas: CanvasItem, tint: Color, time: float, hop := 2.0) -> void:
	if _heads.is_empty():
		var people: Dictionary = Homecomers.table().people
		for number in [3, 9, 0, 14, 6, 11]:
			for zone: String in people:
				var made := Homecomers.portrait("%s:%d" % [zone, number], "look")
				if not made.is_empty(): _heads.append(made)
	if _heads.is_empty(): return
	for seat in ceili(1280.0 / SEAT) + 1:
		var made: Array = _heads[seat * 7 % _heads.size()]
		var area: Rect2 = made[1]
		var shown := Vector2(area.size.x, minf(area.size.y, 96.0))
		var x := seat * SEAT + 9.0 * sin(seat * 5.1) - float(made[2]) * HEAD
		var y := 720.0 - 74.0 + 9.0 * sin(seat * 2.7) + hop * sin(time * 2.0 + seat * 1.3)
		canvas.draw_texture_rect_region(made[0], Rect2(x, y, shown.x * HEAD, shown.y * HEAD), Rect2(area.position, shown), tint)
