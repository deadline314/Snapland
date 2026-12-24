extends "res://game/rides/ride_front.gd"
## The sticker wall beside the plaza, with a machine next to it. Whatever the
## player prints goes up here: an empty board on the first day, covered in their
## own pictures by the end.
const Fun := preload("res://game/photo/booth_fun.gd")
const IslandLayout := preload("res://game/world/island_layout.gd")
const WALL := preload("res://assets/ui/photo/board.webp")
const COLUMNS := 9
const ROWS := 3
const CELL := Vector2i(72, 90)
const WIDE := 5.4
const TALL := 2.5
const FOOT := 0.75
## Where the odd guests of the prints wait, along the foot of the wall.
const GUEST_Z := 0.66
const GUEST_FROM := -1.6
const GUEST_STEP := 0.7

var _atlas: Image
var _sheet: ImageTexture
var _waiting: Array = []
## Odd guest -> its figure.
var _guests: Dictionary = {}
## The bulbs over the pictures; the machine beside them always has current.
var _lamps: Node3D


static func raise(world: Node3D) -> Node3D:
	var wall: Node3D = new()
	wall.name = "PrintWall"
	wall.position = Vector3(IslandLayout.PRINT_WALL.x, 0, IslandLayout.PRINT_WALL.y)
	world.add_child(wall)
	wall.assemble()
	wall.settle()
	var kit := Kit.new(world)
	kit.blocker(wall.position + Vector3(0, 1.4, 0.3), Vector3(WIDE + 0.5, 2.8, 1.3))
	kit.blocker(wall.position + wall.booth + Vector3(0, 1.4, -0.1), Vector3(2.0, 2.8, 1.2))
	world._point("booth:plaza", "拍貼機", wall.position + wall.booth + Vector3(0, 0.02, 1.2), 3.2)
	return wall


func _shape() -> void:
	power = 1.0
	heart = Vector3(0, 1.8, 0)
	reach = 6.0
	booth = Vector3(4.2, 0, 0.2)
	var wood := body(0.7, 0.0, 0.5, "planks")
	var paint := body(0.45, 0.12, 0.5)
	var timber := Color("#6d5238")
	var frame := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDE * 0.5 + 0.12)
		frame.box(Vector3(x, 1.75, 0), Vector3(0.24, 3.5, 0.26), timber)
		frame.box(Vector3(x, 0.1, 0), Vector3(0.5, 0.2, 0.7), timber.darkened(0.25))
	for y: float in [FOOT - 0.1, FOOT + TALL + 0.1]: frame.box(Vector3(0, y, 0.02), Vector3(WIDE + 0.46, 0.2, 0.24), timber.darkened(0.1))
	frame.box(Vector3(0, FOOT + TALL * 0.5, -0.1), Vector3(WIDE, TALL, 0.08), timber.darkened(0.45))
	# A little shingled roof so the rain does not get at the pictures.
	for row in 3:
		for index in 16:
			var x := lerpf(-WIDE * 0.5 - 0.35, WIDE * 0.5 + 0.35, (index + 0.5) / 16.0)
			frame.box(Vector3(x, 3.62 - row * 0.09, 0.02 + row * 0.24), Vector3(0.38, 0.05, 0.32), Color("#5e2f2a").lightened(0.05 * ((index * 7 + row * 5) % 4)), Basis(Vector3.RIGHT, 0.36))
	part("Frame", frame, wood)
	_lamps = Node3D.new()
	_lamps.name = "Lamps"
	add_child(_lamps)
	var fittings := Kit.Sculpt.new()
	for index in 4:
		var x := lerpf(-WIDE * 0.5 + 0.6, WIDE * 0.5 - 0.6, index / 3.0)
		pipe(fittings, Vector3(x, 3.3, 0.1), Vector3(x, 3.42, 0.72), 0.025, Color("#b98f45"), 6)
		fittings.tube(Vector3(x, 3.36, 0.74), 0.17, 0.06, 0.16, Color("#2f6f75"), 12)
		bulb(_lamps, Vector3(x, 3.26, 0.76), WARM, index * 0.2, 0.9)
	bulb_line(_lamps, Vector3(-WIDE * 0.5, FOOT - 0.1, 0.18), Vector3(WIDE * 0.5, FOOT - 0.1, 0.18), 18, WARM, 0.22, 2.0)
	_machine(fittings)
	part("Fittings", fittings, paint)
	# The blue cloth, cut from the painted notice board where nothing hangs yet.
	_quads("Cloth", [[Vector3(0, FOOT + TALL * 0.5, -0.05), Vector2(WIDE, TALL), 0.0, Rect2(0.36, 0.3, 0.3, 0.3)]], WALL)
	_atlas = Image.create(CELL.x * COLUMNS, CELL.y * ROWS, false, Image.FORMAT_RGBA8)
	_sheet = ImageTexture.create_from_image(_atlas)
	var slips := []
	for index in COLUMNS * ROWS:
		var column := index % COLUMNS
		var row := index / COLUMNS
		var at := Vector3(lerpf(-WIDE * 0.5, WIDE * 0.5, (column + 0.5) / COLUMNS), FOOT + TALL - TALL * (row + 0.5) / ROWS, 0.0 + 0.004 * (index % 3))
		at += Vector3(0.03 * sin(index * 5.1), 0.03 * sin(index * 3.7), 0)
		slips.append([at, Vector2(0.6, 0.75), 0.09 * sin(index * 2.3), Rect2(float(column) / COLUMNS, float(row) / ROWS, 1.0 / COLUMNS, 1.0 / ROWS)])
	_quads("Slips", slips, _sheet)
	refresh()


