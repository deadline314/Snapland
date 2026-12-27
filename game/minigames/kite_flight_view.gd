extends Control
class_name KiteFlightView

## A 2.5D side profile: the kite crosses a readable ring plane above a layered cliff.
const DESIGN_SIZE := Vector2(1280.0, 720.0)
const FIELD_RECT := Rect2(80.0, 155.0, 1110.0, 470.0)
const HUD_RECT := Rect2(34.0, 18.0, 1212.0, 112.0)
const KITE_SCREEN_X := 360.0
const WORLD_X_SCALE := 0.32
const HEIGHT_TOP := 200.0
const HEIGHT_BOTTOM := 535.0
const HEIGHT_WORLD_MIN := 110.0
const HEIGHT_WORLD_MAX := 650.0
const RING_WORLD_X := [520.0, 1040.0, 1560.0, 2080.0, 2600.0]
const RING_WORLD_HEIGHT := [390.0, 285.0, 430.0, 315.0, 405.0]
const EMPTY_MARKERS: Array = []
const RING_HALF_HEIGHT := 45.0
const RING_HALF_DEPTH := 18.0
const CENTER_ZONE_HALF_HEIGHT := 15.0
const GEOMETRY_REVISION := 4
const STREAMER_START_X: Array[float] = [154.0, 555.0, 947.0]
const STREAMER_LENGTH: Array[float] = [188.0, 214.0, 176.0]
const STREAMER_BASE_Y: Array[float] = [244.0, 299.0, 255.0]
const PhotoSheet = preload("res://game/ui/photo_sheet.gd")
const Feel := preload("res://game/ui/minigame_feel.gd")
const FontProfiles = preload("res://game/ui/font_profiles.gd")
const Props = preload("res://game/ui/pixel_props.gd")
const Stage = preload("res://game/minigames/stage_kit.gd")
const SHELF_RECT := Rect2(80.0, 637.0, 1120.0, 71.0)
const SHELF_HELP := "↑↓調角度　短按衝刺　線太緊就收線　遇到↑氣流會升高\n一共五個風環，走正中間最穩"
## Cliff texture scale: one rock-grain tile per this many design pixels.

const INK := Color("#263f50")
const SEA_GLASS := Color("#4b8985")
const CORAL := Color("#c86d60")
const OCHRE := Color("#a97848")
const PAPER := Color("#ead9b7")
const CREAM := Color("#f7efd9")
const DEEP := Color("#1e3b4a")
const TIDAL := Color("#7db7ac")

## The interface is drawn on a sheet that photos leave out (photo_sheet.gd).
var pen: CanvasItem = self
var _sheet := PhotoSheet.over(self, _paint_sheet)
var _snapshot: Dictionary = {}
var _phase := "playing"
var _time_phase := "noon"
var _reduced_motion := false
var _elapsed := 0.0
var _camera_x := 120.0
var _kite_height := 380.0
var _kite_velocity := 0.0
var _actual_wind := 0.0
var _forecast_wind := 0.0
var _forecast_seconds := 1.25
var _tension := 0.22
var _tension_warning := false
var _tension_risk := 0.0
var _rescues_used := 0
var _next_ring := 0
var _ring_heights: Array = RING_WORLD_HEIGHT
var _event_markers: Array = []
var _event := ""
var _geometry_revision := -1
var _wind_streamers: Array[PackedVector2Array] = []
var _beacon_pennant := PackedVector2Array()
var _kite_body := PackedVector2Array()
var _kite_panel_left := PackedVector2Array()
var _kite_panel_right := PackedVector2Array()
var _kite_panel_top := PackedVector2Array()
var _kite_shadow := PackedVector2Array()
var _tail_flags: Array[PackedVector2Array] = []
var _tether_points := PackedVector2Array()
var _bridle_line := PackedVector2Array()
var _spool_disc := PackedVector2Array()
var _spool_ring := PackedVector2Array()
var _kite_bounds := Rect2()
var _warning_triangle := PackedVector2Array()
var _kite_center := Vector2(KITE_SCREEN_X, 380.0)
var _kite_roll := 0.0
var _shadow_center := Vector2(420.0, 595.0)
var _light_center := Vector2(1060.0, 206.0)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = DESIGN_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_ensure_geometry()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_geometry_revision = -1
		_ensure_geometry()

