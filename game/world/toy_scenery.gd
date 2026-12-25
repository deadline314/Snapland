extends RefCounted
## Everything in the wind-up works that never moves on its own: the oiled yard and
## its slag heaps, the assembly hall with its furnace, the press street, the rework
## bench, the clock tower, the scrap railway and the giant head sunk behind it.
## Built once through the scenery kit; it keeps the few parts that the world and
## toy_life turn afterwards.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/toy_props.gd")
const EYE_GLASS := preload("res://game/world/great_eye.gdshader")
const OIL := preload("res://game/world/toy_oil.gdshader")
## Above every floor texture and painted line it can lie on.
const OIL_LIFT := 0.012
const DIRT_Y := 0.12
## Slag heaps: flat top x, z, width, depth, then top height, skirt and wobble seed.
## The first is the ridge behind the assembly hall.
const HEAPS := [
	[-15.0, -28.5, 30.0, 7.0, 2.8, 3.2, 0.7], [-28.5, -21.5, 7.0, 6.0, 1.9, 3.4, 2.9], [20.0, -23.5, 8.5, 7.0, 2.3, 3.8, 4.1],
	[-31.0, -2.0, 5.5, 9.0, 1.4, 3.2, 5.3], [25.5, 6.5, 5.0, 8.0, 1.5, 3.4, 1.9], [-25.0, 17.5, 8.0, 7.0, 0.9, 3.2, 3.3], [16.5, 19.5, 9.0, 7.0, 1.0, 3.2, 6.1],
]
## What each walkable area is paved with: cold material and paint.
const PAVING := {
	"entry": ["concrete", Color("#d0c9ba")], "blocks": ["plates", Color("#b7b1a4")], "tower": ["concrete", Color("#c2bbab")],
	"station": ["asphalt", Color("#c4bba9")], "repair": ["tile", Color("#b9b1a0")],
}
## Yard outline as kerb runs: from x, z, to x, z, outward x, z. The last two edge the road home.
const KERBS := [
	[-10.9, -10.8, 4.35, -10.8, 0, -1], [4.35, -10.8, 4.35, -6.3, 1, 0], [12.1, -3.8, 12.1, 4.1, 1, 0], [12.1, 7.7, 12.1, 8.2, 1, 0],
	[4.35, 8.2, 12.1, 8.2, 0, 1], [4.35, 8.2, 4.35, 9.5, 1, 0], [2.2, 9.5, 4.35, 9.5, 0, 1], [-4.35, 9.5, -2.2, 9.5, 0, 1],
	[-4.35, 8.2, -4.35, 9.5, -1, 0], [-12.1, 8.2, -4.35, 8.2, 0, 1], [-12.1, -3.8, -12.1, 8.2, -1, 0], [-12.1, -3.8, -10.9, -3.8, 0, -1],
	[-10.9, -10.8, -10.9, -3.8, -1, 0], [-2.2, 9.5, -2.2, 31.0, -1, 0], [2.2, 9.5, 2.2, 31.0, 1, 0],
]
const HALL_FACE_Z := -13.4
const HALL_WEST := -22.5
const HALL_EAST := 4.4
const HALL_HEIGHT := 7.0
const FURNACE_AT := Vector3(-8.0, DIRT_Y, -12.95)
## The line the bodies hang from: out of the hall door, west past the furnace,
## south beside the presses, up over the crusher. Points are hook heights.
const HOOK_Y := 3.35
const HOOK_LINE: Array[Vector3] = [
	Vector3(3.0, HOOK_Y, -14.6), Vector3(3.0, HOOK_Y, -12.7), Vector3(2.4, HOOK_Y, -12.1), Vector3(-12.6, HOOK_Y, -12.1), Vector3(-13.2, HOOK_Y, -11.5),
	Vector3(-13.2, HOOK_Y, 0.8), Vector3(-13.3, 4.75, 4.4), Vector3(-13.55, 4.75, 6.4),
]
const CRUSHER_AT := Vector3(-13.55, DIRT_Y, 6.4)
const EYE_BIN_AT := Vector3(-10.7, 0.2, 6.375)
const EYE_BIN_SIZE := Vector3(2.4, 0.78, 3.1)
## The press street: belt from south to north, and the presses it runs through.
const STREET_X := -10.8
const BELT_FROM := 3.35
const BELT_TO := -3.7
const BELT_TOP := 0.98
const PRESSES := [1.05, -2.45]
## Loose scrap yard pieces: containers x, z, length, paint, yaw.
const CONTAINERS := [
	[-19.6, -8.8, 6.0, Color("#8a7550"), 0.28], [-21.2, 1.8, 6.0, Color("#5f6a6c"), 1.45], [-18.4, 13.4, 6.0, Color("#6f4430"), 0.12],
	[23.6, -10.4, 6.0, Color("#6b6a60"), -0.5], [21.6, 14.4, 6.0, Color("#8a7550"), 0.3],
]
## Sheds beyond the yard: x, z, width, depth, height, paint, yaw.
const SHEDS := [
	[-26.4, -11.6, 6.5, 5.0, 4.6, Color("#a49c8c"), 0.12], [-26.6, 10.0, 5.5, 4.6, 3.4, Color("#8f897d"), -0.1], [25.2, -3.6, 5.6, 5.4, 4.2, Color("#9d9587"), 0.08],
	[-12.6, 21.6, 6.0, 4.0, 2.4, Color("#8d8678"), 0.1], [9.8, 21.8, 5.2, 4.0, 2.4, Color("#9a9284"), -0.14],
]
## Heaps of rejects: x, z, spread, pieces.
const REJECTS := [
	[-17.6, -3.4, 1.7, 26], [15.2, -8.6, 2.0, 32], [13.7, -12.6, 1.8, 26], [19.6, -1.4, 1.5, 20], [18.6, 8.4, 1.7, 24], [-17.4, 7.6, 1.5, 20],
	[-7.6, 13.2, 1.1, 14], [8.0, 13.4, 1.1, 14], [5.2, -13.2, 1.1, 14], [-20.8, -14.2, 1.6, 18],
]
## Pressed cubes: x, z, size, yaw, height off the ground.
const BALES := [
	[-16.0, 3.0, 1.1, 0.1, 0.0], [-16.2, 4.3, 1.1, -0.1, 0.0], [-16.05, 3.6, 1.0, 0.3, 1.1], [-17.4, 3.5, 1.1, 0.2, 0.0], [14.2, 9.9, 1.1, 0.2, 0.0], [15.5, 10.3, 1.1, -0.2, 0.0],
	[14.8, 10.1, 1.0, 0.5, 1.1], [-14.6, 10.9, 1.1, 0.1, 0.0], [-13.2, 11.2, 1.0, 0.4, 0.0], [13.0, -5.9, 1.1, 0.15, 0.0], [14.1, -5.4, 1.0, -0.3, 0.0], [5.4, 11.8, 0.9, 0.3, 0.0],
	[-5.9, 11.7, 0.9, -0.2, 0.0], [20.6, 4.4, 1.1, 0.3, 0.0], [21.8, 4.9, 1.1, 0.0, 0.0],
]
## The bare slope east of the hall: silos and a slid container at its foot, where the
## fixed view looks, and more waste along the top.
## Silos: x, z, width, height, paint.
const RIDGE_SILOS := [[7.1, -16.9, 2.3, 3.7, Color("#a89a7c")], [9.7, -17.5, 2.0, 2.8, Color("#7f8a88")]]
## Containers: x, z, yaw, length, paint, pitch, roll, how far the floor sits above the top.
const RIDGE_CONTAINERS := [[14.2, -18.3, 0.16, 4.2, Color("#8a5138"), 0.16, -0.05, 0.1], [24.6, -20.6, -0.35, 5.0, Color("#5f6a6c"), 0.0, 0.07, -0.2]]
## Rejects: x, z, spread, pieces.
const RIDGE_REJECTS := [[7.4, -22.6, 1.3, 20], [11.4, -22.7, 1.6, 26], [11.9, -16.2, 1.2, 18], [21.8, -18.2, 1.5, 22]]
## Pressed cubes: x, z, size, yaw, height off the heap.
const RIDGE_BALES := [[9.2, -22.9, 1.1, 0.2, 0.0], [14.2, -22.5, 1.1, -0.15, 0.0], [13.1, -22.6, 1.0, 0.3, 0.0], [13.7, -22.55, 1.0, 0.1, 1.1], [23.8, -17.6, 1.1, 0.2, 0.0]]
## Gantry crane east of the railway: two legs, a beam and two hooks.
const CRANE_Z := -4.8
const CRANE_WEST := 13.4
const CRANE_EAST := 23.2
const CRANE_TOP := 5.9
## Hooks on the crane: x, cable length, which head hangs from it.
const CRANE_HOOKS := [[16.8, 1.9, 1], [20.6, 2.9, 0]]
const CAROUSEL_AT := Vector3(16.4, DIRT_Y, 3.2)
## Two welding arms: where they stand and which way they reach.
const WELDERS := [[Vector3(-15.0, DIRT_Y, -0.9), PI * 0.5], [Vector3(13.75, DIRT_Y, 0.2), 0.0]]
## Far enough down the road to stay out of the view from the entrance.
const GATE_AT := Vector3(0, DIRT_Y, 21.6)
const TOWER_AT := Vector3(0, 0.2, -9.9)
const GLASS_AT := Vector3(0, 0.2, -3.6)
const COLOSSUS_AT := Vector3(8.5, 1.15, -10.0)
const COLOSSUS_SIZE := 2.75
const JACK_AT := Vector3(-3.2, 0.2, 6.0)
const JACK_SIZE := 0.9
const TOP_AT := Vector3(2.9, 0.2, -0.4)
## The gate to the dream city stands beside the clock. The east bay stays open for a future stand.
const PARADE_BAY := Rect2(-4.3, -10.75, 2.5, 1.9)
const EAST_BAY := Rect2(12.1, 4.15, 2.6, 3.5)
const STAND_BAYS: Array[Rect2] = [EAST_BAY]
## Rail yard bed; the tail siding reaches south between the two control desks.
const YARD_BED := Rect2(4.75, -6.2, 6.8, 7.35)
const YARD_TAIL := Rect2(7.5, 1.15, 1.2, 0.75)
const YARD_TOP := 0.26

