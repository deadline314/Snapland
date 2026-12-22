extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 雨夜外送: the street scrolls past behind the runner, each tarp
## shows how much water it holds, and a sheet of rain is a wall you can see coming.

const Driver = preload("res://game/minigames/arcade/rain_courier_driver.gd")
const LEAD := 400.0
const GROUND := 604.0
const EAVES := 322.0
const STREET := 1664.0
const CLOTH: Array[Color] = [Color("#3c5560"), Color("#6b2f46"), Color("#54506b"), Color("#4d5a3f")]
const FOLK := ["folk_0", "folk_1", "folk_2", "folk_3", "folk_4", "folk_5"]

var _skin: PackedVector2Array = []


func _set_the_stage() -> void:
	word_anchor = Vector2(LEAD, 250)


func on_screen(x: float) -> float:
	return x - float(state.at) + LEAD


func _draw_backdrop() -> void:
	var wall := piece("street")
	draw_rect(Rect2(Vector2.ZERO, DESIGN), NIGHT_BLUE)
	if wall == null: return
	var shift := fposmod(float(state.at) * 0.86, STREET * 2.0)
	for tile in 3:
		# Every second strip is mirrored, so the street has no visible seam.
		var left := tile * STREET - shift
		if left > 1280.0 or left < -STREET: continue
		if tile % 2 == 1:
			draw_set_transform(Vector2(left + STREET, 0), 0.0, Vector2(-1, 1))
			draw_texture_rect(wall, Rect2(0, 0, STREET, 720), false)
			draw_set_transform(Vector2.ZERO)
		else: draw_texture_rect(wall, Rect2(left, 0, STREET, 720), false)


func _draw_scene() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.07, 0.16))
	rain(Rect2(0, 60, 1280, 560), 0.2)
	puddle_rings(Rect2(0, GROUND - 6, 1280, 80))
	for roof: Dictionary in state.roofs:
		if bool(roof.door): _draw_door(roof)
	for roof: Dictionary in state.roofs: _draw_roof(roof)
	_draw_runner()
	for left: float in state.sheets: _draw_sheet(on_screen(left))
	var burst := age(state.burst_at)
	if burst < 0.8:
		var x := on_screen(state.burst_spot)
		if burst < 0.24: draw_rect(Rect2(x - 46, EAVES + 40, 92, (GROUND - EAVES - 40) * minf(1.0, burst / 0.08)), Color(0.72, 0.85, 0.95, 0.75))
		splash(Vector2(x, GROUND), burst - 0.06, 1.4, Color("#c4dcec"), 26)
	vignette(0.45)
	var gone := dazed()
	word_anchor = Vector2(LEAD, 250) if gone < 0.0 else Vector2(1010, 330)
	if gone >= 0.0: _draw_soaked(gone)