func update_frame(snapshot: Dictionary, phase: String, reduced_motion: bool, time_phase: String = "noon") -> void:
	_ensure_geometry()
	_snapshot = snapshot
	_phase = phase
	_reduced_motion = reduced_motion
	_time_phase = _normalized_time_phase(time_phase)
	_elapsed = float(snapshot.get("elapsed", 0.0))
	_camera_x = float(snapshot.get("x", 120.0))
	_kite_height = clampf(float(snapshot.get("height", 380.0)), HEIGHT_WORLD_MIN, HEIGHT_WORLD_MAX)
	_kite_velocity = float(snapshot.get("vy", 0.0))
	_actual_wind = float(snapshot.get("actualwind", 0.0))
	_forecast_wind = float(snapshot.get("forecast", 0.0))
	_forecast_seconds = float(snapshot.get("forecast_seconds", 1.25))
	_tension = clampf(float(snapshot.get("tension", 0.22)), 0.0, 1.0)
	_tension_warning = bool(snapshot.get("tension_warning", false))
	_tension_risk = clampf(float(snapshot.get("tension_risk", 0.0)), 0.0, 1.0)
	_rescues_used = clampi(int(snapshot.get("rescues_used", 0)), 0, 2)
	_next_ring = clampi(int(snapshot.get("nextRing", 0)), 0, 5)
	_ring_heights = snapshot.get("ring_heights", RING_WORLD_HEIGHT)
	_event_markers = snapshot.get("eventmarkers", EMPTY_MARKERS)
	_event = str(snapshot.get("event", ""))
	_light_center = _phase_light_position()
	_update_dynamic_geometry()
	queue_redraw()

func field_rect() -> Rect2:
	return FIELD_RECT

func world_to_screen_x(world_x: float) -> float:
	return KITE_SCREEN_X + (world_x - _camera_x) * WORLD_X_SCALE

func height_to_screen_y(world_height: float) -> float:
	var bounded := clampf(world_height, HEIGHT_WORLD_MIN, HEIGHT_WORLD_MAX)
	return lerpf(HEIGHT_TOP, HEIGHT_BOTTOM, inverse_lerp(HEIGHT_WORLD_MIN, HEIGHT_WORLD_MAX, bounded))

func ring_screen_center(index: int) -> Vector2:
	if index < 0 or index >= 5:
		return Vector2(-1.0, -1.0)
	return Vector2(world_to_screen_x(RING_WORLD_X[index]), height_to_screen_y(_ring_heights[index]))

func ring_visual_bounds(index: int) -> Rect2:
	var center := ring_screen_center(index)
	return Rect2(center - Vector2(RING_HALF_DEPTH, RING_HALF_HEIGHT), Vector2(RING_HALF_DEPTH * 2.0, RING_HALF_HEIGHT * 2.0))

func kite_screen_center() -> Vector2:
	return _kite_center

func kite_visual_bounds() -> Rect2:
	return _kite_bounds

## The extra offer stands over the kite, under its caption (session.gd).
func offer_spot() -> Vector2:
	return Feel.beside(_kite_bounds, 180.0)

func warning_triangle_bounds() -> Rect2:
	return Rect2(Vector2(866.0, 657.0) + Vector2(-9.0, -10.0), Vector2(18.0, 17.0)).grow(1.0)

func ring_status(index: int) -> String:
	if index == _next_ring and index < 5:
		return "next"
	for marker: Dictionary in _event_markers:
		if int(marker.get("ring", -1)) == index:
			return str(marker.get("kind", "resolved"))
	return "silhouette"

func legend_style(which: String) -> String:
	return "solid_vertical_arrow" if which == "actual" else "dashed_open_vertical_arrow"

func wind_arrow_tip(origin: Vector2, value: float) -> Vector2:
	var normalized := clampf(value / 185.0, -1.0, 1.0)
	var length := 6.0 + absf(normalized) * 16.0
	return origin + Vector2(0.0, -signf(normalized) * length)

func tail_wind_offset(value: float, distance: float) -> float:
	return -clampf(value / 185.0, -1.0, 1.0) * 12.0 * (distance / 34.0)

func _parallax_offset(camera_x: float, rate: float, width: float = DESIGN_SIZE.x) -> float:
	return -fposmod(camera_x * rate, width)

