extends "res://game/minigames/jobs/job_view.gd"
## Picture for 追車: a shader draws the wet road, painted pieces stand on it at
## true perspective, sorted far to near.

const ROAD := preload("res://game/minigames/jobs/night_road.gdshader")
const HORIZON := 300.0
const LENS := 520.0
const EYE := 3.92
const LANE := 3.2
const RIDER_Z := 6.4
## Width of each piece in metres.
const WIDE := {"barrier": 2.7, "car_back": 2.5, "car_front": 2.5, "can": 0.95, "truck_back": 3.3}

var _road: ShaderMaterial
var _sorted: Array[Dictionary] = []


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 226)
	var plane := ColorRect.new()
	plane.name = "Road"
	plane.size = DESIGN
	plane.show_behind_parent = true
	plane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_road = ShaderMaterial.new()
	_road.shader = ROAD
	plane.material = _road
	add_child(plane)


func _bend() -> float:
	return 0.0 if reduced_motion else sin(float(state.travelled) * 0.0045) * (0.2 if bool(state.tunnel) else 1.5)


func _on_road(x: float, z: float) -> Vector2:
	var near := maxf(z, 0.9)
	return Vector2(640.0 + _bend() * near * near * 0.012 + x * LENS / near, HORIZON + EYE * LENS / near)


func _lane_x(lane: float) -> float:
	return (lane - 1.5) * LANE


func _draw_backdrop() -> void:
	var tunnel := float(bool(state.tunnel))
	_road.set_shader_parameter("travelled", fposmod(float(state.travelled), 7200.0))
	_road.set_shader_parameter("bend", _bend())
	_road.set_shader_parameter("tunnel", tunnel)
	_road.set_shader_parameter("rider", _lane_x(state.across))
	var picture := piece("chase_sky")
	if tunnel > 0.0: _draw_tunnel()
	elif picture != null:
		var drift := _bend() * 40.0
		draw_texture_rect_region(picture, Rect2(0, 0, 1280, HORIZON + 4), Rect2(40 - drift * 0.5 + 0.0, 100, 560, 131))


func _draw_tunnel() -> void:
	draw_rect(Rect2(0, 0, 1280, HORIZON + 4), Color("#050709"))
	# The headlight slides over wet lining on both sides.
	for side: float in [-1.0, 1.0]:
		var near := _on_road(side * LANE * 2.9, 7.0)
		var far := _on_road(side * LANE * 2.9, 60.0)
		draw_polygon(PackedVector2Array([near, Vector2(near.x, HORIZON - 5.0 * LENS / 7.0), Vector2(far.x, HORIZON - 5.0 * LENS / 60.0), far]), PackedColorArray([Color("#0c1114"), Color("#07090b"), Color("#1d262b"), Color("#2b363b")]))
	# Ribs of the lining rush past; every tenth one still has a dead lamp.
	for index in range(12, 0, -1):
		var z := index * 9.0 - fposmod(float(state.travelled), 9.0)
		if z < 2.0: continue
		var low := _on_road(-LANE * 2.9, z)
		var high := _on_road(LANE * 2.9, z)
		var roof := HORIZON - 5.0 * LENS / z
		var tone := Color(0.2, 0.24, 0.27, clampf(1.3 - z / 60.0, 0.0, 1.0) * 0.8)
		var thick := clampf(90.0 / z, 2.0, 16.0)
		draw_line(low, Vector2(low.x, roof), tone, thick)
		draw_line(high, Vector2(high.x, roof), tone, thick)
		draw_line(Vector2(low.x, roof), Vector2(high.x, roof), tone, thick)


