extends "res://game/minigames/candy/plant_view.gd"
## Robots on a dark floor and one bright thread of sugar.

const FLOOR := Rect2(80, 176, 1120, 460)


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 236)


func _draw_backdrop() -> void:
	room("depot_bg", Color(0.72, 0.73, 0.8))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	var yard := FLOOR.grow(16)
	for y: float in [yard.position.y, yard.end.y]: tiled("floor_line", Rect2(yard.position.x, y - 5, yard.size.x, 10), Color(1.3, 1.3, 1.3))
	for x: float in [yard.position.x, yard.end.x]: tiled("floor_line_up", Rect2(x - 5, yard.position.y, 10, yard.size.y), Color(1.3, 1.3, 1.3), 0.0, true)
	_draw_loop()
	_draw_thread()
	for robot: Dictionary in state.robots: _draw_robot(robot)
	if bool(state.cut): _draw_wound()
	else: _draw_runner()
	vignette(0.45)


func _draw_thread() -> void:
	var cut_off := age(state.snap_at)
	if cut_off < 0.5 and state.snap_line.size() > 1:
		cord(state.snap_line, 10.0, "cord", Color(0.62, 0.6, 0.62, 1.0 - cut_off / 0.5))
	var line: PackedVector2Array = state.thread
	if line.size() < 2: return
	var whole := line.duplicate()
	whole.append(Vector2(state.at) + Vector2(0, 2))
	_draw_light(whole)
	cord(whole, 13.0, "cord", Color(1.25, 1.25, 1.25))
	# The oldest end is where to aim for.
	mark_dot(line[0], 8.0 + 3.0 * pulse(1.8), GOLD)


## The thread lights the floor under it.
## Flat: glow
func _draw_light(line: PackedVector2Array) -> void:
	draw_polyline(line, Color(SYRUP, 0.22), 22.0)


## Flat: glow
func _draw_flash(line: PackedVector2Array, tone: Color) -> void:
	if Geometry2D.triangulate_polygon(line).size() > 0: draw_colored_polygon(line, tone)


## The caught loop shrinks to its middle and leaves one bundle.
func _draw_loop() -> void:
	var elapsed := age(state.loop_at)
	if elapsed < 0.0 or elapsed > 1.3 or state.loop_line.size() < 3: return
	var line: PackedVector2Array = state.loop_line
	var middle := Vector2.ZERO
	for point in line: middle += point
	middle /= line.size()
	var tight := 1.0 if reduced_motion else smoothstep(0.0, float(state.tight), elapsed)
	var some := int(state.loop_count) > 0
	var pulled := PackedVector2Array()
	for point in line: pulled.append(point.lerp(middle, tight * (0.86 if some else 1.0)))
	pulled.append(pulled[0])
	var tone := SYRUP if some else Color("#8f7f88")
	if elapsed < 0.2: _draw_flash(line, Color(tone, 0.5 * (1.0 - elapsed / 0.2)))
	if some or tight < 1.0: cord(pulled, 13.0, "cord", Color(1.3, 1.3, 1.3) if some else Color(0.62, 0.6, 0.62))
	if not some: return
	var up := 0.0 if reduced_motion else smoothstep(0.6, 1.3, elapsed)
	var lift := Vector2(0, -260.0 * up * up)
	var alpha := 1.0 - smoothstep(1.0, 1.3, elapsed)
	for index in state.bundled.size():
		var goal := middle + Vector2.from_angle(index * 2.4) * minf(30.0, 9.0 * index)
		var spot := Vector2(state.bundled[index]).lerp(goal, tight) + lift
		fit("mouse_flip", spot, 58.0, Color(1, 1, 1, alpha), tight * 3.0 + index)
	if tight >= 0.95:
		var girth := 34.0 + 8.0 * sqrt(float(int(state.loop_count)))
		# Four turns of thread, each a little tighter and turned a little further.
		for ring_no in 4:
			var turns := PackedVector2Array()
			for step in 25: turns.append(middle + lift + Vector2.from_angle(ring_no * 0.8 + step * TAU / 24.0) * (girth - ring_no * 8.0) * Vector2(1.0, 0.82))
			cord(turns, 13.0, "cord", Color(1.3, 1.3, 1.3, alpha))
	ring(middle, elapsed - float(state.tight), 90.0 + 32.0 * int(state.loop_count), GOLD if int(state.loop_count) >= 3 else SYRUP, 0.4, 10.0)