func _quads(label_text: String, rows: Array, picture: Texture2D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Array in rows:
		var half: Vector2 = row[1] * 0.5
		var turn := Basis(Vector3.BACK, row[2])
		var uv: Rect2 = row[3]
		var corners := [
			[Vector3(-half.x, half.y, 0), uv.position], [Vector3(half.x, half.y, 0), Vector2(uv.end.x, uv.position.y)],
			[Vector3(half.x, -half.y, 0), uv.end], [Vector3(-half.x, -half.y, 0), Vector2(uv.position.x, uv.end.y)]]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(Vector3.BACK)
			tool.set_color(Color.WHITE)
			tool.set_uv(corners[corner][1])
			tool.add_vertex(row[0] + turn * corners[corner][0])
	var made := MeshInstance3D.new()
	made.name = label_text
	made.mesh = tool.commit()
	made.material_override = board(picture)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)


func set_lit(share: float, seconds := 0.0) -> void:
	_switch([(_lamps.get_node("Bulbs") as MultiMeshInstance3D).material_override], share, seconds)


func _save() -> Node:
	return get_node("/root/Progress")


## Put the newest prints up, one a frame so a full wall never costs a hitch.
func refresh() -> void:
	_waiting.clear()
	var room := COLUMNS * ROWS
	for index in range(maxi(0, _save().prints.size() - room), _save().prints.size()):
		_waiting.append([index % room, str(_save().prints[index].frame)])
	set_process(not _waiting.is_empty())
	_gather_guests()


## Whoever got in front of the lens stays by the wall as long as its print is kept.
func _gather_guests() -> void:
	var here := Fun.found(_save().prints)
	for id: String in _guests.keys():
		if id in here: continue
		_guests[id].queue_free()
		_guests.erase(id)
	var order: Array = Fun.table().get("extras", {}).keys()
	for id: String in here:
		if _guests.has(id) or not ResourceLoader.exists(Fun.PLACE_ART % id): continue
		var world: Node3D = get_parent()
		var figure := Node3D.new()
		figure.name = "OddGuest_" + id
		figure.position = Vector3(GUEST_FROM + GUEST_STEP * order.find(id), 0.02, GUEST_Z + 0.16 * (order.find(id) % 2))
		var sprite := Sprite3D.new()
		sprite.texture = load(Fun.PLACE_ART % id)
		sprite.pixel_size = float(Fun.extra(id).tall) / sprite.texture.get_height()
		sprite.offset = Vector2(0, sprite.texture.get_height() * 0.5)
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world._set_living_sprite_material(sprite, 1, order.find(id) * 0.9, 0.5, 0, false)
		figure.add_child(sprite)
		if not world.material_cache.has("actor_contact"): world._make_contact_shadow_material(true)
		var mark := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(sprite.texture.get_width() * sprite.pixel_size * 0.9, 0.34)
		mark.mesh = plane
		mark.material_override = world.material_cache.actor_contact
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.position.y = 0.02
		figure.add_child(mark)
		add_child(figure)
		_guests[id] = figure


func _process(_delta: float) -> void:
	if _waiting.is_empty():
		set_process(false)
		return
	var row: Array = _waiting.pop_back()
	if not FileAccess.file_exists(row[1]): return
	var picture := Image.load_from_file(row[1])
	if picture == null or picture.is_empty(): return
	picture.convert(Image.FORMAT_RGBA8)
	picture.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_atlas.blit_rect(picture, Rect2i(Vector2i.ZERO, CELL), Vector2i(int(row[0]) % COLUMNS, int(row[0]) / COLUMNS) * CELL)
	_sheet.update(_atlas)
