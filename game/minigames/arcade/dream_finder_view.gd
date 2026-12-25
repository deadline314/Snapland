extends "res://game/minigames/arcade/curtain_stage.gd"
## Compose the finder over the real window bays. Nothing about the sleeper's
## room is drawn in the dark. The cap, fringe and star survive a greyscale view.
const Dream = preload("res://game/minigames/arcade/dream_rig.gd")
const HOUSE := "res://assets/minigames/backdrops/dream-checkin.webp"
const CENTRE := Vector2(640, 331)
const STEP := 385
const TEXT := Vector2(640, 576)
const NIGHT := Color("#1d1533")
const BLUE := Color("#bdefff")
const FRAME := Vector2(238, 267)
var pillow: Texture2D
var sheep: Texture2D
var bell: Texture2D
var quilt: Texture2D


func _init() -> void:
	super._init()
	backdrop = Art.open(HOUSE)
	var sheet := Art.open(Dream.PATH)
	mount_actor(Dream.build(sheet), Dream.BOUNDS, Dream.ORIGIN)
	word_anchor = TEXT + Vector2(0, 30)
	if sheet != null:
		pillow = piece(sheet, Rect2(249, 285, 268, 186))
		sheep = piece(sheet, Rect2(3, 518, 249, 237))
		bell = piece(sheet, Rect2(267, 518, 219, 226))
		quilt = piece(sheet, Rect2(495, 546, 270, 193))


func _direct() -> void:
	var pose := "snooze"
	var t := now
	if state.ending == "bow" or (state.section == "print" and state.ending == ""):
		pose = "smile"
		t = age(float(state.ending_at)) if state.ending != "" else float(state.fraction)
	elif state.section == "still" and state.ending == "":
		pose = "flash"
	var hidden := [] if pose == "snooze" else ["bubble"]
	# Keep the frozen plate motionless while the player is timing the print.
	wings.show_pose(keeper.solve(pose, t, 0.0 if pose == "flash" else now, INF, hidden))


func _window(index: int) -> Vector2:
	return CENTRE + Vector2(STEP * (index - 1), 0)


func _draw_ready_banner() -> void:
	var count := clampi(3 - floori(now / 0.8), 1, 3)
	cue(TEXT, "%d　按住快門找星星枕頭" % count, CREAM, 0.0, 418)


func _draw_scene() -> void:
	if state.ending != "":
		_night()
		return
	var fraction := float(state.fraction)
	var view := _window(state.cursor)
	var raised: bool = state.section not in ["dark", "oops"]
	var frozen: bool = state.section in ["still", "print"]
	var demo: bool = state.stage == "ready"
	if raised or demo:
		draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0.08, 0.08, 0.33, 0.2))
		_fill_windows(fraction, frozen)
	if state.section == "oops":
		var y := 0.0 if reduced_motion else 45.0 * sin(fraction * PI)
		_prop(pillow, view - Vector2(0, y), 0.96)
		_prop(bell, view + Vector2(0, 113), 0.41)
	var frame_ink := MINT if frozen else GOLD
	if state.section == "oops": frame_ink = ROSE
	_brackets(view, frame_ink, 7.0 if raised else 4.0)
	if state.section == "still":
		var lamp := view + Vector2(0, 118)
		draw_line(lamp - Vector2(95, 0), lamp + Vector2(95, 0), NIGHT, 12)
		draw_line(lamp - Vector2(95, 0), lamp + Vector2(95 - 190 * fraction, 0), MINT, 7)
		if not reduced_motion and fraction < 0.14:
			draw_rect(Rect2(view - FRAME * 0.5, FRAME), Color(CREAM, 0.54 * (1.0 - fraction / 0.14)))
	elif state.section == "print":
		for side in [-1, 1]:
			glint(view + Vector2(side * 101, -64), 17.0, 0.84, 0.2)
	if not demo and age(state.word_at) > 0.95: _caption(fraction)
	readout(Vector2(1011, 573), "好夢　%d / 6" % state.taken, 27, CREAM)
	_prop(bell, Vector2(211, 567), 0.33)
	label(Vector2(304, 569), "104 號", 24, GOLD)


func _fill_windows(t: float, frozen: bool) -> void:
	var to := int(state.target)
	var source := int(state.start)
	var drift: bool = state.section == "drift"
	var travel := smoothstep(0.0, 1.0, t) if drift else 1.0
	if reduced_motion: travel = 0.0 if drift and t < 0.5 else 1.0
	var bob := 0.0 if reduced_motion or frozen else 10.0 * sin(now * 2.36)
	var crossing := sin(travel * PI)
	var current := _window(source).lerp(_window(to), travel) + Vector2(0, bob - 85 * crossing)
	if state.taken >= 2 and not frozen:
		for i in 3:
			if i == source: continue
			var home := _window(i)
			if i == to: home = home.lerp(_window(source), travel) + Vector2(0, 98 * crossing)
			if i == (source + 1) % 3: _prop(pillow, home - Vector2(0, bob), 0.64)
			else: _prop(sheep, home + Vector2(0, bob), 0.70)
	if keeper != null:
		actor(current, 0.95, Color("#e4f6ff") if not frozen else Color.WHITE)
	else: label(current, "星星枕頭", 47, GOLD)


func _prop(tex: Texture2D, at: Vector2, zoom: float) -> void:
	if tex != null: stamp(tex, (at - tex.get_size() * (0.5 * zoom)).round(), zoom)


func _brackets(at: Vector2, color: Color, weight: float) -> void:
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := at + Vector2(x, y) * FRAME * 0.5
			for delta: Vector2 in [Vector2(-x * 43, 0), Vector2(0, -y * 43)]:
				draw_line(corner, corner + delta, NIGHT, weight + 6)
				draw_line(corner, corner + delta, color, weight)


func _caption(t: float) -> void:
	var prompt := "按住快門找星星枕頭"
	var tone := CREAM
	var meter := 0.0
	match state.section:
		"dark":
			if state.pressed: prompt = "放開，再把相機舉起來"
		"peek":
			prompt = "它要換窗戶了！" if state.trick else "按住，左右選窗戶"
			tone = BLUE
		"drift": prompt = "按住，跟著星星枕頭"
		"focus":
			prompt = "對準枕頭就放開"
			meter = 1.0 - t
			tone = GOLD
		"still":
			prompt = "再按一下！"
			tone = MINT
			meter = 1.0 - t
		"print":
			prompt = "拍到一個好夢！"
			tone = GOLD
	cue(TEXT, prompt, tone, meter, 348)


func _night() -> void:
	var gag: bool = state.ending == "gag"
	var feet := Vector2(511, 637)
	var ghost := Vector2(790, 371)
	for i in 3:
		var drift := 0.0 if reduced_motion else sin(i * 2.8 + now * 1.6) * 15.0
		if i != 1: _prop(sheep, _window(i) + Vector2(0, drift), 0.72)
	ground_shadow(feet + Vector2(21, 0), Vector2(132, 22))
	guest(feet, 1.07, "front")
	if keeper != null: actor(ghost, 1.18)
	if gag:
		_prop(quilt, feet - Vector2(0, 80), 1.16)
		_prop(pillow, feet - Vector2(95, 342), 0.55)
	else:
		_prop(bell, Vector2(761, 564), 0.61)
		for i in 5:
			glint(Vector2(434 + i * 104, 201 + (i % 2) * 35), 14.0, 1.45, i * 0.23)
