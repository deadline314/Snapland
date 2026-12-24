extends RefCounted
## The medicinal greenhouse after the plants took it: dirty glasshouse, cracked
## containment tank, algae raceway, 312 numbered pots nobody admits to watering,
## and the specimen that left through the north wall. Built once through the
## scenery kit; garden_life moves the few parts that still move.
##
## One colour is lit, and it is the plants': tank, raceway, strands in the floor,
## seedlings, bells. What people built is iron, enamel and dead glass.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/garden_props.gd")
const Floor := preload("res://game/world/garden_floor.gdshader")
const Glass := preload("res://game/world/garden_glass.gdshader")
const Water := preload("res://game/world/garden_water.gdshader")
const Plant := preload("res://game/world/garden_plant.gdshader")
const Tank := preload("res://game/world/garden_tank.gdshader")
const SOIL_ART := preload("res://assets/world/dead-ground-v1.png")
const ACCENT := Props.ACCENT
## What the plants throw on their surroundings: the accent, thinned so faces keep their colour.
const PLANT_LIGHT := Color("#8dffd2")
const TERRAIN_Y := 0.12
const WATER_Y := -0.06
## Outer face of the walls, which stand just outside the walkable floor.
const HOUSE := Rect2(-12.5, -12.2, 25.0, 22.05)
const WALL_X := 12.25
const NORTH_Z := -11.95
const SOUTH_Z := 9.6
const PLINTH := 0.9
const TRANSOM := 2.3
const EAVE := 3.4
const RIDGE := 6.0
## The roof is whole over the north end and cut away towards the camera: full arches,
## then stubs that only spring from the side walls.
const FULL_ARCHES: Array[float] = [-11.95, -7.6, -3.3]
const STUB_ARCHES: Array[float] = [1.0, 5.3, 9.6]
const STUB_REACH := 9.4
const DOOR_HALF := 3.0
const RIDGE_END := Vector3(0, RIDGE, -3.3)
## The containment tank in the middle of the floor.
const TANK := Vector3(0.0, 0.2, -3.4)
const TANK_RADIUS := 1.12
const TANK_FOOT := 0.72
const TANK_HEIGHT := 3.1
const PADDLE := Vector3(-10.75, 0.42, -1.6)
const FAN := Vector3(-15.6, 1.75, -1.72)
const BUD := Vector3(0.0, 0.32, -11.05)
const BENCH := Vector3(-9.9, 0.2, -11.25)
const DRIP_STAND := Vector3(-6.75, 0.2, -9.95)
const GAUGE := Vector3(-11.8, 1.5, -6.1)
const LOCKER := Vector3(10.4, 0.2, 8.95)
const VALVE := Vector3(-4.0, 0.2, 3.95)
## Where the specimen broke out: bay of the north wall, and its trunk outside.
const BREACH_BAY := 2
const TRUNK := Vector3(-3.6, TERRAIN_Y, -15.3)
## The pots: 13 x 12 on each side of the path, 312 in all.
const POT_COLUMNS := 13
const POT_ROWS := 12
const POT_STEP := 0.62
const POT_FIELDS: Array[Vector2] = [Vector2(-11.35, 11.2), Vector2(3.9, 11.2)]
const EMPTY_POT := 87
const DEAD_POTS := [5, 19, 31, 46, 58, 73, 104, 118, 139, 151, 170, 188, 203, 219, 226, 247, 262, 280, 299, 307]
## Tall stalks outside the walls: x, z, scale, yaw.
const STALKS := [
	[-14.0, 8.4, 1.15, 0.4], [-16.9, 7.0, 1.45, 2.2], [-13.6, -9.6, 1.35, 1.1], [-17.4, -13.8, 1.7, 0.2], [-12.4, -15.6, 1.5, 2.9], [-8.6, -16.6, 1.25, 1.7],
	[1.8, -14.6, 1.2, 0.9], [4.6, -16.8, 1.55, 2.4], [8.4, -14.9, 1.3, 0.3], [12.2, -16.2, 1.65, 1.9], [16.6, -13.0, 1.5, 0.7], [14.2, -9.9, 1.15, 2.8],
	[14.3, 8.6, 1.2, 1.4], [17.3, 10.6, 1.5, 0.1], [13.9, 18.9, 1.25, 2.0], [-13.8, 18.4, 1.3, 0.8], [-16.8, 21.0, 1.55, 2.7], [16.6, 21.4, 1.4, 1.2],
]
## Undergrowth, indoors and out: x, y, z, scale. Clear of every walked line.
const FRONDS := [
	[-11.6, 0.2, 9.0, 0.9], [-10.9, 0.2, 9.1, 0.7], [-4.7, 0.2, 9.1, 0.8], [4.6, 0.2, 9.1, 0.8], [11.6, 0.2, 5.2, 0.8], [-11.5, 0.2, -5.0, 0.8], [-4.6, 0.2, -7.4, 0.6],
	[4.55, 0.2, -5.0, 0.55], [4.6, 0.2, -0.4, 0.55], [4.6, 0.2, 2.6, 0.5], [9.75, 0.2, 1.0, 0.5], [9.75, 0.2, -6.9, 0.55], [11.4, 0.2, -10.9, 1.0], [10.4, 0.2, -11.3, 0.8], [-1.7, 0.2, -11.4, 0.7], [1.6, 0.2, -11.5, 0.75],
	[-13.3, 0.12, 0.6, 1.2], [-13.4, 0.12, 4.8, 1.0], [-13.2, 0.12, -6.4, 1.3], [13.3, 0.12, -7.6, 1.2], [13.2, 0.12, 1.2, 1.0], [13.4, 0.12, 6.6, 1.2],
	[-12.6, 0.12, 10.6, 1.1], [12.7, 0.12, 10.8, 1.1], [-3.2, 0.12, 19.6, 0.9], [3.4, 0.12, 19.8, 0.9], [-9.8, 0.12, 20.4, 1.2], [10.6, 0.12, 20.2, 1.2], [-6.4, 0.12, 22.6, 1.0], [6.9, 0.12, 22.9, 1.0],
	[-6.2, 0.12, -13.2, 1.3], [-0.6, 0.12, -13.0, 1.2], [6.4, 0.12, -13.1, 1.3], [10.6, 0.12, -13.4, 1.2], [-10.4, 0.12, -13.3, 1.3],
]
const BROADS := [
	[-11.4, 0.2, 7.9, 0.9], [11.5, 0.2, 7.6, 0.9], [11.3, 0.2, -9.9, 1.05], [-11.4, 0.2, -7.2, 0.9], [-4.75, 0.2, -4.9, 0.7], [4.7, 0.2, -2.0, 0.6], [2.6, 0.2, -11.2, 0.8],
	[-13.7, 0.12, -11.6, 1.4], [13.6, 0.12, -11.9, 1.4], [-13.9, 0.12, 2.8, 1.2], [13.8, 0.12, 3.4, 1.0], [-13.0, 0.12, 13.6, 1.1], [13.0, 0.12, 14.6, 1.1], [-2.0, 0.12, -14.0, 1.4], [-5.6, 0.12, -14.4, 1.5], [3.0, 0.12, -13.6, 1.2],
]
const FUNGI := [
	[-4.5, 0.24, 9.2], [-11.2, 0.2, 3.95], [-4.5, 0.2, -4.95], [1.75, 0.2, -4.5], [-1.8, 0.2, -4.7], [4.55, 0.2, 3.4], [9.6, 0.2, 2.6], [9.6, 0.2, -2.4], [9.55, 0.2, -5.5], [4.8, 0.2, -6.7],
	[-3.3, 0.2, -11.45], [3.4, 0.2, -11.5], [7.6, 0.2, 9.1], [-8.3, 0.2, 9.15], [11.7, 0.2, -4.6], [-11.75, 0.2, 5.4], [-1.55, 0.2, -1.75], [1.6, 0.2, -1.95], [-2.8, 0.2, -10.1], [2.55, 0.2, 9.1],
]
## Vines hanging off the walls and stub arches: x, y, z, scale.
const VINES := [
	[-11.95, 3.3, -9.8, 1.0], [-11.95, 3.35, -8.6, 1.3], [-11.95, 3.3, -5.4, 0.9], [-11.95, 3.3, -4.2, 1.2], [-11.95, 3.3, -0.6, 1.1], [-11.95, 3.35, 2.4, 1.3], [-11.95, 3.3, 3.6, 0.9], [-11.95, 3.3, 6.7, 1.2],
	[11.95, 3.3, -9.6, 1.2], [11.95, 3.35, -6.2, 1.0], [11.95, 3.3, -5.0, 1.3], [11.95, 3.3, -1.0, 1.0], [11.95, 3.35, 2.1, 1.3], [11.95, 3.3, 6.6, 1.1], [11.95, 3.3, 7.5, 0.8],
	[-10.6, 4.1, -11.7, 1.2], [-9.2, 4.6, -11.7, 0.9], [-7.6, 4.9, -11.7, 1.4], [-6.3, 5.0, -11.7, 1.0], [-0.9, 5.7, -11.7, 1.3], [0.9, 5.7, -11.7, 1.6], [2.5, 5.5, -11.7, 1.1], [4.3, 5.2, -11.7, 1.4], [6.4, 5.0, -11.7, 1.0], [8.2, 4.6, -11.7, 1.5], [10.3, 4.1, -11.7, 1.1],
	[-9.5, 4.9, 1.0, 0.8], [9.5, 4.9, 1.0, 0.9], [-9.5, 4.9, 5.3, 0.7],
]

var world: Node3D
var kit: Kit
var cold: ColdKit
## Tubes, pods and glass of the tank: outside the reveal group that hides its bulk.
var tank_lights: ColdKit
## Pieces in front of the regional portrait camera; the world hides them for the photo.
var story_front: Array[Node3D] = []
var doorway: MeshInstance3D
var vane: MeshInstance3D
var wetland_water: ShaderMaterial
## Every water surface, so settings and time of day reach them all.
var waters: Array[ShaderMaterial] = []
var dishes: Kit.Batch
var tank_glass: ShaderMaterial
var floors: Array[ShaderMaterial] = []
var plants: Array[ShaderMaterial] = []
var bag_hook := Vector3.ZERO
var gauge_pivot := Vector3.ZERO
var _glazing: ShaderMaterial
var _clear_glazing: ShaderMaterial
var _roof: MeshInstance3D
var _iron: StandardMaterial3D
var _clear_iron: StandardMaterial3D
var _last_opacity := 1.0
var _haze: Array[ShaderMaterial] = []


func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	cold = ColdKit.new(kit)


