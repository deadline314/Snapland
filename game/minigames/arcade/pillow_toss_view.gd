extends "res://game/minigames/arcade/arcade_actor_view.gd"

const Hotel = preload("res://game/minigames/arcade/hotel_backdrop.gd")
const INDIGO := Color("#574785")
const OAK := Color("#904f4b")
const LINEN := Color("#faf3e4")
const HERO := Vector2(640, 636)


func _draw_backdrop() -> void:
	Hotel.draw(self, now, reduced_motion)
	stage_floor(392, Color("#675062"), LACQUER)
	vignette(0.43)
	ground_shadow(Vector2(640, 590), Vector2(340, 52))
	bead(Vector2(640, 599), Vector2(287, 54), GILT)
	bead(Vector2(640, 595), Vector2(278, 49), VELVET)


func _draw_scene() -> void:
	word_anchor = Vector2(640, 180)
	for i in 5:
		_bed(Vector2(float(state.beds[i]), 388), i)
	var x := float(state.pillow)
	var miss := bool(state.missed)
	actor(HERO, 3.3, &"up", "shocked" if miss else "plain", 0, miss)
	var start := Vector2(x, 467 + 22.0 * (1.0 - absf(x - 640) / 408))
	var aim := Vector2(x, 302)
	var at := start
	var unit := 3.6
	var angle := (x - 640.0) / 1350.0
	if miss:
		var u := miss_phase()
		at = start.lerp(aim, smoothstep(0, 0.21, u)).lerp(HERO - Vector2(0, 132), smoothstep(0.21, 0.49, u))
		angle = 0.0 if reduced_motion else u * 7.0
		if u > 0.45:
			_feathers((u - 0.45) / 0.55)
			return
	elif state.hit:
		var t := smoothstep(0.0, 0.24, float(state.flight))
		at = start.lerp(aim, t)
		unit -= t * 0.65
		if t > 0.96:
			dust_puffs(at, float(state.flight) - 0.21)
			angle += 0.35
	else:
		ground_shadow(Vector2(x, 531), Vector2(56, 13))
		var tint := MINT if state.close else CREAM
		direction_mark(at - Vector2(0, 63), Vector2.UP, tint, 2.6)
		if state.close:
			sparkle(at + Vector2(82, -8), 12)
	sprite(_pillow(), at, unit, angle)


func _bed(base: Vector2, index: int) -> void:
	var x := base.x
	var raised: bool = state.ghost == index
	ground_shadow(base, Vector2(97, 16))
	panel(Rect2(x - 90, 276, 180, 99), "planks_v", OAK)
	panel(Rect2(x - 86, 296, 172, 36), "photo", LINEN)
	if raised:
		var motion := smoothstep(0.0, 0.16, float(state.pop)) if not reduced_motion else 1.0
		var squish := 1.0 - 0.84 * smoothstep(0.18, 0.42, float(state.flight))
		var ghost := Vector2(x + (72.0 if state.cower else 0.0), 311.0 - 48.0 * motion * squish)
		sprite(Hotel.ghost("cheeky" if state.cower else ("oops" if state.hit else "happy")), ghost, 5.0, 0.0, Color.WHITE, true, Vector2(1, squish))
		if state.cower:
			label(ghost - Vector2(18, 70), "躲", 23, ROSE)
	for side in [-1, 1]:
		var px: float = x + 84 * side
		panel(Rect2(px - 14, 224, 28, 169), "pole", OAK)
		bead(Vector2(px, 223), Vector2(20, 24), GILT)
	panel(Rect2(x - 83, 312, 166, 66), "velvet", INDIGO, GILT)
	for col in 3:
		sparkle(Vector2(x + (col - 1) * 44, 339), 8)
	if raised and state.close:
		gilt_frame(Rect2(x - 84, 310, 168, 68), 6, MINT)


func _pillow() -> Texture2D:
	return Pixels.bake("pillow-toss", Vector2i(40, 24), func(x: int, y: int) -> Color:
		var u := mini(x, 39 - x)
		var v := mini(y, 23 - y)
		if u < 2 and v > 1 and v < 5 or v < 2 and u > 2 and u < 11:
			return Color.TRANSPARENT
		if u == 3 or v == 3:
			return Color("#9686c3")
		if (x + y * 2) % 9 == 0:
			return Color("#e0d5ed")
		return Pixels.lit(LINEN, 0.8 - y / 16.0, x, y))


func _feathers(t: float) -> void:
	var fluff := Pixels.bake("duvet-fluff", Vector2i(7, 15), func(x: int, y: int) -> Color:
		if x == 3:
			return Color("#b9abcf")
		if absi(x - 3) > 3 - absi(y - 6) / 2 or y % 4 == 0 and x > 4:
			return Color.TRANSPARENT
		return LINEN)
	for i in 32:
		var start := Vector2(640, 503)
		var side := float(i % 9 - 4)
		var end := start + Vector2(side * (13 + i % 3 * 12), 80 + i % 5 * 11)
		var at := start.lerp(end, t) - Vector2(0, sin(t * PI) * (63 + i * 4))
		if i < 7:
			at = start + Vector2(14 * (i - 3), -21.0 + sin(i) * 13.0)
		sprite(fluff, at, 2.7, side * 0.55 + t * 3.0)
