extends RefCounted
## The old ringmaster, eight metres of him, leaning over the ring on both hands.
## His face was replaced with a mirror and a lens. His head hunts after anyone in
## front of him and the lens locks on to whoever steps into the ring.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/circus_props.gd")
const FACE := preload("res://game/world/ringmaster_face.gdshader")
const GROUND := Vector3(0, 0.17, -16.4)
## He is built upright and then pressed down over the ring, so his face hangs in view
## of whoever stands on it.
const STOOP := Basis(Vector3.RIGHT, Vector3(0, 0.8, 0.34), Vector3.BACK)
const NECK := Vector3(0, 3.62, 3.28)
const FACE_RADIUS := 0.98
## How far the head turns to either side, and how fast it hunts.
const TURN := 0.55
const HUNT := 0.85
const SEES := 17.0
const COAT := Color("#c2524a")
const COAT_DARK := Color("#64291f")
const GLOVE := Color("#d0ccbd")

var world: Node3D
var face: ShaderMaterial
var lock := 0.0
var _head: Node3D
var _fan: MeshInstance3D
var _sprite: Texture2D


func _init(owner: Node3D) -> void:
	world = owner


func build(kit: Kit, cold: ColdKit) -> void:
	var cloth := cold.painted("concrete", Color.WHITE, 3.0)
	var steel: Material = world._vertex_color_material("scenery-detail")
	var coat := Kit.Sculpt.new()
	_coat(coat)
	_mesh(coat, GROUND, cloth, "CircusRingmaster").basis = STOOP
	var works := Kit.Sculpt.new()
	_works(works)
	_mesh(works, GROUND, steel, "CircusRingmasterWorks").basis = STOOP
	_head = Node3D.new()
	_head.name = "CircusRingmasterHead"
	_head.position = GROUND + NECK
	world.add_child(_head)
	var hat := Kit.Sculpt.new()
	_hat(hat)
	_mesh(hat, Vector3.ZERO, cold.painted("concrete", Color.WHITE, 2.4, true), "Hat").reparent(_head, false)
	face = ShaderMaterial.new()
	face.shader = FACE
	world.material_cache["circus:face"] = face
	world.component_motion.register_shader(face)
	var glass := _mesh_of(_disc(FACE_RADIUS), Vector3(0, 0.33, 1.02), face, "Face")
	glass.reparent(_head, false)
	glass.rotation.x = 0.16
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The fan behind his ribs still turns.
	var fan := Kit.Sculpt.new()
	for blade in 6:
		var turn := Basis(Vector3.BACK, TAU * blade / 6.0)
		fan.box(turn * Vector3(0, 0.34, 0), Vector3(0.26, 0.5, 0.03), Props.STEEL.darkened(0.2), turn * Basis(Vector3.UP, 0.5))
	fan.tube(Vector3.ZERO, 0.14, 0.14, 0.16, Props.CHAR, 8, Basis(Vector3.RIGHT, PI * 0.5))
	_fan = _mesh_of(fan.mesh(), GROUND + STOOP * Vector3(0, 2.35, 1.5), steel, "Fan")
	cold.led(GROUND + STOOP * Vector3(0, 2.35, 1.1), Vector3(1.05, 1.05, 0.04), Color("#8a2a20"), Basis.IDENTITY, 0.6)
	for side: float in [-1.0, 1.0]:
		var hand := GROUND + Vector3(side * 3.45, 1.0, 3.5)
		kit.blocker(hand, Vector3(1.9, 2.0, 1.7), 0.0, "metal")
		kit.contact(GROUND + Vector3(side * 3.45, 0.02, 3.3), 2.4, 1.9)
	kit.contact(GROUND + Vector3(0, 0.02, 0.6), 6.4, 4.0)
	# One hard light from over his left shoulder; the other side stays in the dark.
	kit.lamp_light(GROUND + Vector3(-2.6, 6.6, 6.2), 8.5, Color("#dbe8f2"), 1.5)
	# Breath from the split seams at his collar.
	cold.haze(GROUND + Vector3(-1.9, 4.4, 1.9), Vector2(1.6, 2.4), Color("#9fb0b8"), 0.2)
	cold.haze(GROUND + Vector3(2.2, 4.2, 1.7), Vector2(1.4, 2.0), Color("#9fb0b8"), 0.17)


