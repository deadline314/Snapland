extends RefCounted
## Everything in the mirror circus that never moves on its own. The company bought
## the burnt circus and trains its recognition cameras here, so the big top is bare
## ribs, the audience is cardboard and every mirror has a room behind it. Built once
## through the scenery kit; it keeps the few materials the time of day changes and
## the nodes the welcome photo has to step around.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/circus_props.gd")
const Pictures := preload("res://game/world/picture_batch.gd")
const Figures := preload("res://game/world/dummy_figures.gd")
const CANVAS := preload("res://game/world/circus_canvas.gdshader")
const MIRROR := preload("res://game/world/circus_mirror.gdshader")
const BULBS := preload("res://game/world/marquee_bulbs.gdshader")
const SHEET := "res://assets/world/circus-sheet"
const MEADOW_Y := 0.14
const YARD_Y := 0.17
const RING := Vector3(0, 0.2, -8.8)
const RING_RADIUS := 3.0
## The big top lost its cloth: ribs stand round the back, open toward the camera.
const TOP_CENTER := Vector3(0, YARD_Y, -8.0)
const TOP_RADIUS := 10.6
const RIB_COUNT := 9
## Lamp masts at the corners of the ring; three of them carry the tracking spots.
const MASTS: Array[Vector3] = [Vector3(-4.7, 0.2, -11.7), Vector3(4.7, 0.2, -11.7), Vector3(-5.6, 0.2, -5.9), Vector3(5.6, 0.2, -5.9)]
const MAST_HEIGHT := 7.2
const TOP_LAMP := Vector3(0, 9.4, -9.6)
## Stalls: row z and seat height. They face the entrance and rise away from it.
const STALL_ROWS := [[-3.1, 0.98], [-1.32, 0.82], [0.46, 0.66], [2.24, 0.5]]
const STALL_X := 2.41
## Test panes along the west wall: z, shape, width, height, bend (r wide, g tall,
## b lens). Alpha 0 is the pane that answers late.
const WALL_MIRRORS := [
	[4.4, "arch", 1.25, 2.1, Color(0.2, 0.85, 0.5)], [2.3, "oval", 1.4, 1.9, Color(0.92, 0.22, 0.5)],
	[0.2, "gem", 1.3, 2.0, Color(0.5, 0.55, 0.95)], [-1.9, "arch", 1.4, 1.8, Color(0.85, 0.6, 0.2)],
	[-4.0, "oval", 1.15, 2.15, Color(0.3, 0.95, 0.8)],
]
const WALL_MIRROR_X := -12.95
## Free-standing panes that face the hall: x, shape, bend.
const HALL_MIRRORS := [[-8.24, "gem", Color(0.5, 0.5, 0.5)], [-5.76, "gem", Color(0.5, 0.5, 0.5, 0.0)]]
const HALL_MIRROR_Z := -2.85
## Pole lamps: ground, reach, strength. The first stands clear of the picture on
## the 守住燈圈 console behind it.
const WORK_LAMPS := [
	[Vector3(-4.2, 0.2, 5.4), 6.4, 1.0], [Vector3(4.75, 0.2, 5.4), 6.4, 1.0], [Vector3(-13.4, MEADOW_Y, 6.6), 6.6, 0.9],
	[Vector3(13.4, MEADOW_Y, 5.9), 6.6, 0.9], [Vector3(-3.4, MEADOW_Y, 14.6), 7.0, 0.95], [Vector3(-13.6, YARD_Y, -6.0), 6.4, 0.9],
	[Vector3(13.4, YARD_Y, -5.6), 6.4, 0.9],
]
## Where cardboard people stand outside the stalls: x, z, yaw.
const LOOSE_FIGURES := [[-9.9, 9.2, 0.5], [-10.7, 8.4, 0.9], [9.4, 8.1, -0.4], [14.6, 1.0, -1.0], [-14.8, -1.4, 0.8], [-15.2, 1.6, 1.1], [10.2, 10.9, 0.2]]
const SIREN := Vector3(-6.7, YARD_Y, 8.5)
const REGISTER := Vector3(6.1, YARD_Y, 9.6)
const SCAN_GATE := Vector3(0, YARD_Y, 15.2)
const SIGN_TOWER := Vector3(-4.95, YARD_Y, 10.7)
const WEST_BUNKER := Vector3(-14.2, YARD_Y, -9.4)
const EAST_STACK := Vector3(15.8, YARD_Y, -9.0)

var world: Node3D
var kit: Kit
var cold: ColdKit
var canvas := Props.Canvas.new()
var glass := Props.Glass.new()
var photo_clutter: Array[Node3D] = []
var mirror_material: ShaderMaterial
var chase_bulbs: ShaderMaterial
var shimmer_bulbs: ShaderMaterial
var lamp_plaque: Label3D
var gate_label: Label3D
## Cardboard and plastic people, one batch each; both turn after the walker.
var crowd: Figures
var monitors: Pictures
## Screens of the two consoles that step out of the welcome photo.
var foyer_glass: Pictures
var _bulb_spots := {true: [] as Array[Transform3D], false: [] as Array[Transform3D]}
var _bulb_tints := {true: [] as Array[Color], false: [] as Array[Color]}


func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	cold = ColdKit.new(kit)
	crowd = Figures.new(kit)
	monitors = Pictures.new(kit, SHEET, Pictures.MONITOR)
	foyer_glass = Pictures.new(kit, SHEET, Pictures.MONITOR)


func build() -> void:
	for step: Callable in [_build_ground, _build_floor_paint, _build_ribs, _build_ring, _build_stalls, _build_forecourt,
			_build_scan_gate, _build_mirror_hall, _build_gait_stage, _build_rift_gate, _build_consoles, _build_bunker,
			_build_east_yard, _build_west_yard, _build_south_yard, _build_woods, _build_materials]:
		step.call()
		await world.build_pause()


## Markers and mirrors follow the region's lamp level.
func apply_time_of_day(lamp_level: float, sky: Color) -> void:
	kit.set_glow(lamp_level * 2.2)
	cold.set_night(lamp_level, 0.34)
	for bulbs: ShaderMaterial in [chase_bulbs, shimmer_bulbs]:
		bulbs.set_shader_parameter("level", 0.7 + lamp_level * 1.2)
	mirror_material.set_shader_parameter("sky_high", sky.lerp(Color("#0d1216"), 0.8))
	mirror_material.set_shader_parameter("sky_low", sky.lerp(Color("#2a353c"), 0.72))
	mirror_material.set_shader_parameter("glow", lamp_level * 0.35)


# --- Ground ---------------------------------------------------------------------

