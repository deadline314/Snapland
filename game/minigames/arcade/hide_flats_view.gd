extends "res://game/minigames/arcade/cinema_view.gd"

const TONES := [Color("#356e68"), Color("#823e52"), Color("#486390")]
const CAT_FUR := Color("#f19648")


func _init() -> void:
	super()
	location = SetPiece.STREET


func _draw_scene() -> void:
	word_anchor = Vector2(642, 191) if state.missed else Vector2(325, 568)
	if state.missed and miss_phase() > 0.49:
		_blown()
	for i in 3:
		_flat(Vector2(307 + i * 333, 437), i, state.windows[i])
	if state.missed:
		if miss_phase() <= 0.49:
			_blown()
		_director()
	else:
		var index := int(state.pointing)
		var pose: StringName = &"idle" if index < 0 else [&"left", &"up", &"right"][index]
		actor(Vector2(640, 632), 2.91, pose, "plain", 0, false)
		panel(Rect2(927, 543, 217, 60), "lacquer", INDIGO, GILT)
		readout(Vector2(1035, 575), "入鏡  %d / 2" % state.leaks, 25, GOLD if state.leaks == 0 else ROSE)


func _flat(base: Vector2, i: int, entry: Dictionary) -> void:
	var tone: Color = TONES[i]
	ground_shadow(base + Vector2(0, 64), Vector2(155, 22))
	panel(Rect2(base - Vector2(139, 175), Vector2(278, 238)), "planks", tone, GILT)
	panel(Rect2(base - Vector2(117, 154), Vector2(234, 147)), "velvet", INDIGO, GOLD)
	if entry.kind >= 0:
		var t := clampf(entry.age / entry.time, 0, 1)
		var guest := base - Vector2(0, 14)
		if entry.kind == 2:
			_cat(guest + Vector2(86 * (2 * t - 1), -45))
			if not state.missed:
				readout(base - Vector2(0, 231), "等牠走", 25, CREAM)
		else:
			if entry.kind == 0:
				actor(guest, 2.7, &"up", "shocked", 0, true, "drummer")
			else:
				film_camera(guest + Vector2(0, -47), 3.1)
			var dir: Vector2 = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT][i]
			if not state.missed:
				direction_mark(base - Vector2(0, 233), dir, GOLD if t < 0.72 else ROSE, 5)
				draw_arc(base - Vector2(0, 233), 43, -PI / 2, -PI / 2 + TAU * (1 - t), 28, CREAM, 5)
	var open := smoothstep(0.0, 0.26, entry.age) if entry.kind >= 0 else smoothstep(0.0, 0.24, entry.shut)
	if reduced_motion:
		open = float(entry.kind >= 0)
	if open < 1:
		var tex := Pixels.surface("planks", Vector2i(56, 35), tone.lightened(0.15))
		draw_texture_rect(tex, Rect2(base - Vector2(112, 150), Vector2(224, 139 * (1 - open))), false)
		panel(Rect2(base - Vector2(112, 15 + 139 * open), Vector2(224, 15)), "lacquer", tone, GILT)
	if entry.kind < 0 and open == 0:
		bead(base - Vector2(0, 82), Vector2(39, 39), tone)
		label(base - Vector2(0, 82), ["窗","門","牆"][i], 31, CREAM)
	panel(Rect2(base - Vector2(154, 188), Vector2(308, 36)), "lacquer", tone, GILT)
	for j in 9:
		panel(Rect2(base - Vector2(134 - 30 * j, 180), Vector2(30, 32)), "velvet", CREAM if j % 2 else tone)
	panel(Rect2(base - Vector2(147, 7), Vector2(294, 22)), "lacquer", GILT, INK)
	for side in [-1, 1]:
		bead(base + Vector2(side * 101, 65), Vector2(14, 14), INDIGO)
	readout(base + Vector2(0, 37), ["←","↑","→"][i], 29)


func _cat(at: Vector2) -> void:
	var sway := sin(film_time() * 4)
	draw_arc(at + Vector2(-38, 5), 31, PI / 2, PI * 1.25 + sway * 0.3, 15, CAT_FUR, 12)
	bead(at + Vector2(-5, 24), Vector2(42, 27), CAT_FUR)
	for i in [-1, 1]:
		var ear := at + Vector2(21 * i, -32)
		draw_colored_polygon(PackedVector2Array([ear - Vector2(-9 * i, 18), ear + Vector2(-21 * i, 14), ear + Vector2(14 * i, 22)]), CAT_FUR)
	bead(at, Vector2(38, 30), CAT_FUR)
	for i in [-1, 1]:
		bead(at + Vector2(15 * i, 0), Vector2(4, 7), INK)
		bead(at + Vector2(7 * i, 10), Vector2(9, 7), CREAM)
	bead(at + Vector2(0, 6), Vector2(6, 4), ROSE)


func _blown() -> void:
	var t := miss_phase()
	if reduced_motion:
		actor(Vector2(800, 333), 2.6, &"up", "shocked")
		return
	var foot := Vector2(640 + t * 303, 632 - 295 * t - 218 * sin(PI * t))
	actor(foot, 3.2 - t, &"up", "shocked", -TAU * t)


func _director() -> void:
	actor(Vector2(318, 640), 3.05, &"right", "shocked", 0, true, "drummer")
	var bell := Vector2(423, 536)
	draw_colored_polygon(PackedVector2Array([bell + Vector2(-73, -11), bell + Vector2(21, -44), bell + Vector2(21, 46), bell + Vector2(-73, 11)]), POPPY)
	bead(bell + Vector2(23, 0), Vector2(19, 48), CREAM)
	for i in 4:
		draw_arc(bell + Vector2(33 + i * 61, 0), 29 + 18 * i, -0.92, 0.92, 23, GOLD, 7)
