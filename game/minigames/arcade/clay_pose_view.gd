extends "res://game/minigames/arcade/cinema_view.gd"

const LEFT := Vector2(369, 382)
const RIGHT := Vector2(884, 382)
const PURPLE := Color("#874995")
const LILAC := Color("#d386da")
const TURQUOISE := Color("#24b699")


func _draw_scene() -> void:
	word_anchor = Vector2(656, 208)
	panel(Rect2(128, 178, 468, 371), "lacquer", INDIGO, GILT)
	panel(Rect2(148, 198, 428, 331), "paper", Color("#f3cc95"))
	for x in [164, 546]:
		for y in range(214, 516, 38):
			panel(Rect2(x, y, 15, 19), "groove", INDIGO)
	panel(Rect2(-5, 547, 1290, 109), "planks", Color("#8c4d36"))
	panel(Rect2(616, 505, 530, 75), "lacquer", INDIGO, GILT)
	for x in range(646, 1130, 38):
		bead(Vector2(x, 546), Vector2(9, 9), GOLD if state.printed > 0 else GILT)
	readout(Vector2(327, 595), "第 %02d 格" % (state.frame + 1), 27)
	_monster(LEFT, state.targets, true)
	if state.missed:
		_melt()
		return
	_monster(RIGHT, state.angles, false)
	if state.printed > 0:
		brackets(RIGHT, Vector2(215, 147), MINT)
		sparkle(RIGHT + Vector2(202, -135), 21)
	else:
		var target := _hand(RIGHT, state.arm, state.targets[state.arm])
		var radius := 22 + 106 * sin(float(state.radius))
		var good := absf(state.angles[state.arm] - state.targets[state.arm]) <= float(state.radius)
		var color := MINT if good else GOLD
		draw_arc(target, radius, 0, TAU, 42, INK, 9)
		draw_arc(target, radius, 0, TAU, 42, color, 5)
		if not good:
			direction_mark(target - Vector2(0, radius + 21), Vector2.DOWN, GOLD, 3)
		else:
			readout(Vector2(877, 613), "放開", 24, MINT)
	actor(Vector2(1193, 624), 2.65, &"left", "plain")
	film_camera(Vector2(1113, 548), 1.8, -1)


func _hand(core: Vector2, index: int, angle: float) -> Vector2:
	var side := -1 if index == 0 else 1
	return core + Vector2((63 + 106 * cos(angle)) * side, -106 * sin(angle))


func _monster(core: Vector2, pose: Vector2, shade: bool) -> void:
	var berry: bool = state.variant_id == "berry"
	var skin := INDIGO if shade else (LILAC if berry else TURQUOISE)
	var base := INDIGO if shade else (PURPLE if berry else JADE)
	ground_shadow(core + Vector2(0, 120), Vector2(103, 13))
	for index in 2:
		var side := index * 2 - 1
		var hand := _hand(core, index, pose[index])
		var shoulder := core + Vector2(side * 56, 0)
		draw_line(shoulder, hand, INK, 38)
		draw_line(shoulder, hand, base, 32)
		draw_line(shoulder, hand - Vector2(0, 5), skin, 18)
		bead(hand, Vector2(26, 26), skin)
		for i in 3:
			var d := Vector2(side * 22, 13 * (i - 1)).rotated(-pose[index] * side)
			bead(hand + d, Vector2(10, 10), skin)
		bead(core + Vector2(side * 55, 110), Vector2(43, 18), base)
		if berry:
			bead(core + Vector2(side * 49, -90), Vector2(23, 43), base, side * 0.53)
		else:
			var horn := core + Vector2(side * 53, -77)
			draw_colored_polygon(PackedVector2Array([horn + Vector2(-24, 15), horn + Vector2(24, 15), horn + Vector2(25 * side, -50)]), INDIGO if shade else GOLD)
	bead(core + Vector2(0, 19), Vector2(93, 94), base)
	bead(core - Vector2(0, 28), Vector2(94, 74), skin)
	if shade:
		return
	bead(core + Vector2(0, 72), Vector2(61, 39), CREAM)
	for side in [-1, 1]:
		var eye := core + Vector2(side * 33, -39)
		bead(eye, Vector2(30, 36), CREAM)
		bead(eye - Vector2(7, 0), Vector2(11, 23), INK)
		sparkle(eye - Vector2(10, 9), 5)
		bead(eye + Vector2(side * 22, 44), Vector2(16, 8), ROSE)
	draw_arc(core + Vector2(0, 5), 23, 0.16, 3.0, 14, INK, 7)
	bead(core + Vector2(0, 27), Vector2(13, 11), ROSE)


func _melt() -> void:
	var t := miss_phase(0.88)
	var skin := LILAC if state.variant_id == "berry" else TURQUOISE
	var foot := Vector2(1124, 619)
	actor(foot, 3.3, &"up", "shocked")
	var flat := RIGHT + Vector2(0, 89 * smoothstep(0, 0.27, t))
	var p := smoothstep(0.31, 0.71, t)
	var center := flat.lerp(foot - Vector2(0, 103), p) - Vector2(0, 124 * sin(p * PI))
	var radius := lerpf(97.0, 29.0, smoothstep(0, 0.23, t)) + 19 * p
	bead(center, Vector2(130 - 65 * p, radius), skin, 0, true)
	for i in 5:
		bead(center + Vector2((i - 2) * 19, radius - 3), Vector2(11, 14 + 15 * (i % 2)), skin)
	for side in [-1, 1]:
		bead(center + Vector2(21 * side, -5), Vector2(16, 18), CREAM)
		bead(center + Vector2(19 * side, -4), Vector2(6, 8), INK)
