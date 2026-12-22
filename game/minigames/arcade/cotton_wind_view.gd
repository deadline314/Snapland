extends "res://game/minigames/candy/plant_view.gd"
## The hall from above, and a ball of filter wool with half of the hall on it.

const ART := {"bolt": "junk_bolt", "mug": "junk_mug", "helmet": "junk_helmet", "boot": "junk_boot", "wrench": "junk_wrench", "extinguisher": "junk_extinguisher", "robot": "mouse_a", "crate": "junk_crate", "drum": "junk_drum", "vending": "junk_vending", "forklift": "junk_forklift"}

## Too heavy to lie on their side.
const UPRIGHT: Array[String] = ["robot", "crate", "drum", "vending", "forklift", "extinguisher"]

var _camera := Vector2.ZERO
var _zoom := 1.0
var _last := -1.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 230)


func _draw_backdrop() -> void:
	shade(Rect2(Vector2.ZERO, DESIGN), 1.0)


func _draw_scene() -> void:
	# The camera steps back as the ball grows.
	var delta := clampf(now - _last, 0.0, 0.1) if _last >= 0.0 else 10.0
	_last = now
	_zoom = lerpf(_zoom, clampf(1.12 - float(state.girth) / 260.0, 0.62, 1.0), 1.0 - exp(-2.0 * delta))
	var hall: Vector2 = state.hall
	var view := DESIGN / _zoom
	var goal := (Vector2(state.at) - Vector2(view.x * 0.5, view.y * 0.55)).clamp(Vector2(-60, -190 / _zoom), hall - view + Vector2(60, 70))
	_camera = _camera.lerp(goal, 1.0 - exp(-7.0 * delta))
	draw_set_transform(-_camera * _zoom, 0.0, Vector2.ONE * _zoom)
	_draw_floor(hall)
	var order: Array = state.things
	for thing: Dictionary in order: _draw_thing(thing)
	if bool(state.bear_on) and not bool(state.cut): _draw_bear(state.bear, "move")
	_draw_ball()
	if bool(state.cut): _draw_squashed()
	var hit := age(state.bump_at)
	scatter(state.bump_spot, hit, Color("#cf9aac"), 18, 170.0, 0.5)
	draw_set_transform(Vector2.ZERO)
	_draw_size()
	vignette(0.5)


## Our own drawing calls inside the camera; `fit` resets to this transform.
func _in_hall(at: Vector2, turn := 0.0, grow := Vector2.ONE) -> void:
	draw_set_transform((at - _camera) * _zoom, turn, grow * _zoom)


func _draw_floor(hall: Vector2) -> void:
	var picture := piece("wool_bg")
	if picture != null:
		for x in 2:
			for y in 2:
				var size_now := hall * 0.5
				_in_hall(Vector2(size_now.x * (2 if x == 1 else 0), size_now.y * (2 if y == 1 else 0)), 0.0, Vector2(-1 if x == 1 else 1, -1 if y == 1 else 1))
				draw_texture_rect(picture, Rect2(Vector2.ZERO, size_now), false, Color(1.3, 1.3, 1.38))
	_in_hall(Vector2.ZERO)
	for x: float in [-60.0, hall.x]:
		tiled("guide_rail", Rect2(x, -60, 60, hall.y + 120), Color(0.85, 0.85, 0.95), 0.0, true)
		tiled("floor_line_up", Rect2(x - 14.0 if x > 0.0 else 4.0, 0, 10, hall.y), Color(1.3, 1.3, 1.3), 0.0, true)
	for y: float in [-60.0, hall.y]:
		tiled("crane_rail", Rect2(-60, y, hall.x + 120, 60), Color(0.95, 0.95, 1.05))
		tiled("floor_line", Rect2(0, y - 14.0 if y > 0.0 else 4.0, hall.x, 10), Color(1.3, 1.3, 1.3))


func _piece_at(art: String, at: Vector2, span: float, tint: Color, turn: float) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size()
	extent *= span / maxf(extent.x, extent.y)
	_in_hall(at, turn)
	draw_texture_rect(picture, Rect2(-extent * 0.5, extent), false, tint)


func _draw_thing(thing: Dictionary) -> void:
	var at: Vector2 = thing.at
	var span := float(thing.size) * 2.3
	if (at - _camera).x < -span or (at - _camera).x > DESIGN.x / _zoom + span: return
	var can := float(thing.size) < float(state.fit)
	_in_hall(at + Vector2(3, 6), 0.0, Vector2(1.0, 0.7))
	round_shade(Vector2.ZERO, float(thing.size) * 1.02, 0.45)
	# A thin mint ring marks what will stick, once the ball is close to it.
	var near := at.distance_to(state.at) < float(state.girth) + 230.0
	if near:
		_in_hall(at)
		mark_ring(Vector2.ZERO, float(thing.size) * 1.22, Color(MINT if can else RED, 0.85 if can else 0.5))
	_piece_at(ART[thing.kind], at, span, Color.WHITE, float(thing.turn) if UPRIGHT.find(str(thing.kind)) < 0 else 0.0)