func build() -> void:
	_build_terrain()
	_build_house()
	await world.build_pause()
	_build_doorway()
	_build_raceway()
	await world.build_pause()
	_build_tank()
	await world.build_pause()
	_build_bud_court()
	_build_racks()
	await world.build_pause()
	_build_clutter()
	await world.build_pause()
	_build_growth()
	await world.build_pause()
	_build_pots()
	await world.build_pause()
	_build_escapee()
	await world.build_pause()
	_build_plant_yard()
	_build_forecourt()
	await world.build_pause()
	_build_lights()


## The plants light the place at every hour; after dark they are all there is.
func apply_time_of_day(phase: String, lamp_level: float) -> void:
	var dark := clampf(lamp_level / 0.82, 0.0, 1.0)
	kit.set_glow(lamp_level * 2.4)
	cold.set_night(lamp_level)
	tank_lights.set_night(lamp_level)
	for lit in floors: lit.set_shader_parameter("glow", lerpf(0.55, 1.15, dark))
	for lit in plants: lit.set_shader_parameter("glow", lerpf(0.55, 1.25, dark))
	for lit in waters: lit.set_shader_parameter("glow", lerpf(0.45, 0.95, dark))
	tank_glass.set_shader_parameter("glow", lerpf(0.75, 1.5, dark))
	for lit in _haze: lit.set_shader_parameter("strength", lerpf(0.10, 0.18, dark))
	_glazing.set_shader_parameter("glow", lerpf(0.35, 1.0, dark))
	_clear_glazing.set_shader_parameter("glow", lerpf(0.25, 0.7, dark))
	var sky: Color = {"dawn": Color("#6b8276"), "noon": Color("#6d8c7b"), "dusk": Color("#5f7067"), "night": Color("#1f3a34")}[phase]
	for lit: ShaderMaterial in [_glazing, _clear_glazing]:
		lit.set_shader_parameter("glass_light", sky)
		lit.set_shader_parameter("glass_dark", sky.darkened(0.82))


## Level ground of the laboratory. `soil` is how far the slab has broken down,
## `strands` how much of the specimen shows through it.
func surface(key: String, art: String, tint: Color, moss := 0.4, soil := 0.0, strands := 1.0) -> ShaderMaterial:
	var cache_key := "garden:" + key
	if world.material_cache.has(cache_key): return world.material_cache[cache_key]
	var row: Array = ColdKit.SURFACES[art]
	var made := _moving(Floor, cache_key)
	made.set_shader_parameter("surface_art", load("res://assets/world/cold/%s.png" % row[0]))
	made.set_shader_parameter("soil_art", SOIL_ART)
	made.set_shader_parameter("metres", row[1])
	made.set_shader_parameter("surface_roughness", row[2])
	made.set_shader_parameter("metal", row[3])
	made.set_shader_parameter("tint", tint)
	made.set_shader_parameter("moss", moss)
	made.set_shader_parameter("soil", soil)
	made.set_shader_parameter("strands", strands)
	var heart: Vector3 = world.to_global(TANK)
	made.set_shader_parameter("heart", Vector2(heart.x, heart.z))
	floors.append(made)
	return made


## Batched plant surface: `flex` is how far it bends, `fold` makes it shy of the walker.
func plant(key: String, flex: float, fold := 0.0, notice := 2.6) -> ShaderMaterial:
	var cache_key := "garden-plant:" + key
	if world.material_cache.has(cache_key): return world.material_cache[cache_key]
	var made := ShaderMaterial.new()
	made.shader = Plant
	made.set_shader_parameter("flex", flex)
	made.set_shader_parameter("fold", fold)
	made.set_shader_parameter("notice", notice)
	world.material_cache[cache_key] = made
	plants.append(made)
	return made


func _moving(shader: Shader, key: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	world.material_cache[key] = made
	world.component_motion.register_shader(made)
	return made


func _shadowless(made: MeshInstance3D, label: String) -> MeshInstance3D:
	made.name = label
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


## Depth of every side-wall column, north to south.
static func _columns() -> Array[float]:
	var columns: Array[float] = []
	columns.append_array(FULL_ARCHES)
	columns.append_array(STUB_ARCHES)
	return columns


## Height of the roof arch over `x`.
static func arch_y(x: float) -> float:
	return EAVE + (RIDGE - EAVE) * sqrt(maxf(0.0, 1.0 - pow(x / WALL_X, 2.0)))


# --- Ground -------------------------------------------------------------------------

static func _terrain_quad(tool: SurfaceTool, rect: Rect2) -> void:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(corners[index].x, 0.0, corners[index].y))


func _build_terrain() -> void:
	# One ring of broken yard around the house; it runs well past what the camera can see.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var reach: Rect2 = world.dress_rect(Rect2(-58, -54, 116, 110))
	_terrain_quad(tool, Rect2(reach.position.x, reach.position.y, reach.size.x, HOUSE.position.y - reach.position.y))
	_terrain_quad(tool, Rect2(reach.position.x, HOUSE.end.y, reach.size.x, reach.end.y - HOUSE.end.y))
	_terrain_quad(tool, Rect2(reach.position.x, HOUSE.position.y, HOUSE.position.x - reach.position.x, HOUSE.size.y))
	_terrain_quad(tool, Rect2(HOUSE.end.x, HOUSE.position.y, reach.end.x - HOUSE.end.x, HOUSE.size.y))
	_shadowless(world._mesh(tool.commit(), Vector3(0, TERRAIN_Y, 0), surface("yard", "concrete", Color("#6f7a72"), 0.75, 0.52, 0.7)), "GardenContinuousApron")
	# The way in is the one strip still swept, by whoever comes to water.
	cold.slab("concrete", Vector3(-0.2, TERRAIN_Y - 0.04, 17.4), Vector3(4.6, 0.1, 15.4), Color("#7c867f"))
	for side: float in [-2.6, 2.2]:
		for post in 5: kit.detail.box(Vector3(side, 0.18, 11.0 + 3.2 * float(post)), Vector3(0.16, 0.14, 2.5), Color("#59635d").darkened(0.12 * float(post % 2)))


# --- The house ------------------------------------------------------------------------

func _build_house() -> void:
	var detail := kit.detail
	var roof := Kit.Sculpt.new()
	var depth := HOUSE.size.y
	var middle_z := HOUSE.get_center().y
	var wall := Color("#69756e")
	# Concrete plinths reach below the raceway so no gap opens under them.
	cold.slab("concrete", Vector3(0, PLINTH * 0.5 - 0.15, NORTH_Z), Vector3(HOUSE.size.x, PLINTH + 0.3, 0.5), wall)
	cold.slab("plates", Vector3(0, PLINTH + 0.04, NORTH_Z), Vector3(HOUSE.size.x + 0.12, 0.08, 0.64), Color("#5d6a66"))
	for side: float in [-1.0, 1.0]:
		cold.slab("concrete", Vector3(side * WALL_X, PLINTH * 0.5 - 0.15, middle_z), Vector3(0.5, PLINTH + 0.3, depth), wall)
		cold.slab("plates", Vector3(side * WALL_X, PLINTH + 0.04, middle_z), Vector3(0.64, 0.08, depth + 0.12), Color("#5d6a66"))
		# The front wall is only knee high, so the greenhouse stays open to view.
		var front := (WALL_X + 0.25 + DOOR_HALF + 0.3) * 0.5
		cold.slab("concrete", Vector3(side * front, 0.2, SOUTH_Z), Vector3(WALL_X + 0.25 - DOOR_HALF - 0.3, 0.7, 0.5), wall)
		cold.slab("plates", Vector3(side * front, 0.59, SOUTH_Z), Vector3(WALL_X + 0.25 - DOOR_HALF - 0.3, 0.08, 0.6), Color("#5d6a66"))
		# Stumps of the front glazing: sawn mullions and teeth of glass.
		for stump in 7:
			var x := side * (DOOR_HALF + 1.0 + 1.35 * float(stump))
			var tall := 0.16 + 0.34 * Props.scatter(float(stump) * 3.3 + side)
			detail.box(Vector3(x, 0.63 + tall * 0.5, SOUTH_Z), Vector3(0.07, tall, 0.09), Props.IRON, Basis(Vector3.BACK, 0.25 * (Props.scatter(float(stump) + side * 5.0) - 0.5)))
			for tooth in 3:
				var at := Vector3(x + 0.22 + 0.3 * float(tooth), 0.63, SOUTH_Z)
				detail.sheet(at, at + Vector3(0.22, 0, 0), at + Vector3(0.08, 0.10 + 0.20 * Props.scatter(float(stump * 3 + tooth)), 0), Color("#7f968c"))
		for z: float in _columns():
			detail.box(Vector3(side * WALL_X, (PLINTH + EAVE) * 0.5, z), Vector3(0.18, EAVE - PLINTH, 0.18), Props.IRON)
			detail.box(Vector3(side * WALL_X, EAVE - 0.06, z), Vector3(0.3, 0.14, 0.3), Props.IRON_LIGHT)
			detail.box(Vector3(side * WALL_X, PLINTH + 0.14, z), Vector3(0.28, 0.14, 0.28), ColdKit.RUST)
		detail.box(Vector3(side * WALL_X, TRANSOM, middle_z - 0.12), Vector3(0.08, 0.08, SOUTH_Z - NORTH_Z), Props.IRON)
		detail.box(Vector3(side * WALL_X, EAVE + 0.06, middle_z - 0.12), Vector3(0.2, 0.16, SOUTH_Z - NORTH_Z + 0.3), Props.IRON)
		# Mist line under the eaves, still bracketed, no longer fed.
		cold.pipe([Vector3(side * 11.9, 3.05, NORTH_Z + 0.4), Vector3(side * 11.9, 3.05, -1.4), Vector3(side * 11.9, 3.05, SOUTH_Z - 0.5)], 0.055, Props.STEEL)
		roof.box(Vector3(side * STUB_REACH, arch_y(STUB_REACH) + 0.02, middle_z - 0.12), Vector3(0.1, 0.1, SOUTH_Z - NORTH_Z), Props.IRON_LIGHT)
		roof.box(Vector3(side * 5.0, arch_y(5.0) + 0.02, (FULL_ARCHES[0] + FULL_ARCHES[2]) * 0.5), Vector3(0.1, 0.1, FULL_ARCHES[2] - FULL_ARCHES[0]), Props.IRON_LIGHT)
		for z: float in STUB_ARCHES:
			_arch(roof, z, side * WALL_X, side * STUB_REACH)
			# Where the arch was cut, its end hangs.
			roof.box(Vector3(side * (STUB_REACH - 0.18), arch_y(STUB_REACH) - 0.22, z), Vector3(0.12, 0.62, 0.13), ColdKit.RUST, Basis(Vector3.BACK, side * 0.5))
	for z: float in FULL_ARCHES:
		_arch(detail if z == FULL_ARCHES.front() else roof, z, -WALL_X, WALL_X)
	roof.box(Vector3(0, RIDGE + 0.04, (FULL_ARCHES[0] + FULL_ARCHES[2]) * 0.5), Vector3(0.18, 0.18, FULL_ARCHES[2] - FULL_ARCHES[0] + 0.2), Props.IRON)
	roof.box(RIDGE_END + Vector3(0, 0.16, 0), Vector3(0.8, 0.22, 0.8), Props.IRON_LIGHT)
	_build_glazing(roof)
	_iron = world._vertex_color_material("scenery-detail")
	_clear_iron = _iron.duplicate()
	_clear_iron.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_roof = world._mesh(roof.mesh(), Vector3.ZERO, _iron)
	_roof.name = "GardenRoof"