var world: Node3D
var kit: Kit
var cold: ColdKit
var clock_hour: MeshInstance3D
var clock_minute: MeshInstance3D
var pendulum_at := Vector3.ZERO
var clock_face_at := Vector3.ZERO
var station_label: Label3D
var lever: MeshInstance3D
## Signal arms over the left and right branch.
var signals: Array[MeshInstance3D] = []
## Where wind-up keys turn (each key's shaft runs along the pose's Z), and how big they are.
var keys: Array[Transform3D] = []
var key_sizes := PackedFloat32Array()
## The chute glass eyes roll down, from the crusher into the bin.
var eye_chute := PackedVector3Array()
## Extractor fans: centre and size.
var fans: Array[Array] = []
var ram_rests: Array[Vector3] = []
var weld_shoulders: Array[Transform3D] = []
## The powered eye of the giant head, looking along +Z.
var great_eye := Transform3D.IDENTITY
var punch_label: Label3D
var _ground_y: float
var eye_glass: ShaderMaterial


func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	cold = ColdKit.new(kit)
	_ground_y = owner.GROUND_Y


func build() -> void:
	_build_ground()
	await world.build_pause()
	_build_kerbs()
	await world.build_pause()
	_build_hall()
	await world.build_pause()
	_build_hook_line()
	await world.build_pause()
	_build_press_street()
	await world.build_pause()
	_build_workshop()
	await world.build_pause()
	_build_clock_tower()
	await world.build_pause()
	_build_station()
	await world.build_pause()
	_build_colossus()
	await world.build_pause()
	_build_plaza()
	await world.build_pause()
	_build_gate()
	await world.build_pause()
	_build_scrapyard()
	await world.build_pause()
	_build_lights()


## Windows and the clock dial follow the lamps; the furnace burns at every hour.
func apply_time_of_day(lamp_level: float) -> void:
	kit.set_glow(lamp_level * 2.0)
	cold.set_night(lamp_level)
	eye_glass.set_shader_parameter("energy", lerpf(1.1, 2.6, clampf(lamp_level / 0.82, 0.0, 1.0)))


## Height of the ground at a point off the yard: a heap's flat top or the dirt.
static func dirt_height(point: Vector2) -> float:
	for heap: Array in HEAPS:
		if Rect2(heap[0], heap[1], heap[2], heap[3]).has_point(point): return float(heap[4])
	return DIRT_Y


## Repeatable 0..1 scatter value, so the yard is identical on every visit.
func _scatter(seed_value: float) -> float:
	return fposmod(sin(seed_value * 12.9898) * 43758.5453, 1.0)


func _add_key(pose: Transform3D, size := 1.0) -> void:
	keys.append(pose)
	key_sizes.append(size)


## A cold material with its own paint, for the few meshes that cannot be batched.
func _painted(kind: String, paint: Color, wear := 0.7) -> Material:
	var key := "toy-cold:%s:%s" % [kind, paint.to_html(false)]
	if world.material_cache.has(key): return world.material_cache[key]
	var shared := cold.material(kind)
	if not shared is ShaderMaterial: return shared
	var made := shared.duplicate() as ShaderMaterial
	made.set_shader_parameter("tint", paint)
	made.set_shader_parameter("wear", wear)
	world.material_cache[key] = made
	return made


# --- Ground -----------------------------------------------------------------------

func _build_ground() -> void:
	var field: Rect2 = world.dress_rect(Rect2(-110, -110, 220, 220))
	var plane := PlaneMesh.new()
	plane.size = field.size
	var dirt := _painted("asphalt", Color("#b3a691"), 1.0)
	var yard: MeshInstance3D = world._mesh(plane, Vector3(field.get_center().x, DIRT_Y, field.get_center().y), dirt)
	yard.name = "ToyYard"
	yard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for heap: Array in HEAPS:
		kit.mound(Rect2(heap[0], heap[1], heap[2], heap[3]), float(heap[4]), float(heap[4]) - DIRT_Y + 0.12, float(heap[5]), _painted("asphalt", Color("#7d7264"), 1.0), float(heap[6]))
	for area: Dictionary in world.AREAS:
		var rect: Rect2 = area.rect
		var paving: Array = PAVING[area.id]
		var floor_mesh: MeshInstance3D = world._box(Vector3(rect.get_center().x, _ground_y - 0.15, rect.get_center().y), Vector3(rect.size.x, 0.3, rect.size.y), paving[1], true)
		floor_mesh.name = "ToyFloor_" + str(area.id)
		world._set_registered_surface(floor_mesh, _painted(paving[0], paving[1]))
	# The haul road runs south through the works gate.
	var way: Rect2 = Rect2(-2.2, 9.5, 4.4, 32.5) if world.embedded_in == null else world._site.approach
	cold.slab("asphalt", Vector3(way.get_center().x, _ground_y - 0.16, way.get_center().y), Vector3(way.size.x, 0.3, way.size.y), Color("#a89f90"))
	for bay in STAND_BAYS:
		cold.slab("plates", Vector3(bay.get_center().x, _ground_y - 0.16, bay.get_center().y), Vector3(bay.size.x, 0.3, bay.size.y), Color("#9d978b"))
	var paint := kit.detail
	# Lanes: where people walk, and where they do not.
	Props.hazard_bar(paint, Vector3(0, _ground_y, 4.62), 8.2)
	Props.hazard_bar(paint, Vector3(-9.35, _ground_y, -0.2), 7.0, false, 0.24)
	Props.hazard_bar(paint, Vector3(8.2, _ground_y, 1.72), 6.6, true, 0.22)
	Props.hazard_bar(paint, Vector3(4.2, _ground_y, -8.6), 4.0, false, 0.26)
	for side: float in [-1.0, 1.0]:
		for dash in 9:
			if _scatter(dash * 3.1 + side) < 0.25: continue
			paint.box(Vector3(side * 1.95, _ground_y + 0.004, 10.4 + dash * 1.9), Vector3(0.1, 0.008, 1.0), Props.HAZARD.darkened(0.3))
	cold.stencil("人員靠右", Vector3(0.95, _ground_y, 10.6), 0.42, Props.CONCRETE)
	cold.stencil("手離滾輪", Vector3(-8.35, _ground_y, -2.35), 0.36, Props.HAZARD, PI * 0.5)
	cold.stencil("成品 ↑", Vector3(-3.4, _ground_y, -6.7), 0.4, Props.CONCRETE)
	cold.stencil("廢品 →", Vector3(3.3, _ground_y, 5.55), 0.4, Props.CONCRETE)
	# Oil where the forklifts stood: flat patches, one batch (ART-152).
	var patches: Array[Transform3D] = []
	var shapes: Array[Color] = []
	for stain: Array in [[-7.0, 4.3, 0.8], [1.4, 1.2, 0.55], [-2.9, -2.6, 0.6], [7.2, 4.4, 0.9], [10.6, 5.0, 0.5], [-9.0, -5.6, 0.7], [2.6, 7.2, 0.5], [-1.0, 12.8, 0.8], [0.8, 16.0, 0.6]]:
		var turn := Basis(Vector3.UP, float(stain[0]) * 1.7)
		patches.append(Transform3D(turn * Basis.from_scale(Vector3(float(stain[2]) * 2.5, 1.0, float(stain[2]) * 1.9)), Vector3(stain[0], _ground_y + OIL_LIFT, stain[1])))
		shapes.append(Color(_scatter(float(stain[0]) * 2.3), 0.55 + 0.45 * _scatter(float(stain[1]) * 1.3), 0.0))
	var film := ShaderMaterial.new()
	film.shader = OIL
	world.material_cache["toy:oil"] = film
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	var oil: MultiMeshInstance3D = world._multi_mesh(flat, Vector3.ZERO, patches, shapes, film)
	oil.name = "OilPatches"
	oil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Swarf, washers and the odd eye that missed the bin.
	for crumb in 130:
		var spot := Vector2((_scatter(crumb * 1.7) - 0.5) * 26.0, -11.0 + 22.0 * _scatter(crumb * 2.9))
		var level: float = _ground_y if world._on_yard(spot) else DIRT_Y
		var size := 0.05 + 0.06 * _scatter(crumb * 5.1)
		match crumb % 4:
			0: paint.tube(Vector3(spot.x, level + 0.012, spot.y), size, size, 0.02, Props.STEEL, 6)
			1: paint.box(Vector3(spot.x, level + 0.012, spot.y), Vector3(size * 2.4, 0.02, size * 0.6), Props.RUST, Basis(Vector3.UP, crumb))
			2: paint.box(Vector3(spot.x, level + 0.004, spot.y), Vector3(size * 2.6, 0.006, size * 1.9), Props.CONCRETE.lightened(0.15), Basis(Vector3.UP, crumb * 0.7))
			3: if crumb % 12 == 3: Props.glass_eye(paint, Vector3(spot.x, level + 0.07, spot.y), 0.07, Basis.from_euler(Vector3(-0.7, crumb, 0)), crumb)


## Low concrete kerb, chipped, with the yellow paint surviving on some lengths.
func _build_kerbs() -> void:
	var runs: Array = KERBS.duplicate()
	var bay := EAST_BAY
	runs.append_array([[bay.position.x, bay.position.y, bay.end.x, bay.position.y, 0, -1], [bay.end.x, bay.position.y, bay.end.x, bay.end.y, 1, 0], [bay.position.x, bay.end.y, bay.end.x, bay.end.y, 0, 1]])
	var laid := 0
	for run: Array in runs:
		var from := Vector2(float(run[0]), float(run[1]))
		var to := Vector2(float(run[2]), float(run[3]))
		var outward := Vector2(float(run[4]), float(run[5]))
		var count := maxi(1, roundi(from.distance_to(to) / 1.25))
		for index in count:
			laid += 1
			if _scatter(laid * 2.3) < 0.07: continue
			var at := from.lerp(to, (index + 0.5) / count) + outward * 0.14
			var length := from.distance_to(to) / count - 0.04
			var paint: Color = Props.HAZARD.darkened(0.12) if laid % 3 == 0 else Props.CONCRETE.darkened(0.1 + 0.15 * _scatter(laid * 1.1))
			cold.slab("concrete", Vector3(at.x, DIRT_Y + 0.07, at.y), Vector3(length, 0.24, 0.26) if is_zero_approx(outward.x) else Vector3(0.26, 0.24, length), paint, 0.05 * (_scatter(laid * 7.7) - 0.5))


