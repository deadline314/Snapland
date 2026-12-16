extends "res://game/minigames/arcade/arcade_actor_view.gd"

const Fair = preload("res://game/minigames/arcade/sky_backdrop.gd")
const STEEL := Color("#37416f")
const YOLK := Color("#ffba27")


func _draw_backdrop() -> void:
	Fair.draw(self, now, reduced_motion)
	vignette(0.25)


func _draw_scene() -> void:
	word_anchor = Vector2(346, 297)
	var pad := Vector2(state.pad_x, 562)
	var width := float(state.radius)
	sprite(Fair.cloud_puff(Vector2i(84, 25), 2), pad + Vector2(0, 33), 4, 0, Color.WHITE, true, Vector2((width + 46.0) / 154.0, 1))
	bead(pad, Vector2(width + 6, 21), STEEL)
	bead(pad - Vector2(0, 6), Vector2(width, 19), MINT)
	bead(pad - Vector2(0, 6), Vector2(39, 14), GOLD)
	for sign_x in [-1, 1]:
		var post := pad + Vector2(sign_x * width, 1)
		draw_line(post, post - Vector2(0, 52), STEEL, 6)
		direction_mark(post - Vector2(0, 55), Vector2(-sign_x, 0), MINT, 3)
	var feet: Vector2 = state.feet
	if state.missed:
		_oops(feet)
		return
	var is_open := bool(state.open)
	if is_open:
		var peak := feet - Vector2(0, 193) + Vector2(state.wind * 0.07, 0)
		for dx in [-83, -32, 32, 83]:
			draw_line(peak + Vector2(dx, 0), feet + Vector2(signf(dx) * 35, -133), STEEL, 3)
		sprite(_umbrella(), peak - Vector2(0, 15), 4, 0.002 * float(state.wind))
	elif state.resting > 0:
		dust_puffs(feet, float(state.resting))
	for i in 3:
		var dx := signf(state.wind) * (15 * i + fmod(film_time() * 60, 36))
		direction_mark(Vector2(92 + dx, 225), Vector2(state.wind, 0), GOLD, 3.3)
	label(Vector2(92, 262), "風向", 22)
	actor(feet, 3.1, &"up" if is_open else &"idle", "plain" if state.gentle else "shocked")
	bead(feet - Vector2(0, 56), Vector2(19, 25), CREAM, 0.14, true)
	bead(feet - Vector2(3, 49), Vector2(13, 8), Color("#dc9967"), 0.14)
	var status := feet + Vector2(77 if feet.x < 1070 else -77, -39)
	label(status, "輕" if state.gentle else "太快", 21, MINT if state.gentle else ROSE)
	if not state.gentle:
		direction_mark(status - Vector2(0, 32), Vector2.DOWN, ROSE, 2.4)


func _oops(feet: Vector2) -> void:
	var t := miss_phase()
	if not state.cracked:
		feet.y += 210 * t * t
		actor(feet, 3, &"up", "shocked", 1.1 * t)
		bead(feet - Vector2(36, 109), Vector2(19, 25), CREAM, t)
		return
	var top := feet - Vector2(0, 143)
	actor(feet, 3.2, &"idle", "sorry")
	for i in 6:
		var v := Vector2.from_angle(-0.28 - i * 0.5)
		bead(top + v * 104 * t + Vector2(0, 125 * t * t), Vector2(8, 15), CREAM, v.angle())
	bead(top, Vector2(50, 14), CREAM)
	bead(top + Vector2(29, 11), Vector2(9, 22), CREAM)
	bead(top + Vector2(0, -10), Vector2(33, 25), YOLK)
	sparkle(top - Vector2(13, 21), 8)


func _umbrella() -> Texture2D:
	return Pixels.bake("egg-parachute", Vector2i(50, 18), func(x: int, y: int) -> Color:
		var offset := Vector2((x - 24.5) / 25, (y - 16.0) / 16)
		var lower := 14.0 + 2.0 * cos(x * TAU / 10)
		if offset.length() > 1 or y > lower:
			return Color.TRANSPARENT
		var tone := ROSE if int(x / 10.0) % 2 == 0 else CREAM
		return STEEL if offset.length() > 0.93 or y + 1.0 > lower else Pixels.rounded(tone, offset))
