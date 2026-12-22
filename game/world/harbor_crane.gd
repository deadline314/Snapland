extends RefCounted
## The gantry crane that stopped mid-lift: its portal still straddles the north
## quay, its boom has come down across the east basin and lies with the tip
## under water. One container never reached the ship and hangs from the boom.

const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/harbor_props.gd")
const PAINT := Color("#7a4a2c")
const WORN := Color("#4b3527")
## Portal feet: x west and east, z on the sea side and on the basin side.
const FEET_X := Vector2(5.9, 8.5)
const FEET_Z := Vector2(-13.1, -7.35)
const HEAD := 8.6
## Boom hinge, the point where it broke, and the drowned tip.
const HINGE := Vector3(7.2, 8.9, -6.9)
const BREAK := Vector3(6.9, 5.0, -1.4)
const TIP := Vector3(6.3, -1.0, 6.3)

## The swinging load: pivot on the boom, moved by the world.
var load_pivot: Node3D

var _kit: Kit
var _cold: Cold
var _steel := Kit.Sculpt.new()


func build(world: Node3D, kit: Kit, cold: Cold) -> void:
	_kit = kit
	_cold = cold
	_portal()
	_boom()
	_machine_house()
	var frame: MeshInstance3D = world._mesh(_steel.mesh(), Vector3.ZERO, world._vertex_color_material("scenery-detail"))
	frame.name = "HarborCrane"
	load_pivot = Node3D.new()
	load_pivot.name = "HarborCraneLoad"
	load_pivot.position = BREAK + Vector3(0, -0.5, 0.4)
	world.add_child(load_pivot)
	var hung: MeshInstance3D = world._mesh(_load_mesh(), Vector3.ZERO, world._vertex_color_material("scenery-detail"), false)
	hung.reparent(load_pivot, false)


## Lattice girder: four chords, cross frames and diagonals.
func _girder(from: Vector3, to: Vector3, wide: float, deep: float, paint: Color, bars := 0.09) -> void:
	var run := to - from
	var along := run.normalized()
	var side := along.cross(Vector3.UP).normalized() if absf(along.y) < 0.95 else Vector3.RIGHT
	var up := side.cross(along).normalized()
	var chords: Array[Vector3] = [side * wide * 0.5 + up * deep * 0.5, -side * wide * 0.5 + up * deep * 0.5, -side * wide * 0.5 - up * deep * 0.5, side * wide * 0.5 - up * deep * 0.5]
	for offset in chords: _beam(from + offset, to + offset, bars * 1.35, paint)
	var bays := maxi(2, int(run.length() / maxf(wide, deep) / 0.95))
	for bay in bays:
		var near := from + run * (float(bay) / bays)
		var far := from + run * (float(bay + 1) / bays)
		for face in 4:
			var a := chords[face]
			var b := chords[(face + 1) % 4]
			_beam(near + a, near + b, bars, paint.darkened(0.15))
			if bay % 2 == 0: _beam(near + a, far + b, bars * 0.8, paint.darkened(0.25))
			else: _beam(near + b, far + a, bars * 0.8, paint.darkened(0.25))


func _beam(from: Vector3, to: Vector3, thick: float, paint: Color) -> void:
	_steel.box((from + to) * 0.5, Vector3(thick, from.distance_to(to), thick), paint, Cold._along(to - from))


