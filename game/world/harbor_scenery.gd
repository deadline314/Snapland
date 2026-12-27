extends RefCounted
## Everything in the drowned container port that never moves on its own: basin,
## quays, wrecks, stacks, landmarks and clutter. Built once through the scenery
## and cold kits; it keeps the few parts the tide and the hour change.

const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/harbor_props.gd")
const Crane := preload("res://game/world/harbor_crane.gd")
const QUAY := preload("res://game/world/harbor_quay.gdshader")
const BASIN := preload("res://game/world/harbor_water.gdshader")
const SHIP_ART := "res://assets/world/harbor/wreck-ship.png"
const HEAP_ART := "res://assets/world/harbor/container-heap.png"
const POSTER_ART := "res://assets/world/harbor/notices.png"
## Silt that low water uncovers: the bank under the short cut, then flats nobody walks on.
const SANDBAR_BANK := Rect2(-9.55, -1.83, 6.1, 3.66)
const SANDBAR_SINK := 0.5
const FLAT_TOP := -0.2
const FLATS: Array[Rect2] = [Rect2(-4.7, -5.0, 10.0, 9.6), Rect2(6.0, 5.2, 2.6, 2.4), Rect2(-8.6, -7.6, 2.4, 2.0)]
const WATCHTOWER_AT := Vector3(2.4, 0.2, -2.4)
const TIDE_CLOCK_AT := Vector3(-12, 0.2, -2.7)
## Water-facing edges: from (x, z), to (x, z), outward (x, z), 1 for steel deck or 0 for concrete.
const EDGES := [
	[-15, -12, -15, 3.7, -1, 0, 0], [-15, 6.3, -15, 12, -1, 0, 0], [-15, 12, -9, 12, 0, 1, 0],
	[-15, -12, -5.25, -12, 0, -1, 0], [-2.75, -12, -1.25, -12, 0, -1, 0], [1.25, -12, 2.75, -12, 0, -1, 0], [5.25, -12, 9, -12, 0, -1, 0],
	[-9, -8, -9, -1.75, 1, 0, 0], [-9, 1.75, -9, 8, 1, 0, 0], [-9, -8, -1.1, -8, 0, 1, 0], [1.1, -8, 9, -8, 0, 1, 0],
	[-4, -4, -1.1, -4, 0, -1, 0], [1.1, -4, 4, -4, 0, -1, 0], [4, -4, 4, 4, 1, 0, 0], [-4, 4, 4, 4, 0, 1, 0],
	[-4, -4, -4, -1.75, -1, 0, 0], [-4, 1.75, -4, 4, -1, 0, 0],
	[15, -12, 15, 1.9, 1, 0, 1], [15, 3.6, 15, 12, 1, 0, 1], [9, -12, 10.75, -12, 0, -1, 1], [13.25, -12, 15, -12, 0, -1, 1], [-9, 12, 15, 12, 0, 1, 1],
	[9, -8, 9, 8, -1, 0, 1], [-9, 8, -5.25, 8, 0, -1, 1], [-2.75, 8, -1.25, 8, 0, -1, 1], [1.25, 8, 2.75, 8, 0, -1, 1], [5.25, 8, 9, 8, 0, -1, 1],
	[-1, -8, -1, -4, -1, 0, 1], [1, -8, 1, -4, 1, 0, 1],
]
## What is left of the railings: from x, z to x, z, share of bars missing.
const RAILS := [
	[-14.8, -11.7, -14.8, -5.0, 0.3], [-14.8, -3.6, -14.8, 2.8, 0.1], [-14.8, 7.0, -14.8, 11.8, 0.4],
	[-9.2, -7.7, -9.2, -6.0, 0.0], [-9.2, 2.0, -9.2, 3.6, 0.2],
	[-8.6, -8.2, -4.4, -8.2, 0.15], [-3.4, -8.2, -1.3, -8.2, 0.4], [1.3, -8.2, 5.0, -8.2, 0.1],
	[9.2, -7.6, 9.2, -3.4, 0.2], [9.2, -2.2, 9.2, 1.2, 0.5], [9.2, 4.4, 9.2, 7.6, 0.1],
	[14.8, -11.7, 14.8, -8.6, 0.2], [14.8, -6.0, 14.8, 1.5, 0.35], [14.8, 4.0, 14.8, 7.0, 0.0], [14.8, 9.2, 14.8, 11.8, 0.3],
	[-14.6, 11.8, -9.6, 11.8, 0.2], [-8.4, 11.8, -2.4, 11.8, 0.4], [-0.8, 11.8, 5.6, 11.8, 0.15], [7.0, 11.8, 14.6, 11.8, 0.3],
	[5.6, 8.2, 8.7, 8.2, 0.2], [-8.8, 8.2, -5.5, 8.2, 0.3],
	[3.8, -3.7, 3.8, -1.6, 0.2], [3.8, 0.6, 3.8, 3.7, 0.5], [0.4, 3.8, 3.7, 3.8, 0.2], [-3.8, 2.0, -3.8, 3.7, 0.0],
	[-0.92, -7.9, -0.92, -4.1, 0.1], [0.92, -7.9, 0.92, -4.1, 0.3],
]
## Six street lamps, the tower door and the searchlight make eight lights: all stay lit.
## The third value turns the arm.
const LAMP_POSTS := [
	[Vector3(-14.1, 0.2, 11.0), 1.0], [Vector3(-10.1, 0.2, 3.1), -1.0], [Vector3(2.4, 0.2, -8.75), -1.0],
	[Vector3(10.1, 0.2, -8.6), 1.0], [Vector3(10.1, 0.2, 4.0), 1.0], [Vector3(2.0, 0.2, 8.6), 1.0],
]
## Containers thrown about by the flood: x, y, z of the floor's middle, then
## turn, pitch and roll in radians, length, paint, open door.
const WRECKS := [
	# North basin and the water behind the booths.
	[-6.2, -1.25, -6.1, 0.45, 0.0, 0.20, 4.6, 0, false], [4.2, -1.5, -5.9, -0.3, 0.12, -0.12, 3.4, 2, true],
	[-9.4, -0.7, -14.6, 0.10, 0.0, 0.06, 6.0, 1, false, [0.55, -0.05, 4.6, 0, false]],
	[-13.2, -1.1, -15.2, 0.6, 0.1, -0.1, 4.6, 3, false], [1.8, -0.9, -15.4, -0.08, 0.0, -0.09, 6.0, 0, false, [0.5, 0.06, 4.6, 2, false]],
	[12.0, -0.8, -15.2, 0.22, 0.0, 0.10, 5.4, 1, false, [0.6, -0.07, 3.6, 5, true]],
	[16.8, -1.3, -12.6, 1.1, 0.1, 0.16, 4.6, 3, false],
	# East of the steel pier.
	[18.4, -0.62, -5.4, 1.45, 0.03, 0.05, 6.0, 0, false, [0.55, 0.04, 4.4, 4, false]], [18.6, -1.3, 8.8, 1.9, 0.14, 0.12, 4.6, 1, false],
	# West, beside the causeway, and the south water.
	[-18.6, -1.2, -7.4, 1.8, 0.1, 0.14, 5.2, 2, false], [-18.8, -1.45, 11.0, 0.7, 0.10, 0.16, 4.6, 0, false],
	[4.0, -1.55, 6.3, 0.18, 0.06, 0.10, 4.0, 3, false],
]
const CONTAINER_ROOF := 2.42
const TIMBER_HEIGHT := 0.14
## Freight chained down on the quays.
const CARGO: Array[Vector3] = [Vector3(14.0, 0.2, -7.4), Vector3(14.0, 0.2, 8.0), Vector3(-2.0, 0.2, -11.3), Vector3(8.3, 0.2, 11.0)]
## Flat clutter nobody trips over: rubble x, z, spread; drums x, z, tipped, turn; tyres x, z.
const RUBBLE := [[-10.2, -10.9, 0.7], [6.4, -9.0, 0.5], [13.9, 2.3, 0.6], [-3.3, -3.2, 0.6], [-8.2, 9.2, 0.45], [14.2, -4.0, 0.5]]
const DRUMS := [[-10.0, -6.8, false, 0.0], [-10.6, -7.3, true, 0.5], [9.8, 6.9, false, 0.0], [10.4, 7.3, false, 0.0], [-3.2, 3.2, true, 1.1], [3.3, 3.2, false, 0.0], [-7.6, -10.9, false, 0.0], [7.6, 11.2, true, 0.2], [14.2, 4.4, false, 0.0]]
const TYRES := [[-13.9, 6.9], [-13.6, 7.3], [9.7, 9.1], [3.2, -8.9], [-1.4, 11.2], [14.2, -9.6]]
## Puddled light needs something to fall from: leaks at x, y, z and how far they drop.
const LEAKS := [[-12.4, 2.2, -7.2, 2.0], [-12.4, 2.2, -10.4, 2.0], [-9.0, -0.1, -7.0, 0.3], [-9.0, -0.1, 0.0, 0.3], [9.0, -0.05, 2.0, 0.3], [9.0, -0.05, -5.0, 0.3], [6.4, 7.4, -8.9, 7.2], [7.9, 7.0, -10.6, 6.8], [4.1, -0.05, 1.0, 0.25]]
## Low cloud lying on the water: x, y, z, width, height, strength.
const FOG := [[-2.0, 1.4, -13.6, 34.0, 4.4, 0.30], [6.5, 0.7, -2.0, 9.0, 2.6, 0.20], [-6.5, 0.6, -5.2, 8.0, 2.0, 0.18], [18.5, 1.0, 0.0, 9.0, 4.0, 0.26], [-19.5, 0.9, 1.0, 10.0, 3.6, 0.26], [0.0, 0.5, 6.4, 18.0, 1.8, 0.16], [2.0, 3.6, -21.5, 44.0, 8.0, 0.34]]

