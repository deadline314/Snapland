extends Node3D
## Builds one arena from its table row: painted ground, painted distance, real
## geometry batched into a single mesh, cut-out props and fog cards. Textures
## are loaded ahead by `request`, so standing it up never waits for the disk.

const Arenas = preload("res://game/combat/data/arenas.gd")
const FLOOR = preload("res://game/combat/stage/arena_floor.gdshader")
const SOLID = preload("res://game/combat/stage/arena_solid.gdshader")
const BACKDROP = preload("res://game/combat/stage/arena_backdrop.gdshader")
const CARD = preload("res://game/combat/stage/arena_card.gdshader")
const FRONT = preload("res://game/combat/stage/arena_front.gdshader")
const MIST = preload("res://game/combat/stage/arena_mist.gdshader")
const ROOT := "res://assets/combat/sets/"
## Floors and metal are the island's own surfaces, so they are already in memory.
const SURFACE := "res://assets/world/cold/%s.png"
const METAL := "res://assets/world/cold/plates.png"
const WIDE := 26.0
const BACKDROP_Z := -5.2
## The table is written in "how it feels"; this maps it to the painted textures.
const KEY_GAIN := 1.55
const HALF := Vector2(8.6, 2.3)
const STEEL := Color(0.42, 0.46, 0.48)
const DARK := Color(0.2, 0.23, 0.25)
const RUST := Color(0.5, 0.34, 0.24)

var id := ""
var row: Dictionary = {}
## Every material that takes the arena light; fighters add theirs.
var lit: Array[ShaderMaterial] = []
var clocked: Array[ShaderMaterial] = []
var house := 1.0
var backdrop_skin: ShaderMaterial
var floor_skin: ShaderMaterial
var _tool: SurfaceTool
var _cells: Dictionary = {}


## Starts loading everything the arena needs on a worker thread.
static func request(arena_id: String) -> void:
	for path: String in files(arena_id):
		if ResourceLoader.exists(path) and not ResourceLoader.has_cached(path): ResourceLoader.load_threaded_request(path)


static func ready(arena_id: String) -> bool:
	for path: String in files(arena_id):
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
	return true


static func files(arena_id: String) -> Array[String]:
	var data := Arenas.row(arena_id)
	var needed: Array[String] = [ROOT + str(data.get("painting", data.backdrop)) + ".webp", SURFACE % data.floor, METAL]
	# Painted props are dressing: a set without them is complete.
	var dressing := ROOT + str(data.props) + ".webp"
	if ResourceLoader.exists(dressing): needed.append(dressing)
	return needed


static func picture(path: String) -> Texture2D:
	if ResourceLoader.exists(path): return load(path) as Texture2D
	push_warning("Arena picture '%s' is missing; using a plain one." % path)
	var plain := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	plain.fill(Color("#39444a"))
	return ImageTexture.create_from_image(plain)


func build(arena_id: String) -> void:
	id = arena_id
	row = Arenas.row(arena_id)
	var painting := picture(ROOT + str(row.get("painting", row.backdrop)) + ".webp")
	_build_backdrop(painting)
	_build_floor(painting)
	_build_kit()
	_build_props()
	_build_mist()
	for material: ShaderMaterial in lit: light(material)


## Writes this arena's rig into a material that includes arena_light.
func light(material: ShaderMaterial) -> void:
	var key: Array = row.key
	material.set_shader_parameter("ambient_low", Color(str(row.low)).lightened(0.05))
	material.set_shader_parameter("ambient_high", Color(str(row.high)).lightened(0.12))
	material.set_shader_parameter("key_color", Color(str(key[0])))
	material.set_shader_parameter("key_power", float(key[1]) * KEY_GAIN)
	material.set_shader_parameter("key_dir", (key[2] as Vector3).normalized())
	material.set_shader_parameter("key_pool", Vector4(key[3][0], key[3][1], key[3][2], key[3][3]))
	material.set_shader_parameter("gobo", key[4])
	var lamps: Array = row.lamps
	for index in range(mini(2, lamps.size())):
		var letter := "a" if index == 0 else "b"
		var at: Vector3 = lamps[index][0]
		material.set_shader_parameter("lamp_" + letter, Vector4(at.x, at.y, at.z, lamps[index][1]))
		material.set_shader_parameter("lamp_%s_color" % letter, Color(str(lamps[index][2])))
	material.set_shader_parameter("house", house)


