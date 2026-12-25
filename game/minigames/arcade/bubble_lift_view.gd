extends "res://game/minigames/candy/plant_view.gd"
## Three shafts over an acid tank, one hook, and numbers on everything.

const LIFTS: Array[float] = [330.0, 640.0, 950.0]
const HOOK := Vector2(640, 196)
const FLOOR_Y := 500.0
const ACID := 648.0
const KINDS: Array[String] = ["barrel_1", "barrel_1", "barrel_2", "barrel_2", "barrel_3", "barrel_3", "barrel_4"]


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 290)


func _draw_backdrop() -> void:
	room("shaft_bg", Color(0.95, 0.95, 1.02))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	tiled("crane_rail", Rect2(150, 150, 980, 36), Color(1.35, 1.35, 1.45))
	for index in 3: _draw_lift(index)
	syrup(ACID)
	_draw_queue()
	_draw_cargo()
	if bool(state.cut): _draw_plunge()
	_draw_tips()
	vignette(0.42)


## Vertical place of a lift's floor.
func _floor_of(index: int) -> float:
	var lift: Dictionary = state.lifts[index]
	var elapsed := age(lift.since)
	match str(lift.act):
		"leave": return FLOOR_Y - 760.0 * pow(clampf(elapsed / float(state.leave_seconds), 0.0, 1.0), 2.0)
		"fall": return FLOOR_Y + 900.0 * pow(maxf(0.0, elapsed - 0.32), 2.0)
	var load := 0
	for item: int in lift.load: load += item
	return FLOOR_Y + load * 2.0


func _draw_lift(index: int) -> void:
	var lift: Dictionary = state.lifts[index]
	var x := LIFTS[index]
	var y := _floor_of(index)
	var full := str(lift.act) == "leave"
	shade(Rect2(x - 118, 176, 236, 488), 0.28)
	for side: float in [-134.0, 114.0]: tiled("guide_rail", Rect2(x + side, 180, 20, 474), Color(1.3, 1.3, 1.4), 0.0, true)
	if y > 900.0 and not full: return
	# The cable frays before it goes.
	var broken: bool = str(lift.act) == "fall"
	if not broken or age(lift.since) < 0.32:
		var shake := jitter(4.0 if broken else 0.0)
		cord(PackedVector2Array([Vector2(x, 184) + shake, Vector2(x, y - 186)]), 14.0, "chain", Color(1.5, 1.5, 1.6))
	if full: glow(Vector2(x, y - 90), Vector2(230, 240), GOLD, 0.7)
	var steel := Color(2.3, 1.9, 1.1) if full else (Color(2.0, 0.9, 0.85) if broken else Color(1.5, 1.5, 1.6))
	var cage := piece("lift_cage")
	if cage != null: draw_texture_rect(cage, Rect2(x - 114, y - 194, 228, 224), false, steel)
	_draw_load(lift.load, Vector2(x, y))
	if full or broken: return
	# How much still fits: the one number that matters.
	var room_left := int(state.left[index])
	var good: bool = room_left == int(state.weight)
	var bad: bool = room_left < int(state.weight)
	var plate_at := Vector2(x, y + 56)
	steel_plate(Rect2(plate_at - Vector2(66, 30), Vector2(132, 60)), Color("#10161b"), MINT if good else (Color("#7a3a36") if bad else Color("#3b4a53")))
	readout(plate_at + Vector2(0, -2), "差 %d" % room_left, 36, MINT if good else (RED if bad else BONE), 1.0 + 0.06 * pulse(2.0) * float(good), 1.0, false)
	readout(Vector2(x - 86, 204), ["←", "↑", "→"][index], 30, WARM)


func _draw_load(load: Array, floor_at: Vector2) -> void:
	var left := -80.0
	var base := 0.0
	var tallest := 0.0
	for item: int in load:
		var size_now := _span(item)
		if left + size_now > 104.0:
			left = -80.0
			base += tallest * 0.86
			tallest = 0.0
		tallest = maxf(tallest, size_now)
		_barrel(item, floor_at + Vector2(left + size_now * 0.5, -base - size_now * 0.5), false)
		left += size_now * 0.84


func _span(weight: int) -> float:
	return 88.0 if weight == 7 else 44.0 + weight * 7.0


