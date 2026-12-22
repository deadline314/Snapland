extends RefCounted
## Stand-in fighters drawn from limbs: a dark body with one lit lens, posed by
## a small table. Only used while a real sheet is missing.

const Enemies = preload("res://game/combat/data/enemies.gd")
const CELL := Vector2i(256, 224)
const FEET := Vector2(128, 212)
const DENSITY := 96.0
## Pose → frames of [lean, crouch, front arm angle, back arm angle, stride, tool]
## with angles in degrees; 0 points forward, 90 up.
const POSES := {
	"idle": [[4, 0.02, -50, -70, 0.16, 1], [4, 0.05, -46, -66, 0.16, 1]],
	"move": [[14, 0.03, -30, -110, 0.5, 1], [16, 0.0, -50, -80, 0.1, 1], [14, 0.03, -110, -30, -0.5, 1], [16, 0.0, -80, -50, -0.1, 1]],
	"swing_up": [[-12, 0.08, 130, -60, 0.2, 1], [22, 0.05, 10, -120, 0.55, 1], [26, 0.08, -50, -130, 0.5, 1]],
	"swing_side": [[-8, 0.06, 170, -40, 0.1, 1], [18, 0.04, 0, -160, 0.5, 1], [24, 0.05, -20, -150, 0.45, 1]],
	"swing_big": [[-20, 0.12, 150, 130, 0.3, 1], [-24, 0.16, 120, 110, 0.35, 1], [34, 0.1, -10, -30, 0.7, 1], [38, 0.16, -40, -60, 0.7, 1]],
	"upper": [[10, 0.3, -60, -80, 0.3, 1], [-2, 0.2, -20, -90, 0.35, 1], [-14, 0.0, 80, -80, 0.3, 1], [-10, 0.0, 110, -90, 0.2, 1]],
	"dash": [[52, 0.25, -170, -150, 0.8, 1], [48, 0.22, -160, -140, 0.7, 1]],
	"hurt": [[-26, 0.1, -130, 150, 0.2, 0], [-18, 0.12, -110, -140, 0.25, 0]],
	"kneel": [[34, 0.42, -80, -100, 0.35, 0], [40, 0.45, -85, -95, 0.35, 0]],
	"flat": [[84, 0.78, -10, 170, 0.1, 0], [88, 0.82, -5, 175, 0.05, 0]],
	"aim": [[-6, 0.12, 20, 30, 0.35, 0], [-10, 0.14, 24, 34, 0.35, 0], [-4, 0.08, 10, 14, 0.3, 0]],
}
const HERO := {"idle": "idle", "run": "move", "light1": "swing_up", "light2": "swing_side", "light3": "swing_big", "heavy": "swing_big", "charge": "swing_up",
	"launcher": "upper", "air_light": "swing_side", "air_slam": "swing_big", "dodge": "dash", "dash_slash": "swing_side", "shutter": "aim", "hurt": "hurt",
	"down": "flat", "rise": "kneel", "finisher": "swing_big", "suit_up": "idle", "dismantle": "swing_up"}
const FOE := {"idle": "idle", "move": "move", "telegraph": "swing_up", "attack": "swing_side", "attack2": "swing_big", "hurt": "hurt", "stagger": "kneel",
	"down": "flat", "launch": "hurt", "phase": "aim", "special": "aim", "special2": "upper"}


static func build(id: String, sheet: Object) -> Object:
	var hero := id.begins_with("hero")
	var height := 1.8 if hero else float(Enemies.body(id).height)
	var girth := 0.17 if hero else clampf(float(Enemies.body(id).radius) * 0.5, 0.17, 0.42)
	var table := HERO if hero else FOE
	var frames: Array[Array] = []
	for pose: String in table:
		var list: Array = []
		for frame: Array in POSES[table[pose]]:
			list.append(frames.size())
			frames.append(frame)
		sheet.poses[pose] = list
	var columns := 8
	var rows := ceili(float(frames.size()) / columns)
	var picture := Image.create_empty(columns * CELL.x / 2, rows * CELL.y / 2, false, Image.FORMAT_RGBA8)
	var body := Color("#1b2b36") if hero else Color.from_hsv(fposmod(float(id.hash() % 97) / 97.0, 1.0), 0.32, 0.3)
	for index in range(frames.size()):
		var origin := Vector2(index % columns, floorf(float(index) / columns)) * Vector2(CELL) * 0.5
		_figure(picture, origin, frames[index], height, girth, body, hero)
	picture.resize(columns * CELL.x, rows * CELL.y, Image.INTERPOLATE_NEAREST)
	sheet.id = id
	sheet.texture = ImageTexture.create_from_image(picture)
	sheet.cell = CELL
	sheet.columns = columns
	sheet.rows = rows
	sheet.feet = FEET
	sheet.density = DENSITY
	sheet.drawn = true
	return sheet


static func _figure(picture: Image, origin: Vector2, frame: Array, height: float, girth: float, body: Color, hero: bool) -> void:
	var unit := DENSITY * 0.5
	var foot := origin + FEET * 0.5
	var lean := deg_to_rad(float(frame[0]))
	var tall := height * unit
	var hip := foot + Vector2(0, -tall * (0.47 - float(frame[1]) * 0.46))
	var spine := Vector2(sin(lean), -cos(lean))
	var chest := hip + spine * tall * 0.33
	var head := chest + spine * tall * 0.17
	var clip := Rect2i(Vector2i(origin), CELL / 2)
	var stride := float(frame[4]) * tall * 0.3
	var thick := girth * unit
	_limb(picture, clip, hip, foot + Vector2(-stride, 0), thick * 0.5, body.darkened(0.35))
	_limb(picture, clip, chest, chest + _way(float(frame[3])) * tall * 0.3, thick * 0.36, body.darkened(0.35))
	_limb(picture, clip, hip, foot + Vector2(stride, 0), thick * 0.55, body)
	_limb(picture, clip, hip, chest, thick, body.lightened(0.08))
	_limb(picture, clip, head, head + spine * 2.0, tall * 0.085, body.lightened(0.2))
	var hand := chest + _way(float(frame[2])) * tall * 0.32
	_limb(picture, clip, chest, hand, thick * 0.4, body.lightened(0.12))
	if int(frame[5]) == 1:
		var tip := hand + _way(float(frame[2]) + 12.0) * tall * (0.42 if hero else 0.2)
		_limb(picture, clip, hand, tip, 1.4, Color("#7ff0ff") if hero else Color("#8b8f94"))
	_limb(picture, clip, head + Vector2(3, 0), head + Vector2(4, 0), 1.8, Color("#8df4ff") if hero else Color("#ff2f28"))


static func _way(degrees: float) -> Vector2:
	return Vector2(cos(deg_to_rad(degrees)), -sin(deg_to_rad(degrees)))


static func _limb(picture: Image, clip: Rect2i, from: Vector2, to: Vector2, radius: float, color: Color) -> void:
	var area := Rect2i(Vector2i(from), Vector2i.ONE).expand(Vector2i(to)).grow(ceili(radius) + 1).intersection(clip)
	var line := to - from
	var length := maxf(line.length_squared(), 0.001)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var point := Vector2(x + 0.5, y + 0.5)
			var share := clampf((point - from).dot(line) / length, 0.0, 1.0)
			var away := point.distance_to(from + line * share)
			if away <= radius: picture.set_pixel(x, y, color.darkened(0.45) if away > radius - 1.1 and radius > 2.0 else color)