# --- North: the assembly hall -----------------------------------------------------

func _build_hall() -> void:
	var length := HALL_EAST - HALL_WEST
	var middle := (HALL_EAST + HALL_WEST) * 0.5
	cold.slab("corrugated", Vector3(middle, HALL_HEIGHT * 0.5, HALL_FACE_Z - 2.6), Vector3(length, HALL_HEIGHT, 5.0), Color("#a39a88"))
	cold.slab("concrete", Vector3(middle, 0.62, HALL_FACE_Z - 0.02), Vector3(length, 1.1, 0.3), Props.CONCRETE.darkened(0.2))
	for column in 8:
		var x := HALL_WEST + 0.4 + column * (length - 0.8) / 7.0
		cold.slab("panel", Vector3(x, HALL_HEIGHT * 0.5, HALL_FACE_Z + 0.05), Vector3(0.36, HALL_HEIGHT, 0.36), Props.GREASE.lightened(0.15))
	cold.slab("panel", Vector3(middle, HALL_HEIGHT + 0.1, HALL_FACE_Z - 2.6), Vector3(length + 0.6, 0.3, 5.6), Props.IRON.lightened(0.15))
	# Saw-tooth roof lights, seen from the north end of the yard.
	for tooth in 6: cold.slab("corrugated", Vector3(HALL_WEST + 2.2 + 4.5 * tooth, HALL_HEIGHT + 0.7, HALL_FACE_Z - 2.6), Vector3(2.6, 1.0, 4.6), Color("#8f8778"))
	# Window band: a few panes still lit, the rest boarded or gone.
	for pane in 22:
		var at := Vector3(HALL_WEST + 1.5 + pane * 1.19, 5.55, HALL_FACE_Z)
		if absf(at.x + 8.0) < 3.6: continue
		kit.detail.box(at, Vector3(1.02, 0.92, 0.16), Props.INK)
		if pane % 5 == 1: kit.glow.box(at + Vector3(0, 0, 0.09), Vector3(0.88, 0.78, 0.02), Color("#e8c98a"))
		elif pane % 5 == 3: kit.detail.box(at + Vector3(0, 0.05, 0.1), Vector3(1.0, 0.24, 0.05), Props.GREASE, Basis(Vector3.BACK, 0.25))
		else: kit.detail.box(at + Vector3(0, 0, 0.09), Vector3(0.88, 0.78, 0.02), Color("#59605f"))
		kit.detail.box(at + Vector3(0, 0, 0.11), Vector3(0.05, 0.8, 0.03), Props.INK)
	# Doorway the line comes out of.
	kit.detail.box(Vector3(3.0, 1.95, HALL_FACE_Z + 0.02), Vector3(2.0, 3.8, 0.24), Props.INK.darkened(0.6))
	for side: float in [-1.0, 1.0]:
		cold.slab("panel", Vector3(3.0 + side * 1.1, 1.95, HALL_FACE_Z + 0.12), Vector3(0.24, 3.9, 0.3), Props.HAZARD.darkened(0.12))
		for stripe in 9: kit.detail.box(Vector3(3.0 + side * 1.1, 0.35 + stripe * 0.42, HALL_FACE_Z + 0.276), Vector3(0.23, 0.18, 0.012), Props.INK, Basis(Vector3.BACK, 0.35))
	# Strip curtain, pushed open where the bodies come through.
	for strip in 9:
		if strip in [3, 4, 5]: continue
		kit.detail.box(Vector3(3.0 - 0.88 + strip * 0.22, 1.9, HALL_FACE_Z + 0.16), Vector3(0.18, 3.5, 0.02), Color("#8d7a45"), Basis(Vector3.BACK, 0.03 * sin(strip * 2.0)))
	cold.sign_board(Vector3(-8.0, 5.45, HALL_FACE_Z + 0.3), "第七組裝廠", Vector2(5.4, 0.95), Props.INK, Props.HAZARD)
	cold.neon_frame(Vector3(-8.0, 5.45, HALL_FACE_Z + 0.4), Vector2(5.7, 1.2), Props.EYE, 0.0, 0.85)
	cold.sign_board(Vector3(-3.1, 3.75, HALL_FACE_Z + 0.3), "今日產量 0／312", Vector2(3.0, 0.62), Props.IRON, Props.CONCRETE.lightened(0.3))
	# Raised on a brick plinth, so its mouth shows over the gear frame in front.
	cold.slab("brick", FURNACE_AT + Vector3(0, 0.45, -0.25), Vector3(4.6, 0.9, 1.3), Color("#a07058"))
	Props.furnace(cold, FURNACE_AT + Vector3(0, 0.9, 0), 2.7)
	# Air plant and pipework climbing the wall.
	for fan: Array in [[-13.6, 3.6, 0.8], [-17.2, 3.6, 0.8], [-1.0, 5.9, 0.5]]:
		var hub := Vector3(float(fan[0]), float(fan[1]), HALL_FACE_Z + 0.24)
		Props.fan_cage(cold, hub, float(fan[2]))
		fans.append([hub, float(fan[2]) * 1.85])
	cold.pipe([Vector3(HALL_WEST, 4.5, HALL_FACE_Z + 0.35), Vector3(-10.6, 4.5, HALL_FACE_Z + 0.35), Vector3(-10.6, 3.9, HALL_FACE_Z + 0.35)] as Array[Vector3], 0.16, Props.RUST)
	cold.pipe([Vector3(-5.4, 3.9, HALL_FACE_Z + 0.35), Vector3(-5.4, 6.2, HALL_FACE_Z + 0.35), Vector3(1.4, 6.2, HALL_FACE_Z + 0.35)] as Array[Vector3], 0.12, Props.STEEL)
	cold.ladder(Vector3(1.2, DIRT_Y, HALL_FACE_Z + 0.2), HALL_HEIGHT, 0.0, Props.STEEL)
	# Stacks behind: the furnace flue and two older ones.
	for stack: Array in [[-8.0, -16.8, 1.7, 6.2], [-15.6, -17.0, 1.4, 5.0], [0.6, -16.6, 1.2, 4.4]]:
		var foot := Vector3(float(stack[0]), HALL_HEIGHT, float(stack[1]))
		cold.drum("brick", foot + Vector3(0, float(stack[3]) * 0.5, 0), float(stack[2]), float(stack[3]), Color("#a87a62"))
		for band in 2: kit.detail.tube(foot + Vector3(0, float(stack[3]) * (0.55 + 0.35 * band), 0), float(stack[2]) * 0.52, float(stack[2]) * 0.52, 0.14, Props.IRON, 16)
	# Bodies that never got a hook lean along the foot of the wall.
	for lean in 7:
		var x := -21.2 + lean * 1.15
		Props.heads(kit, lean).add(Vector3(x, 1.42, HALL_FACE_Z + 0.5), Vector3.ONE * 0.32, Basis.from_euler(Vector3(-0.25, 0.2 * sin(lean * 2.0), 0.25 * sin(lean * 1.3))), Props.VINYL[lean % 4])
		kit.detail.ball(Vector3(x, 0.72, HALL_FACE_Z + 0.6), 0.36, Props.VINYL[lean % 4], Color.TRANSPARENT, 10, 6, 1.15)
		Props.limbs(kit, 1).add(Vector3(x - 0.18, 0.28, HALL_FACE_Z + 1.0), Vector3.ONE, Basis(Vector3.RIGHT, -PI * 0.5), Props.VINYL[lean % 4])
		if lean % 3 != 1: Props.limbs(kit, 1).add(Vector3(x + 0.2, 0.28, HALL_FACE_Z + 1.0), Vector3.ONE, Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, 0.2), Props.VINYL[lean % 4])
	kit.contact(Vector3(-17.7, DIRT_Y, HALL_FACE_Z + 0.7), 8.6, 1.8)