var world: Node3D
var kit: Kit
var cold: Cold
var crane := Crane.new()
var sea: MeshInstance3D
var sandbar_bank: MeshInstance3D
var sandbar_body: StaticBody3D
var tide_label: Label3D
var tide_hand: MeshInstance3D
var tide_bell: MeshInstance3D
## Parts of the searchlight (see HarborProps.watchtower).
var searchlight: Dictionary
var quay_materials: Array[ShaderMaterial] = []
var _ground_y: float
var _low_water: float
var _origin: Vector2

func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	cold = Cold.new(kit)
	_ground_y = owner.GROUND_Y
	_low_water = owner.LOW_WATER
	_origin = Vector2(owner.position.x, owner.position.z) if owner.embedded_in != null else Vector2.ZERO
	kit.tint_glow("harbor", Props.SODIUM)

func build() -> void:
	_build_water_and_ground()
	await world.build_pause()
	_build_edges()
	await world.build_pause()
	_build_piers_and_docks()
	await world.build_pause()
	_build_landmarks()
	await world.build_pause()
	crane.build(world, kit, cold)
	await world.build_pause()
	_build_yard()
	await world.build_pause()
	_build_wrecks()
	await world.build_pause()
	_build_clutter()
	await world.build_pause()

## Everything the water level drives: basin height, wet silt, the bank and the gauge.
func apply_tide(eased: float, water_y: float) -> void:
	sea.position.y = water_y
	sandbar_bank.position.y = _ground_y - 0.02 - SANDBAR_SINK * eased
	world.sea_material.set_shader_parameter("tide", eased)
	kit.set_water_level(water_y)
	tide_hand.rotation.z = lerpf(0.95, -0.95, eased)