func _build_glazing(roof: Kit.Sculpt) -> void:
	var detail := kit.detail
	# North wall: seven bays of glazing up into the gable. One of them is gone.
	var back := SurfaceTool.new()
	back.begin(Mesh.PRIMITIVE_TRIANGLES)
	back.set_uv2(Vector2.ZERO)
	for bay in 8:
		var x := -WALL_X + 3.5 * float(bay)
		var top := arch_y(x)
		var burst := bay == BREACH_BAY or bay == BREACH_BAY + 1
		# Mullions beside the breach lean away from what came through.
		detail.box(Vector3(x, (PLINTH + top) * 0.5, NORTH_Z), Vector3(0.14, top - PLINTH, 0.14), Props.IRON, Basis(Vector3.BACK, (0.07 if bay == BREACH_BAY else -0.07) if burst else 0.0))
		if bay == 7: break
		if bay != BREACH_BAY:
			for rail: float in [TRANSOM, EAVE]: detail.box(Vector3(x + 1.75, rail, NORTH_Z), Vector3(3.5, 0.09, 0.11), Props.IRON)
			detail.box(Vector3(x + 1.75, (PLINTH + EAVE) * 0.5, NORTH_Z), Vector3(0.05, EAVE - PLINTH, 0.06), Props.IRON_LIGHT)
		for half in 2:
			var left := x + 0.12 + 1.66 * float(half)
			var right := left + 1.6
			if bay == BREACH_BAY:
				# Only teeth along the sill and the arch.
				for tooth in 6:
					var at := Vector3(left + 0.27 * float(tooth), PLINTH + 0.08, NORTH_Z)
					detail.sheet(at, at + Vector3(0.25, 0, 0), at + Vector3(0.1, 0.16 + 0.42 * Props.scatter(float(tooth) + 7.0 * float(half)), 0.04), Color("#6d857a"))
				continue
			_pane(back, Vector3(left, PLINTH + 0.1, NORTH_Z), Vector3(right, PLINTH + 0.1, NORTH_Z), Vector3(right, TRANSOM - 0.05, NORTH_Z), Vector3(left, TRANSOM - 0.05, NORTH_Z))
			_pane(back, Vector3(left, TRANSOM + 0.05, NORTH_Z), Vector3(right, TRANSOM + 0.05, NORTH_Z), Vector3(right, EAVE - 0.06, NORTH_Z), Vector3(left, EAVE - 0.06, NORTH_Z))
			_pane(back, Vector3(left, EAVE + 0.06, NORTH_Z), Vector3(right, EAVE + 0.06, NORTH_Z), Vector3(right, maxf(EAVE + 0.08, arch_y(right) - 0.08), NORTH_Z), Vector3(left, maxf(EAVE + 0.08, arch_y(left) - 0.08), NORTH_Z))
	# Torn frame of the missing bay, bent outward.
	var bent := -WALL_X + 3.5 * float(BREACH_BAY)
	for piece: Array in [[0.2, 2.3, 0.9, -0.5, 0.5], [2.9, 2.2, 1.0, 0.6, 0.35], [0.4, 3.5, 1.3, 0.25, -0.3], [2.7, 3.6, 1.1, -0.3, -0.4]]:
		detail.box(Vector3(bent + float(piece[0]), float(piece[1]), NORTH_Z - 0.28), Vector3(float(piece[2]), 0.08, 0.1), ColdKit.RUST, Basis.from_euler(Vector3(0, float(piece[4]), float(piece[3]))))
	_glazing = _glass("garden:glazing", 0.0)
	_shadowless(world._mesh(back.commit(), Vector3.ZERO, _glazing, false), "GardenGlazing")
	# Thin panes: both side walls and the roof over the north end.
	var clear := SurfaceTool.new()
	clear.begin(Mesh.PRIMITIVE_TRIANGLES)
	clear.set_uv2(Vector2.ZERO)
	var columns := _columns()
	for side: float in [-1.0, 1.0]:
		var x := side * WALL_X
		for index in columns.size() - 1:
			for half in 2:
				var from := lerpf(columns[index], columns[index + 1], 0.5 * float(half)) + 0.1
				var to := lerpf(columns[index], columns[index + 1], 0.5 * float(half + 1)) - 0.08
				_pane(clear, Vector3(x, PLINTH + 0.1, to), Vector3(x, PLINTH + 0.1, from), Vector3(x, TRANSOM - 0.05, from), Vector3(x, TRANSOM - 0.05, to))
				_pane(clear, Vector3(x, TRANSOM + 0.05, to), Vector3(x, TRANSOM + 0.05, from), Vector3(x, EAVE - 0.06, from), Vector3(x, EAVE - 0.06, to))
	clear.set_uv2(Vector2.RIGHT)
	for bay in FULL_ARCHES.size() - 1:
		for step in 10:
			var from_x := -WALL_X + 2.45 * float(step) + 0.06
			var to_x := -WALL_X + 2.45 * float(step + 1) - 0.06
			roof.box(Vector3(from_x - 0.06, arch_y(from_x - 0.06) + 0.02, (FULL_ARCHES[bay] + FULL_ARCHES[bay + 1]) * 0.5), Vector3(0.05, 0.05, FULL_ARCHES[bay + 1] - FULL_ARCHES[bay]), Props.IRON_LIGHT)
			# Whole roof lights have come down over the breach.
			if bay == 0 and step in [2, 3, 4]: continue
			_pane(clear, Vector3(from_x, arch_y(from_x), FULL_ARCHES[bay + 1] - 0.08), Vector3(to_x, arch_y(to_x), FULL_ARCHES[bay + 1] - 0.08),
				Vector3(to_x, arch_y(to_x), FULL_ARCHES[bay] + 0.08), Vector3(from_x, arch_y(from_x), FULL_ARCHES[bay] + 0.08))
	_clear_glazing = _glass("garden:clear-glazing", 1.0)
	_clear_glazing.set_shader_parameter("roof_opacity", _last_opacity)
	_shadowless(world._mesh(clear.commit(), Vector3.ZERO, _clear_glazing, false), "GardenClearGlazing")


