extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 端三碗湯: a noodle shop from the side with everyone fighting in
## it. Spots on the floor say where a stool lands; the soup in the three bowls
## is the gauge.

const Driver = preload("res://game/minigames/arcade/soup_tray_driver.gd")
const FLOOR := 622.0
const TALL := 186.0
const THINGS := ["stool", "wok", "bowl"]


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 220)


func _draw_backdrop() -> void:
	scenery("noodle", Color(0.9, 0.9, 0.95))


func _draw_scene() -> void:
	_draw_crowd()
	_draw_ends()
	for thing: Dictionary in state.falling: _draw_mark(thing)
	if dazed() < 0.0: _draw_waiter()
	for thing: Dictionary in state.falling: _draw_falling(thing)
	for thing: Dictionary in state.landed: _draw_landed(thing)
	for flier: Dictionary in state.fliers: _draw_flier(flier)
	var broke := age(state.break_at)
	if broke < 0.9:
		splash(state.break_spot, broke, 1.2, Color("#d9a45c"), 22)
		lay("bowl_broken", Vector2(state.break_spot) + Vector2(30 * broke, 40 + 40 * minf(1.0, broke * 4.0)), 70.0, broke)
	vignette(0.35)
	var gone := dazed()
	word_anchor = Vector2(640, 220) if gone < 0.0 else Vector2(960, 330)
	if gone >= 0.0: _draw_hat(gone)


## The brawl itself, behind the waiter: nobody in it is looking at him.
func _draw_crowd() -> void:
	var clock := now if not reduced_motion else 0.0
	var shade := Color(0.55, 0.52, 0.66)
	stand("brawl_0", Vector2(500 + 26 * maxf(0.0, sin(clock * 3.1)), FLOOR - 34), 212.0, true, shade)
	stand("brawl_1", Vector2(760, FLOOR - 40), 250.0, false, shade, 0.12 * sin(clock * 3.7))
	lay("brawl_2", Vector2(330 + 40 * sin(clock * 0.8), FLOOR - 92 - 8 * absf(sin(clock * 5.0))), 170.0, clock * 1.4, shade)
	stand("brawl_0", Vector2(980 - 22 * maxf(0.0, sin(clock * 2.7 + 1.0)), FLOOR - 40), 200.0, false, shade)
	for cloud in 4:
		var part := fposmod(clock * 0.9 + cloud * 0.25, 1.0)
		draw_circle(Vector2(420 + cloud * 170, FLOOR - 130 - 40 * part), 20 + 30 * part, Color(0.8, 0.76, 0.8, 0.13 * (1.0 - part))) # flat: particle


func _draw_ends() -> void:
	var right := bool(state.goal_right)
	var x := 1196.0 if right else 84.0
	glow(Vector2(x, FLOOR - 110), Vector2(150, 200), GOLD, 0.4 + 0.12 * pulse(1.4))
	var way := 1.0 if right else -1.0
	var tip := Vector2(x + 12 * way * pulse(1.6), FLOOR - 236)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-26 * way, -26), tip + Vector2(24 * way, 0), tip + Vector2(-26 * way, 26)]), GOLD) # flat: mark
	stand("folk_1", Vector2(1214, FLOOR + 8), 206.0, false, Color(0.9, 0.88, 1.0))
	stand("folk_0", Vector2(66, FLOOR + 8), 176.0, false, Color(0.9, 0.88, 1.0))
	var served := age(state.serve_at)
	if served < 1.1:
		var at := Vector2(1214 if bool(state.serve_right) else 66, FLOOR - 236 - 34 * minf(1.0, served * 4.0))
		stand("bowl", at, 56.0)
		if int(state.paid) > 0: readout(at + Vector2(0, 26), "+%d" % int(state.paid), 28, GOLD)


func _draw_mark(thing: Dictionary) -> void:
	var part := clampf(age(float(thing.born)) / float(state.fall), 0.0, 1.0)
	var at := Vector2(thing.x, FLOOR + 14)
	draw_set_transform(at, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 30.0 + 26.0 * part, Color(0, 0, 0, 0.35 + 0.35 * part)) # flat: shadow
	draw_arc(Vector2.ZERO, 92.0 - 36.0 * part, 0, TAU, 40, RED, 8.0) # flat: mark
	draw_set_transform(Vector2.ZERO)


func _draw_falling(thing: Dictionary) -> void:
	var part := clampf(age(float(thing.born)) / float(state.fall), 0.0, 1.0)
	if part < 0.35: return
	var drop := (part - 0.35) / 0.65
	lay(THINGS[int(thing.kind)], Vector2(thing.x, lerpf(130, FLOOR - 60, drop * drop)), 88.0, now * 7.0 if not reduced_motion else 0.4)


func _draw_landed(thing: Dictionary) -> void:
	var gone := age(float(thing.at))
	var at := Vector2(float(thing.x) + 90 * gone * (1.0 if int(thing.x) % 2 == 0 else -1.0), FLOOR - 40 - 90 * sin(minf(1.0, gone / 0.8) * PI))
	lay(THINGS[int(thing.kind)], at, 88.0, gone * 6.0, Color(1, 1, 1, 1.0 - gone / 0.8))
	dust_puffs(Vector2(thing.x, FLOOR), gone, 70.0)


