extends "res://game/minigames/arcade/arcade_view.gd"
## Stage helpers. Sizes are in design pixels. Transforms never change the
## texture key, even when a performer stretches, turns or changes distance.
const Hero = preload("res://game/minigames/arcade/arcade_hero.gd")


func actor(feet: Vector2, unit := 3.0, pose: StringName = &"idle", mood := "plain", angle := 0.0, front := true, outfit := "", stretch := Vector2.ONE) -> void:
	var tilt := 0.0 if reduced_motion else angle
	var shape := Vector2.ONE if reduced_motion else stretch
	ground_shadow(feet, Vector2(13.0, 2.6) * unit)
	draw_set_transform(feet.round(), tilt, shape)
	stamp(Hero.texture(pose, front, mood, outfit), -Hero.FEET * unit, unit)
	draw_set_transform(Vector2.ZERO)


func walking_actor(feet: Vector2, distance: float, unit := 3.0, mood := "plain") -> void:
	var step := 0 if reduced_motion else roundi(distance / (3.0 * unit))
	ground_shadow(feet, Vector2(13.0, 2.6) * unit)
	stamp(Hero.walk(step, mood), feet.round() - Hero.FEET * unit, unit)


func sprite(texture: Texture2D, center: Vector2, unit := 4.0, angle := 0.0, tint := Color.WHITE, shadow := true, stretch := Vector2.ONE) -> void:
	var origin := -(texture.get_size() - Vector2(2, 2)) * unit * 0.5
	draw_set_transform(center.round(), angle, stretch)
	if shadow:
		cast_shadow(texture, origin, Vector2(1.4, 2.2).rotated(-angle) * unit, unit, 0.32)
	stamp(texture, origin, unit, tint)
	draw_set_transform(Vector2.ZERO)


## A shaded piece of enamel. Keep the underlying stamp small and reuse it at
## different sizes. Use a fixed palette to bound the shared texture cache.
func bead(center: Vector2, radii: Vector2, tone: Color, angle := 0.0, shadow := false) -> void:
	var tex := Pixels.bake("arcade-bead|" + tone.to_html(), Vector2i(24, 24), func(x: int, y: int) -> Color:
		var d := (Vector2(x, y) - Vector2(11.5, 11.5)) / 12.0
		if d.length_squared() > 1.0:
			return Color.TRANSPARENT
		return Pixels.grainy(Pixels.rounded(tone, d), x, y, 0.045))
	sprite(tex, center, 1.0, angle, Color.WHITE, shadow, radii / 12.0)


func miss_phase(still := 0.72) -> float:
	return still if reduced_motion else float(state.miss_phase)


func film_time() -> float:
	return 0.0 if reduced_motion else now


func sparkle(center: Vector2, radius: float, tone := GOLD) -> void:
	var size_px := maxf(2.0, floorf(radius / 3.0))
	draw_rect(Rect2(center - Vector2(size_px * 0.5, radius), Vector2(size_px, radius * 2.0)), tone)
	draw_rect(Rect2(center - Vector2(radius * 0.8, size_px * 0.5), Vector2(radius * 1.6, size_px)), tone)
	draw_rect(Rect2(center - Vector2.ONE * size_px, Vector2.ONE * size_px * 2.0), CREAM)


func direction_mark(center: Vector2, direction: Vector2, tone := GOLD, unit := 4.0) -> void:
	var tex := Pixels.bake("arcade-chevron|" + tone.to_html(), Vector2i(11, 13), func(x: int, y: int) -> Color:
		var dx := absi(y - 6)
		if x < 6 - dx or x > 10 - dx:
			return Color.TRANSPARENT
		return Pixels.metal(tone, x, y))
	sprite(tex, center, unit, direction.angle())
