extends "res://game/minigames/arcade/arcade_actor_view.gd"
## All four sets share the same proscenium scale and a warm footlight line.
enum SetPiece { WINGS, HOUSE, SEA, NIGHT }
const ATLAS := "res://assets/minigames/backdrops/curtain-call.webp"
const NAVY := Color("#1e264b")
const IRIS := Color("#655baf")
const TEAL := Color("#22757d")
const RED := Color("#bb4155")
const LAMP := Color("#ffda97")
var location := SetPiece.HOUSE
var _has_set := false


func _ready() -> void:
	_has_set = use_set_quadrant(ATLAS, location)


func _draw_backdrop() -> void:
	if not _has_set:
		panel(Rect2(0, 0, 1280, 720), "velvet", NAVY)
		stage_floor(428, Color("#874635"), VELVET)
	vignette(0.34)
	if location == SetPiece.HOUSE or location == SetPiece.NIGHT:
		for i in 16:
			var p := Vector2(186 + (i * 409 + 127) % 904, 94 + (i * 131) % 251)
			if i % 4 == 0:
				sparkle(p, 4 + pulse(0.57, i) * 3.0, LAMP)
			else:
				draw_rect(Rect2(p, Vector2(3, 3)), LAMP)
	for i in 6:
		var pos := Vector2(87 + 219 * i, 731)
		var diff := Vector2(130, -229)
		draw_colored_polygon(PackedVector2Array([pos, pos + diff, pos + Vector2(-130,-229)]), Color(1, 0.77, 0.42, 0.048))


func spotlight(feet: Vector2, radius: float, lit: bool, tone := LAMP) -> void:
	var edge := Vector2(radius, 0)
	var source := Vector2(640 + (feet.x - 640) * 0.73, 35)
	draw_colored_polygon(PackedVector2Array([source, feet - edge, feet + edge]), Color(tone, 0.125 if lit else 0.045))
	draw_set_transform(feet, 0.0, Vector2(1, 0.23))
	draw_circle(Vector2.ZERO, radius, Color(tone, 0.37 if lit else 0.12))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 32, tone, 6)
	draw_set_transform(Vector2.ZERO)


func marquee(center: Vector2, message: String, width: float, trim := LAMP, font_size := 26) -> void:
	var box := Rect2(center - Vector2(width * 0.5, 27), Vector2(width, 54))
	panel(box, "velvet", NAVY, trim)
	label(center, message, font_size, CREAM)