## Lamps, the searchlight and the wet ground follow the region's lamp level; the
## water and the puddles borrow the sky.
func apply_time_of_day(lamp_level: float, sky: Color, sunset := 0.0) -> void:
	kit.set_glow(0.7 + lamp_level * 2.6)
	cold.set_night(lamp_level, 0.3)
	Kit.set_emission(searchlight.lens, 1.0 + lamp_level * 3.2)
	searchlight.beam_material.set_shader_parameter("intensity", 0.02 + lamp_level * 0.36)
	world.sea_material.set_shader_parameter("sky_color", sky)
	world.sea_material.set_shader_parameter("sunset", sunset)
	for paving in quay_materials: paving.set_shader_parameter("sky_color", sky)

func deck() -> Material:
	return cold.material("grate")

## One worn paving per quay; see harbor_quay.gdshader.
func _paving(key: String, base: String, worn: String, look: Dictionary) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = QUAY
	for part: Array in [["base", base], ["worn", worn]]:
		var row: Array = Cold.SURFACES[part[1]]
		var path := "res://assets/world/cold/%s.png" % row[0]
		if ResourceLoader.exists(path): made.set_shader_parameter(part[0] + "_art", load(path))
		else: push_warning("Quay art is missing: " + path)
		made.set_shader_parameter(part[0] + "_metres", row[1])
	made.set_shader_parameter("origin", _origin)
	for setting: String in look: made.set_shader_parameter(setting, look[setting])
	world.material_cache["harbor:quay:" + key] = made
	world.component_motion.register_shader(made)
	quay_materials.append(made)
	return made