## The dry patch, the poles, then the cloth with its belly of water.
func _draw_roof(roof: Dictionary) -> void:
	var left := on_screen(roof.x)
	var wide := float(roof.wide)
	if left > 1330.0 or left + wide < -60.0: return
	var tone := CLOTH[int(roof.seat) % CLOTH.size()]
	var folded := clampf(age(float(roof.fold)) / 0.35, 0.0, 1.0) if float(roof.fold) > -90.0 else 0.0
	for x: float in [left + 8.0, left + wide - 8.0]:
		draw_line(Vector2(x, EAVES), Vector2(x, GROUND - 2), Color("#12141c"), 9.0)
		draw_line(Vector2(x - 1, EAVES), Vector2(x - 1, GROUND - 2), Color("#4b5263"), 4.0)
	if bool(roof.burst):
		# Rags where the cloth was.
		for index in 5:
			var x := left + wide * (0.1 + 0.2 * index)
			var sway := 6.0 * sin(now * 5.0 + index) if not reduced_motion else 0.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 14, EAVES), Vector2(x + 14, EAVES), Vector2(x + sway, EAVES + 34 + index % 3 * 16)]), tone.darkened(0.25))
		draw_line(Vector2(left, EAVES), Vector2(left + wide, EAVES), Color("#39414f"), 5.0)
		return
	var full := clampf(float(roof.load), 0.0, 1.0)
	var span := wide * (1.0 - 0.82 * folded)
	if folded <= 0.0:
		# Dry stones under the cloth.
		draw_rect(Rect2(left + 8, GROUND - 4, wide - 16, 62), Color(0.02, 0.02, 0.05, 0.42))
		draw_rect(Rect2(left + 10, EAVES + 20, wide - 20, GROUND - EAVES - 20), Color(0.03, 0.03, 0.07, 0.36))
	var shake := jitter(1.0 + 5.0 * maxf(0.0, full - 0.68), 61.0).x if full > 0.68 else 0.0
	var belly := 12.0 + 74.0 * full
	_skin.clear()
	_skin.append(Vector2(left - 12, EAVES - 34))
	_skin.append(Vector2(left - 12 + span + 24, EAVES - 34))
	for step in 13:
		var part := 1.0 - step / 12.0
		_skin.append(Vector2(left - 12 + (span + 24) * part + shake, EAVES + 4 + belly * sin(PI * part)))
	draw_colored_polygon(_skin, tone.darkened(0.42))
	for stripe in range(0, 12, 2):
		var a := stripe / 12.0
		var b := (stripe + 1) / 12.0
		var x0 := left - 12 + (span + 24) * a
		var x1 := left - 12 + (span + 24) * b
		draw_colored_polygon(PackedVector2Array([Vector2(x0, EAVES - 34), Vector2(x1, EAVES - 34), Vector2(x1 + shake, EAVES + 4 + belly * sin(PI * b)), Vector2(x0 + shake, EAVES + 4 + belly * sin(PI * a))]), tone)
	# The water shows through as a pale lens; it turns red-hot white near the end.
	if full > 0.15:
		for step in 11:
			var part := 0.12 + 0.76 * step / 10.0
			var x := left - 12 + (span + 24) * part + shake
			var low := EAVES + 4 + belly * sin(PI * part)
			draw_line(Vector2(x, low - belly * 0.42 * full), Vector2(x, low - 2), Color(0.7, 0.86, 0.95, 0.2 + 0.4 * full), span / 12.0)
		var drip := fposmod(now * (0.8 + 2.5 * full) + float(roof.seat) * 0.3, 1.0)
		if not reduced_motion: draw_rect(Rect2(left + wide * 0.5 - 2, EAVES + belly + (GROUND - EAVES - belly) * drip * drip, 4, 12), Color(0.8, 0.92, 1.0, 0.8))
	if full > 0.68: label(Vector2(left + wide * 0.5, EAVES - 52), "要破了", 22, RED, 1.0 + 0.1 * pulse(3.0))
	draw_line(Vector2(left - 12, EAVES - 35), Vector2(left + span + 12, EAVES - 35), Color(PINK, 0.8), 3.0)


func _draw_door(roof: Dictionary) -> void:
	var x := on_screen(float(roof.x) + float(roof.wide) * 0.6)
	if x < -160.0 or x > 1440.0: return
	glow(Vector2(x, GROUND - 90), Vector2(150, 170), WARM, 0.45 if not bool(roof.served) else 0.16)
	draw_rect(Rect2(x - 48, GROUND - 190, 96, 190), Color("#080a10"))
	draw_rect(Rect2(x - 40, GROUND - 182, 80, 182), Color(WARM, 0.5 if not bool(roof.served) else 0.14))
	var who: String = FOLK[int(roof.seat) / Driver.LEG % FOLK.size()]
	var hop := absf(sin(now * 6.0)) * 6.0 if not bool(roof.served) and not reduced_motion else 0.0
	stand(who, Vector2(x + 6, GROUND + 2 - hop), 150.0, false, Color(0.92, 0.9, 1.0))
	if not bool(roof.served): neon_text(Vector2(x, EAVES - 66), "叫餐的", 26, WARM)


func _draw_runner() -> void:
	var gone := dazed()
	var feet := Vector2(LEAD, GROUND + 16)
	ground_shadow(feet, Vector2(46, 10), 0.6)
	var fast := absf(float(state.pace)) > 60.0
	if gone < 0.0:
		var beat := float(state.walked) / 44.0 if fast else now * 1.6
		walker("right" if int(state.facing) > 0 else "left", float(state.walked) if fast else -1.0, feet, 150.0, true)
		_draw_box(feet + Vector2(50 * int(state.facing), -66 + (4.0 * sin(beat * PI) if fast else 0.0)), float(state.box))
	var handed := age(state.serve_at)
	if handed < 0.7:
		var spot := Vector2(on_screen(state.serve_spot), GROUND - 150 - 60 * handed)
		_draw_box(spot, 1.0)
		splash(spot, handed, 0.6, WARM, 10)


