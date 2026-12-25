extends "res://game/minigames/arcade/cinema_view.gd"

const SYMBOLS := ["←", "↑", "→"]
const COLORS := [Color("#d46747"), Color("#3c9abe"), Color("#7057a8")]


func _init() -> void:
	super()
	location = SetPiece.SCREEN


func _draw_scene() -> void:
	word_anchor = Vector2(889, 230)
	if state.missed:
		_blooper()
	else:
		_screen()
	_bench()


func _screen() -> void:
	var t := clampf(1.0 - float(state.cue_left) / float(state.interval), 0, 1)
	var hit: bool = absf(state.cue_left) <= float(state.timing) or not state.struck.is_empty()
	for i in state.cues.size():
		var prop: int = state.cues[i]
		var p := Vector2(640 + (i - (state.cues.size() - 1) * 0.5) * 356, 282)
		_take(p, prop, t)
		var cue := p + Vector2(0, 128)
		var color := MINT if hit else GOLD
		var radius := 31 + 64 * (1 - t)
		if reduced_motion:
			radius = 35
		draw_arc(cue, radius, 0, TAU, 40, INK, 9)
		draw_arc(cue, radius, 0, TAU, 40, color, 5)
		bead(cue, Vector2(30, 30), JADE if state.struck.has(prop) else INDIGO)
		label(cue, "✓" if state.struck.has(prop) else SYMBOLS[prop], 33, color)
		if hit and not state.struck.has(prop):
			readout(cue + Vector2(78, 0), "敲！", 24, MINT)


func _take(center: Vector2, prop: int, t: float) -> void:
	var action := t > 0.93
	var step := 88 * t if not reduced_motion else 0.0
	match prop:
		0:
			panel(Rect2(center + Vector2(5, -93), Vector2(106, 177)), "lacquer", INDIGO, GILT)
			var size_x := 30 if action else 96
			panel(Rect2(center + Vector2(10, -88), Vector2(size_x, 167)), "planks", Color("#944530"), GILT)
			bead(center + Vector2(size_x + 1, 3), Vector2(7, 7), GOLD)
			lead(center + Vector2(-97 + 75 * t, 80), 3.15, step)
		1:
			for i in 3:
				bead(center + Vector2(-48 + 45 * i, 71 - 9 * (i % 2)), Vector2(71, 22), COLORS[1])
			lead(center + Vector2(-90 + 90 * t, 74), 3.2, step)
			if action:
				for i in 7:
					var angle := -0.38 - i * 0.4
					bead(center + Vector2(0, 81) + 85 * Vector2.from_angle(angle), Vector2(5, 12), MINT, angle + PI * 0.5)
		2:
			for i in 4:
				bead(center + Vector2(-58 + i * 40, -75 + (12 if i % 2 else 0)), Vector2(56, 33), INK_BLUE)
			lead(center + Vector2(-42, 79), 2.36, 0, 1, "oh" if action else "plain")
			var strike := PackedVector2Array([center + Vector2(36, -54), center + Vector2(5, 12), center + Vector2(66, 0), center + Vector2(23, 68)])
			draw_polyline(strike, INDIGO, 27)
			draw_polyline(strike, GOLD if action else KRAFT, 16)


func _bench() -> void:
	panel(Rect2(256, 554, 770, 91), "planks", Color("#794c40"), GILT)
	for i in 3:
		var selected: bool = state.struck.has(i) and not state.missed
		var at := Vector2(506 + i * 195, 574 + (8 if selected else 0))
		panel(Rect2(at - Vector2(82, 32), Vector2(164, 72)), "lacquer", COLORS[i], MINT if selected else GILT)
		label(at + Vector2(0, 3), SYMBOLS[i] + [" 木門"," 水盆"," 雷板"][i], 23)
		match i:
			0: panel(Rect2(at + Vector2(-34, -87), Vector2(71, 54)), "planks", Color("#a36439"), GILT)
			1:
				bead(at - Vector2(0, 49), Vector2(63, 24), INK_BLUE)
				bead(at - Vector2(0, 59), Vector2(61, 15), MINT)
			2: panel(Rect2(at + Vector2(-54, -90), Vector2(109, 57)), "enamel", Color("#97aabd"), INDIGO)
	actor(Vector2(336, 614), 3.54, &"right", "shocked" if state.missed else "plain")
	if state.missed:
		var pos := Vector2(889, 650).lerp(Vector2(336, 504), smoothstep(0.27, 0.65, miss_phase()))
		bead(pos, Vector2(52, 47), POPPY, 0, true)
		for i in 5:
			bead(pos + Vector2(0, -31), Vector2(23, 7), Color("#45975a"), i * 0.76)


func _blooper() -> void:
	_take(Vector2(589, 262), 0, 1.0)
	label(Vector2(785, 245), "呱！", 42, GOLD)
	for i in 7:
		var at := Vector2(393 + 87 * i, 451 + sin(film_time() * 14 + i) * 14)
		bead(at, Vector2(36, 32), INDIGO)
		label(at, "哈", 22)
