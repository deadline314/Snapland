extends "res://game/minigames/harbor/harbor_view.gd"
## The bay from above, black except where the stolen lamp points. Rocks out of
## the light are only a line of foam: seeing them costs a trip with the lamp.

const Driver = preload("res://game/minigames/arcade/lighthouse_lure_driver.gd")


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 240)


func _draw_backdrop() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), DEEP)
	var shift := Vector2.ZERO if reduced_motion else Vector2(now * 5.0, sin(now * 0.2) * 16.0)
	pave("sea_top", Rect2(0, 0, 1280, 720), shift, DESIGN, Color("#59717b"))


func _draw_scene() -> void:
	var lamp: Vector2 = state.lamp
	var spot := float(state.spot)
	var dark := bool(state.dark)
	if not dark:
		glow(lamp, Vector2.ONE * spot * 2.5, Color("#d8b67a"), 0.36)
		glow(lamp, Vector2.ONE * spot * 1.35, Color("#ffe3ad"), 0.75)
	_jetty()
	for rock: Dictionary in state.rocks: _rock(rock, lamp, spot, dark)
	for hull: Dictionary in state.hulls: _hull(hull, lamp, dark)
	_lamp(lamp, spot, dark)
	if bool(state.fog) and not reduced_motion:
		for index in 7:
			var at := Vector2(fposmod(index * 233.0 + now * 16.0, 1700.0) - 200.0, 220.0 + chance(index) * 400.0)
			glow(at, Vector2(300, 90), Color("#8ba4ad"), 0.13)
	vignette(0.5)


func _jetty() -> void:
	var area: Rect2 = state.jetty
	pave("quay_top", Rect2(0, area.position.y - 40, 112, 720 - area.position.y + 40), Vector2.ZERO, Vector2(420, 420), Color("#93a2a8"))
	for index in 5: draw_rect(Rect2(108, area.position.y + 10 + index * 30.0, 74, 24), Color("#43321f").lightened(0.05 * (index % 2)))
	draw_rect(Rect2(108, area.position.y + 6, 78, 154), Color(WARM, 0.3 + 0.5 * pulse(0.9)), false, 4.0)
	glow(area.position + Vector2(70, 80), Vector2(190, 150), WARM, 0.4)
	var paid := fade(float(state.landed_at), 0.9)
	if paid > 0.0:
		glow(area.position + Vector2(80, 80), Vector2(300, 220), WARM, paid)
		for index in int(state.pair) * 2: lay("crate_side", Vector2(150.0 - 110.0 * (1.0 - paid), 500.0 + index * 34.0 - 60.0 * sin(paid * PI)), 40.0, (1.0 - paid) * 4.0)


func _rock(rock: Dictionary, lamp: Vector2, spot: float, dark: bool) -> void:
	var at: Vector2 = rock.at
	var size_of := float(rock.size)
	var seen := 0.0 if dark else clampf(1.5 - at.distance_to(lamp) / spot, 0.0, 1.0)
	lay("rock_a", at, size_of * 2.7, float(rock.turn), false, Color("#26343b").lerp(Color.WHITE, seen))
	for index in 12:
		var aim := Vector2.from_angle(index * TAU / 12.0 + float(rock.turn))
		var lap := 4.0 if reduced_motion else 6.0 * sin(now * 2.2 + index * 1.7)
		draw_rect(Rect2(at + aim * (size_of + 12.0 + lap) - Vector2(7, 2), Vector2(14, 4)), Color(FOAM, 0.4 + 0.4 * seen))


func _hull(hull: Dictionary, lamp: Vector2, dark: bool) -> void:
	var at: Vector2 = hull.at
	var turn := (hull.aim as Vector2).angle()
	var cutter: bool = hull.kind == "cutter"
	var tall := 64.0 if cutter else 48.0
	if bool(hull.gone):
		var part := age(float(hull.sunk_at)) / float(state.sink)
		if part < 0.0 or part > 1.0: return
		# Bow up, and somebody on it still waving.
		lay("patrol_top" if cutter else "boat_top", at, tall * (1.0 - 0.5 * part), turn + part * 2.4, false, Color(1, 1, 1, 1.0 - smoothstep(0.6, 1.0, part)))
		spray(at, part * float(state.sink), 120.0 if cutter else 90.0, 20)
		for ring in 3: draw_arc(at, 24.0 + (60.0 + ring * 34.0) * part, 0, TAU, 30, Color(FOAM, 0.7 * (1.0 - part)), 4.0)
		if not cutter:
			for index in 3:
				var aim := Vector2.from_angle(index * 2.1 + turn) * (30.0 + 50.0 * part)
				lay("swimmer", at + aim + (Vector2.ZERO if reduced_motion else Vector2(0, sin(now * 12.0 + index) * 4.0)), 34.0, 0.0, index % 2 == 0, Color(1, 1, 1, 1.0 - smoothstep(0.8, 1.0, part)))
			label(at - Vector2(0, 66), "燈塔騙人", 24, CREAM, 1.0, 1.0 - smoothstep(0.7, 1.0, part))
		return
	var sees := not dark and at.distance_to(lamp) < 330.0 * (1.5 if cutter else 1.0)
	ground_shadow(at + Vector2(6, 10), Vector2(40, 26), 0.45)
	if not reduced_motion:
		for index in 6:
			var part := fposmod(now * 1.4 + index / 6.0, 1.0)
			draw_rect(Rect2(at - (hull.aim as Vector2) * (30.0 + part * 60.0) + (hull.aim as Vector2).orthogonal() * (index % 2 * 2 - 1) * (8.0 + 16.0 * part), Vector2(7, 7)), Color(FOAM, 0.5 * (1.0 - part)))
	if cutter:
		beam(at, at + (hull.aim as Vector2) * 190.0, 54.0, Color("#dff3ff"), 0.6)
		glow(at, Vector2(70, 70), RED if pulse(2.5) > 0.5 else Color("#6fb6ff"), 0.7)
	else: glow(at, Vector2(56, 56), WARM, 0.6)
	lay("patrol_top" if cutter else "boat_top", at, tall, turn)
	if not sees and not cutter: label(at - Vector2(0, 48), "?", 32, STEEL, 1.0, 1.0, true, _digits)


func _lamp(lamp: Vector2, spot: float, dark: bool) -> void:
	if dark:
		draw_arc(lamp, 16.0, 0, TAU, 24, Color(STEEL, 0.8), 4.0)
		draw_line(lamp - Vector2(11, 11), lamp + Vector2(11, 11), Color(STEEL, 0.8), 4.0)
		return
	for index in 24:
		var aim := Vector2.from_angle(index * TAU / 24.0 + (0.0 if reduced_motion else now * 0.3))
		draw_line(lamp + aim * (spot - 5.0), lamp + aim * (spot + 5.0), Color(WARM, 0.55), 4.0)
	draw_circle(lamp, 7.0, Color("#fff3d3"))
