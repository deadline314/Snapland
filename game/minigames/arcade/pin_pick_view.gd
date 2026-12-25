extends "res://game/minigames/jobs/job_view.gd"
## Picture for 撬鎖: a cut-open brass lock on the maintenance door. The only
## instrument is the pick itself, which trembles, and the ring around its tip.

const BODY := Rect2(330, 250, 620, 300)
const PIN_TOP := 268.0
const SHEAR := 402.0
const PIN_REST := 478.0
const TRAVEL := 92.0
const BRASS := Color("#74522a")
const BRASS_LIT := Color("#c79a52")
const BRASS_DARK := Color("#33210f")
const HOLLOW := Color("#0b0d10")


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 208)


func _draw_backdrop() -> void:
	scenery("lock_bg")


func _draw_scene() -> void:
	var clock_to_guard := float(state.guard_at) - now
	var torch := 0.0
	if clock_to_guard <= 0.0: torch = clampf(-clock_to_guard / 0.25, 0.0, 1.0) * clampf((float(state.guard_stay) + clock_to_guard) / 0.25, 0.0, 1.0)
	_draw_guard(clock_to_guard, torch)
	var opened := fade(state.swap_at, 0.75)
	var slide := Vector2(0, -26.0 * sin(opened * PI)) if opened > 0.0 and not reduced_motion else Vector2.ZERO
	var shock := jitter(7.0 * fade(state.slip_at, 0.3))
	draw_set_transform(slide + shock)
	_draw_body(slide + shock)
	draw_set_transform(Vector2.ZERO)
	_draw_pick(slide + shock)
	_draw_tally()
	if torch > 0.0:
		glow(Vector2(640, 420), Vector2(760, 420), Color("#fff3cf"), 0.34 * torch)
	if fade(state.spotted_at, 1.7) > 0.0: _draw_resident()


func _draw_body(offset: Vector2) -> void:
	draw_rect(Rect2(BODY.position + Vector2(10, 16), BODY.size), Color(0, 0, 0, 0.55))
	draw_rect(BODY, BRASS_DARK)
	draw_rect(BODY.grow(-6), BRASS)
	# Rolled light over the round barrel, in hard bands.
	for band in 7:
		var tone := BRASS_LIT.lerp(BRASS, absf(band - 2.0) / 4.0) if band < 6 else BRASS_DARK
		draw_rect(Rect2(BODY.position + Vector2(6, 6 + band * 12), Vector2(BODY.size.x - 12, 12)), Color(tone, 0.55 if band < 5 else 0.25))
	# Milling marks, scratches and the shadow of the frame above.
	for index in 46:
		var spot := Vector2(fposmod(index * 0.61803, 1.0) * (BODY.size.x - 90) + 14, fposmod(index * 0.7548, 1.0) * (BODY.size.y - 30) + 12)
		draw_line(BODY.position + spot, BODY.position + spot + Vector2(14 + index % 5 * 11, (index % 3) - 1), Color(BRASS_LIT if index % 3 == 0 else BRASS_DARK, 0.28), 2.0)
	for step in 5: draw_rect(Rect2(BODY.position + Vector2(6, 6), Vector2(BODY.size.x - 12, 26 - step * 5)), Color(0, 0, 0, 0.09))
	glow(BODY.position + Vector2(310, 40), Vector2(330, 150), Color("#ffd58a"), 0.28)
	draw_rect(Rect2(BODY.position.x + 6, SHEAR - 3, BODY.size.x - 12, 6), BRASS_DARK)
	# Keyway: the slot the pick works in.
	draw_rect(Rect2(BODY.position.x + 40, PIN_REST - 4, BODY.size.x - 40, 48), HOLLOW)
	draw_rect(Rect2(BODY.position.x + 40, PIN_REST + 40, BODY.size.x - 40, 4), BRASS_LIT.darkened(0.2))
	for corner in [Vector2(24, 24), Vector2(24, 276), Vector2(596, 24), Vector2(596, 276)]:
		draw_circle(BODY.position + corner, 9, BRASS_DARK)
		draw_circle(BODY.position + corner + Vector2(-1, -2), 6, BRASS_LIT)
	var pins: Array = state.pins
	for index in pins.size(): _draw_pin(index, pins.size(), offset)


func _pin_x(index: int, count: int) -> float:
	return BODY.position.x + 116.0 + (BODY.size.x - 190.0) * (index + 0.5) / count


