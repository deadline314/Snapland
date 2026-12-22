extends "res://game/minigames/harbor/harbor_view.gd"
## The bay seen from the side: three rows of swell, a lamp that only reaches
## the crests, and a rowing boat that sinks out of sight between two of them.

const Driver = preload("res://game/minigames/arcade/rowing_cargo_driver.gd")
const SURFACE := 520.0
const LAMP := Vector2(146, 146)
const QUAY := 424.0
const STEP := 16

var _line: PackedVector2Array = []
var _body: PackedVector2Array = []


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 212)
	_line.resize(1280 / STEP + 1)
	_body.resize(_line.size() + 2)


func _wave(x: float) -> float:
	return pow(0.5 + 0.5 * cos(TAU * (x - float(state.drift)) / Driver.LONG), 1.35)


func _water(x: float) -> float:
	return SURFACE - _wave(x) * Driver.TALL


func _slope(x: float) -> float:
	return atan2(_water(x + 8.0) - _water(x - 8.0), 16.0)


func _draw_backdrop() -> void:
	scenery("swell_bg")


func _draw_scene() -> void:
	_far_row(438.0, 0.42, 0.35, Color("#16303a"))
	_far_row(470.0, 0.62, 0.62, Color("#102630"))
	var spot := float(state.light)
	var lit := spot > -900.0
	if bool(state.warned):
		glow(LAMP, Vector2.ONE * (60.0 + 40.0 * pulse(5.0)), COLD, 0.9)
		beam(LAMP, Vector2(40, 440), 40.0, COLD, 0.25 * pulse(6.0))
	if lit:
		glow(LAMP, Vector2(120, 120), COLD, 1.0)
		beam(LAMP, Vector2(spot, SURFACE - Driver.TALL * Driver.SKIM), Driver.HALF, Color("#cfeef2"), 0.75)
	# The pier, and the shed the crates go into.
	_pier()
	_floating()
	_boat()
	_near_row(spot, lit)
	rain(Rect2(0, 122, 1280, 560), 0.16, -0.3)
	_flock()
	vignette(0.45)


## Planks on tarred posts, a lamp for the men with money, tonight's crates.
func _pier() -> void:
	for index in 3:
		var x := 1166.0 + index * 46.0
		draw_rect(Rect2(x - 4, QUAY, 28, 300), INK)
		draw_rect(Rect2(x, QUAY, 20, 300), Color("#241c18"))
		draw_rect(Rect2(x, QUAY, 5, 300), Color("#4a3a30"))
		for ring in 3: draw_rect(Rect2(x - 2, 500.0 + ring * 13.0, 24, 5), Color("#5c6f68", 0.7 - ring * 0.2))
	draw_rect(Rect2(1140, QUAY - 26, 160, 32), INK)
	for index in 5:
		draw_rect(Rect2(1144.0 + index * 30.0, QUAY - 22, 27, 14), Color("#5d4636").darkened(0.12 * (index % 3)))
		draw_rect(Rect2(1144.0 + index * 30.0, QUAY - 22, 27, 3), Color("#a07d5c"))
	draw_rect(Rect2(1144, QUAY - 7, 156, 9), Color("#33261f"))
	draw_rect(Rect2(1158, QUAY - 158, 14, 136), INK)
	draw_rect(Rect2(1161, QUAY - 158, 7, 136), Color("#46535a"))
	draw_rect(Rect2(1128, QUAY - 160, 44, 10), INK)
	draw_rect(Rect2(1122, QUAY - 154, 26, 20), INK)
	draw_rect(Rect2(1126, QUAY - 146, 18, 9), Color("#ffd08a"))
	glow(Vector2(1135, QUAY - 138), Vector2(150, 130), WARM, 0.6)
	glow(Vector2(1180, QUAY - 20), Vector2(110, 40), WARM, 0.35)
	var stacked := mini(int(state.ashore), 6)
	for index in stacked: stand("crate_side", Vector2(1196.0 + (index % 2) * 50.0, QUAY - 22.0 - (index >> 1) * 46.0), 48.0)


func _far_row(level: float, drag: float, tall: float, tone: Color) -> void:
	var drift := float(state.drift) * drag
	for index in _line.size():
		var x := index * STEP
		_line[index] = Vector2(x, level - 34.0 * tall * pow(0.5 + 0.5 * cos(TAU * (x - drift) / (Driver.LONG * (0.5 + drag * 0.4))), 1.3))
	_fill(tone, tone.lightened(0.22), 2.0)


func _fill(tone: Color, crest: Color, thick: float, floor_y := 720.0) -> void:
	for index in _line.size(): _body[index] = _line[index]
	_body[_line.size()] = Vector2(_line[-1].x, floor_y)
	_body[_line.size() + 1] = Vector2(0, floor_y)
	draw_colored_polygon(_body, tone)
	draw_polyline(_line, crest, thick)


