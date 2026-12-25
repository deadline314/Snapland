extends "res://game/minigames/arcade/cinema_view.gd"

const RING := Vector2(640, 662)
var _film: Texture2D


func _init() -> void:
	super()
	location = SetPiece.SCREEN
	word_anchor = Vector2(640, 226)


func _ready() -> void:
	super()
	if _has_set:
		_film = load(ATLAS)


func _draw_scene() -> void:
	var error := absf(state.aim - state.focus)
	_project(clampf((error - state.tolerance) * 2.6, 0, 1))
	_audience()
	var slump := smoothstep(0, 0.55, miss_phase()) if state.missed else 0.0
	panel(Rect2(278, 622, 724, 105), "planks", Color("#6b423e"), LACQUER)
	panel(Rect2(465, 579, 115, 45), "groove", INDIGO, GILT)
	actor(Vector2(363 + 12 * slump, 620), 3.25, &"right", "sorry" if state.missed else "plain", slump * 0.79)
	film_camera(Vector2(523, 547), 3.6)
	if state.missed:
		label(Vector2(378, 456), "呼……", 31, CREAM)
		gilt_frame(Rect2(419, 348, 455, 61), 5)
		panel(Rect2(424, 353, 445, 51), "velvet", INDIGO)
		readout(Vector2(646, 378), "左右轉對焦環，讓指針追著白線走", 25)
	else:
		_ring(error <= state.tolerance)
		if state.moth > 0:
			_moth(1.0 - state.moth / 0.91)


func _project(defocus: float) -> void:
	var frame := Rect2(324, 172, 632, 286)
	panel(frame.grow(10), "lacquer", INDIGO, GILT)
	if _film:
		var half := _film.get_size() * 0.5
		var start := half.x if state.harbor else 0.0
		var region := Rect2(start + half.x * (0.105 + state.aim * 0.077), half.y * 0.17, half.x * 0.79, half.y * 0.68)
		draw_texture_rect_region(_film, frame, region)
		# Sample the existing atlas. No per-frame image readback or extra viewport.
		if defocus > 0.0:
			for i in 12:
				var sample := region
				sample.position += Vector2.from_angle(i * 2.4) * (i + 4.0) * defocus
				draw_texture_rect_region(_film, frame, sample, Color(1, 1, 1, 1.0 / (i + 2.0)))
		draw_rect(frame, Color(0.91, 0.83, 0.65, defocus * 0.39))
	brackets(frame.get_center(), frame.size * 0.45, MINT if defocus < 0.01 else CREAM)


func _ring(sharp: bool) -> void:
	var pointer := float(state.focus) - PI * 0.5
	var target := float(state.aim) - PI * 0.5
	bead(RING, Vector2(173, 173), INDIGO)
	draw_arc(RING, 148, -2.76, -0.38, 46, INK, 29)
	if state.moth <= 0:
		draw_arc(RING, 148, target - state.tolerance, target + state.tolerance, 15, MINT if sharp else LAMP, 19)
		draw_line(RING + Vector2.from_angle(target) * 134, RING + Vector2.from_angle(target) * 179, CREAM, 6)
	for i in range(-10, 11):
		var axis := Vector2.from_angle(i * 0.1 - PI * 0.5)
		draw_line(RING + axis * 123, RING + axis * (111 if i % 5 == 0 else 118), KRAFT, 3)
	direction_mark(RING + Vector2.from_angle(pointer) * 100, Vector2.from_angle(pointer), MINT if sharp else GOLD, 3)
	if state.moth > 0:
		readout(RING + Vector2(0, -60), "等牠飛走", 24)
	elif sharp:
		readout(RING + Vector2(0, -56), "很清楚", 24, MINT)
	else:
		var turn := "往右 →" if state.focus < state.aim else "← 往左"
		readout(RING + Vector2(0, -56), turn, 24, GOLD)


func _audience() -> void:
	for row in 3:
		for i in 7:
			var p := Vector2(184 + i * 149 + (row % 2) * 52, 482 + row * 57)
			var asleep: bool = state.sleepy >= (row + 1.0) / 3.0
			var hair: Color = [INDIGO, LACQUER, INK_BLUE][(i + row) % 3]
			bead(p + Vector2(0, 21), Vector2(46, 39), hair)
			var head := p + (Vector2(-21, 16) if asleep else Vector2.ZERO)
			bead(head, Vector2(32, 33), hair)
			if asleep:
				label(head - Vector2(26, 44 + 4 * pulse(1, i)), "z", 22, CREAM)
			panel(Rect2(p.x - 63, p.y + 24, 126, 72), "velvet", VELVET if row == 2 else POPPY, LACQUER)


func _moth(phase: float) -> void:
	var p := Vector2(640, 304)
	if not reduced_motion:
		p += Vector2(1270 * pow(phase - 0.5, 3) * 3.5, 36 * sin(phase * TAU))
	for side in [-1, 1]:
		var tilt := (0.45 + 0.46 * sin(phase * 19.0)) if not reduced_motion else 0.64
		bead(p + Vector2(58 * side, -20), Vector2(34 + 49 * tilt, 66), KRAFT, -0.38 * side, true)
		bead(p + Vector2(62 * side, -43), Vector2(18, 19), LACQUER)
		bead(p + Vector2(31 * side, 36), Vector2(38, 24), GILT)
		draw_line(p, p + Vector2(35 * side, -98), INK, 6)
	bead(p, Vector2(17, 57), LACQUER)
