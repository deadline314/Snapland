extends RefCounted
## The sweetener plant as it stands: yard, syrup channels, tiled floors, the
## plant hall, tank farm, settling tank, lab and loading dock. The old candy
## park shows only as what nobody bothered to clear away. Built once through the
## scenery kit; candy_life moves the few parts that still run.
##
## Everything pink is the same stock on its way round the site: hall vats, drain
## under the aisle, channel, river, settling tank. Nothing else has a colour.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/candy_props.gd")
const SYRUP := preload("res://game/world/candy_syrup.gdshader")
const GUTTER := preload("res://game/world/candy_gutter.gdshader")
const GLASS := preload("res://game/world/candy_glass.gdshader")
const STOCK := preload("res://game/world/neon_glow.gdshader")
const COOL := Color("#dfeaf0")
const YARD_GROUND_Y := 0.12
const YARD_Y := 0.15
const SYRUP_Y := -0.14
## The yard slab reaches this far from the centre, well past anything on screen.
const FIELD := 66.0
## On the island the yard breaks off within this many metres of its claim.
const YARD_BREAK := 4.0
const GATE_PAVING_WEST := -5.0
const HALL_FACE_Z := -12.9
const HALL_WEST := -36.0
const HALL_EAST := 12.6
const HALL_HEIGHT := 6.6
const HALL_DEPTH := 11.4
## Floor edges: from (x, z), to (x, z), outward (x, z), 1 for a railing or 0 for a kerb only.
const EDGES := [
	[-13, -5, -4, -5, 0, -1, 1], [-13, -5, -13, 5, -1, 0, 1], [-13, 5, -4, 5, 0, 1, 1],
	[-4, 5, -4, 12, -1, 0, 0], [-4, 12, -1.9, 12, 0, 1, 1], [1.9, 12, 13, 12, 0, 1, 1],
	[13, 5, 13, 12, 1, 0, 1], [4, 5, 8, 5, 0, -1, 1], [10, 5, 13, 5, 0, -1, 1],
	[4, 0, 4, 5, 1, 0, 1], [4, 0, 8, 0, 0, 1, 1], [10, 0, 13, 0, 0, 1, 1],
	[13, -9, 13, 0, 1, 0, 1], [4, -9, 13, -9, 0, -1, 1], [4, -12, 4, -9, 1, 0, 1],
	[-4, -12, -4, -5, -1, 0, 0], [8, 0, 8, 5, -1, 0, 1], [10, 0, 10, 5, 1, 0, 1],
]
## Raised yard slabs beside the floors: centre x, z, size x, z, material.
const YARDS := [
	[-8.5, -8.8, 9.0, 7.6, "concrete"], [8.5, -10.8, 9.0, 3.6, "plates"], [0.0, -12.45, 8.0, 0.9, "concrete"],
	[-18.9, -2.3, 11.8, 20.6, "concrete"], [-5.0, 13.4, 2.0, 9.4, "plates"],
]
## Where the lamps stand: x, z, yaw. The other four of the region's eight lights
## are the stock itself (see UPLIGHTS).
const LAMP_POSTS := [[3.55, 11.45, -0.5], [-3.75, 0.9, 1.3], [-9.75, -4.6, 0.0], [10.5, 2.5, -1.2]]
## Light thrown up by open syrup: position, reach.
const UPLIGHTS := [[Vector3(-8.6, 1.9, 9.4), 8.5], [Vector3(-9.0, 3.4, -6.6), 8.5], [Vector3(8.6, 3.0, -9.0), 8.5], [Vector3(11.3, 1.9, 6.6), 6.5]]
const CONVEYOR_X := -5.0
const BELT_Y := 0.85
## Each line: first z, last z, where products appear, where they vanish.
const PRESS_LINE := [-12.3, -5.8, -12.0, -6.2]
const PACKING_LINE := [8.2, 17.0, 9.0, 16.45]
const PRESS_Z := -9.3
const GLOBE_AT := Vector3(-9.2, YARD_Y, -8.9)
const DISPENSER_AT := Vector3(-3.55, 0.2, 8.4)
const PADDLE_AT := Vector3(5.6, 0.0, 2.5)
const CENTRIFUGE_AT := Vector3(11.1, 0.2, 7.0)
const BENCH_AT := Vector3(-11.3, 0.2, 0.0)
const SHOWER_AT := Vector3(-12.7, 0.2, 3.4)
const PUNCH_AT := Vector3(-3.1, 1.62, HALL_FACE_Z + 0.2)
const BOARD_AT := Vector3(6.0, 1.42, 5.02)
const VENT_AT := Vector3(4.5, 0.2, -0.55)
## Settling tank south-west of the lab, where the scraper walks its circle.
const TANK_AT := Vector3(-9.1, YARD_GROUND_Y, 8.75)
const TANK_RADIUS := 2.95
const TANK_TOP := 0.62
## Vats along the hall wall: x, z, diameter, height.
const VATS := [[5.9, -10.9, 2.3, 2.1], [8.55, -10.9, 2.3, 2.35], [11.2, -10.9, 2.3, 2.0]]
## The tank farm and the far bank: x, z, diameter, height, number, yaw.
const TANKS := [
	[-19.4, -8.2, 5.2, 6.4, "T-01", 0.25], [-18.9, -1.8, 4.4, 5.0, "T-02", 0.2], [-25.6, -6.6, 5.6, 7.4, "T-03", 0.3],
	[-25.0, 0.6, 4.8, 5.6, "T-04", 0.3], [-31.6, -2.4, 5.0, 6.6, "T-05", 0.35], [21.4, 2.4, 4.6, 5.2, "T-07", -0.25], [22.6, 8.6, 4.2, 4.2, "T-08", -0.3],
]
## Loose stock: kind, x, z, yaw. 0 sacks, 1 drums, 2 crates, 3 powder drift.
const STACKS := [
	[0, -15.2, -9.9, 0.3], [1, -14.9, -6.4, 0.0], [0, -15.3, 2.6, -0.2], [2, -15.1, 5.4, 0.4], [1, -21.6, 5.6, 0.7], [0, -18.2, 5.9, 0.1],
	[3, -16.6, 3.8, 0.0], [3, -7.4, -11.6, 0.0], [1, -12.2, -11.6, 1.2], [2, -7.3, -6.0, 0.2], [1, -12.4, -6.3, 0.4], [1, 5.0, -9.7, 0.2],
	[2, -7.2, 14.9, 0.2], [0, -9.6, 14.6, -0.3], [1, 5.2, 13.6, 0.6], [2, 11.7, 13.7, -0.2], [3, 7.0, 14.4, 0.0], [1, 19.4, -2.4, 0.3],
	[0, 20.4, 13.4, 0.2], [1, -13.6, 14.8, 0.9], [2, -16.4, 12.2, 0.5], [1, 9.0, 20.4, 0.1], [0, -6.4, 21.6, 0.5], [3, -11.0, 19.2, 0.0],
]
## Weather-broken slabs over the yard, so it never reads as one sheet: x, z, size x, z, tone.
const PATCHES := [
	[-8.6, 13.9, 8.0, 3.4, 0.05], [7.6, 14.6, 7.4, 4.2, 0.16], [-15.8, 11.6, 5.2, 6.0, 0.22], [-24.4, 9.4, 9.0, 5.0, 0.1], [-9.4, 20.2, 7.0, 6.0, 0.18],
	[7.0, 21.8, 6.4, 7.2, 0.08], [-20.6, 18.4, 8.4, 7.4, 0.14], [23.0, 6.0, 7.4, 13.0, 0.12], [22.4, -9.0, 7.6, 10.6, 0.2], [22.8, 20.4, 7.2, 9.4, 0.06], [-31.0, 14.0, 7.6, 12.0, 0.19],
]
## Spills on the ground: x, y, z, radius, squash.
const SPILLS := [
	[-3.2, 0.21, 6.4, 0.42, 0.7], [1.9, 0.21, -9.8, 0.55, 0.6], [-6.9, 0.21, 3.9, 0.5, 0.7], [5.6, 0.21, -8.2, 0.6, 0.55], [9.8, 0.21, 8.7, 0.62, 0.6],
	[-7.3, 0.165, -6.8, 0.75, 0.6], [-11.6, 0.165, -10.6, 0.6, 0.7], [-15.6, 0.165, -2.6, 0.9, 0.6], [-6.3, 0.17, 12.6, 0.6, 0.7], [6.2, 0.14, 13.1, 0.7, 0.5], [2.4, 0.21, 0.9, 0.3, 0.7],
]

