extends "res://game/minigames/candy/plant_view.gd"
## Three storeys of steel gantry in front of the pipe wall, going under.

const FLOORS: Array[float] = [288.0, 440.0, 592.0]
const LADDERS: Array[float] = [388.0, 892.0]
const PIPE_UP := 104.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 214)


func _draw_backdrop() -> void:
	room("pipe_bg", Color(0.62, 0.64, 0.72))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	for index in 3: _draw_storey(index)
	for x in LADDERS: _draw_ladder(x)
	_draw_bear()
	for leak: Dictionary in state.leaks: _draw_leak(leak)
	if not bool(state.cut): _draw_welder()
	var top := float(state.surface)
	# The flood is glassy: whatever it has swallowed still shows.
	syrup(top, 0.0, 1280.0, 0.55)
	if bool(state.cut): _draw_fall()
	_draw_gauge()
	vignette(0.4)


func _draw_storey(index: int) -> void:
	var y := FLOORS[index]
	# Pipe behind the walkway, then the grating he runs on.
	shade(Rect2(40, y - PIPE_UP + 12, 1200, 12), 0.35)
	tiled("pipe_run", Rect2(40, y - PIPE_UP - 21, 1200, 42), Color(1.45, 1.4, 1.45), index * 97.0)
	shade(Rect2(40, y + 30, 1200, 8), 0.4)
	tiled("grating", Rect2(40, y - 4, 1200, 36), Color(1.5, 1.5, 1.55), index * 61.0)


func _draw_ladder(x: float) -> void:
	shade(Rect2(x - 20, FLOORS[0] - 24, 56, FLOORS[2] - FLOORS[0] + 30), 0.3)
	tiled("ladder", Rect2(x - 30, FLOORS[0] - 34, 60, FLOORS[2] - FLOORS[0] + 40), Color(1.6, 1.55, 1.5), 0.0, true)


static func grade(leak: Dictionary) -> int:
	return 0 if leak.age < 3.2 else (1 if leak.age < 7.0 else 2)


func _draw_leak(leak: Dictionary) -> void:
	var at := Vector2(leak.spot, FLOORS[leak.storey] - PIPE_UP + 4)
	if float(leak.seal_at) > 0.0:
		var done := age(leak.seal_at)
		var hot := clampf(1.0 - done / 0.5, 0.0, 1.0)
		fit("patch", at - Vector2(0, 5), 62.0, Color(1.5, 1.5, 1.5).lerp(Color(3.0, 2.0, 1.1), hot))
		glow(at, Vector2(90, 90), WARM, 1.0 - done / 0.35)
		ring(at, done, 90.0, WARM, 0.35)
		return
	var size_now := grade(leak)
	var beat := 0 if reduced_motion else int(now * 13.0 + float(leak.spot)) % 12
	var foot := Vector2(at.x, FLOORS[leak.storey])
	glow(at + Vector2(0, 50), Vector2(70 + 46 * size_now, 110), SYRUP, 0.36 + 0.14 * size_now)
	# The hole is torn open before anything comes out of it.
	fit("pipe_burst", at - Vector2(0, 4), [58.0, 78.0, 104.0][size_now], Color(1.5, 1.45, 1.5))
	# What has landed spreads as long as nobody comes.
	var spread := mini(5, int(float(leak.age) / 1.7))
	still("puddle", Vector2i(beat % 4, spread), Vector2i(4, 6), foot + Vector2(0, -8), Vector2(0.5, 0.0))
	match size_now:
		0: still("leak_0", Vector2i(beat, 0), Vector2i(12, 1), at, Vector2(0.5, 0.0))
		1: still("leak_1", Vector2i(beat, 0), Vector2i(12, 1), at - Vector2(0, 4), Vector2(0.5, 0.0))
		_: still("leak_2", Vector2i(beat, 0), Vector2i(12, 1), at - Vector2(0, 26), Vector2(0.5, 0.0))
	splash(foot + Vector2(0, -4), fposmod(now + float(leak.spot) * 0.01, 0.5), SYRUP.lightened(0.15), 3 + 4 * size_now, 90.0 + 70.0 * size_now)
	if size_now == 2: tag(at + Vector2(0, -40), "125", WARM)
	if float(leak.work) > 0.0:
		mark_ring(at, 34, WARM, 8.0, float(leak.work))


