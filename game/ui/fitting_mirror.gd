extends PanelContainer
## One opt-in clock for the fitting room. It requests the same pose keys as
## the walker, and keeps no textures for previous outfits or directions.
signal exposure_changed
const Steps = preload("res://game/world/boardwalk_steps.gd")
const Avatar = preload("res://game/world/avatar_renderer.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const ROOM := "res://assets/ui/pier-tailor.webp"
const SECONDS_PER_STRIDE := 1.04
const PLATFORM := 0.85
var exposure := -1
var playing := false
var _clock := 0.0
var _room: Texture2D
var _preview: TextureRect
var _balance := Vector2.ZERO


func mount(figure: TextureRect, path := ROOM) -> void:
	_preview = figure
	if ResourceLoader.exists(path):
		_room = load(path) as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(figure)
	sort_children.connect(_place)
	set_process(false)


func toggle() -> void:
	if exposure >= 0:
		stop()
		return
	_clock = 0.0
	exposure = 0
	playing = not Paper.reduced_motion()
	set_process(playing)
	exposure_changed.emit()


func step() -> void:
	playing = false
	set_process(false)
	exposure = (exposure + 1) % Steps.KEYS
	exposure_changed.emit()


func stop() -> void:
	playing = false
	set_process(false)
	if exposure < 0: return
	exposure = -1
	exposure_changed.emit()


func _process(delta: float) -> void:
	if not playing: return
	if Paper.reduced_motion() or not is_visible_in_tree():
		stop()
		return
	if not is_finite(delta) or delta <= 0.0: return
	_clock = fposmod(_clock + minf(delta, 0.1), SECONDS_PER_STRIDE)
	var sample := Steps.exposure(_clock, SECONDS_PER_STRIDE)
	if sample == exposure: return
	exposure = sample
	exposure_changed.emit()


func pose(image: Texture2D, balance := Vector2.ZERO) -> void:
	if image == null: return
	_preview.texture = image
	_balance = balance
	_place()


func _aperture() -> Rect2:
	var board := get_theme_stylebox("panel")
	return Rect2(board.get_offset(), size - board.get_minimum_size())


func _place() -> void:
	if not is_instance_valid(_preview) or _preview.texture == null: return
	var area := _aperture()
	if not area.has_area() or _preview.size.y < 1.0: return
	var canvas := Vector2(Avatar.CANVAS_SIZE)
	var unit := minf(_preview.size.x / canvas.x, _preview.size.y / canvas.y)
	# Keep the real source centered, with the foot row on the wooden dais.
	# Adjust uniformly about the top edge, never stretch the outfit.
	var foot := 0.5 * _preview.size.y + (Avatar.FEET_BASELINE - canvas.y * 0.5) * unit
	var fit := minf(1.0, PLATFORM * area.size.y / maxf(foot, 1.0))
	_preview.pivot_offset = Vector2(_preview.size.x * 0.5, 0.0)
	_preview.scale = Vector2.ONE * fit
	var origin := area.position + Vector2(0, PLATFORM * area.size.y - foot * fit)
	_preview.position = (origin + _balance * unit * fit).round()


func _draw() -> void:
	var area := _aperture()
	if not area.has_area(): return
	if _room != null:
		# Keep the fabric, measuring tape and hangers at the same aspect
		# when resizing. Only the empty planks in the middle can widen.
		var full := _room.get_size()
		var border := roundf(full.x * 0.26)
		var side := roundf(minf(area.size.x * 0.34, area.size.y * border / full.y))
		var source_x := [0.0, border, full.x - border, full.x]
		var dest_x := [0.0, side, area.size.x - side, area.size.x]
		for i in 3:
			var part := Rect2(source_x[i], 0, source_x[i + 1] - source_x[i], full.y)
			var span := Rect2(area.position.x + dest_x[i], area.position.y, dest_x[i + 1] - dest_x[i], area.size.y)
			draw_texture_rect_region(_room, span, part)
	else:
		draw_rect(area, Color("#b7cdbb"))
		draw_rect(Rect2(area.position + Vector2(0, area.size.y * 0.77), Vector2(area.size.x, area.size.y * 0.23)), Color("#c99a6a"))
	var center := area.position + area.size * Vector2(0.5, PLATFORM)
	draw_set_transform(center, 0.0, Vector2(1, 0.18))
	var radius := minf(area.size.x * 0.26, area.size.y * 0.19)
	for i in range(5):
		draw_circle(Vector2.ZERO, radius * (1.0 - 0.12 * i), Color(0.20, 0.08, 0.04, 0.10))
	draw_set_transform(Vector2.ZERO)
