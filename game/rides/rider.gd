extends Sprite3D
## Somebody painted who sits in a ride. The picture stands flat towards the lens
## while its seat rolls and pitches, so the car can never hide the legs by itself:
## in a seat with a bar the picture ends there, and whoever sits in it rises from
## behind the bar, or from behind the backrest when the seat looks away.
const HAND := 0.17
const NEAR := 0.06
## How far whoever sits in an open chair comes forward: past its arms and lap bar,
## and further when it looks away. With a flat lens nothing shifts, only the chair
## no longer cuts through a face.
const CLEAR := 0.45
const OPEN := 0.62

## The picture as it was dressed: its part of the sheet and where the feet are.
var _whole := Rect2()
var _foot := Vector2.ZERO
var _under := -1.0
## Metres a standing picture is taller below the belt than a sitting one.
var _sink := 0.0


func _init() -> void:
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Call after every change of picture.
func dressed(sink := 0.0) -> void:
	if not region_enabled:
		region_rect = Rect2(Vector2.ZERO, texture.get_size())
		region_enabled = true
	_whole = region_rect
	_foot = offset
	_under = -1.0
	_sink = sink


## The picture as it was dressed, before a bar hid its legs.
func whole() -> Rect2:
	return _whole


## Looks exactly like somebody else in the same seat, for a second lens.
func become(other: Sprite3D) -> void:
	texture = other.texture
	pixel_size = other.pixel_size
	flip_h = other.flip_h
	modulate = other.modulate
	material_override = other.material_override
	visible = other.visible
	if _whole == other._whole and _foot == other._foot and _sink == other._sink: return
	region_enabled = true
	region_rect = other._whole
	offset = other._foot
	_whole = other._whole
	_foot = other._foot
	_sink = other._sink
	_under = -1.0


## Hides everything lower than `metres` above the feet.
func _tuck(metres: float) -> void:
	if is_equal_approx(metres, _under): return
	_under = metres
	var below_feet := _whole.size.y * 0.5 - _foot.y
	var rows := clampf(roundf(metres / pixel_size + below_feet), 0.0, _whole.size.y - 8.0)
	region_rect = Rect2(_whole.position, Vector2(_whole.size.x, _whole.size.y - rows))
	offset = _foot + Vector2(0, rows * 0.5)


func face(lens: Camera3D) -> void:
	var seat := get_parent() as Node3D
	var back := lens.global_basis.z.normalized()
	var up := seat.global_basis.y.normalized()
	up -= back * up.dot(back)
	up = up.normalized() if up.length() > 0.2 else lens.global_basis.y.normalized()
	var origin := seat.global_position + back * HAND
	if seat.has_meta("open"): origin += back * lerpf(CLEAR, OPEN, smoothstep(0.45, -0.35, seat.global_basis.z.normalized().dot(back)))
	if seat.has_meta("bar"):
		var bar: Vector3 = seat.get_meta("bar")
		var rest: Vector3 = seat.get_meta("rest", bar)
		var sight := back if lens.projection == Camera3D.PROJECTION_ORTHOGONAL else (lens.global_position - seat.global_position).normalized()
		var edge := rest.lerp(bar, smoothstep(-0.3, 0.25, seat.global_basis.z.normalized().dot(sight)))
		# A child looks over the bar as well.
		var hidden := minf(edge.y, _whole.size.y * pixel_size * 0.5) + _sink
		_tuck(hidden)
		origin = seat.global_transform * edge + back * NEAR - up * hidden
	global_transform = Transform3D(Basis(up.cross(back), up, back), origin)
