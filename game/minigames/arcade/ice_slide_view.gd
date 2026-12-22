extends "res://game/minigames/candy/plant_view.gd"
## The freezer from above: blocks, robots with a red eye, padlocks on the wall.

const COLUMNS := 13
const ROWS := 7
const CELL := 68.0
const ORIGIN := Vector2(198, 166)
const ICE := Color("#8fc4dc")


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 232)


func _draw_backdrop() -> void:
	room("freezer_bg", Color(0.86, 0.88, 0.95))


func spot(cell: Vector2) -> Vector2:
	return ORIGIN + (cell + Vector2(0.5, 0.5)) * CELL


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	var room_now := Rect2(ORIGIN, Vector2(COLUMNS, ROWS) * CELL)
	shade(room_now, 0.36)
	var cold := Color(0.95, 1.12, 1.3)
	for y: float in [room_now.position.y - 24.0, room_now.end.y - 2.0]: tiled("crane_rail", Rect2(room_now.position.x - 24, y, room_now.size.x + 48, 26), cold)
	for x: float in [room_now.position.x - 24.0, room_now.end.x - 2.0]: tiled("guide_rail", Rect2(x, room_now.position.y - 4, 26, room_now.size.y + 8), cold, 0.0, true)
	_draw_grid()
	for lock: Dictionary in state.locks: _draw_lock(lock)
	for flat: Dictionary in state.flats:
		var gone := age(flat.at_time)
		fit("guard_flat", spot(flat.cell), 78.0, Color(1, 1, 1, clampf(2.0 - gone * 1.9, 0.0, 1.0)))
		scatter(spot(flat.cell), gone, RED, 12, 120.0)
	for shard: Dictionary in state.shards: scatter(spot(shard.cell), age(shard.at_time), ICE, 18, 130.0, 0.5)
	if not bool(state.cut): _draw_aim()
	for cell: Vector2i in state.blocks: _draw_block(spot(cell), 1.0)
	for block: Dictionary in state.sliding:
		var at := spot(block.at)
		if not reduced_motion:
			for index in 3: fit("ice_block", at - Vector2(block.way) * (30.0 + index * 26.0), CELL * (0.98 - index * 0.08), Color(0.6, 0.8, 1.0, 0.3 - index * 0.09))
			scatter(at - Vector2(block.way) * 40.0, fposmod(now, 0.3), Color.WHITE, 6, 50.0, 0.3)
		_draw_block(at, 1.06)
	for guard: Dictionary in state.guards: _draw_guard(guard)
	if bool(state.cut): _draw_frozen()
	else: _draw_thief()
	vignette(0.4)


func _draw_block(at: Vector2, grow: float) -> void:
	var half := CELL * 0.47 * grow
	shade(Rect2(at - Vector2(half - 3, half - 9), Vector2.ONE * half * 2), 0.45)
	fit("ice_block", at, CELL * 1.02 * grow, Color(0.62, 0.8, 0.98))


## The cells he can stand on, just visible.
## Flat: mark
func _draw_grid() -> void:
	for x in range(1, COLUMNS): draw_rect(Rect2(ORIGIN.x + x * CELL - 1, ORIGIN.y, 2, ROWS * CELL), Color(0.6, 0.8, 0.9, 0.09))
	for y in range(1, ROWS): draw_rect(Rect2(ORIGIN.x, ORIGIN.y + y * CELL - 1, COLUMNS * CELL, 2), Color(0.6, 0.8, 0.9, 0.09))


## The line a block would take, when he faces one.
## Flat: mark
func _draw_aim() -> void:
	var here := Vector2i(roundi(state.at.x), roundi(state.at.y))
	var way: Vector2i = state.look
	var next := here + way
	if not state.blocks.has(next): return
	var from := next
	var hits := 0
	while true:
		var beyond := next + way
		if beyond.x < 0 or beyond.y < 0 or beyond.x >= COLUMNS or beyond.y >= ROWS or state.blocks.has(beyond): break
		next = beyond
		for guard: Dictionary in state.guards: hits += int(Vector2(guard.at).distance_to(next) < 0.6)
	var tone := GOLD if hits > 0 else Color(BONE, 0.7)
	draw_rect(Rect2(spot(from) - Vector2.ONE * 36, Vector2.ONE * 72), tone, false, 4.0)
	if next == from: return
	for step in range(1, int(Vector2(next - from).length()) + 1):
		var at := spot(Vector2(from) + Vector2(way) * step)
		draw_rect(Rect2(at - Vector2.ONE * 6, Vector2.ONE * 12), tone)


