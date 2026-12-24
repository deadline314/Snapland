extends "res://game/minigames/party/party_round_view.gd"
## A film set at night. The director hides behind his clapper; everybody caught
## moving ends up on the line of failed pictures over the stage.

const BACKDROP = preload("res://assets/minigames/backdrops/rewind-premiere.webp")
const KAKA = preload("res://assets/characters/director-kaka.webp")
const CAMERAS = preload("res://assets/ui/after-hours-props.webp")
const CELL := 268.0
const PIE := 8
const BOARD := 6
const STICK := 7
const START_X := 84.0
const END_X := 790.0
## The lanes lean, so that the people in front do not cover the ones behind.
const LEAN := 0.62
const FRONT := 684.0
const KAKA_AT := Vector2(1118, 474)
const KAKA_SIZE := 318.0
const MOST_PICTURES := 9


func _lane(index: int) -> float:
	var count := round_state.seats.size()
	return FRONT - (count - 1 - index) * (66.0 if count > 2 else 110.0)


func _depth(y: float) -> float: return remap(y, 486.0, FRONT, 0.8, 1.04)


func _spot(index: int) -> Vector2:
	var row: Dictionary = round_state.rows[round_state.seats[index]]
	var y := _lane(index)
	return Vector2(lerpf(START_X, END_X, row.x / round_state.GOAL) + (FRONT - y) * LEAN, y)


func _scene() -> void:
	# Pushed up a little: everybody has to stand on the boards, not in the bay.
	draw_texture_rect(BACKDROP, Rect2(0, -78, DESIGN.x, 800), false)
	progress = ""
	_failed_pictures()
	_goal_line()
	draw_texture_rect_region(CAMERAS, Rect2(958, 268, 170, 236), Rect2(330, 10, 230, 276))
	_director()
	for index in round_state.seats.size(): _runner(round_state.seats[index], _spot(index))
	var newest := 9.0
	if not round_state.bloopers.is_empty(): newest = round_state.clock - round_state.bloopers[-1].at
	flash(1.0 - newest * 4.0)


## Flat: mark
func _goal_line() -> void:
	var top := _lane(0) - 22.0
	for part in 14:
		var y := lerpf(top, 706.0, part / 14.0)
		var x := END_X + 58.0 + (FRONT - y) * LEAN
		draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 22, y), Vector2(x + 19, y + 14), Vector2(x - 3, y + 14)]), Color(1.0, 0.93, 0.8, 0.85) if part % 2 else Color(0.85, 0.2, 0.28, 0.85))


func _cut(index: int) -> Rect2:
	return Rect2(Vector2(index % 3, index / 3) * CELL, Vector2(CELL, CELL))


func _director() -> void:
	var stage: String = round_state.stage if round_state.phase == "play" else "hide"
	var time: float = round_state.stage_time
	var just: bool = not round_state.bloopers.is_empty() and round_state.clock - round_state.bloopers[-1].at < 0.9
	var face := 1 if just or round_state.phase != "play" else 0 if stage == "look" else 2
	var bounce := 0.0 if still else (7.0 * absf(sin(time * 9.0)) if stage == "look" and time < 0.35 else 2.0 * sin(age * 2.6))
	var area := Rect2(KAKA_AT + Vector2(-KAKA_SIZE * 0.5, -KAKA_SIZE - bounce), Vector2(KAKA_SIZE, KAKA_SIZE + bounce))
	Props.contact_shadow(self, KAKA_AT + Vector2(0, -8), 230.0)
	draw_texture_rect_region(KAKA, area, _cut(face))
	# 1 in front of the eyes, 0 down at the belly. It twitches before it falls.
	var cover := 1.0
	if stage == "look": cover = maxf(0.0, 1.0 - time * 9.0)
	elif stage == "warn": cover = 1.0 - 0.34 * smoothstep(0.0, 0.8, time / 0.5) + (0.0 if still else 0.04 * sin(time * 60.0))
	var clapper := KAKA_AT + Vector2(-8, lerpf(-58.0, -196.0, cover) - bounce)
	draw_set_transform(clapper, -0.05 if stage == "look" else 0.0)
	draw_texture_rect_region(KAKA, Rect2(-104, -96, 208, 208), _cut(BOARD))
	words("第 %d 次" % (round_state.looks + 1), Vector2(-84, 38), 27, Color("#fff4e6"), 168, HORIZONTAL_ALIGNMENT_CENTER)
	var open := 0.0 if stage == "look" else 0.3
	draw_set_transform(clapper + Vector2(-88, -56).rotated(0.0), -open)
	draw_texture_rect_region(KAKA, Rect2(-10, -106, 196, 196), _cut(STICK))
	draw_set_transform(Vector2.ZERO)
	if round_state.phase == "play": _shout(stage, time)