func _build_ground() -> void:
	# On the island the camp stands on the island's own ground, tint and all.
	var meadow: ShaderMaterial = world.material_cache.get("welcome-lawn") if world.embedded_in != null else null
	if meadow == null:
		meadow = ShaderMaterial.new()
		meadow.shader = world.GRASS
		var plane := PlaneMesh.new()
		plane.size = Vector2(260, 260)
		var lawn: MeshInstance3D = world._mesh(plane, Vector3(0, MEADOW_Y, 0), meadow)
		lawn.name = "CircusMeadow"
		lawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.material_cache["circus:meadow"] = meadow
	# Ash and tar where the sand used to be, and the road that brings people in.
	var soot := cold.painted("asphalt", Color("#5b5a59"), 6.5)
	kit.mound(Rect2(-17.2, -20.6, 34.4, 31.6), YARD_Y, 0.04, 1.8, soot, 0.7).name = "CircusYard"
	var track: Rect2 = Rect2(-2.0, 9.6, 4.0, 32.0) if world.embedded_in == null else world._site.approach
	kit.mound(track, YARD_Y - 0.008, 0.03, 0.9, cold.painted("asphalt", Color("#6a6b6c"), 5.0), 2.9).name = "CircusTrack"
	# The welcome photo is taken from eye level; this face closes the gap its
	# lowest rows would otherwise see under the ground.
	var turf := QuadMesh.new()
	turf.size = Vector2(60, 8)
	var bank: MeshInstance3D = world._mesh(turf, Vector3(0, MEADOW_Y - 4.0, 13.4), soot)
	bank.name = "CircusPhotoTurf"
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for area: Dictionary in world.AREAS:
		var rect: Rect2 = area.rect
		var center := rect.get_center()
		var tile := cold.painted(str(area.surface), area.tint, float(area.metres))
		var floor_mesh: MeshInstance3D = world._box(Vector3(center.x, world.GROUND_Y - 0.15, center.y), Vector3(rect.size.x, 0.30, rect.size.y), area.tint, true)
		floor_mesh.name = "CircusFloor_" + String(area.id)
		world._set_registered_surface(floor_mesh, tile)


## Lanes, numbers and marks: the whole place is a measured floor.
func _build_floor_paint() -> void:
	var trim := kit.detail
	var white := Color("#8f9798")
	var y: float = world.GROUND_Y
	# Entry: three queue lanes that all end at the same line.
	for lane: float in [-3.55, -1.25, 1.25, 3.55]:
		Props.paint_line(trim, Vector3(lane, y, 9.3), Vector3(lane, y, 5.0), 0.07, white, 0.24)
	Props.paint_line(trim, Vector3(-3.7, y, 6.95), Vector3(3.7, y, 6.95), 0.2, Color("#8a3b33"), 0.12)
	for lane: float in [-2.4, 0.0, 2.4]:
		for stop in 2: Props.paint_bar(trim, Vector3(lane, y, 8.9 - stop * 1.35), Vector2(0.5, 0.09), white.darkened(0.15))
	# Mirror hall: a metre grid, and a cross where the subject stands.
	for step in 8:
		Props.paint_line(trim, Vector3(-12.0, y, -4.7 + step * 1.5), Vector3(-4.4, y, -4.7 + step * 1.5), 0.035, white.darkened(0.35), 0.3)
	for step in 5:
		Props.paint_line(trim, Vector3(-11.6 + step * 1.75, y, -5.0), Vector3(-11.6 + step * 1.75, y, 5.7), 0.035, white.darkened(0.35), 0.3)
	_target(world.MIRRORS, 0.62, 3)
	_target(world.REFLECTION_POINT, 0.45, 2)
	# Gait stage: a track with the feet already drawn on it.
	for edge: float in [0.35, 1.25]:
		Props.paint_line(trim, Vector3(4.7, y, edge), Vector3(12.0, y, edge), 0.06, white, 0.2)
	for foot in 11:
		var side := 1.0 if foot % 2 == 0 else -1.0
		var at := Vector3(5.1 + foot * 0.62, y, 0.8 + side * 0.17)
		Props.paint_bar(trim, at, Vector2(0.27, 0.11), white.lightened(0.1), side * 0.12)
		Props.paint_bar(trim, at - Vector3(0.19, 0, 0), Vector2(0.09, 0.1), white.lightened(0.1))
	# The ring floor: ranges in metres and bearings every 30 degrees.
	for radius: float in [4.0, 5.2]:
		Props.paint_circle(trim, RING, radius, 0.05, white.darkened(0.2), 0.3, 56)
	for bearing in 12:
		var out := Basis(Vector3.UP, TAU * bearing / 12.0) * Vector3(0, 0, 1)
		var from := RING + out * 3.75
		if from.z < -11.9 or from.z > -5.4: continue
		Props.paint_line(trim, from, RING + out * 4.3, 0.06, white, 0.0)
	# The worn runner from the entrance to the ring.
	var floor_y := y + 0.012
	var middle := PackedVector3Array([Vector3(0, floor_y, 9.4), Vector3(0, floor_y, -5.1)])
	for side: float in [-1.0, 1.0]:
		var edge := PackedVector3Array([Vector3(side * 0.8, floor_y, 9.4), Vector3(side * 0.8, floor_y, -5.1)])
		canvas.strip(middle, edge, Props.RED, 9.0, 0.0, -1.0)
	for tear in 7:
		Props.paint_bar(trim, Vector3(0.62 * sin(tear * 2.4), floor_y, 8.6 - tear * 2.0), Vector2(0.34 + 0.12 * (tear % 3), 0.2 + 0.1 * (tear % 2)), Color("#2b2a2a"), tear * 0.8)


## A stand-here mark: circle, cross and a number of ticks.
func _target(at: Vector3, radius: float, ticks: int) -> void:
	var white := Color("#c2cacb")
	Props.paint_circle(kit.detail, at, radius, 0.05, white, 0.05, 28)
	Props.paint_bar(kit.detail, at, Vector2(radius * 1.1, 0.05), white)
	Props.paint_bar(kit.detail, at, Vector2(0.05, radius * 1.1), white)
	for tick in ticks: Props.paint_bar(kit.detail, at + Vector3(radius + 0.16, 0, -0.1 + tick * 0.12), Vector2(0.14, 0.05), white)


# --- Big top --------------------------------------------------------------------

