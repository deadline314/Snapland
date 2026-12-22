extends Node3D
## What the ground does under the hero's boots: a sound per surface, prints that
## fade, dust at a run and spray where water stands. `land()` is called once per
## planted foot; between steps nothing runs, and the node sleeps once the last
## mark has faded.

const Layout := preload("res://game/world/island_layout.gd")
const Shape := preload("res://game/world/island_shape.gd")
const Sites := preload("res://game/world/district_sites.gd")
const Sounds := preload("res://game/audio/combat_audio.gd")
const MARK_SHADER := preload("res://game/world/footfall_mark.gdshader")
const PUFF_SHADER := preload("res://game/world/footfall_puff.gdshader")
const GRIME := "res://assets/world/grime-v1.png"

const SOUNDS := {
	"stone": &"step_stone", "dirt": &"step_dirt", "sand": &"step_sand",
	"metal": &"step_metal", "wood": &"step_wood", "wet": &"step_wet",
}
## The floor most of a region is laid with.
const REGION_FLOORS := {
	"harbor": "metal", "nightmarket": "stone", "candy": "stone", "toy": "stone", "circus": "dirt",
	"cinema": "stone", "garden": "dirt", "hotel": "wood", "sky": "metal", "theatre": "wood",
}
const DUST := {"dirt": Color("#8f8a7e"), "sand": Color("#cdb98d")}
## Surfaces soft enough to keep a print; the rest only show one from a wet sole.
const PRINT_DEPTH := {"dirt": 0.5, "sand": 0.42}
const MARKS := 40
const PUFFS := 48
const PRINT_SECONDS := 7.0
const RING_SECONDS := 0.55
const DUST_SECONDS := 0.6
const DROP_SECONDS := 0.42
const WET_STEPS := 7
const FOOT_APART := 0.1
const LIFT := 0.014
## A lawn that is still watered gives no dust.
const KEPT_LAWN := 0.3
const RAIN_SOAKED := 0.45
## Above this the paving itself runs with water.
const RAIN_FLOODED := 0.75
enum Mark { PRINT, RING }
enum Puff { DUST, DROP }

## Spray and dust are motion; prints and sound are not.
var reduced_motion := false
## How soaked the island is right now, 0 to 1. The shower owns the real value.
var rain := 0.0
var _marks: MultiMesh
var _puffs: MultiMesh
var _mark_paint: ShaderMaterial
var _puff_paint: ShaderMaterial
var _next_mark := 0
var _next_puff := 0
var _now := 0.0
var _sleep_at := 0.0
var _wet_steps := 0
var _left := false
var _grime: Image
var _upkeep := Vector4(0, 0, 1e6, 2e6)
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	name = "Footfalls"
	top_level = true
	_mark_paint = _paint(MARK_SHADER)
	_puff_paint = _paint(PUFF_SHADER)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	_marks = _pool(flat, MARKS, _mark_paint)
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	_puffs = _pool(card, PUFFS, _puff_paint)
	var worn: Variant = ProjectSettings.get_setting("shader_globals/snapland_upkeep", {})
	if worn is Dictionary and worn.get("value") is Vector4: _upkeep = worn.value
	set_process(false)


## One boot meets the ground. `effort` is 0 at a careful walk and 1 at a run.
func land(at: Vector3, heading: Vector2, effort: float) -> void:
	if heading == Vector2.ZERO: return
	var ground := surface_at(at)
	var pooled := is_pooled(at, ground)
	_left = not _left
	var way := heading.normalized()
	var foot := at + Vector3(-way.y, 0, way.x) * (FOOT_APART if _left else -FOOT_APART)
	var sounds := Sounds.of(self)
	if sounds != null:
		sounds.play(SOUNDS["wet" if pooled else ground], -0.05 if _left else 0.05, lerpf(0.35, 1.0, effort))
	if pooled:
		_wet_steps = WET_STEPS
		_ring(foot)
		if not reduced_motion: _spray(foot, way, effort)
	elif PRINT_DEPTH.has(ground):
		_wet_steps = maxi(0, _wet_steps - 1)
		_print(foot, way, PRINT_DEPTH[ground])
		if not reduced_motion and effort > 0.4 and rain < RAIN_SOAKED and (ground == "sand" or _worn(at) > KEPT_LAWN): _dust(foot, way, DUST[ground])
	elif _wet_steps > 0:
		_print(foot, way, 0.5 * float(_wet_steps) / WET_STEPS)
		_wet_steps -= 1


## Clears every mark, for a cut to another place.
func clear() -> void:
	_wet_steps = 0
	for index in MARKS: _marks.set_instance_custom_data(index, Color(-100, 0, 1, 0))
	for index in PUFFS: _puffs.set_instance_custom_data(index, Color(-100, 0, 1, 0))
	_sleep_at = _now


## What the boots are on. Districts answer first, then the pier, decks and paths.
static func surface_at(at: Vector3) -> String:
	var spot := Vector2(at.x, at.z)
	var region := Sites.ruling(spot)
	if region != "": return REGION_FLOORS.get(region, "stone")
	if absf(spot.x) <= 2.5 and spot.y >= 14.8 and spot.y <= 27.5: return "metal"
	if spot.x >= -13.5 and spot.x <= -3.2 and spot.y >= 7.2 and spot.y <= 13.0: return "wood"
	if Layout.district_surface_y(spot) >= 0.0: return "stone"
	if Layout.PLAZA.has_point(spot) or Layout.STEM.has_point(spot) or Layout.on_path(spot): return "stone"
	return "dirt" if Shape.on_lawn(spot) else "sand"


