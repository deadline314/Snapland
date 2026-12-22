extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 餅皮包貨: the plate from above. Fresh batter is pale, old batter
## browns and burns, so the line itself says how long a ring still has.

const Driver = preload("res://game/minigames/arcade/pancake_fold_driver.gd")
const BATTER := Color("#dcc184")
const BROWN := Color("#9a5a24")


func _set_the_stage() -> void:
	word_anchor = Vector2(1096, 560)


func _draw_backdrop() -> void:
	spread("griddle", Rect2(640 - 647 * 0.85, 396 - 351 * 0.85, 1280 * 0.85, 720 * 0.85))


func _draw_scene() -> void:
	glow(Driver.CENTRE, Vector2.ONE * 330, Color("#ff6a2c"), 0.12 + 0.04 * pulse(0.6))
	draw_arc(Driver.CENTRE, Driver.PLATE + 6, 0, TAU, 72, Color("#ff7a3a", 0.4), 3.0)
	_draw_batter()
	for item: Dictionary in state.goods: _draw_good(item)
	for roach: Dictionary in state.roaches: _draw_roach(roach.at, float(roach.drift.angle()), 52.0)
	_draw_ladle()
	_draw_wrap()
	_draw_prices()
	vignette(0.3)
	var gone := dazed()
	if gone >= 0.0: _draw_walking_pancake(gone)


func _draw_batter() -> void:
	var trail: Array = state.trail
	if trail.size() < 2: return
	for under in 2:
		for index in range(1, trail.size()):
			var old := clampf(age(float(trail[index].born)) / float(state.life), 0.0, 1.0)
			var tone := BATTER.lerp(BROWN, smoothstep(0.35, 0.85, old)).lerp(Color("#17110d"), smoothstep(0.85, 1.0, old))
			if under == 0: draw_line(trail[index - 1].at, trail[index].at, INK, 19.0 - 7.0 * old)
			else:
				draw_line(trail[index - 1].at, trail[index].at, tone, 13.0 - 7.0 * old)
				draw_circle(trail[index].at, 6.5 - 3.5 * old, tone)
	# The start of the ring: come back here before it burns away.
	var tail: Vector2 = trail[0].at
	if trail.size() > 20: draw_arc(tail, 16.0 + 5.0 * pulse(3.0), 0, TAU, 24, Color(GOLD, 0.9), 3.0)
	if not reduced_motion:
		for puff in 3:
			var part := fposmod(now * 1.3 + puff / 3.0, 1.0)
			draw_circle(tail + Vector2(4 * sin(part * 7.0), -34 * part), 6.0 + 9.0 * part, Color(0.75, 0.7, 0.7, 0.35 * (1.0 - part)))


func _draw_good(item: Dictionary) -> void:
	var fresh := pop_in(age(float(item.born)))
	var turn := (Vector2(item.at).x + Vector2(item.at).y) * 0.012
	draw_circle(Vector2(item.at) + Vector2(5, 8), 20, Color(0, 0, 0, 0.45))
	draw_circle(item.at, 25, Color(0.72, 0.86, 1.0, 0.13))
	lay("goods_%d" % int(item.kind), item.at, 48.0 * fresh, turn)


func _draw_roach(at: Vector2, heading: float, wide: float) -> void:
	draw_circle(at + Vector2(4, 7), wide * 0.36, Color(0, 0, 0, 0.45))
	draw_arc(at, wide * 0.62, 0, TAU, 24, Color(RED, 0.4 + 0.4 * pulse(2.0)), 3.0)
	lay("goods_7", at + jitter(1.4, 70.0), wide, heading + PI * 0.5)


func _draw_ladle() -> void:
	var at: Vector2 = state.ladle
	var tip := at + Vector2(118, 76)
	draw_line(at, tip, INK, 15.0)
	draw_line(at, tip, Color("#7e8a94"), 8.0)
	draw_circle(at, 21, INK)
	draw_circle(at, 17, Color("#6d7882"))
	draw_circle(at, 12, BATTER)