func _wind_streamer_lift(index: int) -> float:
	if index < 0 or index >= _wind_streamers.size() or _wind_streamers[index].size() < 2:
		return 0.0
	var points := _wind_streamers[index]
	return points[points.size() - 1].y - points[0].y

func geometry_revision() -> int:
	return _geometry_revision

func _ensure_geometry() -> void:
	if _geometry_revision == GEOMETRY_REVISION:
		return
	_wind_streamers.clear()
	for streamer_index in STREAMER_START_X.size():
		var streamer := PackedVector2Array()
		streamer.resize(8)
		_wind_streamers.append(streamer)
	_resize_points(_beacon_pennant, 3)
	_resize_points(_kite_body, 4)
	_resize_points(_kite_panel_left, 3)
	_resize_points(_kite_panel_right, 3)
	_resize_points(_kite_panel_top, 3)
	_resize_points(_kite_shadow, 4)
	_tail_flags.clear()
	for _flag_index in 4:
		var points := PackedVector2Array()
		points.resize(3)
		_tail_flags.append(points)
	_tether_points.resize(6)
	_bridle_line.resize(2)
	_resize_points(_spool_disc, 12)
	_resize_points(_spool_ring, 12)
	_resize_points(_warning_triangle, 3)
	_warning_triangle.set(0, Vector2(0, -10))
	_warning_triangle.set(1, Vector2(9, 7))
	_warning_triangle.set(2, Vector2(-9, 7))
	_geometry_revision = GEOMETRY_REVISION
	_update_dynamic_geometry()

## The fine controls stay one hover away instead of a second row of small text.
func _get_tooltip(at_position: Vector2) -> String:
	return SHELF_HELP if SHELF_RECT.has_point(at_position) else ""

func _resize_points(points: PackedVector2Array, count: int) -> void:
	points.resize(count)

func _update_dynamic_geometry() -> void:
	_kite_center = Vector2(KITE_SCREEN_X, height_to_screen_y(_kite_height))
	_kite_roll = 0.0 if _reduced_motion else clampf(_kite_velocity * 0.0012, -0.28, 0.28)
	_shadow_center = Vector2(KITE_SCREEN_X + signf(KITE_SCREEN_X - _light_center.x) * (603.0 - _kite_center.y) * 0.25, 603.0)
	_set_kite_points()
	_set_tail_and_tether_points()
	_update_wind_geometry()
	_kite_bounds = _component_union_bounds()

func _update_wind_geometry() -> void:
	var lift := clampf(_actual_wind / 185.0, -1.0, 1.0)
	for ribbon_index in _wind_streamers.size():
		var path: PackedVector2Array = _wind_streamers[ribbon_index]
		var phase := _elapsed * 2.1 + float(ribbon_index) * 1.9
		for point_index in path.size():
			var t := float(point_index) / float(path.size() - 1)
			var x := STREAMER_START_X[ribbon_index] + t * STREAMER_LENGTH[ribbon_index]
			var bend := lift * (48.0 * t + 12.0 * sin(t * PI))
			var ripple := 0.0 if _reduced_motion else sin(phase + t * TAU * 1.45) * minf(absf(lift) * 3.2, 2.4)
			var y := STREAMER_BASE_Y[ribbon_index] - bend + ripple
			path.set(point_index, Vector2(x, y))
		_wind_streamers[ribbon_index] = path
	var flag_wave := 0.0 if _reduced_motion else sin(_elapsed * 2.3) * 2.0
	var flag_lift := -lift * 12.0 + flag_wave
	var flag_direction := 1.0 if absf(lift) < 0.015 else signf(lift)
	_beacon_pennant.set(0, Vector2(13.0, -68.0))
	_beacon_pennant.set(1, Vector2(13.0 + flag_direction * (9.0 + absf(lift) * 13.0), -65.0 + flag_lift))
	_beacon_pennant.set(2, Vector2(13.0, -59.0))