## The overhead rail, its brackets and the crusher it ends in.
func _build_hook_line() -> void:
	for index in range(1, HOOK_LINE.size()):
		var from := HOOK_LINE[index - 1] + Vector3(0, 0.24, 0)
		var to := HOOK_LINE[index] + Vector3(0, 0.24, 0)
		var run := to - from
		var turn := Basis(Vector3.UP, atan2(run.x, run.z)) * Basis(Vector3.RIGHT, -atan2(run.y, Vector2(run.x, run.z).length()))
		var middle := (from + to) * 0.5
		kit.surface(cold.material("panel")).add(middle + Vector3(0, 0.12, 0), Vector3(0.3, 0.07, run.length() + 0.12), turn, Props.IRON.lightened(0.35))
		kit.surface(cold.material("panel")).add(middle, Vector3(0.07, 0.24, run.length() + 0.08), turn, Props.IRON.lightened(0.2))
	# Brackets off the hall wall.
	for x: float in [0.4, -2.6, -4.6, -11.2]:
		kit.detail.box(Vector3(x, HOOK_Y + 0.46, -12.75), Vector3(0.14, 0.14, 1.5), Props.STEEL)
		kit.detail.box(Vector3(x, HOOK_Y + 0.05, -13.0), Vector3(0.1, 0.1, 0.95), Props.STEEL, Basis(Vector3.RIGHT, 0.75))
	# Portal posts on the far side of the western run, so nothing stands before the yard.
	for post: Array in [[-9.4, 0.0], [-5.4, 0.0], [-1.4, 0.0], [2.4, 0.75], [4.9, 1.4]]:
		var top := HOOK_Y + 0.44 + float(post[1])
		var foot := Vector3(-14.25, DIRT_Y, float(post[0]))
		cold.slab("panel", foot + Vector3(0, top * 0.5, 0), Vector3(0.2, top, 0.2), Props.IRON.lightened(0.3))
		cold.slab("concrete", foot + Vector3(0, 0.12, 0), Vector3(0.6, 0.24, 0.6), Props.CONCRETE.darkened(0.25))
		kit.detail.box(foot + Vector3(0.55, top - 0.06, 0), Vector3(1.3, 0.14, 0.14), Props.STEEL)
		for stripe in 3: kit.detail.box(foot + Vector3(0, 0.55 + stripe * 0.34, 0), Vector3(0.215, 0.16, 0.215), Props.HAZARD if stripe != 1 else Props.INK)
	Props.crusher(cold, CRUSHER_AT)
	cold.sign_board(CRUSHER_AT + Vector3(0, 1.15, 1.12), "只收不合格", Vector2(1.7, 0.36), Props.INK, Props.HAZARD)
	cold.ladder(CRUSHER_AT + Vector3(-1.3, 0, 0), 2.1, -PI * 0.5, Props.STEEL)
	# Chute from the crusher's flank to the eye bin.
	var spout := CRUSHER_AT + Vector3(1.2, 1.62, -0.7)
	eye_chute = PackedVector3Array([spout, spout + Vector3(0.22, -0.12, 1.5), spout + Vector3(0.62, -0.36, 0.5), Vector3(EYE_BIN_AT.x - 0.75, EYE_BIN_AT.y + EYE_BIN_SIZE.y + 0.2, EYE_BIN_AT.z - 0.1), Vector3(EYE_BIN_AT.x - 0.2, EYE_BIN_AT.y + EYE_BIN_SIZE.y - 0.05, EYE_BIN_AT.z)])
	for index in range(1, eye_chute.size() - 1):
		var run := eye_chute[index] - eye_chute[index - 1]
		var turn := Basis(Vector3.UP, atan2(run.x, run.z)) * Basis(Vector3.RIGHT, -atan2(run.y, Vector2(run.x, run.z).length()))
		var middle := (eye_chute[index] + eye_chute[index - 1]) * 0.5 - Vector3(0, 0.12, 0)
		kit.detail.box(middle, Vector3(0.36, 0.03, run.length() + 0.2), Props.STEEL, turn)
		for side: float in [-0.18, 0.18]: kit.detail.box(middle + turn * Vector3(side, 0.08, 0), Vector3(0.03, 0.18, run.length() + 0.2), Props.HAZARD.darkened(0.3), turn)
	Props.eye_bin(cold, EYE_BIN_AT, EYE_BIN_SIZE)
	cold.sign_board(EYE_BIN_AT + Vector3(0, 0.44, EYE_BIN_SIZE.z * 0.5 + 0.08), "玻璃眼 回收 1／4", Vector2(1.9, 0.34), Props.CONCRETE.darkened(0.1), Props.INK)
	kit.blocker(EYE_BIN_AT + Vector3(0, 0.7, 0), Vector3(2.8, 1.4, 3.55), 0.0, "plush")


# --- West: the press street ---------------------------------------------------------

func _build_press_street() -> void:
	var south := Vector3(STREET_X, _ground_y, BELT_FROM)
	var north := Vector3(STREET_X, _ground_y, BELT_TO)
	Props.roller_table(cold, north, south, BELT_TOP - 0.1)
	for index in PRESSES.size():
		ram_rests.append(Props.press(cold, Vector3(STREET_X, _ground_y, float(PRESSES[index])), ["積木街 02", "積木街 01"][index]))
	# Belt drums, the feed hopper to the south and the cage it empties into.
	for end: Vector3 in [south, north]: kit.detail.tube(end + Vector3(0, BELT_TOP - 0.16, 0), 0.15, 0.15, 1.1, Props.INK, 10, Props.ACROSS)
	kit.blocker(Vector3(-10.83, 1.2, -0.2), Vector3(2.55, 2.4, 7.2), 0.0, "blocks")
	# Warning plate on its own post, facing the walk.
	var plate := Vector3(-9.15, _ground_y, 3.95)
	kit.detail.box(plate + Vector3(0, 0.75, -0.05), Vector3(0.08, 1.5, 0.08), Props.STEEL)
	cold.sign_board(plate + Vector3(0, 1.45, 0), "已夾 9 人", Vector2(1.25, 0.42), Props.HAZARD, Props.INK)
	kit.contact(plate, 0.5, 0.4)
	_add_key(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(STREET_X + 1.24, 1.5, float(PRESSES[1]) - 0.3)), 0.8)


# --- North-west: rework ---------------------------------------------------------------

func _build_workshop() -> void:
	# An open frame carries the gears, so the furnace shows between them.
	var wall := Vector3(-7.95, _ground_y, -10.45)
	cold.slab("concrete", wall + Vector3(0, 0.45, 0), Vector3(5.5, 0.9, 0.34), Props.CONCRETE.darkened(0.18))
	for post: float in [-2.7, -0.55, 0.9, 2.7]: cold.slab("panel", wall + Vector3(post, 1.4, 0), Vector3(0.18, 2.8, 0.24), Props.IRON.lightened(0.3))
	for beam: float in [1.5, 2.72]: cold.slab("panel", wall + Vector3(0, beam, -0.02), Vector3(5.6, 0.14, 0.16), Props.IRON.lightened(0.2))
	cold.sign_board(wall + Vector3(1.8, 2.72, 0.16), "維修台 · 重置", Vector2(1.9, 0.4), Props.INK, Props.HAZARD)
	# Faces waiting for a body, on the board at the east end.
	var board := wall + Vector3(1.8, 1.72, 0.1)
	cold.slab("panel", board, Vector3(1.7, 1.5, 0.05), Props.ASH.darkened(0.2))
	for mask in 6:
		var at := board + Vector3(-0.54 + 0.54 * (mask % 3), 0.34 - 0.7 * floorf(mask / 3.0), 0.1)
		if mask == 4:
			kit.detail.box(at + Vector3(0, 0, -0.06), Vector3(0.3, 0.36, 0.01), Color("#59554c"))
			continue
		Props.heads(kit, mask).add(at, Vector3(0.21, 0.21, 0.13), Basis.IDENTITY, Props.VINYL[mask % 4])
	# The bench: one body open on it, a vice, tools and the lamp over them.
	var bench := Vector3(-6.7, _ground_y, -9.55)
	cold.slab("planks", bench + Vector3(0, 0.88, 0), Vector3(2.9, 0.12, 0.9), Color("#a08a6c"))
	for leg: float in [-1.25, 1.25]: cold.slab("panel", bench + Vector3(leg, 0.41, 0), Vector3(0.2, 0.82, 0.8), Props.IRON.lightened(0.2))
	kit.detail.box(bench + Vector3(0, 0.3, 0.02), Vector3(2.3, 0.06, 0.7), Props.STEEL)
	kit.detail.ball(bench + Vector3(-0.35, 1.1, 0), 0.3, Props.VINYL[1], Color.TRANSPARENT, 12, 6, 0.8)
	kit.detail.box(bench + Vector3(-0.35, 1.33, 0.02), Vector3(0.3, 0.03, 0.26), Props.INK)
	for spring in 4: kit.detail.tube(bench + Vector3(-0.44 + 0.06 * spring, 1.36, 0.02), 0.02, 0.02, 0.1 + 0.03 * (spring % 2), Props.STEEL, 5)
	Props.heads(kit, 1).add(bench + Vector3(-1.0, 1.12, 0.02), Vector3.ONE * 0.26, Basis.from_euler(Vector3(-1.1, 0.5, 0)), Props.VINYL[1])
	Props.limbs(kit, 0).add(bench + Vector3(0.35, 1.03, 0.16), Vector3.ONE, Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, PI * 0.5), Props.VINYL[1])
	kit.detail.box(bench + Vector3(0.95, 1.04, -0.1), Vector3(0.24, 0.2, 0.32), Props.IRON)
	kit.detail.box(bench + Vector3(0.95, 1.17, -0.16), Vector3(0.28, 0.1, 0.1), Props.STEEL)
	kit.detail.tube(bench + Vector3(1.24, 1.02, 0.2), 0.07, 0.07, 0.16, Props.HAZARD, 8)
	kit.detail.tube(bench + Vector3(0.2, 1.42, -0.36), 0.025, 0.025, 1.0, Props.STEEL, 5)
	kit.detail.tube(bench + Vector3(0.0, 1.9, -0.16), 0.2, 0.06, 0.18, Props.IRON, 10, Basis(Vector3.RIGHT, 0.3))
	cold.lit_panel(bench + Vector3(0.0, 1.81, -0.13), Vector3(0.24, 0.02, 0.24), Color("#ffe2a8"))
	kit.blocker(Vector3(-8.05, 1.3, -9.9), Vector3(5.7, 2.6, 1.8), 0.0, "metal")
	# Rack of heads down the west side, four shelves, every face to the aisle.
	var rack := Vector3(-10.25, _ground_y, -6.35)
	for shelf in 4:
		cold.slab("plates", rack + Vector3(0, 0.18 + 0.62 * shelf, 0), Vector3(0.95, 0.06, 5.0), Props.ASH)
		if shelf == 3: continue
		for slot in 8:
			if _scatter(slot * 3.3 + shelf * 9.1) < 0.16: continue
			var look := Basis(Vector3.UP, PI * 0.5 - 0.35 + 0.5 * (_scatter(slot + shelf * 4.7) - 0.5)) * Basis(Vector3.BACK, 0.3 * (_scatter(slot * 2.2 + shelf) - 0.5))
			var kind := slot + shelf
			Props.heads(kit, kind).add(rack + Vector3(0.02, 0.45 + 0.62 * shelf, -2.12 + 0.61 * slot), Vector3.ONE * 0.225, look, Props.VINYL[(slot * 3 + shelf) % 4])
	for z: float in [-2.45, -0.8, 0.8, 2.45]:
		for x: float in [-0.44, 0.44]: kit.detail.box(rack + Vector3(x, 1.05, z), Vector3(0.07, 2.1, 0.07), Props.HAZARD.darkened(0.4))
	cold.sign_board(rack + Vector3(0.5, 2.2, 0), "缺眼 ・ 缺嘴 ・ 缺人", Vector2(2.6, 0.3), Props.INK, Props.CONCRETE.lightened(0.2), PI * 0.5)
	kit.contact(rack, 1.6, 5.6)
	kit.blocker(Vector3(-10.2, 1.3, -6.4), Vector3(1.4, 2.6, 5.2), 0.0, "blocks")


# --- The clock --------------------------------------------------------------------------

