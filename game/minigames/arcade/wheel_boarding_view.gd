extends "res://game/minigames/arcade/arcade_actor_view.gd"

const Fair = preload("res://game/minigames/arcade/sky_backdrop.gd")
const HUB := Vector2(849, 375)
const RADIUS := 168.0
const SYMBOLS := ["♥", "★", "▲", "◆"]
const PAINT := [Color("#d34a60"), Color("#df943b"), Color("#188785"), Color("#7655b1")]
const STEEL := Color("#334d72")


func _draw_backdrop() -> void:
	Fair.draw(self, now, reduced_motion)
	vignette(0.30)
	for side in [-1, 1]:
		draw_line(HUB, HUB + Vector2(side * 138, 221), STEEL, 35)
		draw_line(HUB, HUB + Vector2(side * 138 - 4, 221), GILT, 9)
	panel(Rect2(0, 590, 1280, 90), "planks", Color("#ab7855"))
	panel(Rect2(-7, 583, 1294, 22), "lacquer", STEEL, GILT)
	panel(Rect2(34, 359, 414, 46), "lacquer", STEEL, GILT)
	for x in [56, 404]:
		panel(Rect2(x, 398, 19, 188), "pole", GILT)
	label(Vector2(242, 383), "摩 天 輪　搭 乘 口", 24)


func _draw_scene() -> void:
	word_anchor = Vector2(400, 282)
	var loop := float(state.phase)
	if state.missed:
		loop += TAU * smoothstep(0.02, 0.98, miss_phase(0.48))
	for r in [RADIUS - 4, RADIUS + 5]:
		draw_arc(HUB, r, 0, TAU, 64, STEEL, 9.0)
		draw_arc(HUB, r, 0, TAU, 64, GILT, 3.0)
	var seats: Array[Vector2] = []
	for i in 8:
		var end := HUB + Vector2.DOWN.rotated(loop - TAU * i / 8.0) * RADIUS
		draw_line(HUB, end, STEEL, 11)
		draw_line(HUB, end, GILT, 4)
		seats.append(end)
	bead(HUB, Vector2(41, 41), GILT, 0, true)
	bead(HUB, Vector2(31, 31), STEEL)
	sparkle(HUB, 23)
	for i in 8:
		_gondola(seats[i], i)
	ground_shadow(Vector2(849, 592), Vector2(92, 10))
	for side in [-1, 1]:
		direction_mark(Vector2(849 + side * 83, 555), Vector2(-side, 0), MINT if state.aligned else GOLD, 3.0)
	var x := 502.0
	for i in 4:
		var jump := sin(film_time() * 30) * 7 if state.missed and i == 0 else 0.0
		for j in (int(state.party) if i == 0 else 1):
			_waiting(Vector2(x, 579 - absf(jump)), state.queue[i], i == 0)
			x -= 92
	if state.missed:
		var seat: Vector2 = seats[state.rider]
		var passenger := seat + Vector2(0, 73) if seat.y < 475 else seat - Vector2(76, 4)
		sprite(player_art.pose(&"up", true, "shocked"), passenger, 2.05, 0.28 * sin(film_time() * 18))
	else:
		actor(Vector2(619, 603), 2.8, &"right")


func _gondola(center: Vector2, i: int) -> void:
	var tone: Color = PAINT[i % 4]
	var at := center.round()
	panel(Rect2(at - Vector2(48, 38), Vector2(96, 75)), "enamel", tone, GILT)
	panel(Rect2(at - Vector2(38, 29), Vector2(76, 45)), "glass", Color("#bbddef"))
	panel(Rect2(at - Vector2(53, 45), Vector2(106, 15)), "lacquer", tone, GILT)
	bead(at + Vector2(0, -45), Vector2(10, 11), GILT)
	if state.broken == i:
		panel(Rect2(at - Vector2(43, 24), Vector2(86, 45)), "planks", LACQUER)
		label(at, "×", 41, ROSE)
	elif i == state.open_seat:
		panel(Rect2(at - Vector2(28, 27), Vector2(56, 63)), "groove", STEEL)
		sprite(Fair.cloud_puff(Vector2i(18, 10), 0), at, 2.4)
	else:
		label(at, SYMBOLS[i % 4], 31, tone)
	if state.nearest == i and state.aligned and not state.missed:
		gilt_frame(Rect2(at - Vector2(51, 42), Vector2(102, 82)), 7, MINT)


func _waiting(at: Vector2, id: int, next: bool) -> void:
	var paint: Color = PAINT[id]
	ground_shadow(at, Vector2(40, 9))
	for side in [-1, 1]:
		bead(at + Vector2(13 * side, -8), Vector2(13, 9), STEEL)
	bead(at - Vector2(0, 33), Vector2(32, 32), paint, 0.0, true)
	bead(at - Vector2(0, 72), Vector2(33, 31), CREAM)
	for side in [-1, 1]:
		bead(at + Vector2(12 * side, -69), Vector2(4, 7), INK)
	bead(at - Vector2(0, 99), Vector2(34, 12), paint)
	bead(at - Vector2(0, 108), Vector2(23, 15), paint)
	label(at - Vector2(0, 34), SYMBOLS[id], 25)
	if next:
		direction_mark(at - Vector2(0, 153), Vector2.DOWN, GOLD, 2.5)
