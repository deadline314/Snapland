extends Node3D
## Ribbon arcs behind blades. Each swing shape is a small mesh built once; a
## handful of players are reused, so swinging never allocates.

const SHADER = preload("res://game/combat/stage/trail.gdshader")
const SEGMENTS := 40
## centre x/y, inner and outer radius, from/to angle in degrees (0 forward, 90 up),
## tilt round the travel axis (90 = flat over the ground), first tick, last tick, fade ticks.
const ARCS := {
	"light1": [0.35, 1.05, 0.55, 1.6, 118.0, -48.0, 24.0, 3, 8, 7],
	"light2": [0.35, 1.1, 0.6, 1.7, -165.0, 28.0, 66.0, 3, 8, 7],
	"light3": [0.45, 1.1, 0.7, 2.1, 172.0, -52.0, 40.0, 5, 11, 9],
	"sweep": [0.0, 0.95, 0.9, 2.6, 200.0, -170.0, 76.0, 4, 12, 9],
	"heavy": [0.4, 1.15, 0.6, 2.15, 150.0, -64.0, 14.0, 6, 12, 10],
	"breaker": [0.4, 1.1, 0.4, 2.1, 128.0, -30.0, 6.0, 6, 12, 10],
	"launcher": [0.4, 1.0, 0.6, 2.1, -78.0, 122.0, 12.0, 4, 11, 10],
	"charge": [0.5, 1.05, 0.7, 3.0, 188.0, -64.0, 58.0, 2, 9, 12],
	"dash_slash": [-0.9, 0.95, 0.9, 2.5, -200.0, 6.0, 80.0, 1, 11, 10],
	"air_light1": [0.35, 0.9, 0.5, 1.7, 130.0, -50.0, 30.0, 2, 7, 7],
	"air_light2": [0.35, 0.9, 0.5, 1.7, -150.0, 40.0, 58.0, 2, 7, 7],
	"air_light3": [0.35, 1.0, 0.6, 1.9, -90.0, 110.0, 20.0, 3, 8, 8],
	"slam": [0.2, 1.4, 0.4, 2.0, 160.0, -80.0, 8.0, 5, 11, 10],
	"wall_kick": [0.2, 0.8, 0.5, 1.8, 40.0, -160.0, 20.0, 1, 9, 8],
	"foe": [0.4, 1.0, 0.6, 1.75, 110.0, -45.0, 30.0, 0, 6, 8],
	"foe_wide": [0.4, 1.2, 0.8, 2.6, 160.0, -60.0, 44.0, 0, 7, 10],
}

class Ribbon extends RefCounted:
	var node: MeshInstance3D
	var skin: ShaderMaterial
	var age := 99.0
	var grow := 0.1
	var fade := 0.12
	var delay := 0.0
	var follow: Node3D
	var actor: RefCounted
	var offset := Vector3.ZERO
	var power := 1.0

static var _meshes: Dictionary = {}
var _pool: Array[Ribbon] = []
var _next := 0


func _init(count := 6) -> void:
	for index in range(count):
		var ribbon := Ribbon.new()
		ribbon.node = MeshInstance3D.new()
		ribbon.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ribbon.skin = ShaderMaterial.new()
		ribbon.skin.shader = SHADER
		ribbon.skin.render_priority = 5
		ribbon.node.material_override = ribbon.skin
		ribbon.node.hide()
		add_child(ribbon.node)
		_pool.append(ribbon)


static func mesh_for(id: String) -> ArrayMesh:
	if _meshes.has(id): return _meshes[id]
	var arc: Array = ARCS[id]
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index_list := PackedInt32Array()
	var tilt := deg_to_rad(float(arc[6]))
	for step in range(SEGMENTS + 1):
		var u := float(step) / SEGMENTS
		var angle := deg_to_rad(lerpf(float(arc[4]), float(arc[5]), u))
		for edge in range(2):
			var radius: float = arc[2 + edge]
			var flat := Vector3(cos(angle) * radius, sin(angle) * radius, 0.0)
			# Tilting toward the viewer turns a wheel into a sweep.
			# Only a sweep flat over the ground goes round behind the body; any other
			# stays in front, or the floor and whoever is hit would cut it in two.
			var depth := -flat.y * sin(tilt)
			points.append(Vector3(flat.x, flat.y * cos(tilt), depth if tilt > 1.2 else maxf(depth, 0.0)))
			uvs.append(Vector2(u, edge))
	for step in range(SEGMENTS):
		var a := step * 2
		index_list.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index_list
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-3.5, -3.5, -3.5), Vector3(7, 7, 7))
	_meshes[id] = mesh
	return mesh


func swing(id: String, actor: RefCounted, glow: Color, power := 1.0, scale_by := 1.0) -> void:
	if not ARCS.has(id): return
	var arc: Array = ARCS[id]
	var ribbon := _pool[_next]
	_next = (_next + 1) % _pool.size()
	ribbon.node.mesh = mesh_for(id)
	ribbon.actor = actor
	ribbon.offset = Vector3(arc[0], arc[1], 0.12)
	ribbon.node.scale = Vector3(float(actor.facing) * scale_by, scale_by, 1.0)
	ribbon.delay = float(arc[7]) / 60.0
	ribbon.grow = float(int(arc[8]) - int(arc[7])) / 60.0
	ribbon.fade = float(arc[9]) / 60.0
	ribbon.age = -ribbon.delay
	ribbon.power = power
	ribbon.skin.set_shader_parameter("glow", glow)
	ribbon.skin.set_shader_parameter("core", glow.lerp(Color.WHITE, 0.82))
	ribbon.node.hide()


func advance(delta: float, alpha: float) -> void:
	for ribbon in _pool:
		if ribbon.age > ribbon.grow + ribbon.fade:
			ribbon.node.hide()
			continue
		# The ribbon freezes with its owner's hitstop: that is the crunch.
		if ribbon.actor != null and ribbon.actor.stop > 0 and ribbon.age > 0.0: delta = delta * 0.12
		ribbon.age += delta
		if ribbon.age < 0.0: continue
		ribbon.node.show()
		if ribbon.actor != null and ribbon.age < ribbon.grow:
			var at: Vector3 = ribbon.actor.last.lerp(ribbon.actor.pos, alpha)
			ribbon.node.position = at + Vector3(ribbon.offset.x * signf(ribbon.node.scale.x), ribbon.offset.y, ribbon.offset.z)
		var head := clampf(ribbon.age / ribbon.grow, 0.0, 1.0)
		var tail := clampf((ribbon.age - ribbon.grow * 0.35) / (ribbon.grow * 0.65 + ribbon.fade), 0.0, 1.0)
		ribbon.skin.set_shader_parameter("head", head)
		ribbon.skin.set_shader_parameter("tail", tail * tail)
		ribbon.skin.set_shader_parameter("power", ribbon.power * (1.0 - clampf((ribbon.age - ribbon.grow) / ribbon.fade, 0.0, 1.0) * 0.6))


func clear() -> void:
	for ribbon in _pool:
		ribbon.age = 99.0
		ribbon.actor = null
		ribbon.node.hide()
