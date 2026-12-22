extends "res://game/minigames/candy/plant_view.gd"
## One slab under the lamp, a dashed outline, and a hand that will not hold still.

const HAND := "res://assets/minigames/jobs/hand_pick.png"
const RABBIT := "res://assets/combat/portraits/usher.webp"
const SLAB := Vector2(594, 480)
const CHOCOLATE := Color("#3a211a")

var _shape: PackedVector2Array = []


func _set_the_stage() -> void:
	word_anchor = Vector2(1090, 330)


func _draw_backdrop() -> void:
	room("slab_bg", Color(0.75, 0.75, 0.82))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	var hub: Vector2 = state.hub
	var turn := float(state.turned)
	var done := age(state.done_at)
	ground_shadow(hub + Vector2(10, 22), SLAB * 0.56, 0.6)
	draw_set_transform(hub, turn)
	_draw_slab()
	if done >= 0.0 and done < 0.9 and not state.done_line.is_empty(): _draw_done(hub, turn, done)
	else:
		_draw_guide()
		_draw_groove(Transform2D(turn, hub))
	draw_set_transform(hub, turn)
	if bool(state.cut): _draw_ruin()
	draw_set_transform(Vector2.ZERO)
	if not bool(state.cut): _draw_needle(hub, turn)
	_draw_heat()
	vignette(0.45)


func _draw_slab() -> void:
	var half := SLAB * 0.5
	var grain := piece("slab")
	if grain == null: return
	# Once darker and lower for its thickness, once for the face.
	draw_texture_rect(grain, Rect2(-half + Vector2(3, 15), SLAB), false, Color(0.45, 0.4, 0.38))
	draw_texture_rect(grain, Rect2(-half, SLAB), false, Color(1.6, 1.5, 1.45))


## Flat: mark
func _draw_guide() -> void:
	var line: PackedVector2Array = state.line
	var reached := int(state.reached)
	for index in range(0, line.size(), 2):
		if index < reached: continue
		var near: bool = index < reached + 9
		draw_line(line[index], line[(index + 1) % line.size()], Color(BONE, 0.95 if near else 0.55), 6.0 if near else 4.0)
	# Where to start from and where it has to end.
	draw_arc(line[0], 13.0 + 2.0 * pulse(1.6), 0, TAU, 20, WARM, 4.0)
	if not bool(state.cut): draw_circle(line[posmod(reached + 1, line.size())], 6.0, WARM)


## What the needle has scratched so far: a furrow with a lit lip, still glowing at its young end.
func _draw_groove(base: Transform2D) -> void:
	var cut_line: PackedVector2Array = state.cut_line
	if cut_line.size() > 1:
		cord(cut_line, 14.0, "groove", Color(1.3, 1.2, 1.15), base)
		cord(cut_line.slice(maxi(0, cut_line.size() - (16 if bool(state.hot) else 5))), 14.0, "groove_hot", Color(1.5, 1.4, 1.3), base)
	if float(state.stray) > 0.0 and not bool(state.cut):
		_draw_cracks(state.needle, 210.0 * (0.25 + 0.75 * float(state.stray)), 0.4 + 0.6 * float(state.stray))


## The middle `side` of the broken plate, laid at `at` and never past the edge of the slab.
func _draw_cracks(at: Vector2, side: float, strength: float) -> void:
	var picture := piece("cracks")
	if picture == null: return
	var place := Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side).intersection(Rect2(-SLAB * 0.5, SLAB).grow(-8.0))
	if not place.has_area(): return
	draw_texture_rect_region(picture, place, Rect2((place.position - at) / GRAIN + picture.get_size() * 0.5, place.size / GRAIN), Color(1.2, 1.1, 1.1, strength))


## The finished part pops out of the slab and swings up to the lamp.
func _draw_done(hub: Vector2, turn: float, done: float) -> void:
	_shape = state.done_line
	_fill(Color(0.14, 0.1, 0.1))
	var up := 0.0 if reduced_motion else smoothstep(0.1, 0.9, done)
	var grow := 1.0 + 0.16 * sin(clampf(done / 0.25, 0.0, 1.0) * PI)
	draw_set_transform(hub + Vector2(0, -120 * up), turn + up * 0.5, Vector2.ONE * grow)
	# Thickness first, then the face with light on the edges that look at the lamp.
	for step in 4:
		draw_set_transform(hub + Vector2(2.0, 14.0 - step * 4.0 - 120 * up), turn + up * 0.5, Vector2.ONE * grow)
		_fill(Color(0.62, 0.46, 0.42))
	# A lit copy peeps out at the upper left, a dark one at the lower right.
	for rim: Array in [[Vector2(-2, -3), Color(3.6, 2.8, 2.3)], [Vector2(2, 3), Color(0.5, 0.36, 0.32)], [Vector2.ZERO, Color(2.0, 1.55, 1.35)]]:
		draw_set_transform(hub + Vector2(2.0, 2.0 - 120 * up) + Vector2(rim[0]), turn + up * 0.5, Vector2.ONE * grow)
		_fill(rim[1])
	draw_set_transform(Vector2.ZERO)
	glow(hub, Vector2(520, 420), WARM, 0.4 * (1.0 - done / 0.9))


