extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 高空掛燈: roofs slide by in three depths, a lit lamp stays lit
## behind him, and the hook a hand can reach carries a ring.

const Driver = preload("res://game/minigames/arcade/lantern_crossing_driver.gd")
const SKYLINE := preload("res://assets/world/nightmarket/skyline.png")
const LEAD := 430.0
const CABLE := 150.0

var _camera := 0.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 560)


func _draw_backdrop() -> void:
	_camera = float(state.spot.x) - LEAD
	if dazed() >= 0.0: _camera = float(state.perch.x) - LEAD + 40.0
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color("#080b16"))
	var wide := 1726.0
	var shift := fposmod(_camera * 0.12, wide * 2.0)
	for tile in 3:
		var left := tile * wide - shift
		if left > 1280.0 or left < -wide: continue
		draw_set_transform(Vector2(left + (wide if tile % 2 == 1 else 0.0), 0), 0.0, Vector2(-1 if tile % 2 == 1 else 1, 1))
		draw_texture_rect(SKYLINE, Rect2(0, 0, wide, 720), false)
		draw_set_transform(Vector2.ZERO)


func on_screen(place: Vector2) -> Vector2:
	return place - Vector2(_camera, 0)


func _draw_scene() -> void:
	_draw_roofs(0.45, 560.0, Color("#0d1120"), 11)
	_draw_roofs(0.8, 640.0, Color("#151827"), 37)
	rain(Rect2(0, 100, 1280, 600), 0.2)
	draw_line(Vector2(0, CABLE), Vector2(1280, CABLE), Color("#0a0c12"), 6.0)
	draw_line(Vector2(0, CABLE - 2), Vector2(1280, CABLE - 2), Color("#3d4557"), 2.0)
	for index: int in state.hooks.size(): _draw_hook(index, state.hooks[index])
	_draw_laundry()
	if dazed() < 0.0: _draw_swinger()
	vignette(0.4)
	var gone := dazed()
	word_anchor = Vector2(640, 560) if gone < 0.0 else Vector2(1020, 470)
	if gone >= 0.0: _draw_hung(gone)


func _draw_roofs(depth: float, top: float, tone: Color, salt: int) -> void:
	var shift := _camera * depth
	var first := floori(shift / 300.0) - 1
	for index in range(first, first + 7):
		var key := fposmod(sin(index * 12.9 + salt) * 43758.5, 1.0)
		var x := index * 300.0 - shift + key * 40.0
		var high := top + key * 70.0
		var wide := 210.0 + key * 110.0
		draw_rect(Rect2(x, high, wide, 720 - high), tone)
		draw_rect(Rect2(x - 6, high, wide + 12, 8), tone.lightened(0.12))
		draw_rect(Rect2(x, high, wide, 2), Color(PINK, 0.25 * depth))
		for window in 3:
			if fposmod(key * 17.0 + window * 0.37, 1.0) > 0.55: draw_rect(Rect2(x + 26 + window * 62, high + 36, 22, 28), Color(WARM, 0.35 * depth))
		if depth < 0.7: continue
		var art: String = ["rooftop_3", "rooftop_4", "rooftop_5"][posmod(index, 3)]
		stand(art, Vector2(x + wide * 0.5, high + 4), 108.0, false, Color(0.72, 0.72, 0.84))


## Washing lines under everything: where he ends up.
func _draw_laundry() -> void:
	var first := floori(_camera / 860.0) - 1
	for index in range(first, first + 5):
		stand("rooftop_2", Vector2(index * 860.0 - _camera + 200.0, 724), 128.0, posmod(index, 2) == 1, Color(0.85, 0.82, 0.92))