## Clock tower on a riveted shaft: the head on its pendulum swings behind the
## grille. The hands and the pendulum are separate meshes so they can turn.
func _build_clock_tower() -> void:
	var at := TOWER_AT
	var paint: Material = world._vertex_color_material("scenery-detail")
	cold.slab("concrete", at + Vector3(0, 0.25, 0), Vector3(3.3, 0.5, 2.1), Props.CONCRETE.darkened(0.15))
	cold.slab("panel", at + Vector3(0, 0.72, 0), Vector3(2.7, 0.44, 1.9), Props.IRON.lightened(0.3))
	cold.slab("panel", at + Vector3(0, 2.1, -0.35), Vector3(2.1, 2.4, 1.0), Color("#8b8374"))
	for side: float in [-1.0, 1.0]:
		cold.slab("panel", at + Vector3(side * 1.05, 2.1, 0.2), Vector3(0.24, 2.4, 1.5), Props.IRON.lightened(0.35))
		for stripe in 6: kit.detail.box(at + Vector3(side * 1.05, 1.1 + 0.4 * stripe, 0.956), Vector3(0.23, 0.17, 0.012), Props.HAZARD if stripe % 2 == 0 else Props.INK, Basis(Vector3.BACK, 0.35))
	cold.slab("panel", at + Vector3(0, 3.36, 0), Vector3(2.7, 0.2, 2.0), Props.IRON.lightened(0.2))
	cold.slab("corrugated", at + Vector3(0, 4.56, 0), Vector3(2.4, 2.2, 1.8), Color("#a0967f"))
	cold.slab("panel", at + Vector3(0, 5.76, 0), Vector3(2.8, 0.2, 2.1), Props.IRON.lightened(0.2))
	# Siren and floodlights in place of a roof.
	for side: float in [-1.0, 1.0]:
		kit.detail.tube(at + Vector3(side * 0.5, 6.15, 0.2), 0.3, 0.12, 0.5, Props.HAZARD.darkened(0.15), 12, Basis(Vector3.RIGHT, PI * 0.5 + 0.2) * Basis(Vector3.BACK, side * 0.4))
		kit.detail.box(at + Vector3(side * 1.1, 6.05, 0.5), Vector3(0.4, 0.3, 0.2), Props.INK, Basis(Vector3.RIGHT, 0.4))
		cold.lit_panel(at + Vector3(side * 1.1, 6.02, 0.62), Vector3(0.32, 0.22, 0.03), Color("#f4ead0"), Basis(Vector3.RIGHT, 0.4), 0.9)
	kit.detail.tube(at + Vector3(0, 7.0, -0.3), 0.05, 0.03, 2.4, Props.STEEL, 6)
	cold.led(at + Vector3(0, 8.2, -0.3), Vector3(0.14, 0.14, 0.14), Props.EMBER, Basis.IDENTITY, 0.6)
	# Clock face: iron rim, a dial that lights after dark, twelve marks.
	var face := at + Vector3(0, 4.56, 0.9)
	clock_face_at = face
	kit.detail.tube(face + Vector3(0, 0, 0.03), 1.0, 1.0, 0.09, Props.IRON, 20, Props.FACING)
	kit.glow.tube(face + Vector3(0, 0, 0.07), 0.86, 0.86, 0.03, Color("#efe2bd"), 20, Props.FACING)
	for mark in 12:
		var turn := Basis(Vector3.BACK, TAU * mark / 12.0)
		kit.detail.box(face + turn * Vector3(0, 0.7, 0) + Vector3(0, 0, 0.09), Vector3(0.05 if mark % 3 != 0 else 0.1, 0.18, 0.02), Props.INK, turn)
	clock_hour = world._mesh(Props.hand_mesh(0.42, 0.09, Props.INK), face + Vector3(0, 0, 0.12), paint)
	clock_hour.name = "ToyClockHourHand"
	clock_minute = world._mesh(Props.hand_mesh(0.62, 0.055, Props.INK), face + Vector3(0, 0, 0.15), paint)
	clock_minute.name = "ToyClockMinuteHand"
	for hand: MeshInstance3D in [clock_hour, clock_minute]: hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.detail.tube(face + Vector3(0, 0, 0.18), 0.07, 0.07, 0.04, Props.STEEL, 8, Props.FACING)
	# The pendulum's cage: dark behind, bars in front of its feet only.
	var cage := at + Vector3(0, 2.05, 0.16)
	kit.detail.box(cage, Vector3(1.84, 2.2, 0.03), Props.INK.darkened(0.5))
	for bar in 7: kit.detail.box(at + Vector3(-0.78 + 0.26 * bar, 1.2, 0.9), Vector3(0.035, 0.5, 0.035), Props.STEEL)
	kit.detail.box(at + Vector3(0, 1.45, 0.9), Vector3(1.86, 0.05, 0.05), Props.STEEL)
	pendulum_at = at + Vector3(0, 3.2, 0.55)
	_add_key(Transform3D(Basis.IDENTITY, at + Vector3(0.62, 0.74, 0.94)), 1.1)
	cold.sign_board(at + Vector3(-0.35, 0.73, 1.0), "整點報數", Vector2(1.5, 0.36), Props.INK, Props.HAZARD)
	kit.blocker(at + Vector3(0, 1.5, 0), Vector3(3.4, 3.0, 2.1), 0.0, "bell")
	# Time clock and card rack on the tower's east side.
	var punch := Vector3(3.15, _ground_y, -10.05)
	cold.slab("panel", punch + Vector3(0, 0.8, 0), Vector3(0.9, 1.6, 0.7), Props.GREASE.lightened(0.35))
	kit.detail.box(punch + Vector3(0, 1.25, 0.36), Vector3(0.56, 0.36, 0.05), Props.INK)
	cold.lit_panel(punch + Vector3(0, 0.96, 0.37), Vector3(0.3, 0.03, 0.02), Props.HAZARD, Basis.IDENTITY, 0.8)
	for card in 10: kit.detail.box(punch + Vector3(-0.34 + 0.17 * (card % 5), 0.66 - 0.3 * floorf(card / 5.0), 0.37), Vector3(0.12, 0.22, 0.02), Props.CONCRETE.lightened(0.3) if card != 7 else Props.RUST)
	punch_label = cold.sign_board(punch + Vector3(0, 1.26, 0.4), "312", Vector2(0.5, 0.3), Props.INK, Props.EYE)
	cold.lit_panel(punch + Vector3(0, 1.72, 0.1), Vector3(0.7, 0.1, 0.3), Color("#f4ead0"), Basis.IDENTITY, 0.7)
	kit.contact(punch, 1.3, 1.1)
	kit.blocker(punch + Vector3(0, 1.3, 0), Vector3(1.0, 2.6, 1.0), 0.0, "metal")


# --- East: the scrap railway --------------------------------------------------------------

