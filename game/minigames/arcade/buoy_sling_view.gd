extends "res://game/minigames/harbor/harbor_view.gd"
## The canal from straight above. The world turns past a boat that stays low on
## the screen; the lantern boat ahead is either in the picture or an arrow.

const Driver = preload("res://game/minigames/arcade/buoy_sling_driver.gd")
const ZOOM := 0.82
const KERB := 20.0
const EYE := Vector2(640, 470)

var _look := Vector2.ZERO
var _seen := -1.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 212)


func _at(world: Vector2) -> Vector2:
	return EYE + (world - _look) * ZOOM


## The camera leads a little towards the next corner, so there is time to see it.
func _aim_camera() -> void:
	var points: PackedVector2Array = state.points
	var leg := int(state.leg)
	var boat: Vector2 = state.boat
	var wish := boat + boat.direction_to(points[leg + 1]) * minf(150.0, boat.distance_to(points[leg + 1])) + points[leg + 1].direction_to(points[leg + 2]) * 70.0
	if _seen < 0.0 or now < _seen or now - _seen > 0.5: _look = wish
	else: _look = _look.lerp(wish, 1.0 - exp(-(now - _seen) * 6.0))
	_seen = now


func _draw_backdrop() -> void:
	_aim_camera()
	pave("quay_top", Rect2(0, 0, 1280, 720), _look * ZOOM - EYE, Vector2(520, 520), Color("#c4ced0"))


func _draw_scene() -> void:
	_canal()
	var posts: Array = state.posts
	var leg := int(state.leg)
	for index in range(maxi(0, leg - 1), mini(posts.size(), leg + 4)): _post(posts[index], index == leg)
	_wake()
	_lamp_boat()
	_boat()
	_gap()
	rain(Rect2(0, 122, 1280, 560), 0.12)
	vignette(0.5)


func _canal() -> void:
	var points: PackedVector2Array = state.points
	var half := float(state.half)
	var from := maxi(0, int(state.leg) - 2)
	var till := mini(points.size() - 1, int(state.leg) + 5)
	# A dark lip, a worn stone kerb, then the same painted sea as the open harbor.
	var held := _look * ZOOM - EYE
	for layer in 3:
		var grow: float = [34.0, 14.0, 0.0][layer]
		for index in range(from, till):
			var a := _at(points[index])
			var b := _at(points[index + 1])
			var reach := (half + grow) * ZOOM
			var box := Rect2(a, Vector2.ZERO).expand(b).grow(reach)
			var seen := box.intersection(Rect2(0, 100, 1280, 620))
			if not seen.has_area(): continue
			match layer:
				0: pave("quay_top", seen, held, Vector2(520, 520), Color("#20282c"))
				1: _kerb(Rect2(a, Vector2.ZERO).expand(b).grow(half * ZOOM))
				2: pave("sea_top", seen, held + (Vector2.ZERO if reduced_motion else Vector2(now * 5.0, 0)), Vector2(1280, 720), Color("#b4ccd4"))


## Worn capstones along the four sides of one stretch; the next stretch's water
## covers the side it opens into.
func _kerb(box: Rect2) -> void:
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var out := (to - from).normalized().orthogonal() * KERB * 0.5
		# Whole stones only, and none that lie off the screen.
		var far := from.direction_to(to)
		var start := maxf(0.0, floorf((-60.0 - from.dot(far)) / 200.0) * 200.0)
		var stop := minf(from.distance_to(to), 1400.0 + 60.0 - from.dot(far))
		if far.x + far.y < 0.0:
			start = 0.0
			stop = from.distance_to(to)
		if stop > start: Stage.strip(self, "kerb", from + out + far * start, from + out + far * stop, KERB, start)