func _draw_welder() -> void:
	var feet: Vector2 = state.feet
	var left := float(state.facing) < 0.0
	if int(state.ladder) < 0: ground_shadow(feet + Vector2(0, 5), Vector2(34, 7), 0.55)
	if int(state.welding) >= 0 and int(state.welding) < state.leaks.size():
		var at := Vector2(state.leaks[state.welding].spot, feet.y - PIPE_UP + 4)
		hero("light2", 0.5, feet + Vector2(0, 6), 0.72, at.x < feet.x)
		glow(at, Vector2(150, 150), Color("#bfefff"), 0.55 + 0.35 * pulse(9.0))
		glow(at, Vector2.ONE * (22.0 + 14.0 * pulse(13.0)), Color.WHITE, 1.0)
		if not reduced_motion:
			for index in 12:
				var life := fposmod(now * 2.6 + index * 0.618, 1.0)
				var aim := Vector2.from_angle(index * 2.4) * 74.0 * life + Vector2(0, 90 * life * life)
				speck(at + aim, Vector2(4, 4), Color("#ffe6a6").lerp(WARM, life))
	elif bool(state.moving):
		hero("run", fposmod(float(state.walked) / 170.0, 1.0), feet + Vector2(0, 6), 0.72, left)
	else:
		hero("idle", loop(1.0), feet + Vector2(0, 6), 0.72, left)
	if bool(state.wading): splash(feet + Vector2(0, -20), fposmod(now, 0.5), SYRUP, 6, 120.0)


func _draw_bear() -> void:
	var elapsed := age(state.bear_at)
	if elapsed < 0.0 or elapsed > 2.9: return
	var warning := float(state.bear_warning)
	var y := FLOORS[state.bear_storey]
	var come := 1.0 if reduced_motion else smoothstep(0.0, 0.3, elapsed) * (1.0 - smoothstep(2.5, 2.9, elapsed))
	# The whole pipe he is about to hit blushes first.
	if elapsed < warning: tiled("pipe_run", Rect2(40, y - PIPE_UP - 21, 1200, 42), Color(3.0, 0.9, 0.8, 0.75 * pulse(4.0)), int(state.bear_storey) * 97.0)
	var feet := Vector2(1340 - 210 * come, y + 8)
	actor("presser", "telegraph" if elapsed < warning else "attack", loop(1.0) if elapsed < warning else (elapsed - warning) / 0.45, feet, 0.62, true)
	if elapsed >= warning: ring(Vector2(1070, y - PIPE_UP), elapsed - warning, 260.0, BONE)


## The floor opens, he hangs in the air for a beat, and then he does not.
func _draw_fall() -> void:
	var elapsed := age(state.cut_at)
	var spot: Vector2 = state.cut_spot
	var hole := smoothstep(0.0, 0.25, elapsed)
	prop("torn_floor", spot + Vector2(0, 14), Vector2(0.78, 0.5) * maxf(0.05, hole), Color(0.95, 0.95, 1.05))
	var drop := 0.0 if elapsed < 0.7 else 900.0 * pow(elapsed - 0.7, 2.0)
	if spot.y + drop < 900.0:
		traveller(&"up", spot + Vector2(0, 6 + drop), 128.0, "shocked", Color(1.0, 0.86, 0.92))
		if elapsed < 0.7: label(spot + Vector2(0, -168), "……", 34, BONE)
	else:
		splash(spot + Vector2(0, 14), elapsed - 1.35, SYRUP, 24, 460.0)


## Flat: meter
func _draw_gauge() -> void:
	var share := clampf(float(state.flood) / 100.0, 0.0, 1.0)
	var frame := Rect2(24, 180, 22, 420)
	steel_plate(frame.grow(5), Color("#10161b"))
	var tone := RED if share > 0.75 else SYRUP
	draw_rect(Rect2(frame.position.x, frame.end.y - frame.size.y * share, frame.size.x, frame.size.y * share), Color(tone, 0.75 + 0.25 * pulse(3.0) if share > 0.75 else 0.9))
	draw_rect(Rect2(frame.position.x - 6, frame.position.y, frame.size.x + 12, 4), RED)