func _glass(key: String, clarity: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = Glass
	made.set_shader_parameter("clarity", clarity)
	world.material_cache[key] = made
	return made


## The roof and the side walls share one glazing batch. UV2.x flags only
## the overhead panes. The north gable stays intact. Distance, not a timer,
## drives the cut so backtracking and camera returns are always reversible.
static func roof_opacity(spot: Vector3) -> float:
	var side := smoothstep(WALL_X, WALL_X + 2.6, absf(spot.x))
	var outside := 1.0 - smoothstep(NORTH_Z - 3.0, NORTH_Z, spot.z)
	return maxf(maxf(side, outside), smoothstep(-5.25, -1.6, spot.z))


func reveal_court(spot: Vector3) -> void:
	var alpha := roof_opacity(spot)
	if alpha == _last_opacity: return
	_last_opacity = alpha
	var shown := alpha > 0.0
	_roof.visible = shown
	vane.visible = shown
	_clear_glazing.set_shader_parameter("roof_opacity", alpha)
	if not shown: return
	_clear_iron.albedo_color = Color(1, 1, 1, alpha)
	var iron := _iron if alpha >= 1.0 else _clear_iron
	if _roof.material_override != iron:
		_roof.material_override = iron
		vane.material_override = iron


## One glass pane; corners run bottom-left, bottom-right, top-right, top-left. Its
## colour carries a seed, so no two panes are dirty or broken the same way.
static func _pane(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var corners: Array[Vector3] = [a, b, c, d]
	var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	var seed_value := Props.scatter(a.x * 1.7 + a.y * 5.3 + a.z * 3.1)
	for index: int in [0, 3, 2, 0, 2, 1]:
		tool.set_uv(uvs[index])
		tool.set_color(Color(seed_value, seed_value, seed_value))
		tool.add_vertex(corners[index])


## Iron rib following the roof arch at depth `z` between two x positions.
func _arch(frame: Kit.Sculpt, z: float, from_x: float, to_x: float) -> void:
	var steps := maxi(3, int(absf(to_x - from_x) / 0.9))
	for step in steps:
		var a_x := lerpf(from_x, to_x, float(step) / float(steps))
		var b_x := lerpf(from_x, to_x, float(step + 1) / float(steps))
		var a := Vector3(a_x, arch_y(a_x), z)
		var b := Vector3(b_x, arch_y(b_x), z)
		var span := b - a
		frame.box((a + b) * 0.5, Vector3(span.length() + 0.05, 0.14, 0.16), Props.IRON, Basis(Vector3.BACK, atan2(span.y, span.x)))


func _build_doorway() -> void:
	# Its own mesh, because the portrait camera stands just outside this door: a
	# decontamination frame with its strip curtain torn off.
	var gate := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		var pier := Vector3(side * (DOOR_HALF + 0.3), 0, SOUTH_Z)
		gate.box(pier + Vector3(0, 0.75, 0), Vector3(0.6, 1.5, 0.6), Color("#59645e"))
		gate.box(pier + Vector3(0, 1.52, 0), Vector3(0.7, 0.08, 0.7), Props.IRON_LIGHT)
		for band in 3: gate.box(pier + Vector3(0, 0.35 + 0.42 * float(band), 0.305), Vector3(0.6, 0.14, 0.012), ColdKit.HAZARD.darkened(0.35 + 0.1 * float(band)))
		gate.box(pier + Vector3(0, 1.62, 0.1), Vector3(0.26, 0.16, 0.2), Props.RUBBER)
		# Spray nozzles that no longer spray, and what is left of the strip curtain.
		for nozzle in 3: gate.tube(pier + Vector3(-side * 0.36, 0.5 + 0.36 * float(nozzle), 0), 0.035, 0.05, 0.12, Props.STEEL, 6, Basis(Vector3.BACK, side * PI * 0.5))
		for strip in 4: gate.box(pier + Vector3(-side * (0.42 + 0.17 * float(strip)), 0.05 + 0.02 * float(strip % 2), 0.2 + 0.1 * float(strip)), Vector3(0.15, 0.02, 0.9), Color("#5f7a6e"), Basis(Vector3.UP, 0.3 * side * float(strip)))
	doorway = world._mesh(gate.mesh(), Vector3.ZERO, world._vertex_color_material("scenery-detail"))
	doorway.name = "GardenDoorway"
	story_front.append(doorway)
	for side: float in [-1.0, 1.0]: cold.led(Vector3(side * (DOOR_HALF + 0.3), 1.62, SOUTH_Z + 0.215), Vector3(0.16, 0.07, 0.02), ACCENT if side < 0.0 else Color("#2a6b52"), Basis.IDENTITY, 0.5)
	cold.slab("grate", Vector3(0, 0.1, SOUTH_Z), Vector3(DOOR_HALF * 2.0, 0.2, 0.5), Color("#7c8a84"))
	# The name board leans on the front wall, well clear of the door.
	cold.sign_board(Vector3(-6.2, 1.05, SOUTH_Z + 0.32), "苔光溫室 藥植試驗所", Vector2(3.0, 0.42), Color("#1b2723"), Color("#b8d6c4"))
	for post: float in [-1.2, 1.2]: kit.detail.box(Vector3(-6.2 + post, 0.6, SOUTH_Z + 0.28), Vector3(0.06, 0.9, 0.06), Props.IRON)


# --- Raceway -----------------------------------------------------------------------------

func _water(key: String, settings: Dictionary) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = Water
	for name: String in settings: made.set_shader_parameter(name, settings[name])
	world.material_cache[key] = made
	waters.append(made)
	return made


func _build_raceway() -> void:
	wetland_water = _water("garden:wetland-water", {})
	var pool: Rect2 = world.WETLAND_WATER
	var middle := pool.get_center()
	var plane := PlaneMesh.new()
	plane.size = pool.size
	_shadowless(world._mesh(plane, Vector3(middle.x, WATER_Y, middle.y), wetland_water, false), "GardenWetlandWater")
	var rim := Color("#5d6a66")
	cold.slab("plates", Vector3(middle.x, 0.2, pool.end.y + 0.14), Vector3(pool.size.x, 0.08, 0.3), rim)
	cold.slab("plates", Vector3(middle.x, 0.2, pool.position.y - 0.14), Vector3(pool.size.x, 0.08, 0.3), rim)
	cold.slab("plates", Vector3(pool.end.x + 0.14, 0.2, middle.y), Vector3(0.3, 0.08, pool.size.y + 0.56), rim)
	var walk: Rect2 = world.BOARDWALK
	for side: float in [-1.0, 1.0]:
		var edge := walk.get_center().x + side * (walk.size.x * 0.5 - 0.05)
		kit.detail.box(Vector3(edge, 0.2, walk.get_center().y), Vector3(0.1, 0.16, walk.size.y), Props.IRON_LIGHT)
		for dash in 9:
			if dash in [3, 6]: continue
			kit.detail.box(Vector3(edge, 0.285, walk.position.y + 0.5 + 0.92 * float(dash)), Vector3(0.1, 0.012, 0.55), ColdKit.HAZARD.darkened(0.25))
		for post in 5: kit.detail.tube(Vector3(edge, -0.1, walk.position.y + 0.4 + (walk.size.y - 0.8) * float(post) / 4.0), 0.07, 0.07, 0.5, Props.IRON, 6)
	# Baffle down the west lane, so the paddle drives the pool round it.
	cold.slab("panel", Vector3(-9.0, 0.02, 1.7), Vector3(0.08, 0.34, 3.4), Color("#6f7d77"))
	# Bearings of the paddle wheel, its motor, and the lamps under the surface.
	for side: float in [-1.0, 1.0]:
		cold.slab("concrete", PADDLE + Vector3(side * 1.16, -0.22, 0), Vector3(0.2, 0.52, 0.6), Color("#6b756f"))
		kit.detail.tube(PADDLE + Vector3(side * 1.16, 0.0, 0), 0.13, 0.13, 0.24, Props.IRON_LIGHT, 8, Basis(Vector3.BACK, PI * 0.5))
	kit.detail.box(PADDLE + Vector3(1.24, 0.24, -0.1), Vector3(0.3, 0.3, 0.42), Color("#4a5a50"))
	for lamp: Vector2 in [Vector2(-11.6, 2.9), Vector2(-11.6, -3.6), Vector2(-4.6, 2.6), Vector2(-4.6, -3.7)]:
		kit.detail.box(Vector3(lamp.x, 0.05, lamp.y), Vector3(0.34, 0.2, 0.5), Props.RUBBER)
		cold.led(Vector3(lamp.x, 0.165, lamp.y), Vector3(0.24, 0.03, 0.38), ACCENT)
	# Culture dishes. Toads have taken the larger ones (garden_life seats them).
	dishes = kit.batch("culture-dishes", Props.dish_mesh(), plant("dishes", 0.0))
	for index in 24:
		var west := index % 3 != 0
		var x := lerpf(-11.6, -9.3, Props.scatter(float(index) * 1.3)) if west else lerpf(-5.5, -4.6, Props.scatter(float(index) * 1.3))
		var z := lerpf(pool.position.y + 0.4, pool.end.y - 0.4, Props.scatter(float(index) * 2.9))
		if west and absf(z - PADDLE.z) < 1.1: continue
		var size := 0.42 + 0.4 * Props.scatter(float(index) * 5.1)
		dishes.add(Vector3(x, WATER_Y + 0.0, z), Vector3(size, 1.0, size), Basis(Vector3.UP, float(index) * 1.7))
	# Feed manifold on the south edge: three tanks of concentrate, one valve left turning.
	for tank in 3:
		var at := Vector3(-11.45 + 0.62 * float(tank), 0.2, 4.15)
		cold.drum("panel", at + Vector3(0, 0.42, 0), 0.52, 0.84, [Color("#6f8578"), Color("#55655c"), Color("#6f8578")][tank])
		kit.detail.tube(at + Vector3(0, 0.88, 0), 0.12, 0.09, 0.1, Props.RUBBER, 7)
	kit.blocker(Vector3(-10.83, 0.9, 4.15), Vector3(1.8, 1.4, 0.55), 0.0, "drip")
	cold.pipe([VALVE + Vector3(0.1, 0.05, 0), VALVE + Vector3(0.1, 0.66, 0), VALVE + Vector3(-0.32, 0.66, -0.2), VALVE + Vector3(-0.32, 0.0, -0.6)], 0.06, Props.STEEL)
	# Overflow drain across the floor: tank to raceway, rack sump to tank.
	var channel := _water("garden:rill-water", {"channel_flow": 0.4})
	var drains := SurfaceTool.new()
	drains.begin(Mesh.PRIMITIVE_TRIANGLES)
	for run: Vector2 in [Vector2(5.1, TANK.x + 1.5), Vector2(TANK.x - 1.5, -4.2)]:
		var corners: Array[Vector3] = [Vector3(run.x, 0.211, TANK.z - 0.17), Vector3(run.y, 0.211, TANK.z - 0.17), Vector3(run.y, 0.211, TANK.z + 0.17), Vector3(run.x, 0.211, TANK.z + 0.17)]
		var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(run.x - run.y, 0), Vector2(run.x - run.y, 1), Vector2(0, 1)]
		for index: int in [0, 1, 2, 0, 2, 3]:
			drains.set_normal(Vector3.UP)
			drains.set_uv(uvs[index])
			drains.add_vertex(corners[index])
		for bar in int((run.x - run.y) / 0.16): kit.detail.box(Vector3(run.y + 0.08 + 0.16 * float(bar), 0.214, TANK.z), Vector3(0.035, 0.02, 0.36), Props.IRON)
		for side: float in [-1.0, 1.0]: kit.detail.box(Vector3((run.x + run.y) * 0.5, 0.213, TANK.z + side * 0.21), Vector3(run.x - run.y, 0.03, 0.07), Props.IRON_LIGHT)
	_shadowless(world._mesh(drains.commit(), Vector3.ZERO, channel, false), "GardenRills")


# --- The tank ------------------------------------------------------------------------------

func _build_tank() -> void:
	var blocker: StaticBody3D = world._district_occlusion_blocker(world, "GardenTankOcclusion")
	world.occlusion_controller.begin_building()
	var solid := ColdKit.new(Kit.new(world))
	_tank_structure(solid)
	solid.kit.commit()
	world.get_node("SceneryDetail").name = "GardenTankTrim"
	world.occlusion_controller.finish_building(blocker)
	kit.blocker(TANK + Vector3(0, 0.8, 0), Vector3(2.9, 1.6, 2.9), 0.0, "drip")
	# Spill held by the bund.
	var pool := _water("garden:pond-water", {"bank": 0.0})
	var disc := CylinderMesh.new()
	disc.top_radius = 1.5
	disc.bottom_radius = 1.5
	disc.height = 0.02
	disc.radial_segments = 20
	_shadowless(world._mesh(disc, TANK + Vector3(0, 0.16, 0), pool, false), "GardenTankSpill")
	tank_glass = _moving(Tank, "garden:tank-glass")
	tank_glass.set_shader_parameter("fill_height", 2.15)
	_shadowless(world._mesh(ColdKit._turned([Vector2(TANK_RADIUS, 0.0), Vector2(TANK_RADIUS, TANK_HEIGHT)], 26, Color.WHITE), TANK + Vector3(0, TANK_FOOT, 0), tank_glass, false), "GardenTankGlass")
	tank_lights = ColdKit.new(Kit.new(world))
	for band: Vector3 in [Vector3(0, TANK_FOOT + 0.02, 0), Vector3(0, TANK_FOOT + TANK_HEIGHT, 0)]:
		for part in 14:
			if part in [4, 9]: continue
			var out := Basis(Vector3.UP, TAU * float(part) / 14.0)
			tank_lights.led(TANK + band + out * Vector3(0, 0, TANK_RADIUS + 0.10), Vector3(0.40, 0.035, 0.03), ACCENT, out, 0.55 if part == 2 else 1.0)
	tank_lights.kit.commit()
	# Pods on the limbs that found the way out through the lid.
	var pods := Kit.Sculpt.new()
	for limb: Array in [[Vector3(-1.55, 3.55, 0.75), 0.62], [Vector3(1.75, 3.75, 0.45), 0.72], [Vector3(-0.75, 3.35, 1.45), 0.44], [Vector3(1.15, 4.5, -0.7), 0.55], [Vector3(-1.35, 4.65, -0.5), 0.5], [Vector3(0.62, 3.2, 1.55), 0.36]]:
		Props.bell(pods, limb[0], limb[1])
	_shadowless(world._mesh(pods.mesh(), TANK, plant("tank-pods", 0.0015, 0.0, 5.0), false), "GardenTankPods")


func _tank_structure(solid: ColdKit) -> void:
	var trim := solid.kit.detail
	solid.drum("concrete", TANK + Vector3(0, 0.10, 0), 3.2, 0.2, Color("#66716b"))
	solid.drum("panel", TANK + Vector3(0, 0.44, 0), 2.62, 0.56, Color("#6b7f74"))
	solid.drum("plates", TANK + Vector3(0, TANK_FOOT - 0.02, 0), 2.46, 0.1, Props.STEEL)
	solid.drum("plates", TANK + Vector3(0, TANK_FOOT + TANK_HEIGHT + 0.06, 0), 2.46, 0.16, Props.STEEL)
	for strut in 6:
		var out := Basis(Vector3.UP, TAU * float(strut) / 6.0 + 0.52)
		trim.box(TANK + out * Vector3(0, TANK_FOOT + TANK_HEIGHT * 0.5, TANK_RADIUS + 0.09), Vector3(0.09, TANK_HEIGHT, 0.07), Props.IRON, out)
		trim.box(TANK + out * Vector3(0, 0.34, 1.36), Vector3(0.3, 0.36, 0.14), Props.IRON_LIGHT, out)
	# The lid was a pressure dome. Its two halves still hang off the hinge ring.
	for half: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.BACK, half * -1.05)
		trim.tube(TANK + Vector3(half * 1.32, TANK_FOOT + TANK_HEIGHT + 0.42, -0.1), 0.62, 0.40, 0.14, Props.STEEL.darkened(0.2), 9, lean)
	# What is folded up in there: roots round a pale husk with too many ribs.
	for root in 7:
		var turn := Basis(Vector3.UP, TAU * float(root) / 7.0)
		var points := Props.curve([turn * Vector3(0.55, 0.78, 0.0), turn * Vector3(0.88, 1.5, 0.2), turn * Vector3(0.42, 2.35, 0.36), turn * Vector3(0.52, 3.2, -0.1), turn * Vector3(0.30, 4.0, 0.0)], 3)
		for index in points.size(): points[index] += TANK
		Props.limb(trim, points, 0.12, 0.075, Props.BARK if root % 2 == 0 else Props.ROOT, 6)
	trim.ball(TANK + Vector3(0.02, 1.75, 0.1), 0.52, Color("#77806a"), Color("#5f6a55"), 10, 6, 1.45)
	for rib in 6: trim.tube(TANK + Vector3(0.0, 1.25 + 0.17 * float(rib), 0.22), 0.44, 0.44, 0.035, Color("#8f9880"), 10, Basis(Vector3.RIGHT, 0.24))
	trim.ball(TANK + Vector3(0.12, 2.62, 0.2), 0.27, Color("#77806a"), Color.TRANSPARENT, 9, 6)
	# Limbs over the rim, and roots that ran down the outside into the floor.
	for limb: Array in [
		[Vector3(-0.35, 3.9, 0.1), Vector3(-0.95, 4.55, 0.4), Vector3(-1.55, 4.1, 0.75), Vector3(-1.55, 3.58, 0.75)],
		[Vector3(0.35, 3.9, 0.1), Vector3(1.0, 4.7, 0.25), Vector3(1.75, 4.35, 0.45), Vector3(1.75, 3.78, 0.45)],
		[Vector3(-0.1, 3.9, 0.35), Vector3(-0.45, 4.3, 1.0), Vector3(-0.75, 3.9, 1.45), Vector3(-0.75, 3.38, 1.45)],
		[Vector3(0.2, 3.9, 0.35), Vector3(0.4, 4.15, 1.1), Vector3(0.62, 3.7, 1.55), Vector3(0.62, 3.22, 1.55)],
		[Vector3(0.2, 3.9, -0.2), Vector3(0.7, 5.0, -0.5), Vector3(1.15, 5.1, -0.7), Vector3(1.15, 4.52, -0.7)],
		[Vector3(-0.2, 3.9, -0.2), Vector3(-0.8, 5.1, -0.4), Vector3(-1.35, 5.2, -0.5), Vector3(-1.35, 4.68, -0.5)],
	]:
		var points := Props.curve([limb[0], limb[1], limb[2], limb[3]], 4)
		for index in points.size(): points[index] += TANK
		Props.limb(trim, points, 0.11, 0.03, Props.BARK, 6)
	for root in 9:
		var turn := Basis(Vector3.UP, TAU * float(root) / 9.0 + 0.2)
		var long := 2.2 + 0.9 * Props.scatter(float(root) * 3.1)
		var points := Props.curve([turn * Vector3(1.16, 1.3 + 1.4 * Props.scatter(float(root)), 0.1), turn * Vector3(1.30, 0.62, 0.0), turn * Vector3(1.55, 0.06, 0.12), turn * Vector3(long, 0.0, 0.3 * (Props.scatter(float(root) * 7.0) - 0.5))], 3)
		for index in points.size(): points[index] += TANK
		Props.limb(trim, points, 0.085, 0.02, Props.BARK if root % 3 != 0 else Props.ROOT, 5)
	# Level gauge, number plate and a stool someone sits on to watch it.
	trim.box(TANK + Vector3(-0.62, 0.46, 1.28), Vector3(0.62, 0.34, 0.06), Props.IRON, Basis(Vector3.UP, -0.45))