## `delta` 0 with `still` poses him looking straight ahead.
func pose(delta: float, time: float, walker: Vector3, in_ring: bool, still: bool) -> void:
	var toward := walker - _head.position
	var near := not still and toward.length() < SEES
	var yaw := clampf(atan2(toward.x, maxf(toward.z, 0.5)), -TURN, TURN) if near else 0.0
	var step := HUNT * delta * (2.2 if in_ring else 1.0)
	if still:
		_head.rotation = Vector3(-0.42, 0, -0.05)
		lock = 0.0
	else:
		_head.rotation.y = move_toward(_head.rotation.y, yaw, step)
		# He holds his chin up to keep the lens clear of the hat, and drops it over
		# someone in the ring.
		_head.rotation.x = move_toward(_head.rotation.x, -0.26 if in_ring else -0.42, delta * 0.4)
		_head.rotation.z = -0.05 + sin(time * 0.6) * 0.012
		lock = move_toward(lock, 1.0 if in_ring else 0.0, delta * 1.4)
		_fan.rotation.z = time * 1.9
	face.set_shader_parameter("lock", lock)


func show_sprite(sprite: Texture2D) -> void:
	face.set_shader_parameter("walker_sprite", sprite)


func head_yaw() -> float:
	return _head.rotation.y


# --- Parts, in metres from GROUND ---------------------------------------------------

static func _coat(sculpt: Kit.Sculpt) -> void:
	# He leans forward, so every ring of the coat sits further out than the last.
	var rings := [[0.0, 0.0, 3.0, 1.9], [1.1, 0.12, 2.75, 1.75], [2.1, 0.4, 2.25, 1.5], [3.1, 0.8, 2.2, 1.45], [3.85, 1.15, 2.35, 1.3], [4.25, 1.3, 1.5, 0.95]]
	const SIDES := 14
	for index in rings.size() - 1:
		for side in SIDES:
			var from := TAU * side / SIDES
			var to := TAU * (side + 1) / SIDES
			var middle := (from + to) * 0.5
			# The front is torn open from the waist to the collar.
			if index in [1, 2, 3] and sin(middle) > 0.86: continue
			var a := _on_ring(rings[index], from)
			var b := _on_ring(rings[index], to)
			var c := _on_ring(rings[index + 1], to)
			var d := _on_ring(rings[index + 1], from)
			var paint := COAT.darkened(0.10 * float((side + index) % 3))
			if index == 0: paint = COAT_DARK
			sculpt.quad(b, c, d, a, paint)
	# Lapels, buttons that were lamps, and the tails spread behind him.
	for side: float in [-1.0, 1.0]:
		sculpt.quad(Vector3(side * 0.7, 1.2, 1.98), Vector3(side * 0.72, 3.9, 2.42), Vector3(side * 1.3, 4.0, 2.3), Vector3(side * 0.95, 1.2, 1.9), GLOVE.darkened(0.35)) if side < 0.0 else sculpt.quad(Vector3(0.95, 1.2, 1.9), Vector3(1.3, 4.0, 2.3), Vector3(0.72, 3.9, 2.42), Vector3(0.7, 1.2, 1.98), GLOVE.darkened(0.35))
		for button in 4:
			sculpt.tube(Vector3(side * 1.16, 1.5 + button * 0.62, 1.98 + button * 0.1), 0.1, 0.1, 0.1, Props.SOOT if (button + int(side)) % 3 == 0 else Color("#9a8a5a"), 8, Basis(Vector3.RIGHT, PI * 0.5))
		# Epaulettes: a cushion with a hanging fringe.
		var shoulder := Vector3(side * 2.45, 3.95, 1.1)
		sculpt.ball(shoulder, 0.95, COAT.darkened(0.06), Color.TRANSPARENT, 12, 6, 0.8)
		sculpt.tube(shoulder + Vector3(side * 0.12, 0.62, 0), 0.92, 0.66, 0.2, Color("#8d8054"), 14)
		for thread in 16:
			var angle := TAU * thread / 16.0
			if thread % 5 == 3: continue
			var hang := 0.42 + 0.1 * sin(thread * 2.7)
			sculpt.box(shoulder + Vector3(side * 0.12 + cos(angle) * 0.9, 0.52 - hang * 0.5, sin(angle) * 0.9), Vector3(0.12, hang, 0.12), Color("#7c7048").darkened(0.12 * float(thread % 2)))
	# West arm: a whole sleeve. East arm below lost its sleeve in the fire.
	_limb(sculpt, Vector3(-2.75, 3.75, 1.3), Vector3(-4.15, 2.15, 2.0), 0.72, 0.6, COAT.darkened(0.08))
	sculpt.ball(Vector3(-4.15, 2.15, 2.0), 0.62, COAT.darkened(0.14), Color.TRANSPARENT, 10, 6)
	_limb(sculpt, Vector3(-4.15, 2.15, 2.0), Vector3(-3.6, 0.95, 3.0), 0.6, 0.5, COAT)
	_limb(sculpt, Vector3(2.75, 3.75, 1.3), Vector3(3.35, 3.05, 1.6), 0.72, 0.62, COAT.darkened(0.12))
	for side: float in [-1.0, 1.0]:
		var wrist := Vector3(side * 3.55, 0.82, 3.1)
		sculpt.tube(wrist + Vector3(side * 0.05, 0.12, -0.1), 0.62, 0.56, 0.34, GLOVE.darkened(0.12), 12, Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.BACK, side * 0.2))
		_hand(sculpt, Vector3(side * 3.45, 0.0, 3.4), side)