func _set_kite_points() -> void:
	var top := Vector2(0.0, -34.0)
	var right := Vector2(40.0, 0.0)
	var bottom := Vector2(-2.0, 31.0)
	var left := Vector2(-38.0, -2.0)
	top = _kite_center + top.rotated(_kite_roll)
	right = _kite_center + right.rotated(_kite_roll)
	bottom = _kite_center + bottom.rotated(_kite_roll)
	left = _kite_center + left.rotated(_kite_roll)
	_kite_body.set(0, top)
	_kite_body.set(1, right)
	_kite_body.set(2, bottom)
	_kite_body.set(3, left)
	_kite_panel_left.set(0, top)
	_kite_panel_left.set(1, left)
	_kite_panel_left.set(2, bottom)
	_kite_panel_right.set(0, top)
	_kite_panel_right.set(1, right)
	_kite_panel_right.set(2, bottom)
	_kite_panel_top.set(0, top)
	_kite_panel_top.set(1, right)
	_kite_panel_top.set(2, left)
	var shadow_scale := clampf(1.2 - _kite_height / 800.0, 0.38, 0.95)
	var shadow_size := Vector2(25.0, 8.0) * shadow_scale
	_kite_shadow.set(0, _shadow_center + Vector2(-shadow_size.x, 0.0))
	_kite_shadow.set(1, _shadow_center + Vector2(0.0, -shadow_size.y))
	_kite_shadow.set(2, _shadow_center + Vector2(shadow_size.x, 0.0))
	_kite_shadow.set(3, _shadow_center + Vector2(0.0, shadow_size.y))

func _draw() -> void:
	if _geometry_revision != GEOMETRY_REVISION:
		_ensure_geometry()
	_draw_sky()
	_draw_parallax_layers()
	_draw_kite_shadow()
	_draw_ring_backs()
	_draw_tether_and_kite()
	_draw_ring_fronts()

func _paint_sheet(sheet: CanvasItem) -> void:
	pen = sheet
	_draw_flight_caption()
	_draw_bottom_instruments()
	pen = self

func _draw_sky() -> void:
	Stage.bay(self, Rect2(Vector2.ZERO, DESIGN_SIZE), 402.0, _time_phase)
	_draw_wind_streamers()

func _draw_wind_streamers() -> void:
	var strength := absf(clampf(_actual_wind / 185.0, -1.0, 1.0))
	if strength < 0.08:
		return
	for ribbon_index in _wind_streamers.size():
		var points: PackedVector2Array = _wind_streamers[ribbon_index]
		var band_alpha := 0.10 + strength * 0.18
		var core_alpha := 0.26 + strength * 0.42
		draw_polyline(points, Color(INK, band_alpha), 4.0 + strength * 2.0, true) # flat: particle
		draw_polyline(points, Color(TIDAL if _actual_wind >= 0.0 else CREAM, core_alpha), 1.4 + strength * 1.1, true) # flat: particle

## Two depths of the same painted cliffs, the far one veiled in sea haze.
func _draw_parallax_layers() -> void:
	var light := Stage.hour(_time_phase)
	Stage.strip(self, "ridge", Vector2(0.0, 404.0), Vector2(DESIGN_SIZE.x, 404.0), 96.0, _camera_x * 0.05, Color(light * Color(0.62, 0.7, 0.82), 0.8))
	Stage.strip(self, "ridge", Vector2(0.0, 566.0), Vector2(DESIGN_SIZE.x, 566.0), 214.0, 340.0 + _camera_x * 0.17, light)
	# The pennant by the reel shows the same wind as the ribbons in the air.
	var mast := Vector2(84.0, 612.0)
	Stage.strip(self, "pole", mast, mast - Vector2(0.0, 86.0), 7.0)
	draw_set_transform(mast - Vector2(26.0, -48.0), 0.0, Vector2(2.0, 2.0))
	draw_colored_polygon(_beacon_pennant, Color(CORAL, 0.92)) # flat: meter
	draw_set_transform(Vector2.ZERO)

func _draw_kite_shadow() -> void:
	draw_colored_polygon(_kite_shadow, Color(_shadow_color(), 0.44)) # flat: shadow
	draw_line(_kite_center + Vector2(4.0, 15.0), _shadow_center, Color(_shadow_color(), 0.18), 1.1) # flat: shadow

func _draw_ring_backs() -> void:
	for index in 5:
		_draw_ring(index, false)
		if ring_status(index) != "next":
			_draw_ring(index, true)

func _draw_ring_fronts() -> void:
	for index in 5:
		if ring_status(index) == "next":
			_draw_ring(index, true)