# --- North court -------------------------------------------------------------------------------

func _build_bud_court() -> void:
	var detail := kit.detail
	Props.harvest_bench(cold, BENCH, 0.0)
	kit.blocker(BENCH + Vector3(0, 0.8, 0), Vector3(3.0, 1.6, 0.9), 0.0, "spores")
	bag_hook = Props.drip_stand(cold, DRIP_STAND)
	kit.blocker(DRIP_STAND + Vector3(0, 0.8, 0), Vector3(0.4, 1.6, 0.4), 0.0, "drip")
	# The line from the bags runs along the floor and into the bud.
	cold.cable(DRIP_STAND + Vector3(0.1, 1.2, 0.05), DRIP_STAND + Vector3(0.7, 0.03, -0.35), 0.1, 0.022, Color("#3a7a62"))
	cold.cable(DRIP_STAND + Vector3(0.7, 0.03, -0.35), BUD + Vector3(-0.5, -0.05, 0.3), 0.01, 0.022, Color("#3a7a62"))
	# Raised troughs, still planted. Bays stay open for the camera, the court and the curtain.
	for span: Vector2 in [Vector2(-3.75, -1.90), Vector2(4.73, 7.05)]:
		var width := span.y - span.x
		var bed := Vector3((span.x + span.y) * 0.5, 0, -10.95)
		cold.slab("panel", bed + Vector3(0, 0.44, 0), Vector3(width, 0.48, 1.0), Color("#6b7f74"))
		cold.slab("planks", bed + Vector3(0, 0.67, 0), Vector3(width - 0.16, 0.06, 0.84), Color("#221f19"))
		kit.blocker(bed + Vector3(0, 0.9, 0), Vector3(width, 1.5, 1.0), 0.0, "spores")
	# Bench of soil under the closed bud: somebody built it a bed.
	cold.drum("concrete", BUD + Vector3(0, -0.04, 0), 1.9, 0.2, Color("#66716b"))
	kit.detail.tube(BUD + Vector3(0, 0.08, 0), 0.86, 0.78, 0.08, Props.SOIL, 12)
	kit.blocker(BUD + Vector3(0, 0.7, -0.05), Vector3(1.5, 1.6, 1.0), 0.0, "spores")
	cold.sign_board(Vector3(1.75, 1.0, -11.35), "夜芽庭 編號 313", Vector2(1.5, 0.34), Color("#1b2723"), Color("#b8d6c4"))
	detail.box(Vector3(1.75, 0.6, -11.4), Vector3(0.06, 0.8, 0.06), Props.IRON)
	# Glass from the breach, swept into a heap and left.
	for shard in 34:
		var at := Vector3(lerpf(-5.6, -1.4, Props.scatter(float(shard) * 1.9)), 0.215, lerpf(-11.5, -10.0, Props.scatter(float(shard) * 4.7)))
		var turn := Basis(Vector3.UP, float(shard) * 1.3)
		detail.sheet(at, at + turn * Vector3(0.2, 0.01, 0.03), at + turn * Vector3(0.07, 0.05, 0.17), Color("#87a094").darkened(0.3 * Props.scatter(float(shard))))


# --- East racks -----------------------------------------------------------------------------------

func _build_racks() -> void:
	var detail := kit.detail
	var sprigs := kit.batch("rack-sprigs", Props.sprig_mesh(), plant("sprigs", 0.05, 0.4))
	# Three frames of white growing tube against the east wall, stepped back as they rise.
	for frame: Vector2 in [Vector2(-8.6, -5.4), Vector2(-4.8, -1.2), Vector2(-0.6, 3.4)]:
		var long := frame.y - frame.x
		var middle := (frame.x + frame.y) * 0.5
		for end: float in [frame.x, middle, frame.y]:
			detail.box(Vector3(11.75, 1.25, end), Vector3(0.07, 2.1, 0.07), Props.IRON_LIGHT)
			detail.box(Vector3(11.5, 0.6, end), Vector3(0.07, 1.0, 0.07), Props.IRON_LIGHT, Basis(Vector3.BACK, 0.42))
		for shelf in 4:
			var at := Vector3(11.36 + 0.13 * float(shelf), 0.55 + 0.48 * float(shelf), middle)
			var ruined := shelf == 2 and frame.x < -8.0
			detail.tube(at, 0.085, 0.085, long, Color("#7f8f86").darkened(0.08 * float(shelf % 2)), 7, Basis(Vector3.RIGHT, PI * 0.5 + (0.13 if ruined else 0.0)))
			cold.led(at + Vector3(0.14, 0.30, 0), Vector3(0.03, 0.03, long * 0.94), Color("#7dffd0") if shelf != 1 else Color("#1d5a45"), Basis.IDENTITY, 0.5 if shelf == 3 else 1.0)
			if ruined: continue
			for plug in int(long / 0.42):
				if Props.scatter(float(plug) * 2.1 + float(shelf) + middle) < 0.14: continue
				sprigs.add(at + Vector3(-0.03, 0.06, -long * 0.5 + 0.22 + 0.42 * float(plug)), Vector3.ONE * (0.8 + 0.5 * Props.scatter(float(plug * 7 + shelf))), Basis(Vector3.UP, float(plug)))
		kit.blocker(Vector3(11.72, 1.0, middle), Vector3(0.7, 1.7, long + 0.1), 0.0, "spores")
	# Pump cabinet that feeds them, and hose down to the drain.
	cold.slab("panel", Vector3(4.72, 0.72, -3.4), Vector3(0.7, 1.05, 0.62), Color("#6b7f74"))
	kit.blocker(Vector3(4.72, 0.9, -3.4), Vector3(0.7, 1.5, 0.62), 0.0, "drip")
	detail.box(Vector3(4.72, 0.9, -3.08), Vector3(0.5, 0.34, 0.03), Props.IRON)
	cold.led(Vector3(4.60, 0.95, -3.06), Vector3(0.10, 0.05, 0.02), ACCENT, Basis.IDENTITY, 0.4)
	cold.led(Vector3(4.78, 0.95, -3.06), Vector3(0.10, 0.05, 0.02), Color("#235c48"))
	cold.pipe([Vector3(4.36, 0.5, -3.4), Vector3(4.05, 0.5, -3.4), Vector3(4.05, 0.24, -3.4)], 0.055, Props.STEEL)