func _build_ribs() -> void:
	var trim := kit.detail
	var heads: Array[Vector3] = []
	var knees: Array[Vector3] = []
	for index in RIB_COUNT:
		var angle := lerpf(deg_to_rad(-4.0), deg_to_rad(184.0), float(index) / (RIB_COUNT - 1))
		var out := Vector3(cos(angle), 0, -sin(angle))
		var foot := TOP_CENTER + out * TOP_RADIUS
		var broken := index == 6
		var knee := foot + Vector3(0, 4.4, 0) - out * 0.3
		var head := TOP_CENTER + out * 5.4 + Vector3(0, 8.3, 0)
		if broken: head = knee.lerp(head, 0.35) + Vector3(0, -0.9, 0)
		cold.slab("concrete", foot + Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 1.1), Props.BONE.darkened(0.5), angle)
		Props.truss(trim, foot + Vector3(0, 0.6, 0), knee, 0.5, Props.IRON)
		Props.truss(trim, knee, head, 0.42, Props.IRON.darkened(0.12))
		knees.append(knee)
		heads.append(head)
		if not broken: _bulb(head + Vector3(0, 0.2, 0), Props.ALARM, false, 0.16)
	for index in RIB_COUNT - 1:
		Props.line(trim, knees[index], knees[index + 1], Props.IRON.darkened(0.2), 0.1)
		if index not in [5, 6]: Props.line(trim, heads[index], heads[index + 1], Props.IRON, 0.12)
		# Cloth survives between some of the ribs, and none of it whole.
		if index in [0, 1, 2, 4, 5, 7]:
			var from := knees[index] - Vector3(0, 0.1, 0)
			var to := knees[index + 1] - Vector3(0, 0.1, 0)
			var steps := 6
			var pinned := PackedVector3Array()
			var hem := PackedVector3Array()
			for step in steps + 1:
				var at := from.lerp(to, float(step) / steps)
				pinned.append(at)
				hem.append(Vector3(at.x, YARD_Y + 0.1 + 1.1 * ColdKit._chance(at), at.z))
			canvas.strip(pinned, hem, Props.RED, 0.86, 0.0, 0.05)
		if index in [3, 6]:
			cold.cable(knees[index], knees[index + 1], 0.9, 0.03)
	# A curtain of scorched strips hangs off the crown on the east side.
	for strip in 5:
		var at := heads[1].lerp(heads[2], 0.1 + strip * 0.2)
		var top := PackedVector3Array([at + Vector3(-0.3, 0, 0), at + Vector3(0.3, 0, 0)])
		canvas.strip(top, Props.lifted(top, -1.6 - 1.1 * ColdKit._chance(at)), Props.RED, 0.6, 0.0, 0.12)
	_build_masts(heads)


func _build_masts(heads: Array[Vector3]) -> void:
	var trim := kit.detail
	for index in MASTS.size():
		var foot := MASTS[index]
		Props.truss(trim, foot, foot + Vector3(0, MAST_HEIGHT, 0), 0.32, Props.IRON)
		trim.box(foot + Vector3(0, 0.14, 0), Vector3(0.72, 0.28, 0.72), Props.CHAR)
		for stripe in 3: trim.box(foot + Vector3(0, 0.6 + stripe * 0.42, 0.0), Vector3(0.37, 0.2, 0.37), Props.RED if stripe % 2 == 0 else Props.BONE.darkened(0.25))
		kit.blocker(foot + Vector3(0, 1.0, 0), Vector3(0.5, 2.0, 0.5), 0.0, "metal")
	for pair: Array in [[0, 2], [1, 3]]:
		cold.cable(MASTS[pair[0]] + Vector3(0, MAST_HEIGHT, 0), MASTS[pair[1]] + Vector3(0, MAST_HEIGHT, 0), 0.5, 0.035)
	cold.cable(MASTS[0] + Vector3(0, MAST_HEIGHT, 0), heads[RIB_COUNT - 1], 0.8)
	cold.cable(MASTS[1] + Vector3(0, MAST_HEIGHT, 0), heads[0], 0.8)
	# The single lamp over the ring, on an arm off the crown.
	Props.truss(trim, TOP_LAMP + Vector3(0, 0.7, -5.4), TOP_LAMP + Vector3(0, 0.7, 0.4), 0.5, Props.IRON)
	trim.tube(TOP_LAMP + Vector3(0, 0.2, 0), 1.25, 0.6, 0.6, Props.CHAR, 14)
	for lamp in 7:
		var out := Vector3.ZERO if lamp == 6 else Basis(Vector3.UP, TAU * lamp / 6.0) * Vector3(0.78, 0, 0)
		cold.led(TOP_LAMP + out + Vector3(0, -0.13, 0), Vector3(0.52, 0.05, 0.52), Props.COLD)
	cold.light_cone(TOP_LAMP, RING, RING_RADIUS + 0.35, Color("#cfe2f2"), 0.055)


