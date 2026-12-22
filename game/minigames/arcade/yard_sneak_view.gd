extends "res://game/minigames/jobs/job_view.gd"
## Picture for 躲探照燈: the yard from above at night. Each beam is a fan of
## rays cut short by the containers, so the shadows shown are the shadows used.

const Driver = preload("res://game/minigames/arcade/yard_sneak_driver.gd")
const RAYS := 34
const TALL := 30.0
const STEEL_SHADE := Color(0.7, 0.72, 0.78)

var _fan: PackedVector2Array = []
var _shades: PackedColorArray = []
var _slice: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _slice_shades: PackedColorArray = [Color.WHITE, Color.WHITE, Color.WHITE]
var _no_uv: PackedVector2Array = []


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 214)
	_fan.resize(RAYS + 1)
	_shades.resize(RAYS + 1)


func _draw_backdrop() -> void:
	scenery("yard_ground", Color(0.62, 0.7, 0.8))
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0.01, 0.03, 0.07, 0.35))


func _draw_scene() -> void:
	_draw_fence()
	for lamp: Dictionary in state.lamps: _draw_beam(lamp)
	for spot: Vector2 in state.crates:
		glow(spot, Vector2(46, 40), WARM, 0.35 + 0.2 * pulse(1.2, spot.x))
		ground_shadow(spot + Vector2(0, 12), Vector2(26, 9))
		prop("loot_case", spot + Vector2(0, -8))
	var drawn := false
	var walls: Array = (state.walls as Array)
	for wall: Rect2 in walls:
		if not drawn and wall.end.y > float(state.player.y) + 14.0 and _in_front(wall):
			_draw_player()
			drawn = true
		_draw_container(wall, walls.find(wall))
	if not drawn: _draw_player()
	for lamp: Dictionary in state.lamps:
		glow(lamp.at, Vector2(70, 70), Color("#f4fbff"), 0.95)
		draw_circle(lamp.at, 13, Color("#5d6b73"))
		draw_circle(lamp.at, 8, Color.WHITE)
	if bool(state.drone_on): _draw_drone()
	rain(Rect2(0, 150, 1280, 570), 0.16)
	vignette(0.55)
	if fade(state.caught_at, state.caught) > 0.0: _draw_caught()


func _in_front(wall: Rect2) -> bool:
	return wall.position.y + TALL > float(state.player.y)


func _draw_fence() -> void:
	for x in range(40, 1260, 40):
		draw_line(Vector2(x, 176), Vector2(x, 146), Color("#33454f"), 4.0)
	for y in [150.0, 162.0, 172.0]: draw_line(Vector2(30, y), Vector2(1250, y), Color(0.32, 0.42, 0.47, 0.6), 2.0)
	var hole := Driver.HOLE
	# The cut fence: a warm lamp says where out is.
	glow(hole, Vector2(120, 110), WARM, 0.45)
	draw_arc(hole, Driver.SAFE, 0, TAU, 40, Color(WARM, 0.35 + 0.3 * pulse(1.0) * float(int(state.carried) > 0)), 3.0)
	for index in 5: draw_line(Vector2(52, 340 + index * 32), Vector2(74, 352 + index * 26), STEEL.darkened(0.3), 4.0)
	label(hole + Vector2(0, -78), "洞口", 22, WARM)


func _draw_beam(lamp: Dictionary) -> void:
	var from: Vector2 = lamp.at
	_fan[0] = from
	_shades[0] = Color(0.86, 0.95, 1.0, 0.55)
	for ray in RAYS:
		var angle: float = float(lamp.angle) + lerpf(-Driver.LIGHT_HALF, Driver.LIGHT_HALF, float(ray) / (RAYS - 1))
		var to := from + Vector2.from_angle(angle) * Driver.LIGHT_RANGE
		var part := 1.0
		for wall: Rect2 in state.walls: part = minf(part, Driver.cut(from, to, wall))
		_fan[ray + 1] = from.lerp(to, maxf(part, 0.02))
		_shades[ray + 1] = Color(0.75, 0.9, 1.0, 0.5 * (1.0 - part * 0.72))
	for ray in RAYS - 1:
		for corner in 3:
			var from_fan := 0 if corner == 0 else ray + corner
			_slice[corner] = _fan[from_fan]
			_slice_shades[corner] = _shades[from_fan]
		draw_primitive(_slice, _slice_shades, _no_uv)


