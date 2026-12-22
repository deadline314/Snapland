extends "res://game/minigames/arcade/arcade_actor_view.gd"

const Fair = preload("res://game/minigames/arcade/sky_backdrop.gd")
const Stage = preload("res://game/minigames/stage_kit.gd")
const PINK := Color("#bc4068")


func _draw_backdrop() -> void:
	Fair.draw(self, now, reduced_motion)
	vignette(0.24)
	for i in 3:
		sprite(Fair.cloud_puff(Vector2i(64, 21), i), Vector2(130 + 540 * i + 65 * pulse(0.06, i), 563 + i * 12), 4.2, 0, Color.WHITE, false)


func _draw_scene() -> void:
	word_anchor = Vector2(655, 198)
	var a: Vector2 = state.origin
	var b: Vector2 = state.island
	var width := float(state.width)
	var t := miss_phase()
	var length_px := float(state.length_px)
	var slope := a.angle_to_point(b)
	var drop := smoothstep(0.0, 0.22, t if state.missed else float(state.crossed)) if state.missed or state.crossed > 0 else 0.0
	var angle := lerpf(-0.09, slope, drop)
	var tip := a + Vector2.from_angle(angle) * length_px
	_island(a - Vector2(88, 0), 1.12, false)
	_island(b, 1.0, true)
	var flag := b + Vector2(78, -9)
	panel(Rect2(flag.x, flag.y - 82, 8, 93), "pole", GILT)
	panel(Rect2(flag.x - 4, flag.y - 91, 65, 43), "velvet", PINK, GOLD)
	sparkle(flag + Vector2(25, -72), 9)
	# Landing zone is measured along the incline. Stretch a fixed-size woven
	# strip, never cache a new board for every fractional carpet length.
	draw_set_transform(b, slope)
	draw_texture_rect(Pixels.surface("enamel", Vector2i(40, 6), GILT), Rect2(-width, -12, 2 * width, 21), false)
	draw_set_transform(Vector2.ZERO)
	for side in [-1, 1]:
		direction_mark(b + Vector2(side * width, -32).rotated(slope), Vector2(-side, 0), GOLD, 2.7)
	if length_px > 1.0:
		_rug(a, length_px, angle)
	var hero := a - Vector2(57, 5)
	if state.missed:
		if state.short:
			var hold := tip + Vector2(-24, 102)
			hero = hero.lerp(hold, smoothstep(0.13, 0.48, t))
			hero.x = clampf(hero.x, 56, 1224)
			if t > 0.44:
				sprite(player_art.pose(&"up", true, "shocked"), hero - Vector2(0, 53), 2.35, sin(t * 15) * 0.13)
				return
		else:
			hero = hero.lerp(a + Vector2(235, -217), smoothstep(0.11, 0.65, t))
			hero.y += smoothstep(0.65, 1, t) * 96
			_rug(tip - Vector2(64, 0), 100, -1.0)
			sprite(player_art.pose(&"up", true, "shocked"), hero - Vector2(0, 40), 2.6, 0.0 if reduced_motion else t * TAU)
			return
	elif state.crossed > 0:
		var u := smoothstep(0.23, 0.97, float(state.crossed))
		if reduced_motion:
			u = 1.0
		hero = hero.lerp(b, u) - Vector2(0, sin(u * PI) * 33.0)
		dust_puffs(b, float(state.crossed) - 0.86)
	actor(hero, 2.95, &"right")
	if not state.missed and state.crossed == 0.0:
		var close := absf(a.distance_to(b) - length_px) <= width
		bead(tip - Vector2(0, 16), Vector2(26, 29), PINK, 0, true)
		bead(tip - Vector2(0, 16), Vector2(14, 16), GOLD)
		bead(tip - Vector2(0, 16), Vector2(6, 7), VELVET)
		if close:
			direction_mark(tip - Vector2(0, 73), Vector2.DOWN, MINT, 3.8)


func _rug(start: Vector2, span: float, tilt: float) -> void:
	draw_set_transform(start, tilt)
	draw_texture_rect(Pixels.surface("velvet", Vector2i(56, 9), PINK, GOLD), Rect2(0, -12, span, 34), false)
	for i in floori(span / 44):
		sparkle(Vector2(22 + i * 44, 1), 7)
	draw_set_transform(Vector2.ZERO)


## A floating rock with its flat top at `at`; the one to land on is bare.
func _island(at: Vector2, scale_px: float, target: bool) -> void:
	var part := "islet_bare" if target else "islet"
	var picture := Stage.piece(part)
	if picture == null: return
	var size := picture.region.size * 2.7 * scale_px
	Stage.lay(self, part, at + Vector2(0, size.y * (0.47 if target else 0.09)), size.y, 0.0, not target)
