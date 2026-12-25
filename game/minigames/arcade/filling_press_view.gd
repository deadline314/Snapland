extends "res://game/minigames/candy/plant_view.gd"
## Floor seen from above, and the thing that comes down on it.

const HEIGHT := 560.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 236)


func _draw_backdrop() -> void:
	room("press_bg", Color(0.8, 0.8, 0.88))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	for press: Dictionary in state.presses: _draw_shadow(press)
	for done: Dictionary in state.sealed: _draw_sealed(done)
	for biscuit: Dictionary in state.biscuits: _draw_biscuit(biscuit)
	for robot: Dictionary in state.robots:
		ground_shadow(robot.at + Vector2(3, 10), Vector2(32, 18), 0.5)
		fit("mouse_a" if fposmod(now, 0.3) < 0.15 or reduced_motion else "mouse_b", Vector2(robot.at) - Vector2(0, 14), 84.0)
	if bool(state.cut): _draw_flat()
	else: _draw_worker()
	for press: Dictionary in state.presses: _draw_count(press)
	for press: Dictionary in state.presses: _draw_press(press)
	vignette(0.45)


## Where it will land, and how sure it is about that.
## Flat: mark
func _draw_shadow(press: Dictionary) -> void:
	var half: Vector2 = state.half
	var at: Vector2 = press.at
	var since := age(press.since)
	var act := str(press.act)
	if act == "up": return
	var strength := 0.3
	var tone := BONE
	if act == "follow": strength = 0.2 + 0.25 * clampf(since / float(state.follow_seconds), 0.0, 1.0)
	elif act == "lock":
		strength = 0.72
		tone = RED if fposmod(since, 0.14) < 0.08 or reduced_motion else WARM
	for layer in 4: draw_rect(Rect2(at - half, half * 2.0).grow(4.0 - 8.0 * layer), Color(0, 0, 0, 1.0 - pow(1.0 - strength, 0.25)))
	var corner := 34.0
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			var tip := at + half * Vector2(x, y)
			draw_line(tip, tip - Vector2(corner * x, 0), tone, 7.0)
			draw_line(tip, tip - Vector2(0, corner * y), tone, 7.0)
	if act == "lock":
		var shut := clampf(since / float(state.lock_seconds), 0.0, 1.0)
		draw_rect(Rect2(at - half * (1.0 - shut), half * 2.0 * (1.0 - shut)), Color(tone, 0.8), false, 4.0)


## What would be under it if it came down now, written over the biscuits.
func _draw_count(press: Dictionary) -> void:
	if str(press.act) == "up": return
	var half: Vector2 = state.half
	var at: Vector2 = press.at
	var here := 0
	for biscuit: Dictionary in state.biscuits:
		var way := (Vector2(biscuit.at) - at).abs()
		here += int(way.x < half.x and way.y < half.y)
	if here > 0: readout(at + Vector2(0, half.y + 20), "%d 片" % here, 24, GOLD if here >= 4 else BONE)


func _draw_biscuit(biscuit: Dictionary) -> void:
	var at: Vector2 = biscuit.at
	var fell := age(biscuit.fall_at)
	var up := 0.0 if reduced_motion else 300.0 * pow(1.0 - clampf(fell / 0.35, 0.0, 1.0), 2.0)
	ground_shadow(at + Vector2(2, 9), Vector2(24, 13), 0.5)
	fit(["biscuit", "cream", "sandwich"][biscuit.kind], at - Vector2(0, up), 54.0)


func _draw_sealed(done: Dictionary) -> void:
	var elapsed := age(done.at_time)
	var at: Vector2 = done.at
	ring(at, elapsed, 150.0 + 16.0 * int(done.count), GOLD if int(done.count) >= 4 else BONE, 0.45, 12.0)
	scatter(at, elapsed, Color("#c98a4b"), 16 + 5 * int(done.count), 220.0, 0.6)
	splash(at, elapsed, SYRUP, 6 + int(done.count) * 2, 260.0)
	# Everything under it leaves as one very thick biscuit.
	var share := 1.0 if reduced_motion else clampf(elapsed / 0.9, 0.0, 1.0)
	var spot := at.lerp(Vector2(1230, 120), share * share) - Vector2(0, 110 * sin(share * PI))
	for layer in mini(7, int(done.count)): fit("sandwich", spot - Vector2(0, layer * 17), 88.0 * (1.0 - 0.4 * share))


