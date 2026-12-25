extends "res://game/minigames/arcade/arcade_actor_view.gd"

const Hotel = preload("res://game/minigames/arcade/hotel_backdrop.gd")
const WALNUT := Color("#814647")
const PINK := Color("#ef9dad")
const FUR := Color("#aba3e3")


func _draw_backdrop() -> void:
	Hotel.draw(self, now, reduced_motion)
	stage_floor(425.0, Color("#65404c"), INK)
	vignette(0.55)
	panel(Rect2(285, 447, 944, 160), "velvet", Color("#763751"), GILT)
	gilt_frame(Rect2(290, 451, 934, 150), 7)
	panel(Rect2(316, 355, 880, 135), "groove", Color("#43263c"))
	for x in [292, 1180]:
		ground_shadow(Vector2(x + 19, 522), Vector2(49, 10))
		panel(Rect2(x, 229, 42, 295), "planks_v", WALNUT)
		bead(Vector2(x + 21, 220), Vector2(32, 35), GILT, 0, true)
		for y in [255, 464]:
			panel(Rect2(x - 6, y, 54, 24), "pole", GOLD)
	panel(Rect2(300, 331, 905, 57), "lacquer", WALNUT, GILT)
	panel(Rect2(335, 272, 835, 80), "photo", CREAM)
	bead(Vector2(469, 259), Vector2(112, 31), Color("#e0d7f4"), -0.1, true)
	panel(Rect2(556, 256, 614, 132), "velvet", Color("#446090"), GILT)
	for i in 10:
		sparkle(Vector2(589 + 60 * i, 308 + (i % 2) * 21), 9, GOLD)


func _draw_scene() -> void:
	word_anchor = Vector2(475, 191)
	var reach := float(state.reach)
	var head := Vector2(176, 428)
	actor(Vector2(175, 573), 4.0, &"right", "shocked" if state.missed else "plain")
	_trap(Vector2(state.trap, 502))
	var shoe := Vector2(state.shoe, 508)
	ground_shadow(shoe + Vector2(0, 28), Vector2(73, 14))
	_slipper(shoe)
	if state.fleeing:
		for i in 2:
			direction_mark(shoe + Vector2(73 + i * 20, -18), Vector2.RIGHT, GOLD, 1.6)
	var tip := Vector2(reach, 559)
	# Constant-size baked segments keep a moving telescopic arm out of the cache key.
	var steel := Pixels.surface("pole", Vector2i(4, 16), Color("#bf9f93"))
	draw_texture_rect(steel, Rect2(240, 540, reach - 220, 23), false)
	panel(Rect2(232, 475, 17, 60), "pole", GILT)
	bead(Vector2(240, 483), Vector2(10, 9), WALNUT)
	panel(Rect2(207, 518, 74, 57), "enamel", WALNUT, GILT)
	for side in [-1, 1]:
		var dx := 45 if state.caught else 67
		panel(Rect2(reach + side * dx - 9, 476, 18, 87), "pole", GILT)
		panel(Rect2(reach - dx if side < 0 else reach, 544, dx, 19), "enamel", GILT)
		bead(Vector2(reach + side * dx, 473), Vector2(14, 13), MINT if state.lined_up else CREAM)
	bead(tip, Vector2(20, 21), GILT)
	if state.lined_up:
		readout(tip + Vector2(0, 48), "放！", 25, MINT)
	if state.missed:
		var t := smoothstep(0.04, 0.62, miss_phase())
		var cat := Vector2(reach, 490).lerp(head, t) - Vector2(0, sin(PI * t) * 217)
		_cat(cat, 2.6 + 2.5 * t)


func _slipper(at: Vector2) -> void:
	bead(at + Vector2(0, 15), Vector2(63, 19), CREAM)
	bead(at + Vector2(13, 6), Vector2(48, 20), PINK)
	bead(at + Vector2(23, 3), Vector2(30, 11), VELVET)
	var face := at + Vector2(-28, -12)
	for side in [-1, 1]:
		var ear := face + Vector2(side * 15, -31)
		bead(ear, Vector2(12, 24), PINK, side * 0.28)
		bead(ear, Vector2(6, 17), ROSE, side * 0.28)
	bead(face, Vector2(35, 27), PINK)
	for side in [-1, 1]:
		bead(face + Vector2(side * 13, 0), Vector2(4, 7), INK)
	bead(face + Vector2(0, 8), Vector2(6, 4), CREAM)


func _trap(at: Vector2) -> void:
	ground_shadow(at + Vector2(0, 36), Vector2(71, 12))
	panel(Rect2(at - Vector2(60, 2), Vector2(120, 35)), "planks", WALNUT)
	for side in [-1, 1]:
		panel(Rect2(at + Vector2(side * 40 - 6, -53), Vector2(12, 60)), "pole", GILT)
	panel(Rect2(at - Vector2(47, 55), Vector2(94, 14)), "enamel", GILT)
	bead(at + Vector2(0, -14), Vector2(20, 19), ROSE)
	label(at + Vector2(0, -16), "×", 28)


func _cat(at: Vector2, unit: float) -> void:
	var tex := Pixels.bake("slipper-cat", Vector2i(36, 31), func(x: int, y: int) -> Color:
		var d := Vector2(x - 18, y - 17)
		var u := absi(x - 18)
		if y < 12 and u >= 15 - y and u <= 16:
			return PINK if u > 16 - y and u < 15 else FUR
		if y == 20 and u > 10 or y == 22 and u > 9:
			return CREAM
		if (d / Vector2(16, 13)).length_squared() > 1:
			return Color.TRANSPARENT
		if absi(u - 7) <= 2 and y >= 12 and y <= 19:
			return INK if u == 7 else GOLD
		if y >= 20 and y <= 23 and u < 2:
			return ROSE
		return Pixels.rounded(FUR, d / 16.0))
	sprite(tex, at, unit)