# --- Small things ------------------------------------------------------------------------------------

func _build_clutter() -> void:
	var detail := kit.detail
	# Worn hazard corners mark where each interaction happens.
	for spot: Vector3 in [world.ENTRY, world.SWITCH, world.WETLAND, world.VINE, world.BUDS]:
		for side: float in [-1.0, 1.0]:
			detail.box(spot + Vector3(0.46 * side, 0.008, 0), Vector3(0.06, 0.012, 0.6), ColdKit.HAZARD.darkened(0.3))
	for x: float in [-3.93, 3.93]:
		for dash in 18:
			if Props.scatter(float(dash) * 3.1 + x) < 0.3: continue
			detail.box(Vector3(x, world.GROUND_Y + 0.004, -7.2 + 0.9 * float(dash)), Vector3(0.08, 0.01, 0.55), Color("#7e8d84"))
	cold.sign_board(Vector3(-10.75, 1.12, 4.42), "濕地床 藻池", Vector2(1.2, 0.3), Color("#1b2723"), Color("#b8d6c4"))
	cold.sign_board(Vector3(9.93, 1.05, -5.16), "藤蔓層", Vector2(0.9, 0.3), Color("#1b2723"), Color("#b8d6c4"))
	detail.box(Vector3(9.93, 0.62, -5.2), Vector3(0.06, 0.84, 0.06), Props.IRON)
	# South-west corner: culture benches. South-east: the filter locker.
	for bench: Array in [[Vector3(-8.0, 0.2, 9.0), 0.0, 3.2], [Vector3(-11.55, 0.2, 6.5), PI * 0.5, 2.4]]:
		var at: Vector3 = bench[0]
		var turn := Basis(Vector3.UP, float(bench[1]))
		var long: float = bench[2]
		cold.slab("plates", at + Vector3(0, 0.72, 0), Vector3(long, 0.06, 0.62), Props.STEEL, float(bench[1]))
		for end: float in [-0.46, 0.46]: detail.box(at + turn * Vector3(end * long, 0.36, 0), Vector3(0.08, 0.72, 0.5), Props.IRON, turn)
		for flask in 9:
			var spot := at + turn * Vector3(long * (-0.44 + 0.11 * float(flask)), 0.75, 0.14 * (float(flask % 3) - 1.0))
			var tall := 0.14 + 0.13 * Props.scatter(float(flask) * 2.7 + long)
			detail.tube(spot + Vector3(0, tall * 0.5, 0), 0.085, 0.035, tall, Color("#28443a"), 7)
			detail.tube(spot + Vector3(0, tall + 0.03, 0), 0.032, 0.036, 0.07, Color("#5d776b"), 6)
			if flask % 3 != 1: cold.led(spot + Vector3(0, 0.035, 0), Vector3(0.13, 0.05, 0.13), ACCENT if flask % 2 == 0 else Color("#2c8f6b"))
		kit.blocker(at + Vector3(0, 0.8, 0), Vector3(long + 0.1, 1.6, 0.66), float(bench[1]), "spores")
	_build_locker()
	# Oxygen gauge on the west wall. The needle belongs to garden_life.
	detail.box(GAUGE + Vector3(-0.06, 0, 0), Vector3(0.12, 0.9, 1.5), Props.IRON)
	cold.slab("panel", GAUGE + Vector3(0.18, -0.62, 0), Vector3(0.5, 0.9, 1.3), Color("#6b7f74"))
	kit.blocker(GAUGE + Vector3(0.18, -0.5, 0), Vector3(0.5, 1.6, 1.3), 0.0, "metal")
	gauge_pivot = GAUGE + Vector3(0.30, 0.34, 0.46)
	detail.box(GAUGE + Vector3(0.22, 0.34, 0), Vector3(1.0, 0.86, 0.9), Props.IRON)
	detail.tube(gauge_pivot, 0.36, 0.36, 0.04, Props.PAPER, 18, Basis(Vector3.RIGHT, PI * 0.5))
	for tick in 9:
		var turn := Basis(Vector3.BACK, 2.0 - 0.5 * float(tick))
		detail.box(gauge_pivot + turn * Vector3(0, 0.30, 0.03), Vector3(0.02, 0.07, 0.01), Props.RUBBER if tick < 7 else ColdKit.RUST, turn)
	cold.sign_board(GAUGE + Vector3(0.24, -0.26, 0.68), "供氧 892 人份", Vector2(1.0, 0.24), Color("#1b2723"), Color("#b8d6c4"))
	Props.coat_hooks(detail, Vector3(3.55, 0.2, 9.15), PI)
	# Drums, crates, a tipped trolley, hose: nobody finished the shift.
	cold.barrel(Vector3(-11.3, 0.2, 5.0), Color("#4f6558"))
	cold.barrel(Vector3(5.1, 0.2, 9.0), Color("#4f6558"))
	cold.barrel(Vector3(5.75, 0.2, 8.95), Color("#6b7f74"), true, 0.5)
	cold.crate(Vector3(11.5, 0.2, 4.35), 0.62, Color("#59645a"), 0.2)
	cold.crate(Vector3(4.65, 0.2, 5.0), 0.45, Color("#59645a"), 0.5)
	cold.crate(Vector3(-4.8, 0.2, -6.9), 0.5, Color("#59645a"), 0.35)
	cold.vent(Vector3(-3.9, 0.2, -11.6), 0.0, 0.7, Color("#6b7f74"))
	cold.cable(Vector3(-11.9, 2.9, -7.6), Vector3(-9.4, 4.9, 1.0), 0.8, 0.035)
	cold.cable(Vector3(11.9, 2.9, 5.3), Vector3(9.4, 4.9, 1.0), 0.6, 0.035)
	for hose: Array in [[Vector3(-3.4, 0.23, 6.9), Vector3(-4.0, 0.23, 8.8)], [Vector3(-3.4, 0.23, 6.9), Vector3(-2.7, 0.23, 7.9)], [Vector3(-2.7, 0.23, 7.9), Vector3(-3.6, 0.23, 9.2)]]:
		cold.cable(hose[0], hose[1], 0.0, 0.06, Color("#3d5a4c"))
	cold.stencil("藥植 07", Vector3(3.0, 0.2, -1.2), 0.42, Color("#8ea096"))
	cold.stencil("勿踏根", Vector3(-2.9, 0.2, -5.6), 0.38, Color("#8ea096"))
	cold.stencil("892", Vector3(-9.8, 0.2, -5.6), 0.6, Color("#8ea096"))
	# Specimen labels stuck in the floor joints, papers off a clipboard.
	for sheet in 16:
		var at := Vector3(lerpf(-3.7, 3.7, Props.scatter(float(sheet) * 2.3)), 0.212, lerpf(-7.2, 8.8, Props.scatter(float(sheet) * 5.9)))
		detail.box(at, Vector3(0.17, 0.006, 0.24), Props.PAPER.darkened(0.1 + 0.4 * Props.scatter(float(sheet))), Basis(Vector3.UP, float(sheet) * 2.1))


func _build_locker() -> void:
	# Used filters hang by number. Hook 39 is empty but for a slip of paper.
	var detail := kit.detail
	cold.slab("panel", LOCKER + Vector3(0, 0.95, 0.16), Vector3(2.5, 1.9, 0.24), Color("#5a6a61"))
	kit.blocker(LOCKER + Vector3(0, 0.95, 0.1), Vector3(2.5, 1.9, 0.5), 0.0, "metal")
	for slot in 40:
		var at := LOCKER + Vector3(-1.08 + 0.24 * float(slot % 10), 1.62 - 0.40 * float(slot / 10), 0.0)
		detail.box(at + Vector3(0, 0.11, 0.0), Vector3(0.03, 0.03, 0.1), Props.STEEL)
		if slot == 38:
			detail.box(at + Vector3(0, -0.02, -0.02), Vector3(0.15, 0.2, 0.01), Props.PAPER)
			continue
		if slot > 38: continue
		detail.tube(at + Vector3(0, -0.04, -0.02), 0.085, 0.085, 0.13, Color("#46534b").darkened(0.35 * Props.scatter(float(slot) * 1.9)), 8, Basis(Vector3.RIGHT, PI * 0.5))
		detail.tube(at + Vector3(0, -0.04, -0.09), 0.055, 0.055, 0.02, Color("#1c1d18"), 7, Basis(Vector3.RIGHT, PI * 0.5))


# --- Growth ----------------------------------------------------------------------------------------------

