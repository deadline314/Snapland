extends Node3D
## Firework shells for a film, seen from far away: each climbs and opens where the
## film says. The sparks and their trails are drawn by firework_spark.gdshader; this
## only counts the seconds and lets the bursts light the sky.
const SPARK := preload("res://game/world/firework_spark.gdshader")
const SLOTS := 6
const RISE_SECONDS := 0.85
## The share of its way a shell has climbed when it opens (the shader's own easing).
const CLIMBED := 0.944
## What each kind looks like: sparks, reach in metres, fall, seconds alight and of trail.
const KINDS := {
	"peony": {"sparks": 110, "reach": 7.2, "drop": 1.0, "burn": 1.9, "trail": 0.2},
	"ring": {"sparks": 54, "reach": 6.4, "drop": 0.8, "burn": 1.7, "trail": 0.14},
	"willow": {"sparks": 84, "reach": 6.2, "drop": 1.9, "burn": 2.8, "trail": 0.55},
}
const WIDTH := 0.26
const WIDE_OPEN := 0.45
const FLASH := 0.3

var world: Node3D
var _reduced := false
var _shells: Array[Dictionary] = []
var _strip: QuadMesh
var _material: ShaderMaterial
var _rocket_mesh: MultiMesh
var _air := {"amount": 0.0, "flash": 0.0}
var _flash := 0.0


func open(owner_world: Node3D, reduced: bool) -> void:
	name = "FilmFireworks"
	world = owner_world
	_reduced = reduced
	_strip = QuadMesh.new()
	_strip.size = Vector2.ONE
	_material = ShaderMaterial.new()
	_material.shader = SPARK
	_rocket_mesh = _batch(PackedVector3Array([Vector3.UP]))


## One shell opening at `apex` (world metres); false while every slot is burning.
func shoot(apex: Vector3, rise: float, colour: Color, kind: String) -> bool:
	if _shells.size() >= SLOTS: return false
	var look: Dictionary = KINDS.get(kind, KINDS.peony)
	var burst := _show(_batch(_ways(int(look.sparks), kind)), colour, look)
	burst.position = to_local(apex)
	# The shell on its way up is one spark flying straight up from below.
	var rocket := _show(_rocket_mesh, Color("#ffd9a0"), {"reach": rise / CLIMBED, "drop": 0.0, "burn": RISE_SECONDS * 4.0, "trail": 0.16})
	rocket.position = burst.position - Vector3(0, rise, 0)
	_shells.append({"age": -RISE_SECONDS, "burst": burst, "rocket": rocket, "burn": float(look.burn)})
	return true


func burn(delta: float) -> void:
	var brightest := 0.0
	for shell: Dictionary in _shells.duplicate():
		shell.age += delta
		# A still picture shows the shell wide open.
		var age := WIDE_OPEN if _reduced else float(shell.age)
		shell.burst.set_instance_shader_parameter("age", age)
		shell.rocket.set_instance_shader_parameter("age", age + RISE_SECONDS if age < 0.0 else -10.0)
		if age >= 0.0: brightest = maxf(brightest, 1.0 - smoothstep(0.0, 0.7, age))
		if float(shell.age) > float(shell.burn): _drop(shell)
	_light(0.0 if _reduced else brightest * FLASH)


## Give the sky back.
func close() -> void:
	_light(0.0)
	queue_free()


## A burst for a moment lights everything under it.
func _light(share: float) -> void:
	if not is_instance_valid(world) or absf(share - _flash) < 0.01 and (share > 0.0 or _flash == 0.0): return
	_flash = share
	_air["flash"] = share
	world.set_event_air(_air if share > 0.0 else {})


func _drop(shell: Dictionary) -> void:
	shell.burst.queue_free()
	shell.rocket.queue_free()
	_shells.erase(shell)


func _show(batch: MultiMesh, colour: Color, look: Dictionary) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = batch
	made.material_override = _material
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	made.set_instance_shader_parameter("colour", colour)
	for key: String in ["reach", "drop", "burn", "trail"]: made.set_instance_shader_parameter(key, float(look[key]))
	made.set_instance_shader_parameter("width", WIDTH)
	made.set_instance_shader_parameter("age", -10.0)
	return made


func _batch(ways: PackedVector3Array) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_custom_data = true
	made.mesh = _strip
	made.instance_count = ways.size()
	made.custom_aabb = AABB(Vector3.ONE * -16.0, Vector3.ONE * 32.0)
	for index in ways.size():
		made.set_instance_transform(index, Transform3D.IDENTITY)
		made.set_instance_custom_data(index, Color(ways[index].x, ways[index].y, ways[index].z, fposmod(index * 0.618034, 1.0)))
	return made


## Which way every spark flies: evenly over a ball, or round a ring facing the lens.
func _ways(count: int, kind: String) -> PackedVector3Array:
	var ways := PackedVector3Array()
	var facing: Basis = (world.view_lens() as Camera3D).global_basis
	for index in count:
		if kind == "ring":
			var angle := TAU * index / count
			ways.append(facing.x * cos(angle) + facing.y * sin(angle))
			continue
		var y := 1.0 - 2.0 * (index + 0.5) / count
		var turn := index * 2.39996
		ways.append(Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y)) * (0.78 + 0.22 * fposmod(index * 0.381966, 1.0)))
	return ways
