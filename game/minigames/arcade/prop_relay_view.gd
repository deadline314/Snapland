extends "res://game/minigames/arcade/cinema_view.gd"

const NAMES := ["雨傘","花束","電話"]


func _init() -> void:
	super()
	location = SetPiece.PREMIERE


func _draw_scene() -> void:
	word_anchor = Vector2(390, 210)
	ground_shadow(Vector2(1048, 594), Vector2(147, 32))
	panel(Rect2(893, 490, 322, 110), "velvet", VELVET, GILT)
	panel(Rect2(881, 469, 344, 38), "lacquer", GILT, INDIGO)
	for i in 8:
		bead(Vector2(912 + i * 40, 487), Vector2(9, 9), LAMP)
	lead(Vector2(1047, 481), 4.47, 0, -1, "oh" if state.missed else "plain", 0, true)
	draw_line(Vector2(1024, 402), Vector2(962, 393), POPPY, 15)
	bead(Vector2(958, 392), Vector2(14, 11), Color("#f6b38d"))
	panel(Rect2(219, 517, 171, 34), "lacquer", POPPY, GILT)
	actor(Vector2(313, 519), 3.92, &"right", "shocked" if state.missed else "plain")
	_counter()
	if state.missed:
		_fish()
		return
	if state.flying > 0.0:
		var t := minf(1, state.flying / 0.43) if not reduced_motion else 1.0
		var at := Vector2(state.from_x, 478).lerp(Vector2(940, 363), t)
		_prop(state.wanted, at - Vector2(0, 191 * sin(t * PI)), 1)
	else:
		panel(Rect2(642, 208, 280, 116), "paper", CREAM, GILT)
		draw_colored_polygon(PackedVector2Array([Vector2(869, 312), Vector2(911, 291), Vector2(974, 350)]), CREAM)
		_prop(state.wanted, Vector2(713, 268), 0.79)
		label(Vector2(842, 265), NAMES[state.wanted], 35)
		if age(state.revised_at) < 0.67:
			label(Vector2(778, 182), "改成…", 24, GOLD)


func _counter() -> void:
	panel(Rect2(-20, 548, 906, 79), "lacquer", JADE, GILT)
	panel(Rect2(-18, 536, 887, 38), "groove", INDIGO)
	for i in 15:
		var x := fmod(float(state.belt) + 58 * i, 870)
		bead(Vector2(x, 554), Vector2(17, 17), INK_BLUE)
		bead(Vector2(x, 554), Vector2(6, 6), LAMP)
	var hand := float(state.hand)
	for i in state.items.size():
		var x := float(state.positions[i])
		if x < -35 or x > 852 or i == state.thrown:
			continue
		_prop(state.items[i], Vector2(x, 483), 0.91)
	if not state.missed and state.flying <= 0:
		var hit := absf(state.positions[state.choice] - hand) <= float(state.margin)
		var tint := MINT if hit else GOLD
		brackets(Vector2(hand, 484), Vector2(state.margin, 57), tint)
		direction_mark(Vector2(hand, 398), Vector2.DOWN, tint)
		label(Vector2(hand, 602), "交接區", 22)


func _prop(kind: int, at: Vector2, unit: float) -> void:
	ground_shadow(at + Vector2(0, 52 * unit), Vector2(48, 6) * unit)
	match kind:
		0:
			draw_line(at, at + Vector2(0, 39) * unit, INDIGO, 7 * unit)
			draw_arc(at + Vector2(-11, 38) * unit, 11 * unit, 0, PI, 12, INDIGO, 7 * unit)
			var top := Pixels.bake("star-umbrella", Vector2i(38, 20), func(x: int, y: int) -> Color:
				var p := (Vector2(x, y) - Vector2(18.5, 19)) / 19
				if p.length() > 1 or y > 16 + sin(x * TAU / 9.0):
					return Color.TRANSPARENT
				return Pixels.rounded(ROSE if absi(x-19) < 9 else POPPY, p))
			sprite(top, at - Vector2(0, 19) * unit, 3.2 * unit)
		1:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, 52) * unit, at + Vector2(-43, -10) * unit, at + Vector2(46, -10) * unit]), CREAM)
			for j in 5:
				var pos := at + (Vector2(0, -21) + Vector2.from_angle(j * TAU / 5) * 24) * unit
				bead(pos, Vector2(20, 20) * unit, [ROSE, GOLD, MINT][j % 3], 0, true)
				bead(pos, Vector2(8, 8) * unit, CREAM)
			bead(at + Vector2(0, 22) * unit, Vector2(27, 10) * unit, POPPY)
		2:
			sprite(_phone(), at, 3.2 * unit)


func _phone() -> Texture2D:
	return Pixels.bake("star-phone", Vector2i(36, 29), func(x: int, y: int) -> Color:
		var dx := absf(x - 17.5)
		var d := Vector2(x - 17.5, y - 18).length()
		if y < 6 or (y < 10 and dx > 8):
			return Pixels.metal(INDIGO, x, y)
		if dx < 9 + (y - 7) * 0.38 and y >= 7:
			if d < 7:
				return CREAM if d > 4 else INDIGO
			return Pixels.metal(JADE, x, y)
		return Color.TRANSPARENT)


func _fish() -> void:
	var t := miss_phase()
	var arc := smoothstep(0.13, 0.73, t)
	var at := Vector2(958, 383).lerp(Vector2(317, 395), arc) - Vector2(0, 136 * sin(PI * arc))
	for s in [-1, 1]:
		bead(at + Vector2(63, 16 * s), Vector2(27, 13), JADE, s * 0.61)
	bead(at, Vector2(66, 34), Color("#62b9cc"), 0.08, true)
	bead(at + Vector2(-35, -8), Vector2(11, 12), CREAM)
	bead(at + Vector2(-39, -7), Vector2(6, 7), INK)
	for i in 4:
		draw_arc(at + Vector2(i * 12 - 18, 0), 14, -PI * 0.35, PI * 0.35, 10, JADE, 4)
	if arc >= 0.99:
		sparkle(at + Vector2(-77, -40), 18)
