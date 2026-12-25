extends "res://game/minigames/arcade/theatre_view.gd"

const BOAT_X := 420.0
const BLUE := Color("#254fa2")
const FOAM := Color("#b5e7db")


func _init() -> void:
	super()
	location = SetPiece.SEA
	word_anchor = Vector2(640, 215)


func _wave(x: float, offset: float) -> float:
	var height := 22.0 if reduced_motion else 54.0
	return 489.0 + offset - height * cos(state.angle + (x - BOAT_X) / 96.0 + offset * 0.002)


func _draw_scene() -> void:
	for i in 2:
		var x := 105.0 + i * 1070
		var y := _wave(x, -51)
		actor(Vector2(x, y + 55), 3, &"right" if i == 0 else &"left", "plain", 0, true, "drummer")
		var handle := Vector2(x + 51 * (1 - i * 2), y - 11)
		draw_line(handle, handle + Vector2(0, 93), INK, 12)
		draw_line(handle, handle + Vector2(0, 93), KRAFT, 6)
		bead(handle, Vector2(11, 11), GILT)
	_cloth(-41, NAVY, IRIS)
	_cloth(-7, BLUE, FOAM)
	if state.missed:
		_capsize()
		return
	var spot := Vector2(BOAT_X, _wave(BOAT_X, 0) - 132 * state.jump)
	var tilt := 0.0 if reduced_motion else sin(state.angle) * 0.085
	var lean := 0.63 if state.crouched else 0.0
	var deck := spot - Vector2(0, 30)
	actor(deck + Vector2(0, 31 * lean), 2.87, &"idle", "plain", lean, true, "", Vector2(1, 1.0 - lean * 0.39))
	_hull(spot, tilt)
	var x := BOAT_X + float(state.gap)
	var at := Vector2(x, _wave(x, 0))
	if state.gull:
		_gull(at - Vector2(0, 137))
	else:
		_reef(at)
	_cloth(36, Color("#1e477a"), Color("#58bace"))
	var word := "海鷗！按住 ↓" if state.gull else "浪最高的時候跳"
	if state.ready and not state.gull:
		word = "現在跳！"
		direction_mark(spot - Vector2(0, 204), Vector2.UP, GOLD, 5)
		for side in [-1, 1]:
			sparkle(spot + Vector2(114 * side, -39), 24)
	if state.early:
		word = "太早跳了"
	elif state.checked:
		word = "過去了！"
	aside(marquee.bind(Vector2(640, 603), word, 290, MINT if state.ready else GOLD))


func _cloth(offset: float, tone: Color, rim: Color) -> void:
	var path := PackedVector2Array()
	for index in 66:
		var x := float(index * 20)
		path.append(Vector2(x, _wave(x, offset)))
	var body := path.duplicate()
	body.append(Vector2(1300, 724))
	body.append(Vector2(-10, 724))
	draw_colored_polygon(body, tone)
	for index in range(0, 65, 2):
		var p := path[index]
		var q := path[index+1]
		draw_colored_polygon(PackedVector2Array([p, q, Vector2(q.x - 9, 727), Vector2(p.x - 32, 727)]), Color(NAVY, 0.19))
		draw_line(p + Vector2(3, 13), q + Vector2(-2, 13), Color(rim, 0.46), 3)
	draw_polyline(path, INK, 11)
	draw_polyline(path, rim, 5)


func _hull(spot: Vector2, tilt: float) -> void:
	draw_set_transform(spot.round(), tilt)
	var outline := PackedVector2Array([Vector2(-104, -61),Vector2(-57,-8),Vector2(59,-8),Vector2(104,-61),Vector2(0,-34)])
	draw_colored_polygon(outline, CREAM)
	for side in [-1,1]:
		var pleat := PackedVector2Array([Vector2(104 * side,-61),Vector2(0,-34),Vector2(57 * side,-8)])
		draw_colored_polygon(pleat, KRAFT if side < 0 else Color("#e7a376"))
		draw_polyline(pleat, LACQUER, 3)
	outline.append(outline[0])
	draw_polyline(outline, LACQUER, 5)
	draw_set_transform(Vector2.ZERO)


func _reef(spot: Vector2) -> void:
	for i in 2:
		var base := spot - Vector2(53 * i, 0)
		var peak := base + Vector2(-13, -91 + i * 35)
		var triangle := PackedVector2Array([base - Vector2(46, 0), peak, base + Vector2(42, 0)])
		draw_colored_polygon(triangle, RED)
		draw_colored_polygon(PackedVector2Array([base, peak, triangle[2]]), VELVET)
		triangle.append(triangle[0])
		draw_polyline(triangle, INK, 5)
		draw_line(base - Vector2(20, 29), base + Vector2(5, -29), CREAM, 7)


func _gull(spot: Vector2) -> void:
	draw_line(Vector2(spot.x, 0), spot, CREAM, 4)
	bead(spot, Vector2(61, 26), CREAM, -0.08)
	bead(spot + Vector2(-45,-17), Vector2(25, 25), CREAM)
	bead(spot + Vector2(-73,-10), Vector2(18, 9), GILT)
	draw_circle(spot - Vector2(51, 23), 5, INK)
	bead(spot + Vector2(13,-27), Vector2(47, 19), FOAM, -0.58)
	direction_mark(spot + Vector2(0, 61), Vector2.DOWN, LAMP, 4)


func _capsize() -> void:
	var phase := miss_phase()
	var rise := smoothstep(0.23, 0.59, phase)
	var foot := Vector2(540, 641 - 49 * rise)
	actor(foot, 4.0, &"left", "soaked")
	var hull := foot - Vector2(0, 135 * rise + 63)
	_hull(hull, PI * smoothstep(0.0, 0.42, phase))
	for i in 7:
		var angle := (i - 3) * 0.42
		var dir := Vector2(sin(angle), -cos(angle))
		bead(Vector2(540, 483) + dir * (59 + 139 * rise), Vector2(5, 12), FOAM, angle)
	_cloth(29, BLUE, FOAM)
	aside(marquee.bind(Vector2(640, 606), "等浪升高再跳", 274))