func _draw_lock(lock: Dictionary) -> void:
	var at := spot(lock.cell) - Vector2(lock.way) * 20.0
	var opened := age(lock.open_at)
	if float(lock.open_at) > 0.0:
		ring(at, opened, 130.0, GOLD, 0.5)
		scatter(at, opened, GOLD, 20, 210.0)
		return
	glow(at, Vector2(64, 64), WARM, 0.5 + 0.2 * pulse(0.8))
	fit("padlock", at, 66.0)


func _draw_guard(guard: Dictionary) -> void:
	var at := spot(guard.at)
	var enter := 1.0 if reduced_motion else smoothstep(0.0, 0.5, age(guard.alive_at))
	var asleep := age(guard.alive_at) < 0.9
	ground_shadow(at + Vector2(3, 8), Vector2(30, 24) * enter, 0.5)
	var way: Vector2i = guard.way
	var hop := 0.0 if reduced_motion or asleep else 5.0 * absf(sin(now * 9.0 + at.x))
	fit("guard", at - Vector2(0, 10 + hop), 80.0 * enter, Color(0.7, 0.75, 0.85) if asleep else Color(1.15, 1.15, 1.15), 0.0, way.x > 0)
	if not asleep: glow(at + Vector2(way) * 40.0, Vector2(46, 46), RED, 0.5)


func _draw_thief() -> void:
	var feet := spot(state.at) + Vector2(0, 26)
	ground_shadow(feet + Vector2(0, -2), Vector2(24, 9), 0.5)
	var way: Vector2i = state.look
	var view: String = {Vector2i.UP: "back", Vector2i.DOWN: "front", Vector2i.LEFT: "left", Vector2i.RIGHT: "right"}[way]
	var shove := fade(state.push_at, 0.16)
	walker(view, int(now * 11.0) % 8 if bool(state.walking) and not reduced_motion else -1, feet + Vector2(way) * 12.0 * shove, 84.0)
	if not reduced_motion and fposmod(now, 1.6) < 0.7: glow(feet + Vector2(way) * 22.0 + Vector2(0, -66 - 14 * fposmod(now, 1.6)), Vector2(15, 12), Color(0.85, 0.95, 1.0), 0.5)


## He goes stiff, falls over like a board and slides into the wall.
func _draw_frozen() -> void:
	var elapsed := age(state.cut_at)
	var from: Vector2 = state.cut_spot
	var way := Vector2(state.frozen_way)
	var wall := from
	while Rect2(ORIGIN, Vector2(COLUMNS, ROWS) * CELL).grow(-34).has_point(wall + way * 10.0): wall += way * 10.0
	var slide := 1.0 if reduced_motion else smoothstep(0.55, 1.15, elapsed)
	var at := from.lerp(wall, slide)
	var tip := 0.0 if elapsed < 0.4 and not reduced_motion else PI * 0.5 * smoothstep(0.4, 0.55, elapsed)
	if slide > 0.0:
		var aside := way.orthogonal()
		for index in 5: streak(from + aside * (index * 7.0 - 14.0) + way * (index * 13 % 17), at + aside * (index * 7.0 - 14.0), Color(0.85, 0.97, 1.0, 0.16 + 0.1 * (index % 3)), 2.0)
	var turn := tip * (1.0 if way.x >= 0 else -1.0)
	draw_set_transform(at, turn)
	var slab := piece("ice_tall")
	var place := Rect2(-39, -66, 78, 112)
	if slab != null: draw_texture_rect(slab, place, false, Color(0.75, 0.9, 1.0))
	var picture := player_art.travel("front", -1, false, true)
	if picture != null:
		var extent := picture.get_size() * 84.0 / picture.get_height()
		draw_texture_rect(picture, Rect2(Vector2(-extent.x * 0.5, 36 - extent.y), extent), false, Color(0.62, 0.86, 1.0))
	# The same ice once more in front of him, thin enough to see the face.
	if slab != null: draw_texture_rect(slab, place, false, Color(1.1, 1.2, 1.25, 0.34))
	draw_set_transform(Vector2.ZERO)
	if slide >= 1.0: scatter(wall, elapsed - 1.15, ICE, 20, 130.0, 0.5)