func _portal() -> void:
	for x: float in [FEET_X.x, FEET_X.y]:
		var tops := {}
		for z: float in [FEET_Z.x, FEET_Z.y]:
			var foot := Vector3(x, -1.0, z)
			# The whole portal has settled toward the basin.
			var head := Vector3(lerpf(x, 7.2, 0.25) + 0.12, HEAD, lerpf(z, -10.2, 0.22) + 0.3)
			_girder(foot, head, 0.62, 0.62, PAINT)
			tops[z] = head
			_cold.slab("concrete", Vector3(x, -0.35, z), Vector3(1.3, 1.1, 1.0), Props.BONE.darkened(0.35))
			_steel.box(Vector3(x, 0.42, z), Vector3(1.0, 0.5, 0.86), WORN)
			for wheel: float in [-0.3, 0.3]: _steel.tube(Vector3(x + wheel, 0.26, z), 0.2, 0.2, 0.9, Props.DARK, 10, Basis(Vector3.RIGHT, PI * 0.5))
		_girder(tops[FEET_Z.x] + Vector3(0, 0, -1.6), tops[FEET_Z.y] + Vector3(0, 0, 0.5), 0.5, 0.8, PAINT.darkened(0.08))
		# Knee braces keep the clearance over the quay.
		_beam(Vector3(x, 5.6, FEET_Z.x + 0.5), Vector3(x + 0.1, 8.2, -10.4), 0.16, WORN)
		_beam(Vector3(x, 5.6, FEET_Z.y - 0.5), Vector3(x + 0.1, 8.2, -9.6), 0.16, WORN)
	for z: float in [FEET_Z.x + 0.7, FEET_Z.y - 0.4]: _girder(Vector3(FEET_X.x, HEAD, z), Vector3(FEET_X.y, HEAD - 0.12, z), 0.5, 0.6, PAINT)
	# Hazard bands where people still walk under it.
	for x: float in [FEET_X.x, FEET_X.y]:
		for band in 4: _steel.box(Vector3(x, 1.2 + band * 0.24, FEET_Z.y), Vector3(0.78, 0.12, 0.78), Cold.HAZARD.darkened(0.35) if band % 2 == 0 else Props.DARK)


func _boom() -> void:
	_girder(HINGE, BREAK, 0.95, 1.05, PAINT)
	_girder(BREAK + Vector3(0.12, -0.35, 0.1), TIP, 0.95, 1.0, WORN.lightened(0.08))
	# Torn plates at the break.
	for shard in 5:
		var angle := shard * 1.3
		_steel.box(BREAK + Vector3(cos(angle) * 0.5, sin(angle) * 0.4, 0.1), Vector3(0.34, 0.5, 0.05), WORN, Basis.from_euler(Vector3(angle, angle * 0.6, 0.4)))
	# Back stays: two still tight, one hanging down to the quay wall.
	var mast := HINGE + Vector3(0, 3.0, -2.2)
	_girder(HINGE + Vector3(0, 0.1, -1.4), mast, 0.7, 0.5, PAINT.darkened(0.1))
	for side: float in [-0.4, 0.4]:
		_cold.cable(mast + Vector3(side, 0, 0), HINGE.lerp(BREAK, 0.72) + Vector3(side, 0.6, 0), 0.12, 0.028)
		_cold.cable(mast + Vector3(side, 0, 0), Vector3(7.2 + side, HEAD + 0.3, FEET_Z.x - 1.2), 0.1, 0.028)
	_cold.cable(mast, Vector3(8.7, 0.5, -3.2), 0.9, 0.03)
	_cold.cable(BREAK + Vector3(0.4, 0, 0), Vector3(8.2, -0.4, 2.2), 0.7, 0.03)
	_kit.glow.box(mast + Vector3(0, 0.36, 0), Vector3(0.2, 0.26, 0.2), Props.SODIUM)
	_kit.glow.box(BREAK + Vector3(-0.5, 0.62, 0), Vector3(0.16, 0.2, 0.16), Props.SODIUM)