func _draw_robot(robot: Dictionary) -> void:
	var at: Vector2 = robot.at
	ground_shadow(at + Vector2(3, 9), Vector2(32, 14), 0.55)
	# Painted from a high corner, looking right: it turns by mirroring, and it wobbles as it rolls.
	var left := Vector2(robot.way).x < 0.0
	var lean := 0.0 if reduced_motion else 0.07 * sin(now * 9.0 + at.x * 0.02)
	at.y -= 12.0
	match str(robot.kind):
		"saw":
			glow(at, Vector2(70, 70), RED, 0.6)
			var spin := 0.0 if reduced_motion else now * 14.0
			fit("saw", at + Vector2(0, 4), 92.0, Color(1.5, 1.45, 1.5), spin)
			fit("mouse_a", at, 78.0, Color(1.4, 0.6, 0.55), lean, left)
		"gold":
			glow(at, Vector2(76, 76), GOLD, 0.7)
			fit("mouse_a", at, 78.0, Color(1.7, 1.35, 0.6), lean, left)
		_: fit("mouse_a" if fposmod(now + at.x * 0.01, 0.3) < 0.15 or reduced_motion else "mouse_b", at, 78.0, Color(1.2, 1.2, 1.25), lean, left)


func _draw_runner() -> void:
	var feet := Vector2(state.at) + Vector2(0, 24)
	ground_shadow(feet + Vector2(0, -2), Vector2(24, 9), 0.5)
	walker(str(state.facing), int(float(state.walked) / 15.0) % 8 if bool(state.moving) else -1, feet, 88.0)
	# The spool on his back.
	var side: float = {"left": 1.0, "right": -1.0}.get(str(state.facing), 0.0)
	var spool := feet + Vector2(side * 20, -38)
	if str(state.facing) == "front": return
	fit("spool", spool, 34.0, Color(1.5, 1.5, 1.5))


## Wound up to the nose, spinning like a bobbin until it runs out.
func _draw_wound() -> void:
	var elapsed := age(state.cut_at)
	var at: Vector2 = state.cut_spot
	ground_shadow(at + Vector2(0, 24), Vector2(44, 14), 0.55)
	var spin := 0.0 if reduced_motion else elapsed * 13.0 * (1.0 - smoothstep(0.9, 1.6, elapsed))
	var facing: String = ["front", "right", "back", "left"][int(spin / (PI * 0.5)) % 4]
	walker(facing, -1, at + Vector2(0, 24), 104.0, Color(1.0, 0.85, 0.92), false, true)
	var wraps := 7 if reduced_motion else mini(7, int(elapsed * 14.0) + 1)
	for index in wraps:
		var y := at.y + 14 - index * 8.0
		var tip := 3.0 * sin(spin + index)
		cord(PackedVector2Array([Vector2(at.x - 31, y + tip - 3), Vector2(at.x - 12, y + tip * 0.4 + 2), Vector2(at.x + 12, y - tip * 0.4 + 2), Vector2(at.x + 31, y - tip - 3)]), 12.0, "cord", Color(1.25, 1.25, 1.25))
	for index in 3:
		var turn := elapsed * 6.0 * float(not reduced_motion) + index * TAU / 3.0
		speck(at + Vector2(cos(turn) * 46, -88 + sin(turn) * 13), Vector2(9, 9), GOLD)
