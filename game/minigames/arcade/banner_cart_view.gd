extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 布幌換招牌: the sign fills the middle, the inspector's torch is a
## cone on the wet ground, and everything he could object to is above it.

const Driver = preload("res://game/minigames/arcade/banner_cart_driver.gd")
const GROUND := 640.0
const SIGN := Rect2(388, 170, 496, 106)
const WARES := ["goods_0", "goods_1", "goods_2", "goods_6"]


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 336)


func _draw_backdrop() -> void:
	spread("shopfront", Rect2(0, 100, 1280, 720))


func _draw_scene() -> void:
	_draw_stall()
	if dazed() < 0.0: _draw_sign()
	for person: Dictionary in state.people:
		if person.kind != "guest": _draw_beam(person)
	var order: Array = state.people.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.kind == "guest" and b.kind != "guest")
	for person: Dictionary in order: _draw_person(person)
	rain(Rect2(0, 120, 1280, 540), 0.2)
	puddle_rings(Rect2(0, 600, 1280, 60), 10)
	_draw_notice()
	vignette(0.4)
	var gone := dazed()
	word_anchor = Vector2(640, 336) if gone < 0.0 else Vector2(400, 336)
	if gone >= 0.0: _draw_raided(gone)


func _draw_stall() -> void:
	var real := bool(state.real)
	glow(Vector2(640, 470), Vector2(330, 210), PINK if real else COLD, 0.42 if real else 0.16)
	# The player behind the counter, and what lies on it.
	traveller(&"up" if age(state.flip_at) < 0.2 else (&"idle" if real else &"nose"), Vector2(640, 560), 168.0)
	draw_rect(Rect2(470, 508, 340, 92), INK)
	draw_rect(Rect2(476, 514, 328, 80), Color("#241c2c"))
	draw_rect(Rect2(462, 500, 356, 14), Color("#54445e"))
	for index in 4:
		var x := 520.0 + index * 80.0
		if real: lay(WARES[index], Vector2(x, 484), 52.0)
		else:
			# Shoes and a tin of polish.
			draw_rect(Rect2(x - 22, 484, 44, 15), INK)
			draw_rect(Rect2(x - 20, 486, 36, 10), Color("#6b3d2b") if index % 2 == 0 else Color("#22242c"))
			draw_rect(Rect2(x - 20, 472, 18, 16), Color("#6b3d2b") if index % 2 == 0 else Color("#22242c"))


## The board turns over on a bar; both faces are lettered the same size.
func _draw_sign() -> void:
	var turned := clampf(age(state.flip_at) / Driver.FLIP, 0.0, 1.0)
	var real := bool(state.real) == (turned >= 0.5)
	var tall := maxf(0.06, absf(cos(turned * PI)))
	var middle := SIGN.get_center() + (jitter(5.0) if float(state.notice) > 0.3 else Vector2.ZERO)
	var rect := Rect2(middle.x - SIGN.size.x * 0.5, middle.y - SIGN.size.y * 0.5 * tall, SIGN.size.x, SIGN.size.y * tall)
	if real: glow(middle, Vector2(330, 190), PINK, 0.55)
	draw_rect(rect.grow(8), INK)
	draw_rect(rect, Color("#2a0f22") if real else Color("#cfc7b2"))
	if tall < 0.55: return
	if real:
		tube(rect.position + Vector2(10, 10), Vector2(rect.end.x - 10, rect.position.y + 10), PINK, 4.0)
		tube(Vector2(rect.position.x + 10, rect.end.y - 10), rect.end - Vector2(10, 10), PINK, 4.0)
		neon_text(middle, "什麼都賣", int(66 * tall), PINK)
	else:
		draw_rect(rect.grow(-8), Color("#6e6656"), false, 3.0)
		label(middle, "擦鞋 十元", int(60 * tall), Color("#35302a"), 1.0, 1.0, false, _display)


func _draw_beam(person: Dictionary) -> void:
	if dazed() >= 0.0: return
	var way := float(person.dir)
	var from := Vector2(float(person.x) + way * 26.0, GROUND - 96)
	var hot := float(state.notice) > 0.0 and bool(state.real)
	var tone := RED if hot else Color("#ffe9a8")
	var strength := 0.34 if person.state != "turn" else 0.08
	draw_polygon(PackedVector2Array([from, from + Vector2(way * Driver.SIGHT, -120), from + Vector2(way * Driver.SIGHT, 96)]), PackedColorArray([Color(tone, strength + 0.2), Color(tone, strength * 0.2), Color(tone, strength * 0.2)]))


func _draw_person(person: Dictionary) -> void:
	var feet := Vector2(person.x, GROUND)
	var bob := absf(sin(float(person.x) * 0.045)) * 5.0 if not reduced_motion else 0.0
	ground_shadow(feet + Vector2(0, 2), Vector2(40, 9), 0.5)
	var right := float(person.dir) > 0.0
	if person.kind == "guest":
		if person.state == "deal":
			stand("folk_%d" % (int(person.look) % 6), feet + Vector2(0, 8), 190.0)
			var part := clampf(float(person.deal), 0.0, 1.0)
			var at := feet + Vector2(0, -218)
			draw_arc(at, 20, 0, TAU, 28, INK, 12.0)
			draw_arc(at, 20, -PI * 0.5, -PI * 0.5 + TAU * part, 28, GOLD, 7.0)
			if not bool(state.real): label(at, "?", 26, CREAM)
			return
		stand("folk_side_%d" % (int(person.look) % 5), feet - Vector2(0, bob), 186.0, right)
		if bool(person.get("happy", false)): lay(WARES[int(person.look) % 4], feet + Vector2(0, -204), 34.0)
		return
	if person.state == "turn":
		stand("inspector_1", feet, 196.0, right)
		label(feet + Vector2(0, -230), "?", 50, GOLD, 1.0 + 0.15 * pulse(6.0))
	elif person.kind == "plain": stand("inspector_3", feet - Vector2(0, bob), 214.0, right)
	else: stand("inspector_0", feet - Vector2(0, bob), 196.0, right)


func _draw_notice() -> void:
	if float(state.notice) <= 0.02: return
	var at := Vector2(SIGN.end.x + 58, 222)
	draw_arc(at, 27, 0, TAU, 32, INK, 13.0)
	draw_arc(at, 27, -PI * 0.5, -PI * 0.5 + TAU * float(state.notice), 32, RED, 8.0)
	label(at, "!", 34, RED)


## He walks off with the sign on his back; the player is left with a brush.
func _draw_raided(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.6 * minf(1.0, gone * 6.0)))
	traveller(&"idle", Vector2(430, 640), 330.0, "sorry")
	draw_rect(Rect2(520, 520, 44, 16), Color("#6b3d2b"))
	for bristle in 7: draw_rect(Rect2(522 + bristle * 6, 536, 3, 12), CREAM)
	var x := 800.0 + maxf(0.0, gone - 0.35) * 640.0
	stand("inspector_2" if gone < 0.35 else "inspector_0", Vector2(x, 640), 350.0, gone >= 0.35)
	if gone >= 0.35:
		draw_set_transform(Vector2(x - 60, 350), -0.2)
		draw_rect(Rect2(-150, -54, 300, 108), INK)
		draw_rect(Rect2(-144, -48, 288, 96), Color("#2a0f22"))
		label(Vector2(0, 0), "什麼都賣", 46, PINK)
		draw_set_transform(Vector2.ZERO)