## The ring folds over the goods and flies off the plate.
func _draw_wrap() -> void:
	var gone := age(state.wrap_at) / Driver.FOLD
	if gone >= 1.0 or gone < 0.0: return
	var middle := Vector2.ZERO
	for point: Vector2 in state.wrap_shape: middle += point
	middle /= maxf(1.0, state.wrap_shape.size())
	var tight := lerpf(1.0, 0.42, smoothstep(0.0, 0.45, gone))
	var lift := Vector2(0, -420.0 * smoothstep(0.45, 1.0, gone))
	var skin := PackedVector2Array()
	for point: Vector2 in state.wrap_shape: skin.append(middle + (point - middle) * tight + lift)
	if skin.size() < 3 or Geometry2D.triangulate_polygon(skin).is_empty(): return
	draw_colored_polygon(skin, BATTER.lerp(Color("#d89a4a"), gone))
	draw_polyline(skin, Color("#8a5426"), 6.0)
	for index in state.wrap_goods.size():
		var spot := middle + lift + Vector2.from_angle(TAU * index / state.wrap_goods.size()) * 22.0 * float(state.wrap_goods.size() > 1)
		lay("goods_%d" % int(state.wrap_goods[index]), spot, 34.0, 0.0, Color(1, 1, 1, 0.75 * (1.0 - gone)))
	label(middle + lift * 0.4 + Vector2(0, -52), "+%d" % Driver.WRAP[mini(int(state.wrap_count), Driver.WRAP.size() - 1)], 28 + 6 * mini(5, int(state.wrap_count)), GOLD, pop_in(gone))


## What a wrap of one, two, three… is worth.
func _draw_prices() -> void:
	for count in range(1, 6):
		var at := Vector2(1130, 216 + (count - 1) * 50)
		var hot := age(state.wrap_at) < 1.0 and mini(int(state.wrap_count), 5) == count
		for dot in count: lay("goods_%d" % ((dot + count) % 7), at + Vector2(-dot * 21, 0), 26.0)
		label(at + Vector2(58, 0), str(Driver.WRAP[count]), 32 if hot else 24, GOLD if hot else CREAM)


## Six legs, one pancake, no goodbye.
func _draw_walking_pancake(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.5 * minf(1.0, gone * 6.0)))
	var way := smoothstep(0.25, 1.0, gone)
	var at := Vector2(state.walk_from).lerp(Vector2(1420, 520), way) + Vector2(0, -absf(sin(gone * 34.0)) * 16.0)
	for leg in 6:
		var x := (leg - 2.5) * 34.0
		var kick := 15.0 * sin(gone * 60.0 + leg * 2.0) if not reduced_motion else 0.0
		draw_polyline(PackedVector2Array([at + Vector2(x, 30), at + Vector2(x + kick * 0.5 + 8, 62), at + Vector2(x + kick, 92)]), Color("#2a1410"), 8.0)
	draw_set_transform(at, 0.05 * sin(gone * 30.0), Vector2(1.0, 0.52))
	draw_circle(Vector2(0, 14), 122, INK)
	draw_circle(Vector2.ZERO, 116, Color("#c98842"))
	draw_circle(Vector2(-10, -10), 98, Color("#eec67c"))
	for spot in 7: draw_circle(Vector2.from_angle(spot * 2.4) * (26.0 + spot * 9.0), 9.0 + spot % 3 * 4.0, Color("#b87434"))
	draw_set_transform(Vector2.ZERO)
	for side: float in [-1.0, 1.0]: draw_polyline(PackedVector2Array([at + Vector2(98, -24 + 8 * side), at + Vector2(140, -58 + 18 * side), at + Vector2(182 + 6 * sin(gone * 40.0), -70 + 34 * side)]), Color("#2a1410"), 5.0)
	traveller(&"nose", Vector2(200, 660), 250.0, "shocked")
	label(Vector2(640, 190), "這張不賣，牠有自己的行程。", 30, CREAM, pop_in(gone))