## A ballast bed for toy_train's rails, the loading platform and its hopper, the
## signal gantry that carries the status board, the melting arch, buffer stops and
## the two lever desks. The world owns the board's text and the levers' positions.
func _build_station() -> void:
	var bed: MeshInstance3D = world._box(Vector3(YARD_BED.get_center().x, (YARD_TOP - 0.15) * 0.5, YARD_BED.get_center().y), Vector3(YARD_BED.size.x, YARD_TOP + 0.15, YARD_BED.size.y), Props.GREASE)
	bed.name = "ToyRailPlatform"
	world._set_registered_surface(bed, _painted("asphalt", Color("#8a7a66"), 1.0))
	cold.slab("asphalt", Vector3(YARD_TAIL.get_center().x, YARD_TOP - 0.1, YARD_TAIL.get_center().y), Vector3(YARD_TAIL.size.x, 0.2, YARD_TAIL.size.y), Color("#8a7a66"))
	for side: float in [-1.0, 1.0]:
		cold.slab("concrete", Vector3(YARD_BED.get_center().x + side * YARD_BED.size.x * 0.5, YARD_TOP - 0.02, YARD_BED.get_center().y), Vector3(0.18, 0.18, YARD_BED.size.y + 0.14), Props.CONCRETE.darkened(0.2))
	cold.slab("concrete", Vector3(YARD_BED.get_center().x, YARD_TOP - 0.02, YARD_BED.position.y), Vector3(YARD_BED.size.x, 0.18, 0.18), Props.CONCRETE.darkened(0.2))
	for lump in 60:
		var spot := Vector2(YARD_BED.position.x + 0.2 + 6.4 * _scatter(lump * 1.9), YARD_BED.position.y + 0.2 + 6.9 * _scatter(lump * 3.7))
		kit.detail.box(Vector3(spot.x, YARD_TOP + 0.02, spot.y), Vector3.ONE * (0.07 + 0.07 * _scatter(lump * 5.3)), [Props.IRON, Props.RUST, Props.GREASE][lump % 3], Basis.from_euler(Vector3(lump, lump * 1.7, 0)))
	kit.blocker(Vector3(8.225, 1.0, -1.375), Vector3(7.75, 2.0, 5.05), 0.0, "blocks")
	kit.blocker(Vector3(YARD_TAIL.get_center().x, 1.0, 1.5), Vector3(YARD_TAIL.size.x, 2.0, 0.8))
	# Loading platform: a hopper on four legs over a chute, scrap waiting beside it.
	var platform := Vector3(6.85, YARD_TOP, -0.28)
	cold.slab("plates", platform + Vector3(0, 0.15, 0), Vector3(1.5, 0.3, 2.65), Props.ASH)
	Props.hazard_bar(kit.detail, platform + Vector3(0.66, 0.3, 0), 2.6, false, 0.14)
	var hopper := platform + Vector3(-0.1, 0.3, 0.55)
	for x: float in [-0.52, 0.52]:
		for z: float in [-0.5, 0.5]: kit.detail.box(hopper + Vector3(x, 0.5, z), Vector3(0.09, 1.0, 0.09), Props.IRON)
	cold.taper("panel", hopper + Vector3(0, 0.75, 0), 1.5, 0.75, Props.GREASE.lightened(0.35), true, 0.3)
	kit.detail.tube(hopper + Vector3(0, 1.53, 0), 0.78, 0.78, 0.08, Props.HAZARD.darkened(0.12), 18)
	kit.detail.box(hopper + Vector3(0.42, 0.62, 0), Vector3(0.7, 0.05, 0.4), Props.STEEL, Basis(Vector3.BACK, -0.5))
	for piece in 6: Props.limbs(kit, piece).add(hopper + Vector3(0.36 * cos(piece * 1.05), 1.6 + 0.05 * (piece % 2), 0.36 * sin(piece * 1.05)), Vector3.ONE * 0.75, Basis.from_euler(Vector3(1.0 + 0.4 * sin(piece * 2.0), piece * 1.05, 0.5)), Props.VINYL[piece % 4])
	Props.heads(kit, 0).add(hopper + Vector3(0.05, 1.72, 0.05), Vector3.ONE * 0.3, Basis.from_euler(Vector3(-0.35, 0.3, 0.2)), Props.VINYL[0])
	var name_board: Label3D = world._local_label("玩具城站", platform + Vector3(0, 0.62, -0.92), 20, Props.HAZARD)
	name_board.pixel_size = 0.0131
	kit.detail.box(platform + Vector3(0, 0.62, -1.0), Vector3(1.3, 0.3, 0.04), Props.INK)
	for post: float in [-0.5, 0.5]: kit.detail.box(platform + Vector3(post, 0.42, -1.02), Vector3(0.05, 0.3, 0.05), Props.STEEL)
	# Left terminus: the bin the wagons tip into.
	Props.reject_heap(kit, Vector3(5.45, YARD_TOP, -3.6), 0.55, 9, 2.0)
	# Signal gantry over the two branches, carrying the status board.
	var board: Vector3 = world.STATION_STATUS_AT
	for leg: float in [-2.25, 2.25]:
		cold.slab("panel", Vector3(board.x + leg, YARD_TOP + 1.0, board.z), Vector3(0.18, 2.0, 0.18), Props.IRON.lightened(0.35))
		cold.slab("concrete", Vector3(board.x + leg, YARD_TOP + 0.09, board.z), Vector3(0.4, 0.18, 0.4), Props.CONCRETE.darkened(0.2))
		for stripe in 3: kit.detail.box(Vector3(board.x + leg, YARD_TOP + 0.5 + 0.3 * stripe, board.z), Vector3(0.194, 0.14, 0.194), Props.HAZARD if stripe != 1 else Props.INK)
	cold.slab("panel", Vector3(board.x, YARD_TOP + 1.96, board.z), Vector3(4.7, 0.16, 0.2), Props.IRON.lightened(0.35))
	kit.detail.box(board, Vector3(world.STATION_STATUS_WIDTH, 0.43, 0.12), Props.INK)
	cold.neon([board + Vector3(-1.28, -0.27, 0.12), board + Vector3(1.28, -0.27, 0.12)] as Array[Vector3], Props.EYE, 0.018, 0.9)
	for hanger: float in [-1.1, 1.1]: kit.detail.box(board + Vector3(hanger, 0.3, 0), Vector3(0.04, 0.18, 0.04), Props.STEEL)
	station_label = world._local_label("", board + Vector3(0, 0.014, 0.245), 28, Color("#ffd36a"))
	station_label.pixel_size = 0.0131
	var paint: Material = world._vertex_color_material("scenery-detail")
	for branch in 2:
		var mast := Vector3(board.x + (-1.23 if branch == 0 else 1.47), YARD_TOP + 2.03, board.z)
		kit.detail.tube(mast + Vector3(0, 0.3, 0), 0.035, 0.035, 0.6, Props.INK, 6)
		kit.detail.box(mast + Vector3(0, 0.62, 0), Vector3(0.1, 0.06, 0.1), Props.STEEL)
		var arm_sculpt := Kit.Sculpt.new()
		arm_sculpt.box(Vector3(0.24, 0, 0), Vector3(0.5, 0.11, 0.03), Props.HAZARD)
		arm_sculpt.box(Vector3(0.4, 0, 0.002), Vector3(0.08, 0.11, 0.03), Props.INK)
		arm_sculpt.tube(Vector3(-0.07, 0, 0), 0.07, 0.07, 0.035, Props.IRON, 8, Props.FACING)
		var arm: MeshInstance3D = world._mesh(arm_sculpt.mesh(), mast + Vector3(0, 0.5, 0.06), paint)
		arm.name = "ToySignalArm%d" % branch
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		signals.append(arm)
	_build_melting_arch()
	# Buffer stops: both termini and the end of the tail siding.
	for stop: Array in [[5.53, -5.34, 0.55], [10.83, -5.73, -0.455], [8.1, 1.8, 0.0]]:
		var turn := Basis(Vector3.UP, float(stop[2]))
		var foot := Vector3(float(stop[0]), YARD_TOP, float(stop[1]))
		for post: float in [-0.3, 0.3]: kit.detail.box(foot + turn * Vector3(post, 0.22, 0), Vector3(0.09, 0.44, 0.09), Props.IRON, turn)
		for stripe in 5: kit.detail.box(foot + turn * Vector3(-0.32 + 0.16 * stripe, 0.38, 0.05), Vector3(0.16, 0.16, 0.05), Props.HAZARD if stripe % 2 == 0 else Props.INK, turn)
	# Consoles in front of the yard; the points lever is the part that moves.
	Props.console(cold, Vector3(world.SWITCH.x, _ground_y, 1.5), Props.HAZARD.darkened(0.2))
	Props.console(cold, Vector3(world.TRAIN.x, _ground_y, 1.5), Props.STEEL)
	var lever_sculpt := Kit.Sculpt.new()
	lever_sculpt.box(Vector3(0, 0.25, 0), Vector3(0.07, 0.5, 0.06), Props.STEEL.lightened(0.2))
	lever_sculpt.tube(Vector3(0, 0.54, 0), 0.08, 0.08, 0.16, Props.HAZARD, 8)
	lever = world._mesh(lever_sculpt.mesh(), Vector3(world.SWITCH.x, _ground_y + 0.84, 1.5), paint)
	lever.name = "ToyPointsLever"
	_add_key(Transform3D(Basis.IDENTITY, Vector3(world.TRAIN.x + 0.24, _ground_y + 0.5, 1.78)), 0.55)
	for button: float in [-0.2, 0.2]: kit.detail.tube(Vector3(world.TRAIN.x + button, _ground_y + 0.88, 1.5), 0.09, 0.09, 0.06, Props.HAZARD if button < 0.0 else Props.EMBER, 8)


## Brick arch over the right branch: the wagons go in cold and come out empty.
func _build_melting_arch() -> void:
	var at := Vector3(10.02, YARD_TOP, -4.09)
	var yaw := -0.455
	var turn := Basis(Vector3.UP, yaw)
	for side: float in [-1.0, 1.0]:
		cold.slab("brick", at + turn * Vector3(side * 0.72, 0.6, 0), Vector3(0.42, 1.2, 1.4), Color("#b07f63"), yaw)
		cold.lit_panel(at + turn * Vector3(side * 0.505, 0.5, 0), Vector3(0.02, 0.7, 1.2), Color("#ff5a14"), turn, 0.45)
		kit.detail.box(at + turn * Vector3(side * 0.72, 1.0, 0.71), Vector3(0.44, 0.1, 0.05), Props.IRON, turn)
	cold.slab("brick", at + turn * Vector3(0, 1.36, 0), Vector3(1.9, 0.36, 1.45), Color("#a87860"), yaw)
	cold.lit_panel(at + turn * Vector3(0, 1.17, 0), Vector3(0.98, 0.02, 1.2), Color("#ff7a28"), turn, 0.5)
	cold.slab("panel", at + turn * Vector3(0, 1.64, 0), Vector3(2.0, 0.2, 1.55), Props.IRON.lightened(0.2), yaw)
	cold.drum("panel", at + turn * Vector3(0.3, 2.35, -0.25), 0.5, 1.3, Props.IRON.lightened(0.3))
	for stripe in 7: kit.detail.box(at + turn * Vector3(-0.78 + 0.26 * stripe, 1.36, 0.735), Vector3(0.13, 0.3, 0.012), Props.HAZARD if stripe % 2 == 0 else Props.INK, turn * Basis(Vector3.BACK, 0.45))


## The first mascot's parade head, dropped here when the stand came down.
func _build_colossus() -> void:
	var turn := Basis(Vector3.UP, -0.1) * Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, 0.13)
	great_eye = Props.colossus(cold, COLOSSUS_AT, COLOSSUS_SIZE, turn)
	eye_glass = ShaderMaterial.new()
	eye_glass.shader = EYE_GLASS
	world.material_cache["toy:great-eye"] = eye_glass
	world.component_motion.register_shader(eye_glass)
	kit.contact(Vector3(COLOSSUS_AT.x, DIRT_Y, COLOSSUS_AT.z + 0.4), 7.4, 6.6)
	# Rubble pushed up round the cheeks, props that stopped it rolling.
	for index in 26:
		var angle := TAU * index / 26.0
		var spot := Vector3(COLOSSUS_AT.x + cos(angle) * 2.95, DIRT_Y, COLOSSUS_AT.z + sin(angle) * 2.9)
		if spot.z > -6.7: spot.z = -6.7 - 0.2 * _scatter(index)
		var size := 0.35 + 0.5 * _scatter(index * 2.1)
		cold.slab(["concrete", "plates", "asphalt"][index % 3], spot + Vector3(0, size * 0.2, 0), Vector3(size * 1.5, size * 0.8, size), Props.ASH.darkened(0.3 * _scatter(index * 1.3)), angle * 1.7)
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(COLOSSUS_AT.x + side * 3.5, DIRT_Y, COLOSSUS_AT.z + 1.0)
		kit.detail.box(foot + Vector3(-side * 0.75, 1.0, -0.1), Vector3(0.16, 2.6, 0.16), Props.HAZARD.darkened(0.25), Basis(Vector3.BACK, side * 0.62))
	cold.cable(Vector3(COLOSSUS_AT.x - 2.2, 3.1, COLOSSUS_AT.z + 0.6), Vector3(TOWER_AT.x + 1.2, 5.7, TOWER_AT.z), 0.7, 0.03, Props.INK)
	cold.tape(Vector3(5.0, DIRT_Y, -6.75), Vector3(7.2, DIRT_Y, -6.65), 0.7)
	cold.sign_board(Vector3(11.0, 0.85, -6.75), "開幕首日 勿碰", Vector2(1.6, 0.36), Props.CONCRETE.darkened(0.1), Props.INK, -0.12)
	kit.detail.box(Vector3(11.0, 0.45, -6.82), Vector3(0.07, 0.8, 0.07), Props.STEEL)
	# Junction box the head is wired to, within reach of the yard.
	var box := Vector3(4.72, DIRT_Y, -8.6)
	kit.detail.box(box + Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12), Props.STEEL)
	cold.slab("panel", box + Vector3(-0.02, 1.15, 0), Vector3(0.3, 0.6, 0.5), Props.HAZARD.darkened(0.1))
	cold.lit_panel(box + Vector3(-0.18, 1.3, 0.1), Vector3(0.02, 0.09, 0.09), Props.EMBER, Basis.IDENTITY, 0.7)
	cold.cable(box + Vector3(0.1, 0.9, 0), Vector3(COLOSSUS_AT.x - 2.5, 1.4, COLOSSUS_AT.z + 0.5), 0.5, 0.05, Props.INK)