## The box itself is the gauge: paper darkens from the bottom as it soaks.
func _draw_box(at: Vector2, dry: float) -> void:
	var rect := Rect2(at - Vector2(23, 24), Vector2(46, 44))
	var sag := 6.0 * (1.0 - dry)
	var wobble := jitter(2.4, 40.0) if dry < 0.35 else Vector2.ZERO
	rect.position += wobble
	draw_rect(Rect2(rect.position + Vector2(-4, -4), rect.size + Vector2(8, 8 + sag)), INK)
	draw_rect(rect, Color("#e8dcc0"))
	var wet := rect.size.y * (1.0 - dry)
	draw_rect(Rect2(rect.position + Vector2(-2 * float(dry < 0.5), rect.size.y - wet), Vector2(rect.size.x + 4 * float(dry < 0.5), wet + sag)), Color("#7d6146"))
	draw_rect(Rect2(rect.position + Vector2(0, 8), Vector2(rect.size.x, 5)), Color("#b03a4a"))
	draw_arc(rect.position + Vector2(23, 0), 13, PI, TAU, 10, Color("#b9c4cc"), 3.0)
	if dry > 0.6 and not reduced_motion:
		for index in 2:
			var part := fposmod(now * 0.8 + index * 0.5, 1.0)
			draw_circle(rect.position + Vector2(14 + index * 18 + 5 * sin(part * 7.0), -14 - 34 * part), 5.0 * (1.0 - part * 0.5), Color(1, 1, 1, 0.32 * (1.0 - part)))


func _draw_sheet(x: float) -> void:
	if x > 1280.0 or x < -Driver.SHEET_WIDE - 40.0:
		if x > 1280.0:
			# A sheet about to turn up shows as a white edge first.
			draw_rect(Rect2(1262, 150, 18, 500), Color(0.8, 0.92, 1.0, 0.25 * clampf(1.0 - (x - 1280.0) / 400.0, 0.0, 1.0)))
		return
	var clock := 0.0 if reduced_motion else now
	draw_colored_polygon(PackedVector2Array([Vector2(x + 60, 122), Vector2(x + Driver.SHEET_WIDE + 60, 122), Vector2(x + Driver.SHEET_WIDE, GROUND + 40), Vector2(x, GROUND + 40)]), Color(0.62, 0.78, 0.92, 0.16))
	for index in 46:
		var column := fposmod(index * 0.61803, 1.0) * Driver.SHEET_WIDE
		var fall := fposmod(index * 0.7549 + clock * 3.4, 1.0)
		var from := Vector2(x + 60 + column - 60 * fall, 122 + (GROUND - 90) * fall)
		var blocked := false
		for roof: Dictionary in state.roofs:
			if not bool(roof.burst) and float(roof.fold) < -90.0 and from.y > EAVES - 60 and from.x > on_screen(roof.x) and from.x < on_screen(roof.x) + float(roof.wide): blocked = true
		if not blocked: draw_line(from, from + Vector2(-8, 74), Color(0.86, 0.95, 1.0, 0.62), 3.0)
	splash(Vector2(x + 40, GROUND), fposmod(clock, 0.4), 0.5)


## The bottom drops out: noodles for a wig, the bowl for a hat.
func _draw_soaked(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.55 * minf(1.0, gone * 6.0)))
	var feet := Vector2(640, 640)
	glow(feet + Vector2(0, -170), Vector2(320, 260), PINK, 0.3)
	traveller(&"up" if gone < 0.3 else &"idle", feet, 390.0, "soaked")
	var drop := lerpf(-240.0, 0.0, minf(1.0, gone * 5.0)) if not reduced_motion else 0.0
	var crown := feet + Vector2(0, -326 + drop)
	for strand in 11:
		var x := (strand - 5) * 19.0
		var long := 64.0 + 30.0 * absf(sin(strand * 2.3))
		var sway := 7.0 * sin(now * 4.0 + strand) if not reduced_motion else 0.0
		draw_polyline(PackedVector2Array([crown + Vector2(x * 0.6, -4), crown + Vector2(x * 1.2, long * 0.5), crown + Vector2(x * 1.3 + sway, long)]), INK, 12.0)
		draw_polyline(PackedVector2Array([crown + Vector2(x * 0.6, -4), crown + Vector2(x * 1.2, long * 0.5), crown + Vector2(x * 1.3 + sway, long)]), Color("#e9c77a"), 7.0)
	lay("bowl_broken", crown + Vector2(0, -46), 190.0, PI + 0.12)
	splash(feet, gone * 1.2, 1.3)
	label(Vector2(262, 330), "客人說這碗算你的。", 32, CREAM, pop_in(gone))