func _build_water_and_ground() -> void:
	var shoals: Array[Rect2] = [SANDBAR_BANK]
	shoals.append_array(FLATS)
	var basin := ShaderMaterial.new()
	basin.shader = BASIN
	basin.set_shader_parameter("land_rects", kit._pack_rects(world.LAND))
	basin.set_shader_parameter("land_count", mini(world.LAND.size(), 8))
	basin.set_shader_parameter("shoal_rects", kit._pack_rects(shoals))
	basin.set_shader_parameter("shoal_count", mini(shoals.size(), 8))
	basin.set_shader_parameter("origin", _origin)
	world.material_cache["harbor:basin"] = basin
	world.component_motion.register_shader(basin)
	world.sea_material = basin
	# On the island the bay is the island's own sea; the port keeps only its tidal basin.
	var plane := PlaneMesh.new()
	plane.size = Vector2(240, 240) if world.embedded_in == null else (world.BOUNDS as Rect2).size - Vector2(0.3, 0.3)
	sea = world._mesh(plane, Vector3(0, _low_water, 0), basin)
	sea.name = "HarborSea"
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var apron := _paving("apron", "concrete", "asphalt", {"base_tint": Color("#8b8c86"), "worn_tint": Color("#6f7577"), "bay": Vector2(6.0, 2.7), "bay_offset": Vector2(-15.0, -12.1), "rail_z": Vector2(-11.55, -8.75), "flood": 0.035})
	var steel := _paving("steel", "plates", "concrete", {"base_tint": Color("#717a7c"), "worn_tint": Color("#6a665d"), "bay": Vector2(3.0, 100.0), "bay_offset": Vector2(0.4, -50.0), "flood": 0.02})
	var planks := _paving("planks", "planks", "plates", {"base_tint": Color("#7d7061"), "worn_tint": Color("#5d6567"), "flood": 0.045})
	var footing := _paving("footing", "concrete", "tile", {"base_tint": Color("#85857d"), "worn_tint": Color("#6b706b"), "flood": 0.05})
	var bridge := _paving("bridge", "grate", "plates", {"base_tint": Color("#6d7576"), "worn_tint": Color("#5c5a54"), "flood": -0.2})
	var floors: Array[Material] = [apron, steel, apron, planks, footing, bridge]
	for index in range(world.LAND.size()):
		var rect: Rect2 = world.LAND[index]
		var shore: MeshInstance3D = world._box(Vector3(rect.get_center().x, _ground_y - 0.3, rect.get_center().y), Vector3(rect.size.x, 0.6, rect.size.y), Props.BONE, true)
		shore.material_override = floors[index]
		shore.name = "HarborShore%d" % index
	# The short cut's footing is a fixed body; only its silt sinks with the tide.
	var sandbar: Rect2 = world.SANDBAR
	sandbar_body = kit.blocker(Vector3(sandbar.get_center().x, _ground_y - 0.3, sandbar.get_center().y), Vector3(sandbar.size.x, 0.6, sandbar.size.y))
	sandbar_body.name = "LowTideSandbar"
	var silt := kit.shore_ground("silt", Color("#4d463b"), Color("#26261f"))
	sandbar_bank = kit.mound(SANDBAR_BANK, _ground_y - 0.02, 0.85, 1.2, silt, 1.3)
	sandbar_bank.name = "LowTideSandbarBank"
	for index in range(FLATS.size()):
		kit.mound(FLATS[index], FLAT_TOP, 0.55, 1.25, silt, 2.1 * float(index + 1))
	# Duckboards and a drowned trolley mark the way across.
	for plank in 6:
		cold.slab("planks", Vector3(-8.5 + plank * 0.82, 0.19, 0.1 * sin(plank * 2.1)), Vector3(0.66, 0.05, 1.05), Props.WOOD.lightened(0.18), 0.12 * sin(plank * 1.7))

## Concrete edges get a chipped coping and bollards; steel decks a kerb and piles.
## Every wall carries a slime band that only low water uncovers.
func _build_edges() -> void:
	var coping := kit.surface(cold.material("concrete"))
	var kerb := kit.surface(cold.material("plates"))
	var band_y: float = (_low_water + world.HIGH_WATER) * 0.5
	for number in EDGES.size():
		var edge: Array = EDGES[number]
		var from := Vector2(float(edge[0]), float(edge[1]))
		var to := Vector2(float(edge[2]), float(edge[3]))
		var outward := Vector2(float(edge[4]), float(edge[5]))
		var steel_edge := int(edge[6]) == 1
		var middle := (from + to) * 0.5
		var length := from.distance_to(to)
		var along_x := is_zero_approx(outward.x)
		var band_at := middle + outward * 0.02
		kit.detail.box(Vector3(band_at.x, band_y, band_at.y), _edge_size(length, 0.3, 0.05, along_x), Color("#20251d"))
		if steel_edge:
			var kerb_at := middle - outward * 0.07
			kerb.add(Vector3(kerb_at.x, _ground_y + 0.03, kerb_at.y), _edge_size(length, 0.16, 0.16, along_x), Basis.IDENTITY, Props.RUST.lightened(0.1))
			var count := maxi(1, roundi(length / 2.3))
			for index in range(count):
				var pile_at := from.lerp(to, (float(index) + 0.5) / float(count)) + outward * 0.17
				kit.posts().add(Vector3(pile_at.x, -0.25, pile_at.y), Vector3(0.3, 1.24, 0.3), Basis.IDENTITY, Props.RUST.darkened(0.15 * (index % 2)))
				if index % 2 == 0: Props.tyre(kit, Vector3(pile_at.x, -0.05, pile_at.y) + Vector3(outward.x, 0, outward.y) * 0.2, Basis(Vector3.BACK, PI * 0.5) if not along_x else Basis(Vector3.RIGHT, PI * 0.5))
		else:
			var coping_at := middle - outward * 0.15
			coping.add(Vector3(coping_at.x, _ground_y, coping_at.y), _edge_size(length, 0.1, 0.42, along_x), Basis.IDENTITY, Props.BONE.darkened(0.1))
			var chips := int(length / 1.1)
			for index in range(chips):
				if index % 4 == 3: continue
				var chip := from.lerp(to, (float(index) + 0.5) / float(chips)) - outward * 0.12
				kit.detail.box(Vector3(chip.x, _ground_y + 0.054, chip.y), _edge_size(0.46, 0.008, 0.2, along_x), Color("#7d6126").darkened(0.1 * (index % 3)))
			var bollards := int(length / 4.6)
			for index in range(bollards):
				var bollard_at := from.lerp(to, (float(index) + 0.5) / float(bollards)) - outward * 0.24
				Props.bollard(kit, Vector3(bollard_at.x, _ground_y, bollard_at.y), (index + number) % 2 == 0)
	for rail: Array in RAILS:
		cold.railing(Vector3(rail[0], _ground_y, rail[1]), Vector3(rail[2], _ground_y, rail[3]), 0.95, Props.RUST.lerp(Props.STEEL, 0.45), rail[4], false)