# --- The open floor -------------------------------------------------------------------------

## The pit over the drive gears, the plates that ring, the test crate, the rotor's
## guard ring and the lamps.
func _build_plaza() -> void:
	# Pit: coals under the gears, so their teeth read as silhouettes.
	kit.detail.box(GLASS_AT + Vector3(0, 0.004, 0), Vector3(2.6, 0.008, 2.6), Props.INK.darkened(0.5))
	for cell in 9: cold.lit_panel(GLASS_AT + Vector3((cell % 3 - 1) * 0.82, 0.012, (floorf(cell / 3.0) - 1.0) * 0.82), Vector3(0.74, 0.008, 0.74), [Color("#c23a0c"), Color("#ff6a1c"), Color("#8f2a0a")][cell % 3], Basis.IDENTITY, 0.35 + 0.06 * cell)
	for side: float in [-1.0, 1.0]:
		cold.slab("panel", GLASS_AT + Vector3(side * 1.36, 0.06, 0), Vector3(0.18, 0.12, 2.9), Props.IRON.lightened(0.3))
		cold.slab("panel", GLASS_AT + Vector3(0, 0.06, side * 1.36), Vector3(2.9, 0.12, 0.18), Props.IRON.lightened(0.3))
		Props.hazard_bar(kit.detail, GLASS_AT + Vector3(side * 1.62, 0, 0), 3.2, false, 0.2)
		Props.hazard_bar(kit.detail, GLASS_AT + Vector3(0, 0, side * 1.62), 3.4, true, 0.2)
	for bar in 3: kit.detail.box(GLASS_AT + Vector3(-0.65 + 0.65 * bar, 0.112, 0), Vector3(0.05, 0.03, 2.6), Props.IRON)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.5, 0.42, 0.12)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.35
	glass.metallic_specular = 0.2
	world.material_cache["toy:glass"] = glass
	var pane_mesh := PlaneMesh.new()
	pane_mesh.size = Vector2(2.56, 2.56)
	var pane: MeshInstance3D = world._mesh(pane_mesh, GLASS_AT + Vector3(0, 0.128, 0), glass)
	pane.name = "ToyGlassFloor"
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Test crate: toy_life owns the lid, spring and head.
	cold.slab("planks", JACK_AT + Vector3(0, JACK_SIZE * 0.5, 0), Vector3.ONE * JACK_SIZE, Color("#a68f6c"))
	for side: float in [-1.0, 1.0]:
		for edge: float in [-1.0, 1.0]: kit.detail.box(JACK_AT + Vector3(side * JACK_SIZE * 0.5, JACK_SIZE * 0.5, edge * JACK_SIZE * 0.5), Vector3(0.08, JACK_SIZE + 0.02, 0.08), Props.IRON)
	cold.sign_board(JACK_AT + Vector3(0, 0.5, JACK_SIZE * 0.5 + 0.03), "試作 03", Vector2(0.62, 0.28), Color("#a68f6c"), Props.INK)
	kit.contact(JACK_AT, 1.3, 1.2)
	kit.blocker(JACK_AT + Vector3(0, 0.65, 0), Vector3(JACK_SIZE, 1.3, JACK_SIZE), 0.0, "spring")
	# The balancing rotor keeps to its worn ring.
	kit.detail.tube(TOP_AT + Vector3(0, 0.006, 0), 0.86, 0.86, 0.012, Props.INK, 24)
	kit.detail.tube(TOP_AT + Vector3(0, 0.01, 0), 0.72, 0.72, 0.012, Props.STEEL.darkened(0.2), 24)
	for mark in 12: kit.detail.box(TOP_AT + Basis(Vector3.UP, TAU * mark / 12.0) * Vector3(0.79, 0.014, 0), Vector3(0.12, 0.008, 0.2), Props.HAZARD if mark % 2 == 0 else Props.INK, Basis(Vector3.UP, TAU * mark / 12.0))
	kit.blocker(TOP_AT + Vector3(0, 0.65, 0), Vector3(0.9, 1.3, 0.9), 0.0, "spring")
	# The bay kept for a new stand is taped off and numbered.
	for index in STAND_BAYS.size():
		var bay := STAND_BAYS[index]
		cold.stencil("空位 13", Vector3(bay.get_center().x, _ground_y, bay.get_center().y), 0.5, Props.HAZARD)
		cold.tape(Vector3(bay.end.x - 0.1, DIRT_Y, bay.position.y + 0.1), Vector3(bay.end.x - 0.1, DIRT_Y, bay.end.y - 0.1), 0.6)
	# Pallet of finished heads beside the walk.
	var pallet := Vector3(-5.05, _ground_y, 7.55)
	for plank in 4: kit.detail.box(pallet + Vector3(-0.36 + 0.24 * plank, 0.1, 0), Vector3(0.18, 0.05, 0.9), Color("#8a7455"))
	kit.detail.box(pallet + Vector3(0, 0.04, 0), Vector3(0.9, 0.08, 0.12), Color("#6f5c43"))
	for head in 5: Props.heads(kit, 0).add(pallet + Vector3(-0.24 + 0.48 * (head % 2), 0.36 + 0.42 * floorf(head / 4.0), -0.24 + 0.46 * floorf((head % 4) / 2.0)), Vector3.ONE * 0.22, Basis(Vector3.UP, 0.3 * sin(head * 2.0)), Props.VINYL[0])


## Works gate over the haul road, with the town's old name still on it.
func _build_gate() -> void:
	var at := GATE_AT
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector3(side * 3.2, 0, 0)
		cold.slab("concrete", foot + Vector3(0, 1.9, 0), Vector3(1.1, 3.8, 1.2), Props.CONCRETE.darkened(0.12))
		cold.slab("concrete", foot + Vector3(0, 0.2, 0), Vector3(1.5, 0.4, 1.6), Props.CONCRETE.darkened(0.3))
		for stripe in 6: kit.detail.box(foot + Vector3(0, 0.6 + 0.3 * stripe, 0.606), Vector3(1.08, 0.16, 0.012), Props.HAZARD if stripe % 2 == 0 else Props.INK, Basis(Vector3.BACK, 0.12))
		kit.contact(foot, 2.0, 2.0)
		cold.fence(foot + Vector3(side * 0.7, 0, 0), foot + Vector3(side * 6.6, 0, 0.4), 1.7, Props.STEEL, false)
	cold.slab("panel", at + Vector3(0, 3.95, 0), Vector3(8.0, 0.4, 0.9), Props.IRON.lightened(0.3))
	cold.slab("panel", at + Vector3(0, 3.1, 0.5), Vector3(4.6, 0.9, 0.12), Props.INK.lightened(0.05))
	# The town's name stays readable from the road, well past the local sign range.
	cold.sign_board(at + Vector3(0, 3.1, 0.62), "發條玩具城", Vector2(4.3, 0.8), Props.INK, Props.HAZARD)
	cold.neon_frame(at + Vector3(0, 3.1, 0.7), Vector2(4.5, 0.98), Props.EYE, 0.0, 0.6)
	for hanger: float in [-2.5, 2.5]:
		kit.detail.tube(at + Vector3(hanger, 3.35, -0.1), 0.02, 0.02, 0.9, Props.STEEL, 5)
		Props.heads(kit, 0 if hanger < 0.0 else 2).add(at + Vector3(hanger, 2.6, -0.1), Vector3.ONE * 0.34, Basis(Vector3.RIGHT, 0.25), Props.VINYL[0])