func _draw_pin(index: int, count: int, _offset: Vector2) -> void:
	var x := _pin_x(index, count)
	var seated: int = state.seated
	var active := index == seated
	var raised := 0.0
	if index < seated: raised = float(state.pins[index])
	elif active: raised = float(state.lift)
	var shake := 0.0
	if active and not reduced_motion: shake = sin(now * 90.0) * 2.4 * float(state.tremble)
	var foot := PIN_REST - raised * TRAVEL
	draw_rect(Rect2(x - 25, PIN_TOP, 50, PIN_REST - PIN_TOP), HOLLOW)
	draw_rect(Rect2(x - 25, PIN_TOP, 4, PIN_REST - PIN_TOP), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(x + 21, PIN_TOP, 4, PIN_REST - PIN_TOP), BRASS_LIT.darkened(0.35))
	# Spring, driver and key pin ride on each other.
	var driver_top := foot - 104.0
	var coils := 7
	for coil in coils:
		var y := lerpf(PIN_TOP + 4, driver_top - 4, float(coil) / coils)
		draw_line(Vector2(x - 14, y), Vector2(x + 14, y + (driver_top - PIN_TOP) / coils * 0.6), STEEL.darkened(0.25), 3.0)
	_peg(Rect2(x - 17 + shake, driver_top, 34, 46), STEEL)
	var lit := active and float(state.tremble) >= 1.0
	_peg(Rect2(x - 17 + shake, driver_top + 48, 34, 56), Color("#d79a44") if not lit else Color("#ffdf8e"))
	if index < seated:
		glow(Vector2(x, SHEAR), Vector2(46, 26), Color("#ffd98a"), 0.55)
		draw_rect(Rect2(x - 17, SHEAR - 2, 34, 4), Color("#fff0c0"))
	if active and fade(state.slip_at, 0.35) > 0.0:
		glow(Vector2(x, PIN_REST - 40), Vector2(80, 80), RED, 0.6 * fade(state.slip_at, 0.35))
	if index == seated - 1 and fade(state.set_at, 0.4) > 0.0:
		glow(Vector2(x, SHEAR), Vector2(150, 90), Color("#ffe3a0"), 0.8 * fade(state.set_at, 0.4))


func _peg(rect: Rect2, tone: Color) -> void:
	draw_rect(rect, tone.darkened(0.55))
	draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, rect.size.y - 4)), tone)
	draw_rect(Rect2(rect.position + Vector2(6, 4), Vector2(6, rect.size.y - 8)), tone.lightened(0.45))
	draw_rect(Rect2(rect.position + Vector2(rect.size.x - 9, 2), Vector2(7, rect.size.y - 4)), tone.darkened(0.3))


func _draw_pick(offset: Vector2) -> void:
	var count: int = (state.pins as Array).size()
	var tip := Vector2(_pin_x(mini(state.seated, count - 1), count), PIN_REST - float(state.lift) * TRAVEL + 6.0) + offset
	var tremor := float(state.tremble)
	tip += jitter(5.0 * tremor, 70.0)
	var wrist := Vector2(1010, 566 - float(state.lift) * 26.0)
	draw_line(tip + Vector2(0, 5), wrist, Color(0, 0, 0, 0.5), 9.0)
	draw_line(tip, wrist, Color("#5d6b73"), 7.0)
	draw_line(tip + Vector2(0, -2), wrist + Vector2(0, -2), Color("#c7d6dc"), 2.0)
	draw_line(tip, tip + Vector2(-9, -9), Color("#c7d6dc"), 6.0)
	# What the fingers feel: rings that crowd in as the pin comes near.
	if tremor > 0.0:
		var tone := Color("#ffdf8e") if tremor >= 1.0 else COLD
		for ring in 3:
			var phase := fposmod(now * (3.0 + 5.0 * tremor) + ring / 3.0, 1.0) if not reduced_motion else ring / 3.0
			draw_arc(tip, 16.0 + 44.0 * phase * tremor + 6.0, 0, TAU, 22, Color(tone, (1.0 - phase) * tremor), 3.0)
	prop("hand_pick", wrist + Vector2(128, 26) + jitter(3.0 * tremor, 70.0), Vector2(1.5, 1.5))


func _draw_guard(until: float, torch: float) -> void:
	if until > 0.0 and until < float(state.guard_warning):
		# Footsteps first: the gap under the door brightens from one side.
		var near := 1.0 - until / float(state.guard_warning)
		glow(Vector2(lerpf(250, 520, near), 640), Vector2(260, 60), Color("#ffe7b0"), 0.65 * near)
		var beat := fposmod(near * 4.0, 1.0)
		label(Vector2(250, 420), "有腳步聲", 34, Color(WARM, 1.0), 1.0 + 0.12 * (1.0 - beat))
	elif torch > 0.0:
		draw_colored_polygon(PackedVector2Array([Vector2(110, 330), Vector2(1280, 150), Vector2(1280, 690), Vector2(110, 390)]), Color(1.0, 0.94, 0.76, 0.2 * torch))
		glow(Vector2(110, 360), Vector2(130, 130), Color("#fff6dc"), torch)
		readout(Vector2(250, 420), "不要動", 44, RED)


func _draw_tally() -> void:
	for index in int(state.locks):
		if index > 11: break
		var at := Vector2(80 + (index % 6) * 40, 600 + int(index / 6) * 44)
		draw_arc(at + Vector2(0, -10), 9, PI, TAU, 10, STEEL, 4.0)
		draw_rect(Rect2(at + Vector2(-13, -10), Vector2(26, 20)), BRASS)
		draw_rect(Rect2(at + Vector2(-13, -10), Vector2(26, 5)), BRASS_LIT)


func _draw_resident() -> void:
	var elapsed := age(state.spotted_at)
	var rise := pop_in(elapsed, 0.24) * (1.0 - clampf((elapsed - 1.4) / 0.3, 0.0, 1.0))
	draw_rect(Rect2(Vector2(390, 150), Vector2(500, 560)), Color(0.02, 0.02, 0.03, 0.85 * rise))
	glow(Vector2(640, 420), Vector2(420, 400), Color("#ffdf9c"), 0.8 * rise)
	figure("resident", Vector2(640, 716 + (1.0 - rise) * 200), Vector2(1.9, 1.9))
	label(Vector2(930, 300), "門沒有鎖啊", 40, CREAM, rise)
