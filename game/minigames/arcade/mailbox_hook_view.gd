extends "res://game/minigames/harbor/harbor_view.gd"
## A cut through the harbour: the boat on top, the junk below, and one rope.

const Driver = preload("res://game/minigames/arcade/mailbox_hook_driver.gd")
const LINE := 214.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 330)


func _draw_backdrop() -> void:
	scenery("seabed_bg")


func _draw_scene() -> void:
	for index in 54:
		var lap := 0.0 if reduced_motion else sin(now * 1.7 + index * 0.6) * 4.0
		draw_rect(Rect2(index * 24.0, LINE + lap, 24, 5), Color(FOAM, 0.8))
	if not reduced_motion:
		for index in 22:
			var part := fposmod(now * 0.13 * (0.6 + chance(index)) + chance(index + 30), 1.0)
			draw_arc(Vector2(chance(index + 7) * 1280.0 + sin(now + index) * 8.0, 660.0 - part * 430.0), 3.0 + 4.0 * chance(index + 2), 0, TAU, 10, Color(FOAM, 0.35), 2.0)
	for goods: Dictionary in state.goods: _goods(goods.kind, goods.at, chance(float(goods.at.y)), minf(1.0, 0.35 + age(float(goods.born)) * 1.6))
	_shark()
	_rope()
	_boat()
	_cut()
	vignette(0.45)


func _goods(kind: String, at: Vector2, salt: float, alpha := 1.0) -> void:
	var tall := float(Driver.GOODS[kind][0]) * 2.35
	var sway := 0.0 if reduced_motion else sin(now * 1.1 + salt * 9.0) * 0.1
	if kind == "sea_mine":
		draw_line(at, Vector2(at.x, 700), Color("#0a1214"), 5.0)
		if pulse(1.1, salt) > 0.72: glow(at, Vector2(70, 70), RED, 0.75)
	elif kind == "mailbox": glow(at, Vector2(80, 80), WARM, 0.22)
	elif kind == "bottle":
		_bottle(at, sway, alpha)
		return
	lay(kind, at, tall, sway, false, Color(1, 1, 1, alpha))


func _bottle(at: Vector2, turn: float, alpha := 1.0) -> void:
	glow(at, Vector2(46, 46), Color("#9be0b0"), 0.4)
	draw_set_transform(at, turn + 0.5)
	draw_rect(Rect2(-13, -14, 26, 36), Color(INK, alpha))
	draw_rect(Rect2(-6, -30, 12, 18), Color(INK, alpha))
	draw_rect(Rect2(-10, -11, 20, 30), Color("#3f8a68", alpha))
	draw_rect(Rect2(-6, -4, 11, 18), Color("#e8dcc0", alpha))
	draw_rect(Rect2(-3, -28, 6, 8), Color("#a8744a", alpha))
	draw_rect(Rect2(-8, -9, 4, 24), Color(1, 1, 1, 0.5 * alpha))
	draw_set_transform(Vector2.ZERO)


func _rope() -> void:
	if fallen() >= 0.0: return
	var top: Vector2 = state.top
	var at: Vector2 = state.hook
	var taut := float(state.effort)
	var mid := (top + at) * 0.5 + (Vector2.ZERO if reduced_motion else Vector2(sin(now * 60.0) * 3.0 * taut, 0))
	for tone: Array in [[INK, 8.0], [RED.lerp(Color("#b99a63"), 1.0 - taut), 4.0]]:
		draw_line(top, mid, tone[0], tone[1])
		draw_line(mid, at, tone[0], tone[1])
	if state.state == "swing" and not reduced_motion:
		var way := (at - top).normalized()
		for index in range(1, 9): draw_rect(Rect2(at + way * index * 34.0 - Vector2(2, 2), Vector2(5, 5)), Color(WARM, 0.42 - index * 0.045))
	var held: Dictionary = state.catches
	if not held.is_empty(): _goods(held.kind, at + (at - top).normalized() * 26.0, 0.3)
	draw_set_transform(at, (at - top).angle() - PI / 2.0)
	draw_arc(Vector2(0, 12), 13.0, -0.3, PI + 0.6, 14, INK, 10.0)
	draw_arc(Vector2(0, 12), 13.0, -0.3, PI + 0.6, 14, STEEL, 5.0)
	draw_rect(Rect2(-5, -8, 10, 18), STEEL)
	draw_set_transform(Vector2.ZERO)


func _boat() -> void:
	var fall := fallen()
	var bob := 0.0 if reduced_motion else sin(now * 1.6) * 3.0
	var strain := float(state.effort)
	var feet := Vector2(640, LINE + 34 + bob + 12.0 * strain)
	glow(Vector2(700, LINE - 70), Vector2(170, 120), WARM, 0.5)
	if fall >= 0.0:
		var flash := 1.0 - smoothstep(0.0, 0.25, fall)
		glow(Vector2(640, 200), Vector2(560, 420), Color("#ffd9a0"), flash)
		for index in 20:
			var aim := Vector2.from_angle(-PI * chance(index)) * (60.0 + 330.0 * fall * (0.4 + chance(index + 5)))
			draw_rect(Rect2(Vector2(640, 214) + aim + Vector2(0, 420.0 * fall * fall), Vector2(12, 12) * (1.0 + chance(index))), Color("#1d1512", 1.0 - fall))
		stand("boat_fish", feet + Vector2(0, 6), 104.0, 0.16 * sin(fall * 20.0) * (1.0 - fall), false, Color("#23211f").lerp(Color.WHITE, smoothstep(0.7, 1.0, fall)))
		for index in 5:
			var part := fposmod(fall * 2.0 + index * 0.2, 1.0)
			glow(Vector2(640 + sin(index * 2.0 + part * 3.0) * 26.0, 176.0 - 70.0 * part), Vector2(44, 40) * (0.5 + part), Color("#3a4045"), 0.8 * (1.0 - part))
		return
	stand("boat_fish", feet, 104.0, strain * 0.1 * sin(now * 9.0) if not reduced_motion else 0.0)
	var got := fade(float(state.landed_at), 0.7)
	if got > 0.0 and str(state.landed) != "": _goods(str(state.landed), Vector2(640.0 - 130.0 * (1.0 - got), LINE - 70.0 - 40.0 * sin(got * PI)), 0.2, got)


func _cut() -> void:
	var gone := age(float(state.cut_at))
	if gone > 0.7: return
	_goods(str(state.cut_kind), (state.cut_spot as Vector2) + Vector2(0, 240.0 * gone * gone + 30.0 * gone), 0.4, 1.0 - gone / 0.7)
	draw_arc(state.cut_spot, 10.0 + 60.0 * gone, 0, TAU, 20, Color(CREAM, 1.0 - gone / 0.7), 4.0)


func _shark() -> void:
	if not bool(state.shark_in): return
	var at: Vector2 = state.shark
	var bite := age(float(state.bit_at))
	var way := float(state.shark_way)
	glow(at + Vector2(way * 74.0, -8), Vector2(44, 44), RED, 0.6)
	lay("shark", at, 92.0, 0.0 if reduced_motion else sin(now * 5.0) * 0.05, way < 0.0, Color("#b4c8d2"), squash(bite, 0.3, 0.5))
	if bite < 1.4: label(at - Vector2(0, 74), "嗝", 34, CREAM, 1.0, 1.0 - bite / 1.4)
