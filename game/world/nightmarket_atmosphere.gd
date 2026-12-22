extends Node3D
## Local lighting, wet paving and horizon of the black market.

const SkylineShader = preload("res://game/world/nightmarket_skyline.gdshader")
const WetStreetShader = preload("res://game/world/nightmarket_wet_street.gdshader")
const Cold = preload("res://game/world/cold_kit.gd")
## Only the night outside changes: the market keeps its own light at every hour.
const PALETTES := {
	"dawn": {"haze": Color("#191a2c"), "pool_energy": 1.10, "reflected_sky": Color("#4c5a7c")},
	"noon": {"haze": Color("#1c1e33"), "pool_energy": 1.00, "reflected_sky": Color("#58678a")},
	"dusk": {"haze": Color("#1c1629"), "pool_energy": 1.18, "reflected_sky": Color("#4f4a74")},
	"night": {"haze": Color("#100f1e"), "pool_energy": 1.28, "reflected_sky": Color("#364a78")},
}
const POOLS := [
	{"id": "west", "position": Vector3(-7.7, 2.72, 2.8), "color": Color("#ff5fae"), "range": 6.2},
	{"id": "east", "position": Vector3(7.7, 2.72, -0.25), "color": Color("#ff4f9c"), "range": 6.2},
	{"id": "roof", "position": Vector3(0.0, 3.62, -11.7), "color": Color("#8fdcea"), "range": 5.4},
]
const LIGHT_UPDATE_INTERVAL := 0.14
const CLOSED_LIGHT_SCALE := 0.24

var _skyline: ShaderMaterial
var _pools: Array[OmniLight3D] = []
var _street_paving: ShaderMaterial
var _roof_paving: ShaderMaterial
## The unlit lanes around the street share the wet look in a darker stone.
var _lane_paving: ShaderMaterial
var _pavings: Array[ShaderMaterial] = []
var _operating := true
var _reduced_motion := false
var _light_energy := 0.62
var _pulse_phase := 0.0
var _until_update := 0.0

## `grade` pulls an older picture to the market's palette (see the skyline shader).
func setup(skyline: Texture2D, shelter: Rect2, grade := 0.0) -> void:
	_street_paving = _make_paving(shelter, ["asphalt", "tile"], Color("#a3a5b4"), 0.07)
	_roof_paving = _make_paving(shelter, ["concrete", "plates"], Color("#8f8b9a"), 0.03, true)
	_lane_paving = _make_paving(shelter, ["concrete", "asphalt"], Color("#6e7082"), 0.05)
	if skyline != null:
		_build_skyline(skyline, grade)
	if DisplayServer.get_name() != "headless":
		_build_pools()
	apply_palette("noon")
	_sync_animation()

func paving_material(rooftop := false, lane := false) -> ShaderMaterial:
	if lane:
		return _lane_paving
	return _roof_paving if rooftop else _street_paving

## Pools, reflections and the skyline haze for `phase`.
func apply_palette(phase: String) -> void:
	var palette: Dictionary = PALETTES.get(phase, PALETTES.noon)
	var haze: Color = palette.haze
	_light_energy = palette.pool_energy
	if _skyline != null:
		_skyline.set_shader_parameter("haze", haze)
	for paving in _pavings:
		paving.set_shader_parameter("reflected_sky", palette.reflected_sky)
	_sync_reflections()
	_sync_pools()

func set_market_open(value: bool) -> void:
	if _operating == value:
		return
	_operating = value
	_sync_reflections()
	_sync_animation()

func set_reduced_motion(value: bool) -> void:
	if _reduced_motion == value:
		return
	_reduced_motion = value
	_sync_reflections()
	_sync_animation()

func _make_paving(shelter: Rect2, arts: Array, tint: Color, flood: float, rooftop := false) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = WetStreetShader
	for index in 2:
		var row: Array = Cold.SURFACES[arts[index]]
		var path := "res://assets/world/cold/%s.png" % row[0]
		var slot: String = ["base", "worn"][index]
		if ResourceLoader.exists(path): surface.set_shader_parameter(slot + "_art", load(path))
		else: push_warning("Market paving art is missing: " + path)
		surface.set_shader_parameter(slot + "_metres", row[1])
	surface.set_shader_parameter("flood", flood)
	surface.set_shader_parameter("rooftop", rooftop)
	surface.set_shader_parameter("stone_tint", tint)
	surface.set_shader_parameter("shelter_rect", Vector4(shelter.position.x, shelter.position.y, shelter.end.x, shelter.end.y))
	for pool in POOLS:
		var position: Vector3 = pool.position
		surface.set_shader_parameter("%s_pool" % pool.id, Vector2(position.x, position.z))
		surface.set_shader_parameter("%s_lantern" % pool.id, pool.color)
	_pavings.append(surface)
	return surface

func _build_skyline(texture: Texture2D, grade: float) -> void:
	var plane := QuadMesh.new()
	plane.size = Vector2(48.0, 14.6)
	_skyline = ShaderMaterial.new()
	_skyline.shader = SkylineShader
	_skyline.set_shader_parameter("skyline_texture", texture)
	_skyline.set_shader_parameter("grade", grade)
	var backdrop := MeshInstance3D.new()
	backdrop.name = "RainyMarketSkyline"
	backdrop.mesh = plane
	backdrop.material_override = _skyline
	# Right behind the northern row of shop fronts, so the painted blocks climb
	# from their roofs.
	backdrop.position = Vector3(0.0, 4.68, -16.7)
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(backdrop)

func _build_pools() -> void:
	for spec: Dictionary in POOLS:
		var lamp := OmniLight3D.new()
		lamp.position = spec.position
		lamp.light_color = spec.color
		lamp.omni_range = spec.range
		lamp.omni_attenuation = 1.5
		lamp.light_specular = 0.18
		lamp.shadow_enabled = false
		add_child(lamp)
		_pools.append(lamp)

func _sync_animation() -> void:
	set_process(_operating and not _reduced_motion and not _pools.is_empty())
	_sync_pools()

func _process(delta: float) -> void:
	_pulse_phase = fposmod(_pulse_phase + delta * 1.35, TAU)
	_until_update -= delta
	if _until_update <= 0.0:
		_until_update = LIGHT_UPDATE_INTERVAL
		_sync_pools()

func _sync_pools() -> void:
	var base := _operating_light()
	for index in _pools.size():
		var pulse := 0.0
		if _operating and not _reduced_motion and index < 2:
			pulse = sin(_pulse_phase + index * 1.2) * 0.035
		_pools[index].light_energy = base + pulse

func _sync_reflections() -> void:
	var energy := _operating_light()
	var moving := _operating and not _reduced_motion
	for paving in _pavings:
		paving.set_shader_parameter("reflection_energy", energy)
		paving.set_shader_parameter("reflections_move", moving)

func _operating_light() -> float:
	return _light_energy if _operating else _light_energy * CLOSED_LIGHT_SCALE
