extends "res://game/minigames/arcade/cinema_view.gd"

const RAIL := Color("#384465")


func _height(x: float) -> float:
	return 600.0 + 33 * float(state.curve) * cos((x - 640) * 0.007)


func _draw_scene() -> void:
	word_anchor = Vector2(641, 204)
	ground_shadow(Vector2(640, 488), Vector2(525, 22))
	panel(Rect2(119, 399, 1042, 66), "planks", Color("#b67648"))
	panel(Rect2(113, 456, 1054, 37), "lacquer", JADE, GILT)
	for stud in 14:
		bead(Vector2(145 + 76 * stud, 475), Vector2(7, 7), LAMP)
	for x in range(40, 1260, 53):
		draw_line(Vector2(x, _height(x) - 20), Vector2(x, _height(x) + 23), INDIGO, 13)
	for offset in [-12, 12]:
		var line := PackedVector2Array()
		for x in range(-8, 1304, 20):
			line.append(Vector2(x, _height(x) + offset))
		draw_polyline(line, INK, 12)
		draw_polyline(line, GILT, 6)
	for x in [65, 1215]:
		panel(Rect2(x - 15, 325, 30, 274), "pole", RAIL)
		panel(Rect2(x - 43, 305, 86, 66), "lacquer", INDIGO, GILT)
		bead(Vector2(x, 338), Vector2(27, 27), LAMP)
	var target := Vector2(state.mark, 427)
	for side in [-1, 1]:
		draw_line(target - Vector2(27, side * 11), target + Vector2(27, side * 11), INDIGO, 11)
		draw_line(target - Vector2(27, side * 11), target + Vector2(27, side * 11), GOLD, 6)
	lead(Vector2(state.star, 429), 3.9, state.steps, state.facing, "oh" if state.missed else "plain")
	var base := Vector2(state.cart, _height(state.cart))
	if state.missed:
		_crash(base)
		return
	var aim := Vector2(state.lens, 339)
	var color := MINT if absf(state.star - state.lens) <= float(state.margin) else ROSE
	brackets(aim, Vector2(state.margin, 111), color)
	if color == ROSE:
		direction_mark(aim + Vector2(0, -138), Vector2(state.star - state.lens, 0), GOLD)
	elif age(state.hit_at) < 0.19:
		sparkle(aim + Vector2(state.margin, -110), 14)
	draw_line(base + Vector2(0, -120), aim + Vector2(0, 112), color, 4)
	_dolly(base)


func _dolly(base: Vector2) -> void:
	for side in [-1, 1]:
		bead(base + Vector2(side * 53, 0), Vector2(15, 15), INDIGO)
		bead(base + Vector2(side * 53, 0), Vector2(6, 6), GILT)
	panel(Rect2(base - Vector2(80, 30), Vector2(160, 24)), "lacquer", INK_BLUE, GILT)
	actor(base + Vector2(-36, -29), 2.48, &"right", "plain", 0, false)
	draw_line(base + Vector2(33, -30), base + Vector2(33, -85), INDIGO, 14)
	film_camera(base + Vector2(32, -86), 2.66)


func _crash(base: Vector2) -> void:
	var t := miss_phase()
	var end := Vector2(113 if state.cart < 640 else 1167, 601)
	var at := base.lerp(end, smoothstep(0, 0.34, t))
	if t < 0.34:
		_dolly(at)
		return
	dust_puffs(at, t - 0.34)
	actor(at, 3.15, &"up", "shocked")
	var lid := at + Vector2(0, -267 + 132 * smoothstep(0.34, 0.65, t))
	var shape := Pixels.bake("dolly-shade", Vector2i(48, 24), func(x: int, y: int) -> Color:
		if absf(x - 23.5) > 13 + y * 0.48:
			return Color.TRANSPARENT
		return GILT if y < 2 or y > 21 else Pixels.metal(CREAM if x % 6 < 3 else LAMP, x, y))
	sprite(shape, lid, 4)
	if t > 0.6:
		bead(lid - Vector2(0, 57), Vector2(14, 14), GILT)
		for i in 5:
			sparkle(lid + Vector2.from_angle(-0.2 - i * 0.7) * 107, 13)
