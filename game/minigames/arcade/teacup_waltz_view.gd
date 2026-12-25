extends "res://game/minigames/arcade/arcade_actor_view.gd"

const Hotel = preload("res://game/minigames/arcade/hotel_backdrop.gd")
const CUP := Color("#5595aa")
const TEA := Color("#dc8034")
const CHINA := Color("#f6edd7")


func _draw_backdrop() -> void:
	Hotel.draw(self, now, reduced_motion)
	stage_floor(473, Color("#724450"), Color("#351c33"))
	vignette(0.44)
	for i in 2:
		var at := Vector2(190 + 900 * i, 394.0 + 8.0 * pulse(0.7, i * PI))
		sprite(Hotel.ghost("happy" if state.inside else "cheeky"), at, 5.0)
		bead(at + Vector2(0, 87), Vector2(94, 30), CHINA, 0, true)
		bead(at + Vector2(0, 80), Vector2(69, 21), GILT)
		bead(at + Vector2(0, 65), Vector2(56, 29), CUP)
		bead(at + Vector2(0, 52), Vector2(52, 11), TEA)


func _draw_scene() -> void:
	word_anchor = Vector2(925, 345)
	_meter()
	var turn := float(state.turn) if not reduced_motion else 0.22
	var at := Vector2(640, 472)
	var time := miss_phase()
	var knocked := state.missed as bool
	var tilt := 0.31 * sin(12 * time) if knocked and not reduced_motion else 0.0
	ground_shadow(at + Vector2(0, 135), Vector2(283, 44))
	bead(at + Vector2(0, 120), Vector2(279, 44), CUP)
	bead(at + Vector2(0, 111), Vector2(280, 43), CHINA)
	bead(at + Vector2(0, 107), Vector2(225, 33), GILT)
	bead(at + Vector2(0, 102), Vector2(168, 26), INK)
	if cos(turn) < 0:
		_handle(at, turn)
	bead(at - Vector2(0, 26), Vector2(197, 42), GILT)
	bead(at - Vector2(0, 25), Vector2(187, 32), TEA)
	var feet := at + Vector2(sin(turn) * 37.0, 41)
	actor(feet, 4.2, state.next, "soaked" if knocked else "plain", tilt)
	var glaze := Color("#a34a75") if state.variant_id == "berry" else CUP
	var cup := Pixels.bake("waltz|" + str(state.variant_id), Vector2i(100, 42), func(x: int, y: int) -> Color:
		var dx := float(x - 50) / 50.0
		var dy := float(y) / 42.0
		if absf(dx) > 1.0 - dy * dy * 0.39 or dy < 0.168 * (1.0 - dx * dx):
			return Color.TRANSPARENT
		var row := y - roundi(6 * (1 - dx * dx))
		var shade := glaze
		if row < 4 or row > 28:
			shade = CHINA
		if row in [4, 6, 27, 29] or absi(x % 12 - 6) + absi(row - 16) < 4:
			shade = GOLD
		return Pixels.lit(shade, 0.6 - dx * dx - dx * 0.35 - dy * 0.56, x, y))
	sprite(cup, at + Vector2(0, 50), 4.0, tilt * 0.32)
	if cos(turn) >= 0:
		_handle(at, turn)
	for i in 3:
		var angle := turn + i * TAU / 3.0
		if cos(angle) > 0.0:
			sparkle(at + Vector2(156 * sin(angle), 39), 16, CREAM)
	if knocked:
		_spill(feet, time, tilt)
	elif state.stop > 0.0:
		label(at + Vector2(0, 48), "停拍", 46, CREAM)
	else:
		var side := -1 if state.next == &"left" else 1
		direction_mark(Vector2(640 + side * 359, 545), Vector2(side, 0), GOLD, 5.4)


func _meter() -> void:
	panel(Rect2(235, 174, 810, 77), "lacquer", LACQUER, GILT)
	panel(Rect2(278, 199, 725, 25), "groove", VELVET)
	var target := 280.0 + 720.0 * float(state.target)
	var half := float(state.margin) * 720.0
	draw_texture_rect(Pixels.surface("enamel", Vector2i(36, 8), Color("#268d76")), Rect2(target - half, 192, 2 * half, 40), false)
	for side in [-1, 1]:
		sparkle(Vector2(target + half * side, 212), 16)
	var spoon := Vector2(280 + 720 * float(state.speed), 209)
	panel(Rect2(spoon - Vector2(5, 19), Vector2(10, 52)), "pole", CHINA)
	bead(spoon - Vector2(0, 11), Vector2(13, 20), MINT if state.inside else GOLD)
	if state.warning:
		readout(Vector2(1108, 223), "要停拍囉", 24, ROSE)
	elif state.stop > 0:
		readout(Vector2(1108, 223), "不要按！", 26, GOLD)


func _handle(at: Vector2, turn: float) -> void:
	var grip := Pixels.bake("waltz-handle", Vector2i(25, 35), func(x: int, y: int) -> Color:
		var radius := (Vector2(x - 5, y - 17) / Vector2(16, 13)).length()
		if (x < 5 and absi(y - 17) >= 10 and absi(y - 17) <= 16) or (x >= 5 and absf(radius - 1.0) < 0.23):
			return Pixels.lit(GILT, 0.65 - absf(radius - 1.0) * 5.0 - y * 0.018, x, y)
		return Color.TRANSPARENT)
	var sine := sin(turn)
	if absf(sine) > 0.06:
		sprite(grip, at + Vector2(213 * sine, 30), 4.0, 0.0, Color.WHITE, true, Vector2(sine, 1))


func _spill(feet: Vector2, t: float, tilt: float) -> void:
	for i in 18:
		var u := fposmod(t * 1.6 + (i % 4) * 0.08, 1)
		var point := feet + Vector2((i - 8) * 22.0 * (1 - u), -38 - 189 * sin(u * PI))
		bead(point, Vector2(9, 16), TEA, i * 0.76)
	for side in [-1, 1]:
		var eye := feet + Vector2(side * 22, -141).rotated(tilt)
		bead(eye, Vector2(19, 20), CREAM)
		for i in 21:
			var a := i * 0.56 + t * 9
			draw_rect(Rect2(eye + Vector2.from_angle(a) * i * 0.74 - Vector2(3, 3), Vector2(6, 6)), INK)