func _build_growth() -> void:
	var fronds := kit.batch("fronds", Props.frond_mesh(), plant("fronds", 0.07, 0.25))
	var broads := kit.batch("broads", Props.broad_mesh(), plant("broads", 0.05))
	var fungi := kit.batch("fungi", Props.fungus_mesh(), plant("fungi", 0.0))
	var stalks := kit.batch("stalks", Props.stalk_mesh(), plant("stalks", 0.012, 0.0, 4.0))
	var vines := kit.batch("vines", Props.vine_mesh(), plant("vines", 0.022))
	for row: Array in FRONDS: fronds.add(Vector3(row[0], row[1], row[2]), Vector3.ONE * float(row[3]), Basis(Vector3.UP, float(row[0]) * 1.7))
	for row: Array in BROADS:
		broads.add(Vector3(row[0], row[1], row[2]), Vector3.ONE * float(row[3]), Basis(Vector3.UP, float(row[2]) * 1.3))
		kit.contact(Vector3(row[0], row[1], row[2]), 1.3 * float(row[3]), 1.0 * float(row[3]))
	for row: Array in FUNGI: fungi.add(Vector3(row[0], row[1], row[2]), Vector3.ONE * (0.9 + 0.7 * Props.scatter(float(row[0]))), Basis(Vector3.UP, float(row[2])))
	for row: Array in STALKS:
		if not world.in_dress_reach(Vector2(float(row[0]), float(row[1]))): continue
		stalks.add(Vector3(row[0], TERRAIN_Y, row[1]), Vector3.ONE * float(row[2]), Basis(Vector3.UP, float(row[3])))
		kit.contact(Vector3(row[0], TERRAIN_Y, row[1]), 1.2 * float(row[2]), 0.9 * float(row[2]))
	for row: Array in VINES: vines.add(Vector3(row[0], row[1], row[2]), Vector3(1.0, float(row[3]), 1.0), Basis(Vector3.UP, float(row[2]) * 2.1 + float(row[0])))
	# Troughs of the north court, planted twice over.
	for row: Array in [[-3.3, 0.55], [-2.75, 0.7], [-2.2, 0.5], [5.1, 0.6], [5.7, 0.75], [6.35, 0.6], [6.8, 0.5]]:
		fronds.add(Vector3(float(row[0]), 0.7, -10.95), Vector3.ONE * float(row[1]), Basis(Vector3.UP, float(row[0])))


## 312 pots in two fields. Someone waters every one of them; no one says who.
func _build_pots() -> void:
	var pots := kit.batch("numbered-pots", Props.pot_mesh(), world._vertex_color_material("scenery-detail"))
	var seedlings := kit.batch("numbered-seedlings", Props.seedling_mesh(), plant("seedlings", 0.35, 0.0, 2.8))
	var clay: Array[Color] = [Color("#6d4a38"), Color("#7b5644"), Color("#5a4034"), Color("#69716a"), Color("#8b8f80"), Color("#3f4a45")]
	var number := 0
	for field in POT_FIELDS:
		for row in POT_ROWS:
			for column in POT_COLUMNS:
				var jitter := Vector2(Props.scatter(float(number) * 1.31) - 0.5, Props.scatter(float(number) * 2.77) - 0.5) * 0.13
				var at := Vector3(field.x + POT_STEP * float(column) + jitter.x, TERRAIN_Y, field.y + POT_STEP * float(row) + jitter.y)
				var size := 0.92 + 0.28 * Props.scatter(float(number) * 3.9)
				var fallen := number % 71 == 40
				var turn := Basis(Vector3.UP, float(number) * 2.4)
				if fallen: turn = turn * Basis(Vector3.BACK, 1.45)
				pots.add(at + Vector3(0, 0.13 if fallen else 0.0, 0), Vector3.ONE * size, turn, clay[int(Props.scatter(float(number) * 6.1) * 5.99)])
				if number != EMPTY_POT and not fallen:
					var dead := number in DEAD_POTS
					seedlings.add(at + Vector3(0, 0.22 * size, 0), Vector3.ONE * size * (0.7 + 0.75 * Props.scatter(float(number) * 4.7)), turn * Basis(Vector3.BACK, 0.9 if dead else 0.0), Color(0.75, 0.6, 0.45, 0.5) if dead else Color.WHITE)
				number += 1
		# Duckboards between the rows, and a stake with the running number.
		for row in [3, 7]: kit.detail.box(Vector3(field.x + 3.7, TERRAIN_Y + 0.02, field.y + POT_STEP * (float(row) + 0.5)), Vector3(8.2, 0.03, 0.12), Color("#3a4039"))
	for plate: Array in [["001–156", Vector3(-3.35, 0.42, 11.1)], ["157–312", Vector3(3.45, 0.42, 11.1)]]:
		cold.sign_board(plate[1], plate[0], Vector2(0.72, 0.22), Color("#1b2723"), Color("#b8d6c4"))
		kit.detail.box((plate[1] as Vector3) - Vector3(0, 0.2, 0.04), Vector3(0.05, 0.4, 0.05), Props.IRON)
	var cans: Array[Color] = [Color("#5f7f8a"), Color("#8b8f80"), Color("#7a5a44"), Color("#4f6558"), Color("#a08a4a"), Color("#59595f"), Color("#7f4a44")]
	for can in cans.size(): Props.watering_can(kit.detail, Vector3([-2.95, -3.25, 2.75, 3.1, -2.9, 2.8, 3.15][can], TERRAIN_Y, [12.4, 15.3, 13.2, 16.6, 18.3, 18.9, 11.9][can]), float(can) * 1.9, cans[can], 0.9 + 0.12 * float(can % 3))


## The specimen that left: a trunk of braided roots through the north wall,
## as thick as a doorway, still wearing the ring it was clamped with.
func _build_escapee() -> void:
	var growth := Kit.Sculpt.new()
	for strand in 7:
		var turn := Basis(Vector3.UP, TAU * float(strand) / 7.0)
		var knots: Array[Vector3] = [turn * Vector3(1.55, -0.1, 0.0), turn * Vector3(0.75, 0.9, 0.3), turn * Vector3(0.45, 2.1, 0.45), turn * Vector3(0.55, 3.5, -0.2), turn * Vector3(0.38, 4.9, 0.25), Vector3(0.35, 6.2, 0.1) + turn * Vector3(0.12, 0, 0)]
		Props.limb(growth, Props.curve(knots, 4), 0.42 - 0.03 * float(strand % 3), 0.16, Props.BARK if strand % 2 == 0 else Props.ROOT.darkened(0.25), 7)
		# A lit seam follows every other strand.
		if strand % 2 == 0:
			var seam := Props.curve(knots, 4)
			for index in seam.size() - 1: growth.ribbon(seam[index] + turn * Vector3(0.18, 0, 0.18) + Vector3(0, 0, 0.26), seam[index + 1] + turn * Vector3(0.16, 0, 0.16) + Vector3(0, 0, 0.24), 0.06, Props.LIT)
	# Crown: over the wall and back in through the missing roof lights, holding bells
	# the size of a person above the court.
	var crown := [
		[Vector3(0.1, 5.4, 0.3), Vector3(-1.7, 7.3, 2.6), Vector3(-2.7, 5.3, 4.3), 1.7], [Vector3(0.2, 5.8, 0.3), Vector3(-0.5, 7.9, 3.0), Vector3(-0.8, 5.9, 4.8), 2.0],
		[Vector3(0.4, 5.6, 0.3), Vector3(1.0, 7.7, 2.6), Vector3(1.5, 5.7, 4.4), 1.6], [Vector3(0.4, 5.0, 0.2), Vector3(2.4, 7.2, 1.8), Vector3(3.3, 5.8, 3.9), 1.9],
		[Vector3(0.4, 5.9, 0.0), Vector3(3.4, 7.7, 0.7), Vector3(5.6, 6.9, 1.4), 1.9], [Vector3(0.1, 5.2, 0.2), Vector3(-3.6, 7.0, 0.6), Vector3(-5.6, 6.2, 1.2), 1.8],
	]
	for limb: Array in crown:
		var tip: Vector3 = limb[2]
		Props.limb(growth, Props.curve([limb[0], limb[1], tip, tip - Vector3(0, 0.25, 0)], 5), 0.2, 0.05, Props.BARK, 6)
		Props.bell(growth, tip - Vector3(0, 0.25, 0), limb[3], Basis(Vector3.BACK, signf(tip.x) * 0.10))
	for blade in 11:
		var turn := Basis(Vector3.UP, 0.62 * float(blade) + 0.3)
		var root := Vector3(0.2, 1.9 + 0.38 * float(blade), 0.1) + turn * Vector3(0.4, 0, 0)
		var knee := root + turn * Vector3(1.0, 0.55, 0)
		Props.leaf(growth, root, knee, 0.62, Props.LEAF)
		Props.leaf(growth, knee - turn * Vector3(0.14, 0.06, 0), knee + turn * Vector3(1.0, -0.75, 0), 0.6, Props.LEAF_DARK if blade % 2 == 0 else Props.LEAF_LIGHT)
	_named_growth(growth, TRUNK, "GardenEscapee", 0.0011)
	# The arm that broke the wall reaches in over the court.
	var arm := Kit.Sculpt.new()
	for finger: Array in [
		[Vector3(0, 1.2, 0), Vector3(0.2, 2.5, 1.6), Vector3(0.1, 2.9, 3.4), Vector3(-0.4, 2.7, 4.6), 0.30, 0.8],
		[Vector3(0.2, 1.6, 0.2), Vector3(0.8, 3.0, 1.8), Vector3(1.3, 3.4, 3.4), Vector3(1.9, 3.0, 4.5), 0.24, 0.65],
		[Vector3(-0.1, 2.0, 0.2), Vector3(-0.5, 3.4, 1.8), Vector3(-1.0, 3.6, 3.2), Vector3(-1.6, 3.1, 4.3), 0.2, 0.55],
	]:
		Props.limb(arm, Props.curve([finger[0], finger[1], finger[2], finger[3]], 5), finger[4], 0.05, Props.BARK, 7)
		Props.bell(arm, finger[3], finger[5])
	for sucker in 5:
		var from := Vector3(-0.8 + 0.4 * float(sucker), 1.0, 2.8)
		Props.limb(arm, Props.curve([from, from + Vector3(0.05, 0.2, 0.7), from + Vector3(0.1 * float(sucker - 2), -0.55, 1.0), from + Vector3(0.22 * float(sucker - 2), -0.85, 1.7)], 3), 0.09, 0.02, Props.ROOT.darkened(0.3), 5)
	_named_growth(arm, TRUNK, "GardenBreachArm", 0.0)
	# The clamp ring, sheared off its bolts and carried up with the trunk.
	for part in 12:
		if part in [2, 3]: continue
		var out := Basis(Vector3.UP, TAU * float(part) / 12.0)
		kit.detail.box(TRUNK + Vector3(0.15, 3.35 + 0.05 * float(part % 6), 0) + out * Vector3(0, 0, 1.0), Vector3(0.56, 0.26, 0.1), Props.STEEL if part % 5 != 0 else ColdKit.RUST, out)
	kit.contact(TRUNK, 4.4, 3.4)
	cold.rubble(TRUNK + Vector3(1.9, 0, 1.7), 1.1, 11, Color("#6d7871"))
	cold.rubble(TRUNK + Vector3(-1.8, 0, 1.9), 0.9, 8, Color("#6d7871"))


