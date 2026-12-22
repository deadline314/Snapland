extends MultiMeshInstance3D
## Every spark, scrap, paper and dust puff of a fight in one draw call. A burst
## writes a few instances into a ring buffer and the shader flies them.

enum Kind { SPARK, SCRAP, PAPER, DUST, STAR }
const SHADER = preload("res://game/combat/stage/bits.gdshader")

var budget := 1.0
var _next := 0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
var _skin := ShaderMaterial.new()


func _init(capacity := 420) -> void:
	_rng.seed = 90210
	var mesh := QuadMesh.new()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = capacity
	# Unborn bits: life 0 keeps them out of sight.
	for index in range(capacity): multimesh.set_instance_custom_data(index, Color(-99, 0, 0, 0))
	multimesh.custom_aabb = AABB(Vector3(-14, -2, -7), Vector3(28, 16, 18))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skin.shader = SHADER
	_skin.render_priority = 6
	material_override = _skin


func material() -> ShaderMaterial:
	return _skin


func advance(clock: float) -> void:
	_clock = clock
	_skin.set_shader_parameter("clock", clock)


func one(kind: Kind, at: Vector3, vel: Vector3, color: Color, size: float, life: float, gravity := 0.0, spin := 0.0, drag := 0.0, stretch := 0.0) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis(vel, Vector3(size, gravity, spin), Vector3(kind, drag, stretch)), at))
	multimesh.set_instance_color(_next, color)
	multimesh.set_instance_custom_data(_next, Color(_clock, life, 0.03, _rng.randf()))
	_next = (_next + 1) % multimesh.instance_count


func _count(wanted: int) -> int:
	return maxi(1, roundi(wanted * budget))


func sparks(at: Vector3, way: float, count: int, color: Color, speed := 9.0) -> void:
	for index in range(_count(count)):
		var angle := _rng.randf_range(-1.1, 1.3)
		var pace := speed * _rng.randf_range(0.35, 1.25)
		one(Kind.SPARK, at, Vector3(cos(angle) * way * pace, sin(angle) * pace, _rng.randf_range(-2, 2)), color, _rng.randf_range(0.05, 0.11), _rng.randf_range(0.16, 0.42), 16.0, 0.0, 2.5, 0.34)


func scrap(at: Vector3, way: float, count: int, color: Color, speed := 5.0) -> void:
	for index in range(_count(count)):
		var vel := Vector3(way * _rng.randf_range(0.1, 1.2) * speed + _rng.randf_range(-1.5, 1.5), _rng.randf_range(1.5, 1.1 * speed), _rng.randf_range(-2.0, 2.0))
		one(Kind.SCRAP, at, vel, color.lerp(Color("#2a2f33"), _rng.randf() * 0.7), _rng.randf_range(0.05, 0.13), _rng.randf_range(0.9, 1.9), 15.0, _rng.randf_range(-14, 14), 0.6)


func papers(at: Vector3, count: int, tint := Color("#e6dfca")) -> void:
	for index in range(_count(count)):
		var vel := Vector3(_rng.randf_range(-2.4, 2.4), _rng.randf_range(1.6, 4.6), _rng.randf_range(-1.4, 1.4))
		one(Kind.PAPER, at + Vector3(0, _rng.randf_range(-0.4, 0.4), 0), vel, tint.darkened(_rng.randf() * 0.25), _rng.randf_range(0.09, 0.17), _rng.randf_range(1.6, 2.8), 2.0, _rng.randf_range(-3, 3), 1.6)


func dust(at: Vector3, count: int, spread := 1.2, color := Color(0.42, 0.45, 0.48, 0.5)) -> void:
	for index in range(_count(count)):
		var vel := Vector3(_rng.randf_range(-spread, spread) * 2.0, _rng.randf_range(0.1, 0.9), _rng.randf_range(-0.5, 0.5))
		one(Kind.DUST, at + Vector3(0, 0.08, 0.1), vel, color, _rng.randf_range(0.3, 0.62), _rng.randf_range(0.3, 0.6), -0.4, 0.0, 3.0)


func star(at: Vector3, color: Color, size: float, life := 0.13) -> void:
	one(Kind.STAR, at + Vector3(0, 0, 0.3), Vector3.ZERO, color, size, life, 0.0, 0.0, 0.0)