func _build_ring() -> void:
	var trim := kit.detail
	var disc: MeshInstance3D = world._cylinder(RING + Vector3(0, 0.012, 0), RING_RADIUS, 0.024, Props.STEEL)
	disc.name = "CircusRing"
	disc.material_override = cold.painted("concrete", Color("#9aa3a6"), 5.0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in 28:
		var turn := Basis(Vector3.UP, TAU * float(index) / 28.0)
		var old := index % 2 == 0
		trim.box(RING + turn * Vector3(0, 0.11, RING_RADIUS + 0.15), Vector3(0.72, 0.22, 0.3), Props.RED.darkened(0.1) if old else Props.BONE.darkened(0.42), turn)
		trim.box(RING + turn * Vector3(0, 0.232, RING_RADIUS + 0.15), Vector3(0.74, 0.03, 0.16), Props.CHAR, turn)
		if index % 2 == 1: _bulb(RING + turn * Vector3(0, 0.27, RING_RADIUS + 0.15), Props.COLD, true, 0.13)
	_crash_mat(Transform3D(Basis(Vector3.UP, 0.38), RING + Vector3(-1.95, 0.03, 1.25)))


## The mat the cannon act lands on, mended many times and stuffed with old ticket
## stubs that leak out of the open seam.
func _crash_mat(frame: Transform3D) -> void:
	var trim := kit.detail
	for fold in 3:
		var x := -0.56 + fold * 0.56
		trim.box(frame * Vector3(x, 0.14, 0), Vector3(0.54, 0.28, 1.0), [Props.OLD_RED.lightened(0.08), Props.BONE.darkened(0.45), Props.OLD_RED][fold], frame.basis)
		trim.box(frame * Vector3(x, 0.285, 0), Vector3(0.44, 0.03, 0.88), [Props.OLD_RED.lightened(0.14), Props.BONE.darkened(0.38), Props.OLD_RED.lightened(0.06)][fold], frame.basis)
	trim.box(frame * Vector3(-0.42, 0.305, 0.16), Vector3(0.3, 0.012, 0.26), Props.IRON.lightened(0.1), frame.basis * Basis(Vector3.UP, 0.3))
	for stitch in 6: trim.box(frame * Vector3(0.28, 0.306, -0.38 + stitch * 0.15), Vector3(0.12, 0.012, 0.025), Props.BONE, frame.basis * Basis(Vector3.UP, 0.25))
	trim.box(frame * Vector3(0.58, 0.16, 0.505), Vector3(0.34, 0.1, 0.012), Props.SOOT, frame.basis)
	for stub in 13:
		var chance := ColdKit._chance(Vector3(stub, 4, 9))
		var near := 0.56 + 0.05 * stub
		trim.box(frame * Vector3(0.58 + (chance - 0.5) * 0.62, 0.012 + 0.004 * float(stub % 3), near), Vector3(0.12, 0.01, 0.07), Props.BONE if stub % 3 != 0 else Props.RED.lightened(0.15), frame.basis * Basis(Vector3.UP, chance * 5.0))
	Props.spool(trim, frame * Vector3(-1.15, 0, 0.35), 0.26, 0.5)
	kit.contact(frame.origin, 2.1, 1.4, frame.basis)
	kit.blocker(frame * Vector3(0, 0.4, 0), Vector3(1.7, 0.8, 1.0), 0.38, "plush")


## Numbered seats either side of the aisle, filled with cardboard.
func _build_stalls() -> void:
	var y: float = world.GROUND_Y
	for side: float in [-1.0, 1.0]:
		for index in STALL_ROWS.size():
			var row: Array = STALL_ROWS[index]
			var at := Vector3(side * STALL_X, y, float(row[0]))
			Props.bench(cold, at, 2.2, float(row[1]), index * 4)
			kit.blocker(at + Vector3(0, 0.75, 0), Vector3(2.2, 1.5, 0.66), 0.0, "bench")
			for seat in 4:
				var spot := at + Vector3((seat + 0.5) * 0.55 - 1.1, float(row[1]) + 0.03, -0.04)
				var chance := ColdKit._chance(spot)
				if chance < 0.2: continue
				crowd.bust(spot, 0.86 + chance * 0.14, (chance - 0.5) * 0.3, seat * 7 + index * 3 + int(side + 1.0))
		cold.railing(Vector3(side * 3.68, y, 2.65), Vector3(side * 3.68, y, -3.55), 0.95, Props.IRON.lightened(0.08), 0.2)


# --- Entrance -------------------------------------------------------------------

func _build_forecourt() -> void:
	Props.siren_organ(cold, SIREN)
	kit.blocker(SIREN + Vector3(0, 0.9, 0), Vector3(2.8, 1.8, 1.3), 0.0, "bell")
	Props.register_booth(cold, REGISTER)
	kit.blocker(REGISTER + Vector3(0, 1.2, 0), Vector3(2.1, 2.4, 1.6), 0.0, "metal")
	cold.sign_board(REGISTER + Vector3(0, 2.78, 0.62), "受測登記", Vector2(1.9, 0.44), Props.CHAR, Props.COLD)
	cold.led(REGISTER + Vector3(0, 2.52, 0.7), Vector3(1.8, 0.05, 0.05), Props.COLD)
	# The name of the place, one character a plate, on a tower beside the road.
	var tower := Kit.Sculpt.new()
	Props.truss(tower, SIGN_TOWER, SIGN_TOWER + Vector3(0, 4.5, 0), 0.5, Props.IRON)
	tower.box(SIGN_TOWER + Vector3(0, 0.15, 0), Vector3(1.1, 0.3, 0.9), Props.CHAR)
	var plates: Array[Node3D] = []
	for index in 5:
		var at := SIGN_TOWER + Vector3(0, 4.05 - index * 0.68, 0.3)
		tower.box(at, Vector3(0.68, 0.62, 0.1), Props.SOOT, Basis(Vector3.BACK, [0.0, 0.0, 0.0, 0.09, 0.0][index]))
		var letter: Label3D = world._label("鏡之馬戲團"[index], at + Vector3(0, 0, 0.07), 40, Props.COLD if index < 2 else Color("#c98d84"))
		letter.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		letter.pixel_size = 0.0125
		letter.outline_size = 0
		letter.visibility_range_end = 0.0
		plates.append(letter)
	var drawn: MeshInstance3D = world._mesh(tower.mesh(), Vector3.ZERO, world._vertex_color_material("scenery-detail"))
	drawn.name = "CircusSignTower"
	photo_clutter.append(drawn)
	photo_clutter.append_array(plates)
	kit.blocker(SIGN_TOWER + Vector3(0, 1.2, 0), Vector3(0.9, 2.4, 0.9), 0.0, "metal")


## Everyone who comes in walks through the frame; circus_life runs its light.
func _build_scan_gate() -> void:
	var trim := kit.detail
	for side: float in [-1.0, 1.0]:
		var foot := SCAN_GATE + Vector3(side * 2.05, 0, 0)
		cold.slab("panel", foot + Vector3(0, 1.3, 0), Vector3(0.46, 2.6, 0.7), Color("#48545a"))
		trim.box(foot + Vector3(0, 0.1, 0), Vector3(0.72, 0.2, 0.96), Props.CHAR)
		trim.box(foot + Vector3(0, 2.66, 0), Vector3(0.56, 0.12, 0.8), Props.CHAR)
		for slot in 5: trim.box(foot + Vector3(0, 0.55 + slot * 0.42, 0.36), Vector3(0.26, 0.05, 0.02), Props.SOOT)
		cold.led(foot + Vector3(-side * 0.24, 1.3, 0.2), Vector3(0.03, 2.2, 0.05), Props.COLD, Basis.IDENTITY)
		kit.blocker(foot + Vector3(0, 1.3, 0), Vector3(0.6, 2.6, 0.8), 0.0, "metal")
		cold.barrier(SCAN_GATE + Vector3(side * 3.6, 0, 0.1), 2.0, 0.0, true)
	trim.box(SCAN_GATE + Vector3(0, 2.66, 0), Vector3(4.2, 0.22, 0.4), Props.CHAR)
	trim.box(SCAN_GATE + Vector3(0, 2.4, 0.05), Vector3(1.9, 0.42, 0.2), Props.SOOT)
	gate_label = world._label("出示照片", SCAN_GATE + Vector3(0, 2.4, 0.17), 40, Props.COLD)
	gate_label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	gate_label.pixel_size = 0.0072
	gate_label.outline_size = 0
	gate_label.visibility_range_end = 0.0


# --- Mirror hall ----------------------------------------------------------------

func _build_mirror_hall() -> void:
	var trim := kit.detail
	var y: float = world.GROUND_Y
	cold.slab("plates", Vector3(WALL_MIRROR_X - 0.1, y + 0.02, 0.2), Vector3(1.5, 0.36, 10.6), Props.IRON.lightened(0.1))
	var angled := Basis(Vector3.UP, PI * 0.25)
	for index in WALL_MIRRORS.size():
		var spec: Array = WALL_MIRRORS[index]
		var foot := Vector3(WALL_MIRROR_X, y + 0.2, float(spec[0]))
		trim.box(foot + Vector3(0, 0.12, 0), Vector3(float(spec[2]) + 0.4, 0.24, 0.4), Props.CHAR, angled)
		Props.mirror(trim, glass, Transform3D(angled, foot + Vector3(0, 0.26, 0)), spec[1], Vector2(float(spec[2]), float(spec[3])), spec[4])
		# A height chart and a lit number between neighbours.
		var post := Vector3(WALL_MIRROR_X - 0.2, y + 0.2, float(spec[0]) - 1.05)
		Props.height_chart(trim, Transform3D(angled, post), 2.5)
		cold.led(post + Vector3(0, 2.6, 0), Vector3(0.2, 0.05, 0.05), Props.COLD, angled)
	cold.pipe([Vector3(-13.75, y + 2.7, 5.4), Vector3(-13.75, y + 2.7, -5.2), Vector3(-13.75, y + 0.2, -5.2)] as Array[Vector3], 0.07, Props.IRON)
	for index in HALL_MIRRORS.size():
		var spec: Array = HALL_MIRRORS[index]
		var frame := Transform3D(Basis.IDENTITY, Vector3(float(spec[0]), y, HALL_MIRROR_Z))
		Props.mirror_stand(trim, frame, 1.5, 0.28)
		Props.mirror(trim, glass, frame * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0.06)), spec[1], Vector2(1.5, 1.72), spec[2])
		kit.blocker(frame.origin + Vector3(0, 1.0, 0), Vector3(1.7, 2.0, 0.6), 0.0, "glass")
	Props.height_chart(trim, Transform3D(Basis.IDENTITY, Vector3(-7.0, y, HALL_MIRROR_Z - 0.05)), 2.3)
	trim.box(Vector3(-7.0, y + 0.06, HALL_MIRROR_Z), Vector3(0.6, 0.12, 0.5), Props.CHAR)
	photo_clutter.append(cold.sign_board(Vector3(-7.0, y + 2.62, HALL_MIRROR_Z), "鏡廊", Vector2(0.86, 0.4), Props.CHAR, Props.COLD))
	# Cables run from every pane back to the bunker that watches them.
	for run in 3:
		var from := Vector3(-8.8 + run * 1.6, y, HALL_MIRROR_Z - 0.4)
		Props.line(trim, from + Vector3(0, 0.03, 0), Vector3(-11.6 + run * 0.12, y + 0.03, -5.3 - run * 0.1), Props.SOOT, 0.05)