func _draw_scene() -> void:
	if not bool(state.tunnel): _draw_rail()
	_sorted.clear()
	_sorted.append_array(state.things)
	_sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.z > b.z)
	var truck: Dictionary = state.truck
	var truck_drawn := false
	var rider_drawn := false
	for thing in _sorted:
		if not truck_drawn and thing.z <= float(truck.z):
			_draw_truck(truck)
			truck_drawn = true
		if not rider_drawn and thing.z < 0.0:
			_draw_rider()
			rider_drawn = true
		_draw_thing(thing)
	if not truck_drawn: _draw_truck(truck)
	if not rider_drawn: _draw_rider()
	if not bool(state.tunnel): rain(Rect2(-60, 120, 1400, 600), 0.26, -0.05, 2300.0)
	if not reduced_motion: _draw_speed()
	if int(state.string) >= 4:
		readout(Vector2(1130, 214), "×%d" % int(state.bonus), 54, WARM, 1.0 + 0.25 * fade(state.can_at, 0.2), 1.0, true, _digits)
		readout(Vector2(1130, 254), "連撿", 22, CREAM)
	vignette(0.55)


func _draw_rail() -> void:
	for side in [-1.0, 1.0]:
		var last := _on_road(side * LANE * 2.35, 90.0) - Vector2(0, 0.9 * LENS / 90.0)
		for index in range(18, 0, -1):
			var z := index * 5.0 - fposmod(float(state.travelled), 5.0)
			if z < 1.6: continue
			var foot := _on_road(side * LANE * 2.35, z)
			var top := foot - Vector2(0, 0.95 * LENS / z)
			var fog := clampf(1.2 - z / 80.0, 0.1, 1.0)
			draw_line(foot, top, Color("#26343d") * Color(1, 1, 1, fog), clampf(26.0 / z, 1.0, 9.0))
			draw_line(last, top, Color(0.42, 0.52, 0.57, fog), clampf(46.0 / z, 2.0, 16.0))
			last = top


func _shade(z: float) -> Color:
	if not bool(state.tunnel): return Color(1, 1, 1).lerp(Color(0.25, 0.36, 0.42), clampf(z / 110.0, 0.0, 0.85))
	var near := clampf(1.35 - z / 48.0, 0.05, 1.0)
	return Color(near, near, near)


func _draw_thing(thing: Dictionary) -> void:
	var kind := str(thing.kind)
	var z := float(thing.z) + RIDER_Z
	if z < 1.2 or bool(thing.gone) and kind == "can": return
	var foot := _on_road(_lane_x(thing.lane), z)
	var size_on_screen: float = WIDE[kind] * LENS / z
	if kind == "can":
		_draw_can(foot, size_on_screen, z)
		return
	var picture := piece(kind)
	if picture == null: return
	var tint := _shade(z)
	if bool(thing.gone): tint.a = 0.35
	var tall := size_on_screen * picture.get_height() / picture.get_width()
	ground_shadow(foot, Vector2(size_on_screen * 0.55, size_on_screen * 0.09), 0.6)
	draw_texture_rect(picture, Rect2(foot - Vector2(size_on_screen * 0.5, tall), Vector2(size_on_screen, tall)), false, tint)
	var lamp := size_on_screen * 0.34
	match kind:
		"car_back":
			for side in [-1.0, 1.0]:
				glow(foot + Vector2(lamp * side, -tall * 0.48), Vector2.ONE * size_on_screen * 0.26, RED, 0.75)
				glow(foot + Vector2(lamp * side, tall * 0.35), Vector2(size_on_screen * 0.1, tall * 0.7), RED, 0.35)
		"car_front":
			for side in [-1.0, 1.0]:
				glow(foot + Vector2(lamp * side, -tall * 0.36), Vector2.ONE * maxf(26.0, size_on_screen * 0.6), Color("#fff6dc"), 0.95)
				glow(foot + Vector2(lamp * side, tall * 0.5), Vector2(size_on_screen * 0.16, tall), Color("#fff6dc"), 0.4)
		"barrier":
			glow(foot + Vector2(0, -tall * 0.95), Vector2.ONE * maxf(12.0, size_on_screen * 0.3), WARM, 0.85 if fposmod(now * 2.0 + thing.lane * 0.3, 1.0) < 0.5 or reduced_motion else 0.15)