func _draw_ring(index: int, front_half: bool) -> void:
	var center := ring_screen_center(index)
	if center.x < FIELD_RECT.position.x - 40.0 or center.x > FIELD_RECT.end.x + 40.0:
		return
	var status := ring_status(index)
	var color := _ring_color(status)
	var alpha := 0.98 if status == "next" else (0.86 if status == "center" else 0.76 if status == "edge" else 0.78 if status == "miss" else 0.42)
	var radii := Vector2(RING_HALF_DEPTH, RING_HALF_HEIGHT)
	if front_half and status == "next":
		draw_set_transform(center, 0.0, radii)
		draw_circle(Vector2.ZERO, 0.17, Color(SEA_GLASS, 0.12)) # flat: glow
		draw_set_transform(Vector2.ZERO)
		draw_line(center - Vector2(3.0, 0.0), center + Vector2(3.0, 0.0), Color(PAPER, 0.48), 1.0) # flat: mark
	# One painted hoop cut down the middle: the kite flies between its halves.
	var tone := color if front_half else color.darkened(0.34)
	var hoop := Stage.piece("hoop")
	if hoop != null:
		var half := Vector2(hoop.region.size.x * 0.5, hoop.region.size.y)
		var spread := radii * Vector2(1.25, 1.12)
		draw_texture_rect_region(hoop.atlas, Rect2(center + Vector2(0.0 if front_half else -spread.x, -spread.y), Vector2(spread.x, spread.y * 2.0)),
				Rect2(hoop.region.position + Vector2(half.x if front_half else 0.0, 0.0), half), Color(Color.WHITE.lerp(tone, 0.45), alpha))
	if not front_half:
		return
	var at := func(unit: Vector2) -> Vector2: return center + unit * radii
	if status == "edge":
		for tick in 3:
			var tick_y := -0.14 + float(tick) * 0.14
			draw_line(at.call(Vector2(0.71, tick_y)), at.call(Vector2(0.98, tick_y + 0.06)), Color(OCHRE, 0.92), 2.0) # flat: mark
	elif status == "miss":
		draw_line(at.call(Vector2(0.67, -0.16)), at.call(Vector2(0.96, -0.02)), Color(CORAL, 0.96), 2.5) # flat: mark
		draw_line(at.call(Vector2(0.66, 0.12)), at.call(Vector2(0.91, 0.27)), Color(CORAL, 0.96), 2.5) # flat: mark
	if status == "center":
		draw_line(at.call(Vector2(cos(-0.16), sin(-0.16)) * 0.94), at.call(Vector2(cos(0.16), sin(0.16)) * 0.94), Color(TIDAL, 0.82), 3.0) # flat: mark
	for rivet in 5:
		var rivet_angle := -1.0 + float(rivet) * 0.5
		Props.rivet(self, at.call(Vector2(cos(rivet_angle), sin(rivet_angle)) * 0.88), Color(CREAM, 0.86 if status == "next" else 0.48))


func _set_tail_and_tether_points() -> void:
	var anchor := Vector2(226.0, 614.0)
	var tail := _kite_center + Vector2(-20.0, 14.0)
	var slack := (1.0 - _tension) * 32.0
	var control := (tail + anchor) * 0.5 + Vector2(0.0, slack)
	for segment in _tether_points.size():
		_tether_points.set(segment, _quadratic(tail, control, anchor, float(segment) / float(_tether_points.size() - 1)))
	_bridle_line.set(0, _kite_center + Vector2(-7.0, 1.0))
	_bridle_line.set(1, _kite_center + Vector2(-19.0, 67.0))
	var spool_center: Vector2 = _tether_points[_tether_points.size() - 1]
	for point_index in _spool_disc.size():
		var angle := TAU * float(point_index) / float(_spool_disc.size())
		_spool_disc.set(point_index, spool_center + Vector2(cos(angle), sin(angle)) * 4.5)
		_spool_ring.set(point_index, spool_center + Vector2(cos(angle), sin(angle)) * 6.2)
	var wind_lift := clampf(_actual_wind / 185.0, -1.0, 1.0) * 12.0
	var flag_base := _kite_center + Vector2(-20.0, 13.0)
	for flag_index in _tail_flags.size():
		var distance := 31.0 + float(flag_index) * 11.0
		var wave := _tail_wave(flag_index)
		var flag_center := flag_base + Vector2(-distance, 12.0 + wave + tail_wind_offset(_actual_wind, distance))
		var points: PackedVector2Array = _tail_flags[flag_index]
		points.set(0, flag_center + Vector2(3.5, -4.0))
		points.set(1, flag_center + Vector2(15.0, 0.0))
		points.set(2, flag_center + Vector2(2.0, 4.0))
		_tail_flags[flag_index] = points