# --- Gait stage -----------------------------------------------------------------

## The stage and lamp rail around the projection the world owns: a walk past the
## screen is enough for the cameras to know someone by their shadow.
func _build_gait_stage() -> void:
	var trim := kit.detail
	var origin := Vector3(world.SHADOW_STAGE.x, world.GROUND_Y, 0)
	cold.slab("grate", origin + Vector3(0, 0.108, -2.85), Vector3(5.6, 0.21, 2.64), Props.STEEL.darkened(0.2))
	cold.slab("panel", origin + Vector3(0, 1.62, -4.04), Vector3(5.1, 3.2, 0.24), Color("#39444a"))
	kit.blocker(origin + Vector3(0, 1.52, -3.98), Vector3(5.2, 3.0, 0.4))
	trim.frame = Transform3D(Basis.IDENTITY, origin)
	for index in 12:
		trim.box(Vector3(-2.55 + 0.464 * index, 0.11, -1.52), Vector3(0.24, 0.12, 0.03), ColdKit.HAZARD.darkened(0.3) if index % 2 == 0 else Props.SOOT)
	for side: float in [-1.0, 1.0]:
		trim.box(Vector3(side * 2.45, 1.7, -3.84), Vector3(0.22, 3.4, 0.26), Props.CHAR)
		trim.box(Vector3(side * 2.45, 0.24, -3.8), Vector3(0.44, 0.3, 0.46), Props.IRON)
		trim.box(Vector3(side * 2.27, 1.66, -3.7), Vector3(0.05, 2.84, 0.06), Props.STEEL)
		trim.box(Vector3(side * 2.42, 0.42, -1.4), Vector3(0.42, 0.2, 0.35), Props.CHAR)
		cold.led(origin + Vector3(side * 2.42, 0.55, -1.3), Vector3(0.28, 0.07, 0.16), Props.COLD)
	for edge: float in [0.2, 3.08]: trim.box(Vector3(0, edge, -3.7), Vector3(4.64, 0.07, 0.08), Props.STEEL)
	# Tick marks under the screen, a stride apart.
	for tick in 17: trim.box(Vector3(-2.2 + tick * 0.275, 0.33 if tick % 4 == 0 else 0.29, -3.66), Vector3(0.025, 0.2 if tick % 4 == 0 else 0.11, 0.02), Props.BONE)
	trim.box(Vector3(0, 0.32, -1.05), Vector3(2.96, 0.07, 0.07), Props.STEEL)
	for post in 5: trim.box(Vector3(-1.44 + 0.72 * post, 0.2, -1.05), Vector3(0.06, 0.3, 0.06), Props.IRON)
	trim.box(Vector3(0, 0.76, -0.9), Vector3(2.3, 0.36, 0.08), Props.SOOT)
	trim.box(Vector3(0, 3.42, -3.84), Vector3(5.2, 0.4, 0.3), Props.CHAR)
	trim.frame = Transform3D.IDENTITY
	photo_clutter.append(cold.sign_board(origin + Vector3(0, 3.42, -3.62), "步態辨識　3 號", Vector2(3.0, 0.4), Props.SOOT, Props.COLD))
	lamp_plaque = cold.sign_board(origin + Vector3(0, 0.76, -0.84), "左燈 · 影子向右", Vector2(2.2, 0.32), Props.SOOT, Props.COLD)
	photo_clutter.append(lamp_plaque)
	# Backstage is fenced off: the screen would hide anyone who walked behind it.
	var y: float = world.GROUND_Y
	cold.fence(Vector3(4.75, y, -7.7), Vector3(4.75, y, -3.95), 1.7, Props.IRON)
	cold.fence(Vector3(4.75, y, -7.7), Vector3(8.8, y, -7.7), 1.7, Props.IRON)
	Props.file_cabinet(trim, Vector3(10.72, y, -4.86), 0.0, 2)
	Props.file_cabinet(trim, Vector3(10.72, y, -4.2), 0.05)
	kit.blocker(Vector3(10.7, y + 1.0, -4.6), Vector3(0.5, 2.0, 1.3), 0.0, "metal")
	for stack in 3: cold.crate(Vector3(5.9 + stack * 1.1, y, -5.3 - 0.5 * (stack % 2)), 0.7 + 0.1 * (stack % 2), Color("#6c675c"), stack * 0.4)


