extends "res://game/minigames/harbor/harbor_view.gd"
## A pinball table knocked together from a wreck. The table is painted; the
## rails, paddles, pearl and the three hatted crabs are drawn where they are.

const Driver = preload("res://game/minigames/arcade/crab_marbles_driver.gd")


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 262)


func _draw_backdrop() -> void:
	scenery("crab_table")


func _draw_scene() -> void:
	draw_rect(Rect2(Driver.LEFT, Driver.TOP, Driver.RIGHT - Driver.LEFT, 560), Color("#071013", 0.35)) # flat: shadow
	_hole()
	_boss_back()
	_rails()
	for crab: Dictionary in state.crabs: _crab(crab)
	_pearl()
	_paddles()
	_boss_front()
	vignette(0.4)


func _rails() -> void:
	for wall: PackedVector2Array in state.walls:
		for index in wall.size() - 1: Stage.strip(self, "tube", wall[index], wall[index + 1], 24.0)
		for index in range(1, wall.size() - 1): Props.rivet(self, wall[index], Color("#8f6a4c"))
	for index in 7:
		for side in 2:
			var at := Vector2(Driver.LEFT - 2.0 if side == 0 else Driver.RIGHT + 2.0, 262.0 + index * 36.0)
			var on: bool = posmod(index + int(now * (9.0 if bool(state.hole_open) else 2.0)), 3) == 0 and not reduced_motion or bool(state.hole_open)
			Stage.lay(self, "cage_lamp", at, 17.0, 0.0, false, Color(1.4, 1.2, 1.0) if on else Color(0.4, 0.42, 0.46))
			if on: glow(at, Vector2(26, 26), WARM, 0.5)


func _hole() -> void:
	var at: Vector2 = state.hole
	var size_of := float(state.hole_size)
	var open := bool(state.hole_open)
	var won := fade(float(state.win_at), 0.9)
	if open or won > 0.0:
		glow(at, Vector2.ONE * (110.0 + 30.0 * pulse(3.0)), WARM, 0.8)
		Stage.lay(self, "hole", at, size_of * 2.0 + 18.0)
		aside(func() -> void: pen.draw_arc(at, size_of + 16.0, -PI / 2.0, -PI / 2.0 + TAU * float(state.hole_left), 48, CREAM, 6.0)) # flat: meter
		aside(tag.bind(at, str(state.pot if open else state.won), CREAM, 26 + int(14.0 * won)))
	else:
		Stage.lay(self, "drain", at, size_of * 2.0 + 14.0)
	if won > 0.0 and not reduced_motion:
		for index in 26:
			var part := 1.0 - won
			var throw := Vector2((chance(index) - 0.5) * 760.0 * part, -120.0 * part + 620.0 * part * part * (0.6 + chance(index + 3)))
			draw_circle(at + throw, 6.0 + 4.0 * chance(index + 8), Color("#f2e9dc", won * 1.6)) # flat: particle


func _crab(crab: Dictionary) -> void:
	var at: Vector2 = crab.at
	var hit := age(float(crab.hit_at))
	var lit := bool(crab.lit) or bool(state.hole_open)
	if lit: glow(at, Vector2(92, 82), WARM, 0.85)
	ground_shadow(at + Vector2(4, 40), Vector2(50, 12), 0.5)
	var step := 0.0 if reduced_motion else sin(now * 13.0 + float(crab.home)) * 0.07
	lay("crab_a", at, 96.0, step, float(crab.way) < 0.0, Color.WHITE if lit else Color("#8c9aa0"), squash(hit, 0.42, 0.3))
	var lamp := at + Vector2(0, -58)
	Stage.lay(self, "cage_lamp", lamp, 24.0, 0.0, false, Color(1.4, 1.2, 1.0) if lit else Color(0.4, 0.42, 0.46))
	if hit < 0.3: draw_arc(at, 48.0 + 130.0 * hit, 0, TAU, 32, Color(CREAM, 1.0 - hit / 0.3), 6.0) # flat: particle


func _pearl() -> void:
	if fallen() >= 0.0: return
	var trail: PackedVector2Array = state.trail
	if not reduced_motion:
		for index in trail.size(): draw_circle(trail[index], 3.0 + index * 0.6, Color(COLD, 0.03 * index)) # flat: particle
	var at: Vector2 = state.ball
	draw_circle(at + Vector2(4, 6), 15.0, Color(0, 0, 0, 0.4)) # flat: shadow
	Stage.lay(self, "pearl", at, 34.0, 0.0, false, Color.WHITE if bool(state.live) else Color(0.6, 0.65, 0.68))


func _paddles() -> void:
	for side in 2:
		var pivot: Vector2 = state.pivots[side]
		var tip: Vector2 = state.tips[side]
		var lit := Color(1.5, 1.35, 1.2) if bool(state.up[side]) else Color.WHITE
		ground_shadow((pivot + tip) * 0.5 + Vector2(4, 16), Vector2(pivot.distance_to(tip) * 0.6, 12), 0.5)
		_paddle(pivot, tip, side == 1, lit)


## The painted lever reaches from its bolt to the tip, whatever its angle.
func _paddle(pivot: Vector2, tip: Vector2, mirrored: bool, tint: Color) -> void:
	var picture := Stage.piece("flipper")
	if picture == null: return
	var long := pivot.distance_to(tip) + 34.0
	var tall := long * picture.get_height() / picture.get_width()
	draw_set_transform(pivot, (tip - pivot).angle(), Vector2(1, -1 if mirrored else 1))
	draw_texture_rect(picture, Rect2(-17, tall * -0.5, long, tall), false, tint)
	draw_set_transform(Vector2.ZERO)


func _boss_back() -> void:
	draw_rect(Rect2(Driver.PIVOTS[0].x - 30, 640, 340, 80), Color("#030506")) # flat: shadow


## Chews with the whole head, thinks about it, spits.
func _boss_front() -> void:
	var fall := fallen()
	var feet := Vector2(640, 792)
	var grow := Vector2.ONE
	if fall < 0.0:
		var near := clampf(((state.ball as Vector2).y - 520.0) / 140.0, 0.0, 1.0)
		feet.y -= 26.0 * near
		if not reduced_motion: feet.x += sin(now * 1.6) * 6.0
	elif fall < 0.2: feet.y -= 60.0 * smoothstep(0.0, 0.2, fall)
	elif fall < 0.86:
		feet.y -= 60.0
		grow = Vector2(1.0 + 0.09 * sin(fall * 44.0), 1.0 - 0.13 * absf(sin(fall * 44.0))) if not reduced_motion else Vector2(1.05, 0.92)
	else:
		feet.y -= 60.0
		grow = Vector2(0.88, 1.2)
	stand("crab_boss_open", feet, 210.0, 0.0, false, Color.WHITE, grow)
	if fall >= 0.2 and fall < 0.86:
		for index in 4:
			var part := fposmod(fall * 5.0 + index * 0.25, 1.0)
			draw_rect(Rect2(640.0 + (index - 1.5) * 90.0 * part, 640.0 - 60.0 * part, 9, 9), Color("#dfe7e4", 1.0 - part)) # flat: particle
		label(Vector2(640, 548), "喀滋", 40, CREAM, 1.0 + 0.1 * pulse(6.0))