func _machine_house() -> void:
	var house := Vector3(7.25, HEAD + 1.15, -11.0)
	_kit.surface(_cold.material("corrugated")).add(house, Vector3(2.5, 1.7, 2.8), Basis(Vector3.BACK, -0.03), Props.GREEN.lightened(0.1))
	_kit.surface(_cold.material("plates")).add(house + Vector3(0, 0.92, 0), Vector3(2.7, 0.12, 3.0), Basis(Vector3.BACK, -0.03), Props.STEEL)
	_cold.vent(house + Vector3(-0.5, 0.1, 1.42), 0.0, 0.8, Props.BONE.darkened(0.35))
	Props.stencil(_kit.world, "03", house + Vector3(0.7, 0.05, 1.45), 0.9, Basis(Vector3.BACK, -0.03), Color("#b9b19c"))
	# The operator's cab, hanging off its last two bolts.
	var cab := Vector3(8.75, HEAD - 1.05, -8.6)
	var tilt := Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, 0.10)
	_steel.box(cab, Vector3(1.1, 1.3, 1.2), Props.BONE.darkened(0.35), tilt)
	_steel.box(cab + tilt * Vector3(0, 0.1, 0.61), Vector3(0.94, 0.78, 0.03), Color("#07090a"), tilt)
	_steel.box(cab + tilt * Vector3(-0.56, 0.1, 0.1), Vector3(0.03, 0.78, 0.86), Color("#07090a"), tilt)
	_steel.box(cab + tilt * Vector3(0.1, 0.16, 0.64), Vector3(0.5, 0.05, 0.02), Props.BONE, tilt * Basis(Vector3.BACK, 0.7))
	_steel.box(cab + tilt * Vector3(0, 0.7, 0), Vector3(1.24, 0.1, 1.34), WORN, tilt)
	_cold.ladder(Vector3(FEET_X.x - 0.42, 0.2, FEET_Z.y + 0.05), 7.6, 0.0, Props.STEEL)


## A short container held by two corners, its door open, load long gone.
func _load_mesh() -> ArrayMesh:
	var hung := Kit.Sculpt.new()
	var paint := Props.SLATE
	hung.tube(Vector3(0, -0.2, 0), 0.26, 0.26, 0.2, Props.STEEL, 12, Basis(Vector3.RIGHT, PI * 0.5))
	hung.box(Vector3(0, -0.5, 0), Vector3(0.36, 0.5, 0.24), Cold.HAZARD.darkened(0.35))
	var frame := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.22), Vector3(0.1, -3.0, 0))
	for corner: Vector3 in [Vector3(-1.35, 1.05, 0.9), Vector3(1.35, 1.05, 0.9), Vector3(-1.35, 1.05, -0.9), Vector3(1.35, 1.05, -0.9)]:
		if corner.x > 0.0 and corner.z < 0.0: continue
		var hook := frame * corner
		hung.tube((hook + Vector3(0, -0.7, 0)) * 0.5, 0.025, 0.025, hook.distance_to(Vector3(0, -0.7, 0)), Props.DARK, 4, Cold._along(Vector3(0, -0.7, 0) - hook))
	hung.frame = frame
	hung.box(Vector3.ZERO, Vector3(2.76, 2.06, 1.86), paint.darkened(0.12))
	for rib in 11:
		for side: float in [-1.0, 1.0]: hung.box(Vector3(-1.25 + rib * 0.25, 0, side * 0.94), Vector3(0.12, 1.94, 0.05), paint.lightened(0.05 * (rib % 2)))
	for x: float in [-1.4, 1.4]:
		for z: float in [-0.95, 0.95]: hung.box(Vector3(x, 0, z), Vector3(0.13, 2.16, 0.13), paint.darkened(0.45))
	for y: float in [-1.04, 1.04]:
		for z: float in [-0.95, 0.95]: hung.box(Vector3(0, y, z), Vector3(2.8, 0.12, 0.12), paint.darkened(0.45))
	hung.box(Vector3(1.43, 0, 0), Vector3(0.03, 1.8, 1.6), Color("#07090a"))
	hung.box(Vector3(1.85, 0, 0.98), Vector3(0.9, 1.9, 0.06), paint.darkened(0.25), Basis(Vector3.UP, 0.3))
	hung.box(Vector3(-0.3, -0.35, 0.985), Vector3(0.9, 0.5, 0.02), RUST_PATCH)
	return hung.mesh()

const RUST_PATCH := Color("#5b3021")
