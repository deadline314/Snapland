extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 顧三支串: the skewer itself is the gauge. Its colour, its smoke
## and its flames are all there is to read; the dots under it are the side
## already done.

const Driver = preload("res://game/minigames/arcade/skewer_grill_driver.gd")
const LANE_X: Array[float] = [380.0, 640.0, 900.0]
const COUNTER := 262.0
const GRATE := 470.0
const TALL := 268.0
const KEYS: Array[String] = ["←", "↑", "→"]
const DONE: Array[Color] = [Color("#d8a9a0"), Color("#d49a45"), Color("#ffb52e"), Color("#1a1412")]


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 210)


func _draw_backdrop() -> void:
	scenery("grill")


func _draw_scene() -> void:
	rain(Rect2(0, 100, 1280, 240), 0.16)
	_draw_guest()
	# The counter and the grill stand in front of him.
	var stove := piece("grill")
	if stove != null: draw_texture_rect_region(stove, Rect2(0, COUNTER, 1280, 720 - COUNTER), Rect2(0, COUNTER * 0.5, 640, (720 - COUNTER) * 0.5))
	for lane in 3: glow(Vector2(LANE_X[lane], GRATE + 40), Vector2(150, 130), Color("#ff5a2c"), 0.22 + 0.06 * pulse(1.3, lane * 0.3))
	for lane in 3: _draw_stick(lane, state.sticks[lane])
	for toss: Dictionary in state.flying: _draw_toss(toss)
	_draw_cat()
	vignette(0.35)
	var gone := dazed()
	word_anchor = Vector2(640, 210) if gone < 0.0 else Vector2(1000, 360)
	if gone >= 0.0: _draw_scorched(gone)


## The man who never pays leans in over the counter; a black skewer cures him.
func _draw_guest() -> void:
	var spat := age(state.spat_at)
	if bool(state.free):
		var late := clampf(age(state.free_at) / 0.25, 0.0, 1.0)
		var hop := 6.0 * absf(sin(now * 7.0)) if not reduced_motion else 0.0
		stand("inspector_0", Vector2(1000, 470 + 180 * (1.0 - late) - hop), 330.0)
		_say_in_cloud(Vector2(850, 196), "白吃", GOLD)
		# How long he keeps his mouth open.
		var left := clampf(1.0 - age(state.free_at) / Driver.FREE_SECONDS, 0.0, 1.0)
		aside(func() -> void: pen.draw_rect(Rect2(790, 236, 160, 8), Color(0, 0, 0, 0.6))) # flat: meter
		aside(func() -> void: pen.draw_rect(Rect2(790, 236, 160 * left, 8), GOLD)) # flat: meter
	elif spat < 1.5:
		var run := maxf(0.0, spat - 0.55) * 900.0
		stand("inspector_2", Vector2(1000 + run, 470) + jitter(4.0), 340.0, spat > 0.55, Color(1.0, 0.72, 0.66))
		if spat < 0.6:
			for puff in 5: draw_circle(Vector2(900 - puff * 34 * spat * 3.0, 250 + 10 * sin(puff * 2.0)), 16.0 - puff * 2.0, Color(0.05, 0.04, 0.04, 0.8)) # flat: particle


func _say_in_cloud(at: Vector2, line: String, tone: Color) -> void:
	var wide := label_width(line, 30) + 44.0
	draw_rect(Rect2(at - Vector2(wide * 0.5, 28), Vector2(wide, 54)), Color(0.03, 0.03, 0.06, 0.86)) # flat: mark
	draw_rect(Rect2(at - Vector2(wide * 0.5, 28), Vector2(wide, 54)), Color(tone, 0.8), false, 3.0) # flat: mark
	label(at, line, 30, tone)


func _draw_stick(lane: int, stick: Dictionary) -> void:
	var at := Vector2(LANE_X[lane], GRATE)
	if float(stick.cold) > 0.0:
		_draw_key(lane, stick, false)
		return
	var heat := float(stick.heat[stick.side])
	var fresh := clampf(age(float(stick.born)) / 0.2, 0.0, 1.0)
	at.y -= 60.0 * (1.0 - fresh)
	var flaring := age(float(stick.flare)) < 2.4 and float(stick.flare) > -50.0
	if flaring: _flames(at + Vector2(0, 110), 1.15)
	var turned := age(float(stick.turn_at))
	var flip := absf(cos(minf(1.0, turned / 0.24) * PI)) if turned < 0.24 else 1.0
	if turned < 0.24: at.y -= 46.0 * sin(turned / 0.24 * PI)
	_draw_meat(int(stick.kind), at, heat, Vector2(maxf(0.08, flip), 1.0))
	# Smoke thickens and blackens with the heat.
	if heat > 0.35 and not reduced_motion:
		for puff in 4:
			var part := fposmod(now * (0.5 + 0.4 * heat) + puff * 0.25 + lane * 0.1, 1.0)
			var tone := Color(0.85, 0.82, 0.85).lerp(Color(0.08, 0.06, 0.07), clampf((heat - 0.75) / 0.4, 0.0, 1.0))
			draw_circle(at + Vector2(16 * sin(part * 5.0 + puff * 2.0), -110 - 130 * part), 10.0 + 22.0 * part, Color(tone, 0.3 * (1.0 - part) * clampf(heat, 0.0, 1.0))) # flat: particle
	var mark := Driver.grade(heat)
	if mark == 2:
		glow(at, Vector2(120, 170), GOLD, 0.3 + 0.14 * pulse(4.0))
		if heat > 0.88: label(at + Vector2(76, -96), "!", 54, GOLD, 1.0 + 0.16 * pulse(6.0))
	elif mark == 3: _flames(at + Vector2(0, 80), 0.6 + heat * 0.5)
	if float(stick.paw) > 0.0:
		var reach := clampf(age(float(stick.paw)) / 0.35, 0.0, 1.0)
		var from := -1.0 if lane == 0 else 1.0
		var spot := at + Vector2(from * lerpf(330.0, 178.0, reach), 54 + (3.0 * sin(now * 20.0) if not reduced_motion else 0.0))
		stand("cat_2", spot, 118.0, lane == 0)
		readout(at + Vector2(from * 172, -92), "拍牠", 30, GOLD, 1.0 + 0.12 * pulse(5.0))
	_draw_key(lane, stick, true)


