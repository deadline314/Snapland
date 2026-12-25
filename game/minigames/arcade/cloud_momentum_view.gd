extends "res://game/minigames/arcade/curtain_stage.gd"
## The deck is the flight datum. The flags open at the height where a turn
## still carries the passenger up. White corners follow the real focus range.
const Whale = preload("res://game/minigames/arcade/whale_rig.gd")
const SCENE := "res://assets/minigames/backdrops/inverted-sky.webp"
const FOAM := Color("#bbfff6")
const BRASS := Color("#ffcd67")
const SKY := Color("#313e88")
const WAKE := Color("#d6fcff")
const BASE := 601.0
const RISE := 157.0
const SPACING := 258.0
const BOAT_PIVOT := Vector2(145, 45)
const PLUME_PIVOT := Vector2(134, 206)
var boat: Texture2D
var flag: Texture2D
var cloud: Texture2D
var plume: Texture2D


func _init() -> void:
	super._init()
	var sheet := Art.open(Whale.PATH)
	backdrop = Art.open(SCENE)
	mount_actor(Whale.build(sheet), Whale.BOUNDS, Whale.ORIGIN)
	if sheet != null:
		boat = piece(sheet, Rect2(1, 634, 285, 145))
		flag = piece(sheet, Rect2(341, 574, 191, 230))
		cloud = piece(sheet, Rect2(556, 628, 276, 127))
		plume = piece(sheet, Rect2(553, 308, 274, 219))
	word_anchor = Vector2(640, 126)


func _direct() -> void:
	var cycle := "sail"
	var t := 0.0 if reduced_motion else now
	if state.ending != "":
		cycle = "gasp" if state.ending == "gag" else "spout"
		t = age(state.ending_at)
		if state.ending == "gag": t = minf(t, 0.56)
	elif state.section != "fly":
		cycle = "hello" if state.section == "print" else "gasp"
		t = state.since
	wings.show_pose(keeper.solve(cycle, t, now))


func _draw_ready_banner() -> void:
	var count := clampi(3 - floori(now / 0.8), 1, 3)
	cue(Vector2(640, 126), "%d　先到風裡面" % count, CREAM, 0, 326)


func _x(lane: float) -> float:
	return 640.0 + (lane - 1) * SPACING


func _draw_scene() -> void:
	if state.ending != "":
		_photo()
		return
	var wind := _x(state.wind)
	var target := _x(state.target)
	var feet := Vector2(_x(state.lane), BASE - RISE * float(state.height))
	var t: float = state.since
	var waving: bool = state.clear and state.section == "fly"
	var flashed: bool = state.section == "print"
	var miss: bool = state.section == "oops"
	_current(wind, waving)
	if waving and target != wind and not state.open: _trail(wind, target)
	for i in 3:
		var marker := Vector2(_x(i), 623)
		if cloud != null:
			draw_texture_rect(cloud, Rect2(marker - Vector2(97, 31), Vector2(194, 67)), false, Color(1, 1, 1, 0.74))
		else: draw_circle(marker, 27, WAKE)
		if i == int(state.helm) and state.helm != state.lane:
			draw_arc(marker, 18, 0.0, TAU, 22, GOLD, 4)
	var arrival := 1.0 if reduced_motion or state.section != "fly" else smoothstep(0.0, 0.69, t)
	var star := Vector2(lerpf(_x(state.from_lane), target, arrival), 319)
	if not reduced_motion: star.y += sin(now * 2.9) * 6 - 10 * sin(PI * arrival)
	if keeper != null: actor(star - Whale.STAR * 0.82, 0.82)
	else: label(star, "鯨鯨", 42, FOAM)
	if state.open or flashed:
		_brackets(star, 47, BRASS)
		if flashed: _burst(star, t)
	else:
		glint(star - Vector2(10, 8), 14, 0.82)
		if arrival > 0.98 and not miss and feet.y > 490:
			for i in 3: draw_circle(star + Vector2(0, 51 + i * 16), 3, BRASS)
	_boat(feet, 0.55, miss, flashed)
	if state.stage == "play" and not miss: _callout()
	aside(plate.bind(Rect2(924, 102, 167, 46), Color("#182440"), BRASS))
	readout(Vector2(1008, 125), "星星　%d / %d" % [state.taken, state.needed], 24, BRASS, 1, 1, false)


