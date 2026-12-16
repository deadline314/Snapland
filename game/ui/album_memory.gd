extends Control
## Borrow the already decoded photo while the book is hidden. No frame
## readback, second decode, viewport or archive write during a replay.
const DARKROOM := Color("#132631")
const EXPAND := 0.29
const DISSOLVE := 0.16

var _source: TextureRect
var _photo: Texture2D
var _motion: Tween
var _zoom := 0.0
var _opacity := 1.0
var _remote := false
var _still := false
var _returning := false


func begin(source: TextureRect, remote: bool, still: bool) -> void:
	name = "AlbumMemory"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_source = source
	_photo = source.texture if is_instance_valid(source) else null
	_remote = remote
	_still = still
	# During the expansion the original frame covers the live scene.
	# Afterwards a remote picture stays immediately behind the subtitles.
	z_index = 1100
	if _photo == null or _still:
		_show_scene()
		return
	_motion = create_tween()
	_motion.tween_method(_set_zoom, 0.0, 1.0, EXPAND).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not _remote:
		_motion.tween_method(_set_opacity, 1.0, 0.0, DISSOLVE)
	_motion.tween_callback(_show_scene)


func _show_scene() -> void:
	if _returning: return
	z_index = 0
	visible = _remote and _photo != null
	if not _still: _set_zoom(1.0)


func finish() -> void:
	if _returning: return
	_returning = true
	if _motion != null and _motion.is_valid(): _motion.kill()
	if _still or _photo == null or not is_instance_valid(_source):
		dispose()
		return
	visible = true
	z_index = 1100
	_opacity = 1.0
	queue_redraw()
	_motion = create_tween()
	_motion.tween_method(_set_zoom, _zoom, 0.0, EXPAND).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_method(_set_opacity, 1.0, 0.0, 0.09)
	_motion.tween_callback(dispose)


func dispose() -> void:
	if _motion != null and _motion.is_valid(): _motion.kill()
	hide()
	_photo = null
	_source = null
	queue_free()


func _set_zoom(amount: float) -> void:
	_zoom = amount
	queue_redraw()


func _set_opacity(amount: float) -> void:
	_opacity = amount
	queue_redraw()


static func fit_photo(frame: Rect2, photo: Vector2) -> Rect2:
	if photo.x <= 0 or photo.y <= 0: return frame
	var fitted := photo * minf(frame.size.x / photo.x, frame.size.y / photo.y)
	return Rect2(frame.get_center() - fitted * 0.5, fitted)


func _draw() -> void:
	if _photo == null or size.x <= 0.0 or size.y <= 0.0: return
	var canvas := Rect2(Vector2.ZERO, size)
	var full := fit_photo(canvas, _photo.get_size())
	var start := full
	if is_instance_valid(_source) and _source.size.x > 0.0 and _source.size.y > 0.0:
		var bounds := _source.get_global_rect()
		bounds.position -= global_position
		start = fit_photo(bounds, _photo.get_size())
	# Contain the full original for every aspect ratio. A reduced-motion
	# replay cuts to that framing, with no interpolation or moving border.
	var target := full if _still else Rect2(start.position.lerp(full.position, _zoom), start.size.lerp(full.size, _zoom))
	draw_rect(canvas, Color(DARKROOM, _opacity))
	if not _still and _zoom < 1.0:
		draw_rect(target.grow(4.0 * (1.0 - _zoom)), Color(Color("#fdf0d6"), _opacity))
	draw_texture_rect(_photo, target, false, Color(Color.WHITE, _opacity))