func _named_growth(sculpt: Kit.Sculpt, at: Vector3, label: String, flex: float) -> void:
	var made: MeshInstance3D = world._mesh(sculpt.mesh(), at, plant(label, flex, 0.0, 9.0), false)
	made.name = label


# --- Outside -------------------------------------------------------------------------------------------------

func _build_plant_yard() -> void:
	var detail := kit.detail
	var body := Color("#64776c")
	# West: the air plant. One intake still turns; the other has been grown over.
	cold.slab("panel", Vector3(-15.6, 1.72, -3.4), Vector3(3.3, 3.2, 3.2), body)
	cold.slab("concrete", Vector3(-15.6, 0.16, -3.2), Vector3(3.9, 0.2, 4.2), Color("#69756e"))
	detail.tube(FAN - Vector3(0, 0, 0.06), 1.3, 1.3, 0.12, Props.RUBBER, 20, Basis(Vector3.RIGHT, PI * 0.5))
	for rib in 20:
		var turn := Basis(Vector3.BACK, TAU * float(rib) / 20.0)
		detail.box(FAN + turn * Vector3(0, 1.26, 0.12), Vector3(0.42, 0.10, 0.34), Props.IRON_LIGHT, turn)
	for bar in 2: detail.box(FAN + Vector3(0, 0, 0.27), Vector3(2.5, 0.05, 0.04), Props.IRON, Basis(Vector3.BACK, PI * 0.5 * float(bar) + 0.3))
	cold.led(Vector3(-14.35, 0.62, -1.76), Vector3(0.14, 0.14, 0.03), ACCENT, Basis.IDENTITY, 0.45)
	cold.sign_board(Vector3(-15.6, 3.12, -1.74), "供氧 892 人份", Vector2(2.4, 0.36), Color("#1b2723"), Color("#b8d6c4"))
	cold.slab("panel", Vector3(-16.0, 1.25, 4.6), Vector3(2.8, 2.3, 2.4), body.darkened(0.25))
	detail.tube(Vector3(-16.0, 1.3, 5.82), 0.9, 0.9, 0.08, Props.RUBBER, 16, Basis(Vector3.RIGHT, PI * 0.5))
	cold.pipe([Vector3(-15.6, 3.3, -4.2), Vector3(-15.6, 4.3, -4.2), Vector3(-12.6, 4.3, -4.2), Vector3(-12.2, 3.2, -4.2)], 0.34, Props.STEEL)
	cold.drum("corrugated", Vector3(-17.6, 3.6, -8.6), 1.1, 7.0, Color("#5a6660"))
	for hoop: float in [2.2, 4.4, 6.6]: detail.tube(Vector3(-17.6, hoop, -8.6), 0.6, 0.6, 0.12, ColdKit.RUST, 12)
	cold.ladder(Vector3(-17.0, TERRAIN_Y, -8.05), 6.4, 0.0)
	# East: nutrient tanks. The strips are their sight glasses; none is above half.
	for tank: Array in [[15.5, -6.4, 2.6, 4.6, 0.42], [15.2, -2.4, 2.2, 3.8, 0.16], [16.4, 5.4, 2.6, 4.2, 0.3]]:
		var at := Vector3(float(tank[0]), TERRAIN_Y, float(tank[1]))
		var wide: float = tank[2]
		var tall: float = tank[3]
		cold.drum("panel", at + Vector3(0, 0.4 + tall * 0.5, 0), wide, tall, body)
		cold.dome("panel", at + Vector3(0, 0.4 + tall, 0), wide, 0.5, body.darkened(0.1))
		cold.drum("concrete", at + Vector3(0, 0.2, 0), wide + 0.4, 0.4, Color("#69756e"))
		detail.box(at + Vector3(-0.2, 0.5 + tall * 0.5, wide * 0.5 + 0.02), Vector3(0.24, tall * 0.8, 0.08), Props.RUBBER)
		var level := tall * 0.76 * float(tank[4])
		cold.led(at + Vector3(-0.2, 0.52 + tall * 0.12 + level * 0.5, wide * 0.5 + 0.07), Vector3(0.12, level, 0.03), ACCENT)
		cold.ladder(at + Vector3(wide * 0.3, 0.3, wide * 0.44), tall, 0.5)
	cold.pipe([Vector3(15.5, 0.8, -5.0), Vector3(15.3, 0.8, -3.6)], 0.14, Props.STEEL)
	cold.pipe([Vector3(14.3, 2.6, -6.4), Vector3(13.1, 2.6, -6.4), Vector3(12.4, 2.6, -6.4)], 0.16, Props.STEEL)
	cold.pipe([Vector3(14.2, 1.9, -2.4), Vector3(13.1, 1.9, -2.4), Vector3(12.4, 1.9, -2.4)], 0.12, Props.STEEL)
	# Perimeter fence, pushed flat where the trunk came down on it.
	cold.fence(Vector3(-18.4, TERRAIN_Y, -18.4), Vector3(-7.4, TERRAIN_Y, -18.4), 2.2, Props.STEEL, false)
	cold.fence(Vector3(0.6, TERRAIN_Y, -18.4), Vector3(18.4, TERRAIN_Y, -18.4), 2.2, Props.STEEL, false)
	for rail in 7: detail.box(Vector3(-6.8 + 1.1 * float(rail), 0.22, -18.0 - 0.1 * float(rail % 2)), Vector3(1.0, 0.05, 0.05), Props.STEEL, Basis.from_euler(Vector3(0.1, 0.3 * float(rail % 3) - 0.3, 0.1)))


func _build_forecourt() -> void:
	var detail := kit.detail
	# A field station that came to bring the specimen back. Its door is open.
	cold.container(Vector3(-15.6, TERRAIN_Y, 12.6), 4.0, Color("#6d8176"), 0.12, false)
	cold.sign_board(Vector3(-15.35, 1.75, 13.98), "回收小組 三號", Vector2(1.7, 0.3), Color("#1b2723"), Color("#b8d6c4"), 0.12)
	cold.barrier(Vector3(-13.4, TERRAIN_Y, 15.8), 1.8, 0.5, true)
	cold.barrier(Vector3(-15.6, TERRAIN_Y, 17.0), 1.8, -0.2, true)
	cold.tape(Vector3(-13.0, TERRAIN_Y, 15.4), Vector3(-12.3, TERRAIN_Y, 11.0), 0.9)
	# Spent filters, tipped out by the sack.
	for filter in 46:
		var angle := 2.4 * float(filter)
		var far := 1.7 * sqrt(Props.scatter(float(filter) * 1.7))
		var at := Vector3(15.6 + cos(angle) * far, TERRAIN_Y + 0.12 + 0.75 * maxf(0.0, 1.0 - far / 1.5), 15.2 + sin(angle) * far * 0.8)
		detail.tube(at, 0.17, 0.17, 0.2, Color("#4c5a51").darkened(0.45 * Props.scatter(float(filter) * 3.3)), 8, Basis.from_euler(Vector3(float(filter) * 1.1, angle, 0.7)))
	kit.contact(Vector3(15.6, TERRAIN_Y, 15.2), 4.2, 3.4)
	cold.barrel(Vector3(13.4, TERRAIN_Y, 17.2), Color("#4f6558"), true, 0.8)
	cold.barrel(Vector3(-12.4, TERRAIN_Y, 20.0), Color("#4f6558"))
	cold.crate(Vector3(12.9, TERRAIN_Y, 12.3), 0.7, Color("#59645a"), 0.3)
	# Standpipe and hoses: every pot is within reach of the water.
	cold.pipe([Vector3(2.75, TERRAIN_Y, 10.4), Vector3(2.75, 1.05, 10.4), Vector3(3.05, 1.05, 10.4)], 0.05, Props.STEEL)
	for run: Array in [[Vector3(3.05, 0.95, 10.4), Vector3(3.4, 0.15, 12.4)], [Vector3(3.4, 0.15, 12.4), Vector3(3.2, 0.15, 15.8)], [Vector3(3.2, 0.15, 15.8), Vector3(-2.8, 0.18, 16.6)], [Vector3(-2.8, 0.18, 16.6), Vector3(-3.2, 0.15, 13.8)]]:
		cold.cable(run[0], run[1], 0.0, 0.055, Color("#3d5a4c"))
	cold.drip(Vector3(3.05, 1.0, 10.4), 0.8)
	cold.stencil("312", Vector3(-0.2, TERRAIN_Y + 0.02, 20.6), 0.9, Color("#8ea096"))
	for puddle: Array in [[-1.2, 13.4, 0.7], [0.8, 16.2, 0.5], [-1.6, 18.8, 0.6]]:
		cold.reflection(Vector3(float(puddle[0]), TERRAIN_Y + 0.012, float(puddle[1])), 0.7, ACCENT, 0.7, 0.18)


func _build_lights() -> void:
	# Each stands where something glows: tank, raceway, racks, bud, pots, benches.
	for lamp: Array in [
		[TANK + Vector3(0, 1.9, 2.1), 7.5, 1.25], [Vector3(-9.4, 0.9, 0.9), 6.5, 1.0], [Vector3(10.4, 1.8, -2.6), 6.5, 0.9],
		[BUD + Vector3(0, 1.5, 1.2), 6.5, 1.05], [Vector3(-7.4, 1.5, 14.2), 8.0, 1.0], [Vector3(7.4, 1.5, 14.2), 8.0, 1.0],
		[Vector3(-7.8, 1.7, 7.2), 5.5, 0.8], [Vector3(7.8, 1.9, 6.8), 5.5, 0.8],
	]: kit.lamp_light(lamp[0], lamp[1], PLANT_LIGHT, lamp[2])
	for sheet: Array in [[Vector3(-8.2, 0.9, 1.8), Vector2(8.0, 2.0)], [Vector3(0, 1.4, -10.9), Vector2(12.0, 3.0)], [Vector3(-7.2, 0.7, 18.4), Vector2(9.0, 1.6)], [Vector3(7.4, 0.7, 18.4), Vector2(9.0, 1.6)]]:
		var mist := cold.haze(sheet[0], sheet[1], Color("#3c8f74"), 0.14, Vector2(0.015, 0.03))
		if not _haze.has(mist.material_override): _haze.append(mist.material_override)
	# What little day there is comes down through the hole over the breach.
	cold.light_cone(Vector3(-4.6, 5.6, -11.2), Vector3(-3.4, 0.25, -9.4), 1.5, Color("#c9e8d8"), 0.10)