func _draw_ball() -> void:
	var at: Vector2 = state.at
	var girth := float(state.girth)
	_in_hall(at + Vector2(6, 12), 0.0, Vector2(1.05, 0.85))
	round_shade(Vector2.ZERO, girth, 0.5)
	_in_hall(Vector2.ZERO)
	glow(at, Vector2.ONE * (girth * 2.0 + 40.0), SYRUP, 0.4)
	var hop := squash(age(state.pick_at), 0.14, 0.2)
	var rolled: Vector2 = state.rolled
	var turn := rolled.x * 0.35 + rolled.y * 0.2
	var picture := piece("fluff")
	_in_hall(at, turn, hop)
	if picture != null: draw_texture_rect(picture, Rect2(-Vector2.ONE * girth * 1.12, Vector2.ONE * girth * 2.24), false, Color(1.35, 1.2, 1.28))
	# Stuck things ride round with the roll and vanish under the ball.
	for index in state.stuck.size():
		var item: Dictionary = state.stuck[index]
		var spin := float(item.angle) + rolled.x * 0.8
		var tip := sin(rolled.y * 0.9 + index * 1.7)
		var spot := at + Vector2(cos(spin) * girth * 0.86, sin(spin) * girth * 0.7 + tip * girth * 0.2)
		var size_now := minf(float(item.size) * 2.0, girth * 1.5)
		if str(item.kind) == "bear": _draw_bear(at + Vector2(cos(spin), sin(spin) * 0.6) * girth * 0.5 + Vector2(0, girth * 0.5), "down", minf(1.0, girth / 130.0))
		else: _piece_at(ART[item.kind], spot, size_now, Color(0.92, 0.9, 0.95), spin + 0.6)
	# He pushes from behind.
	var feet := at - (Vector2(state.speed).normalized() if Vector2(state.speed).length() > 20.0 else Vector2.RIGHT) * Vector2(girth + 16, girth * 0.7 + 18) + Vector2(0, 26)
	if bool(state.cut): return
	_in_hall(Vector2.ZERO)
	walker(str(state.facing), int(float(state.walked) / 16.0) % 8 if Vector2(state.speed).length() > 25.0 else -1, feet, 78.0, Color(0.88, 0.88, 0.96))


func _draw_bear(feet: Vector2, pose: String, grow := 0.62) -> void:
	_in_hall(Vector2.ZERO)
	ground_shadow(feet + Vector2(0, 4), Vector2(92, 22) * grow * 1.4, 0.6)
	_bear_picture(pose, feet, grow)


## `actor` draws in screen space, so it gets the camera already worked in.
func _bear_picture(pose: String, feet: Vector2, grow: float) -> void:
	draw_set_transform(Vector2.ZERO)
	actor("presser", pose, loop(1.1) if pose == "move" else 0.99, (feet - _camera) * _zoom, grow * _zoom, float(state.at.x) < feet.x)


## A footprint, and him in the middle of it wearing the wool.
func _draw_squashed() -> void:
	var elapsed := age(state.cut_at)
	var at: Vector2 = state.cut_spot
	_piece_at("paw_print", at + Vector2(0, -16), 300.0, Color(0.72, 0.72, 0.84), 0.0)
	_in_hall(Vector2.ZERO)
	var flat := 0.3 if elapsed < 1.1 and not reduced_motion else 0.3 + 0.7 * smoothstep(1.1, 1.35, elapsed)
	var picture := player_art.travel("front", -1, false, true)
	if picture != null:
		var extent := picture.get_size() * 150.0 / picture.get_height()
		extent = Vector2(extent.x * (1.9 - 0.9 * flat), extent.y * flat)
		draw_texture_rect(picture, Rect2(at + Vector2(-extent.x * 0.5, 34 - extent.y), extent), false, Color(1.0, 0.8, 0.88))
	_draw_bear(at + Vector2(130 + 160 * elapsed * float(not reduced_motion), 10), "move")
	scatter(at, elapsed, Color("#cf9aac"), 30, 260.0, 0.8)


## Bottom left: how big the ball is next to the next thing it wants.
func _draw_size() -> void:
	var fit_now := float(state.fit)
	var next := ""
	var need := 999.0
	for row in [["mug", 14.0], ["helmet", 20.0], ["boot", 22.0], ["wrench", 26.0], ["extinguisher", 34.0], ["crate", 48.0], ["drum", 56.0], ["vending", 74.0], ["forklift", 92.0]]:
		if float(row[1]) >= fit_now and float(row[1]) < need:
			need = row[1]
			next = row[0]
	if next == "": return
	var at := Vector2(1190, 470)
	steel_plate(Rect2(at - Vector2(54, 62), Vector2(108, 128)), Color("#10161b"))
	fit(ART[next], at + Vector2(0, -10), 74.0, Color(0.7, 0.74, 0.8))
	meter(Rect2(at + Vector2(-42, 44), Vector2(84, 10)), fit_now / need, MINT)
