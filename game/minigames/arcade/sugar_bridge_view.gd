extends "res://game/minigames/candy/plant_view.gd"
## The boiling hall: hooks on a crane rail, a man on a sugar rope, and the syrup.

const DANGLE := "res://assets/minigames/jobs/rope_dangle.png"
const RAIL := 162.0
const HAND := 118.0

var _rope: PackedVector2Array = []


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 214)
	_rope.resize(9)


func _draw_backdrop() -> void:
	var picture := piece("hall_bg")
	var drift := float(state.camera) * 0.28
	if picture != null:
		# Every second copy is mirrored, so the hall never shows a seam.
		var first := floori(drift / 1280.0)
		for index in 2:
			var number := first + index
			var left := number * 1280.0 - drift
			draw_set_transform(Vector2(left + (1280.0 if posmod(number, 2) == 1 else 0.0), 0), 0.0, Vector2(-1 if posmod(number, 2) == 1 else 1, 1))
			draw_texture_rect(picture, Rect2(Vector2.ZERO, DESIGN), false, Color(1.2, 1.2, 1.26))
		draw_set_transform(Vector2.ZERO)
	# Nearer pillars, lit from the vats.
	var near := float(state.camera) * 0.62
	for index in 4:
		var number := floori(near / 460.0) + index
		var x := number * 460.0 - near
		var wide := 46.0 + 18.0 * (posmod(number * 7, 3))
		tiled("guide_rail", Rect2(x, 120, wide, 600), Color(0.3, 0.32, 0.42), number * 83.0, true)


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	_draw_rail()
	for hopper: Dictionary in state.hoppers: _draw_hopper(hopper)
	for ball: Dictionary in state.balls:
		if not ball.taken: _draw_ball(ball.at - Vector2(state.camera, 0), 1.0)
	if bool(state.cut): _draw_lolly()
	else: _draw_swinger()
	syrup(state.syrup)
	if bool(state.cut): splash(Vector2(state.cut_spot.x - float(state.camera), state.syrup), age(state.cut_at), SYRUP.lightened(0.15), 30, 620.0)
	vignette(0.45)
	var paid := age(state.bank_at)
	if paid >= 0.0 and paid < 0.6: glow(Vector2(640, 380), Vector2(720, 420), WARM, 0.22 * (1.0 - paid / 0.6))


func _draw_rail() -> void:
	tiled("crane_rail", Rect2(0, RAIL - 22, 1280, 42), Color(1.25, 1.25, 1.35), float(state.camera))
	for index: int in state.hooks.size():
		var hook: Dictionary = state.hooks[index]
		var at: Vector2 = hook.at - Vector2(state.camera, 0)
		if at.x < -60.0 or at.x > 1340.0: continue
		var rusty := bool(hook.rust)
		var gone := float(hook.broke_at) > 0.0
		var droop := 900.0 * pow(maxf(0.0, age(hook.broke_at)), 2.0) if gone else 0.0
		var held: bool = index == int(state.tied) and not gone
		if held and rusty: at += jitter(2.0 + 3.0 * clampf(age(state.tied_at) / float(state.rust_seconds), 0.0, 1.0), 61.0)
		cord(PackedVector2Array([Vector2(at.x, RAIL + 12), at + Vector2(0, -34)]), 14.0, "chain", Color(1.3, 0.95, 0.8) if rusty else Color(1.5, 1.5, 1.6))
		at.y += droop
		prop("hook_rust" if rusty else "hook", at + Vector2(0, -8), Vector2.ONE, Color(1.6, 1.35, 1.25) if rusty else Color(1.6, 1.6, 1.7))
		if index == int(state.aim) and not gone:
			glow(at, Vector2(60, 60), SYRUP, 0.45)
			mark_ring(at, 34.0 + 3.0 * pulse(2.0), SYRUP.lightened(0.35), 3.0)


func _draw_ball(at: Vector2, grow: float) -> void:
	if at.x < -40.0 or at.x > 1320.0: return
	glow(at, Vector2(54, 54) * grow, WARM, 0.55 + 0.15 * pulse(0.9, at.x * 0.01))
	prop("jelly_ball", at, Vector2.ONE * 0.72 * grow, Color(1.35, 1.12, 0.8))