func _near_row(spot: float, lit: bool) -> void:
	for index in _line.size(): _line[index] = Vector2(index * STEP, _water(index * STEP) + 16.0)
	_fill(Color("#0a1c25"), Color("#3f6670"), 4.0)
	for band in 3:
		var tone := Color("#1b3a45")
		for index in _line.size() - 1:
			var x := index * STEP
			if chance(floorf((x - float(state.drift)) / STEP) + band * 31.0) < 0.36:
				draw_rect(Rect2(x, _water(x) + 44.0 + band * 40.0, 22, 4), tone.darkened(band * 0.18))
	# Foam sits on the crests, and that is where the lamp bites.
	for index in _line.size():
		var x := index * STEP
		var rise := _wave(x)
		if rise > 0.62:
			var bright := lit and absf(x - spot) < Driver.HALF
			draw_rect(Rect2(x - 8, _water(x) + 12.0, 16, 4.0 + 7.0 * (rise - 0.6)), Color("#e8fbff") if bright else Color(FOAM, 0.75))
	if lit:
		for index in _line.size():
			var x := index * STEP
			if absf(x - spot) < Driver.HALF and _wave(x) > Driver.SKIM:
				draw_rect(Rect2(x - 8, _water(x) + 16.0, 16, 26.0 * (_wave(x) - Driver.SKIM) + 6.0), Color("#cfeef2", 0.6))


func _floating() -> void:
	var crates: Dictionary = state.crates
	for crest: int in crates:
		if not crates[crest]: continue
		var x: float = float(state.drift) + crest * Driver.LONG
		if x < -60.0 or x > 1120.0: continue
		var bob := 0.0 if reduced_motion else sin(now * 2.6 + crest) * 0.08
		glow(Vector2(x, _water(x) - 14), Vector2(60, 46), WARM, 0.22)
		stand("crate_side", Vector2(x, _water(x) + 26.0), 66.0, bob)


func _boat() -> void:
	var fall := fallen()
	var x := float(state.boat)
	var landed := age(float(state.landed_at))
	var feet := Vector2(x, _water(x) + 34.0)
	var lean := _slope(x) * 0.8
	if not reduced_motion and int(state.rowing) != 0: lean += sin(float(state.row_at) * TAU) * 0.06
	if fall >= 0.0:
		# Kept in the lamp while the crates go down and something else comes up.
		beam(LAMP, feet - Vector2(0, 50), 110.0, Color("#eafcff"), 0.95 * (1.0 - smoothstep(0.8, 1.0, fall)))
		feet += jitter(5.0 * (1.0 - fall))
		feet.y += 30.0 * smoothstep(0.55, 0.9, fall)
		lean += 0.22 * sin(fall * 9.0)
	elif landed < float(state.turnaround):
		var part := landed / float(state.turnaround)
		feet = Vector2(lerpf(Driver.PIER, Driver.PIER + 60.0, part), _water(Driver.PIER) + 34.0)
		for index in int(state.landed):
			var hop := clampf(part * 1.6 - index * 0.16, 0.0, 1.0)
			lay("crate_side", Vector2(feet.x - 30.0 + 90.0 * hop, feet.y - 70.0 - 150.0 * sin(hop * PI * 0.7)), 56.0, hop * 3.0, false, Color(1, 1, 1, 1.0 - smoothstep(0.85, 1.0, hop)))
	var tint := Color.WHITE.lerp(Color("#5d7684"), 0.35 * (1.0 - _wave(x)))
	for index in int(state.cargo):
		stand("crate_side", feet + Vector2(-46.0 + (index % 2) * 40.0 - (index >> 1) * -8.0, -30.0 - (index >> 1) * 36.0).rotated(lean), 46.0, lean, false, tint)
	stand("boat_row", feet, 132.0, lean, float(state.push) < -40.0, tint)
	if float(state.exposed) > 0.0 and fall < 0.0:
		label(feet - Vector2(0, 160), "!", 60, RED, 1.0 + 0.3 * float(state.exposed), 1.0, true, _digits)
	if int(state.cargo) > 0 and fall < 0.0 and landed > 0.8:
		tag(feet - Vector2(0, 150), str(Driver.PAY[int(state.cargo)]), WARM, 26)


## The customs men find nothing but bath toys.
func _flock() -> void:
	var fall := fallen()
	if fall < 0.1: return
	var x := float(state.boat)
	for index in 3 + int(state.lost) * 4:
		var start := 0.1 + index * 0.028
		var part := (fall - start) / 0.62
		if part < 0.0 or part > 1.0: continue
		var side := chance(index) * 2.0 - 1.0
		var at := Vector2(x + side * 330.0 * part, _water(x) + 20.0 - 330.0 * (0.6 + 0.4 * chance(index + 9)) * 4.0 * part * (1.0 - part) + 40.0 * part)
		lay("duck", at, 46.0, side * part * 7.0 if not reduced_motion else 0.0, side < 0.0)
	spray(Vector2(x, _water(x)), fall * float(state.down_for) - 0.1, 150.0, 22)