func _draw_worker() -> void:
	var feet := Vector2(state.at) + Vector2(0, 20)
	ground_shadow(feet + Vector2(0, -2), Vector2(26, 10), 0.5)
	var scared: bool = state.presses.any(func(press: Dictionary) -> bool:
		var way := (Vector2(state.at) - Vector2(press.at)).abs()
		return press.act == "lock" and way.x < state.half.x and way.y < state.half.y)
	walker(str(state.facing), int(float(state.walked) / 15.0) % 8 if bool(state.moving) else -1, feet, 96.0, Color.WHITE, false, scared)
	if scared: label(feet + Vector2(0, -122), "!", 36, RED)


## The head itself: a plate with a ram behind it, seen when it is low.
func _draw_press(press: Dictionary) -> void:
	var half: Vector2 = state.half
	var since := age(press.since)
	var lift := 1.0
	match str(press.act):
		"lock": lift = 1.0 - 0.12 * clampf(since / float(state.lock_seconds), 0.0, 1.0)
		"down": lift = 0.0
		"up": lift = smoothstep(0.0, 0.4, since)
	if lift >= 0.99: return
	if reduced_motion and str(press.act) == "lock": return
	var at := Vector2(press.at) - Vector2(0, HEIGHT * lift)
	var tint := Color(1, 1, 1, 1)
	if str(press.act) == "down" and bool(state.cut): tint = Color(1, 1, 1, 0.92)
	tiled("piston", Rect2(at.x - 38, at.y - half.y - 700, 76, 712), Color(0.95, 0.95, 1.05), 0.0, true)
	shade(Rect2(at - half + Vector2(0, 18), half * 2.0), 0.55)
	var head := piece("press_head")
	if head != null: draw_texture_rect(head, Rect2(at - half - Vector2(4, 8), half * 2.0 + Vector2(8, 14)), false, Color(1.5, 1.5, 1.6, tint.a))
	tag(at + Vector2(0, -6), "40 噸", BONE)
	if str(press.act) == "down":
		dust_puffs(Vector2(press.at) + Vector2(0, half.y), since, 170.0)


## As thin as the filling: peels up at one corner, then pops back.
func _draw_flat() -> void:
	var elapsed := age(state.cut_at)
	var at: Vector2 = state.cut_spot
	var peel := 1.0 if reduced_motion else smoothstep(1.25, 1.5, elapsed)
	prop("blot", at + Vector2(0, 10), Vector2(1.15, 0.9))
	var picture := player_art.travel("front", -1, false, true)
	if picture == null: return
	# The filling lies across: his head sticks out on one side, his boots on the other.
	var tall := lerpf(250.0, 96.0, peel)
	var wide := lerpf(62.0, 78.0, peel)
	var flap := 0.0 if reduced_motion or peel > 0.0 else sin(elapsed * 14.0) * 0.08
	fit("biscuit_big", at + Vector2(0, 24), 150.0 * (1.0 - peel), Color(0.9, 0.85, 0.85))
	draw_set_transform(at + Vector2(-18.0 * (1.0 - peel), lerpf(2.0, -22.0, peel)), flap - PI * 0.5 * (1.0 - peel))
	draw_texture_rect(picture, Rect2(-wide * 0.5, -tall * 0.5, wide, tall), false, Color(1.0, 0.84, 0.9))
	draw_set_transform(Vector2.ZERO)
	if peel < 0.5: fit("biscuit_big", at + Vector2(4, -30 - 26 * peel), 122.0)
