extends "res://game/minigames/harbor/harbor_view.gd"
## The bay seen from the side: three rows of swell, a lamp that only reaches
## the crests, and a rowing boat that sinks out of sight between two of them.

const Driver = preload("res://game/minigames/arcade/rowing_cargo_driver.gd")
const SURFACE := 520.0
const LAMP := Vector2(146, 146)
const QUAY := 424.0
## The painted post carries its arm to the right; the light belongs over the boats.
const LAMP_FLIPPED := true


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 212)


func _wave(x: float) -> float:
	return pow(0.5 + 0.5 * cos(TAU * (x - float(state.drift)) / Driver.LONG), 1.35)


func _water(x: float) -> float:
	return SURFACE - _wave(x) * Driver.TALL


func _slope(x: float) -> float:
	return atan2(_water(x + 8.0) - _water(x - 8.0), 16.0)


func _draw_backdrop() -> void:
	scenery("swell_bg")


func _draw_scene() -> void:
	_far_row(438.0, 0.42, 0.35, Color("#5f7682"))
	_far_row(470.0, 0.62, 0.62, Color("#8296a0"))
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
	for index in 3: Stage.stand(self, "pile", Vector2(1176.0 + index * 46.0, 740), 300.0)
	Stage.stand(self, "lamp_post", Vector2(1166, QUAY - 20), 178.0, LAMP_FLIPPED)
	Stage.strip(self, "jetty", Vector2(1136, QUAY - 8), Vector2(1300, QUAY - 8), 40.0)
	glow(Vector2(1135, QUAY - 160), Vector2(150, 130), WARM, 0.6)
	glow(Vector2(1180, QUAY - 20), Vector2(110, 40), WARM, 0.35)
	var stacked := mini(int(state.ashore), 6)
	for index in stacked: stand("crate_side", Vector2(1196.0 + (index % 2) * 50.0, QUAY - 22.0 - (index >> 1) * 46.0), 48.0)


func _far_row(level: float, drag: float, tall: float, tint: Color) -> void:
	var drift := float(state.drift) * drag
	var long := Driver.LONG * (0.5 + drag * 0.4)
	Stage.sea(self, "sea_night", 0, 1280, func(x: float) -> float: return level - 34.0 * tall * pow(0.5 + 0.5 * cos(TAU * (x - drift) / long), 1.3), 720, drift, tint)


func _near_row(spot: float, lit: bool) -> void:
	var drift := float(state.drift)
	Stage.sea(self, "sea_night", 0, 1280, func(x: float) -> float: return _water(x) + 14.0, 720, drift)
	if not lit: return
	# The lamp bites the crests, and only the crests.
	var from := clampf(spot - Driver.HALF, 0.0, 1280.0)
	var till := clampf(spot + Driver.HALF, 0.0, 1280.0)
	Stage.sea(self, "sea_night", snappedf(from, Stage.SLICE), till, func(x: float) -> float: return _water(x) + 14.0 if _wave(x) > Driver.SKIM else 9999.0,
			SURFACE - Driver.TALL * Driver.SKIM + 26.0, drift, Color(2.4, 2.3, 2.2))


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
		aside(tag.bind(feet - Vector2(0, 150), str(Driver.PAY[int(state.cargo)]), WARM, 26))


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