func _draw_can(foot: Vector2, wide: float, z: float) -> void:
	var middle := foot - Vector2(0, wide * 0.5)
	glow(middle, Vector2(wide, wide) * 1.3, WARM, 0.5)
	var shade := _shade(z * 0.6)
	draw_circle(middle, wide * 0.5, Color("#2b2f33") * shade)
	draw_circle(middle, wide * 0.42, Color("#aeb9bd") * shade)
	var turn := 0.0 if reduced_motion else now * 11.0
	for hole in 5: draw_circle(middle + Vector2.from_angle(turn + hole * TAU / 5.0) * wide * 0.24, wide * 0.085, Color("#20262a"))
	draw_circle(middle, wide * 0.07, Color("#20262a"))
	draw_arc(middle, wide * 0.46, 0, TAU, 20, WARM * shade, maxf(1.0, wide * 0.05))


func _draw_truck(truck: Dictionary) -> void:
	var z := float(truck.z) + RIDER_Z
	var foot := _on_road(_lane_x(truck.lane), z)
	var picture := piece("truck_back")
	if picture == null: return
	# He looks bigger than he is so the open door can be read from here.
	var wide: float = WIDE.truck_back * LENS / z * 2.1
	var tall := wide * picture.get_height() / picture.get_width()
	var sway := 0.0 if reduced_motion else sin(now * 6.0) * 1.5
	ground_shadow(foot, Vector2(wide * 0.55, wide * 0.08), 0.6)
	draw_texture_rect(picture, Rect2(foot - Vector2(wide * 0.5 - sway, tall), Vector2(wide, tall)), false, _shade(z * 0.45))
	for side in [-1.0, 1.0]: glow(foot + Vector2(wide * 0.38 * side, -tall * 0.14), Vector2(22, 22), RED, 0.9)


func _draw_rider() -> void:
	var foot := _on_road(_lane_x(state.across), RIDER_Z)
	var hurt := age(state.crash_at)
	ground_shadow(foot + Vector2(0, -4), Vector2(78, 16), 0.6)
	if hurt >= 0.0 and hurt < float(state.crash):
		var part := hurt / float(state.crash)
		var turn := part * TAU * 2.0 if not reduced_motion else 0.4
		var up := sin(minf(1.0, part * 1.6) * PI) * 130.0
		prop("bike_back", foot + Vector2(60 * part, -90 - up), Vector2(0.9, 0.9), Color.WHITE, turn)
		var sat := foot + Vector2(-70, -4)
		traveller(&"idle", sat, 170.0, "shocked")
		# He gets back up wearing the road works.
		var hat := sat + Vector2(0, 14)
		draw_colored_polygon(PackedVector2Array([hat + Vector2(-36, -132), hat + Vector2(36, -132), hat + Vector2(5, -216), hat + Vector2(-5, -216)]), Color("#d3642e"))
		draw_colored_polygon(PackedVector2Array([hat + Vector2(-26, -156), hat + Vector2(26, -156), hat + Vector2(17, -178), hat + Vector2(-17, -178)]), CREAM)
		draw_rect(Rect2(hat + Vector2(-46, -134), Vector2(92, 9)), Color("#a34a20"))
		return
	var bump := 0.0 if reduced_motion else absf(sin(now * 21.0)) * 3.0
	var lean := float(state.lean) * 0.42
	figure("bike_back", foot - Vector2(0, bump), Vector2(1.15, 1.15), Color.WHITE, lean)
	glow(foot + Vector2(sin(lean) * 60, -74), Vector2(60, 46), RED, 0.7)
	if fade(state.graze_at, 0.35) > 0.0:
		for index in 9: draw_line(foot + Vector2(-90 + index * 22, -20), foot + Vector2(-110 + index * 27, 10 + 50 * fade(state.graze_at, 0.35)), WARM, 4.0)


func _draw_speed() -> void:
	for index in 14:
		var angle := index * 2.39996
		var phase := fposmod(now * 2.6 + index * 0.37, 1.0)
		var way := Vector2.from_angle(angle)
		var from := Vector2(640, 330) + way * (330.0 + 420.0 * phase)
		if from.y < 170.0: continue
		draw_line(from, from + way * 60.0 * phase, Color(0.8, 0.92, 1.0, 0.14 * phase), 3.0)