## Raw, golden and charred are one picture that keeps cooking.
func _draw_meat(kind: int, at: Vector2, heat: float, grow := Vector2.ONE, tall := TALL, turn := 0.0) -> void:
	var golden := smoothstep(0.25, 0.86, heat)
	var burnt := smoothstep(0.98, 1.36, heat)
	var char_tone := Color.WHITE.lerp(Color(0.16, 0.12, 0.12), burnt)
	var raw := piece("food_%d" % kind)
	# Corn browns in its own shape.
	var brown := "food_%d" % (kind + 4 if kind != 2 else 2)
	var done := piece(brown)
	if raw == null or done == null: return
	var toast := char_tone * (Color.WHITE if kind != 2 else Color(0.86, 0.56, 0.3))
	if golden < 1.0: lay("food_%d" % kind, at, raw.get_width() * tall / raw.get_height(), turn, char_tone, grow)
	if golden > 0.0: lay(brown, at, done.get_width() * tall / done.get_height(), turn, Color(toast, golden), grow)


func _flames(at: Vector2, force: float) -> void:
	for tongue in 7:
		var x := (tongue - 3) * 17.0
		var lick := 0.7 if reduced_motion else 0.6 + 0.4 * sin(now * (13.0 + tongue) + tongue * 2.1)
		var tall := (92.0 - absf(x) * 1.0) * force * lick
		var wide := 38.0 * minf(2.2, 0.6 + force * 0.4)
		Stage.fill(self, "flame" if tongue % 2 == 0 else "flame_low", Rect2(at.x + x * maxf(1.0, force * 0.5) - wide * 0.5, at.y - tall, wide * (1.0 if int(now * 9.0 + tongue) % 2 == 0 or reduced_motion else -1.0), tall), Color(1.3, 1.2, 1.1, 0.94))


func _draw_key(lane: int, stick: Dictionary, live: bool) -> void:
	var at := Vector2(LANE_X[lane], 634)
	key_cap(at, KEYS[lane], float(stick.cold) > 0.0, 26)
	if not live: return
	readout(at + Vector2(62, 0), "翻面" if int(stick.side) == 0 else "上桌", 22, CREAM if int(stick.side) == 0 else GOLD)
	if int(stick.side) == 1: aside(_draw_first_side.bind(at, stick))


## Flat: mark
func _draw_first_side(at: Vector2, stick: Dictionary) -> void:
	pen.draw_circle(at + Vector2(-58, 0), 14, INK)
	pen.draw_circle(at + Vector2(-58, 0), 10, DONE[Driver.grade(float(stick.heat[0]))])


func _draw_toss(toss: Dictionary) -> void:
	var part := clampf(age(float(toss.at)) / Driver.TOSS, 0.0, 1.0)
	var from := Vector2(LANE_X[int(toss.lane)], GRATE)
	var to := Vector2(980, 250) if bool(toss.free) else Vector2(from.x + (from.x - 640) * 0.4, 262)
	var at := from.lerp(to, part) + Vector2(0, -150 * sin(part * PI))
	var marks: Array = toss.marks
	var worst := maxi(int(marks[0]), int(marks[1]))
	_draw_meat(int(toss.kind), at, [0.1, 0.6, 0.9, 1.4][worst] if not marks.has(0) else 0.1, Vector2.ONE, lerpf(TALL, 120.0, part), part * TAU * (0.0 if reduced_motion else 1.0))


func _draw_cat() -> void:
	var fled := age(state.cat_at)
	if fled < 1.3: stand("cat_3", Vector2(1160 - 1300 * fled, 348), 128.0)
	var slapped := age(state.slap_at)
	if slapped < 0.7: stand("cat_1", Vector2(1080 + 420 * slapped, 350 - 60 * sin(slapped / 0.7 * PI)), 104.0, true)


## Eyebrows gone, hair smoking, still holding the stick.
func _draw_scorched(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0.05, 0.01, 0.0, 0.62 * minf(1.0, gone * 6.0))) # flat: shadow
	var feet := Vector2(640, 650)
	glow(feet + Vector2(0, -190), Vector2(460, 330), Color("#ff8a3c"), 0.75)
	if gone < 0.22: _flames(feet + Vector2(0, 0), 5.2)
	traveller(&"idle", feet, 420.0, "shocked", Color.WHITE.lerp(Color(0.42, 0.36, 0.36), minf(1.0, gone * 5.0)))
	for puff in 6:
		var part := fposmod(gone * 1.6 + puff / 6.0, 1.0)
		draw_circle(feet + Vector2((puff - 2.5) * 34, -400 - 90 * part), 16.0 + 18.0 * part, Color(0.1, 0.09, 0.1, 0.8 * (1.0 - part))) # flat: particle
	_draw_meat(int(state.sticks[state.face_lane].kind), feet + Vector2(150, -170), 1.5, Vector2.ONE, 220.0, 0.35)
	label(Vector2(640, 178), "眉毛燒掉了。", 34, CREAM, pop_in(gone))