func _draw_hopper(hopper: Dictionary) -> void:
	var at: Vector2 = hopper.at - Vector2(state.camera, 0)
	if at.x < -160.0 or at.x > 1440.0: return
	var tone := Color("#4a5a63") if bool(hopper.used) else WARM
	# A gate he flies through: chute above, catching funnel below.
	var steel := Color(1.05, 1.05, 1.15) if bool(hopper.used) else Color(1.5, 1.5, 1.55)
	tiled("piston", Rect2(at.x - 12, RAIL + 10, 24, at.y - 122 - RAIL - 10), Color(0.9, 0.9, 1.0), 0.0, true)
	fit("hood", at + Vector2(0, -122), 132.0, steel)
	tiled("guide_rail", Rect2(at.x - 19, at.y + 140, 38, 430), Color(0.8, 0.8, 0.9), 0.0, true)
	fit("funnel", at + Vector2(0, 126), 172.0, steel)
	glow(at + Vector2(0, 86), Vector2(120, 70), tone, 0.0 if bool(hopper.used) else 0.5)
	for index in 5:
		if bool(hopper.used): break
		var share := fposmod(index / 5.0 + (0.0 if reduced_motion else now * 0.8), 1.0)
		var y := at.y - 86 + 172 * share
		mark_arrow(Vector2(at.x, y), Vector2.DOWN, 14.0, 16.0, Color(tone, 0.55 * sin(share * PI)))
	tag(at + Vector2(0, -160), "過料", tone)


func _draw_swinger() -> void:
	var at: Vector2 = state.at - Vector2(state.camera, 0)
	var turn := clampf(float(state.speed.x) * 0.0009, -0.7, 0.7)
	if int(state.tied) >= 0:
		var hook: Vector2 = state.hooks[state.tied].at - Vector2(state.camera, 2)
		turn = (hook - at).angle() + PI * 0.5
		var throw := 1.0 if reduced_motion or bool(state.idle_hang) else clampf(age(state.tied_at) / 0.07, 0.0, 1.0)
		var hand := at + Vector2.from_angle(turn - PI * 0.5) * 26.0
		var sag := 10.0 * (1.0 - throw) + 3.0
		for index in 9:
			var share := index / 8.0
			_rope[index] = hand.lerp(hook, share * throw) + Vector2(0, sin(share * PI) * sag)
		cord(_rope, 14.0)
	# Speed lines, only when he is really moving.
	var pace_now := Vector2(state.speed).length()
	if pace_now > 420.0 and not reduced_motion:
		for index in 3:
			var from := at + Vector2(state.speed).normalized().orthogonal() * (index - 1) * 24.0
			streak(from - Vector2(state.speed) * 0.08, from - Vector2(state.speed) * 0.17, Color(0.8, 0.9, 1.0, 0.22))
	for index in int(state.armful):
		var back := Vector2(-22.0 - 13.0 * (index % 3), 6.0 + 15.0 * floorf(index / 3.0)).rotated(turn)
		_draw_ball(at + back, 0.62)
	glow(at + Vector2(0, 38).rotated(turn), Vector2(92, 104), COLD, 0.5)
	prop(DANGLE, at + Vector2(0, 38).rotated(turn), Vector2(0.72, 0.72), Color(1.8, 1.75, 1.8), turn)
	if int(state.armful) > 0: aside(tag.bind(at + Vector2(78, -34), "%d 顆" % int(state.armful), WARM))


## He comes out of the vat as a sweet on a stick.
func _draw_lolly() -> void:
	var elapsed := age(state.cut_at)
	var x := float(state.cut_spot.x) - float(state.camera)
	if elapsed < 0.4 and not reduced_motion: return
	var up := 1.0 if reduced_motion else smoothstep(0.4, 1.0, elapsed)
	var at := Vector2(x, float(state.syrup) + 90.0 - 250.0 * up)
	var sway := 0.0 if reduced_motion else 0.12 * sin(elapsed * 7.0) * (1.0 - up * 0.5)
	cord(PackedVector2Array([Vector2(at.x, RAIL + 12), at + Vector2(0, -74)]), 14.0, "chain", Color(1.5, 1.5, 1.6))
	prop("lolly", at + Vector2(0, 44), Vector2.ONE, Color(1.15, 1.15, 1.15))
	prop(DANGLE, at + Vector2(0, 8), Vector2(0.78, 0.78), Color(3.4, 1.5, 2.4), sway)
	prop("shine", at)
	for index in 4:
		var drop := fposmod(elapsed * 0.9 + index * 0.27, 1.0)
		speck(at + Vector2(-46 + index * 32, 81 + 120.0 * drop), Vector2(7, 14), Color(SYRUP, 1.0 - drop))
