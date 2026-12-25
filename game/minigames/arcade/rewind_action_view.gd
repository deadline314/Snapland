extends "res://game/minigames/arcade/curtain_stage.gd"
## A projection window is a location, the number above the bird is the
## order to photograph it. The two stay distinct even without colour.
const Kaka = preload("res://game/minigames/arcade/kaka_rig.gd")
const HALL := "res://assets/minigames/backdrops/rewind-premiere.webp"
const LAMP := Color("#fff0b1")
const COPPER := Color("#efab50")
const CHARCOAL := Color("#17152a")
const COBALT := Color("#214571")
const REVERSE := Color("#ffd564")
const FORWARD := Color("#8dffcf")
const PROMPT := Vector2(640, 143)
const SLATE := Vector2(640, 584)
const SPACING := 320
var wheel: Texture2D
var board: Texture2D
var stick: Texture2D
var cream: Texture2D


func _init() -> void:
	super._init()
	backdrop = Art.open(HALL)
	var sheet := Art.open(Kaka.PATH)
	mount_actor(Kaka.build(sheet), Kaka.BOUNDS, Kaka.ORIGIN)
	if sheet != null:
		wheel = piece(sheet, Rect2(552, 291, 234, 228))
		board = piece(sheet, Rect2(8, 588, 250, 175))
		stick = piece(sheet, Rect2(275, 633, 254, 54))
		cream = piece(sheet, Rect2(543, 550, 253, 238))
	word_anchor = PROMPT


func _direct() -> void:
	var name := "boss"
	var t := now
	if state.ending != "":
		name = "proud" if state.ending == "bow" else "oops"
		t = age(state.ending_at)
	elif state.section in ["print", "rewind", "pie"]:
		name = "proud" if state.section == "print" else ("oops" if state.section == "pie" else "call")
		t = state.since
	wings.show_pose(keeper.solve(name, t, now))


func _draw_ready_banner() -> void:
	var number := clampi(3 - floori(now / 0.8), 1, 3)
	cue(PROMPT, "%d　看倒帶，把位置記起來" % number, LAMP, 0, 388)


func _draw_scene() -> void:
	if state.ending != "":
		_closing()
		return
	var t: float = state.fraction
	var rewinding: bool = state.section == "rewind"
	var shooting: bool = state.section == "shoot"
	var pie: bool = state.section == "pie"
	var finished: bool = state.section == "print"
	for i in 3:
		_window(i, rewinding, shooting, pie)
	# The projectionist stays by the camera while the finder changes film.
	var feet := Vector2(245, 628)
	var pose: StringName = &"up" if pie or finished else &"right"
	var art := player_art.pose(pose, true, "shocked" if pie else "plain")
	ground_shadow(feet, Vector2(46, 8))
	stamp(art, feet - Visitor.STAMP * 2.87, 2.87)
	if pie: _splat(feet - Vector2(0, 79), 0.44, t)
	_projector(Vector2(1015, 584), rewinding)
	var clap := 0.0 if rewinding else (smoothstep(0.44, 0.80, t) if state.section == "slate" else 1.0)
	var title := "第 %d 幕" % state.act
	_slate(SLATE, 0.68, title, clap)
	if state.stage == "play" and not pie:
		if rewinding:
			cue(PROMPT, "倒帶　記住第 %d 格" % state.cue_number, REVERSE, 1.0 - t, 369)
		elif state.section == "slate":
			cue(PROMPT, "等板子合起來！", CREAM, t, 269)
		elif shooting:
			cue(PROMPT, "拍！　第 %d 格" % state.cue_number, FORWARD, 1.0 - t, 311)
		else:
			cue(PROMPT, "第 %d 張洗好了！" % state.taken, FORWARD, 0, 311)
	aside(_strip)


func _window(index: int, rewinding: bool, shooting: bool, pie: bool) -> void:
	var at := Vector2(640 + (index - 1) * SPACING, 336)
	var selected: bool = index == state.cursor
	var exists: bool = index == state.show_at
	var guided: bool = index == state.guide
	var accent := REVERSE if (exists and rewinding) or guided else (FORWARD if selected and not rewinding else COPPER)
	var rect := Rect2(at - Vector2(130, 110), Vector2(260, 220))
	var ink := COBALT if exists or guided else Color("#21213b")
	if selected and shooting: ink = Color("#245453")
	plate(rect.grow(4), CHARCOAL, accent)
	draw_rect(rect.grow(-10), ink)
	for side in [-1, 1]:
		for i in 10:
			var light := Color(accent, 0.68 if i % 2 == 0 else 0.5)
			draw_rect(Rect2(at.x - 117 + 24 * i, at.y + side * 90 - 4, 14, 8), light)
	if exists:
		_director(at + Vector2(9, 77), 0.57)
		if rewinding: _number(at - Vector2(0, 118), state.cue_number, REVERSE)
	elif selected and pie:
		_splat(at, 0.75, state.fraction)
	elif wheel != null:
		_reel(at, 0.46, -0.5 if rewinding else 0, Color(1, 1, 1, 0.28))
	if guided:
		draw_arc(at, 64, 0, TAU, 48, GOLD, 4)
		_number(at - Vector2(0, 118), state.cue_number, GOLD)
	if selected:
		for side: int in [-1, 1]:
			for vertical: int in [-1, 1]:
				var tip := at + Vector2(142 * side, 122 * vertical)
				draw_line(tip, tip - Vector2(29 * side, 0), FORWARD, 7)
				draw_line(tip, tip - Vector2(0, 29 * vertical), FORWARD, 7)
		var ptr := at + Vector2(0, 124)
		draw_colored_polygon(PackedVector2Array([ptr, ptr + Vector2(14, 18), ptr + Vector2(-14, 18)]), FORWARD)


