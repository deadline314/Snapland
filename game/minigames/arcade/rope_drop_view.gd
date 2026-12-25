extends "res://game/minigames/jobs/job_view.gd"
## Picture for 垂降: the hotel's outer wall slides past, the town lies far below
## at the sides. Lit windows spill warm light on the tiles and on the player.

const Stage = preload("res://game/minigames/stage_kit.gd")
const METRE := 56.0
const EYE_LINE := 292.0
## The painted wall repeats every four floors; its third column of windows is the way down.
const WALL_X := 228.0
const WALL_W := 672.0
const COLUMN := 640.0
const GROUND_Y := 640.0
const PANE := Vector2(116, 112)


func _set_the_stage() -> void:
	word_anchor = Vector2(1086, 300)


## The camera stops with the pavement at the foot of the screen.
func _y(height: float) -> float:
	var eye := EYE_LINE + maxf(0.0, (GROUND_Y - EYE_LINE) - (float(state.ground) - float(state.depth)) * METRE)
	return eye + (height - float(state.depth)) * METRE


func _draw_backdrop() -> void:
	var fall := float(state.depth) / float(state.ground)
	var picture := piece("tower_city")
	if picture != null: draw_texture_rect(picture, Rect2(-60, -60 - 60 * fall, 1400, 860), false, Color(0.8, 0.9, 1.0))
	var wall := piece("tower_wall")
	if wall == null: return
	var tile := WALL_W
	var start := _y(0.0) - 0.5 * float(state.floor_height) * METRE + 8.0
	var top := fposmod(start, tile) - tile
	while top < DESIGN.y:
		draw_texture_rect(wall, Rect2(WALL_X, top, WALL_W, tile), false, Color(0.82, 0.88, 0.94))
		top += tile
	for band in 6:
		draw_rect(Rect2(WALL_X + band * 6, 0, 6, 720), Color(0, 0, 0, 0.4 - band * 0.06))
		draw_rect(Rect2(WALL_X + WALL_W - 6 - band * 6, 0, 6, 720), Color(0, 0, 0, 0.5 - band * 0.07))


func _draw_scene() -> void:
	var looks: Array = state.looks
	for index in looks.size():
		var y := _y((index + 1.0) * float(state.floor_height))
		if y < -140.0 or y > 860.0: continue
		_draw_window(index, y, str(looks[index]))
	_draw_ground()
	_draw_rope_and_player()
	aside(_draw_gauge)
	rain(Rect2(0, 120, 1280, 600), 0.42 if bool(state.wet) else 0.18, -0.12, 1700.0)
	if fade(state.crash_at, state.crash) > 0.0: label(Vector2(COLUMN, 236), "救命", 40, CREAM, pop_in(age(state.crash_at)))


func _draw_window(index: int, y: float, look: String) -> void:
	var pane := Rect2(Vector2(COLUMN, y) - PANE * 0.5, PANE)
	var lit := look == "lit"
	if look == "flicker" and not reduced_motion: lit = fposmod(now * 9.0, 1.0) < 0.45
	# Neighbours: scattered, dim, harmless.
	for side in 3:
		var hash_value := fposmod(sin((index + 1) * 12.99 + side * 78.2 + float(state.towers)) * 43758.5, 1.0)
		if hash_value > 0.78: draw_rect(Rect2(Vector2([314.0, 478.0, 804.0][side], y) - PANE * 0.5, PANE), Color(0.45, 0.62, 0.66, 0.16))
	if look == "flicker" and reduced_motion: draw_rect(pane, Color(WARM, 0.35))
	if lit:
		glow(pane.get_center(), Vector2(210, 180), Color("#ffd48a"), 0.75)
		draw_rect(pane, Color("#ffcf7a") if look == "lit" else Color("#a97b3a"))
		draw_rect(Rect2(pane.position, Vector2(PANE.x, 12)), Color("#fff0c4"))
		if look == "lit": _draw_sleeper(pane, index)
		draw_line(pane.position + Vector2(PANE.x * 0.5, 0), pane.position + Vector2(PANE.x * 0.5, PANE.y), Color("#4b3318"), 5.0)
		draw_rect(pane, Color("#2a3a3e"), false, 6.0)
	if fade(state.yell_at, state.yell) > 0.0 and int(state.yell_floor) == index:
		var picture := piece("window_man")
		if picture != null: draw_texture_rect(picture, pane.grow(34), false)
	if bool(state.windows[index].can):
		var at := Vector2(COLUMN + 76, y + 40)
		draw_rect(Rect2(at + Vector2(-26, 15), Vector2(52, 7)), STEEL.darkened(0.3))
		glow(at, Vector2(44, 44), WARM, 0.45 + 0.2 * pulse(1.3, index))
		draw_circle(at, 15, Color("#2b2f33"))
		draw_circle(at, 12, Color("#c3ccd0"))
		for hole in 3: draw_circle(at + Vector2.from_angle(hole * TAU / 3.0 + 0.5) * 6.5, 2.6, Color("#20262a"))


