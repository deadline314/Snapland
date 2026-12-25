extends "res://game/minigames/arcade/curtain_stage.gd"
## A clock in the painted scenery doubles as the cue. No sound is required.
const Dada = preload("res://game/minigames/arcade/dada_rig.gd")
const HOUSE := "res://assets/minigames/backdrops/clockwork-parade.webp"
const START := 112.0
const STEP := 54.0
const FLOOR := 568.0
const FINISH := 12
const BEAR := 944.0
const DIAL := Vector2(401, 222)
const SCALE := 0.88
const GUEST_SIZE := 0.54
const INDIGO := Color("#1c233f")
const RIGHT_STRIDE := preload("res://game/minigames/visitor_stride.gd").SOURCE_STRIDE
static var _star_points := PackedVector2Array([Vector2(0,-1), Vector2(0.28,-0.32), Vector2(0.96,-0.30),
	Vector2(0.42,0.14), Vector2(0.60,0.84), Vector2(0,0.45), Vector2(-0.60,0.84),
	Vector2(-0.42,0.14), Vector2(-0.96,-0.30), Vector2(-0.28,-0.32)])


func _init() -> void:
	super._init()
	backdrop = Art.open(HOUSE)
	mount_actor(Dada.build(), Dada.BOUNDS, Dada.ORIGIN)
	word_anchor = Vector2(404, 374)


func _direct() -> void:
	var move := "bounce"
	var t := float(state.fraction)
	var side := "left" if state.leg == 0 else "right"
	var clock := now
	if state.ending != "":
		move = str(state.ending)
		t = age(float(state.ending_at))
	elif state.stage == "ready":
		move = side + ("_lift" if now < 1.0 else "_hold")
		t = now
	else:
		match state.section:
			"feint": move = side + "_fake"
			"lift": move = side + "_lift"
			"frozen":
				move = side + "_hold"
				clock = float(state.flash)
			"brake": move = side + "_drop"
			"tumble": move = "gag"
	wings.show_pose(keeper.solve(move, t, clock))


func _draw_ready_banner() -> void:
	var index := clampi(3 - floori(now / 0.8), 1, 3)
	cue(Vector2(402, 366), "%d　抬腳就拍，定住就走" % index, CREAM, 0.0, 406.0)


func _draw_scene() -> void:
	var closing: bool = state.ending != ""
	var demo: bool = state.stage == "ready"
	var frozen: bool = state.section == "frozen" or (demo and now >= 1.0)
	var up: bool = state.section == "lift" or (demo and now < 1.0)
	var elapsed := age(float(state.ending_at))
	var x := START + float(state.stride) * STEP
	if demo: x += 120.0 * clampf(now - 1.0, 0, 1.0)
	if not closing:
		_track()
		_dial(up, frozen)
	ground_shadow(Vector2(BEAR, FLOOR + 3), Vector2(150, 19), 0.46)
	var hip := Vector2(BEAR, FLOOR - Dada.SOLE * SCALE)
	if frozen and not closing:
		actor(hip + Vector2(0, 4), SCALE, Color(0.18, 0.86, 1.0, 0.6))
	if keeper != null:
		actor(hip, SCALE, Color("#c4f7ff") if frozen and not closing else Color.WHITE)
	else:
		cue(hip, "抬腳了" if up else "噠噠", GOLD)
	if up and not closing:
		var at := Vector2(BEAR + (-126 if state.leg == 0 else 126), FLOOR - 12)
		_star(at, 27 + 6 * pulse(2.6), GOLD)
	if closing:
		_closing(x, elapsed)
	else:
		_walk(x, demo)
		if not demo:
			dust_puffs(Vector2(BEAR, FLOOR), age(float(state.stamp)), 160)
			if age(float(state.flash)) < 0.14 and not reduced_motion:
				draw_circle(Vector2(x + 44, FLOOR - 59), 56.0 * (1 - age(float(state.flash)) / 0.14), Color(CREAM, 0.6))