## True where decay.gdshaderinc draws standing water: the same mask, the same line.
func is_pooled(at: Vector3, ground: String) -> bool:
	if rain >= RAIN_FLOODED and ground != "wood" and ground != "sand": return true
	if ground == "wood" or (ground == "metal" and Sites.ruling(Vector2(at.x, at.z)) == ""): return false
	var worn := _worn(at)
	if worn < 0.65: return false
	var spot := Vector2(at.x, at.z)
	# Open ground lays the mask at its own scale (grass.gdshader).
	if ground == "dirt": return _hollow(spot * 0.031) * smoothstep(0.32, 0.62, worn) >= 0.65
	return _hollow(spot * 0.057 + Vector2(0.37, 0.11)) * worn * (1.0 if ground == "stone" else 0.85) >= 0.65


func _worn(at: Vector3) -> float:
	return smoothstep(_upkeep.z, _upkeep.w, Vector2(at.x, at.z).distance_to(Vector2(_upkeep.x, _upkeep.y)))


func _hollow(uv: Vector2) -> float:
	if _grime == null:
		var art := load(GRIME) as Texture2D
		_grime = art.get_image() if art != null else null
		if _grime != null and _grime.is_compressed() and _grime.decompress() != OK: _grime = null
		if _grime == null:
			push_warning("Footfalls: %s cannot be read, puddles stay silent" % GRIME)
			_grime = Image.create(1, 1, false, Image.FORMAT_RGBA8)
	var size := _grime.get_size()
	return _grime.get_pixel(posmod(floori(uv.x * size.x), size.x), posmod(floori(uv.y * size.y), size.y)).a


func _process(delta: float) -> void:
	_now += delta
	if _now >= _sleep_at:
		# Every mark is gone, so the clock can restart and stay precise.
		clear()
		_now = 0.0
		_sleep_at = 0.0
		set_process(false)
	_mark_paint.set_shader_parameter("now", _now)
	_puff_paint.set_shader_parameter("now", _now)


func _print(foot: Vector3, way: Vector2, depth: float) -> void:
	var across := Vector3(way.y, 0, -way.x)
	var along := Vector3(way.x, 0, way.y)
	_mark(Transform3D(Basis(across * 0.17, Vector3.UP, along * 0.32), foot), Mark.PRINT, PRINT_SECONDS, depth)


func _ring(foot: Vector3) -> void:
	_mark(Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95)), foot), Mark.RING, RING_SECONDS, 0.8)


func _mark(where: Transform3D, kind: Mark, life: float, strength: float) -> void:
	where.origin.y += LIFT + float(_next_mark % 4) * 0.0008
	_marks.set_instance_transform(_next_mark, where)
	_marks.set_instance_custom_data(_next_mark, Color(_now, float(kind), life, strength))
	_next_mark = (_next_mark + 1) % MARKS
	_stay_awake(life)


func _dust(foot: Vector3, way: Vector2, tint: Color) -> void:
	for index in 3:
		var drift := Vector3(-way.x, 0, -way.y) * _random.randf_range(0.1, 0.35) + Vector3(_random.randf_range(-0.14, 0.14), 0, _random.randf_range(-0.14, 0.14))
		_puff(foot + drift * 0.4 + Vector3(0, 0.05, 0), drift, Puff.DUST, DUST_SECONDS * _random.randf_range(0.75, 1.1), _random.randf_range(0.16, 0.27), tint)


func _spray(foot: Vector3, way: Vector2, effort: float) -> void:
	for index in 3 + roundi(effort * 3.0):
		var out := Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(0.25, 0.6) + way * 0.35
		_puff(foot + Vector3(0, 0.04, 0), Vector3(out.x, _random.randf_range(1.1, 1.9), out.y), Puff.DROP, DROP_SECONDS, 0.055, Color("#c4dbe2"))


func _puff(where: Vector3, drift: Vector3, kind: Puff, life: float, size: float, tint: Color) -> void:
	# The basis carries the drift: a card that faces the camera has no use for its own.
	_puffs.set_instance_transform(_next_puff, Transform3D(Basis(Vector3(size, 0, 0), Vector3(0, 1, 0), drift), where))
	_puffs.set_instance_color(_next_puff, tint)
	_puffs.set_instance_custom_data(_next_puff, Color(_now, float(kind), life, _random.randf()))
	_next_puff = (_next_puff + 1) % PUFFS
	_stay_awake(life)


func _stay_awake(life: float) -> void:
	_sleep_at = maxf(_sleep_at, _now + life)
	set_process(true)


func _paint(shader: Shader) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("now", 0.0)
	return paint


func _pool(mesh: Mesh, count: int, paint: ShaderMaterial) -> MultiMesh:
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = true
	pool.use_custom_data = true
	pool.mesh = mesh
	pool.instance_count = count
	for index in count: pool.set_instance_custom_data(index, Color(-100, 0, 1, 0))
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = pool
	drawn.material_override = paint
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn.custom_aabb = AABB(Vector3(-400, -2, -400), Vector3(800, 12, 800))
	add_child(drawn)
	return pool