func _component_union_bounds() -> Rect2:
	var bounds := _polygon_bounds(_kite_body)
	bounds = bounds.merge(_polygon_bounds(_kite_panel_left))
	bounds = bounds.merge(_polygon_bounds(_kite_panel_right))
	bounds = bounds.merge(_polygon_bounds(_kite_panel_top))
	bounds = bounds.merge(_polygon_bounds(_kite_shadow))
	bounds = bounds.merge(_polygon_bounds(_tether_points))
	bounds = bounds.merge(_polygon_bounds(_bridle_line))
	bounds = bounds.merge(_polygon_bounds(_spool_disc))
	bounds = bounds.merge(_polygon_bounds(_spool_ring))
	for flag in _tail_flags:
		bounds = bounds.merge(_polygon_bounds(flag))
	return bounds.grow(1.5)

func _polygon_bounds(points: PackedVector2Array) -> Rect2:
	if points.is_empty():
		return Rect2()
	var minimum := points[0]
	var maximum := points[0]
	for index in range(1, points.size()):
		var point := points[index]
		minimum.x = minf(minimum.x, point.x); minimum.y = minf(minimum.y, point.y)
		maximum.x = maxf(maximum.x, point.x); maximum.y = maxf(maximum.y, point.y)
	return Rect2(minimum, maximum - minimum)

func _draw_vertical_arrow_head(tip: Vector2, flow_sign: float, color: Color) -> void:
	pen.draw_line(tip, tip + Vector2(-5.0, flow_sign * 8.0), color, 2.2, true)
	pen.draw_line(tip, tip + Vector2(5.0, flow_sign * 8.0), color, 2.2, true)

func _draw_tether_and_kite() -> void:
	for segment in range(1, _tether_points.size()):
		Stage.strip(self, "cable", _tether_points[segment - 1], _tether_points[segment], 4.0)
	for flag_index in _tail_flags.size():
		draw_colored_polygon(_tail_flags[flag_index], _tail_color(flag_index))
	# The near ring's front half is drawn after the kite to establish real depth ordering.
	Stage.lay(self, "kite", _kite_center + Vector2(0.0, 2.0), 98.0, _kite_roll)
	draw_line(_bridle_line[0], _bridle_line[1], Color(PAPER, 0.9), 1.8, true) # flat: mark
	var anchor := _tether_points[_tether_points.size() - 1]
	Props.token(self, anchor, 9.0, OCHRE)

func _draw_flight_caption() -> void:
	var label := "懸崖邊的五個風環"
	var day_tint := Color(INK, 0.8)
	if _phase == "results" or _phase == "ended":
		label = "飛完了"
	if _event == "miss":
		label = "沒有穿過去　回到航線再試一次"
		day_tint = CORAL
	elif _event == "edge":
		label = "擦到風環的邊　把風箏拉穩"
		day_tint = OCHRE
	elif _event == "center":
		label = "從正中間穿過去"
		day_tint = SEA_GLASS
	elif _event == "line_snap":
		label = "線拉太緊了　風箏先回來"
		day_tint = CORAL
	var backplate := _flight_caption_backplate_color(_time_phase)
	if backplate.a > 0.0:
		pen.draw_rect(Rect2(82.0, 153.0, 332.0, 30.0), backplate, true)
	var tint := _flight_caption_color(_time_phase, _phase, _event, day_tint)
	pen.draw_string(FontProfiles.current_font(), Vector2(91.0, 174.0), label, HORIZONTAL_ALIGNMENT_LEFT, 300.0, 15, tint)

func _flight_caption_backplate_color(time_phase: String) -> Color:
	if time_phase == "dusk" or time_phase == "night":
		return Color("#172d41", 0.96)
	return Color(INK, 0.0)

