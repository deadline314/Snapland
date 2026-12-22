extends "res://game/minigames/arcade/arcade_actor_view.gd"

const House = preload("res://game/minigames/arcade/greenhouse_backdrop.gd")
const LEAVES := [Color("#de612e"), Color("#efb436"), Color("#bd492c")]
const GREEN := Color("#80bb57")
const TEAL := Color("#36868a")
const CLAY := Color("#b44e32")


func _draw_backdrop() -> void:
	House.draw(self, now, reduced_motion)
	stage_floor(441, Color("#915939"), Color("#492d2b"))
	vignette(0.38)


func _draw_scene() -> void:
	word_anchor = Vector2(640, 207)
	var nozzle := float(state.nozzle)
	var center := Vector2(nozzle, 512)
	if state.gust < 1.1 or age(state.breeze) < 0.8:
		label(Vector2(192, 195), "風吹回來了！", 29, GOLD)
		for i in 4:
			direction_mark(Vector2(60 + 56 * i + 20 * pulse(2), 248), Vector2.RIGHT, CREAM, 2.3)
	panel(Rect2(54, 439, 1172, 39), "planks", Color("#644235"))
	for i in 5:
		var x := float(state.centers[i])
		var selected := absf(x - nozzle) <= (112.0 if state.assisted else 84.0)
		_planter(Vector2(x, 434), i, selected)
	for leaf: Vector2 in state.falling:
		if leaf.y < 0:
			continue
		var x := float(state.centers[int(leaf.x)]) + (0.0 if reduced_motion else 39.0 * sin(leaf.y * TAU))
		_leaf(Vector2(x, 162.0 + 211.0 * leaf.y), int(leaf.x) % 3, leaf.y * 3.0 if not reduced_motion else 0.2)
	if state.fan:
		for i in 4:
			var t := fposmod(film_time() * 2.1 + i * 0.25, 1)
			direction_mark(center + Vector2(0, -84.0 * t), Vector2.UP, MINT, 1.4 + 1.2 * t)
	if age(state.hit_at) < 0.48 and not reduced_motion:
		var t := age(state.hit_at) / 0.48
		for i in 3:
			_leaf(center + Vector2((i - 1) * 210.0 * t, -145.0 - sin(t * 2.2) * 178.0), i, t * 6.0)
	var feet := center + Vector2(93, 96)
	var mood := "shocked" if state.missed else "plain"
	actor(feet, 3.2, &"left", mood)
	_blower(center)
	if state.missed:
		var t := miss_phase()
		for i in 26:
			var dest := feet + Vector2(cos(i * 2.4) * (60 - i % 3 * 9), -21 - i * 5)
			var start := Vector2(float(state.centers[i % 5]), 359)
			var u := smoothstep(0.0, 0.51, t - (i % 6) * 0.035)
			_leaf(start.lerp(dest, u), i % 3, i * 0.91, 3.7)
		if t > 0.53:
			for side in [-1, 1]:
				bead(feet + Vector2(side * 14, -94), Vector2(12, 17), CREAM)
				bead(feet + Vector2(side * 14, -95), Vector2(6, 10), INK)


func _planter(at: Vector2, index: int, selected: bool) -> void:
	ground_shadow(at, Vector2(101, 16))
	panel(Rect2(at - Vector2(83, 46), Vector2(166, 47)), "planks", CLAY)
	panel(Rect2(at - Vector2(93, 67), Vector2(186, 31)), "lacquer", CLAY.lightened(0.12), GOLD)
	bead(at - Vector2(0, 64), Vector2(89, 12), Color("#4d3024"))
	for i in 3:
		var stem := at + Vector2(47 * (i - 1), -62)
		panel(Rect2(stem - Vector2(4, 38), Vector2(8, 36)), "planks", GREEN)
		for sign_value in [-1, 1]:
			bead(stem + Vector2(sign_value * 13, -33), Vector2(19, 10), GREEN, sign_value * -0.6)
		var covered := i < int(state.beds[index])
		if covered and (not state.missed or miss_phase() < 0.25):
			_leaf(stem - Vector2(0, 28), (i + index) % 3, i * 0.7 - 0.7, 4.3)
	if selected:
		gilt_frame(Rect2(at - Vector2(95, 70), Vector2(190, 74)), 6, MINT)
		direction_mark(at - Vector2(0, 169), Vector2.DOWN, GOLD, 3.0)


func _leaf(at: Vector2, index: int, angle: float, unit := 3.0) -> void:
	var art := Pixels.bake("autumn-leaf-%d" % index, Vector2i(17, 18), func(x: int, y: int) -> Color:
		var d := Vector2(x - 8, y - 7)
		if x == 8 and y >= 2:
			return Color("#663524")
		if absf(d.x) > 7.8 - absf(d.y) - float(y % 3) * 0.52:
			return Color.TRANSPARENT
		var vein := (y + absi(x - 8)) % 4 == 0
		return Pixels.grainy(LEAVES[index].lightened(0.26 if vein else 0.0), x, y))
	sprite(art, at, unit, angle)


func _blower(at: Vector2) -> void:
	ground_shadow(at + Vector2(0, 95), Vector2(65, 12))
	panel(Rect2(at + Vector2(-15, -17), Vector2(30, 62)), "pole", GILT)
	panel(Rect2(at + Vector2(-29, -20), Vector2(58, 18)), "enamel", TEAL)
	for side in [-1, 1]:
		bead(at + Vector2(32 * side, 78), Vector2(21, 21), LACQUER)
		bead(at + Vector2(32 * side, 78), Vector2(10, 10), GOLD)
	bead(at + Vector2(0, 45), Vector2(49, 41), TEAL, 0.0, true)
	bead(at + Vector2(0, 45), Vector2(32, 32), INK)
	for blade in 4:
		var a := (film_time() * 13.0 if state.fan or state.missed else 0.4) + blade * PI * 0.5
		bead(at + Vector2(0, 45) + Vector2.from_angle(a) * 16, Vector2(14, 7), CREAM, a)
	bead(at + Vector2(0, 45), Vector2(9, 9), GOLD)