## 鏡背舞台's gate: a giant arched mirror turned round so the walk sees its back.
## Its door stands open a hand's width and nothing behind it is lit.
func _build_rift_gate() -> void:
	var trim := kit.detail
	var size := Vector2(2.1, 3.1)
	var frame := Transform3D(Basis(Vector3.UP, 2.5), world.RIFT_GATE)
	Props.mirror_stand(trim, frame, size.x, 0.3)
	var lifted := frame * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0))
	Props.mirror(trim, null, lifted, "arch", size, Color(0.5, 0.5, 0.5), Props.OLD_RED)
	trim.frame = lifted
	for plank in 5:
		trim.box(Vector3(-0.8 + plank * 0.4, 1.45, -0.1), Vector3(0.36, 2.7, 0.03), Color("#4a3a30").lightened(0.06 * float(plank % 2)))
	for side: float in [-1.0, 1.0]:
		trim.box(Vector3(side * 0.42, 2.35, -0.13), Vector3(0.1, 1.2, 0.04), Props.IRON, Basis(Vector3.BACK, side * 0.6))
		trim.box(Vector3(side * 0.5, 0.88, -0.15), Vector3(0.1, 1.76, 0.06), Props.STEEL)
		for fold in 3:
			trim.box(Vector3(side * (0.42 - fold * 0.1), 0.85, -0.14), Vector3(0.1, 1.66, 0.04), Props.RED.darkened(0.16 * float(fold % 2)))
	trim.box(Vector3(0, 1.8, -0.15), Vector3(1.1, 0.12, 0.07), Props.STEEL)
	trim.box(Vector3(0, 0.03, -0.15), Vector3(1.0, 0.06, 0.1), Props.SOOT)
	trim.box(Vector3(0, 2.42, -0.15), Vector3(1.5, 0.36, 0.05), Props.SOOT)
	trim.frame = Transform3D.IDENTITY
	cold.led(lifted * Vector3(0, 0.85, -0.12), Vector3(0.12, 1.6, 0.02), Color("#ff5a48"), lifted.basis, 0.55)
	var outline := Props.mirror_outline("arch", size)
	for index in range(0, outline.size(), 2):
		var point := outline[index] * 1.08
		_bulb(lifted * Vector3(point.x, point.y + 0.04, -0.14), Props.ALARM, false, 0.1)
	# The board is on the mirror's back, so its lettering turns with it.
	var title: Label3D = world._label("鏡背舞台", lifted * Vector3(0, 2.42, -0.19), 40, Props.COLD)
	title.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	title.basis = lifted.basis * Basis(Vector3.UP, PI)
	title.pixel_size = 0.0068
	title.outline_size = 0
	title.visibility_range_end = 0.0
	photo_clutter.append(title)


# --- Consoles -------------------------------------------------------------------

func _build_consoles() -> void:
	photo_clutter.append(_console(world.PHOTO_BOOTH, "拼假臉", "game-049", Color("#8a5a46"), true))
	_console(world.REFLECTION_STAND, "抓假倒影", "game-050", Color("#6a5f7c"))
	for stand: Dictionary in world.PITCH_GAMES:
		var at: Vector3 = world.PITCHES[stand.pitch]
		var cabinet := _console(at, stand.title, stand.id, stand.body, at.z > 5.0)
		if at.z > 5.0: photo_clutter.append(cabinet)


## One training console, its lit glass and its name on a board above the hood.
func _console(at: Vector3, title: String, id: String, trim: Color, in_photo := false) -> MeshInstance3D:
	var sculpt := Kit.Sculpt.new()
	var frame := Transform3D(Basis.IDENTITY, at)
	# Trim colours keep a little hue so the cabinets still tell apart.
	Props.console(sculpt, frame, trim.lerp(Color("#6f7476"), 0.35))
	var width := maxf(1.24, 0.3 * title.length() + 0.24)
	sculpt.box(at + Vector3(0, 2.44, -0.2), Vector3(width, 0.4, 0.12), Props.SOOT)
	sculpt.box(at + Vector3(0, 2.66, -0.2), Vector3(width + 0.06, 0.05, 0.18), Props.IRON)
	sculpt.box(at + Vector3(0, 2.22, -0.2), Vector3(width + 0.06, 0.05, 0.18), trim.darkened(0.1))
	var body: MeshInstance3D = world._mesh(sculpt.mesh(), Vector3.ZERO, world._vertex_color_material("scenery-detail"))
	body.name = "CircusCabinet_" + title
	var glass_at := Props.console_glass(frame)
	var bank := foyer_glass if in_photo else monitors
	bank.pane(glass_at.origin, Vector2(0.82, 0.82), glass_at.basis, Color("#dbe8ee"), ColdKit._chance(at), id)
	var label: Label3D = world._label(title, at + Vector3(0, 2.44, -0.13), 40, Props.COLD)
	label.set_meta(&"stand_sign", true)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.pixel_size = 0.0068
	label.outline_size = 0
	label.visibility_range_end = 0.0
	photo_clutter.append(label)
	kit.blocker(at + Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 0.9), 0.0, "stall")
	kit.contact(at, 1.6, 1.25)
	return body


# --- The yards around the floors ------------------------------------------------

## The room behind the mirrors. From the hall you can see the people in it.
func _build_bunker() -> void:
	var at := WEST_BUNKER
	var trim := kit.detail
	cold.slab("concrete", at + Vector3(0, 0.55, 0), Vector3(6.2, 1.1, 3.6), Props.BONE.darkened(0.42), 0.0, true)
	cold.slab("concrete", at + Vector3(0, 3.1, 0), Vector3(6.2, 0.9, 3.6), Props.BONE.darkened(0.48))
	cold.slab("concrete", at + Vector3(0, 1.9, -0.9), Vector3(6.0, 1.6, 1.6), Props.CHAR)
	cold.slab("plates", at + Vector3(0, 3.62, 0.1), Vector3(6.6, 0.16, 4.0), Props.CHAR)
	for post in 5: trim.box(at + Vector3(-3.0 + post * 1.5, 1.88, 1.72), Vector3(0.16, 1.56, 0.16), Props.CHAR)
	if monitors.has("watchers"):
		monitors.pane(at + Vector3(0, 1.88, 1.58), Vector2(5.9, 1.52), Basis.IDENTITY, Color("#d8e6ee"), 0.5, "watchers")
	else:
		for index in 8: monitors.pane(at + Vector3(-2.6 + index * 0.74, 1.88, 1.58), Vector2(0.7, 1.4), Basis.IDENTITY, Props.COLD, 0.3)
	cold.led(at + Vector3(0, 2.72, 1.84), Vector3(6.0, 0.05, 0.06), Props.COLD)
	cold.vent(at + Vector3(-2.1, 0.62, 1.8), 0.0, 0.7, Props.STEEL)
	cold.vent(at + Vector3(1.2, 4.0, 0.4), 0.0, 0.9, Props.BONE.darkened(0.3))
	_dish(at + Vector3(-1.7, 3.7, -0.3), 0.95, 0.7)
	for mast: float in [2.4, 2.8]:
		trim.tube(at + Vector3(mast, 5.0, -1.0), 0.05, 0.03, 2.8, Props.IRON, 6)
		_bulb(at + Vector3(mast, 6.45, -1.0), Props.ALARM, false, 0.13)
	cold.ladder(at + Vector3(3.2, 0, 0.6), 3.7, PI * 0.5, Props.STEEL)
	_glow_pool(at + Vector3(0.4, 1.6, 3.2), 6.4, 1.0)