func _flight_caption_color(time_phase: String, flight_phase: String, event: String, day_tint: Color) -> Color:
	if time_phase != "dusk" and time_phase != "night":
		return day_tint
	# Apply the same readable event palette during active play and the Session's
	# singular "result" phase; daytime event colors above remain byte-identical.
	var is_caption_phase := flight_phase == "playing" or flight_phase == "paused" or flight_phase == "result" or flight_phase == "results" or flight_phase == "ended"
	if not is_caption_phase:
		return day_tint
	match event:
		"miss", "line_snap": return Color("#ffd6cf")
		"edge": return Color("#ffe1ad")
		"center": return Color("#d6f2e8")
		_: return Color("#fff7e5")

func _draw_bottom_instruments() -> void:
	Props.wood_panel(pen, SHELF_RECT, _instrument_bg().lightened(0.06), true)
	pen.draw_string(FontProfiles.current_font(), Vector2(98.0, 660.0), "現在的風", HORIZONTAL_ALIGNMENT_LEFT, 70.0, 14, _instrument_text())
	_draw_actual_wind(Vector2(177.0, 668.0), _actual_wind)
	pen.draw_string(FontProfiles.current_font(), Vector2(358.0, 660.0), "1.25 秒後", HORIZONTAL_ALIGNMENT_LEFT, 115.0, 14, _instrument_text())
	_draw_forecast_wind(Vector2(468.0, 668.0), _forecast_wind)
	pen.draw_string(FontProfiles.current_font(), Vector2(642.0, 660.0), "線有多緊", HORIZONTAL_ALIGNMENT_LEFT, 80.0, 14, _instrument_text())
	_draw_tension_gauge()
	pen.draw_string(FontProfiles.current_font(), Vector2(883.0, 660.0), "線太緊，收線" if _tension_warning else "衝刺要看線", HORIZONTAL_ALIGNMENT_LEFT, 118.0, 14, _warning_text())
	pen.draw_string(FontProfiles.current_font(), Vector2(1024.0, 660.0), "備用線", HORIZONTAL_ALIGNMENT_LEFT, 56.0, 14, _instrument_text())
	for rescue_index in 2:
		var dot := Vector2(1092.0 + float(rescue_index) * 34.0, 657.0)
		var used := rescue_index < _rescues_used
		Props.token(pen, dot, 8.0, CORAL if used else OCHRE)
		if not used:
			pen.draw_line(dot + Vector2(-3, 0), dot + Vector2(3, 0), Color(CREAM, 0.9), 1.3)

func _draw_actual_wind(origin: Vector2, value: float) -> void:
	var normalized := clampf(value / 185.0, -1.0, 1.0)
	if absf(normalized) < 0.015:
		pen.draw_circle(origin, 3.0, Color(TIDAL, 0.98))
		return
	var direction := signf(normalized)
	var end := wind_arrow_tip(origin, value)
	pen.draw_line(origin, end, Color(TIDAL, 0.98), 3.2, true)
	_draw_vertical_arrow_head(end, direction, Color(TIDAL, 0.98))
	pen.draw_line(origin + Vector2(-4.0, 9.0), origin + Vector2(4.0, 9.0), Color(PAPER, 0.35), 1.0)

func _draw_forecast_wind(origin: Vector2, value: float) -> void:
	var normalized := clampf(value / 185.0, -1.0, 1.0)
	if absf(normalized) < 0.015:
		pen.draw_arc(origin, 3.0, 0.0, TAU, 20, Color(CORAL, 0.96), 1.6)
		return
	var direction := signf(normalized)
	var end := wind_arrow_tip(origin, value)
	_draw_dashed_line(origin, end, Color(CORAL, 0.96), 2.3, 5.0, 4.0)
	_draw_vertical_arrow_head(end, direction, Color(CORAL, 0.96))
	pen.draw_line(origin + Vector2(-4.0, 9.0), origin + Vector2(4.0, 9.0), Color(PAPER, 0.35), 1.0)