func _edge_size(length: float, height: float, width: float, along_x: bool) -> Vector3:
	return Vector3(length, height, width) if along_x else Vector3(width, height, length)

func _build_piers_and_docks() -> void:
	# The causeway is the way back to the welcome avenue.
	_causeway(Rect2(-47, 3.8, 32, 2.4) if world.embedded_in == null else world._site.approach)
	# The patrol boat hangs off the causeway rail by two chains.
	cold.chain(Vector3(-20.7, 0.62, 1.2), Vector3(-20.2, 0.62, 3.9), 0.35)
	cold.chain(Vector3(-19.4, 0.55, 0.9), Vector3(-17.9, 0.62, 3.9), 0.4)
	_broken_jetty(Vector3(-7.6, 0, 12), Vector3.BACK, 5.6)
	_broken_jetty(Vector3(15, 0, 2.75), Vector3.RIGHT, 5.2)
	for dock: Vector3 in [world.SHORE_DOCK, world.LIGHTHOUSE_DOCK]:
		kit.surface(cold.material("grate")).add(dock + Vector3(0, 0.02, 0), Vector3(3.6, 0.04, 3.6), Basis.IDENTITY, Props.STEEL.lightened(0.2))
		for side: float in [-1.0, 1.0]:
			for step in 8:
				var paint := Cold.HAZARD.darkened(0.3) if step % 2 == 0 else Props.DARK
				kit.detail.box(dock + Vector3(side * 1.8, 0.035, -1.62 + step * 0.46), Vector3(0.14, 0.07, 0.46), paint)
				kit.detail.box(dock + Vector3(-1.62 + step * 0.46, 0.035, side * 1.8), Vector3(0.46, 0.07, 0.14), paint)
	Props.stencil(world, "候船", world.SHORE_DOCK + Vector3(0, 0.05, 0.9), 0.62)
	# Steps run down into the basin and keep going.
	for step in range(4):
		kit.surface(cold.material("concrete")).add(Vector3(-8.8 + 0.4 * float(step), 0.06 - 0.14 * float(step), -4.6), Vector3(0.4, 0.14, 1.5), Basis.IDENTITY, Props.BONE.darkened(0.08 * step))

## Grated causeway on piles, one railing whole and one half gone, lamps on poles.
func _causeway(rect: Rect2) -> void:
	var middle := Vector3(rect.get_center().x, -0.01, rect.get_center().y)
	kit.surface(deck()).add(middle, Vector3(rect.size.x, 0.3, rect.size.y), Basis.IDENTITY, Props.STEEL.lightened(0.16))
	var from := Vector3(rect.position.x, 0.14, rect.position.y + 0.1)
	var to := Vector3(rect.end.x, 0.14, rect.position.y + 0.1)
	var across := Vector3(0, 0, rect.size.y - 0.2)
	cold.railing(from, to, 0.95, Props.STEEL, 0.05, false)
	cold.railing(from + across, from.lerp(to, 0.42) + across, 0.95, Props.RUST, 0.4, false)
	cold.railing(from.lerp(to, 0.56) + across, to + across, 0.95, Props.RUST, 0.3, false)
	cold.tape(from.lerp(to, 0.42) + across, from.lerp(to, 0.56) + across)
	var count := maxi(2, roundi(rect.size.x / 2.6))
	for index in range(count + 1):
		var share := float(index) / float(count)
		for side: Vector3 in [Vector3.ZERO, across]:
			var at := from.lerp(to, share) + side
			kit.posts().add(Vector3(at.x, -0.6, at.z), Vector3(0.26, 1.4, 0.26), Basis.IDENTITY, Props.RUST.darkened(0.2))
		if index % 2 == 1:
			var lamp := from.lerp(to, share) + Vector3(0, 0, -0.1)
			kit.detail.tube(lamp + Vector3(0, 1.0, 0), 0.04, 0.04, 2.0, Props.STEEL, 6)
			kit.detail.box(lamp + Vector3(0, 2.06, 0.1), Vector3(0.3, 0.08, 0.26), Props.DARK)
			kit.glow.box(lamp + Vector3(0, 2.0, 0.12), Vector3(0.22, 0.06, 0.18), Props.SODIUM)
			cold.pool(lamp + Vector3(0, 0, 0.7), 1.2, Props.SODIUM, 0.3)
			cold.reflection(Vector3(lamp.x, _low_water + 0.2, rect.end.y + 0.1), 2.0, Props.SODIUM, 0.7, 0.5, false)
	for run: float in [0.2, 0.9]: cold.pipe([Vector3(rect.position.x, -0.1, rect.position.y - 0.12 - run * 0.2), Vector3(rect.end.x, -0.1, rect.position.y - 0.12 - run * 0.2)] as Array[Vector3], 0.09, Props.RUST.darkened(run * 0.2))

