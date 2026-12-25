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
	draw_arc(Driver.CENTRE, Driver.PLATE + 6, 0, TAU, 72, Color("#ff7a3a", 0.4), 3.0) # flat: glow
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
			if under == 0: draw_line(trail[index - 1].at, trail[index].at, INK, 19.0 - 7.0 * old) # flat: mark
			else:
				draw_circle(trail[index].at, 6.5 - 3.5 * old, tone.darkened(0.12)) # flat: mark
				Stage.strip(self, "noodles", trail[index - 1].at, trail[index].at, 15.0 - 7.0 * old, index * 8.0, Color(tone.r / BATTER.r, tone.g / BATTER.g, tone.b / BATTER.b))
	# The start of the ring: come back here before it burns away.
	var tail: Vector2 = trail[0].at
	if trail.size() > 20: draw_arc(tail, 16.0 + 5.0 * pulse(3.0), 0, TAU, 24, Color(GOLD, 0.9), 3.0) # flat: mark
	if not reduced_motion:
		for puff in 3:
			var part := fposmod(now * 1.3 + puff / 3.0, 1.0)
			draw_circle(tail + Vector2(4 * sin(part * 7.0), -34 * part), 6.0 + 9.0 * part, Color(0.75, 0.7, 0.7, 0.35 * (1.0 - part))) # flat: particle


func _draw_good(item: Dictionary) -> void:
	var fresh := pop_in(age(float(item.born)))
	var turn := (Vector2(item.at).x + Vector2(item.at).y) * 0.012
	draw_circle(Vector2(item.at) + Vector2(5, 8), 20, Color(0, 0, 0, 0.45)) # flat: shadow
	draw_circle(item.at, 25, Color(0.72, 0.86, 1.0, 0.13)) # flat: glow
	lay("goods_%d" % int(item.kind), item.at, 48.0 * fresh, turn)


func _draw_roach(at: Vector2, heading: float, wide: float) -> void:
	draw_circle(at + Vector2(4, 7), wide * 0.36, Color(0, 0, 0, 0.45)) # flat: shadow
	draw_arc(at, wide * 0.62, 0, TAU, 24, Color(RED, 0.4 + 0.4 * pulse(2.0)), 3.0) # flat: mark
	lay("goods_7", at + jitter(1.4, 70.0), wide, heading + PI * 0.5)


func _draw_ladle() -> void:
	var at: Vector2 = state.ladle
	var tip := at + Vector2(118, 76)
	ground_shadow(at + Vector2(12, 16), Vector2(30, 16), 0.45)
	_draw_spoon(at, tip, Color(0.86, 0.92, 1.0))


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
	# Cut out of the painted pancake, whatever shape he drew.
	var baked := Stage.piece("pancake")
	if baked != null:
		var reach := 1.0
		for point in skin: reach = maxf(reach, point.distance_to(middle + lift))
		var uvs := PackedVector2Array()
		for point in skin: uvs.append((baked.region.get_center() + (point - middle - lift) / reach * baked.region.size * 0.46) / baked.atlas.get_size())
		draw_polygon(skin, PackedColorArray([Color.WHITE]), uvs, baked.atlas) # flat: mark
	var hem := skin.duplicate()
	hem.append(skin[0])
	draw_polyline(hem, Color("#6b3d1c"), 5.0) # flat: mark
	for index in state.wrap_goods.size():
		var spot := middle + lift + Vector2.from_angle(TAU * index / state.wrap_goods.size()) * 22.0 * float(state.wrap_goods.size() > 1)
		lay("goods_%d" % int(state.wrap_goods[index]), spot, 34.0, 0.0, Color(1, 1, 1, 0.75 * (1.0 - gone)))
	readout(middle + lift * 0.4 + Vector2(0, -52), "+%d" % Driver.WRAP[mini(int(state.wrap_count), Driver.WRAP.size() - 1)], 28 + 6 * mini(5, int(state.wrap_count)), GOLD, pop_in(gone))


## What a wrap of one, two, three… is worth.
func _draw_prices() -> void:
	for count in range(1, 6):
		var at := Vector2(1130, 216 + (count - 1) * 50)
		var hot := age(state.wrap_at) < 1.0 and mini(int(state.wrap_count), 5) == count
		for dot in count: lay("goods_%d" % ((dot + count) % 7), at + Vector2(-dot * 21, 0), 26.0)
		readout(at + Vector2(58, 0), str(Driver.WRAP[count]), 32 if hot else 24, GOLD if hot else CREAM)


## Six legs, one pancake, no goodbye.
func _draw_walking_pancake(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.5 * minf(1.0, gone * 6.0))) # flat: shadow
	var way := smoothstep(0.25, 1.0, gone)
	var at := Vector2(state.walk_from).lerp(Vector2(1420, 520), way) + Vector2(0, -absf(sin(gone * 34.0)) * 16.0)
	for leg in 6:
		var x := (leg - 2.5) * 34.0
		var kick := 15.0 * sin(gone * 60.0 + leg * 2.0) if not reduced_motion else 0.0
		Stage.trail(self, "cable", PackedVector2Array([at + Vector2(x, 30), at + Vector2(x + kick * 0.5 + 8, 62), at + Vector2(x + kick, 92)]), 11.0, 0.0, Color(1.3, 0.8, 0.6))
	Stage.fill(self, "pancake", Rect2(at + Vector2(-122, -50), Vector2(244, 130)), Color("#6b4a30"))
	Stage.fill(self, "pancake", Rect2(at + Vector2(-122, -66), Vector2(244, 130)))
	for side: float in [-1.0, 1.0]: Stage.trail(self, "cable", PackedVector2Array([at + Vector2(98, -24 + 8 * side), at + Vector2(140, -58 + 18 * side), at + Vector2(182 + 6 * sin(gone * 40.0), -70 + 34 * side)]), 7.0, 0.0, Color(1.3, 0.8, 0.6))
	traveller(&"nose", Vector2(200, 660), 250.0, "shocked")
	label(Vector2(640, 190), "這張不能賣，牠自己要去別的地方。", 30, CREAM, pop_in(gone))
