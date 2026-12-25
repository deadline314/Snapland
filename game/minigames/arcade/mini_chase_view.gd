extends "res://game/minigames/arcade/cinema_view.gd"

const PAINT := [Color("#df4b4b"), Color("#318bd4"), Color("#efd05b"), Color("#49b89c")]
const ROAD := Color("#364361")


func _init() -> void:
	super()
	location = SetPiece.STREET


func _draw_scene() -> void:
	word_anchor = Vector2(651, 224)
	var track := 0.0 if reduced_motion else float(state.track)
	for i in 10:
		var x := fposmod(144 * i - track * 0.31, 1440) - 70
		var h := 85.0 + 37 * (i % 3)
		var paint: Color = [JADE, VELVET, INK_BLUE, Color("#bf7150")][i % 4]
		panel(Rect2(x - 70, 335 - h, 140, h), "planks", paint, GILT)
		panel(Rect2(x - 75, 322 - h, 150, 24), "lacquer", INDIGO, GILT)
		for k in 3:
			panel(Rect2(x - 49 + 38 * k, 355 - h, 27, 43), "glass", LAMP, INDIGO)
	panel(Rect2(-8, 322, 1296, 205), "groove", ROAD, INDIGO)
	for i in 13:
		var x := fposmod(i * 111 - track, 1443) - 99
		draw_rect(Rect2(x, 413, 66, 8), CREAM)
		panel(Rect2(x, 493, 108, 21), "lacquer", CREAM if i % 2 else POPPY)
	panel(Rect2(0, 519, 1280, 145), "planks", Color("#875038"))
	if state.missed:
		_tunnel()
		return
	var speed := float(state.speed)
	var behind := float(state.gap)
	var good := absf(behind) <= float(state.bound)
	var half := float(state.bound + state.span) + 59.0
	brackets(Vector2(640, 410), Vector2(half, 105), MINT if good else ROSE)
	if absf(state.lane) > 0.4:
		# A raised divider separates the narrow lane from the main street.
		var split := 404.0 + signf(state.lane) * 9.0
		var entrance := 640.0 + behind + 28.0 + (1 - absf(state.lane)) * 396.0
		for i in 6:
			var at := Vector2(entrance + i * 100, split)
			panel(Rect2(at, Vector2(96, 16)), "planks", Color("#ab7151"), GILT)
			panel(Rect2(at - Vector2(0, 12), Vector2(96, 15)), "lacquer", JADE, GILT)
		label(Vector2(912, 284), "小巷", 22, GOLD)
	for i in state.cars:
		var x: float = 640.0 + behind + [float(state.span), -float(state.span), 0.0][i]
		var y: float = 404.0 + [state.lane * 48, -state.lane * 17, -43.0][i]
		_car(Vector2(x, y), i, 1.0)
	var camera := Vector2(637, 585)
	_car(camera, 3, 1.35)
	film_camera(camera - Vector2(6, 44), 1.85)
	var advice := "跟上了" if absf(behind) < 42 else ("加速" if behind >= 0 else "放開")
	readout(camera + Vector2(185, -6), advice, 28, GOLD if good else ROSE)
	aside(panel.bind(Rect2(235, 571, 254, 34), "lacquer", INDIGO, GILT))
	aside(func() -> void: pen.draw_rect(Rect2(250, 582, speed / 596 * 220, 12), MINT if state.boost else GOLD))
	readout(Vector2(360, 548), "攝影車", 20)


func _car(at: Vector2, index: int, unit: float) -> void:
	var paint: Color = PAINT[index]
	ground_shadow(at + Vector2(0, 33) * unit, Vector2(62, 8) * unit)
	var body := Pixels.bake("backlot-car|%d" % index, Vector2i(40, 20), func(x: int, y: int) -> Color:
		var roof := 7 + absf(y - 9) * 0.6
		if y < 10 and (x < roof or x > 38 - roof):
			return Color.TRANSPARENT
		if y >= 10 and (x < 1 or x > 38) and y < 14:
			return Color.TRANSPARENT
		if y in [3,4,5,6,7,8] and x > roof + 1 and x < 36 - roof and x != 18:
			return Pixels.metal(INDIGO, x, y)
		if x > 34 and y in [11,12,13]:
			return CREAM
		return Pixels.metal(paint, x, y))
	sprite(body, at, 3 * unit)
	for side in [-1, 1]:
		var hub := at + Vector2(33 * side, 23) * unit
		bead(hub, Vector2(15, 15) * unit, INDIGO)
		bead(hub, Vector2(8, 8) * unit, CREAM)
		if not reduced_motion:
			draw_line(hub, hub + Vector2.from_angle(state.track / 24) * 7 * unit, INK_BLUE, 4)
	if index < 3:
		label(at - Vector2(0, 4) * unit, str(index+1), 16)


func _tunnel() -> void:
	var t := miss_phase(0.62)
	var toe := Vector2(859, 573)
	actor(toe, 6.7, &"up", "shocked")
	var aim := toe - Vector2(30, 24)
	panel(Rect2(aim - Vector2(55, 79), Vector2(107, 74)), "planks", KRAFT, GILT)
	bead(aim, Vector2(59, 36), CREAM)
	bead(aim, Vector2(50, 28), INDIGO)
	for i in state.cars:
		var p := clampf(t * 1.72 - i * 0.31, 0, 1)
		if p < 1:
			_car(Vector2(127, 534).lerp(aim, p), i, 1 - smoothstep(0.86, 1, p) * 0.91)
		else:
			sparkle(aim - Vector2(15 * i, 48 + 34 * i), 15, PAINT[i])
	dust_puffs(aim, fmod(t * 2, 0.51))