func _current(x: float, waving: bool) -> void:
	var top := BASE - RISE * float(state.launch)
	for i in 3:
		var width := 65 + 13 * i
		draw_rect(Rect2(x - width, top - 74, width * 2, 664 - top + 74), Color(FOAM, 0.07))
	for i in 12:
		var dx := float((i * 157) % 152 - 76)
		var p := fposmod(i * 0.387 + (0 if reduced_motion else now * 0.78), 1.0)
		var start := Vector2(x + dx, lerpf(640, top - 41, p))
		draw_line(start, start - Vector2(0, 34), Color(FOAM, 0.48 * sin(PI * p)), 3)
	for i in 3:
		var y := top - 51 + i * 51.0
		for side: float in [-1.0, 1.0]:
			var peak := Vector2(x, y)
			var edge := peak + Vector2(side * 24, 17)
			draw_line(peak, edge, Color(SKY, 0.5), 14)
			draw_line(peak, edge, FOAM, 7)
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(x + side * 90, top)
		draw_line(tip, tip + Vector2(0, 95), Color(CREAM, 0.72), 3)
		draw_circle(tip, 6, BRASS)
		if waving and flag != null:
			draw_set_transform(tip, 0, Vector2(side, 1))
			stamp(flag, -Vector2(24, 219) * 0.34, 0.34)
			draw_set_transform(Vector2.ZERO)
	draw_dashed_line(Vector2(x - 88, top), Vector2(x + 88, top), Color(CREAM, 0.65), 3, 9)


func _trail(wind: float, target: float) -> void:
	var count := 7 if absf(target - wind) < SPACING * 1.1 else 13
	for i in range(1, count):
		var p := float(i) / count
		var at := Vector2(lerpf(wind, target, p), BASE - RISE * (0.60 + 0.13 * p + 0.32 * sin(PI * p)))
		draw_circle(at, 7, Color(SKY, 0.56))
		draw_circle(at, 4, BRASS)


func _boat(feet: Vector2, scale_factor: float, lost: bool, wave: bool) -> void:
	var unit := scale_factor * 3.32
	var pic := player_art.pose(&"up" if wave or lost else &"idle", true, "shocked" if lost else "plain")
	if boat != null: stamp(boat, feet - (BOAT_PIVOT - Vector2.ONE) * scale_factor, scale_factor)
	else: plate(Rect2(feet - Vector2(72, 0), Vector2(144, 32)), SKY, GOLD)
	stamp(pic, feet - Visitor.STAMP * unit, unit)
	if lost and cloud != null:
		var moustache := feet - Vector2(0, 26) * unit
		var size := cloud.get_size() * unit * 0.095
		draw_texture_rect(cloud, Rect2(moustache - size * 0.5, size), false)


func _brackets(at: Vector2, radius: float, ink: Color) -> void:
	for side: int in [-1, 1]:
		for up: int in [-1, 1]:
			var corner := at + Vector2(side, up) * radius
			for width: int in [10, 5]:
				var stroke := SKY if width == 10 else ink
				draw_line(corner, corner - Vector2(side * 23, 0), stroke, width)
				draw_line(corner, corner - Vector2(0, up * 23), stroke, width)


func _burst(at: Vector2, t: float) -> void:
	for i in 10:
		var d := Vector2.from_angle(TAU * i * 0.1)
		var p := 0.6 if reduced_motion else smoothstep(0, 0.73, t)
		glint(at + d * (55 + p * 81), 16, 1.1, i * 0.08)


func _callout() -> void:
	var text := "等風把你抬高"
	var tone := FOAM
	var fill := 0.0
	if state.section == "print":
		text = "拍到星星了！"
		tone = BRASS
	elif state.open:
		text = "拍！"
		tone = BRASS
	elif state.clear and state.target != state.helm:
		text = "往星星滑過去　→" if state.target > state.helm else "←　往星星滑過去"
		tone = BRASS
	elif not state.clear and state.wind != state.helm:
		text = "搭風　→" if state.wind > state.helm else "←　搭風"
	else:
		fill = float(state.height) / (state.focus if state.wind == state.target else state.launch)
	cue(Vector2(640, 126), text, tone, fill, 308)


func _photo() -> void:
	var gag: bool = state.ending == "gag"
	var t := 1.0 if reduced_motion else smoothstep(0.0, 0.96, age(state.ending_at))
	var hip := Vector2(769, 338) - Vector2(0, sin(t * PI) * 72)
	var feet := Vector2(379, 495) + Vector2(115, 116) * (1.0 - t)
	if not gag and not reduced_motion:
		feet += Vector2(252, 98) * Vector2(sin(t * TAU), -sin(t * PI))
	if keeper != null: actor(hip, 1.34)
	else: label(hip, "鯨鯨", 79)
	if gag and plume != null and t > 0.01:
		var jet := feet + Vector2(0, 18)
		stamp(plume, jet - (PLUME_PIVOT - Vector2.ONE) * (1.58 * t), 1.58 * t)
	elif not gag:
		_burst(hip + Whale.STAR * 1.34, t)
		for i in 6:
			var angle := -0.7 + 0.26 * i
			var at := feet + Vector2(330 * sin(angle), -352 * cos(angle))
			glint(at, 22, 1.1, i * 0.12)
	_boat(feet, 1.57, gag, not gag)