## `_shape` filled with the painted chocolate it was scratched out of.
func _fill(tint: Color) -> void:
	var places := PackedVector2Array()
	for point in _shape: places.append((point + SLAB * 0.5) / SLAB)
	cut_out(_shape, places, "slab", tint)


func _draw_needle(hub: Vector2, turn: float) -> void:
	var at := hub + Vector2(state.needle).rotated(turn)
	if float(state.stray) > 0.0: at += jitter(5.0 * float(state.stray))
	var hot := bool(state.hot)
	glow(at, Vector2(90, 90) if hot else Vector2(46, 46), Color("#ff8a3c"), 0.9 if hot else 0.6)
	var way := Vector2.from_angle(float(state.heading) + turn)
	mark_arrow(at + way * 20, way, 18.0, 9.0, Color(WARM, 0.95))
	glow(at, Vector2(20, 20), Color.WHITE if hot else Color("#ffd9a0"), 1.0)
	if hot and not reduced_motion:
		for index in 8:
			var life := fposmod(now * 2.2 + index * 0.618, 1.0)
			speck(at + Vector2(sin(index * 2.4) * 26 * life, -60 * life), Vector2.ONE * (9 - 6 * life), Color(0.75, 0.68, 0.66, 0.5 * (1.0 - life)))
	var picture := piece(HAND)
	if picture == null: return
	# The painted hand comes from the lower right and points at the line.
	var extent := picture.get_size() * GRAIN * 0.95
	draw_texture_rect(picture, Rect2(at - Vector2(0.06, 0.08) * extent, extent), false, Color(0.92, 0.92, 1.0))


## Heat of the slab: a strip along its top that goes from dull to white.
## Flat: meter
func _draw_heat() -> void:
	var share := float(state.heat_up)
	var at := Rect2(188 - 92, 520, 184, 20)
	steel_plate(at.grow(7), Color("#10161b"))
	draw_rect(Rect2(at.position, Vector2(at.size.x * share, at.size.y)), Color("#c9692f").lerp(RED, share) if share < 0.75 else RED.lerp(Color.WHITE, 0.5 * pulse(5.0)))
	label(at.get_center() + Vector2(0, -34), "板溫", 20, BONE)


## Split along the outline, sinking into its own puddle.
func _draw_ruin() -> void:
	var elapsed := age(state.cut_at)
	var melted: bool = float(state.heat_up) >= 1.0
	var open_now := 1.0 if reduced_motion else smoothstep(0.0, 0.18, elapsed)
	if melted:
		var pool := piece("melt")
		var spread := Vector2(900, 742) * (0.62 + 0.38 * open_now)
		if pool != null: draw_texture_rect(pool, Rect2(-spread * 0.5, spread), false, Color(1.25, 1.2, 1.2))
	else:
		_draw_cracks(Vector2.ZERO, 600.0 * (0.3 + 0.7 * open_now), 1.0)
	# The foreman has been waiting under the bench for exactly this.
	draw_set_transform(Vector2.ZERO)
	var come := 1.0 if reduced_motion else smoothstep(0.3, 0.6, elapsed) - smoothstep(1.4, 1.7, elapsed)
	if come <= 0.01: return
	var bite := 0.0 if reduced_motion else absf(sin(elapsed * 15.0))
	var face := Vector2(1010, 730 - 178 * come + 9.0 * bite)
	glow(face, Vector2(300, 260), RED, 0.5 * come)
	prop(RABBIT, face, Vector2(-0.36, 0.36), Color(1.35, 1.35, 1.35), 0.08 * bite)
	# What is left of the gear, between his teeth.
	var shard := face + Vector2(-66, 44 - 5.0 * bite)
	fit("shard", shard + Vector2(-24, 0), 120.0, Color(1.9, 1.7, 1.6), 0.12 * bite)