func _post(post: Dictionary, next: bool) -> void:
	var at := _at(post.at)
	var near: bool = next and (state.boat as Vector2).distance_to(post.at) < float(state.reach)
	if next:
		glow(at, Vector2.ONE * (90.0 if near else 60.0), WARM, 0.9 if near else 0.45)
		if near and not bool(state.roped): draw_arc(at, 34.0 + 14.0 * pulse(4.0), 0, TAU, 30, WARM, 5.0) # flat: mark
	ground_shadow(at + Vector2(6, 9), Vector2(24, 22), 0.5)
	lay("bollard_top", at, 52.0)
	# Which way round: three chips of paint on the water.
	if next:
		for index in 3:
			var aim := (state.aim as Vector2).rotated(float(post.turn) * (index * 0.5))
			var spot := at - aim.rotated(float(post.turn) * PI / 2.0) * Driver.ARM * ZOOM
			draw_line(spot - aim * 10.0, spot + aim * 10.0, Color(WARM, 0.5), 5.0) # flat: mark


func _wake() -> void:
	var wake: PackedVector2Array = state.wake
	for index in range(0, wake.size(), 2):
		var part := float(index) / 40.0
		draw_circle(_at(wake[index]), 5.0 + 18.0 * part, Color(FOAM, 0.22 * (1.0 - part))) # flat: particle


func _lamp_boat() -> void:
	var at := _at(state.lamp)
	var caught := fade(float(state.caught_at), 1.0)
	if caught > 0.0:
		var burst := _at(state.boat)
		for index in 22:
			var aim := Vector2.from_angle(index * TAU / 22.0) * (40.0 + 380.0 * (1.0 - caught))
			glow(burst + aim, Vector2(40, 40), WARM, caught)
			Stage.lay(self, "lantern", burst + aim, 30.0, 0.0, false, Color(1, 1, 1, caught))
	if not Rect2(-80, 130, 1440, 560).has_point(at): return
	glow(at, Vector2(170, 170), WARM, 0.9)
	var bob := 0.0 if reduced_motion else sin(now * 3.0) * 0.12
	lay("lampboat_top", at, 104.0, bob)


func _boat() -> void:
	var at := _at(state.boat)
	var turn := (state.aim as Vector2).angle()
	var fall := fallen()
	if fall >= 0.0:
		# The boat stops. What was in it does not.
		lay("speedboat_top", at + jitter(7.0 * (1.0 - fall)), 58.0, turn + 0.4)
		spray(at, fall * float(state.down_for), 120.0, 18)
		var part := clampf(fall / 0.7, 0.0, 1.0)
		var hop := at + (state.aim as Vector2) * 190.0 * part
		var picture := player_art.pose(&"up", true, "shocked")
		if picture != null:
			var tall := 90.0 + 110.0 * sin(part * PI)
			var extent := picture.get_size() * tall / picture.get_height()
			draw_set_transform(hop, 0.0 if reduced_motion else part * TAU * 2.0, Vector2.ONE if part < 1.0 else Vector2(1.5, 0.5))
			draw_texture_rect(picture, Rect2(extent * -0.5, extent), false)
			draw_set_transform(Vector2.ZERO)
		return
	if bool(state.roped):
		var post := _at((state.posts as Array)[int(state.leg)].at)
		Stage.strip(self, "rope", at, post, 9.0, 0.0, Color(1.4, 1.2, 0.8))
	ground_shadow(at + Vector2(7, 11), Vector2(40, 24), 0.45)
	beam(at + (state.aim as Vector2) * 30.0, at + (state.aim as Vector2) * 210.0, 60.0, Color("#ffe3ad"), 0.35)
	lay("speedboat_top", at, 58.0, turn + (0.22 * float((state.posts as Array)[int(state.leg)].turn) if bool(state.roped) else 0.0))
	var clean := fade(float(state.clean_at), 0.5)
	if clean > 0.0: draw_arc(at, 30.0 + 90.0 * (1.0 - clean), 0, TAU, 32, Color(MINT, clean), 6.0) # flat: particle


## How far ahead the lanterns are, as lanterns.
func _gap() -> void:
	var part := clampf(1.0 - float(state.gap) / float(state.full_gap), 0.0, 1.0)
	for index in 8:
		var at := Vector2(1236, 620 - index * 52.0)
		var on := part * 8.0 > index
		if on: glow(at, Vector2(42, 42), WARM, 0.7)
		Stage.lay(self, "lantern", at, 40.0, 0.0, false, Color.WHITE if on else Color("#4a4a4c"))
