extends "res://game/minigames/arcade/arcade_actor_view.gd"
## Clockwise from upper left the soundstage, street, carpet and auditorium.
## Only sample one quadrant. The four film sets share a single imported texture.
enum SetPiece { STUDIO, STREET, SCREEN, PREMIERE }
const ATLAS := "res://assets/minigames/backdrops/starlight-sets.webp"
const INDIGO := Color("#25304c")
const INK_BLUE := Color("#355575")
const POPPY := Color("#c34451")
const JADE := Color("#227677")
const LAMP := Color("#ffca77")
var location := SetPiece.STUDIO
var _has_set := false


func _ready() -> void:
	var tex := load(ATLAS) as Texture2D if ResourceLoader.exists(ATLAS) else null
	if tex:
		var half := tex.get_size() * 0.5
		var origin := Vector2(location % 2, int(location / 2.0)) * half
		_has_set = use_backdrop_art(ATLAS, Rect2(origin, half).grow(-2.0))
		if _has_set:
			$BackdropArt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw_backdrop() -> void:
	if not _has_set:
		panel(Rect2(0, 0, 1280, 720), "velvet", INK_BLUE)
		stage_floor(428, Color("#a96a51"), VELVET)
	vignette(0.47)
	if location == SetPiece.STUDIO or location == SetPiece.PREMIERE:
		for i in 2:
			var source := Vector2(168 + 944 * i, 42)
			var shift := 100 * sin(film_time() * 0.54 + 2 * i)
			var tip := Vector2(470 + 340 * i + shift, 566)
			draw_colored_polygon(PackedVector2Array([source, tip + Vector2(165, 0), tip - Vector2(165, 0)]), Color(1, 0.86, 0.68, 0.069))
	if not reduced_motion:
		for i in 14:
			var x := fmod(i * 211.3 + 7.0 * now, 1280.0)
			var y := 635 - fmod(i * 183.0 + (6.0 + i % 5) * now, 636.0)
			draw_rect(Rect2(x, y, 3, 3), Color(1, 0.94, 0.76, 0.3))


## A coral dress, a tam and a star brooch distinguish the lead from the crew.
## The boot on the ground sweeps backwards as the opposite arm comes forward.
func lead(feet: Vector2, unit := 3.0, travel := 0.0, facing := 1, mood := "plain", angle := 0.0, reaching := false) -> void:
	var step := 0 if reduced_motion else posmod(roundi(travel / (3 * unit)), 8)
	var mirror := -1 if facing < 0 else 1
	ground_shadow(feet, Vector2(12, 2.3) * unit)
	draw_set_transform(feet.round(), 0.0 if reduced_motion else angle, Vector2(mirror, 1))
	stamp(_performer(step, mood, reaching), Vector2(-19, -48) * unit, unit)
	draw_set_transform(Vector2.ZERO)


func _performer(step: int, mood: String, reaching: bool) -> Texture2D:
	return Pixels.bake("studio-lead|%d|%s|%s" % [step, mood, reaching], Vector2i(36, 47), func(x: int, y: int) -> Color:
		var phase := step * PI / 4.0
		var dx := x - 17
		var dy := y + roundi(absf(sin(phase)))
		var hair := Color("#55283d")
		var skin := Color("#f6b38d")
		var p := Vector2(dx, dy)
		if dy < 7 and absi(dx + 3) < 4:
			return GOLD
		var cap := Vector2(dx + 2, dy - 8) / Vector2(13, 6)
		if cap.length() <= 1 and dy <= 10:
			return Pixels.rounded(POPPY, cap)
		if (p - Vector2(-9, 14)).length() < 3.1:
			return GOLD
		var face := Vector2(dx - 2, dy - 18) / Vector2(10, 8)
		if face.length() <= 1.0:
			if dy < 13 - dx * 0.25 or (dx < -5 and dy < 18):
				return Pixels.wood(hair, x, y, 6)
			if (dx in [-2,-1,6,7] and (dy == 18 or (mood != "closed" and dy in [17, 19]))):
				return INK
			if absi(dx - 3) < 2 and dy in ([21, 22, 23] if mood == "oh" else [22]):
				return VELVET
			if dy == 20 and (dx in [-5,-4,-3,8,9,10]):
				return ROSE
			return Pixels.rounded(skin, face)
		if dy < 29 and (Vector2(dx, dy - 18) / Vector2(13.5, 14)).length() <= 1.0:
			return Pixels.wood(hair, x, y, 7)
		if dy in [25,26] and absi(dx) < 6:
			return CREAM
		if (p - Vector2(1, 28)).length() < 2.0:
			return GOLD
		if dy > 25 and dy <= 39 and absi(dx) <= 5 + maxf(0, dy - 32) * 0.84:
			if dy == 32 or dy == 38:
				return LAMP
			return Pixels.grainy(POPPY.lightened(0.14) if dx < 0 else POPPY, x, y)
		for side in [-1, 1]:
			var reach := Vector2(12 * side - 3 * sin(phase) * side, 34)
			if not (reaching and side > 0) and (p - reach).length() <= 2.5:
				return skin
			if not (reaching and side > 0) and p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(6 * side, 28), reach)) < 2:
				return POPPY
			var foot := Vector2(4 * side + 4.0 * side * sin(phase), 45 - 3 * maxf(0, cos(phase) * side) * absf(sin(phase)))
			if (Vector2(x - 18, y) - foot).length() < 3 and y < 47:
				return hair
			if Vector2(dx, y).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(dx, y), Vector2(4 * side, 37), foot)) <= 1.8:
				return CREAM
		return Color.TRANSPARENT)


func film_camera(center: Vector2, unit := 3.0, facing := 1) -> void:
	var body := Pixels.bake_blocks("studio-camera", Vector2i(39, 22), Vector2i(18, 11), [
		[Rect2(-18, -5, 35, 10), GILT], [Rect2(12, -7, 8, 14), INDIGO],
		[Rect2(17, -6, 2, 12), MINT], [Rect2(-12, -10, 22, 20), INDIGO],
		[Rect2(-10, -8, 18, 14), INK_BLUE], [Rect2(-8, -6, 9, 2), GOLD],
		[Rect2(-8, -2, 5, 4), INDIGO], [Rect2(4, -5, 2, 2), ROSE]])
	sprite(body, center, unit, 0, Color.WHITE, true, Vector2(facing, 1))
	for side in [-1, 1]:
		var hub := center + Vector2(side * 8, -15) * unit
		bead(hub, Vector2(8, 8) * unit, INDIGO)
		bead(hub, Vector2(6, 6) * unit, GILT)
		for i in 4:
			var d := Vector2.from_angle(film_time() * 2.4 + i * PI * 0.5)
			draw_circle(hub + d * unit * 3, unit * 1.38, INK)


func brackets(center: Vector2, half: Vector2, tone: Color) -> void:
	for dx in [-1, 1]:
		for dy in [-1, 1]:
			var corner := center + half * Vector2(dx, dy)
			var path := PackedVector2Array([corner - Vector2(31 * dx, 0), corner, corner - Vector2(0, dy * 31)])
			draw_polyline(path, INK, 10)
			draw_polyline(path, tone, 6)
