extends "res://game/minigames/arcade/cinema_view.gd"

const FILM := Color("#37283b")
const PICTURE := Color("#9d805b")


func _init() -> void:
	super()
	location = SetPiece.SCREEN


func _draw_scene() -> void:
	var back := miss_phase() if state.missed else 0.0
	var distance := float(state.footage) - 899 * back
	word_anchor = Vector2(851, 244)
	var travel := fposmod(distance * 0.31, 1050)
	var x := 640.0 - 330.0 * cos(PI * travel / 525.0)
	var facing := 1 if travel < 525 else -1
	lead(Vector2(x, 351), 3.77, distance * 0.33, facing)
	for i in 7:
		draw_line(Vector2(248 + 140 * i, 362), Vector2(354 + 140 * i, 362), PICTURE, 4)
	if state.missed:
		for i in 3:
			direction_mark(Vector2(582 + i * 58, 209), Vector2.LEFT, POPPY, 4)
	_strip(distance, back)
	panel(Rect2(488, 524, 306, 104), "lacquer", INDIGO, GILT)
	for i in 2:
		bead(Vector2(554 + i * 176, 585), Vector2(17, 17), ROSE if state.damage > i else MINT)
	label(Vector2(640, 585), "接合器", 23)
	for i in [-1, 1]:
		_reel(Vector2(640 + 476 * i, 445), distance)
	var offset := 523 * back
	if reduced_motion and state.missed:
		offset = 146
	if state.missed:
		walking_actor(Vector2(374 - offset, 627), -offset, 3.1, "shocked")
	else:
		actor(Vector2(374, 627), 3.05, &"right")
	if state.missed and back > 0.38:
		# Keep the rewind cue visible after the operator leaves the screen.
		for i in 4:
			direction_mark(Vector2(161 + i * 58, 603), Vector2.LEFT, CREAM, 2.9)


func _strip(distance: float, back: float) -> void:
	panel(Rect2(105, 374, 1090, 158), "lacquer", FILM, GILT)
	for i in 32:
		var x := fposmod(35 * i - distance, 1120) + 80
		if x < 131 or x > 1145:
			continue
		for y in [385, 510]:
			draw_rect(Rect2(x, y, 17, 10), CREAM)
	for i in 8:
		var x := fposmod(140 * i - distance, 1120) + 152
		if x > 1128:
			continue
		panel(Rect2(x - 64, 405, 126, 97), "paper", PICTURE, KRAFT)
		var offset := 0 if reduced_motion else roundi(distance / 140)
		var frame := posmod(i + offset, 8)
		bead(Vector2(x, 457), Vector2(27, 27), KRAFT)
		sparkle(Vector2(x, 456), 13 + frame)
	for cut in state.splices:
		var x := float(cut.x) + 899 * back
		if x < 165 or x > 1110:
			continue
		if cut.kind == "scratch":
			draw_line(Vector2(x - 14, 405), Vector2(x + 19, 495), CREAM, 4)
		elif cut.kind == "taped":
			panel(Rect2(x - 17, 393, 34, 117), "paper", MINT)
			label(Vector2(x, 449), "✓", 20, CREAM)
		else:
			var crack := PackedVector2Array()
			for i in 9:
				crack.append(Vector2(x + 13 * (i % 2) - 6, 373 + i * 20))
			draw_polyline(crack, POPPY, 33)
			draw_polyline(crack, INK, 22)
			for sign_y in [-1,1]:
				direction_mark(Vector2(x, 450 + sign_y * 74), Vector2(0,-sign_y), ROSE, 3)
	var tone := MINT if state.press else GOLD
	var span := float(state.margin)
	brackets(Vector2(640, 451), Vector2(span, 85), tone)
	draw_line(Vector2(640, 368), Vector2(640, 535), tone, 4)
	panel(Rect2(583, 331 + (14 if state.press else 0), 114, 35), "lacquer", JADE, GOLD)


func _reel(center: Vector2, travel: float) -> void:
	var angle := 0.0 if reduced_motion else travel / 94
	bead(center, Vector2(92, 92), GILT, 0, true)
	bead(center, Vector2(81, 81), INDIGO)
	bead(center, Vector2(71, 71), GILT)
	for i in 5:
		bead(center + Vector2.from_angle(i * TAU / 5 + angle) * 44, Vector2(21, 21), INDIGO)
	bead(center, Vector2(16, 16), CREAM)
