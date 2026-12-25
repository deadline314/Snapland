extends "res://game/minigames/arcade/house_band_view.gd"

enum Mood { READY, BLINK, TURN, SNEEZE, TONGUE }
# Face registration in each musician's roughly 397x397 cell, including horns.
# The eyelids and pupils move independently of the costume and instrument.
const EYES := [
	Vector4(173,170,261,170), Vector4(172,151,255,150), Vector4(155,165,242,165),
	Vector4(149,158,238,158), Vector4(166,161,250,158), Vector4(162,176,257,173),
	Vector4(159,170,251,168), Vector4(162,140,235,134), Vector4(160,164,238,158), Vector4(167,167,251,165)]
const SKIN := [
	Color("#fa313c"), Color("#5584ec"), Color("#ffb8d5"),Color("#ff871c"), Color("#d497f6"),
	Color("#ffdb30"), Color("#9ad948"), Color("#e8e3ff"), Color("#fef6ff"), Color("#4ddccf")]
const STAND := Vector2(640, 622)


func _init() -> void:
	super()
	location = SetPiece.NIGHT
	word_anchor = Vector2(640, 193)


func _draw_scene() -> void:
	var total := int(state.cast.size())
	var ready: bool = int(state.ready_total) == total and not state.missed
	var edge := MINT if ready else LAMP
	var framed: bool = state.snap > 0 or state.missed
	if framed:
		panel(Rect2(135, 157, 1010, 495), "paper", CREAM, KRAFT)
		panel(Rect2(161, 179, 958, 405), "velvet", NAVY)
	else:
		_corners(edge, ready)
	var count := total
	for row in 2:
		var slots := mini(5, count - 5 * row)
		if slots <= 0:
			continue
		var y := 378 + 186 * row
		if count <= 5:
			y = 469
		var width := slots * 154 + 62
		panel(Rect2(640 - width * 0.5, y - 4, width, 39), "planks", VELVET, GILT)
		for i in slots:
			var slot := row * 5 + i
			var zone := int(state.cast[slot])
			var pose := Mood.BLINK if state.missed else int(state.moods[slot])
			var p := Vector2(640 + (i - (slots - 1) * 0.5) * 154, y)
			if not reduced_motion and slot == total - 1 and not framed:
				p.y -= sin(PI * clampf(state.time / 0.36, 0, 1)) * 58
			performer(zone, p, 143, pose, state.missed)
	if state.missed:
		var foot := Vector2(1071, 577)
		actor(foot, 3.43, &"up", "shocked")
		for side in [-1, 1]:
			var pupil := foot + Vector2(17 * side, -109)
			bead(pupil, Vector2(15, 19), CREAM)
			draw_circle(pupil, 6, INK)
		label(STAND, "還好我有睜眼……", 27, LACQUER, 1, 1, false)
	elif framed:
		label(STAND, "謝幕合照　%02d 人" % total, 26, LACQUER, 1, 1, false)
	else:
		var cue := "拍！" if ready else "準備"
		aside(marquee.bind(Vector2(640, 183), "%s　%d / %d" % [cue, state.ready_total, total], 257, edge, 26))
		actor(Vector2(1129, 607), 3.16, &"left", "plain", 0, false)
		_camera(Vector2(1063, 531))


func performer(zone: int, foot: Vector2, size_px: float, mood: int, finished: bool) -> void:
	musician(zone, foot, size_px)
	if mood == Mood.READY or not _sheet:
		return
	var mark: Vector4 = EYES[zone]
	var u := size_px / 397
	var base := foot - Vector2(0.5, 0.973) * size_px
	var face := base + (Vector2(mark.x, mark.y) + Vector2(mark.z, mark.w)) * u * 0.5
	for pos: Vector2 in [Vector2(mark.x, mark.y),Vector2(mark.z, mark.w)]:
		var center := base + pos * u
		draw_circle(center, 24 * u, SKIN[zone])
		if mood == Mood.TURN:
			draw_circle(center, 19 * u, CREAM)
			draw_circle(center + Vector2(4, 0), 12 * u, INK)
		elif mood == Mood.TONGUE and pos.x == mark.z:
			draw_circle(center, 16 * u, INK)
		else:
			draw_arc(center - Vector2(0, 4), 20 * u, 0.32, PI - 0.32, 8, INK, 4)
	if mood == Mood.TONGUE:
		bead(face + Vector2(0, 19), Vector2(7, 9), ROSE)
	elif mood == Mood.SNEEZE:
		for side in [-1, 1]:
			for i in 3:
				var p := face + Vector2(side * 24, 9 + i * 4)
				draw_line(p, p + Vector2(side * 21, 10 + i * 5), Color("#b2e7ff"), 2)
	if not finished:
		var message: String = ["","！","轉頭！","哈啾！","鬼臉！"][mood]
		label(foot + Vector2(0, -size_px - 7), message, 21, ROSE)


func _corners(edge: Color, ready: bool) -> void:
	for side in [-1,1]:
		for row in [-1,1]:
			var p := Vector2(640 + 526 * side, 389 + 224 * row)
			for offset in (2 if ready else 1):
				var at := p - Vector2(side, row) * offset * 14
				var shape := PackedVector2Array([at - Vector2(63 * side, 0), at, at - Vector2(0, 57 * row)])
				draw_polyline(shape, NAVY, 12)
				draw_polyline(shape, edge, 7)


func _camera(p: Vector2) -> void:
	for side in [-1, 1]:
		draw_line(p, p + Vector2(30 * side, 79), INK, 6)
	panel(Rect2(p - Vector2(43, 27), Vector2(86, 54)), "lacquer", RED, GOLD, 3)
	bead(p, Vector2(20, 20), NAVY)
	draw_circle(p - Vector2(6, 7), 6, MINT)