static func _hand(sculpt: Kit.Sculpt, at: Vector3, side: float) -> void:
	sculpt.box(at + Vector3(0, 0.4, 0.05), Vector3(1.15, 0.42, 0.95), GLOVE, Basis(Vector3.RIGHT, 0.12))
	for finger in 4:
		var x := -0.42 + finger * 0.28
		var reach := 0.62 + 0.14 * sin(finger * 1.1 + 0.4)
		var knuckle := at + Vector3(x, 0.44, 0.52)
		sculpt.ball(knuckle, 0.17, GLOVE.lightened(0.04), Color.TRANSPARENT, 8, 5)
		_limb(sculpt, knuckle, knuckle + Vector3(x * 0.18, -0.2, reach), 0.155, 0.13, GLOVE)
		sculpt.ball(knuckle + Vector3(x * 0.18, -0.2, reach), 0.135, GLOVE.darkened(0.06), Color.TRANSPARENT, 8, 4)
		sculpt.box(at + Vector3(x, 0.625, 0.2), Vector3(0.05, 0.02, 0.5), GLOVE.darkened(0.4))
	_limb(sculpt, at + Vector3(-side * 0.5, 0.36, 0.0), at + Vector3(-side * 0.98, 0.18, 0.5), 0.17, 0.14, GLOVE)
	sculpt.ball(at + Vector3(-side * 0.98, 0.18, 0.5), 0.15, GLOVE.darkened(0.06), Color.TRANSPARENT, 8, 4)


## Ribs, pistons and the arm that burned.
static func _works(sculpt: Kit.Sculpt) -> void:
	for rib in 5:
		var y := 1.45 + rib * 0.5
		var z := 1.62 + rib * 0.16
		for side: float in [-1.0, 1.0]:
			Props.line(sculpt, Vector3(0, y + 0.08, z + 0.16), Vector3(side * 0.62, y, z + 0.06), Props.STEEL, 0.11)
			Props.line(sculpt, Vector3(side * 0.62, y, z + 0.06), Vector3(side * 0.95, y - 0.14, z - 0.4), Props.STEEL.darkened(0.2), 0.11)
	Props.line(sculpt, Vector3(0, 1.2, 1.74), Vector3(0, 3.75, 2.46), Props.IRON.lightened(0.1), 0.17)
	for cable in 3: Props.line(sculpt, Vector3(-0.3 + cable * 0.28, 1.1, 1.3), Vector3(0.34 - cable * 0.24, 3.8, 1.9), [Props.OLD_RED, Props.SOOT, Color("#6c6a4a")][cable], 0.07)
	# East arm: two pistons and a truss.
	var elbow := Vector3(4.15, 2.1, 2.1)
	Props.truss(sculpt, Vector3(3.3, 3.1, 1.55), elbow, 0.5, Props.STEEL.darkened(0.1))
	Props.truss(sculpt, elbow, Vector3(3.62, 1.0, 3.0), 0.42, Props.STEEL.darkened(0.1))
	_limb(sculpt, Vector3(2.9, 2.7, 1.9), elbow + Vector3(-0.1, -0.1, 0.2), 0.14, 0.14, Props.CHAR)
	_limb(sculpt, elbow + Vector3(0.25, 0, 0.1), Vector3(3.9, 1.2, 3.0), 0.11, 0.11, Props.CHAR)
	sculpt.tube(elbow, 0.36, 0.36, 0.5, Props.IRON, 12, Basis(Vector3.RIGHT, PI * 0.5))
	sculpt.tube(elbow + Vector3(0, 0, 0.27), 0.16, 0.16, 0.06, Props.RED, 8, Basis(Vector3.RIGHT, PI * 0.5))
	# Neck.
	for post in 4:
		var out := Basis(Vector3.UP, PI * 0.25 + PI * 0.5 * post) * Vector3(0.36, 0, 0)
		_limb(sculpt, Vector3(0, 3.9, 1.35) + out, Vector3(0, 4.75, 1.75) + out * 0.8, 0.09, 0.07, Props.STEEL)
	# A bow tie, one wing down.
	sculpt.box(Vector3(0, 4.12, 2.52), Vector3(0.2, 0.24, 0.16), Props.SOOT)
	for side: float in [-1.0, 1.0]:
		var droop := -0.35 if side > 0.0 else 0.1
		sculpt.box(Vector3(side * 0.4, 4.12 + droop * 0.4, 2.5), Vector3(0.62, 0.42, 0.12), Props.SOOT.lightened(0.05), Basis(Vector3.BACK, side * droop))