func _build_east_yard() -> void:
	var at := EAST_STACK
	var trim := kit.detail
	cold.container(at, 5.8, Color("#4c555a"), 0.0)
	cold.container(at + Vector3(0.7, 2.44, -0.2), 5.2, Props.RED.lightened(0.05), 0.06, false)
	_dish(at + Vector3(2.4, 4.95, 0), 1.25, -0.5)
	# A trailer wall of nine feeds, all of them of the ring.
	for column in 4:
		for row in 2:
			var spot := at + Vector3(-1.95 + column * 0.98, 0.78 + row * 0.86, 1.2)
			trim.box(spot - Vector3(0, 0, 0.04), Vector3(0.92, 0.78, 0.1), Props.SOOT)
			monitors.pane(spot + Vector3(0, 0, 0.03), Vector2(0.78, 0.62), Basis.IDENTITY, Props.COLD if (column + row) % 3 != 0 else Color("#ff9a88"), fposmod(0.23 * column + 0.31 * row, 1.0))
	trim.box(at + Vector3(-0.5, 0.36, 1.75), Vector3(3.8, 0.08, 0.8), Props.IRON)
	for chair: float in [-1.5, 0.4]:
		trim.box(at + Vector3(chair, 0.5, 2.4), Vector3(0.5, 0.08, 0.46), Props.CHAR)
		trim.box(at + Vector3(chair, 0.86, 2.62), Vector3(0.48, 0.6, 0.07), Props.CHAR, Basis(Vector3.RIGHT, 0.2))
	_glow_pool(at + Vector3(-0.4, 1.8, 2.6), 5.6, 0.95)
	Props.cage(cold, Vector3(17.6, MEADOW_Y, -1.6), -0.08, 3.8, Color("#4b5257"))
	_fill_cage(Vector3(17.6, MEADOW_Y, -1.6), -0.08, 3)
	# Generator, fuel and the cable that feeds the whole ring.
	var set := Vector3(17.2, MEADOW_Y, 4.6)
	cold.slab("panel", set + Vector3(0, 0.95, 0), Vector3(2.6, 1.5, 1.5), Color("#5a5f4c"), 0.1, true)
	cold.vent(set + Vector3(-0.5, 1.0, 0.78), 0.1, 0.9, Props.STEEL)
	cold.pipe([set + Vector3(0.9, 1.6, -0.3), set + Vector3(0.9, 2.7, -0.3), set + Vector3(1.5, 3.0, -0.3)] as Array[Vector3], 0.09, Props.IRON)
	for barrel in 3: cold.barrel(set + Vector3(-2.1 - 0.7 * (barrel % 2), 0, 0.3 + barrel * 0.6), ColdKit.RUST.darkened(0.2 * barrel), barrel == 2, 0.5)
	Props.spool(trim, Vector3(15.3, MEADOW_Y, 7.2), 0.62, 0.4)
	cold.haze(set + Vector3(1.6, 4.0, -0.4), Vector2(2.2, 3.0), Color("#8b979c"), 0.16)
	cold.fence(Vector3(13.2, YARD_Y, 9.2), Vector3(19.6, MEADOW_Y, 8.2), 2.0, Props.IRON)


func _build_west_yard() -> void:
	var trim := kit.detail
	Props.cage(cold, Vector3(-17.7, MEADOW_Y, 2.6), 0.1, 4.0)
	_fill_cage(Vector3(-17.7, MEADOW_Y, 2.6), 0.1, 4)
	Props.cage(cold, Vector3(-18.0, MEADOW_Y, -2.6), -0.05, 3.4, Color("#4b5257"))
	_fill_cage(Vector3(-18.0, MEADOW_Y, -2.6), -0.05, 2)
	Props.mirror_rack(trim, Vector3(-15.4, YARD_Y, 4.9), 0.35)
	Props.mirror_rack(trim, Vector3(-15.9, YARD_Y, 6.9), 0.2)
	cold.container(Vector3(-20.6, MEADOW_Y, 7.6), 5.6, Color("#3f4a50"), 0.14)
	cold.container(Vector3(-22.6, MEADOW_Y, -6.4), 6.0, Props.OLD_RED.lightened(0.06), 0.0)
	cold.container(Vector3(-22.0, MEADOW_Y + 2.44, -6.6), 4.4, Color("#565f63"), -0.07, false)
	cold.fence(Vector3(-19.8, MEADOW_Y, 10.4), Vector3(-10.8, YARD_Y, 10.8), 2.0, Props.IRON)
	for index in 3: Props.file_cabinet(trim, Vector3(-16.0 + index * 0.56, YARD_Y, -5.9), 0.0, 1 if index == 1 else -1, [Color("#56635f"), Color("#4d565c"), Color("#615b50")][index])


## Crates, wire and spare figures round the way in; low, so they hide nothing.
func _build_south_yard() -> void:
	var trim := kit.detail
	for figure: Array in LOOSE_FIGURES:
		crowd.standee(Vector3(float(figure[0]), YARD_Y, float(figure[1])), 1.72, float(figure[2]), int(absf(float(figure[0]) * 10.0)))
	# A pallet of cardboard people, still strapped.
	var pallet := Vector3(9.3, YARD_Y, 12.6)
	cold.slab("planks", pallet + Vector3(0, 0.1, 0), Vector3(2.3, 0.2, 1.3), Color("#6b5a45"), 0.2)
	for sheet in 6: crowd.lying(pallet + Vector3(0, 0.24 + sheet * 0.055, 0), 1.7, 0.2 + PI * 0.5, sheet)
	trim.box(pallet + Vector3(0.4, 0.42, 0), Vector3(0.07, 0.46, 1.34), Props.SOOT, Basis(Vector3.UP, 0.2))
	Props.spool(trim, Vector3(-8.6, YARD_Y, 11.9), 0.6, 0.9)
	Props.spool(trim, Vector3(-9.8, YARD_Y, 12.4), 0.42, -0.3)
	cold.crate(Vector3(6.6, YARD_Y, 12.6), 0.9, Color("#6c675c"), 0.3)
	cold.crate(Vector3(7.5, YARD_Y, 13.1), 0.7, Color("#5f5a50"), -0.2)
	cold.rubble(Vector3(-12.2, YARD_Y, 13.0), 1.1, 11, Props.BONE.darkened(0.3))
	cold.rubble(Vector3(12.4, YARD_Y, 11.4), 0.9, 9, Props.BONE.darkened(0.35))
	cold.tape(Vector3(3.2, YARD_Y, 12.0), Vector3(5.4, YARD_Y, 12.8))
	cold.tape(Vector3(-3.1, YARD_Y, 12.6), Vector3(-7.4, YARD_Y, 13.2))
	for record: Array in WORK_LAMPS: _work_lamp(record[0], float(record[1]), float(record[2]))


