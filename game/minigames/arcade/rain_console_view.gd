extends "res://game/minigames/arcade/cinema_view.gd"

const WATER := Color("#72d0fd")


func _init() -> void:
	super()
	location = SetPiece.STREET


func _draw_scene() -> void:
	word_anchor = Vector2(353, 263)
	var foot := Vector2(state.x, 545)
	var spray := bool(state.missed) or bool(state.rain)
	panel(Rect2(376, 167, 784, 23), "pole", INDIGO)
	for i in 12:
		panel(Rect2(402 + 65 * i, 179, 27, 22), "lacquer", GILT, INDIGO)
	if spray:
		for i in 94:
			var x := 410 + fposmod(131.37 * i, 734)
			var y := 200 + fposmod(65.0 * i + film_time() * (521 + i % 6 * 32), 342.0)
			if state.open and not state.missed and absf(x - foot.x) < 114 and y >= 270:
				continue
			draw_line(Vector2(x, y), Vector2(x - 3, y + 12 + i % 9), Color(WATER, 0.75), 3)
		for i in 5:
			bead(Vector2(467 + i * 134, 553 - i % 2 * 33), Vector2(67, 11), INK_BLUE)
			draw_arc(Vector2(467 + i * 134, 553 - i % 2 * 33), 6 + 7 * pulse(3, i), 0, PI, 9, WATER, 2)
	lead(foot, 4.12, state.travel, state.facing, "oh" if state.missed else "plain", 0.0, true)
	var palm := foot + Vector2(66 * state.facing, -79)
	draw_line(foot + Vector2(17 * state.facing, -76), palm, POPPY, 19)
	if state.open and not state.missed:
		var peak := foot - Vector2(0, 242)
		draw_line(palm, peak + Vector2(37 * state.facing, 9), INDIGO, 9)
		var scale_x := 0.77 if state.fake else 1.0
		sprite(_canopy(), peak, 4.3, 0.0, Color.WHITE, true, Vector2(scale_x, 1))
	else:
		sprite(_canopy(), palm + Vector2(6 * state.facing, 44), 2.8, PI, Color.WHITE, false, Vector2(0.18, 1.82))
		draw_line(palm, palm + Vector2(6 * state.facing, 92), INDIGO, 6)
	bead(palm, Vector2(13, 14), Color("#efb68b"))
	if state.missed:
		for i in 6:
			var d := fposmod(i * 36 + film_time() * 158, 123)
			bead(foot + Vector2(-32 + i * 13, -174 + d), Vector2(4, 9), WATER)
	else:
		var focus := Vector2(749, 607)
		panel(Rect2(focus - Vector2(124, 25), Vector2(248, 53)), "lacquer", INDIGO, GILT)
		readout(focus, "開雨" if state.open else "停雨", 25, ROSE if state.warning > 0.3 else MINT)
		draw_arc(focus + Vector2(88, 0), 17, -PI * 0.5, -PI * 0.5 + TAU * state.cue_phase, 27, GOLD, 4)
	_pump()


func _canopy() -> Texture2D:
	return Pixels.bake("rain-stage", Vector2i(58, 22), func(x: int, y: int) -> Color:
		var d := Vector2((x - 28.5) / 29.0, (y - 19.0) / 19.0)
		if d.length_squared() > 1 or y > 18 + 2 * cos(x * TAU / 14.5):
			return Color.TRANSPARENT
		if y > 16 + 2 * cos(x * TAU / 14.5):
			return GOLD
		return Pixels.rounded(POPPY if (x / 12) % 2 == 0 else ROSE, d))


func _pump() -> void:
	actor(Vector2(199, 607), 3.64, &"right", "soaked" if state.missed else "plain")
	panel(Rect2(243, 501, 175, 125), "lacquer", JADE, GILT)
	for y in [545, 569, 593]:
		panel(Rect2(274, y, 102, 13), "groove", INDIGO)
	var tip := Vector2(286, 480 if state.rain else 432)
	draw_line(Vector2(347, 511), tip, INDIGO, 13)
	bead(tip, Vector2(23, 23), ROSE, 0, true)
	panel(Rect2(374, 406, 29, 102), "pole", GILT)
	bead(Vector2(376, 405), Vector2(22, 17), INDIGO)
	if state.missed:
		for i in 29:
			var t := fmod(i / 29.0 + film_time() * 1.9, 1)
			var point := Vector2(372, 404).lerp(Vector2(192, 489), t)
			bead(point - Vector2(0, 95 * sin(t * PI)), Vector2(10, 10), WATER)
		dust_puffs(Vector2(199, 489), miss_phase())