## A jetty that let go: loose boards on leaning piles, taped off at the quay.
func _broken_jetty(from: Vector3, direction: Vector3, length: float) -> void:
	var across := Vector3(direction.z, 0, direction.x)
	var turn := Basis(across, Vector3.UP, across.cross(Vector3.UP))
	var boards := int(length / 0.36)
	for index in boards:
		if index in [4, 7, 8, 11]: continue
		var share := float(index) / boards
		var sag := share * share * 0.55
		kit.surface(cold.material("planks")).add(from + direction * (0.2 + index * 0.36) + Vector3(0, 0.1 - sag, 0), Vector3(1.75, 0.09, 0.3), turn * Basis(Vector3.BACK, 0.09 * sin(index * 2.3)), Props.WOOD.lightened(0.16 + 0.1 * (index % 2)))
	for index in 4:
		for side: float in [-0.85, 0.85]:
			kit.posts().add(from + direction * (0.3 + index * length / 3.4) + across * side + Vector3(0, 0.1 - index * 0.12, 0), Vector3(0.22, 1.7, 0.22), Basis(direction, 0.08 * side * index), Props.WOOD.darkened(0.2))
	cold.tape(from - direction * 0.3 - across * 0.95 + Vector3(0, _ground_y, 0), from - direction * 0.3 + across * 0.95 + Vector3(0, _ground_y, 0))

func _build_landmarks() -> void:
	searchlight = Props.watchtower(world, kit, cold, WATCHTOWER_AT)
	var clock := Props.tide_clock(world, kit, cold, TIDE_CLOCK_AT)
	tide_hand = clock.hand
	tide_bell = clock.bell
	tide_label = cold.sign_board(TIDE_CLOCK_AT + Vector3(0, 0.72, 0.42), "退潮 · 沙洲可通行", Vector2(2.3, 0.36), Color("#12181a"), Color("#ffb164"))
	# The way out: a scaffold sign with two dead cameras.
	var exit_sign := Vector3(-13.2, _ground_y, 3.45)
	for x: float in [-1.2, 1.2]: kit.detail.tube(exit_sign + Vector3(x, 1.3, -0.05), 0.05, 0.05, 2.6, Props.STEEL, 6)
	cold.sign_board(exit_sign + Vector3(0, 2.3, 0), "返回迎賓大道", Vector2(2.5, 0.5), Color("#27302f"), Props.BONE.lightened(0.2))
	for x: float in [-1.2, 1.2]: kit.detail.box(exit_sign + Vector3(x, 2.68, 0.1), Vector3(0.18, 0.16, 0.36), Props.BONE.darkened(0.35), Basis(Vector3.UP, x * 0.5) * Basis(Vector3.RIGHT, 0.4))
	Props.signpost(world, kit, Vector3(-13.6, _ground_y, 7.6), "渡船 → 燈塔", 1.6)
	Props.signpost(world, kit, Vector3(0.9, _ground_y, 3.3), "渡船 → 岸邊", 1.6)
	Props.signpost(world, kit, Vector3(-9.4, _ground_y, -11.3), "燈塔 →", 1.1)
	# The prism game: the tower's spare lens, bolted to a tripod.
	var lens := Vector3(3.3, _ground_y, -0.9)
	for leg in 3:
		var out := Basis(Vector3.UP, leg * TAU / 3.0 + 0.4) * Vector3(0.36, 0, 0)
		kit.detail.tube(lens + out * 0.5 + Vector3(0, 0.45, 0), 0.035, 0.035, 1.0, Props.STEEL, 6, Cold._along(Vector3(0, 0.95, 0) - out))
	for ring in 4: kit.detail.tube(lens + Vector3(0, 1.2, -0.06 + ring * 0.05), 0.46 - ring * 0.1, 0.46 - ring * 0.1, 0.06, [Props.STEEL.darkened(0.2), Color("#8fa39d"), Color("#b9c6bd"), Props.SODIUM][ring], 14, Basis(Vector3.RIGHT, PI * 0.5 - 0.25))
	kit.contact(lens, 1.2, 1.0)
	cold.sign_board(lens + Vector3(0.0, 1.98, -0.05), "燈塔折光", Vector2(1.5, 0.4), Color("#12181a"), Color("#ffd9a8"))
	cold.neon_frame(lens + Vector3(0.0, 1.98, 0.02), Vector2(1.56, 0.46), Props.SODIUM, 0.0, 0.7)
	for post in LAMP_POSTS: Props.sodium_mast(kit, cold, post[0], post[1])

