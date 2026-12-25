extends "res://game/minigames/jobs/job_view.gd"
## Picture for 拆彈: an open suitcase from above, its wires lying in a real
## tangle with shadows, clamps that blink and a cheap red counter.

const CASE := Rect2(392, 206, 496, 356)
const TOP := 262.0
const BOTTOM := 520.0
const POINTS := 30
const TONES := [Color("#b9493d"), Color("#3f8f8a"), Color("#c49a3f"), Color("#7d6aa6")]
const PAPER_TONES := [Color("#f3b453"), Color("#e8dcc0"), Color("#ff6a4d"), Color("#54d6b4")]

var _lines: Array[PackedVector2Array] = []
var _tints: PackedColorArray = []
var _drawn_case := -1.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 200)
	_tints.resize(POINTS)


func _slot(index: float) -> float:
	var count: int = (state.ends as Array).size()
	return CASE.get_center().x + (index - (count - 1) * 0.5) * 62.0


func _draw_backdrop() -> void:
	scenery("bomb_bg")


func _draw_scene() -> void:
	var party := age(state.party_at)
	if party >= 0.0 and party < float(state.party):
		_draw_party(party)
		return
	if _drawn_case != float(state.case_at): _lay_wires()
	var slide := (1.0 - pop_in(age(state.case_at), 0.4)) * -500.0
	var lamp := Vector2(640 + 210 * sin(now * 1.7), 392 + 60 * sin(now * 1.1)) if not reduced_motion else Vector2(640, 392)
	draw_set_transform(Vector2(slide, 0))
	_draw_counter()
	var order: Array = state.ends
	for index in order.size():
		if index != int(state.cursor): _draw_wire(index, lamp)
	_draw_wire(int(state.cursor), lamp)
	_draw_clamps(lamp)
	draw_set_transform(Vector2.ZERO)
	if bool(state.dark): glow(lamp, Vector2(230, 230), Color("#ffd592"), 0.22)
	if slide == 0.0: _draw_cutters()
	for index in mini(14, int(state.cases)):
		steel_plate(Rect2(48 + (index % 5) * 48, 618 - int(index / 5) * 34, 40, 26), Color("#3a2b22"), WARM.darkened(0.3))


func _lay_wires() -> void:
	_drawn_case = state.case_at
	_lines.clear()
	for index in (state.ends as Array).size():
		var from := Vector2(_slot(index), TOP)
		var to := Vector2(_slot(state.ends[index]), BOTTOM)
		var bend: Vector2 = state.bends[index]
		var a := Vector2(clampf(from.x + bend.x * 62.0, CASE.position.x + 20, CASE.end.x - 20), 400)
		var b := Vector2(clampf(to.x + bend.y * 62.0, CASE.position.x + 20, CASE.end.x - 20), 388)
		var line := PackedVector2Array()
		for step in POINTS: line.append(from.bezier_interpolate(a, b, to, float(step) / (POINTS - 1)))
		_lines.append(line)


func _draw_wire(index: int, lamp: Vector2) -> void:
	var line := _lines[index]
	var tone: Color = TONES[index % int(state.colours)]
	var chosen := index == int(state.cursor)
	var snipped: bool = state.cut[index]
	if snipped: tone = tone.darkened(0.55)
	draw_set_transform(Vector2(5, 7))
	draw_polyline(line, Color(0, 0, 0, 0.4), 10.0)
	draw_set_transform(Vector2.ZERO)
	for layer in 3:
		var shade := tone.darkened(0.6) if layer == 0 else tone if layer == 1 else tone.lightened(0.5)
		for step in POINTS: _tints[step] = _lit(shade, line[step], lamp)
		draw_polyline_colors(line, _tints, [11.0, 7.0, 2.0][layer])
	if snipped:
		draw_line(line[4], line[6], Color("#120d0b"), 14.0)
		draw_circle(line[4], 4, WARM)
		draw_circle(line[6], 4, WARM)
	elif chosen:
		# Only the first stretch lights up: the rest has to be followed by eye.
		draw_polyline(line.slice(0, 4), Color(1, 1, 1, 0.55 + 0.35 * pulse(2.0)), 4.0)


func _lit(tone: Color, at: Vector2, lamp: Vector2) -> Color:
	if not bool(state.dark): return tone
	var near := clampf(1.25 - at.distance_to(lamp) / 170.0, 0.09, 1.0)
	return Color(tone.r * near, tone.g * near, tone.b * near, 1.0)