## Dead trees close the clearing; they are scattered once from fixed numbers.
func _build_woods() -> void:
	var kinds := ["pine", "oak", "pine", "ginkgo", "pine", "oak", "pine"]
	for column in range(-12, 13):
		for row in range(-14, 12):
			var seed_value := float(column) * 7.31 + float(row) * 3.17
			var at := Vector2(float(column) * 3.1 + (_scatter(seed_value) - 0.5) * 2.2, float(row) * 3.1 + (_scatter(seed_value + 1.7) - 0.5) * 2.2)
			if _in_clearing(at) or not world.dresses(at): continue
			kit.grove(kinds[int(_scatter(seed_value + 3.3) * 6.99)], Vector3(at.x, MEADOW_Y, at.y), 4.0 + 1.3 * _scatter(seed_value + 5.1))


func _in_clearing(at: Vector2) -> bool:
	return pow(at.x / 25.5, 4.0) + pow((at.y - 0.5) / 24.5, 4.0) < 1.0 or (absf(at.x) < 3.6 and at.y > 9.0)


## Repeatable 0..1 scatter value, so the woods are identical on every visit.
func _scatter(seed_value: float) -> float:
	return fposmod(sin(seed_value * 12.9898) * 43758.5453, 1.0)


# --- Shared pieces --------------------------------------------------------------

## A pole lamp with a cold tube that burns day and night and a light from the budget.
## Height of what a lamp shines on: a floor, or the yard around it.
func _floor_under(at: Vector3) -> float:
	for area: Dictionary in world.AREAS:
		if (area.rect as Rect2).has_point(Vector2(at.x, at.z + 0.9)): return world.GROUND_Y
	return YARD_Y


func _work_lamp(ground: Vector3, reach: float, strength: float) -> void:
	var trim := kit.detail
	var top := ground + Vector3(0, 3.1, 0)
	trim.box(ground + Vector3(0, 0.1, 0), Vector3(0.46, 0.2, 0.46), Props.CHAR)
	trim.tube(ground + Vector3(0, 1.55, 0), 0.055, 0.045, 3.1, Props.IRON, 6)
	trim.box(top + Vector3(0, 0.02, 0.26), Vector3(0.1, 0.07, 0.6), Props.IRON)
	trim.box(top + Vector3(0, 0.03, 0.62), Vector3(0.78, 0.14, 0.3), Props.CHAR)
	cold.led(top + Vector3(0, -0.06, 0.64), Vector3(0.66, 0.06, 0.2), Props.COLD)
	cold.light_cone(top + Vector3(0, -0.08, 0.62), ground + Vector3(0, 0, 0.9), 1.5, Color("#c6dcec"), 0.13)
	kit.contact(ground, 0.8, 0.8)
	kit.blocker(ground + Vector3(0, 1.0, 0), Vector3(0.3, 2.0, 0.3), 0.0, "lamp")
	cold.pool(Vector3(ground.x, maxf(ground.y, _floor_under(ground)), ground.z + 0.9), 1.9, Color("#c6dcec"), 0.34)
	_glow_pool(ground + Vector3(0, 2.5, 0.8), reach, strength)


func _glow_pool(at: Vector3, reach: float, strength: float) -> void:
	kit.lamp_light(at, reach, Color("#cfe2f2"), strength)


func _dish(at: Vector3, radius: float, yaw: float) -> void:
	var trim := kit.detail
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.95)
	trim.tube(at + Vector3(0, 0.3, 0), 0.08, 0.08, 0.7, Props.IRON, 6)
	var hub := at + Vector3(0, 0.75, 0)
	trim.tube(hub, radius * 0.25, radius, radius * 0.36, Props.BONE.darkened(0.3), 14, turn)
	trim.tube(hub + turn * Vector3(0, radius * 0.185, 0), radius * 0.9, radius * 0.9, 0.01, Props.BONE.darkened(0.55), 14, turn)
	Props.line(trim, hub, hub + turn * Vector3(0, radius * 0.9, 0), Props.IRON, 0.05)
	trim.box(hub + turn * Vector3(0, radius * 0.9, 0), Vector3(0.16, 0.16, 0.16), Props.CHAR, turn)


func _fill_cage(at: Vector3, yaw: float, count: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for index in count:
		var across := (index + 0.5) / count - 0.5
		var spot := at + turn * Vector3(across * 3.1, 0.72, -0.1 + 0.36 * sin(index * 2.3))
		crowd.dummy(spot, 0.95 + 0.06 * sin(index * 3.1), yaw + sin(index * 1.9) * 0.5, index * 5 + count)


func _bulb(at: Vector3, tint: Color, chase := false, size := 0.11) -> void:
	var tints: Array[Color] = _bulb_tints[chase]
	var packed := tint.srgb_to_linear()
	# The alpha is the bulb's place in its run, which the shader turns into a phase.
	packed.a = float(tints.size() % 64) / 64.0
	_bulb_spots[chase].append(Transform3D(Basis.from_scale(Vector3.ONE * size), at))
	tints.append(packed)


## The few materials the time of day changes exist before anything asks for them.
func _build_materials() -> void:
	var cloth := ShaderMaterial.new()
	cloth.shader = CANVAS
	world.material_cache["circus:canvas"] = cloth
	world.component_motion.register_shader(cloth)
	world._mesh(canvas.mesh(), Vector3.ZERO, cloth).name = "CircusCanvas"
	mirror_material = ShaderMaterial.new()
	mirror_material.shader = MIRROR
	mirror_material.set_shader_parameter("floor_y", world.GROUND_Y)
	world.material_cache["circus:mirror"] = mirror_material
	world.component_motion.register_shader(mirror_material)
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	bulb.radial_segments = 6
	bulb.rings = 3
	chase_bulbs = _bulb_batch("CircusRingMarkers", bulb, true, 0.7)
	shimmer_bulbs = _bulb_batch("CircusWarningLights", bulb, false, 0.0)


## Draws the shared batches once life and curios have added theirs.
func commit() -> void:
	var panes: MeshInstance3D = world._mesh(glass.mesh(), Vector3.ZERO, mirror_material)
	panes.name = "CircusMirrors"
	panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	monitors.finish("CircusMonitors")
	photo_clutter.append(foyer_glass.finish("CircusFoyerGlass"))
	crowd.finish("CircusCrowd")


func _bulb_batch(label: String, mesh: Mesh, chasing: bool, chase: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BULBS
	material.set_shader_parameter("chase", chase)
	world.material_cache["circus:" + label] = material
	world.component_motion.register_shader(material)
	var bulbs: MultiMeshInstance3D = world._multi_mesh(mesh, Vector3.ZERO, _bulb_spots[chasing], _bulb_tints[chasing], material)
	bulbs.name = label
	bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return material