func _draw_tension_gauge() -> void:
	var gauge := Rect2(714.0, 648.0, 150.0, 17.0)
	# A brass-framed glass tube, filled from the left.
	pen.draw_rect(gauge.grow(4.0), Props.deepen(Props.BRASS))
	pen.draw_rect(gauge.grow(2.0), Props.BRASS)
	pen.draw_rect(Rect2(gauge.position - Vector2(2.0, 2.0), Vector2(gauge.size.x + 4.0, 2.0)), Props.lighten(Props.BRASS, 0.4))
	pen.draw_rect(gauge, Color("#12303c"), true)
	var fill := Rect2(gauge.position, Vector2(gauge.size.x * _tension, gauge.size.y))
	pen.draw_rect(fill, _tension_color(), true)
	pen.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 3.0)), Props.lighten(_tension_color(), 0.45), true)
	pen.draw_rect(Rect2(fill.position + Vector2(0.0, fill.size.y - 3.0), Vector2(fill.size.x, 3.0)), Props.deepen(_tension_color(), 0.2), true)
	var risk_x := gauge.position.x + gauge.size.x * 0.78
	pen.draw_line(Vector2(risk_x, 645.0), Vector2(risk_x, 669.0), Color(CORAL, 0.98), 2.0, true)
	if _tension_warning:
		pen.draw_set_transform(Vector2(866.0, 657.0))
		pen.draw_colored_polygon(_warning_triangle, CORAL)
		pen.draw_line(Vector2(0, -4), Vector2(0, 2), CREAM, 1.5, true)
		pen.draw_circle(Vector2(0, 4), 0.8, CREAM)
		pen.draw_set_transform(Vector2.ZERO)
		var risk_width := 150.0 * _tension_risk
		pen.draw_rect(Rect2(714.0, 671.0, risk_width, 3.0), CORAL, true)

func _draw_filled_arrow_head(tip: Vector2, direction: float, color: Color) -> void:
	var side := 1.0 if direction >= 0.0 else -1.0
	pen.draw_line(tip, tip + Vector2(-side * 8.0, -5.0), color, 2.2, true)
	pen.draw_line(tip, tip + Vector2(-side * 8.0, 5.0), color, 2.2, true)

func _draw_open_arrow_head(tip: Vector2, direction: float, color: Color) -> void:
	var side := 1.0 if direction >= 0.0 else -1.0
	pen.draw_line(tip, tip + Vector2(-side * 8.0, -5.0), color, 1.8, true)
	pen.draw_line(tip, tip + Vector2(-side * 8.0, 5.0), color, 1.8, true)

func _draw_dashed_line(start: Vector2, finish: Vector2, color: Color, width: float, dash: float, gap: float) -> void:
	var vector := finish - start
	var direction := vector.normalized()
	var total := vector.length()
	var offset := 0.0
	while offset < total:
		var last := minf(offset + dash, total)
		pen.draw_line(start + direction * offset, start + direction * last, color, width, true)
		offset += dash + gap

func _quadratic(a: Vector2, control: Vector2, b: Vector2, t: float) -> Vector2:
	var inverse := 1.0 - t
	return inverse * inverse * a + 2.0 * inverse * t * control + t * t * b

func _tail_wave(index: int) -> float:
	return 0.0 if _reduced_motion else sin(_elapsed * 5.2 + float(index) * 0.9) * 3.0

func _ring_color(status: String) -> Color:
	match status:
		"center": return SEA_GLASS
		"edge": return OCHRE
		"miss": return CORAL
		"next": return Color("#d29a4f")
		_: return Color("#c2d0bf")

func _tail_color(index: int) -> Color:
	match index % 3:
		0: return CORAL
		1: return Color("#e3bd72")
		_: return TIDAL

func _sky_color() -> Color:
	match _time_phase:
		"dawn": return Color("#e0b094")
		"dusk": return Color("#8f7894")
		"night": return Color("#294965")
		_: return Color("#86c8d0")

func _shadow_color() -> Color:
	return Color("#1f3d45") if _time_phase != "night" else Color("#182e42")

func _instrument_bg() -> Color:
	return Color("#243f4d") if _time_phase != "night" else Color("#182d41")

func _instrument_text() -> Color:
	return Color("#f3e5c8")

func _warning_text() -> Color:
	return Color("#f1b7a8") if _tension_warning else Color("#ead9b7", 0.88)

func _tension_color() -> Color:
	if _tension_warning:
		return CORAL
	return OCHRE if _tension >= 0.58 else SEA_GLASS

func _phase_light_position() -> Vector2:
	match _time_phase:
		"dawn": return Vector2(190.0, 218.0)
		"dusk": return Vector2(905.0, 228.0)
		"night": return Vector2(1080.0, 193.0)
		_: return Vector2(1040.0, 176.0)

func _normalized_time_phase(value: String) -> String:
	match value:
		"dawn", "noon", "dusk", "night": return value
		_: return "noon"
