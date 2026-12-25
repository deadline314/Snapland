extends "res://game/minigames/candy/plant_view.gd"
## The old sorting tower: bolts, tins of product, pressure cans, one wet jelly.

const CHUTE := Vector2(640, 198)
const LEFT_WALL := 236.0
const RIGHT_WALL := 1044.0
const SYRUP_Y := 640.0
const TRAIL := 9

var _trail: PackedVector2Array = []
var _trail_shot := -99.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 250)


func _draw_backdrop() -> void:
	room("peg_bg", Color(0.8, 0.8, 0.88))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	for side in [LEFT_WALL - 20.0, RIGHT_WALL]:
		tiled("guide_rail", Rect2(side - (14.0 if side < 640.0 else 0.0), 122, 34, 600), Color(1.4, 1.4, 1.5), 0.0, true)
	_draw_boom()
	for peg: Dictionary in state.pegs: _draw_peg(peg)
	if not bool(state.flying) and not bool(state.cut): _draw_path()
	_draw_operator()
	_draw_ball()
	syrup(SYRUP_Y, LEFT_WALL, RIGHT_WALL)
	_draw_catcher()
	if int(state.chain) >= 5 and bool(state.flying):
		var times := 1 + int(int(state.chain) / 5.0)
		readout(Vector2(1156, 330), "×%d" % times, 62, GOLD, 1.0 + 0.2 * fade(state.word_at, 0.2), 1.0, true, _digits)
		readout(Vector2(1156, 374), "滯空", 20, BONE)
	if bool(state.cut): _draw_splat()
	vignette(0.4)


func _draw_peg(peg: Dictionary) -> void:
	var at: Vector2 = peg.at
	var struck := age(peg.hit_at)
	var hit := float(peg.hit_at) > 0.0
	var enter := 1.0 if reduced_motion else smoothstep(0.0, 0.35, age(state.rack_at) - at.y * 0.0006)
	if hit:
		ring(at, struck, 54.0, GOLD if peg.kind == "can" else COLD, 0.35)
		at += Vector2(0, 700.0 * struck * struck)
		if reduced_motion: return
	var turn := struck * 9.0 if hit else 0.0
	match str(peg.kind):
		"can":
			glow(at, Vector2(44, 44) * enter, WARM, 0.5)
			fit("tin", at, 42.0 * enter, Color(1.6, 1.5, 1.4), turn)
		"bomb":
			glow(at, Vector2(56, 56), RED, 0.35 + 0.35 * pulse(1.6))
			fit("canister", at, 58.0 * enter, Color(1.7, 1.5, 1.5), turn)
		_:
			if not hit: round_shade(at + Vector2(3, 5), 16.0 * enter, 0.45)
			fit("peg_bolt", at, 36.0 * enter, Color(1.25, 1.25, 1.35), turn)


## The first stretch of the flight, in dots.
func _draw_path() -> void:
	var way := Vector2.from_angle(PI * 0.5 - float(state.aim))
	var at := CHUTE + way * 46.0
	var speed := way * 470.0
	for index in 26:
		speed.y += 640.0 * 0.028
		at += speed * 0.028
		if at.x < LEFT_WALL + 19 or at.x > RIGHT_WALL - 19: speed.x *= -0.86
		if index % 2 == 0: mark_dot(at, 5.0 - index * 0.13, Color(SYRUP.lightened(0.4), 0.9 - index * 0.03))


func _draw_operator() -> void:
	var way := Vector2.from_angle(PI * 0.5 - float(state.aim))
	var kick := 14.0 * fade(state.shot_at, 0.16)
	tiled("crane_rail", Rect2(LEFT_WALL, 112, RIGHT_WALL - LEFT_WALL, 40), Color(1.3, 1.3, 1.4))
	# The chute turns; the worker leans with it.
	var mount := CHUTE - Vector2(0, 26)
	prop("cannon", mount + way * (26.0 - kick), Vector2.ONE, Color(1.55, 1.55, 1.6), way.angle() - PI * 0.5)
	fit("swivel", mount, 52.0, Color(1.55, 1.55, 1.6))


func _draw_ball() -> void:
	if not bool(state.flying):
		_trail.clear()
		return
	var at: Vector2 = state.ball
	if _trail_shot != float(state.shot_at):
		_trail_shot = state.shot_at
		_trail.clear()
	if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(at) > 9.0: _trail.append(at)
	if _trail.size() > TRAIL: _trail = _trail.slice(_trail.size() - TRAIL)
	if not reduced_motion:
		for index in _trail.size(): glow(_trail[index], Vector2.ONE * (12.0 + index * 3.0), SYRUP, 0.1 + 0.08 * index)
	glow(at, Vector2(70, 70), SYRUP, 0.6)
	var push := clampf(Vector2(state.speed).length() / 900.0, 0.0, 0.35)
	prop("jelly_ball", at, Vector2(1.0 + push, 1.0 - push * 0.7) * 0.92, Color.WHITE, Vector2(state.speed).angle())
	if int(state.jumps) > 0: mark_ring(at, 27, Color(BONE, 0.7), 2.5)
	ring(at, age(state.jumped_at), 70.0, SYRUP.lightened(0.5), 0.3)


func _draw_catcher() -> void:
	var at := Vector2(state.catcher, SYRUP_Y - 18)
	var got := fade(state.caught_at, 0.5)
	glow(at, Vector2(130, 50), WARM, 0.35 + 0.6 * got)
	fit("catcher", at + Vector2(0, 6), 172.0, Color(1.5, 1.5, 1.55).lerp(Color(2.4, 2.3, 2.0), got))
	if got > 0.0: prop("jelly_ball", at + Vector2(0, -34 - 60 * sin(got * PI) * float(not reduced_motion)), Vector2(0.92, 0.92))


func _draw_boom() -> void:
	var elapsed := age(state.boom_at)
	if elapsed < 0.0 or elapsed > 0.5: return
	glow(state.boom, Vector2(210, 210), Color("#ffd08a"), 1.0 - elapsed / 0.5)
	ring(state.boom, elapsed, 140.0, WARM, 0.5, 14.0)
	scatter(state.boom, elapsed, RED.lightened(0.2), 20, 230.0, 0.5)


## A wasted jelly comes back up and finds a face.
func _draw_splat() -> void:
	var elapsed := age(state.cut_at)
	var feet := Vector2(1150, 664)
	var fly := 1.0 if reduced_motion else clampf(elapsed / 0.4, 0.0, 1.0)
	var hit := elapsed >= 0.4 or reduced_motion
	ground_shadow(feet, Vector2(60, 12), 0.5)
	var lean := 0.0 if not hit or reduced_motion else sin((elapsed - 0.4) * 22.0) * 0.1 * maxf(0.0, 1.0 - elapsed)
	draw_set_transform(feet, lean)
	draw_set_transform(Vector2.ZERO)
	traveller(&"up" if hit else &"idle", feet, 210.0, "shocked")
	var face := feet + Vector2(0, -136)
	var from: Vector2 = state.cut_spot
	var at := from.lerp(face, fly) - Vector2(0, 240.0 * sin(fly * PI))
	var grow := Vector2(1.0, 1.0) if not hit else Vector2(1.75 + 0.2 * sin(elapsed * 26.0) * maxf(0.0, 1.2 - elapsed), 1.5)
	prop("jelly_ball", at, grow)
	if hit: splash(face, elapsed - 0.4, SYRUP, 14, 220.0)