func _draw_container(wall: Rect2, index: int) -> void:
	var picture := piece("container_a" if index % 2 == 0 else "container_b")
	draw_rect(Rect2(wall.position + Vector2(10, 16), wall.size), Color(0, 0, 0, 0.5))
	# The near side shows below the roof: a wall of ribs.
	var side := Rect2(wall.position + Vector2(0, wall.size.y - TALL), Vector2(wall.size.x, TALL))
	var paint := Color("#1b3b40") if index % 2 == 0 else Color("#45201d")
	draw_rect(side, paint.darkened(0.35))
	for rib in int(wall.size.x / 9.0): draw_rect(Rect2(side.position + Vector2(rib * 9.0, 2), Vector2(4, TALL - 4)), paint.darkened(0.05))
	var roof := Rect2(wall.position + Vector2(0, -TALL * 0.4), Vector2(wall.size.x, wall.size.y - TALL * 0.6))
	if picture == null:
		draw_rect(roof, paint)
		return
	if wall.size.x > wall.size.y: draw_texture_rect(picture, roof, false, STEEL_SHADE)
	else:
		draw_set_transform(roof.position + Vector2(roof.size.x, 0), PI * 0.5)
		draw_texture_rect(picture, Rect2(Vector2.ZERO, Vector2(roof.size.y, roof.size.x)), false, STEEL_SHADE)
		draw_set_transform(Vector2.ZERO)
	draw_rect(roof, Color(0.7, 0.85, 0.95, 0.28), false, 2.0)


func _draw_player() -> void:
	if fade(state.caught_at, state.caught) > 0.0: return
	var feet: Vector2 = state.player + Vector2(0, 12)
	ground_shadow(feet, Vector2(24, 9), 0.5)
	var frame := int(float(state.walked) / 15.0) % 8 if bool(state.moving) else -1
	var picture := player_art.travel(str(state.facing), frame, int(state.carried) > 0)
	if picture != null:
		var extent := picture.get_size() * 92.0 / picture.get_height()
		draw_texture_rect(picture, Rect2(feet - Vector2(extent.x * 0.5, extent.y - 6), extent), false, Color(0.78, 0.86, 0.95))
	for index in int(state.carried): prop("loot_case", feet + Vector2(0, -92 - index * 22), Vector2(0.8, 0.8))
	if float(state.exposure) > 0.0:
		var at := feet + Vector2(44, -84)
		draw_arc(at, 17, -PI * 0.5, -PI * 0.5 + TAU * float(state.exposure), 24, RED, 7.0)
		label(at, "!", 24, RED)


func _draw_drone() -> void:
	var at: Vector2 = state.drone
	var pool := PackedVector2Array()
	for index in 24: pool.append(at + Vector2.from_angle(TAU * index / 24.0) * Driver.DRONE_SIGHT)
	draw_colored_polygon(pool, Color(1.0, 0.3, 0.24, 0.24))
	glow(at, Vector2(90, 90), RED, 0.5)
	prop("drone", at + Vector2(0, -70 + 5 * sin(now * 5.0)), Vector2(1.1, 1.1))


## The light has him: he poses, the loudspeaker is polite.
func _draw_caught() -> void:
	var elapsed := age(state.caught_at)
	var at: Vector2 = state.caught_spot
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.62))
	glow(at, Vector2(210, 170), Color.WHITE, 0.95)
	traveller(&"up", at + Vector2(0, 60), 200.0, "shocked")
	if elapsed < 0.1 and not reduced_motion: draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(1, 1, 1, 0.85))
	label(Vector2(640, 610), "廣播：那位客人，笑一個喔。", 32, CREAM, pop_in(elapsed))