func _director(feet: Vector2, zoom: float) -> void:
	ground_shadow(feet, Vector2(87, 12) * zoom, 0.4)
	if keeper != null: actor(feet - Vector2(0, Kaka.FEET) * zoom, zoom)
	else: label(feet - Vector2(0, 101 * zoom), "卡卡", 31, LAMP)


func _number(center: Vector2, number: int, tint: Color) -> void:
	draw_circle(center, 31, CHARCOAL)
	draw_circle(center, 26, tint)
	label(center, str(number), 34, CHARCOAL, 1, 1, false, _digits)


func _slate(center: Vector2, zoom: float, title: String, close: float) -> void:
	var at := center - Vector2(125, 87) * zoom
	if board == null:
		plate(Rect2(at, Vector2(250, 175) * zoom), CHARCOAL, COPPER)
	else:
		draw_texture_rect(board, Rect2(at, board.get_size() * zoom), false)
		var pivot := at + Vector2(24, -6) * zoom
		var angle := (1.0 - close) * (-0.12 if reduced_motion else -0.40)
		draw_set_transform(pivot, angle, Vector2.ONE * zoom)
		draw_texture(stick, -Vector2(24, 25))
		draw_set_transform(Vector2.ZERO)
	label(center + Vector2(0, 19) * zoom, title, roundi(43 * zoom), CREAM, 1, 1, false, _display)


func _projector(at: Vector2, reverse: bool) -> void:
	ground_shadow(at + Vector2(0, 56), Vector2(98, 11))
	plate(Rect2(at - Vector2(79, 2), Vector2(158, 60)), CHARCOAL, COPPER)
	readout(at + Vector2(0, 27), "底片　%d / 6" % state.taken, 22, CREAM)
	if wheel == null: return
	for side: int in [-1, 1]:
		_reel(at + Vector2(side * 44, -33), 0.38, -2.4 if reverse else 1.3)


func _reel(at: Vector2, zoom: float, speed: float, tint := Color.WHITE) -> void:
	draw_set_transform(at, 0 if reduced_motion else now * speed, Vector2.ONE * zoom)
	draw_texture(wheel, -wheel.get_size() * 0.5, tint)
	draw_set_transform(Vector2.ZERO)


func _strip() -> void:
	# These perforations indicate chronological order, never the answer.
	for i in int(state.act):
		var mid := Vector2(953 + 58 * i, 140)
		var tint := FORWARD if i < int(state.developed) else Color("#7891ac")
		if state.section == "rewind" and state.cue_number == i + 1: tint = REVERSE
		plate(Rect2(mid - Vector2(23, 23), Vector2(46, 46)), CHARCOAL, tint)
		label(mid, "✓" if i < state.developed else str(i + 1), 23, tint, 1, 1, false)


func _splat(at: Vector2, zoom: float, t: float) -> void:
	var size := zoom if reduced_motion else zoom * lerpf(0.4, 1.0, smoothstep(0.0, 0.21, t))
	if cream != null: stamp(cream, at - cream.get_size() * size * 0.5, size)
	else: draw_circle(at, 72 * size, CREAM)


func _closing() -> void:
	var gag: bool = state.ending == "gag"
	var t := 1.0 if reduced_motion else smoothstep(0.0, 0.99, age(state.ending_at))
	var feet := Vector2(443, 553)
	_director(Vector2(834, 560), 1.34)
	ground_shadow(feet, Vector2(98, 15))
	var hero := player_art.pose(&"up", true, "shocked" if gag else "plain")
	stamp(hero, feet - Visitor.STAMP * 6.55, 6.55)
	if gag:
		for i in 3:
			var center := feet - Vector2(0, 52 + i * 38)
			draw_set_transform(center, 0.19 if i == 1 else -0.11, Vector2(t, 1))
			draw_rect(Rect2(-129, -20, 258, 40), CHARCOAL)
			for frame in 9:
				var x := frame * 28 - 123
				for side: int in [-1, 1]: draw_rect(Rect2(x, side * 14 - 2, 9, 4), CREAM)
				draw_rect(Rect2(x, -8, 19, 16), COBALT)
			draw_set_transform(Vector2.ZERO)
		if wheel != null: _reel(Vector2(285, 533), 0.65, 1.2)
	else:
		for i in 12:
			var angle := PI * (0.07 + 0.86 * i / 11.0)
			var pos := Vector2(640 + 443 * cos(angle), 463 - 342 * sin(angle))
			glint(pos, 16.0 if i % 2 == 0 else 25.0, 1.8, i * 0.1)
		_slate(Vector2(644, 570), 0.79, "殺　青", t)