## The container yard on the west quay, and the people who live in it.
func _build_yard() -> void:
	cold.container(Vector3(-13.55, _ground_y, -9.2), 4.9, Props.RUST, PI * 0.5)
	cold.container(Vector3(-13.7, _ground_y + 2.42, -8.9), 4.4, Props.GREEN, PI * 0.5 + 0.06, false)
	cold.container(Vector3(-13.3, _ground_y + 4.84, -9.5), 3.6, Props.SLATE, PI * 0.5 - 0.22, false)
	cold.container(Vector3(-13.7, _ground_y, -4.85), 2.7, Props.OCHRE, PI * 0.5)
	cold.tumbled_container(Transform3D(Basis.from_euler(Vector3(0.0, PI * 0.5 + 0.12, 0.05)), Vector3(-13.9, _ground_y + 2.42, -5.0)), 2.7, Color("#4f2f2a"), true)
	cold.ladder(Vector3(-12.4, _ground_y, -6.55), 4.8, 0.0, Props.STEEL)
	# A window cut in the second storey, washing on the cable, a chimney.
	kit.detail.box(Vector3(-12.55, _ground_y + 3.75, -8.2), Vector3(0.06, 0.62, 0.9), Color("#080b0c"))
	kit.glow.box(Vector3(-12.51, _ground_y + 3.7, -8.3), Vector3(0.02, 0.3, 0.5), Props.SODIUM.darkened(0.25))
	Props.tarp(kit, Vector3(-12.45, _ground_y + 2.36, -7.3), Vector2(2.4, 1.0), PI * 0.5, Props.SLATE.darkened(0.1))
	cold.pipe([Vector3(-14.2, _ground_y + 4.7, -7.2), Vector3(-14.2, _ground_y + 6.3, -7.2)] as Array[Vector3], 0.09, Props.RUST)
	cold.haze(Vector3(-14.0, _ground_y + 7.2, -7.2), Vector2(1.8, 2.6), Color("#6d7674"), 0.4, Vector2(0.02, -0.14))
	for line in 2:
		var from := Vector3(-12.6, _ground_y + 4.5, -9.8 + line * 1.8)
		cold.cable(from, Vector3(-9.6, _ground_y + 3.4 - line * 0.5, -9.0 + line * 0.4), 0.35, 0.022)
	for item in 4: Props.tarp(kit, Vector3(-11.9 + item * 0.55, _ground_y + 3.95 - item * 0.1, -9.45), Vector2(0.4, 0.55), 0.0, [Props.BONE, Props.SLATE, Props.RUST, Props.BONE.darkened(0.3)][item])
	Props.bedroll(kit, cold, Vector3(-11.75, _ground_y, -5.15), 1.35)
	Props.stencil(world, "0312", Vector3(-12.41, _ground_y + 1.35, -10.1), 0.62, Basis(Vector3.UP, PI * 0.5), Color("#c3bba8"))
	# Notices on the long side facing the walk, straight onto the steel.
	_notice(Vector3(-12.38, _ground_y + 1.2, -9.2), 1, PI * 0.5)
	_notice(Vector3(-12.38, _ground_y + 1.15, -4.7), 4, PI * 0.5)

## One of the eight painted notices, 0 to 7, on a wall that faces `yaw`.
func _notice(at: Vector3, number: int, yaw := 0.0, height := 0.95) -> void:
	if not ResourceLoader.exists(POSTER_ART): return
	cold.card(POSTER_ART, at - Vector3(0, height * 0.6, 0), height, yaw, {"fill": 0.10}, Rect2(Vector2(number % 4, floori(number / 4.0)) * Vector2(96, 144), Vector2(96, 144)))

func _wreck_frame(wreck: Array) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(wreck[4], wreck[3], wreck[5])), Vector3(wreck[0], wreck[1], wreck[2]))

## `load`: metres along the lower container's roof, yaw against it, length, paint, doors
## open. It lies in the lower one's own frame, so however that one leans the load sits
## flat on its roof with timbers between (ART-154).
func _stack_container(under: Transform3D, load: Array) -> void:
	var roof := under * Transform3D(Basis.IDENTITY, Vector3(load[0], CONTAINER_ROOF, 0))
	for side: float in [-0.36, 0.0, 0.36]:
		kit.detail.box(roof * Vector3(side * float(load[2]), TIMBER_HEIGHT * 0.5, 0), Vector3(0.2, TIMBER_HEIGHT, 2.3), Props.WOOD.lightened(0.12), roof.basis)
	var frame := roof * Transform3D(Basis(Vector3.UP, load[1]), Vector3(0, TIMBER_HEIGHT, 0))
	cold.tumbled_container(frame, load[2], Props.PAINTS[load[3]], load[4])

func _build_wrecks() -> void:
	for wreck: Array in WRECKS:
		cold.tumbled_container(_wreck_frame(wreck), wreck[6], Props.PAINTS[wreck[7]], wreck[8])
		if wreck.size() > 9: _stack_container(_wreck_frame(wreck), wreck[9])
	# Far side of the bay: the ship that brought the cargo, and what slid off it.
	if ResourceLoader.exists(SHIP_ART): cold.card(SHIP_ART, Vector3(-3.0, -0.9, -19.4), 6.4, 0.0, {"fill": 0.42, "tint": Color("#c3cbc9")})
	if ResourceLoader.exists(HEAP_ART):
		cold.card(HEAP_ART, Vector3(15.5, -1.2, -18.8), 7.0, 0.0, {"fill": 0.16, "tint": Color(1.3, 1.29, 1.24)})
		cold.card(HEAP_ART, Vector3(-19.2, -1.6, -15.4), 6.2, 0.35, {"fill": 0.16, "tint": Color(1.24, 1.25, 1.22)}, Rect2())
	for band: Array in FOG: cold.haze(Vector3(band[0], band[1], band[2]), Vector2(band[3], band[4]), Color("#55656a"), band[5], Vector2(0.010, 0.006))
	# Chains that still hold something under the water.
	for run: Array in [[Vector3(-9.1, 0.3, -5.6), Vector3(-7.3, -0.4, -5.9)], [Vector3(4.05, 0.2, 2.2), Vector3(6.0, -0.4, 3.6)], [Vector3(15.1, 0.3, -5.2), Vector3(16.6, -0.1, -5.4)], [Vector3(8.6, 0.3, 8.1), Vector3(6.6, 0.3, 6.6)], [Vector3(-15.1, 0.3, -6.4), Vector3(-17.2, -0.2, -7.0)]]:
		cold.chain(run[0], run[1], 0.35, Props.RUST)