## Everything past the yard: containers, sheds, bales, heaps, the crane, the paint
## carousel and the two welding cells.
func _build_scrapyard() -> void:
	for row: Array in CONTAINERS:
		if world.in_dress_reach(Vector2(row[0], row[1])): cold.container(Vector3(row[0], DIRT_Y, row[1]), row[2], row[3], row[4], false)
	for row: Array in SHEDS:
		var foot := Vector3(row[0], DIRT_Y, row[1])
		if not world.in_dress_reach(Vector2(row[0], row[1])): continue
		var turn := Basis(Vector3.UP, row[6])
		cold.slab("corrugated", foot + Vector3(0, float(row[4]) * 0.5, 0), Vector3(row[2], row[4], row[3]), row[5], row[6])
		cold.slab("concrete", foot + Vector3(0, 0.3, 0), Vector3(float(row[2]) + 0.16, 0.6, float(row[3]) + 0.16), Props.CONCRETE.darkened(0.3), row[6])
		cold.slab("plates", foot + Vector3(0, float(row[4]) + 0.1, 0), Vector3(float(row[2]) + 0.5, 0.2, float(row[3]) + 0.5), Props.IRON.lightened(0.15), row[6])
		kit.detail.box(foot + turn * Vector3(0, float(row[4]) * 0.4, float(row[3]) * 0.5 + 0.02), Vector3(float(row[2]) * 0.4, float(row[4]) * 0.62, 0.05), Props.INK, turn)
		kit.glow.box(foot + turn * Vector3(float(row[2]) * 0.34, float(row[4]) * 0.7, float(row[3]) * 0.5 + 0.03), Vector3(0.6, 0.4, 0.04), Color("#e8c98a"), turn)
	for index in BALES.size():
		var row: Array = BALES[index]
		Props.bale(cold, Vector3(row[0], DIRT_Y + float(row[4]), row[1]), row[2], row[3], index)
	for index in REJECTS.size():
		var row: Array = REJECTS[index]
		Props.reject_heap(kit, Vector3(row[0], DIRT_Y, row[1]), row[2], row[3], index * 1.7)
	# Heaps on the slag, half swallowed by it.
	for index in 46:
		var heap: Array = HEAPS[index % HEAPS.size()]
		var spot := Vector2(float(heap[0]) + float(heap[2]) * (0.08 + 0.84 * _scatter(index * 1.9)), float(heap[1]) + float(heap[3]) * (0.4 + 0.55 * _scatter(index * 3.3)))
		if not world.in_dress_reach(spot): continue
		var at := Vector3(spot.x, float(heap[4]), spot.y)
		var roll := Basis.from_euler(Vector3(_scatter(index) * 2.0, index, _scatter(index * 2.7)))
		if index % 4 == 1: Props.heads(kit, index).add(at + Vector3(0, 0.15, 0), Vector3.ONE * (0.4 + 0.3 * _scatter(index * 4.1)), Basis.from_euler(Vector3(-0.4, sin(index * 1.0), 0.3)), Props.VINYL[index % 4].darkened(0.15))
		elif index % 4 == 3: cold.slab("plates", at + Vector3(0, 0.1, 0), Vector3(1.3, 0.12, 0.9), Props.RUST.lightened(0.3), index)
		else: Props.limbs(kit, index).add(at + Vector3(0, 0.08, 0), Vector3.ONE * 1.3, roll, Props.VINYL[index % 4].darkened(0.15))
	_build_ridge()
	_build_crane()
	_build_paint_shop()
	for index in WELDERS.size():
		var row: Array = WELDERS[index]
		var foot: Vector3 = row[0]
		var turn := Basis(Vector3.UP, row[1])
		weld_shoulders.append(Transform3D(turn, Props.weld_base(cold, foot)))
		kit.detail.box(foot + Vector3(0, 0.02, 0) + turn * Vector3(0, 0, 0.9), Vector3(2.0, 0.03, 2.4), Props.IRON, turn)
	# The east arm has a body on a jig; the west one works on whatever hangs past.
	var jig := (WELDERS[1][0] as Vector3) + Vector3(0, 0, 1.35)
	kit.detail.box(jig + Vector3(0, 0.25, 0), Vector3(0.7, 0.5, 0.5), Props.IRON)
	kit.detail.tube(jig + Vector3(0, 0.62, 0), 0.06, 0.06, 0.4, Props.STEEL, 8)
	kit.detail.ball(jig + Vector3(0, 0.74, 0.1), 0.36, Props.VINYL[2], Color.TRANSPARENT, 12, 7, 0.95)
	kit.detail.tube(jig + Vector3(0, 1.08, 0.1), 0.16, 0.14, 0.08, Props.IRON, 10)
	for side: float in [-1.0, 1.0]: Props.limbs(kit, 0).add(jig + Vector3(side * 0.44, 0.7, 0.1), Vector3.ONE * 0.9, Basis(Vector3.BACK, side * 0.2), Props.VINYL[2])
	cold.pipe([Vector3(24.0, 0.5, -8.0), Vector3(13.0, 0.5, -8.0)] as Array[Vector3], 0.2, Props.RUST)


## What the works tips beside the hall and on the ridge behind it: a pair of vinyl silos fed by a
## pipe from the wall, a container that slid, rejects and pressed cubes (ART-153).
## Only materials the district already draws, so none of it adds a batch.
func _build_ridge() -> void:
	for row: Array in RIDGE_SILOS:
		var foot := Vector3(row[0], dirt_height(Vector2(row[0], row[1])), row[1])
		var wide := float(row[2])
		var tall := float(row[3])
		kit.detail.tube(foot + Vector3(0, 0.12, 0), wide * 0.5 + 0.25, wide * 0.5 + 0.25, 0.5, Props.CONCRETE.darkened(0.3), 20)
		cold.drum("plates", foot + Vector3(0, 0.3 + tall * 0.5, 0), wide, tall, row[4])
		cold.taper("panel", foot + Vector3(0, 0.3 + tall, 0), wide + 0.16, 0.75, Props.IRON.lightened(0.22), false, 0.3)
		for band: float in [0.18, 0.62, 0.97]:
			kit.detail.tube(foot + Vector3(0, 0.3 + tall * band, 0), wide * 0.5 + 0.05, wide * 0.5 + 0.05, 0.12, Props.RUST, 20)
		cold.ladder(foot + Vector3(wide * 0.18, 0.3, wide * 0.5 + 0.08), tall, 0.0, Props.STEEL)
		kit.contact(foot, wide * 1.5, wide * 1.5)
	var first: Array = RIDGE_SILOS[0]
	var inlet := dirt_height(Vector2(first[0], first[1])) + 0.3 + float(first[3]) * 0.86
	cold.pipe([Vector3(HALL_EAST, inlet, first[1]), Vector3(float(first[0]) - float(first[2]) * 0.5, inlet, first[1])] as Array[Vector3], 0.17, Props.RUST)
	for row: Array in RIDGE_CONTAINERS:
		cold.tumbled_container(Transform3D(Basis.from_euler(Vector3(row[5], row[2], row[6])), Vector3(row[0], dirt_height(Vector2(row[0], row[1])) + float(row[7]), row[1])), row[3], row[4], true)
	for index in RIDGE_REJECTS.size():
		var row: Array = RIDGE_REJECTS[index]
		Props.reject_heap(kit, Vector3(row[0], dirt_height(Vector2(row[0], row[1])), row[1]), row[2], row[3], 5.0 + index * 1.7)
	for index in RIDGE_BALES.size():
		var row: Array = RIDGE_BALES[index]
		Props.bale(cold, Vector3(row[0], dirt_height(Vector2(row[0], row[1])) + float(row[4]), row[1]), row[2], row[3], index + 3)


func _build_crane() -> void:
	var beam := Props.HAZARD.darkened(0.18)
	for x: float in [CRANE_WEST, CRANE_EAST]:
		for side: float in [-1.0, 1.0]:
			var leg := Vector3(x, CRANE_TOP * 0.5, CRANE_Z + side * 0.75)
			kit.surface(cold.material("panel")).add(leg, Vector3(0.24, CRANE_TOP + 0.2, 0.24), Basis(Vector3.RIGHT, -side * 0.2), beam)
			cold.slab("panel", Vector3(x, 0.3, CRANE_Z + side * 1.35), Vector3(0.5, 0.44, 0.9), Props.IRON.lightened(0.2))
		cold.slab("panel", Vector3(x, 2.3, CRANE_Z), Vector3(0.16, 0.16, 1.9), beam)
	for side: float in [-0.3, 0.3]: cold.slab("panel", Vector3((CRANE_WEST + CRANE_EAST) * 0.5, CRANE_TOP, CRANE_Z + side), Vector3(CRANE_EAST - CRANE_WEST + 1.2, 0.42, 0.16), beam)
	for brace in 12:
		kit.detail.box(Vector3(CRANE_WEST + 0.4 + brace * 0.82, CRANE_TOP, CRANE_Z), Vector3(0.07, 0.07, 0.72), Props.STEEL, Basis(Vector3.UP, 0.5 if brace % 2 == 0 else -0.5))
	for hook: Array in CRANE_HOOKS: cold.slab("panel", Vector3(hook[0], CRANE_TOP + 0.28, CRANE_Z), Vector3(0.9, 0.4, 0.9), Props.IRON.lightened(0.25))
	for rail: float in [-1.35, 1.35]: kit.detail.box(Vector3((CRANE_WEST + CRANE_EAST) * 0.5, DIRT_Y + 0.05, CRANE_Z + rail), Vector3(CRANE_EAST - CRANE_WEST + 2.0, 0.08, 0.1), Props.RUST)


## Turntable where the skins dry; toy_life turns the arms.
func _build_paint_shop() -> void:
	var drum := CAROUSEL_AT
	cold.drum("plates", drum + Vector3(0, 0.16, 0), 4.4, 0.32, Props.ASH)
	kit.detail.tube(drum + Vector3(0, 0.3, 0), 2.22, 2.22, 0.06, Props.HAZARD.darkened(0.2), 26)
	kit.detail.tube(drum + Vector3(0, 0.33, 0), 2.08, 2.08, 0.02, Props.IRON, 26)
	for drop in 14:
		var out := Basis(Vector3.UP, drop * 2.4) * Vector3(1.75 + 0.3 * sin(drop * 3.0), 0.345, 0)
		kit.detail.tube(drum + out, 0.08 + 0.05 * (drop % 3), 0.08, 0.006, Props.VINYL[drop % 4], 7)
	for can in 4:
		var at := drum + Vector3(-1.7 + can * 0.46, 0, 2.75 + 0.12 * (can % 2))
		cold.barrel(at, [Props.RUST, Props.STEEL, Props.HAZARD.darkened(0.3), Props.STEEL][can])
	kit.contact(drum, 5.4, 5.4)


## Eight budgeted lamps: work lights over the walks, and the fire itself.
func _build_lights() -> void:
	var cool := Color("#dfe6e2")
	# Both sides of the haul road, clear of the stalls: a lamp nearer the yard
	# would stand across a stall's name.
	cold.work_lamp(Vector3(-3.1, DIRT_Y, 12.6), 3.0, cool, PI * 0.5, 10.0)
	cold.work_lamp(Vector3(3.2, DIRT_Y, 13.4), 3.0, cool, -PI * 0.5, 10.0)
	cold.work_lamp(Vector3(-4.2, _ground_y, -0.6), 3.0, cool, PI * 0.25, 7.5)
	cold.work_lamp(Vector3(4.55, _ground_y, -3.9), 3.0, cool, -PI * 0.5, 7.0)
	cold.work_lamp(Vector3(-9.1, _ground_y, 4.55), 2.9, cool, PI * 0.5, 7.0)
	# The furnace, the arch and the great eye throw their own light.
	kit.lamp_light(FURNACE_AT + Vector3(0, 2.3, 1.9), 8.5, Color("#ff7a30"), 1.5)
	kit.lamp_light(Vector3(9.6, 1.3, -3.0), 5.5, Color("#ff7a30"), 1.0)
	kit.lamp_light(great_eye.origin + Vector3(-0.4, 0.6, 2.2), 7.5, Color("#ffc850"), 1.1)
