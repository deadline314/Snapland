extends "res://game/minigames/arcade/cinema_view.gd"

const FLOOR_Y := 516.0
const HEIGHT := 216.0


func _init() -> void:
	super()
	location = SetPiece.PREMIERE


func _draw_scene() -> void:
	word_anchor = Vector2(663, 207)
	if state.missed:
		_closeup()
		return
	var p := Vector2(844 + state.drift, FLOOR_Y)
	var h := float(state.height)
	var aligned := absf(h - HEIGHT) <= float(state.error)
	var tone := MINT if aligned else GOLD
	panel(Rect2(211, 509, 860, 57), "velvet", VELVET, GILT)
	panel(Rect2(192, 505, 898, 22), "lacquer", INDIGO, GILT)
	for x in range(230, 1055, 29):
		draw_line(Vector2(x, 300), Vector2(x + 19, 300), tone, 3)
	lead(Vector2(419, FLOOR_Y), 4.79)
	_subject(p, h)
	brackets(Vector2(643, 371), Vector2(447, 181), tone)
	var line := p - Vector2(0, h)
	draw_line(line - Vector2(h * 0.51, 0), line + Vector2(h * 0.51, 0), INDIGO, 6)
	draw_line(line - Vector2(h * 0.51, 0), line + Vector2(h * 0.51, 0), tone, 3)
	if not aligned:
		direction_mark(Vector2(635, 393), Vector2.UP if h < HEIGHT else Vector2.DOWN, GOLD)
		readout(Vector2(636, 450), "拉近" if h < HEIGHT else "放開", 22)
	else:
		draw_arc(Vector2(636, 393), 32, 0, TAU, 27, INDIGO, 10)
		draw_arc(Vector2(636, 393), 32, -PI / 2, -PI / 2 + TAU * state.focused, 27, MINT, 7)
		if state.flash_age > 0:
			sparkle(Vector2(636, 393), 22)
	panel(Rect2(454, 577, 378, 54), "lacquer", INDIGO, GILT)
	readout(Vector2(643, 603), "讓%s跟她一樣高" % state.target_name, 23)
	actor(Vector2(113, 635), 2.98, &"right")
	film_camera(Vector2(210, 553), 2.4)


func _subject(base: Vector2, h: float) -> void:
	var center := base - Vector2(0, 0.5 * h)
	ground_shadow(base, Vector2(0.49, 0.052) * h)
	match int(state.subject):
		0:
			var castle := Pixels.bake_blocks("studio-castle", Vector2i(40, 40), Vector2i.ZERO, [
				[Rect2(0, 18, 40, 22), GILT], [Rect2(10, 7, 20, 31), CREAM],
				[Rect2(8, 5, 24, 5), POPPY], [Rect2(16, 0, 8, 5), POPPY],
				[Rect2(0, 12, 10, 9), POPPY], [Rect2(30, 12, 10, 9), POPPY],
				[Rect2(4, 23, 3, 5), INDIGO], [Rect2(33, 23, 3, 5), INDIGO],
				[Rect2(17, 13, 6, 7), INK_BLUE], [Rect2(15, 28, 10, 12), VELVET]])
			sprite(castle, center, h / 40)
		1:
			bead(center, Vector2.ONE * h * 0.5, LAMP)
			for mark: Vector3 in [Vector3(-0.24, 0.16, 0.12), Vector3(0.05, -0.28, 0.09), Vector3(0.21, 0.25, 0.13)]:
				bead(center + Vector2(mark.x, mark.y) * h, Vector2.ONE * mark.z * h, GILT)
			sparkle(center - Vector2(0.22, 0.22) * h, 0.09 * h)
		2:
			for j in [1, 2, 3]:
				bead(base + Vector2(0.17 * j, -0.28) * h, Vector2(0.15, 0.16 - j * 0.033) * h, JADE, -0.5)
			for i in 4:
				bead(base + Vector2(0.1, -0.39 - i * 0.14) * h, Vector2.ONE * h * 0.10, GOLD)
			bead(base - Vector2(0.0, 0.32) * h, Vector2(0.31, 0.32) * h, JADE)
			bead(base - Vector2(0.08, 0.26) * h, Vector2(0.23, 0.22) * h, KRAFT)
			bead(base - Vector2(0.15, 0.74) * h, Vector2(0.31, 0.26) * h, JADE)
			bead(base - Vector2(0.34, 0.64) * h, Vector2(0.24, 0.16) * h, MINT)
			bead(base - Vector2(0.19, 0.8) * h, Vector2(0.07, 0.105) * h, CREAM)
			bead(base - Vector2(0.22, 0.81) * h, Vector2(0.03, 0.06) * h, INK)


func _closeup() -> void:
	var factor := lerpf(0.54, 1.0, smoothstep(0, 0.47, miss_phase()))
	var center := Vector2(640, 413)
	bead(center, Vector2(662, 392) * factor, Color("#e7a786"))
	for i in [-1, 1]:
		var eye := center + Vector2(243 * i, -167) * factor
		bead(eye, Vector2(88, 117) * factor, CREAM)
		bead(eye + Vector2(-27 * i, 41) * factor, Vector2(42, 66) * factor, INDIGO)
	bead(center + Vector2(0, 26), Vector2(348, 182) * factor, Color("#e68870"))
	for i in [-1, 1]:
		bead(center + Vector2(i * 137, 80) * factor, Vector2(94, 65) * factor, INK, i * 0.29)
	brackets(center, Vector2(440, 203), CREAM)