## What he shouts, on a paper bubble: run, or stop.
## Flat: mark
func _shout(stage: String, time: float) -> void:
	var stop := stage == "look"
	var text := "卡！" if stop else "……" if stage == "warn" else "快跑！"
	var pop := 1.0 if still else 1.0 + 0.35 * maxf(0.0, 1.0 - time * 6.0)
	var at := Vector2(1122, 134)
	draw_set_transform(at, 0.03 if stop else -0.03, Vector2.ONE * pop)
	var face := Color("#d8263f") if stop else Paper.TICKET
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 26), Vector2(22, 26), Vector2(4, 54)]), INK)
	draw_rect(Rect2(-92, -36, 184, 70), INK)
	draw_rect(Rect2(-87, -31, 174, 60), face)
	draw_string(Paper.font(), Vector2(-87, 16), text, HORIZONTAL_ALIGNMENT_CENTER, 174, 46, Color.WHITE if stop else INK)
	draw_set_transform(Vector2.ZERO)


func _runner(seat: int, feet: Vector2) -> void:
	var row: Dictionary = round_state.rows[seat]
	var since: float = round_state.clock - row.at
	var scale := _depth(feet.y)
	Props.contact_shadow(self, feet, 100.0 * scale)
	ring(seat, feet, 50.0 * scale)
	match row.state:
		"home":
			var jump := 0.0 if still else -34.0 * absf(sin(age * 6.0 + seat))
			Cast.stand(self, cast.pose(seat, &"up", "tongue"), feet + Vector2(34, jump), scale)
			tag(seat, feet + Vector2(34, jump), scale, 184.0)
		"pie":
			Cast.stand(self, cast.pose(seat, &"up", "shocked"), feet, scale)
			var part := clampf(since / round_state.PIE_SECONDS, 0.0, 1.0)
			var from := KAKA_AT + Vector2(-80, -130)
			var to := feet + Cast.FACE * scale
			_pie(from.lerp(to, part) + Vector2(0, -90.0 * sin(part * PI)), 0.34 + 0.12 * part, part * 7.0)
		"down":
			var slide := clampf(since / 0.6, 0.0, 1.0)
			var turn := 0.0 if still else -PI * 0.5 * (1.0 - smoothstep(0.75, 1.0, since / round_state.DOWN_SECONDS)) * minf(1.0, since * 7.0)
			var lie := absf(sin(turn))
			Cast.stand(self, cast.pose(seat, &"up" if lie > 0.4 else &"idle", "sorry"), feet + Vector2(0, 44.0 * scale * lie), scale, turn, Vector2.ONE, Color.WHITE, true)
			var head := feet + Vector2(0, 44.0 * scale * lie) + Vector2(0, -80.0 * scale) + ((Cast.FACE - Vector2(0, -80.0)) * scale).rotated(turn)
			_pie(head, 0.44, turn)
			if slide < 1.0 and not still: Props.dust_puffs(self, feet + Vector2(30, 0), since, 60.0)
		_:
			var travelled := feet.x - START_X
			Cast.stand(self, cast.walk(seat, travelled, scale, row.speed < 0.6), feet + Vector2(0, hop(seat)), scale, clampf(row.speed * 0.006, 0.0, 0.1))
			tag(seat, feet + Vector2(0, hop(seat)), scale, 184.0)


func _pie(at: Vector2, scale: float, turn: float) -> void:
	draw_set_transform(at, turn, Vector2.ONE * scale)
	draw_texture_rect_region(KAKA, Rect2(-CELL * 0.5, -CELL * 0.5, CELL, CELL), _cut(PIE))
	draw_set_transform(Vector2.ZERO)


## A rope along the top with a print of everybody who was caught, pie and all.
func _failed_pictures() -> void:
	if round_state.bloopers.is_empty() or round_state.phase == "ready": return
	Props.rope(self, Vector2(30, 104), Vector2(960, 112), 6.0)
	var first: int = maxi(0, round_state.bloopers.size() - MOST_PICTURES)
	for index in range(first, round_state.bloopers.size()):
		var made: Dictionary = round_state.bloopers[index]
		var since: float = round_state.clock - made.at
		var drop := 1.0 if still else minf(1.0, since * 3.0)
		var swing := 0.0 if still else 0.06 * sin(age * 2.0 + index) + 0.3 * (1.0 - drop)
		_print(made.seat, Vector2(82 + (index - first) * 100, 108), swing, drop)


## Flat: mark
func _print(seat: int, at: Vector2, turn: float, shown: float) -> void:
	draw_set_transform(at, turn, Vector2.ONE * shown)
	draw_rect(Rect2(-41, 3, 88, 104), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(-44, 0, 88, 104), Paper.TICKET)
	draw_rect(Rect2(-37, 7, 74, 74), Cast.tint(seat).darkened(0.35))
	draw_texture_rect_region(cast.pose(seat, &"idle", "shocked"), Rect2(-37, 7, 74, 74), Rect2(9, 11, 30, 30))
	draw_texture_rect_region(KAKA, Rect2(-27, 24, 56, 56), _cut(PIE))
	draw_string(Paper.font(), Vector2(-44, 99), "NG", HORIZONTAL_ALIGNMENT_CENTER, 88, 17, Cast.deep(seat))
	draw_rect(Rect2(-7, -8, 14, 18), Cast.tint(seat))
	draw_set_transform(Vector2.ZERO)
