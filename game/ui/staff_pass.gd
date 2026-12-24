extends Control
## The staff pass out of the letter, big on the screen: the player's own face, a job
## title somebody has scratched away, and a date from seven years ago.
const Paper := preload("res://game/ui/paper_ui.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const SHAPE := 1.56
const BAND := Color("#7c2d38")
const WORN := Color("#d9cdb4")
const SCRATCHES := 9
## The part of a standing doll that belongs in the photo: hair to shoulders.
const BUST := 0.56
const SOLID := 0.6
const LOOK := 3

var _face: Texture2D
var _source := Rect2()


func _init() -> void:
	name = "StaffPass"
	mouse_filter = MOUSE_FILTER_IGNORE


func open(appearance: Dictionary, equipped: Dictionary) -> void:
	_face = Poses.texture("plain", appearance, equipped)
	_source = _bust(_face)
	if _source.size.x < 1.0: _face = null


## Some dolls have fine dust at the edge of the sheet, so only solid paint counts.
static func _bust(doll: Texture2D) -> Rect2:
	var image := doll.get_image() if doll != null else null
	if image == null or image.is_empty(): return Rect2()
	if image.is_compressed() and image.decompress() != OK: return Rect2()
	var body := Rect2()
	for y in range(0, image.get_height(), LOOK):
		var first := -1
		var last := -1
		for x in range(0, image.get_width(), LOOK):
			if image.get_pixel(x, y).a < SOLID: continue
			if first < 0: first = x
			last = x
		if last - first < LOOK * 3: continue
		var row := Rect2(first, y, last - first, LOOK)
		body = row if not body.has_area() else body.merge(row)
	return Rect2(body.position, Vector2(body.size.x, body.size.y * BUST))


## `share` 0..1: from below the screen to the left of whoever is talking.
func place(screen: Vector2, share: float) -> void:
	size = Vector2(screen.y * 0.46 * SHAPE, screen.y * 0.46)
	pivot_offset = size * 0.5
	var at := 1.0 - (1.0 - share) * (1.0 - share)
	position = Vector2(screen.x * 0.36 - size.x * 0.5, lerpf(screen.y * 1.05, screen.y * 0.19, at))
	rotation = lerpf(0.12, -0.03, at)
	queue_redraw()


func _draw() -> void:
	var unit := size.y / 100.0
	var card := StyleBoxFlat.new()
	card.bg_color = Paper.TICKET
	card.set_corner_radius_all(int(5.0 * unit))
	card.set_border_width_all(maxi(1, int(0.7 * unit)))
	card.border_color = WORN.darkened(0.25)
	card.shadow_color = Color(0.03, 0.02, 0.02, 0.42)
	card.shadow_size = int(4.0 * unit)
	card.shadow_offset = Vector2(1.5, 2.5) * unit
	card.anti_aliasing_size = 1.2
	draw_style_box(card, Rect2(Vector2.ZERO, size))
	_band(unit)
	var photo := Rect2(7.0 * unit, 29.0 * unit, 45.0 * unit, 60.0 * unit)
	draw_rect(photo.grow(1.6 * unit), Color.WHITE)
	draw_rect(photo, Color("#8fb3bd"))
	if _face != null:
		var fit := minf(photo.size.x * 0.98 / _source.size.x, photo.size.y * 0.94 / _source.size.y)
		var extent := _source.size * fit
		draw_texture_rect_region(_face, Rect2(photo.get_center().x - extent.x * 0.5, photo.end.y - extent.y, extent.x, extent.y), _source)
	var left := 62.0 * unit
	var type := int(9.4 * unit)
	var small := int(6.4 * unit)
	draw_string(Paper.font(), Vector2(left, 40.0 * unit), "職稱", HORIZONTAL_ALIGNMENT_LEFT, -1, small, Paper.INK.lightened(0.3))
	draw_string(Paper.display_font(), Vector2(left + 52.0 * unit, 53.0 * unit), "班", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.0 * unit), Paper.INK)
	_scratches(Rect2(left, 43.0 * unit, 49.0 * unit, 11.0 * unit), unit)
	draw_line(Vector2(left, 57.0 * unit), Vector2(size.x - 9.0 * unit, 57.0 * unit), WORN.darkened(0.2), maxf(1.0, 0.5 * unit), true)
	draw_string(Paper.font(), Vector2(left, 69.0 * unit), "發證日期", HORIZONTAL_ALIGNMENT_LEFT, -1, small, Paper.INK.lightened(0.3))
	draw_string(Paper.display_font(), Vector2(left, 82.0 * unit), "七年前", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.0 * unit), Paper.GOLD.darkened(0.2))
	# An old card out of a pocket: worn along the fold.
	draw_line(Vector2(0.8 * unit, 24.0 * unit), Vector2(size.x - 0.8 * unit, 25.4 * unit), Color(1, 1, 1, 0.32), maxf(1.0, 0.45 * unit), true)
	draw_line(Vector2(size.x * 0.86, 1.0 * unit), Vector2(size.x - 1.0 * unit, 17.0 * unit), Color(0.3, 0.2, 0.12, 0.25), maxf(1.0, 0.5 * unit), true)
	draw_string(Paper.numeral_font(), Vector2(size.x - 36.0 * unit, 93.0 * unit), "SNAPLAND", HORIZONTAL_ALIGNMENT_LEFT, -1, int(5.6 * unit), Paper.INK.lightened(0.45), 0)
	draw_set_transform(Vector2.ZERO)


func _band(unit: float) -> void:
	var band := StyleBoxFlat.new()
	band.bg_color = BAND
	band.corner_radius_top_left = int(4.4 * unit)
	band.corner_radius_top_right = int(4.4 * unit)
	draw_style_box(band, Rect2(0.7 * unit, 0.7 * unit, size.x - 1.4 * unit, 21.0 * unit))
	draw_string(Paper.display_font(), Vector2(8.0 * unit, 16.0 * unit), "員工證", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.5 * unit), Paper.TICKET)
	var hole := StyleBoxFlat.new()
	hole.bg_color = Color("#1b1518")
	hole.set_corner_radius_all(int(2.2 * unit))
	draw_style_box(hole, Rect2(size.x * 0.5 - 7.0 * unit, 5.0 * unit, 14.0 * unit, 4.2 * unit))


## Somebody took a key to the job title.
func _scratches(area: Rect2, unit: float) -> void:
	var hand := RandomNumberGenerator.new()
	hand.seed = 7
	for index in SCRATCHES:
		var y := area.position.y + area.size.y * (index + 0.5) / SCRATCHES
		var tilt := hand.randf_range(-2.6, 2.6) * unit
		var points := PackedVector2Array()
		for step in 7: points.append(Vector2(area.position.x + area.size.x * step / 6.0 + hand.randf_range(-1.0, 1.0) * unit, y + tilt * (step / 3.0 - 1.0) + hand.randf_range(-0.5, 0.5) * unit))
		draw_polyline(points, (Paper.INK if index % 3 == 0 else WORN.darkened(0.12 + 0.05 * (index % 4))), hand.randf_range(0.5, 1.7) * unit, true)
