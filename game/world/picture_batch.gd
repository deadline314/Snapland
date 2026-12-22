extends RefCounted
## Many pictures cut from one sheet, drawn as a single multimesh. Used two ways:
## cardboard and canvas cut-outs that take the light of the place (CUTOUT), and
## lit panes such as monitors, console screens and one-way windows (MONITOR).
## The sheet's crops live in a JSON beside it (see tools/art/pack_sheet.py).

const Kit := preload("res://game/world/scenery_kit.gd")
const CUTOUT := preload("res://game/world/picture_cutout.gdshader")
const MONITOR := preload("res://game/world/monitor_bank.gdshader")

static var _sheets: Dictionary = {}

var material: ShaderMaterial
var _kit: Kit
var _crops: Dictionary = {}
var _size := Vector2.ONE
var _transforms: Array[Transform3D] = []
var _paints: Array[Color] = []
var _rects: Array[Color] = []


## `sheet` is a path without extension, or empty for monitors that only draw
## their own content.
func _init(kit: Kit, sheet: String, shader: Shader) -> void:
	_kit = kit
	material = ShaderMaterial.new()
	material.shader = shader
	var record := _open(sheet)
	if not record.is_empty():
		_crops = record.crops
		_size = record.size
		material.set_shader_parameter("sheet", record.texture)
	kit.world.component_motion.register_shader(material)


static func _open(sheet: String) -> Dictionary:
	if sheet.is_empty(): return {}
	if _sheets.has(sheet): return _sheets[sheet]
	var record := {}
	var art := load(sheet + ".png") as Texture2D if ResourceLoader.exists(sheet + ".png") else null
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(sheet + ".json")) if FileAccess.file_exists(sheet + ".json") else null
	if art == null or not rows is Dictionary:
		push_warning("Picture sheet %s is missing; its pieces are left out." % sheet)
	else:
		record = {"texture": art, "size": Vector2(art.get_size()), "crops": rows}
	_sheets[sheet] = record
	return record


func has(key: String) -> bool:
	return _crops.has(key)


## Width over height of a piece.
func aspect(key: String) -> float:
	var crop: Array = _crops.get(key, [0, 0, 1, 1])
	return float(crop[2]) / float(crop[3])


## Texture rectangle of a piece as x, y, width, height in 0..1.
func rect(key: String) -> Color:
	var crop: Array = _crops[key]
	return Color(float(crop[0]) / _size.x, float(crop[1]) / _size.y, float(crop[2]) / _size.x, float(crop[3]) / _size.y)


## A piece standing on the ground, bottom centre at `ground`.
func stand(key: String, ground: Vector3, height: float, yaw := 0.0, paint := Color.WHITE, width := 0.0) -> void:
	if not has(key): return
	if width <= 0.0: width = height * aspect(key)
	var turn := Basis(Vector3.UP, yaw)
	_put(ground + Vector3(0, height * 0.5, 0), Vector2(width, height), turn, paint.srgb_to_linear(), rect(key))


## A lit pane. With a `key` it shows that picture; without one it draws a feed of
## its own, and `feed` 0..1 picks which.
func pane(center: Vector3, size: Vector2, turn: Basis, paint: Color, feed := 0.0, key := "") -> void:
	_put(center, size, turn, Color(paint.srgb_to_linear(), feed), rect(key) if has(key) else Color(0, 0, 0, 0))


func _put(center: Vector3, size: Vector2, turn: Basis, paint: Color, crop: Color) -> void:
	_transforms.append(Transform3D(turn * Basis.from_scale(Vector3(size.x, size.y, 1.0)), center))
	_paints.append(paint)
	_rects.append(crop)


func finish(label: String) -> MultiMeshInstance3D:
	if _transforms.is_empty(): return null
	var drawn := multi(_kit.world, QuadMesh.new(), _transforms, _paints, _rects, material, label)
	if material.shader == MONITOR:
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_kit.world.material_cache["pictures:%s" % label] = material
	return drawn


## Instances of `mesh` with a colour and four free numbers each.
static func multi(world: Node3D, mesh: Mesh, transforms: Array[Transform3D], paints: Array[Color], customs: Array[Color], paint: Material, label: String) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for index in transforms.size():
		batch.set_instance_transform(index, transforms[index])
		batch.set_instance_color(index, paints[index])
		batch.set_instance_custom_data(index, customs[index])
	var drawn := MultiMeshInstance3D.new()
	drawn.name = label
	drawn.multimesh = batch
	drawn.material_override = paint
	world.add_child(drawn)
	world.mesh_count += 1
	return drawn


## One piece as a mesh of its own, for things that move. Its origin sits at
## `pivot`, a point of the piece in 0..1 from its bottom left.
func piece(key: String, height: float, pivot := Vector2(0.5, 0.0), paint := Color.WHITE) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not has(key): return mesh
	var crop := rect(key)
	var size := Vector2(height * aspect(key), height)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
		tool.set_color(Color(paint.srgb_to_linear(), 0.0))
		tool.set_normal(Vector3.BACK)
		tool.set_uv(Vector2(crop.r + corner.x * crop.b, crop.g + (1.0 - corner.y) * crop.a))
		tool.add_vertex(Vector3((corner.x - pivot.x) * size.x, (corner.y - pivot.y) * size.y, 0.0))
	return tool.commit(mesh)