func _build_clutter() -> void:
	for index in range(CARGO.size()):
		Props.cargo(kit, CARGO[index], index)
		kit.blocker(CARGO[index] + Vector3(0, 0.9, 0.2), Vector3(1.5, 1.8, 1.6), 0.0, "crate")
	for heap: Array in RUBBLE: cold.rubble(Vector3(heap[0], _ground_y, heap[1]), heap[2], 8, Props.BONE.darkened(0.2))
	for drum: Array in DRUMS:
		var at := Vector3(drum[0], _ground_y, drum[1])
		cold.barrel(at, Props.PAINTS[int(absf(at.x * 3.0)) % 4], drum[2], drum[3])
		if not drum[2]: kit.blocker(at + Vector3(0, 0.75, 0), Vector3(0.5, 1.5, 0.5), 0.0, "drum")
	for at: Array in TYRES: Props.tyre(kit, Vector3(at[0], _ground_y + 0.1, at[1]))
	for leak: Array in LEAKS: cold.drip(Vector3(leak[0], leak[1], leak[2]), leak[3])
	# Barriers that funnel the queue past the counting desk.
	cold.barrier(Vector3(-10.2, _ground_y, 7.2), 1.7, 0.1, true)
	cold.barrier(Vector3(10.4, _ground_y, -6.7), 1.7, -0.15, true)
	cold.barrier(Vector3(7.0, _ground_y, 9.3), 1.6, 0.35)
	cold.tape(Vector3(11.4, _ground_y, -7.4), Vector3(13.2, _ground_y, -6.2))
	Props.bench(kit, Vector3(-3.2, _ground_y, -9.0), 0.0)
	Props.bench(kit, Vector3(9.8, _ground_y, 0.2), -PI * 0.5)
	# Shoes left in a row at the edge, toes to the water.
	for pair in 5:
		for foot: float in [-0.08, 0.08]: kit.detail.box(Vector3(14.35, _ground_y + 0.05, -2.6 + pair * 0.55 + foot), Vector3(0.28, 0.09, 0.1), [Props.DARK, Props.WOOD, Props.RUST, Props.SLATE, Props.BONE.darkened(0.3)][pair], Basis(Vector3.UP, 0.1 * sin(pair * 2.0 + foot * 9.0)))
	# Hose and pump that keep the basin where it is.
	cold.pipe([Vector3(-8.6, 0.32, 10.9), Vector3(-6.0, 0.32, 11.3), Vector3(-4.2, 0.32, 11.2), Vector3(-4.0, 0.32, 12.3)] as Array[Vector3], 0.1, Props.DARK.lightened(0.08), false)
	cold.slab("panel", Vector3(-8.6, _ground_y + 0.45, 10.7), Vector3(1.3, 0.9, 0.8), Props.OCHRE, 0.1)
	kit.blocker(Vector3(-8.6, _ground_y + 0.75, 10.7), Vector3(1.4, 1.5, 0.9), 0.0, "crate")
	cold.vent(Vector3(-8.6, _ground_y + 0.5, 11.12), 0.1, 0.6, Props.BONE.darkened(0.35))
	# Stencils: orders nobody took down.
	Props.stencil(world, "禁止停留", Vector3(-12.0, _ground_y + 0.03, 6.75), 0.5)
	Props.stencil(world, "吊掛作業中", Vector3(7.2, _ground_y + 0.03, -9.4), 0.42)
	Props.stencil(world, "03", Vector3(12.0, _ground_y + 0.03, -2.2), 1.3)
	Props.stencil(world, "排隊", Vector3(0.0, _ground_y + 0.03, 11.2), 0.55)
	for index in 4: _notice([Vector3(-8.65, 0.75, -11.93), Vector3(9.6, 0.75, -11.93), Vector3(8.7, 0.75, -11.93), Vector3(-7.7, 0.75, -11.93)][index], [6, 0, 7, 5][index], 0.0, 1.05)
	for board: Vector3 in [Vector3(-8.2, 1.0, -12.0), Vector3(9.15, 1.0, -12.0)]: cold.slab("panel", board, Vector3(2.3, 1.5, 0.08), Props.STEEL)
