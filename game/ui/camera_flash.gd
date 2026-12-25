extends RefCounted
## The white of a camera flash over a whole picture. This game takes photos all day,
## so everything that turns the picture white does it here, and one setting makes all
## of it gentle: then only the edge of the picture lights up and the middle stays as
## it is. tests/test_camera_flash.py looks for flashes that go around this.

const Paper = preload("res://game/ui/paper_ui.gd")
const LIGHT := Color(1.0, 0.98, 0.94)
## How bright the edge gets, and how far in it reaches, as a share of the short side.
const EDGE := 0.62
const REACH := 0.13

static var _soft := false


## Main hands over the saved setting.
static func set_soft(enabled: bool) -> void:
	_soft = enabled


## `calm` is what a game or a page knows itself about reduced motion.
static func soft(calm := false) -> bool:
	return _soft or calm or Paper.reduced_motion()


## How white the middle may become; what a shader that covers the screen asks for.
static func wash(strength: float, calm := false) -> float:
	return 0.0 if soft(calm) else clampf(strength, 0.0, 1.0)


## How white the edge becomes instead.
static func edge(strength: float, calm := false) -> float:
	return clampf(strength, 0.0, 1.0) * EDGE if soft(calm) else 0.0


## `strength` falls from 1 to 0 while the flash fades.
static func draw(canvas: CanvasItem, area: Rect2, strength: float, calm := false, tint := LIGHT) -> void:
	if strength <= 0.0 or not area.has_area(): return
	if not soft(calm):
		canvas.draw_rect(area, Color(tint, clampf(strength, 0.0, 1.0))) # flat: glow
		return
	var inner := area.grow(-minf(area.size.x, area.size.y) * REACH)
	var lit := Color(tint, edge(strength, calm))
	var gone := Color(tint, 0.0)
	var out := [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	var into := [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]
	for side in 4:
		var next := (side + 1) % 4
		canvas.draw_polygon(PackedVector2Array([out[side], out[next], into[next], into[side]]), PackedColorArray([lit, lit, gone, gone])) # flat: glow


## A flash over a whole page that fades and takes itself away.
static func burst(home: Node, seconds: float) -> void:
	var cover := Control.new()
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.set_meta("strength", 1.0)
	cover.draw.connect(func() -> void: draw(cover, Rect2(Vector2.ZERO, cover.size), float(cover.get_meta("strength"))))
	home.add_child(cover)
	var fade := cover.create_tween()
	fade.tween_method(func(share: float) -> void:
		cover.set_meta("strength", share)
		cover.queue_redraw(), 1.0, 0.0, seconds)
	fade.tween_callback(cover.queue_free)