func _draw_hook(index: int, hook: Dictionary) -> void:
	var place := on_screen(Vector2(float(hook.x), float(hook.base) + float(hook.swing) * sin(now * 2.1 + index)))
	if place.x < -90.0 or place.x > 1370.0: return
	var gone := age(float(hook.gone)) if float(hook.gone) > 0.0 else -1.0
	draw_line(Vector2(place.x, CABLE), place + Vector2(0, -6), Color("#0a0c12"), 7.0)
	draw_line(Vector2(place.x, CABLE), place + Vector2(0, -6), Color("#59617a"), 3.0)
	if gone >= 0.0:
		if gone < 1.2: stand("rooftop_1" if bool(hook.lit) else "rooftop_0", place + Vector2(0, 82 + 800 * gone * gone), 88.0, false, Color(0.7, 0.6, 0.6), gone * 3.0)
		return
	var rust := clampf(float(hook.held) / float(state.hold), 0.0, 1.0) if int(state.grabbed) == index else 0.0
	var shake := jitter(5.0 * maxf(0.0, rust - 0.55), 60.0)
	if bool(hook.lit): glow(place + Vector2(0, 40), Vector2(170, 150), Color("#ff9a3c"), 0.5 + 0.08 * pulse(1.1, index * 0.21))
	stand("rooftop_1" if bool(hook.lit) else "rooftop_0", place + Vector2(0, 80) + shake, 88.0, false, Color.WHITE if bool(hook.lit) else Color(0.82, 0.82, 0.95))
	if int(state.ready_hook) == index:
		draw_arc(place + Vector2(0, 26), 58.0 + 5.0 * pulse(3.0), 0, TAU, 36, INK, 9.0)
		draw_arc(place + Vector2(0, 26), 58.0 + 5.0 * pulse(3.0), 0, TAU, 36, CYAN, 4.0)
	if rust > 0.0:
		draw_arc(place, 24, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - rust), 30, INK, 10.0)
		draw_arc(place, 24, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - rust), 30, RED if rust > 0.6 else CREAM, 5.0)


func _draw_swinger() -> void:
	var body := on_screen(state.spot)
	if bool(state.perched):
		draw_rect(Rect2(body.x - 90, body.y + 34, 180, 330), Color("#151827"))
		draw_rect(Rect2(body.x - 98, body.y + 32, 196, 10), Color("#39405a"))
		walker("right", -1.0, body + Vector2(0, 36), 128.0)
		return
	var turn := 0.0
	var art := "rope_down"
	if int(state.grabbed) >= 0:
		var hook := on_screen(Vector2(state.hooks[state.grabbed].x, float(state.hooks[state.grabbed].base) + float(state.hooks[state.grabbed].swing) * sin(now * 2.1 + int(state.grabbed))))
		draw_line(hook, body, INK, 9.0)
		draw_line(hook, body, Color("#c99a57"), 4.0)
		turn = clampf((hook - body).angle() + PI * 0.5, -1.2, 1.2)
		art = "rope_dangle"
	elif not reduced_motion: turn = clampf(float(state.speed.x) * 0.0006 + age(state.fly_at) * 1.2, -0.6, 1.4)
	var speed: Vector2 = state.speed
	if speed.length() > 420.0 and not reduced_motion:
		for streak in 4:
			var from := body - speed.normalized() * (60 + streak * 22) + speed.normalized().orthogonal() * (streak - 1.5) * 18
			draw_line(from, from - speed.normalized() * 44, Color(1, 1, 1, 0.24), 3.0)
	var picture := piece(art)
	var extent := picture.get_size() * 128.0 / picture.get_height()
	draw_set_transform(body, turn)
	draw_texture_rect(picture, Rect2(Vector2(-extent.x * 0.5, -8 if art == "rope_dangle" else -40), extent), false)
	draw_set_transform(Vector2.ZERO)


## Caught by the washing: granny's underpants for a helmet.
func _draw_hung(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0.0, 0.0, 0.05, 0.6 * minf(1.0, gone * 6.0)))
	var bob := 26.0 * exp(-gone * 4.0) * cos(gone * 26.0) if not reduced_motion else 0.0
	var line := 292.0 + bob
	draw_polyline(PackedVector2Array([Vector2(0, 220), Vector2(640, line), Vector2(1280, 220)]), INK, 9.0)
	draw_polyline(PackedVector2Array([Vector2(0, 220), Vector2(640, line), Vector2(1280, 220)]), Color("#c9c3b0"), 4.0)
	traveller(&"up", Vector2(640, line + 362), 390.0, "shocked")
	stand("rooftop_2", Vector2(640, line + 190), 250.0, false, Color.WHITE, 0.06 * sin(now * 3.0) if not reduced_motion else 0.0)
	label(Vector2(640, 186), "這件是三樓阿嬤的。", 34, CREAM, pop_in(gone))
