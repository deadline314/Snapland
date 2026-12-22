extends Node3D
## Takes a machine apart: the last drawn cell is cut into tiles by one mesh and
## the shader throws them. Three can be in the air at once.

const SHADER = preload("res://game/combat/stage/shatter.gdshader")
const TILES := Vector2i(12, 14)
const LIFE := 1.15

class Wreck extends RefCounted:
	var node: MeshInstance3D
	var skin: ShaderMaterial
	var age := 99.0

static var _mesh: ArrayMesh
var _pool: Array[Wreck] = []
var _next := 0


func _init() -> void:
	for index in range(3):
		var wreck := Wreck.new()
		wreck.node = MeshInstance3D.new()
		wreck.node.mesh = _tiles()
		wreck.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wreck.skin = ShaderMaterial.new()
		wreck.skin.shader = SHADER
		wreck.node.material_override = wreck.skin
		wreck.node.hide()
		add_child(wreck.node)
		_pool.append(wreck)


static func _tiles() -> ArrayMesh:
	if _mesh != null: return _mesh
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var places := PackedVector2Array()
	var centres := PackedFloat32Array()
	var size := Vector2(1.0 / TILES.x, 1.0 / TILES.y)
	for y in range(TILES.y):
		for x in range(TILES.x):
			var centre := Vector2((x + 0.5) * size.x, (y + 0.5) * size.y)
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var uv := centre + corner * size * 0.5
				points.append(Vector3(uv.x - 0.5, 1.0 - uv.y, 0))
				uvs.append(uv)
				places.append(centre)
				centres.append_array([centre.x - 0.5, 1.0 - centre.y, 0.0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = places
	arrays[Mesh.ARRAY_CUSTOM0] = centres
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_mesh.custom_aabb = AABB(Vector3(-6, -1, -4), Vector3(12, 9, 8))
	return _mesh


## `view` is the fighter's view at the moment it comes apart.
func burst(view: Node3D, way: float, paper: bool, light: Color) -> void:
	var wreck := _pool[_next]
	_next = (_next + 1) % _pool.size()
	wreck.age = 0.0
	wreck.node.position = view.body.position
	wreck.skin.set_shader_parameter("size", Vector2(view.body.scale.x, view.body.scale.y))
	wreck.skin.set_shader_parameter("sheet", view.sheet.texture)
	wreck.skin.set_shader_parameter("cell", view.skin.get_shader_parameter("cell"))
	wreck.skin.set_shader_parameter("flip", view.skin.get_shader_parameter("flip"))
	wreck.skin.set_shader_parameter("push", Vector3(way * 4.2, 5.2, 0.0))
	wreck.skin.set_shader_parameter("paper", 1.0 if paper else 0.0)
	wreck.skin.set_shader_parameter("light", light)
	wreck.skin.set_shader_parameter("t", 0.0)
	wreck.node.show()


func advance(delta: float) -> void:
	for wreck in _pool:
		if wreck.age > LIFE:
			if wreck.node.visible: wreck.node.hide()
			continue
		wreck.age += delta
		wreck.skin.set_shader_parameter("t", wreck.age)