func _walk(x: float, demo: bool) -> void:
	var moving: bool = state.running or (demo and now >= 1 and now < 2.0)
	var distance := (x - START) if demo else float(state.distance)
	var index := Steps.exposure(distance, RIGHT_STRIDE * GUEST_SIZE) if moving else -1
	var feet := Vector2(x, FLOOR)
	ground_shadow(feet, Vector2(42, 9), 0.45)
	if state.section == "tumble" and not reduced_motion:
		feet.y -= 48.0 * sin(PI * float(state.fraction))
		for i in 3:
			var p := now * 9 + i * TAU / 3
			_star(feet + Vector2(cos(p) * 53, -184 + sin(p) * 12), 10, GOLD)
	guest(feet, GUEST_SIZE, "right", index)


func _dial(up: bool, frozen: bool) -> void:
	var word := str(state.beat)
	var accent := CREAM
	var fraction := float(state.fraction)
	var full := 1.0 - fraction
	if up:
		word = "拍！"
		accent = GOLD
	elif state.needs_release or state.section == "brake" or (frozen and state.warning):
		word = "停！"
		accent = ROSE
	elif frozen:
		word = "走！"
		accent = MINT
	elif state.section in ["tumble", "feint"]:
		word = "等"
		accent = ROSE
	if state.stage == "ready": full = 1.0
	draw_circle(DIAL, 84, INDIGO)
	draw_arc(DIAL, 77, -PI * 0.5, TAU * full - PI * 0.5, 48, accent, 8, true)
	label(DIAL, word, 52, accent, 1.0, 1.0, true, _display)
	if state.stage == "play" and age(state.word_at) > 0.95:
		if up: cue(Vector2(400, 368), "按快門！", GOLD)
		elif frozen and not state.warning and not state.needs_release: cue(Vector2(400, 368), "往右走　→", MINT)
		elif state.needs_release: cue(Vector2(400, 368), Prompts.words("放開方向鍵"), ROSE)


func _track() -> void:
	var at := Vector2(START, FLOOR + 48)
	draw_line(at, at + Vector2(FINISH * STEP, 0), INDIGO, 10)
	for i in range(1, FINISH + 1):
		var center := at + Vector2(i * STEP, 0)
		var size_factor := 1.45 if i % 4 == 0 else 1.0
		var color := GOLD if i <= state.best else Color("#706881")
		draw_circle(center, 17.0 * size_factor, INDIGO)
		_star(center, 14 * size_factor, color)
	readout(Vector2(942, at.y), "第 %d 幕　 %d / %d" % [state.act, state.best, FINISH], 24, CREAM)


func _star(at: Vector2, r: float, color: Color) -> void:
	draw_set_transform(at, 0, Vector2.ONE * (r + 2))
	draw_colored_polygon(_star_points, INK)
	draw_set_transform(at, 0, Vector2.ONE * r)
	draw_colored_polygon(_star_points, color)
	draw_set_transform(Vector2.ZERO)


func _closing(x: float, elapsed: float) -> void:
	var gift: bool = state.ending == "gag"
	var at := Vector2(lerpf(x, 615.0 if gift else 726.0, smoothstep(0.0, 0.82, elapsed)), FLOOR)
	if reduced_motion: at.x = 615.0 if gift else 726.0
	ground_shadow(at, Vector2(94.0 if gift else 58.0, 15))
	guest(at - Vector2(0, 39 if gift else 0), GUEST_SIZE, "front")
	if gift:
		for side in [-1, 1]:
			var wheel := at + Vector2(side * 59, -15)
			draw_circle(wheel, 22, INK)
			draw_circle(wheel, 15, GOLD)
			draw_circle(wheel, 7, ROSE)
		var box := Rect2(at - Vector2(92, 111), Vector2(184, 86))
		Props.shaded_box(self, box, Color("#ba324b"), 10)
		Props.shaded_box(self, box.grow_side(SIDE_LEFT, 5).grow_side(SIDE_RIGHT, 5).grow_side(SIDE_BOTTOM, -64), GOLD)
		draw_rect(Rect2(at - Vector2(13, 110), Vector2(26, 77)), GOLD)
		_star(at - Vector2(0, 76), 23, CREAM)
	for i in 18:
		var t := 0.65 if reduced_motion else elapsed
		var pos := Vector2(124 + i * 61, 165 + fposmod(i * 83.0 + (52 + i % 5 * 15) * t, 242))
		if pos.x < 800: _star(pos, 5 + (i % 4) * 2, [MINT, GOLD, CREAM][i % 3])