var world: Node3D
var kit: Kit
var cold: ColdKit
var pools := Props.Pools.new()
var syrup_material: ShaderMaterial
var gutter_material: ShaderMaterial
var glass_material: ShaderMaterial
var stock_material: ShaderMaterial
## Things sunk in the culture globe: lit by the stock round them, day and night.
var soaked_material: ShaderMaterial
var vat_surfaces: Array[Vector3] = []
var globe_centre := Vector3.ZERO
var globe_radius := 1.0
var sample_cup := Vector3.ZERO
var needle_pivot := Vector3.ZERO
var shower_head := Vector3.ZERO
var accident_label: Label3D
var _haze: Array[ShaderMaterial] = []
var _ground_y: float


func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	cold = ColdKit.new(kit)
	_ground_y = owner.GROUND_Y


static func river_left(z: float) -> float:
	if z < -10.0: return 13.0 + 0.9 * (1.0 - cos((-10.0 - z) * 0.21))
	if z > 12.0: return 13.0 + 1.6 * sin((z - 12.0) * 0.13) * minf(1.0, (z - 12.0) / 6.0)
	return 13.0


static func river_right(z: float) -> float:
	return river_left(z) + 3.7 + 0.8 * sin(z * 0.19 + 1.0)


## True over the syrup river or the channel that feeds it.
static func is_syrup(point: Vector2) -> bool:
	if point.x > 4.0 and point.x < 13.0 and point.y > 0.0 and point.y < 5.0: return true
	return point.x > river_left(point.y) and point.x < river_right(point.y)


func build() -> void:
	_build_liquids()
	_build_yard()
	await world.build_pause()
	_build_floors()
	await world.build_pause()
	_build_hall()
	await world.build_pause()
	_build_tank_farm()
	await world.build_pause()
	_build_lines()
	await world.build_pause()
	_build_vats()
	await world.build_pause()
	_build_gallery_and_channel()
	await world.build_pause()
	_build_dock()
	await world.build_pause()
	_build_lab()
	await world.build_pause()
	_build_settling_tank()
	await world.build_pause()
	_build_road()
	await world.build_pause()
	_build_far_bank()
	await world.build_pause()
	_build_lights()


## Commits every open surface of syrup. Call after the last pool or run is added.
func finish() -> void:
	var surface: MeshInstance3D = world._mesh(pools.mesh(), Vector3.ZERO, syrup_material, false)
	surface.name = "SyrupWorks"
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stock: MeshInstance3D = world._mesh(pools.stock.mesh(), Vector3.ZERO, stock_material, false)
	stock.name = "SyrupStock"
	stock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The stock glows all day; after dark it is what lights the place.
func apply_time_of_day(lamp_level: float) -> void:
	var dark := clampf(lamp_level / 0.82, 0.0, 1.0)
	kit.set_glow(lamp_level * 2.4)
	cold.set_night(lamp_level)
	syrup_material.set_shader_parameter("glow", lerpf(0.42, 1.1, dark))
	gutter_material.set_shader_parameter("glow", lerpf(0.4, 0.85, dark))
	glass_material.set_shader_parameter("glow", lerpf(0.5, 1.5, dark))
	stock_material.set_shader_parameter("energy", lerpf(0.75, 1.5, dark))
	for lit in _haze: lit.set_shader_parameter("strength", lerpf(0.10, 0.17, dark))