## Head parts turn about the neck: skull, rim, moustache and hat.
static func _hat(sculpt: Kit.Sculpt) -> void:
	var tilt := Basis(Vector3.RIGHT, 0.16)
	var middle := Vector3(0, 0.35, 0.0)
	sculpt.ball(middle, 0.98, Props.BONE.darkened(0.45), Color.TRANSPARENT, 14, 8)
	var forward := tilt * Basis(Vector3.RIGHT, PI * 0.5)
	var rim := middle + Vector3(0, 0, 0.84)
	sculpt.tube(rim, 1.0, 1.12, 0.3, Props.IRON, 20, forward)
	for bolt in 10:
		var turn := Basis(tilt.z, TAU * bolt / 10.0)
		sculpt.ball(rim + turn * (tilt * Vector3(0, 1.05, 0.14)), 0.06, Props.STEEL, Color.TRANSPARENT, 6, 3)
	# The moustache is the one part of the old face they kept.
	for side: float in [-1.0, 1.0]:
		var last := Vector3(0, -0.26, 1.2)
		for step in range(1, 7):
			var t := step / 6.0
			var next := Vector3(side * (0.15 + t * 0.98), -0.26 - sin(t * PI) * 0.2 + t * t * 0.34, 1.2 - t * 0.16)
			_limb(sculpt, last, next, 0.15 * (1.0 - t * 0.6), 0.15 * (1.0 - t * 0.72), Props.SOOT)
			last = next
		sculpt.ball(Vector3(side * 1.02, 0.35, 0.0), 0.2, Props.IRON, Color.TRANSPARENT, 8, 4)
	var crown := Basis(Vector3.BACK, -0.13) * Basis(Vector3.RIGHT, 0.06)
	var brim := middle + Vector3(0.05, 0.9, 0.12)
	sculpt.tube(brim, 1.5, 1.42, 0.12, Props.SOOT.lightened(0.05), 20, crown)
	sculpt.tube(brim + crown * Vector3(0, 0.22, 0), 0.95, 0.93, 0.36, COAT, 18, crown)
	sculpt.tube(brim + crown * Vector3(0, 0.98, 0), 0.92, 1.08, 1.2, Props.SOOT.lightened(0.07), 18, crown)
	sculpt.tube(brim + crown * Vector3(0, 1.6, 0), 1.1, 1.02, 0.08, Props.CHAR, 18, crown)
	# A tear in the crown, with the frame showing.
	for stave in 3: sculpt.box(brim + crown * Vector3(0.5 + stave * 0.16, 1.1, 0.86 - stave * 0.13), Vector3(0.07, 0.7 - stave * 0.12, 0.06), Props.STEEL, crown)


static func _on_ring(ring: Array, angle: float) -> Vector3:
	return Vector3(cos(angle) * float(ring[2]), float(ring[0]), float(ring[1]) + sin(angle) * float(ring[3]))


static func _limb(sculpt: Kit.Sculpt, from: Vector3, to: Vector3, start: float, end: float, paint: Color) -> void:
	sculpt.tube((from + to) * 0.5, start, end, from.distance_to(to), paint, 10, ColdKit._along(to - from))


static func _disc(radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 24
	for side in SIDES:
		for angle: float in [-1.0, TAU * (side + 1) / SIDES, TAU * side / SIDES]:
			var rim := Vector2.ZERO if angle < 0.0 else Vector2(cos(angle), sin(angle))
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(0.5 + rim.x * 0.5, 0.5 - rim.y * 0.5))
			tool.add_vertex(Vector3(rim.x, rim.y, 0) * radius)
	return tool.commit()


func _mesh(sculpt: Kit.Sculpt, at: Vector3, material: Material, label: String) -> MeshInstance3D:
	return _mesh_of(sculpt.mesh(), at, material, label)


func _mesh_of(mesh: Mesh, at: Vector3, material: Material, label: String) -> MeshInstance3D:
	var made: MeshInstance3D = world._mesh(mesh, at, material)
	made.name = label
	return made
