extends "res://game/minigames/arcade/cinema_view.gd"

const CUES := ["←  揮手", "↑  比讚", "→  轉圈"]


func _init() -> void:
	super()
	location = SetPiece.PREMIERE
	word_anchor = Vector2(640, 181)


func _draw_scene() -> void:
	for side in [-1, 1]:
		var here := Vector2(640 + side * 424, 570)
		lead(here, 3.68, 0.0, -side, "oh", 0.0, true)
		film_camera(here - Vector2(70 * side, 96), 3.7, -side)
		if state.flash and not state.missed:
			sparkle(here - Vector2(155 * side, 98), 43, CREAM)
	if state.missed:
		_front_page()
		return
	var head := Vector2(640, 214)
	var hot: bool = state.flash
	var trim := MINT if hot else GOLD
	panel(Rect2(head - Vector2(167, 51), Vector2(334, 102)), "velvet", INDIGO, trim)
	label(head, CUES[state.prompt], 42, trim)
	if state.partner >= 0:
		panel(Rect2(850, 183, 221, 68), "paper", KRAFT, GILT)
		label(Vector2(961, 217), "再 " + CUES[state.partner], 26, INK, 1, 1, false)
	elif state.previous >= 0:
		label(Vector2(357, 200), CUES[state.previous], 28)
		draw_line(Vector2(286, 218), Vector2(425, 185), ROSE, 7)
		label(Vector2(359, 245), "改口！", 23, GOLD)
	var lamp := Vector2(641, 323)
	draw_circle(lamp, 44, INDIGO)
	draw_arc(lamp, 42, -PI/2, TAU * (1.0 - state.countdown) - PI/2, 48, trim, 6)
	if hot:
		sparkle(lamp, 37, MINT)
	else:
		bead(lamp, Vector2(21, 21), INK_BLUE)
	var foot := Vector2(640, 601)
	var answer := clampf(age(float(state.hit_at)) / 0.42, 0, 1)
	match int(state.pose):
		0:
			actor(foot, 4.8, &"left")
			var swing := 0.0 if reduced_motion else sin(answer * TAU) * 0.52
			draw_arc(foot + Vector2(-94, -127), 34, PI + swing, 1.48 * PI + swing, 12, GOLD, 6)
		1:
			actor(foot, 4.8, &"right")
			var palm := foot + Visitor.hand(&"right") * 4.8
			bead(palm, Vector2(17, 16), player_art.skin)
			bead(palm - Vector2(10, 15), Vector2(8, 16), player_art.skin, -0.28)
			sparkle(palm - Vector2(0, 50), 16)
		2:
			var spin := 0.0 if reduced_motion else TAU * answer
			actor(foot, 4.8, &"up", "plain", 0, cos(spin) >= 0, "", Vector2(maxf(absf(cos(spin)), 0.21), 1))
			draw_arc(foot - Vector2(0, 68), 95, spin, spin + 2.9, 24, GOLD, 5)
		_:
			walking_actor(foot, film_time() * 145, 4.8)
	brackets(Vector2(641, 486), Vector2(132, 127), trim)
	readout(Vector2(814, 327), "就是現在！" if hot else "等燈亮再擺", 26, trim)


func _front_page() -> void:
	var y := 170 + (1.0 - smoothstep(0, 0.36, miss_phase())) * 545
	var corner := Vector2(348, y)
	panel(Rect2(corner, Vector2(584, 462)), "paper", CREAM, KRAFT)
	label(corner + Vector2(292, 51), "星光晚報　紅毯特刊", 38, LACQUER, 1, 1, false)
	draw_rect(Rect2(corner + Vector2(29, 92), Vector2(525, 7)), LACQUER)
	for column in 2:
		for row in 15:
			draw_rect(Rect2(corner + Vector2(27 + column * 446, 143 + row * 16), Vector2(84 - (row % 3) * 8, 7)), Color("#997454"))
	var face := player_art.pose(&"idle", true, "shocked")
	draw_texture_rect_region(face, Rect2(corner + Vector2(132, 104), Vector2(320, 272)), player_art.face_region())
	label(corner + Vector2(292, 410), "「我以為還沒拍！」", 30, LACQUER, 1, 1, false)