func _draw_flier(flier: Dictionary) -> void:
	var at := Vector2(flier.x, FLOOR - 142)
	var way := float(flier.way)
	if at.x < -40.0 or at.x > 1320.0:
		# Shout at the edge before he comes in.
		var edge := Vector2(44 if at.x < 0.0 else 1236, FLOOR - 142)
		label(edge, "啊", 44, RED, 1.0 + 0.2 * pulse(6.0))
		return
	for streak in 3: draw_line(at + Vector2(-way * (80 + streak * 14), (streak - 1) * 26), at + Vector2(-way * (170 + streak * 20), (streak - 1) * 26), Color(1, 1, 1, 0.3), 4.0) # flat: particle
	lay("brawl_3", at, 206.0, 0.0, Color.WHITE, Vector2(-way, 1.0))


func _draw_waiter() -> void:
	var feet := Vector2(state.at, FLOOR + 16)
	var low := bool(state.ducking)
	ground_shadow(feet, Vector2(44, 10), 0.6)
	var view := "right" if int(state.facing) > 0 else "left"
	var tall := TALL
	var hand := feet + Vector2(26 if view == "right" else -26, -tall * 0.7)
	if low:
		# Down on his haunches, the tray still level.
		draw_set_transform(feet, 0.0, Vector2(1.12, 0.62))
		var picture := player_art.travel(view, -1, true)
		if picture != null:
			var extent := picture.get_size() * tall / picture.get_height()
			draw_texture_rect(picture, Rect2(Vector2(-extent.x * 0.5, -extent.y), extent), false)
		draw_set_transform(Vector2.ZERO)
		hand = feet + Vector2(26 if view == "right" else -26, -tall * 0.44)
	else: walker(view, state.walked if absf(float(state.speed)) > 12.0 else -1.0, feet, tall, true)
	_draw_tray(hand, clampf(float(state.lean), -1.2, 1.2), state.bowls)
	var spilt := age(state.spill_at)
	if spilt < 0.5: splash(hand + Vector2(70.0 * signf(float(state.lean)), -20), spilt, 0.5, Color("#d9a45c"), 9)


## Three bowls cut open: the level tilts with the soup, the rim stays put.
func _draw_tray(at: Vector2, lean: float, bowls: Array) -> void:
	Stage.fill(self, "tray_side", Rect2(at + Vector2(-96, -8), Vector2(192, 24)))
	for index in 3:
		var full := float(bowls[index])
		var foot := at + Vector2((index - 1) * 58.0, -5)
		if full <= 0.0:
			Stage.fill(self, "bowl_soup", Rect2(foot + Vector2(-30, -14), Vector2(60, 16)), Color("#7d8894"))
			continue
		var shell := PackedVector2Array([foot + Vector2(-26, -34), foot + Vector2(26, -34), foot + Vector2(14, 0), foot + Vector2(-14, 0)])
		Props.fill_polygon(self, PackedVector2Array([foot + Vector2(-30, -37), foot + Vector2(30, -37), foot + Vector2(17, 3), foot + Vector2(-17, 3)]), Props.material_tile("metal", Color("#5d6872")))
		Props.fill_polygon(self, shell, Props.material_tile("metal", Color("#2b2f36")))
		var tilt := -lean / float(state.brim) * 13.0
		var level := lerpf(4.0, 33.0, full)
		var wide := lerpf(12.0, 24.0, full)
		var soup := PackedVector2Array([foot + Vector2(-wide, -clampf(level - tilt, 3, 42)), foot + Vector2(wide, -clampf(level + tilt, 3, 42)), foot + Vector2(11, -3), foot + Vector2(-11, -3)])
		draw_colored_polygon(soup, Color("#8f4a1a")) # flat: meter
		draw_line(soup[0], soup[1], Color("#e8a85a"), 4.0) # flat: meter
	if absf(lean) > float(state.brim) * 0.72: label(at + Vector2(0, -66), "快灑出來了", 24, RED, 1.0 + 0.1 * pulse(5.0))


## The bowl fits.
func _draw_hat(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0.02, 0.0, 0.0, 0.58 * minf(1.0, gone * 6.0))) # flat: shadow
	var feet := Vector2(640, 650)
	traveller(&"idle", feet, 400.0, "soaked")
	var land := minf(1.0, gone * 5.0)
	lay("bowl", feet + Vector2(0, lerpf(-640, -384, land)), 190.0, PI, Color.WHITE, squash(gone * 1.5 - 0.3))
	for noodle in 9:
		var x := (noodle - 4) * 21.0
		var long := 50.0 + 34.0 * absf(sin(noodle * 1.9))
		var sway := 6.0 * sin(now * 4.0 + noodle) if not reduced_motion else 0.0
		if land < 1.0: continue
		Stage.trail(self, "noodles", PackedVector2Array([feet + Vector2(x, -372), feet + Vector2(x * 1.1, -372 + long * 0.6), feet + Vector2(x * 1.1 + sway, -372 + long)]), 14.0, noodle * 31.0)
	label(Vector2(640, 178), "客人說湯頭很不錯。", 34, CREAM, pop_in(gone))