func _draw_clamps(lamp: Vector2) -> void:
	for index in (state.ends as Array).size():
		var head := Vector2(_slot(index), TOP - 8)
		draw_rect(Rect2(head - Vector2(15, 14), Vector2(30, 24)), _lit(Color("#2c363d"), head, lamp))
		draw_rect(Rect2(head - Vector2(15, 14), Vector2(30, 5)), _lit(STEEL, head, lamp))
		var foot := Vector2(_slot(index), BOTTOM + 8)
		draw_rect(Rect2(foot - Vector2(17, 10), Vector2(34, 28)), _lit(Color("#2c363d"), foot, lamp))
		draw_rect(Rect2(foot + Vector2(-17, 13), Vector2(34, 5)), _lit(STEEL.darkened(0.3), foot, lamp))
		var live := index == int(state.target)
		var beat := 1.0 if reduced_motion else 0.55 + 0.45 * signf(sin(now * 11.0))
		draw_circle(foot + Vector2(0, 2), 7, RED if live else Color("#3b1512"))
		if live: glow(foot + Vector2(0, 2), Vector2(64, 64), RED, beat)


func _draw_counter() -> void:
	var left := maxf(0.0, float(state.fuse))
	var plate_rect := Rect2(576, 572, 128, 46)
	steel_plate(plate_rect, Color("#0a0405"), Color("#4a2320"))
	var urgent := left < 3.0
	label(plate_rect.get_center() + Vector2(0, 2), "%04.1f" % left, 34, Color("#ff7a60") if urgent else RED, 1.0 + (0.1 * pulse(3.0) if urgent else 0.0), 1.0, false, _digits)
	for index in int(state.left): draw_circle(Vector2(722 + index * 18, 595), 6, WARM)


func _draw_cutters() -> void:
	var at := Vector2(_slot(state.cursor), TOP + 26)
	var bite := fade(state.cut_at, 0.18)
	prop("cutters", at + Vector2(0, 70 - 14 * bite), Vector2(1.0 - 0.25 * bite, 1.0))


func _draw_party(elapsed: float) -> void:
	var centre := CASE.get_center()
	if elapsed < 0.1 and not CameraFlash.soft(reduced_motion):
		CameraFlash.draw(self, Rect2(Vector2.ZERO, DESIGN), 1.0, false, Color("#fff3cf"))
		return
	glow(centre, Vector2(460, 420), WARM, 0.8 * (1.0 - elapsed / float(state.party)))
	_draw_cake(centre + Vector2(0, 40), pop_in(elapsed, 0.3))
	for index in 90:
		var angle := index * 2.39996
		var reach := (110.0 + 440.0 * fposmod(index * 0.7548, 1.0)) * (1.0 - exp(-elapsed * 6.0))
		var fall := minf(elapsed, 0.3) * 40.0 + maxf(0.0, elapsed - 0.3) * (90.0 + 110.0 * fposmod(index * 0.37, 1.0))
		var at := centre + Vector2.from_angle(angle) * reach + Vector2(0, fall)
		draw_set_transform(at, angle + elapsed * (3.0 + index % 5) * (0.0 if reduced_motion else 1.0))
		draw_rect(Rect2(-8, -4, 16, 8), PAPER_TONES[index % 4])
	draw_set_transform(Vector2.ZERO)
	traveller(&"idle", centre + Vector2(-330, 250), 260.0, "shocked", Color("#6d6258"))


## What was in the case all along: a cake, a string of flags, one bent candle.
func _draw_cake(at: Vector2, rise: float) -> void:
	for index in 4:
		var flag := at + Vector2((index - 1.5) * 96.0, -176.0 + 14.0 * absf(index - 1.5) + 60.0 * (1.0 - rise))
		draw_colored_polygon(PackedVector2Array([flag + Vector2(-38, -34), flag + Vector2(38, -34), flag + Vector2(32, 30), flag + Vector2(0, 44), flag + Vector2(-32, 30)]), PAPER_TONES[index % 4].darkened(0.15))
		label(flag + Vector2(0, -2), "生日快樂"[index], 38, Color("#1d1512"), rise, 1.0, false)
	draw_set_transform(at + Vector2(0, 110), 0.0, Vector2(rise, rise))
	draw_rect(Rect2(-170, -8, 340, 14), STEEL.darkened(0.2))
	for layer in 2:
		var wide := 280.0 - layer * 80.0
		var foot := -8.0 - layer * 62.0
		draw_rect(Rect2(-wide * 0.5, foot - 62, wide, 62), Color("#8a5a3c").lightened(layer * 0.1))
		draw_rect(Rect2(-wide * 0.5, foot - 62, wide, 20), Color("#f1e3cf"))
		for drop in int(wide / 28.0): draw_circle(Vector2(-wide * 0.5 + 14 + drop * 28, foot - 42), 11.0 + (drop % 3) * 3.0, Color("#f1e3cf"))
		draw_rect(Rect2(wide * 0.5 - 26, foot - 62, 26, 62), Color(0, 0, 0, 0.22))
	for candle in 5:
		var stem := Vector2(-72 + candle * 36, -132)
		draw_line(stem, stem + Vector2(10 if candle == 3 else 0, -34), PAPER_TONES[candle % 4], 7.0)
		glow(stem + Vector2(10 if candle == 3 else 0, -46), Vector2(26, 34), WARM, 0.9)
	draw_set_transform(Vector2.ZERO)