func set_all(parameter: StringName, value: Variant) -> void:
	for material: ShaderMaterial in lit: material.set_shader_parameter(parameter, value)


func advance(clock: float) -> void:
	for material: ShaderMaterial in clocked: material.set_shader_parameter("clock", clock)


func _skin(shader: Shader, lighted := true, moving := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	if lighted: lit.append(material)
	if moving: clocked.append(material)
	return material


func _show(mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _build_backdrop(painting: Texture2D) -> void:
	var tall := WIDE * float(painting.get_height()) / float(painting.get_width())
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, tall)
	backdrop_skin = _skin(BACKDROP)
	backdrop_skin.set_shader_parameter("paint", painting)
	backdrop_skin.set_shader_parameter("haze", Color(str(row.haze)))
	if row.has("painting"):
		backdrop_skin.set_shader_parameter("level", 1.0)
		backdrop_skin.set_shader_parameter("glare", row.glare)
		backdrop_skin.set_shader_parameter("haze_amount", row.veil)
		backdrop_skin.set_shader_parameter("hue", Color(str(row.hue)))
	_show(quad, Vector3(0, tall * 0.5 - 0.5, BACKDROP_Z), backdrop_skin)
	# Something dark above the painting for the tallest camera moves.
	var lid := QuadMesh.new()
	lid.size = Vector2(WIDE, 5.0)
	var lid_skin := _skin(MIST, false)
	lid_skin.set_shader_parameter("color", Color(str(row.low)).darkened(0.4))
	lid_skin.set_shader_parameter("strength", 0.0)
	_show(lid, Vector3(0, tall + 2.0, BACKDROP_Z), lid_skin).hide()


func _build_floor(painting: Texture2D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(WIDE, 15.0)
	floor_skin = _skin(FLOOR, true, true)
	floor_skin.set_shader_parameter("paint", picture(SURFACE % row.floor))
	floor_skin.set_shader_parameter("backdrop", painting)
	floor_skin.set_shader_parameter("metres", row.metres)
	floor_skin.set_shader_parameter("tint", Color(str(row.tint)))
	floor_skin.set_shader_parameter("wet", row.wet)
	floor_skin.set_shader_parameter("rain", row.rain)
	floor_skin.set_shader_parameter("backdrop_z", BACKDROP_Z)
	floor_skin.set_shader_parameter("half_size", HALF)
	var tall := WIDE * float(painting.get_height()) / float(painting.get_width())
	floor_skin.set_shader_parameter("backdrop_plane", Vector4(0, -0.5, WIDE, tall))
	_show(plane, Vector3(0, 0, BACKDROP_Z + 7.5), floor_skin)


# --- geometry ---------------------------------------------------------------------

func _build_kit() -> void:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Array in row.kit:
		match str(piece[0]):
			"pillar": _pillar(piece[1], piece[2], piece[3], piece[4])
			"pipe": _pipe(piece[1], piece[2], piece[3], STEEL)
			"beam": _pipe(piece[1], piece[2], piece[3], RUST)
			"cable": _cable(piece[1], piece[2], piece[3])
			"rail": _rail(piece[1], piece[2], piece[3], piece[4])
			"tube": _pipe(piece[1], piece[2], 0.05, Color(str(piece[3])), true)
			"curb": _curb(piece[1])
			"hazard": _hazard(piece[1])
			"ring": _circus_ring()
	var material := _skin(SOLID)
	material.set_shader_parameter("paint", picture(METAL))
	_show(_tool.commit(), Vector3.ZERO, material)
	_tool = null


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for point: Vector3 in [a, b, c, a, c, d]:
		_tool.set_normal(normal)
		_tool.set_color(color)
		_tool.add_vertex(point)


func _box(at: Vector3, size: Vector3, color: Color, glow := false) -> void:
	var h := size * 0.5
	var c := color
	c.a = 0.0 if glow else 1.0
	var p := func(x: float, y: float, z: float) -> Vector3: return at + Vector3(x * h.x, y * h.y, z * h.z)
	_quad(p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, -1, 1), p.call(-1, -1, 1), c)
	_quad(p.call(1, 1, 1), p.call(1, 1, -1), p.call(1, -1, -1), p.call(1, -1, 1), c.darkened(0.25) if not glow else c)
	_quad(p.call(-1, 1, -1), p.call(-1, 1, 1), p.call(-1, -1, 1), p.call(-1, -1, -1), c.darkened(0.25) if not glow else c)
	_quad(p.call(-1, 1, -1), p.call(1, 1, -1), p.call(1, 1, 1), p.call(-1, 1, 1), c.lightened(0.12) if not glow else c)


func _pipe(from: Vector3, to: Vector3, radius: float, color: Color, glow := false) -> void:
	var way := (to - from).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(way).normalized()
	var c := color
	c.a = 0.0 if glow else 1.0
	const SIDES := 8
	for index in range(SIDES):
		var a := TAU * index / SIDES
		var b := TAU * (index + 1) / SIDES
		var ra := (side * cos(a) + up * sin(a)) * radius
		var rb := (side * cos(b) + up * sin(b)) * radius
		_quad(from + rb, to + rb, to + ra, from + ra, c)
	if glow or radius < 0.09: return
	# Flanges: a pipe without joints reads as a drawn line.
	var length := from.distance_to(to)
	var gap := 3.1
	var count := int(length / gap)
	for index in range(1, count + 1):
		var at := from + way * gap * index
		_flange(at, way, side, up, radius * 1.32, 0.07, c.darkened(0.12))


func _flange(at: Vector3, way: Vector3, side: Vector3, up: Vector3, radius: float, half: float, color: Color) -> void:
	const SIDES := 8
	for index in range(SIDES):
		var a := TAU * index / SIDES
		var b := TAU * (index + 1) / SIDES
		var ra := (side * cos(a) + up * sin(a)) * radius
		var rb := (side * cos(b) + up * sin(b)) * radius
		_quad(at - way * half + rb, at + way * half + rb, at + way * half + ra, at - way * half + ra, color)


func _pillar(x: float, z: float, tall: float, width: float) -> void:
	_box(Vector3(x, 0.22, z), Vector3(width * 1.9, 0.44, width * 1.9), DARK.lightened(0.15))
	_box(Vector3(x, 0.52, z), Vector3(width * 1.45, 0.16, width * 1.45), RUST)
	_box(Vector3(x, tall * 0.5 + 0.5, z), Vector3(width, tall, width), STEEL)
	for index in range(int(tall / 1.6)):
		_box(Vector3(x, 1.5 + index * 1.6, z), Vector3(width * 1.18, 0.1, width * 1.18), STEEL.darkened(0.3))
	_box(Vector3(x + width * 0.62, tall * 0.45, z + width * 0.4), Vector3(0.07, tall * 0.8, 0.07), DARK)


func _cable(from: Vector3, to: Vector3, sag: float) -> void:
	const PARTS := 12
	var last := from
	for index in range(1, PARTS + 1):
		var s := float(index) / PARTS
		var next := from.lerp(to, s) - Vector3(0, sag * 4.0 * s * (1.0 - s), 0)
		_pipe(last, next, 0.035, DARK.darkened(0.4))
		last = next


func _rail(x0: float, x1: float, z: float, tall: float) -> void:
	_pipe(Vector3(x0, tall, z), Vector3(x1, tall, z), 0.045, STEEL)
	_pipe(Vector3(x0, tall * 0.55, z), Vector3(x1, tall * 0.55, z), 0.03, STEEL.darkened(0.2))
	var count := maxi(2, int((x1 - x0) / 1.7))
	for index in range(count + 1):
		var x := lerpf(x0, x1, float(index) / count)
		_box(Vector3(x, tall * 0.5, z), Vector3(0.08, tall, 0.08), RUST)
		_box(Vector3(x, 0.05, z), Vector3(0.24, 0.1, 0.24), DARK)


func _curb(z: float) -> void:
	for index in range(9):
		var x := -10.4 + index * 2.6
		_box(Vector3(x, 0.09, z - 0.1), Vector3(2.52, 0.18 + 0.03 * (index % 3), 0.42), STEEL.darkened(0.15 + 0.06 * (index % 2)))
	_box(Vector3(0, 0.02, z - 1.4), Vector3(WIDE, 0.05, 2.3), DARK.darkened(0.2))


func _hazard(z: float) -> void:
	for index in range(26):
		_box(Vector3(-10.0 + index * 0.8, 0.1, z), Vector3(0.78, 0.2, 0.26), Color(0.75, 0.56, 0.1) if index % 2 == 0 else Color(0.12, 0.12, 0.12))
	_box(Vector3(0, 0.02, z - 1.4), Vector3(WIDE, 0.05, 2.3), DARK.darkened(0.2))


func _circus_ring() -> void:
	const PARTS := 28
	for index in range(PARTS):
		var a := lerpf(0.06, PI - 0.06, float(index) / (PARTS - 1))
		var at := Vector3(cos(a) * 8.9, 0.14, -1.5 - sin(a) * 1.5)
		_box(at, Vector3(1.0, 0.28, 0.34), Color(0.36, 0.1, 0.1) if index % 2 == 0 else Color(0.5, 0.48, 0.44))


## A loose piece in the same painted metal: `shape` receives this set and calls
## box() and drum() on it, around the origin. The caller places the result.
func solid(shape: Callable) -> MeshInstance3D:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	shape.call(self)
	var material := _skin(SOLID)
	material.set_shader_parameter("paint", picture(METAL))
	light(material)
	var part := _show(_tool.commit(), Vector3.ZERO, material)
	_tool = null
	return part


func box(at: Vector3, size: Vector3, color: Color) -> void:
	_box(at, size, color)


## Upright cylinder with a lid.
func drum(at: Vector3, radius: float, tall: float, color: Color, glow := false) -> void:
	var c := color
	c.a = 0.0 if glow else 1.0
	const SIDES := 12
	var h := Vector3(0, tall * 0.5, 0)
	for index in range(SIDES):
		var a := TAU * index / SIDES
		var b := TAU * (index + 1) / SIDES
		var ra := Vector3(cos(a), 0, sin(a)) * radius
		var rb := Vector3(cos(b), 0, sin(b)) * radius
		_quad(at + rb + h, at + ra + h, at + ra - h, at + rb - h, c)
		_quad(at + h, at + h, at + ra + h, at + rb + h, c.lightened(0.1) if not glow else c)


## A leaf or petal: a folded kite from `from` to `to`, seen from both sides.
func blade(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	var c := color
	c.a = 1.0
	var middle := from.lerp(to, 0.55) + Vector3(0, 0.1, 0)
	var side := (to - from).cross(Vector3.UP)
	side = (side.normalized() if side.length() > 0.01 else Vector3.RIGHT) * wide * 0.5
	for way: float in [1.0, -1.0]:
		_quad(from, middle + side * way, to, middle, c if way > 0.0 else c.darkened(0.25))
		_quad(from, middle, to, middle + side * way, c if way > 0.0 else c.darkened(0.25))


# --- props --------------------------------------------------------------------------

func _build_props() -> void:
	var path := ROOT + str(row.props) + ".webp"
	if not ResourceLoader.exists(path): return
	var sheet := picture(path)
	_cells = _read_cells(ROOT + str(row.props) + ".json")
	for place: Array in row.place: _card(sheet, int(place[0]), float(place[1]), float(place[2]), float(place[3]))
	for place: Array in row.front: _silhouette(sheet, int(place[0]), float(place[1]), float(place[2]))


func _read_cells(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _cell(sheet: Texture2D, index: int) -> Rect2:
	var cells: Array = _cells.get("cells", [])
	if index >= cells.size(): return Rect2(0, 0, 1, 1)
	var r: Array = cells[index]
	var size := sheet.get_size()
	return Rect2(float(r[0]) / size.x, float(r[1]) / size.y, float(r[2]) / size.x, float(r[3]) / size.y)


func _card(sheet: Texture2D, index: int, x: float, z: float, tall: float) -> void:
	var cell := _cell(sheet, index)
	var shape := cell.size * sheet.get_size()
	var quad := QuadMesh.new()
	quad.size = Vector2(tall * shape.x / shape.y, tall * 1.064)
	quad.center_offset = Vector3(0, quad.size.y * 0.5, 0)
	var material := _skin(CARD)
	material.set_shader_parameter("paint", sheet)
	material.set_shader_parameter("cell", Vector4(cell.position.x, cell.position.y, cell.size.x, cell.size.y))
	light(material)
	_show(quad, Vector3(x, -0.03, z), material)


func _silhouette(sheet: Texture2D, index: int, x: float, tall: float) -> void:
	var cell := _cell(sheet, index)
	var shape := cell.size * sheet.get_size()
	var quad := QuadMesh.new()
	quad.size = Vector2(tall * shape.x / shape.y, tall)
	var material := _skin(FRONT, false)
	material.render_priority = 20
	material.set_shader_parameter("paint", sheet)
	material.set_shader_parameter("cell", Vector4(cell.position.x, cell.position.y, cell.size.x, cell.size.y))
	material.set_shader_parameter("ink", Color(str(row.ink)) if row.has("ink") else Color(str(row.low)).darkened(0.45))
	_show(quad, Vector3(x, tall * 0.5 - 1.6, 6.2), material)


func _build_mist() -> void:
	for layer: Array in [[Vector3(0, 1.3, -4.6), Vector2(WIDE, 4.6), 0.34, 0], [Vector3(0, 0.75, -2.5), Vector2(WIDE, 2.2), 0.2, 3], [Vector3(0, 0.2, 3.4), Vector2(WIDE, 1.8), 0.16, 12]]:
		var quad := QuadMesh.new()
		quad.size = layer[1]
		var material := _skin(MIST, false, true)
		material.render_priority = layer[3]
		material.set_shader_parameter("color", Color(str(row.haze)).lightened(0.22))
		material.set_shader_parameter("strength", float(layer[2]) * float(row.get("mist", 1.0)))
		_show(quad, layer[0], material).name = "Mist"
	var key: Array = row.key
	var shaft := QuadMesh.new()
	shaft.size = Vector2(8.0, 9.5)
	var beam := _skin(MIST, false, true)
	beam.render_priority = 4
	beam.set_shader_parameter("shaft", true)
	beam.set_shader_parameter("color", Color(str(key[0])))
	beam.set_shader_parameter("strength", 0.2 * float(key[1]) * float(row.get("shaft", 1.0)))
	var travel: Vector3 = key[2]
	var part := _show(shaft, Vector3(float(key[3][0]) - travel.x * 3.2, 4.3, -1.9), beam)
	part.name = "Shaft"
	part.rotation.z = atan2(travel.x, -travel.y) * 0.8


func set_house(level: float) -> void:
	house = level
	set_all(&"house", level)
	for material: ShaderMaterial in clocked:
		if material.shader == MIST: material.set_shader_parameter("house", level)