func _barrel(weight: int, at: Vector2, tagged := true) -> void:
	var span := _span(weight)
	if weight == 7:
		# Seven kilos of bear, sitting very still.
		actor("presser", "idle", loop(0.8), at + Vector2(0, span * 0.5), 0.36, false, Color(1.7, 1.6, 1.6))
	else: fit(KINDS[weight], at, span, Color(2.6, 2.6, 2.7) if weight == 6 else Color(1.7, 1.7, 1.75))
	var plate_size := 17.0 if tagged else 13.0
	mark_dot(at + Vector2(0, 4), plate_size + 3, SOOT)
	mark_dot(at + Vector2(0, 4), plate_size, BONE)
	label(at + Vector2(0, 3), str(weight), 28 if tagged else 21, SOOT, 1.0, 1.0, false)


func _draw_queue() -> void:
	# A belt brings the next one; the one after that can be read already.
	tiled("crane_rail", Rect2(0, 108, 150, 36), Color(1.3, 1.3, 1.4), -60.0 * (0.0 if reduced_motion else now))
	fit("frame", Vector2(1196, 236), 138.0, Color(1.4, 1.4, 1.5))
	label(Vector2(1196, 194), "下一個", 19, BONE, 1.0, 1.0, false)
	_barrel(int(state.following), Vector2(1196, 246))


func _draw_cargo() -> void:
	if bool(state.cut): return
	var weight := int(state.weight)
	var target := int(state.target)
	var enter := 1.0 if reduced_motion else smoothstep(0.0, 0.22, age(state.given_at))
	var at := HOOK + Vector2(-420 * (1.0 - enter), 18)
	if target >= 0:
		var share := clampf(age(state.sent_at) / float(state.move), 0.0, 1.0)
		var goal := Vector2(LIFTS[target], _floor_of(target) - 60) if target < 3 else Vector2(640, 700)
		at = HOOK.lerp(goal, share) + Vector2(0, 18 - (60.0 * sin(share * PI) if target < 3 and target != 1 else 0.0))
	else:
		var hurry := float(state.patience)
		if hurry > 0.65: at += jitter(4.0 * hurry)
		cord(PackedVector2Array([Vector2(at.x, 120), at + Vector2(0, -60)]), 14.0, "chain", Color(1.5, 1.5, 1.6))
		prop("hook", at + Vector2(0, -46), Vector2.ONE, Color(1.6, 1.6, 1.7))
		glow(at, Vector2(110, 100), WARM, 0.45)
		mark_ring(at, _span(weight) * 0.5 + 16, MINT.lerp(RED, hurry), 6.0, 1.0 - hurry)
	_barrel(weight, at)
	if target == 3: splash(Vector2(640, ACID), age(state.sent_at) - 0.2, SYRUP, 12, 300.0)


## Flat: meter
func _draw_tips() -> void:
	for index in 3:
		var at := Vector2(74, 470 + index * 46)
		draw_circle(at, 17, SOOT)
		draw_circle(at, 13, SYRUP if index < int(state.tips) else LEAD)
	readout(Vector2(74, 430), "↓ 倒掉", 22, BONE)
	if int(state.streak) >= 2: readout(Vector2(1196, 420), "連 %d 台" % int(state.streak), 34, GOLD, 1.0 + 0.2 * fade(state.word_at, 0.2))


## The liftman was in it. He stays in the air for as long as he can.
func _draw_plunge() -> void:
	var elapsed := age(state.cut_at)
	var x := LIFTS[int(state.fell)]
	var drop := 0.0 if elapsed < 0.62 else 1000.0 * pow(elapsed - 0.62, 2.0)
	var feet := Vector2(x, FLOOR_Y - 4 + drop)
	if feet.y < 760.0:
		var run := 0.0 if reduced_motion or elapsed > 0.62 else sin(elapsed * 40.0) * 5.0
		traveller(&"up", feet + Vector2(run, 0), 150.0, "shocked")
	splash(Vector2(x, ACID), elapsed - 0.72, SYRUP, 30, 620.0)
	splash(Vector2(x, ACID), elapsed - 1.02, SYRUP.lightened(0.2), 18, 420.0)
	if elapsed > 1.25 or reduced_motion:
		# His hat comes up first, then the hand, asking for the manager.
		var up := 1.0 if reduced_motion else smoothstep(1.25, 1.5, elapsed)
		var bob := 0.0 if reduced_motion else 4.0 * sin(elapsed * 5.0)
		fit("helmet_syrup", Vector2(x - 76, ACID + 26 - 40 * up + bob), 84.0, Color(1.5, 1.45, 1.4), 0.12 + 0.02 * bob)
		fit("hand_syrup", Vector2(x + 8, ACID + 80 - 116 * up), 128.0, Color(1.5, 1.45, 1.5), 0.0 if reduced_motion else 0.16 * sin(elapsed * 9.0))