func _flowing(shader: Shader, key: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	world.material_cache[key] = made
	world.component_motion.register_shader(made)
	return made


## A cold material with its own paint, for the few meshes that cannot be batched.
func _painted(kind: String, paint: Color, wear := 0.8) -> Material:
	var key := "candy-cold:%s:%s" % [kind, paint.to_html(false)]
	if world.material_cache.has(key): return world.material_cache[key]
	var shared := cold.material(kind)
	if not shared is ShaderMaterial: return shared
	var made := shared.duplicate() as ShaderMaterial
	made.set_shader_parameter("tint", paint)
	made.set_shader_parameter("wear", wear)
	world.material_cache[key] = made
	return made


func _build_liquids() -> void:
	syrup_material = _flowing(SYRUP, "candy-syrup")
	gutter_material = _flowing(GUTTER, "candy-gutter")
	glass_material = _flowing(GLASS, "candy-glass")
	stock_material = _flowing(STOCK, "candy-stock")
	soaked_material = _flowing(STOCK, "candy-soaked")
	soaked_material.set_shader_parameter("energy", 0.8)


# --- Ground -----------------------------------------------------------------------

func _build_yard() -> void:
	# A dark bed lies under everything, so no gap can ever show the sky colour.
	# On the island the island's own ground lies there instead.
	if world.embedded_in == null:
		var bed := PlaneMesh.new()
		bed.size = Vector2(110, 110)
		var backdrop: MeshInstance3D = world._mesh(bed, Vector3(0, -0.65, 0), world._mat(Color("#2b2229")))
		backdrop.name = "FactoryBackdrop"
		backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var claim: Rect2 = world.dress_rect(Rect2(-FIELD, -FIELD, FIELD * 2.0, FIELD * 2.0))
	var field := claim
	var rows: Array[float] = []
	for z in range(int(field.position.y), int(field.end.y) + 1, 2):
		rows.append(float(z))
		if z == 4: rows.append(5.0)
	var west := claim.position.x + (YARD_BREAK if world.embedded_in != null else 0.0)
	var east_side := claim.end.x - (YARD_BREAK if world.embedded_in != null else 0.0)
	var slab := SurfaceTool.new()
	slab.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var lining := SurfaceTool.new()
	lining.begin(Mesh.PRIMITIVE_TRIANGLES)
	var west_top := PackedVector3Array()
	var west_low := PackedVector3Array()
	var east_top := PackedVector3Array()
	var east_low := PackedVector3Array()
	for index in rows.size():
		var z := rows[index]
		# The flow runs north to south, so the rails run the same way.
		left.append(Vector3(river_left(z), SYRUP_Y, z))
		right.append(Vector3(river_right(z), SYRUP_Y, z))
		west_top.append(Vector3(river_left(z) - 0.7, YARD_GROUND_Y + 0.02, z))
		west_low.append(Vector3(river_left(z) + 0.05, SYRUP_Y - 0.03, z))
		east_low.append(Vector3(river_right(z) - 0.05, SYRUP_Y - 0.03, z))
		east_top.append(Vector3(river_right(z) + 0.9, YARD_GROUND_Y + 0.02, z))
		if index == rows.size() - 1: continue
		var next := rows[index + 1]
		var channel := z >= 0.0 and next <= 5.0
		var from_x := west
		var to_x := east_side
		if world.embedded_in != null and (z < claim.position.y + YARD_BREAK or next > claim.end.y - YARD_BREAK):
			# Past the last row only the way in and the river's banks stay whole.
			from_x = GATE_PAVING_WEST if z > 0.0 else river_left(z) - 3.0
			to_x = river_right(z) + 2.0
		_yard_quad(slab, from_x, 4.0 if channel else river_left(z) - 0.5, z, from_x, 4.0 if channel else river_left(next) - 0.5, next)
		_yard_quad(slab, river_right(z) + 0.5, to_x, z, river_right(next) + 0.5, to_x, next)
	if world.embedded_in != null: _break_the_yard(slab, claim)
	var ground: MeshInstance3D = world._mesh(slab.commit(), Vector3(0, YARD_GROUND_Y, 0), _painted("asphalt", Color("#c9c6c2"), 1.0))
	ground.name = "FactoryYard"
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pools.strip(left, right)
	# The channel runs east from the aisle into the river.
	var south := PackedVector3Array()
	var north := PackedVector3Array()
	for x: float in [4.0, 6.0, 8.0, 10.0, 13.3]:
		south.append(Vector3(x, SYRUP_Y + 0.004, 5.0))
		north.append(Vector3(x, SYRUP_Y + 0.004, 0.0))
	pools.strip(south, north)
	lining.append_from(Kit.ribbon_mesh(west_top, west_low), 0, Transform3D.IDENTITY)
	lining.append_from(Kit.ribbon_mesh(east_low, east_top), 0, Transform3D.IDENTITY)
	var banks: MeshInstance3D = world._mesh(lining.commit(), Vector3.ZERO, _painted("concrete", Props.CHALK))
	banks.name = "RiverLining"
	banks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Salt has grown along the waterline in lumps.
	for index in 90:
		var z := lerpf(maxf(field.position.y, -30.0), minf(field.end.y, 30.0), _scatter(index * 1.3))
		var east := index % 3 != 0
		if not east and z > -12.0 and z < 12.5: continue
		var x := river_right(z) + 0.25 * _scatter(index * 2.7) if east else river_left(z) - 0.3 * _scatter(index * 2.7)
		var size := 0.14 + 0.3 * _scatter(index * 4.1)
		kit.detail.box(Vector3(x, 0.02, z), Vector3(size * 1.5, size * 0.7, size), Props.CHALK.darkened(0.12 * (index % 3)), Basis.from_euler(Vector3(_scatter(index * 3.3) * 0.8, index * 1.1, 0.3)))
	for patch: Array in PATCHES:
		if not world.in_dress_reach(Vector2(float(patch[0]), float(patch[1]))): continue
		var pad := Rect2(float(patch[0]) - float(patch[2]) * 0.5, float(patch[1]) - float(patch[3]) * 0.5, float(patch[2]), float(patch[3]))
		# A pad lies on the whole paving, never out over the broken margin.
		if world.embedded_in != null: pad = pad.intersection(claim.grow(-YARD_BREAK - 0.2))
		cold.slab("concrete", Vector3(pad.get_center().x, YARD_GROUND_Y - 0.05, pad.get_center().y), Vector3(pad.size.x, 0.13, pad.size.y), Props.WHITE.darkened(float(patch[4])))
	if world.embedded_in != null:
		# The river enters and leaves the works through a grated culvert.
		for z: float in [field.position.y, field.end.y]:
			var middle := (river_left(z) + river_right(z)) * 0.5
			cold.slab("concrete", Vector3(middle, 0.55, z), Vector3(7.6, 1.3, 0.8), Props.WHITE.darkened(0.12))
			kit.detail.box(Vector3(middle, 0.1, z), Vector3(3.5, 0.62, 0.86), Props.INK.darkened(0.5))
			for bar in 9: kit.detail.box(Vector3(middle - 1.6 + 0.4 * bar, 0.12, z), Vector3(0.06, 0.62, 0.92), Props.STEEL)


## The yard's margins on the island: old paving that has broken off in bites and
## tongues, with loose pieces of it lying in the grass. One strip runs round the
## west side, from the way in to the river, and one round the east side.
func _break_the_yard(slab: SurfaceTool, claim: Rect2) -> void:
	var inner := claim.grow(-YARD_BREAK)
	var south := inner.end.y
	var north := inner.position.y
	for side: float in [-1.0, 1.0]:
		var x := inner.position.x if side < 0.0 else inner.end.x
		var south_from := GATE_PAVING_WEST if side < 0.0 else river_right(south) + 2.0
		var north_to := river_left(north) - 3.0 if side < 0.0 else river_right(north) + 2.0
		# Each sample: a spot on the whole paving's edge and the way out from it.
		var rim: Array[Vector2] = []
		var ways: Array[Vector2] = []
		var corners: Array = [[Vector2(south_from, south), Vector2(x, south), Vector2(0, 1)], [Vector2(x, south), Vector2(x, north), Vector2(side, 0)], [Vector2(x, north), Vector2(north_to, north), Vector2(0, -1)]]
		for leg in 3:
			var from: Vector2 = corners[leg][0]
			var to: Vector2 = corners[leg][1]
			var way: Vector2 = corners[leg][2]
			var steps := int(from.distance_to(to) / 0.45)
			for step in steps + 1:
				rim.append(from.lerp(to, float(step) / steps))
				ways.append(way)
			if leg == 2: continue
			for turn in range(1, 12):
				rim.append(to)
				ways.append(way.slerp(corners[leg + 1][2], turn / 12.0).normalized())
		var last := Vector2.ZERO
		for index in rim.size():
			# Whole again where it meets the way in and the river's banks.
			var whole := 1.0 - clampf(minf(index, rim.size() - 1 - index) * 0.45 / 3.0, 0.0, 1.0)
			var reach := lerpf(_break_reach(index, side), YARD_BREAK, whole * whole)
			var out := rim[index] + ways[index] * reach
			if index > 0:
				_yard_triangle(slab, rim[index - 1], last, out)
				_yard_triangle(slab, rim[index - 1], out, rim[index])
			last = out
			if whole > 0.0 or _scatter(index * 2.9 + side) < 0.45: continue
			var size := 0.16 + 0.42 * _scatter(index * 4.7 + side)
			var at := out + ways[index] * (0.1 + 1.3 * pow(_scatter(index * 6.1 + side), 2.0))
			kit.detail.box(Vector3(at.x, 0.06, at.y), Vector3(size * 1.3, 0.13, size), Color("#8d7f80").darkened(0.25 * _scatter(index * 8.3)), Basis.from_euler(Vector3(0.1 * _scatter(index * 1.7), TAU * _scatter(index * 3.1), 0.06)))


func _break_reach(index: int, side: float) -> float:
	var slow := sin(index * 0.185 + side * 1.9) * 0.55 + sin(index * 0.44 + side * 4.2) * 0.4
	return clampf(2.45 + slow + 1.15 * (_scatter(index * 5.3 + side * 7.0) - 0.5), 0.6, YARD_BREAK - 0.1)


func _yard_triangle(slab: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	# Seen from above, whichever way round the margin runs.
	var facing_up := (b - a).cross(c - a) > 0.0
	for corner: Vector2 in [a, b, c] if facing_up else [a, c, b]:
		slab.set_normal(Vector3.UP)
		slab.set_color(Color.WHITE)
		slab.add_vertex(Vector3(corner.x, 0, corner.y))


func _yard_quad(slab: SurfaceTool, west: float, east: float, z: float, west_next: float, east_next: float, next_z: float) -> void:
	for corner: Vector3 in [Vector3(east, 0, z), Vector3(east_next, 0, next_z), Vector3(west_next, 0, next_z), Vector3(east, 0, z), Vector3(west_next, 0, next_z), Vector3(west, 0, z)]:
		slab.set_normal(Vector3.UP)
		slab.set_color(Color.WHITE)
		slab.add_vertex(corner)


func _build_floors() -> void:
	# Aisle, lab, pipe gallery, loading dock, channel bridge: each its own surface.
	var surfaces: Array[Material] = [
		_painted("tile", Props.PALE), _painted("tile", Color("#cdd4d4")), _painted("plates", Color("#c8cdd0")),
		_painted("concrete", Color("#d3cec3")), _painted("grate", Color("#aab1b5")),
	]
	for index in world.LAND.size():
		var rect: Rect2 = world.LAND[index]
		var thickness := 0.26 if index == 4 else 0.6
		var slab: MeshInstance3D = world._box(Vector3(rect.get_center().x, _ground_y - thickness * 0.5, rect.get_center().y), Vector3(rect.size.x, thickness, rect.size.y), Props.WHITE, true)
		world._set_registered_surface(slab, surfaces[index])
		slab.name = "CandyFloor%d" % index
	# The main drain runs the length of the aisle under a grating.
	var cover := BoxMesh.new()
	cover.size = Vector3(1.9, 0.02, 23.4)
	var gutter: MeshInstance3D = world._mesh(cover, Vector3(0, _ground_y + 0.008, 0), gutter_material, false)
	gutter.name = "AisleDrain"
	gutter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		kit.detail.box(Vector3(side * 1.0, _ground_y + 0.012, 0), Vector3(0.12, 0.03, 23.5), Props.STEEL.darkened(0.15))
		# A worn safety line marks where the carts used to run.
		for dash in 16:
			if _scatter(dash * 3.1 + side) < 0.22: continue
			kit.detail.box(Vector3(side * 3.5, _ground_y + 0.004, -11.2 + dash * 1.5), Vector3(0.09, 0.008, 0.6 + 0.5 * _scatter(dash * 5.7 + side)), Props.CHALK.darkened(0.05))
	for yard: Array in YARDS:
		cold.slab(str(yard[4]), Vector3(float(yard[0]), YARD_Y - 0.15, float(yard[1])), Vector3(float(yard[2]), 0.3, float(yard[3])), Props.WHITE.darkened(0.12))
	for edge: Array in EDGES:
		var from := Vector2(float(edge[0]), float(edge[1]))
		var to := Vector2(float(edge[2]), float(edge[3]))
		var outward := Vector2(float(edge[4]), float(edge[5]))
		var middle := (from + to) * 0.5 - outward * 0.1
		var length := from.distance_to(to)
		cold.slab("concrete", Vector3(middle.x, _ground_y + 0.03, middle.y), Vector3(length, 0.1, 0.2) if is_zero_approx(outward.x) else Vector3(0.2, 0.1, length), Props.CHALK.darkened(0.1))
		if int(edge[6]) == 1:
			var inset := outward * 0.1
			cold.railing(Vector3(from.x - inset.x, _ground_y + 0.06, from.y - inset.y), Vector3(to.x - inset.x, _ground_y + 0.06, to.y - inset.y), 0.9, Props.LEAD.darkened(0.15), 0.2, false)
	_wear_the_tiles()
	for spill: Array in SPILLS:
		pools.disc(Vector3(float(spill[0]), float(spill[1]), float(spill[2])), float(spill[3]), 0.3, 18, float(spill[4]))
	# Lining of the channel, stained to its high mark.
	for wall: Array in [[Vector3(8.5, -0.05, 0.03), Vector3(9.0, 0.44, 0.08)], [Vector3(4.03, -0.05, 2.5), Vector3(0.08, 0.44, 5.0)], [Vector3(8.5, -0.05, 4.97), Vector3(9.0, 0.44, 0.08)]]:
		kit.detail.box(wall[0], wall[1], Props.WHITE.darkened(0.3))
	cold.stencil("3 號線", Vector3(2.35, _ground_y, 7.0), 0.62, Props.CHALK)
	cold.stencil("禁止試吃", Vector3(-2.6, _ground_y, 4.2), 0.5, Props.CHALK)
	cold.stencil("清潔人員 限時 4 分鐘", Vector3(7.4, _ground_y, 8.15), 0.42, Props.STEEL)
	cold.stencil("↓ 出貨", Vector3(-2.5, _ground_y, -1.6), 0.6, Props.CHALK)


## Missing and broken tiles, heel marks, and litter pushed to the edges.
func _wear_the_tiles() -> void:
	for index in 46:
		var lab := index % 2 == 0
		var x := lerpf(-12.4, -4.4, _scatter(index * 1.9)) if lab else lerpf(1.3, 3.7, _scatter(index * 1.9)) * (1.0 if index % 4 == 1 else -1.0)
		var z := lerpf(-4.4, 4.4, _scatter(index * 2.3)) if lab else lerpf(-11.4, 11.4, _scatter(index * 2.3))
		var at := Vector3(snappedf(x, 0.3), _ground_y + 0.004, snappedf(z, 0.3))
		kit.detail.box(at, Vector3(0.29, 0.008, 0.29), Props.STEEL.darkened(0.35) if index % 3 else Props.LEAD.darkened(0.2))
		if index % 3 == 0:
			for chip in 3:
				kit.detail.box(at + Vector3(0.3 * _scatter(index + chip * 3.0), 0.02, 0.3 * _scatter(index + chip * 7.0)), Vector3(0.12, 0.03, 0.08), Props.CHALK, Basis.from_euler(Vector3(0.2, chip * 2.0, 0.1)))
	for index in 120:
		var edge: Array = EDGES[index % EDGES.size()]
		var along := Vector2(float(edge[0]), float(edge[1])).lerp(Vector2(float(edge[2]), float(edge[3])), _scatter(index * 1.37))
		var at := along - Vector2(float(edge[4]), float(edge[5])) * (0.3 + 0.7 * _scatter(index * 3.7) * _scatter(index * 5.3))
		var turn := Basis(Vector3.UP, TAU * _scatter(index * 7.9))
		match index % 4:
			0: kit.detail.box(Vector3(at.x, _ground_y + 0.008, at.y), Vector3(0.24, 0.012, 0.15), Props.FADED[index % 3], turn)
			1: kit.detail.tube(Vector3(at.x, _ground_y + 0.02, at.y), 0.07, 0.07, 0.035, Props.CHALK if index % 8 != 1 else Props.TOXIC.darkened(0.15), 8)
			2: kit.detail.box(Vector3(at.x, _ground_y + 0.006, at.y), Vector3(0.3, 0.01, 0.22), Props.CHALK.darkened(0.12), turn)
			3: kit.detail.box(Vector3(at.x, _ground_y + 0.015, at.y), Vector3(0.1, 0.03, 0.06), Props.LEAD, turn)


# --- The hall -----------------------------------------------------------------------

func _build_hall() -> void:
	var length := HALL_EAST - HALL_WEST
	var middle := (HALL_EAST + HALL_WEST) * 0.5
	var detail := kit.detail
	cold.slab("concrete", Vector3(middle, 0.6, HALL_FACE_Z - 0.28), Vector3(length + 0.2, 1.2, 0.8), Props.WHITE.darkened(0.22))
	cold.slab("corrugated", Vector3(middle, 1.2 + (HALL_HEIGHT - 1.2) * 0.5, HALL_FACE_Z - 0.35), Vector3(length, HALL_HEIGHT - 1.2, 0.6), Props.PALE)
	cold.slab("corrugated", Vector3(HALL_EAST - 0.3, HALL_HEIGHT * 0.5, HALL_FACE_Z - HALL_DEPTH * 0.5), Vector3(0.6, HALL_HEIGHT, HALL_DEPTH), Props.WHITE.darkened(0.1))
	detail.box(Vector3(middle, HALL_HEIGHT + 0.06, HALL_FACE_Z - 0.2), Vector3(length + 0.4, 0.22, 0.8), Props.LEAD.darkened(0.35))
	for bay in 9:
		var x := -34.0 + 5.6 * bay
		if absf(x) < 2.6: continue
		cold.slab("panel", Vector3(x, HALL_HEIGHT * 0.5, HALL_FACE_Z + 0.05), Vector3(0.5, HALL_HEIGHT, 0.3), Props.LEAD.darkened(0.1))
	# Strip windows: soot on most of them, light behind two.
	for pane in 13:
		var x := -33.0 + 3.5 * pane
		if absf(x) < 3.4: continue
		detail.box(Vector3(x, 5.35, HALL_FACE_Z - 0.02), Vector3(2.5, 0.95, 0.1), Props.INK)
		var lit := pane in [6, 8, 11, 12]
		for part in 4:
			var at := Vector3(x - 0.9 + 0.6 * part, 5.35, HALL_FACE_Z + 0.05)
			if lit and (part + pane) % 4 != 1: cold.lit_panel(at, Vector3(0.54, 0.8, 0.03), Color("#8fa3a6"), Basis.IDENTITY, 0.6 if part == 2 else 1.0)
			elif (part * 3 + pane) % 5 != 0: detail.box(at, Vector3(0.54, 0.8, 0.03), Props.LEAD.darkened(0.42 + 0.08 * (part % 3)))
	# The door has been stuck at the same height for years; the drain runs out under it.
	detail.box(Vector3(0, 1.6, HALL_FACE_Z - 0.02), Vector3(4.5, 3.4, 0.12), Props.INK.darkened(0.7))
	cold.slab("corrugated", Vector3(0, 2.35, HALL_FACE_Z + 0.08), Vector3(4.4, 2.1, 0.1), Props.LEAD)
	detail.box(Vector3(0, 1.28, HALL_FACE_Z + 0.1), Vector3(4.4, 0.14, 0.16), Props.STEEL.darkened(0.3))
	pools.stock.box(Vector3(0, 0.72, HALL_FACE_Z + 0.05), Vector3(4.2, 0.9, 0.02), Color("#7c1244"))
	for side: float in [-1.0, 1.0]:
		cold.slab("panel", Vector3(side * 2.45, 1.8, HALL_FACE_Z + 0.12), Vector3(0.4, 3.6, 0.4), Props.WHITE.darkened(0.1))
		for stripe in 6: detail.box(Vector3(side * 2.45, 0.45 + 0.42 * stripe, HALL_FACE_Z + 0.33), Vector3(0.42, 0.17, 0.02), Props.INK, Basis(Vector3.BACK, side * 0.5))
	cold.slab("panel", Vector3(0, 3.62, HALL_FACE_Z + 0.14), Vector3(5.4, 0.42, 0.44), Props.WHITE.darkened(0.15))
	pools.disc(Vector3(0.3, YARD_Y + 0.012, HALL_FACE_Z + 0.55), 1.4, 0.2, 22, 0.35)
	# Name, stock board, and the clocks of three shifts that do not agree.
	cold.sign_board(Vector3(0, 4.62, HALL_FACE_Z + 0.34), "第三甜味劑廠", Vector2(5.4, 1.0), Props.INK, Color("#ff9cc6"))
	cold.neon_frame(Vector3(0, 4.62, HALL_FACE_Z + 0.42), Vector2(5.6, 1.2), Props.TOXIC, 0.0, 0.62)
	var board: Label3D = world._local_label("工廠遊戲 %d／12" % preload("res://game/core/game_catalog.gd").definitions("candy").size(), Vector3(0, 3.62, HALL_FACE_Z + 0.4), 28, Props.CHALK)
	board.pixel_size = 0.0115
	board.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	board.outline_size = 0
	board.visible = true
	for clock: Array in [[-5.1, "早班", 6.25], [-6.4, "晚班", 2.6], [-7.7, "清場", -1.0]]:
		Props.shift_clock(cold, Vector3(float(clock[0]), 3.15, HALL_FACE_Z + 0.24), str(clock[1]), float(clock[2]))
	_build_punch_clock()
	# Air handling, conduit and a walkway along the face.
	for unit: Array in [[-16.4, 2.6, 1.1], [-15.0, 2.6, 0.9], [4.0, 5.0, 0.9], [-21.0, 3.2, 1.2]]:
		cold.vent(Vector3(float(unit[0]), float(unit[1]), HALL_FACE_Z + 0.02), 0.0, float(unit[2]), Props.LEAD)
	cold.pipe([Vector3(-30, 4.4, HALL_FACE_Z + 0.3), Vector3(-3.2, 4.4, HALL_FACE_Z + 0.3), Vector3(-3.2, 5.9, HALL_FACE_Z + 0.3), Vector3(12.0, 5.9, HALL_FACE_Z + 0.3)] as Array[Vector3], 0.13, Props.LEAD)
	cold.pipe([Vector3(-30, 4.1, HALL_FACE_Z + 0.22), Vector3(-3.6, 4.1, HALL_FACE_Z + 0.22), Vector3(-3.6, 1.0, HALL_FACE_Z + 0.22)] as Array[Vector3], 0.07, Props.RUST)
	# Roof: monitors, stacks and a crooked rail; seen from the north end only.
	cold.slab("corrugated", Vector3(middle, HALL_HEIGHT + 0.5, HALL_FACE_Z - HALL_DEPTH * 0.5), Vector3(length, 0.2, HALL_DEPTH), Props.LEAD.darkened(0.2))
	for monitor in 5:
		cold.slab("panel", Vector3(-30.0 + 9.0 * monitor, HALL_HEIGHT + 1.3, HALL_FACE_Z - 4.4), Vector3(4.6, 1.5, 3.0), Props.WHITE.darkened(0.15))
	for stack: Array in [[-9.0, -18.5, 5.4], [5.5, -20.5, 4.6]]:
		cold.drum("concrete", Vector3(float(stack[0]), HALL_HEIGHT + 0.8 + float(stack[2]) * 0.5, float(stack[1])), 1.5, float(stack[2]), Props.WHITE.darkened(0.2))


func _build_punch_clock() -> void:
	var at := PUNCH_AT
	cold.slab("panel", at, Vector3(0.62, 0.86, 0.3), Props.LEAD.darkened(0.2))
	kit.detail.box(at + Vector3(0, -0.2, 0.16), Vector3(0.36, 0.06, 0.05), Props.INK.darkened(0.5))
	cold.screen(at + Vector3(0, 0.2, 0.17), Vector2(0.44, 0.24), Color("#ff6fa9"), 0.0, 0.35)
	# Card rack: most slots are empty.
	for slot in 12:
		var spot := at + Vector3(-0.62 - 0.17 * (slot % 4), 0.28 - 0.27 * floorf(slot / 4.0), 0.0)
		kit.detail.box(spot, Vector3(0.15, 0.24, 0.05), Props.INK)
		if slot in [1, 6, 7]: kit.detail.box(spot + Vector3(0, 0.05, 0.03), Vector3(0.11, 0.2, 0.02), Props.CHALK)



# --- West: tanks and stock --------------------------------------------------------------

func _build_tank_farm() -> void:
	for row: Array in TANKS:
		var at := Vector3(float(row[0]), YARD_Y if float(row[0]) > -24.0 and float(row[0]) < 0.0 else YARD_GROUND_Y, float(row[1]))
		if not world.in_dress_reach(Vector2(at.x, at.z)): continue
		var paint := Props.PALE if int(str(row[4]).right(1)) % 2 == 1 else Props.LEAD.lightened(0.12)
		Props.tank(cold, at, float(row[2]), float(row[3]), paint, str(row[4]), float(row[5]))
	# Pipe rack from the hall down the lab's west side: four portals, five lines.
	for portal in 5:
		var z := -11.6 + 4.6 * portal
		for side: float in [-0.9, 0.9]:
			cold.slab("panel", Vector3(-14.6 + side, 1.75, z), Vector3(0.2, 3.4, 0.2), Props.STEEL.lightened(0.12))
			kit.detail.box(Vector3(-14.6 + side, 0.22, z), Vector3(0.44, 0.14, 0.44), Props.INK)
		for y: float in [2.55, 3.4]: kit.detail.box(Vector3(-14.6, y, z), Vector3(2.3, 0.16, 0.18), Props.STEEL)
		kit.detail.box(Vector3(-14.6, 2.0, z), Vector3(0.07, 2.4, 0.07), Props.STEEL.darkened(0.15), Basis(Vector3.BACK, 0.75))
	for line: Array in [[-15.3, 3.62, 0.16, Props.WHITE], [-14.85, 3.6, 0.13, Props.LEAD], [-14.4, 3.62, 0.17, Props.STAIN], [-15.1, 2.76, 0.13, Props.LEAD], [-14.2, 2.74, 0.11, Props.RUST]]:
		cold.pipe([Vector3(float(line[0]), float(line[1]), -12.7), Vector3(float(line[0]), float(line[1]), -4.0), Vector3(float(line[0]), float(line[1]), 7.6)] as Array[Vector3], float(line[2]), line[3])
	# Branches: to the tanks, over the lab fence to the bench, and one that leaks.
	cold.pipe([Vector3(-15.3, 3.62, -7.6), Vector3(-16.9, 3.62, -7.6)] as Array[Vector3], 0.13, Props.WHITE)
	cold.pipe([Vector3(-15.1, 2.76, -1.5), Vector3(-16.8, 2.76, -1.5)] as Array[Vector3], 0.12, Props.LEAD)
	cold.pipe([Vector3(-14.4, 3.62, 7.6), Vector3(-13.4, 3.62, 7.6), Vector3(-13.4, 1.2, 7.6), Vector3(-12.2, 1.2, 8.0)] as Array[Vector3], 0.13, Props.STAIN)
	pools.strip(PackedVector3Array([Vector3(-12.28, 1.16, 8.12), Vector3(-12.0, 1.0, 8.14), Vector3(-11.94, TANK_TOP, 8.14)]), PackedVector3Array([Vector3(-12.24, 1.16, 7.9), Vector3(-11.98, 1.0, 7.9), Vector3(-11.92, TANK_TOP, 7.9)]))
	for index in STACKS.size():
		var row: Array = STACKS[index]
		var spot := Vector2(float(row[1]), float(row[2]))
		if not world.in_dress_reach(spot): continue
		var at := Vector3(spot.x, YARD_Y if spot.y < 8.0 and spot.x < 4.0 else YARD_GROUND_Y + 0.02, spot.y)
		match int(row[0]):
			0: Props.sacks(cold, at, float(row[3]), 4 + index % 4)
			1: _drums(at, index)
			2: _crates(at, float(row[3]))
			3: Props.powder(cold, at, 0.8 + 0.25 * _scatter(index * 2.0))
	Props.placard(cold, Vector3(-13.6, YARD_Y, -3.2), "吸入即辭職", 0.06)
	Props.placard(cold, Vector3(-16.2, YARD_Y, 7.2), "未戴濾芯 自負", -0.08, true, 1.3)


func _drums(at: Vector3, seed_value: int) -> void:
	var spots := [Vector3(0, 0, 0), Vector3(0.66, 0, 0.1), Vector3(0.3, 0, 0.6), Vector3(-0.56, 0, 0.42), Vector3(0.95, 0, 0.78)]
	for index in 3 + seed_value % 3:
		var tipped := index == 4 or (index == 3 and seed_value % 2 == 0)
		cold.barrel(at + spots[index], Props.STAIN if (index + seed_value) % 4 == 0 else (Props.LEAD.darkened(0.1 * (index % 3)) if index % 2 == 0 else Props.WHITE.darkened(0.15)), tipped, seed_value * 0.7 + index)
	if seed_value % 2 == 0: pools.disc(at + Vector3(0.1, 0.02, 0.95), 0.5, 0.3, 16, 0.55)


func _crates(at: Vector3, yaw: float) -> void:
	cold.crate(at, 0.86, Color("#b8ab97"), yaw)
	cold.crate(at + Vector3(0.95, 0, 0.12), 0.72, Color("#a39a8c"), yaw + 0.4)
	cold.crate(at + Vector3(0.1, 0.86, 0.02), 0.62, Color("#c3b8a6"), yaw + 0.7)


# --- Lines -----------------------------------------------------------------------------

func _build_lines() -> void:
	Props.conveyor(cold, Vector3(CONVEYOR_X, YARD_Y, float(PRESS_LINE[0])), Vector3(CONVEYOR_X, YARD_Y, float(PRESS_LINE[1])), BELT_Y)
	Props.hood(cold, Vector3(CONVEYOR_X, YARD_Y, -12.4), Vector3(1.8, 1.6, 0.9), Props.LEAD)
	Props.hood(cold, Vector3(CONVEYOR_X, YARD_Y, -5.85), Vector3(1.7, 1.4, 0.8), Props.WHITE)
	Props.press_frame(cold, Vector3(CONVEYOR_X, YARD_Y, PRESS_Z))
	var globe := Props.culture_globe(cold, pools, GLOBE_AT)
	globe_centre = globe.centre
	globe_radius = globe.radius
	# Feeds into the globe's lid from the hall and back from its base to the vats.
	var lid := globe_centre + Vector3(0, globe_radius * 0.96 + 0.75, 0)
	cold.pipe([lid, Vector3(lid.x, lid.y + 0.25, HALL_FACE_Z)] as Array[Vector3], 0.14, Props.STAIN)
	cold.pipe([GLOBE_AT + Vector3(1.3, 0.9, 0), GLOBE_AT + Vector3(2.4, 0.9, 0), Vector3(GLOBE_AT.x + 2.4, 0.9, HALL_FACE_Z)] as Array[Vector3], 0.1, Props.LEAD)
	# Control desk beside the globe, one screen still on.
	cold.slab("panel", Vector3(-12.1, 0.75, -8.6), Vector3(0.9, 1.2, 1.9), Props.LEAD)
	cold.screen(Vector3(-11.62, 1.7, -8.2), Vector2(0.62, 0.44), Color("#ff6fa9"), 0.5, 0.5)
	cold.screen(Vector3(-11.62, 1.7, -9.0), Vector2(0.62, 0.44), Color("#5d6a70"), 0.5, 0.9)
	Props.conveyor(cold, Vector3(CONVEYOR_X, YARD_Y, float(PACKING_LINE[0])), Vector3(CONVEYOR_X, YARD_Y, float(PACKING_LINE[1])), BELT_Y)
	Props.wrapper(cold, Vector3(CONVEYOR_X, YARD_Y, float(PACKING_LINE[0])))
	Props.hood(cold, Vector3(CONVEYOR_X, YARD_Y, 17.0), Vector3(1.7, 1.2, 1.1), Props.LEAD)
	Props.placard(cold, Vector3(-4.35, 0.2, 11.4), "故障 勿踢", 0.1, true, 0.95)
	sample_cup = Props.dispenser(cold, DISPENSER_AT)
	kit.blocker(DISPENSER_AT + Vector3(0, 0.9, 0), Vector3(0.6, 1.8, 0.6), 0.0, "syrup")


func _build_vats() -> void:
	for index in VATS.size():
		var row: Array = VATS[index]
		vat_surfaces.append(Props.vat(cold, pools, Vector3(float(row[0]), YARD_Y, float(row[1])), float(row[2]), float(row[3])))
		var top := Vector3(float(row[0]), YARD_Y + float(row[3]), float(row[1]))
		cold.pipe([Vector3(top.x + 0.3, 4.3, HALL_FACE_Z + 0.4), Vector3(top.x + 0.3, 4.3, top.z), Vector3(top.x + 0.3, 3.35, top.z)] as Array[Vector3], 0.11, Props.LEAD)
		# Dosing hose, dripping into the vat.
		cold.cable(Vector3(top.x - 0.5, 3.9, HALL_FACE_Z + 0.4), Vector3(top.x - 0.35, top.y + 0.5, top.z + 0.2), 0.5, 0.05, Props.STAIN)
		pools.stock.tube(Vector3(top.x + 0.3, (3.3 + top.y) * 0.5, top.z), 0.05, 0.035, 3.3 - top.y, Props.TOXIC, 7)
	# Walkway behind the vats, up at rim height.
	cold.slab("grate", Vector3(8.4, 2.6, HALL_FACE_Z + 0.55), Vector3(8.6, 0.08, 0.9), Props.LEAD)
	cold.railing(Vector3(4.2, 2.64, HALL_FACE_Z + 0.96), Vector3(12.6, 2.64, HALL_FACE_Z + 0.96), 0.85, Props.LEAD, 0.12, false)
	for x: float in [4.4, 7.2, 9.9, 12.5]: kit.detail.box(Vector3(x, 1.4, HALL_FACE_Z + 0.9), Vector3(0.1, 2.5, 0.1), Props.STEEL)
	cold.ladder(Vector3(4.35, YARD_Y, HALL_FACE_Z + 1.02), 2.6, 0.0, Props.STEEL)
	# Collecting trough in front of the vats, falling into the river.
	kit.detail.box(Vector3(9.0, 0.2, -9.32), Vector3(8.6, 0.12, 0.62), Props.STEEL.darkened(0.3))
	for z: float in [-9.6, -9.05]: kit.detail.box(Vector3(9.0, 0.3, z), Vector3(8.6, 0.2, 0.08), Props.LEAD.darkened(0.15))
	pools.strip(PackedVector3Array([Vector3(4.8, 0.3, -9.08), Vector3(9.0, 0.29, -9.08), Vector3(13.3, 0.28, -9.08), Vector3(13.5, SYRUP_Y, -9.08)]), PackedVector3Array([Vector3(4.8, 0.3, -9.56), Vector3(9.0, 0.29, -9.56), Vector3(13.3, 0.28, -9.56), Vector3(13.5, SYRUP_Y, -9.56)]))
	Props.placard(cold, Vector3(7.2, YARD_Y, -9.75), "滿溢屬正常", 0.0, true, 1.2)


# --- East: gallery, channel, dock ------------------------------------------------------

func _build_gallery_and_channel() -> void:
	var detail := kit.detail
	for tank: Array in [[Vector3(11.9, _ground_y, -7.95), Props.WHITE, 0.75], [Vector3(9.9, _ground_y, -7.95), Props.LEAD, 0.4]]:
		var at: Vector3 = tank[0]
		Props.dosing_tank(cold, pools, at, tank[1], float(tank[2]))
		kit.blocker(at + Vector3(0, 1.0, 0), Vector3(1.4, 2.0, 1.4), 0.0, "syrup")
		cold.pipe([at + Vector3(0, 3.3, 0), at + Vector3(0, 3.8, 0), Vector3(at.x, _ground_y + 3.8, HALL_FACE_Z)] as Array[Vector3], 0.11, Props.LEAD)
		cold.cable(at + Vector3(-0.6, 1.0, 0.4), at + Vector3(-1.1, 0.06, 0.9), 0.3, 0.045, Props.STAIN)
	cold.sign_board(Vector3(9.0, 1.85, -8.75), "投料管廊", Vector2(1.7, 0.42), Props.WHITE.darkened(0.1), Props.INK)
	for x: float in [8.3, 9.7]: detail.box(Vector3(x, 0.95, -8.78), Vector3(0.05, 1.6, 0.05), Props.STEEL)
	# Low header with a row of valves along the east fence.
	cold.pipe([Vector3(12.72, 0.7, -8.6), Vector3(12.72, 0.7, -0.4), Vector3(12.72, 0.0, -0.4), Vector3(12.72, 0.0, 0.2)] as Array[Vector3], 0.11, Props.LEAD)
	# Drain line down the channel wall with three outfalls.
	cold.pipe([Vector3(12.6, 0.02, 0.24), Vector3(5.0, 0.02, 0.24)] as Array[Vector3], 0.1, Props.RUST)
	for x: float in [6.9, 11.6]:
		detail.tube(Vector3(x, 0.02, 0.36), 0.14, 0.14, 0.26, Props.STEEL, 10, Basis(Vector3.RIGHT, PI * 0.5))
		pools.strip(PackedVector3Array([Vector3(x - 0.09, 0.02, 0.48), Vector3(x - 0.11, SYRUP_Y + 0.02, 0.6)]), PackedVector3Array([Vector3(x + 0.09, 0.02, 0.48), Vector3(x + 0.11, SYRUP_Y + 0.02, 0.6)]))
	# Relief stack by the aisle: what the valve curio opens.
	cold.pipe([Vector3(VENT_AT.x, 0.2, VENT_AT.z), Vector3(VENT_AT.x, 1.5, VENT_AT.z)] as Array[Vector3], 0.13, Props.LEAD)
	detail.tube(Vector3(VENT_AT.x, 1.66, VENT_AT.z), 0.12, 0.24, 0.2, Props.STEEL, 10)
	Props.valve(detail, Vector3(VENT_AT.x, 0.95, VENT_AT.z + 0.1))
	Props.gauge(detail, Vector3(VENT_AT.x + 0.24, 1.32, VENT_AT.z + 0.08), 1.0, 0.13)
	# Bridge: steel stringers and bent toe plates.
	for x: float in [7.98, 10.02]:
		detail.box(Vector3(x, 0.06, 2.5), Vector3(0.12, 0.34, 5.0), Props.STEEL)
		for z: float in [0.6, 2.5, 4.4]: cold.slab("concrete", Vector3(x, -0.2, z), Vector3(0.4, 0.3, 0.5), Props.WHITE.darkened(0.3))
	cold.slab("concrete", Vector3(10.5, 0.0, 2.5), Vector3(0.7, 0.4, 0.8), Props.WHITE.darkened(0.25))
	# Paddle bearings.
	for side: float in [-1.0, 1.0]:
		cold.slab("concrete", PADDLE_AT + Vector3(0, 0.22, side * 1.02), Vector3(0.6, 0.9, 0.24), Props.WHITE.darkened(0.2))
		detail.box(PADDLE_AT + Vector3(0, 0.72, side * 1.02), Vector3(0.36, 0.2, 0.32), Props.INK)
	# A sunken shopping trolley and a drum lid in the channel.
	for bar in 7: detail.box(Vector3(11.9 + 0.13 * bar, 0.0, 3.6), Vector3(0.03, 0.4, 0.6), Props.STEEL, Basis.from_euler(Vector3(0.2, 0.3, 0.4)))
	detail.tube(Vector3(10.95, SYRUP_Y + 0.03, 1.3), 0.3, 0.3, 0.04, Props.LEAD, 14, Basis(Vector3.RIGHT, 0.1))


func _build_dock() -> void:
	Props.centrifuge(cold, CENTRIFUGE_AT)
	kit.blocker(CENTRIFUGE_AT + Vector3(0, 0.9, 0), Vector3(2.2, 1.8, 2.2), 0.0, "steam")
	cold.sign_board(CENTRIFUGE_AT + Vector3(1.0, 1.9, -1.42), "離心機 2 號", Vector2(1.3, 0.34), Props.WHITE.darkened(0.1), Props.INK)
	# Pallets waiting for a truck since the night the power went.
	var pallet := Vector3(12.0, _ground_y, 11.1)
	Props.sacks(cold, pallet, 0.05, 7)
	kit.blocker(pallet + Vector3(0, 0.8, 0), Vector3(1.6, 1.6, 1.2), 0.0, "sweets")
	for stripe in 9: kit.detail.box(Vector3(4.5 + stripe * 0.9, _ground_y + 0.005, 11.45), Vector3(0.5, 0.01, 0.26), Props.CHALK if stripe % 2 == 0 else Props.INK, Basis(Vector3.UP, 0.5))
	# Accident board on the channel rail.
	kit.detail.box(BOARD_AT, Vector3(1.9, 1.0, 0.1), Props.INK)
	for x: float in [-0.8, 0.8]: kit.detail.box(BOARD_AT + Vector3(x, -0.75, -0.02), Vector3(0.07, 1.0, 0.07), Props.STEEL)
	var title := cold.stencil("無事故天數", BOARD_AT, 0.2, Props.CHALK)
	title.position = BOARD_AT + Vector3(0, 0.33, 0.07)
	title.basis = Basis.IDENTITY
	cold.screen(BOARD_AT + Vector3(0, -0.12, 0.07), Vector2(1.6, 0.52), Color("#3a0f22"), 0.0, 0.1)
	accident_label = world._label("000", BOARD_AT + Vector3(0, -0.12, 0.1), 40, Color("#ff5c9e"))
	accident_label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	accident_label.pixel_size = 0.0125
	accident_label.outline_size = 0
	accident_label.visibility_range_end = 0.0


# --- Lab and settling tank ---------------------------------------------------------------

func _build_lab() -> void:
	needle_pivot = Props.bench(cold, pools, BENCH_AT)
	kit.blocker(BENCH_AT + Vector3(0, 0.9, 0), Vector3(2.5, 1.8, 3.1), 0.0, "glass")
	var shelf_at := Vector3(-11.5, _ground_y, -4.3)
	Props.shelf(cold, shelf_at)
	kit.blocker(shelf_at + Vector3(0, 0.9, -0.12), Vector3(2.3, 1.8, 0.6), 0.0, "glass")
	var table_at := Vector3(-6.1, _ground_y, 0.3)
	Props.mold_table(cold, table_at)
	kit.blocker(table_at + Vector3(0, 0.9, 0), Vector3(1.3, 1.8, 0.9), 0.0, "glass")
	Props.fume_hood(cold, pools, Vector3(-6.9, YARD_Y, -5.75))
	cold.pipe([Vector3(-6.9, 2.4, -5.75), Vector3(-6.9, 3.6, -5.75), Vector3(-6.9, 3.6, HALL_FACE_Z)] as Array[Vector3], 0.2, Props.LEAD)
	shower_head = Props.drench_shower(cold, SHOWER_AT)
	Props.placard(cold, Vector3(-12.75, _ground_y, 2.3), "沖三秒 扣 30", 0.0, true, 1.1)
	# Overhead sign on the rack end, first thing seen from the gate.
	cold.sign_board(Vector3(-8.9, 2.95, -5.35), "產線 3・缺 2 人", Vector2(2.9, 0.62), Props.INK, Color("#ff9cc6"))
	cold.neon_frame(Vector3(-8.9, 2.95, -5.28), Vector2(3.05, 0.76), Props.TOXIC, 0.0, 0.7)
	for x: float in [-10.2, -7.7]: kit.detail.box(Vector3(x, 1.6, -5.42), Vector3(0.1, 3.2, 0.1), Props.STEEL)


func _build_settling_tank() -> void:
	var detail := kit.detail
	const SIDES := 28
	for piece in SIDES:
		var angle := TAU * (piece + 0.5) / SIDES
		var turn := Basis(Vector3.UP, -angle)
		var out := Vector3(cos(angle), 0, sin(angle)) * (TANK_RADIUS + 0.14)
		cold.slab("concrete", TANK_AT + out + Vector3(0, 0.32, 0), Vector3(0.28, 0.76, 0.7), Props.WHITE.darkened(0.06 * (piece % 3)), -angle)
		detail.box(TANK_AT + out + Vector3(0, 0.72, 0), Vector3(0.4, 0.07, 0.72), Props.LEAD.darkened(0.2), turn)
		# Overflow notches weep down the outside.
		if piece % 5 == 1: pools.run_down(TANK_AT, TANK_RADIUS + 0.3, 0.72, 0.03, angle, 0.34)
	pools.disc(Vector3(TANK_AT.x, TANK_TOP, TANK_AT.z), TANK_RADIUS, 0.0, 34)
	for post in 9:
		var angle := 0.35 + TAU * post / 9.0
		if post in [2, 3]: continue
		detail.tube(TANK_AT + Vector3(cos(angle), 0, sin(angle)) * (TANK_RADIUS + 0.2) + Vector3(0, 1.0, 0), 0.03, 0.03, 0.6, Props.STEEL, 5)
	pools.disc(TANK_AT + Vector3(2.6, 0.03, 2.75), 0.6, 0.3, 16, 0.6)
	Props.placard(cold, Vector3(-5.95, YARD_Y, 6.0), "沉澱池 深 6 公尺", 0.0, true, 1.35)
	kit.contact(TANK_AT, 7.2, 7.2)


# --- South and east edges -------------------------------------------------------------------

## The road in: a dropped barrier arm, a dead mascot sign and the yard fence. Kept
## low, since all of it lies between the camera and the walker. The walking rules
## already keep everyone off this ground, so nothing here needs a collision body.
func _build_road() -> void:
	var detail := kit.detail
	for index in 9:
		var z := 13.0 + index * 1.9
		var tone := Props.WHITE.darkened(0.1 + 0.14 * _scatter(index * 3.1))
		cold.slab("concrete", Vector3(0.45 + 0.12 * sin(index * 2.0), YARD_GROUND_Y - 0.03, z), Vector3(4.0, 0.12, 1.84), tone, 0.02 * sin(index * 5.0))
	for side: float in [-1.0, 1.0]:
		cold.slab("panel", Vector3(side * 1.95 + 0.0, _ground_y + 0.42, 12.05), Vector3(0.34, 0.84, 0.34), Props.LEAD)
		detail.box(Vector3(side * 1.95, _ground_y + 0.88, 12.05), Vector3(0.4, 0.08, 0.4), Props.INK)
	# The arm came down across the kerb and stayed there.
	var fallen := Basis(Vector3.UP, 0.22) * Basis(Vector3.BACK, -0.03)
	for band in 10: detail.box(Vector3(4.4, 0.24, 13.2) + fallen * Vector3(-1.8 + 0.4 * band, 0, 0), Vector3(0.4, 0.11, 0.08), Props.STAIN if band % 2 == 0 else Props.CHALK, fallen)
	Props.placard(cold, Vector3(-2.9, YARD_GROUND_Y, 12.9), "搜身區", -0.05, true, 0.9)
	# What is left of the entrance arch: one cane stump and the lollipop face.
	Props.dead_cane(cold, Vector3(-2.6, YARD_GROUND_Y, 18.4), 1.2, Basis(Vector3.BACK, 0.16))
	var tilt := kit.view_basis * Basis(Vector3.RIGHT, PI * 0.5 - 0.5) * Basis(Vector3.UP, 0.4)
	var face := Vector3(4.6, 0.62, 17.6)
	detail.tube(face, 0.78, 0.78, 0.14, Color("#9b6a6c"), 18, tilt)
	detail.tube(face + tilt * Vector3(0, 0.08, 0), 0.6, 0.58, 0.04, Props.WHITE.darkened(0.15), 18, tilt)
	for eye: float in [-0.22, 0.22]: detail.tube(face + tilt * Vector3(eye, 0.11, -0.14), 0.08, 0.08, 0.03, Props.INK, 8, tilt)
	for tooth in 5: detail.box(face + tilt * Vector3(-0.24 + 0.12 * tooth, 0.11, 0.2 - 0.05 * absf(tooth - 2.0)), Vector3(0.11, 0.03, 0.05), Props.INK, tilt)
	cold.rubble(Vector3(4.9, YARD_GROUND_Y, 17.2), 0.8, 9, Props.WHITE.darkened(0.2))
	cold.barrier(Vector3(-5.9, YARD_GROUND_Y, 19.0), 1.8, 0.35)
	cold.barrier(Vector3(6.8, YARD_GROUND_Y, 18.9), 1.8, -0.2)
	cold.container(Vector3(9.6, YARD_GROUND_Y, 24.4), 5.4, Props.LEAD, 0.08, false)
	cold.container(Vector3(-13.4, YARD_GROUND_Y, 24.0), 5.4, Props.WHITE.darkened(0.2), -0.1, false)
	cold.container(Vector3(-20.6, YARD_GROUND_Y, 12.6), 5.4, Props.WHITE.darkened(0.08), 0.06, false)
	cold.container(Vector3(-20.2, YARD_GROUND_Y + 2.45, 12.4), 4.0, Props.LEAD.darkened(0.1), 0.22, false)
	for run: Array in [[-34.0, -3.2], [4.2, 12.4], [19.6, 26.4]]:
		if world.in_dress_reach(Vector2(float(run[1]), 27.4)): cold.fence(Vector3(float(run[0]), YARD_GROUND_Y, 27.4), Vector3(float(run[1]), YARD_GROUND_Y, 27.4), 1.5, Props.STEEL, false)
	for pole: Array in [[Vector3(-16.9, YARD_GROUND_Y, 9.4), Vector3(-7.2, YARD_GROUND_Y, 23.6)], [Vector3(-7.2, YARD_GROUND_Y, 23.6), Vector3(7.4, YARD_GROUND_Y, 26.6)]]:
		for foot: Vector3 in pole: detail.tube(foot + Vector3(0, 1.7, 0), 0.07, 0.05, 3.4, Color("#5b5148"), 7)
		for line: float in [0.0, 0.18]: cold.cable(pole[0] + Vector3(line, 3.3 - line, 0), pole[1] + Vector3(line, 3.3 - line, 0), 0.7)


func _build_far_bank() -> void:
	if world.in_dress_reach(Vector2(23.5, -8.5)):
		var at := Vector3(23.4, YARD_GROUND_Y, -8.5)
		var profile: Array[Vector2] = [Vector2(3.0, 0.0), Vector2(2.6, 1.2), Vector2(2.2, 2.6), Vector2(1.95, 4.0), Vector2(1.95, 5.2), Vector2(2.2, 6.4), Vector2(2.0, 6.4), Vector2(1.7, 5.4), Vector2(0.0, 5.3)]
		cold.lathe("concrete", at, profile, Props.WHITE, 28).name = "CoolingTower"
		for post in 14:
			var turn := Basis(Vector3.UP, TAU * post / 14.0)
			kit.detail.box(at + turn * Vector3(3.0, 0.3, 0), Vector3(0.14, 0.9, 0.14), Props.STEEL, turn * Basis(Vector3.BACK, 0.3))
		cold.ladder(at + Vector3(0.0, 0.0, 2.75), 5.6, 0.0, Props.RUST)
		cold.pipe([at + Vector3(-2.6, 0.7, 0.8), at + Vector3(-5.2, 0.7, 0.8), at + Vector3(-5.2, 0.0, 0.8)] as Array[Vector3], 0.24, Props.LEAD)
	# Pump row along the bank, their intakes in the stock.
	for pump: Array in [[-3.6, 0.0], [5.8, 0.2], [12.2, -0.1]]:
		var z := float(pump[0])
		var at := Vector3(river_right(z) + 1.6, YARD_GROUND_Y, z)
		cold.slab("concrete", at + Vector3(0, 0.12, 0), Vector3(1.7, 0.24, 1.2), Props.WHITE.darkened(0.3))
		kit.detail.tube(at + Vector3(0.3, 0.62, 0), 0.34, 0.34, 0.9, Props.LEAD, 12, Basis(Vector3.BACK, PI * 0.5))
		kit.detail.tube(at + Vector3(-0.4, 0.62, 0), 0.42, 0.42, 0.24, Props.STEEL, 14, Basis(Vector3.BACK, PI * 0.5))
		cold.pipe([at + Vector3(-0.5, 0.62, 0), at + Vector3(-1.9, 0.62, 0), at + Vector3(-1.9, -0.3, 0)] as Array[Vector3], 0.13, Props.RUST)
	cold.container(Vector3(23.4, YARD_GROUND_Y, 15.6), 5.4, Props.LEAD.darkened(0.05), 1.45, false)
	cold.fence(Vector3(19.0, YARD_GROUND_Y, -14.0), Vector3(19.0, YARD_GROUND_Y, -12.4), 1.8, Props.STEEL, false)


# --- Light ------------------------------------------------------------------------------------

## Four cold work lamps and four pink wells: the region's whole budget of eight.
func _build_lights() -> void:
	for post: Array in LAMP_POSTS:
		cold.work_lamp(Vector3(float(post[0]), _ground_y, float(post[1])), 2.9, COOL, float(post[2]), 7.5)
	for well: Array in UPLIGHTS:
		kit.lamp_light(well[0], float(well[1]), Color("#ff4a96"))
	for sheet: Array in [[Vector3(-9.0, 1.7, 8.0), Vector2(8.0, 2.6)], [Vector3(8.5, 1.2, 1.6), Vector2(10.0, 2.4)], [Vector3(8.6, 3.0, -10.6), Vector2(9.5, 3.2)]]:
		var haze := cold.haze(sheet[0], sheet[1], Color("#c04a80"), 0.12, Vector2(0.015, 0.05))
		if not _haze.has(haze.material_override): _haze.append(haze.material_override)
	cold.light_cone(Vector3(3.2, 3.0, 11.0), Vector3(2.9, 0.2, 10.7), 1.5, COOL, 0.10)


## Repeatable 0..1 scatter value, so the plant is identical on every visit.
func _scatter(seed_value: float) -> float:
	return fposmod(sin(seed_value * 12.9898) * 43758.5453, 1.0)