## Someone brushes his teeth behind the glass.
func _draw_sleeper(pane: Rect2, index: int) -> void:
	var sway := 0.0 if reduced_motion else sin(now * 5.0 + index) * 3.0
	var tone := Color(0.24, 0.14, 0.07, 0.85)
	var at := Vector2(pane.position.x + 34 + (index % 2) * 48 + sway, pane.end.y)
	draw_circle(at + Vector2(0, -60), 15, tone)
	draw_rect(Rect2(at + Vector2(-22, -44), Vector2(44, 44)), tone)
	draw_line(at + Vector2(8, -56), at + Vector2(30 + sway, -50), tone, 5.0)


func _draw_ground() -> void:
	var y := _y(float(state.ground)) + 52.0
	if y > 780.0: return
	draw_rect(Rect2(0, y, 1280, 720), Color("#0a0f14"))
	draw_rect(Rect2(0, y, 1280, 5), Color("#50626c"))
	for index in 12: draw_rect(Rect2(COLUMN - 132 + index * 22, y + 8, 12, 12), WARM.darkened(0.15) if index % 2 == 0 else Color("#1a1a1a"))
	glow(Vector2(COLUMN, y + 4), Vector2(320, 60), Color("#cfeaf2"), 0.4)


func _draw_rope_and_player() -> void:
	var at := Vector2(COLUMN - 6, _y(float(state.depth)))
	var speed := float(state.speed)
	var crash := age(state.crash_at)
	if crash >= 0.0 and crash < float(state.crash):
		# One boot in the loop, head a hand above the pavement.
		var swing := 0.22 * sin(crash * 5.0) * float(not reduced_motion)
		var hook := Vector2(COLUMN, at.y - 230)
		Stage.strip(self, "rope", Vector2(COLUMN, -10), hook, 9.0)
		draw_set_transform(hook, swing)
		var picture := piece("rope_dangle")
		if picture != null:
			var extent := picture.get_size() * 2.6
			draw_texture_rect(picture, Rect2(Vector2(-extent.x * 0.5, 0), extent), false)
		draw_set_transform(Vector2.ZERO)
		return
	var yell := age(state.yell_at)
	var shake := jitter(6.0 * fade(state.yell_at, 0.5), 40.0)
	var hemp := Color(0.62, 0.74, 0.8) if bool(state.wet) else Color.WHITE
	Stage.strip(self, "rope", Vector2(COLUMN + 5, -10), at + Vector2(10, -6), 9.0, 0.0, Color(0, 0, 0, 0.45))
	Stage.strip(self, "rope", Vector2(COLUMN, -10), at + Vector2(6, -8), 9.0, 0.0, hemp)
	Stage.strip(self, "rope", at + Vector2(0, 10), at + Vector2(-8 - speed * 3.0, 120 - speed * 6.0), 8.0, 0.0, hemp)
	var kick := 0.0 if reduced_motion else sin(float(state.depth) * 3.4) * 0.07 * clampf(speed / 3.0, 0.0, 1.0)
	var lit := false
	for index in (state.looks as Array).size():
		if str(state.looks[index]) == "lit" and absf(_y((index + 1.0) * float(state.floor_height)) - at.y) < 70.0: lit = true
	prop("rope_down", at + shake + Vector2(-14, 0), Vector2(1.15, 1.15), Color("#ffe2ae") if lit else Color(0.8, 0.87, 0.95), -0.25 * clampf(speed / 9.5, 0.0, 1.0) + kick)
	if speed < 0.5 and not bool(state.held) and int(state.floors) > 0 and bool(state.wet) and fposmod(now, 0.8) < 0.4: draw_circle(at + Vector2(10, 40), 4, COLD)
	if yell >= 0.0 and yell < 0.5:
		var slipper := at + Vector2(-20 + 160 * yell, -150 + 280 * yell)
		draw_set_transform(slipper, yell * 14.0)
		draw_rect(Rect2(-20, -8, 40, 16), Color("#a8503c"))
		draw_rect(Rect2(2, -13, 14, 22), Color("#e0b49a"))
		draw_set_transform(Vector2.ZERO)


## Speed rail with the two limits that matter, and how much wall is left.
func _draw_gauge() -> void:
	var rail := Rect2(960, 360, 18, 250)
	pen.draw_rect(rail.grow(6), Color(TERM_PLATE, 0.92))
	var full := float(state.run)
	var level := clampf(float(state.speed) / full, 0.0, 1.0)
	var grab := float(state.grab_speed) / full
	var tone := COLD if level <= grab else (WARM if level < 0.75 else RED)
	pen.draw_rect(Rect2(rail.position + Vector2(0, rail.size.y * (1.0 - level)), Vector2(rail.size.x, rail.size.y * level)), tone)
	var mark := rail.end.y - rail.size.y * grab
	pen.draw_line(Vector2(rail.position.x - 8, mark), Vector2(rail.end.x + 8, mark), CREAM, 3.0)
	pen.draw_string(_font, Vector2(rail.end.x + 16, mark + 7), "拿得到、也站得穩", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CREAM)
	pen.draw_string(_font, Vector2(rail.end.x + 16, rail.position.y + 18), "會摔下去", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, RED)
	pen.draw_string(_font, Vector2(960, 650), "離地 %d 公尺" % maxi(0, ceili(float(state.ground) - float(state.depth))), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, CREAM)
