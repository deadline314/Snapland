extends RefCounted
## Furniture of the studio that makes the park's livestream: lamps, cameras, desks
## and the raw backs of things that are only painted in front. Every builder draws
## into shared batches; whatever moves on its own is a mesh the caller places.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Rig := preload("res://game/world/circus_props.gd")

const BLACK := Color("#15181c")
const IRON := Color("#2c3238")
const STEEL := Color("#59626a")
const CHROMA := Color("#2457c9")
const CHROMA_DIM := Color("#1b3c86")
const TUNGSTEN := Color("#ffb15e")
const TALLY := Color("#ff3b2c")
const PHOSPHOR := Color("#b9d6ee")
const PLY := Color("#9a7a52")
const TIMBER := Color("#7b6042")
const PAPER := Color("#cfc9b8")


## Par lamp on a yoke; `aim` points out of the lens. Returns the middle of the lens.
static func par_can(cold: ColdKit, at: Vector3, aim: Vector3, size := 0.36, color := TUNGSTEN) -> Vector3:
	var turn := ColdKit._along(-aim)
	var lens := at + aim.normalized() * size * 0.62
	cold.kit.detail.tube(at, size * 0.56, size * 0.42, size * 1.2, BLACK.lightened(0.04), 9, turn)
	cold.kit.detail.box(at + Vector3(0, size * 0.72, 0), Vector3(size * 1.2, 0.05, 0.05), IRON)
	cold.led(lens, Vector3(size * 0.78, 0.03, size * 0.78), color, turn)
	return lens


## Raking timbers and sandbags that hold up a painted front. `width` along local X,
## the paint faces local +Z.
static func braces(sculpt: Kit.Sculpt, frame: Transform3D, width: float, height: float, skip := Vector2.INF) -> void:
	var bays := maxi(1, roundi(width / 1.15))
	for index in bays + 1:
		var x := -width * 0.5 + width * float(index) / bays
		if skip.is_finite() and absf(x - skip.x) < skip.y: continue
		Rig.line(sculpt, frame * Vector3(x, 0, -0.08), frame * Vector3(x, height, -0.08), TIMBER, 0.09)
		Rig.line(sculpt, frame * Vector3(x, height * 0.74, -0.1), frame * Vector3(x, 0.05, -1.05), TIMBER.darkened(0.12), 0.08)
		Rig.line(sculpt, frame * Vector3(x, 0.05, -0.1), frame * Vector3(x, 0.05, -1.1), TIMBER.darkened(0.2), 0.08)
		sculpt.ball(frame * Vector3(x, 0.14, -1.0), 0.24, Color("#5f5646"), Color.TRANSPARENT, 7, 3, 0.55)
	for rail: float in [0.12, 0.52, 0.97]:
		if skip.is_finite() and rail < 0.6: continue
		Rig.line(sculpt, frame * Vector3(-width * 0.5, height * rail, -0.1), frame * Vector3(width * 0.5, height * rail, -0.1), TIMBER.lightened(0.05), 0.08)


## Control desk with a bank of screens facing whoever sits south of it. `width`
## along X. The glass goes to `monitors`; `shows` picks a feed for each screen.
static func desk(cold: ColdKit, monitors: Object, at: Vector3, width: float, seed_index: int) -> void:
	var trim := cold.kit.detail
	cold.slab("panel", at + Vector3(0, 0.36, -0.16), Vector3(width, 0.72, 0.42), IRON.lightened(0.06))
	trim.box(at + Vector3(0, 0.76, 0.0), Vector3(width + 0.06, 0.07, 0.74), BLACK.lightened(0.06), Basis(Vector3.RIGHT, 0.10))
	trim.box(at + Vector3(0, 0.75, 0.37), Vector3(width + 0.06, 0.05, 0.05), STEEL)
	var panes := maxi(2, roundi(width / 0.82))
	for index in panes:
		var x := -width * 0.5 + (index + 0.5) * width / panes
		var turn := Basis(Vector3.UP, -x * 0.03) * Basis(Vector3.RIGHT, -0.12)
		var center := at + Vector3(x, 1.14, -0.2)
		trim.box(center, Vector3(0.74, 0.58, 0.24), BLACK.lightened(0.03), turn)
		trim.box(center + Vector3(0, -0.34, 0), Vector3(0.2, 0.12, 0.16), BLACK)
		var dead := (index * 7 + seed_index * 5) % 9 == 4
		var warm := (index * 3 + seed_index) % 5 == 1
		monitors.pane(center + turn * Vector3(0, 0.01, 0.13), Vector2(0.64, 0.46), turn, IRON if dead else (TUNGSTEN.darkened(0.1) if warm else PHOSPHOR), 0.9 if dead else fposmod(0.21 * index + 0.37 * seed_index, 0.8))
		# Faders and keys, one lit in each bay.
		for key in 5:
			trim.box(at + Vector3(x - 0.26 + key * 0.13, 0.82, 0.14 + 0.05 * float((key + index) % 3)), Vector3(0.05, 0.05, 0.09), STEEL if key % 2 == 0 else PAPER.darkened(0.3))
		cold.led(at + Vector3(x + 0.24, 0.815, 0.29), Vector3(0.08, 0.03, 0.06), TALLY if (index + seed_index) % 4 == 0 else PHOSPHOR.darkened(0.3))


## Office chair turned a little away from its desk, as someone left it.
static func chair_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.22, 0), 0.03, 0.03, 0.36, STEEL, 6)
	sculpt.box(Vector3(0, 0.44, 0), Vector3(0.46, 0.09, 0.44), BLACK.lightened(0.10))
	sculpt.box(Vector3(0, 0.80, 0.22), Vector3(0.44, 0.5, 0.07), BLACK.lightened(0.14), Basis(Vector3.RIGHT, -0.12))
	sculpt.box(Vector3(0, 0.80, 0.262), Vector3(0.3, 0.05, 0.02), CHROMA_DIM, Basis(Vector3.RIGHT, -0.12))
	for leg in 5:
		var out := Basis(Vector3.UP, TAU * leg / 5.0)
		sculpt.box(out * Vector3(0.14, 0.05, 0), Vector3(0.28, 0.05, 0.05), STEEL.darkened(0.3), out)
	for arm: float in [-1.0, 1.0]: sculpt.box(Vector3(arm * 0.26, 0.6, 0.02), Vector3(0.05, 0.05, 0.3), STEEL.darkened(0.2))
	return sculpt.mesh()


## Studio camera on a pedestal: this is the post, `camera_mesh` is the part that turns.
static func pedestal(sculpt: Kit.Sculpt, at: Vector3) -> Vector3:
	sculpt.tube(at + Vector3(0, 0.08, 0), 0.42, 0.42, 0.10, IRON, 12)
	for wheel in 3:
		var out := Basis(Vector3.UP, TAU * wheel / 3.0) * Vector3(0.36, 0, 0)
		sculpt.ball(at + out + Vector3(0, 0.07, 0), 0.09, BLACK, Color.TRANSPARENT, 6, 3)
	sculpt.tube(at + Vector3(0, 0.58, 0), 0.13, 0.17, 0.92, STEEL, 9)
	sculpt.tube(at + Vector3(0, 0.98, 0), 0.36, 0.36, 0.045, BLACK.lightened(0.1), 14)
	return at + Vector3(0, 1.34, 0)


## Broadcast camera looking along local +Z, hood out, viewfinder up.
static func camera_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var ahead := Basis(Vector3.RIGHT, PI * 0.5)
	sculpt.box(Vector3(0, 0, -0.06), Vector3(0.42, 0.44, 0.74), IRON.lightened(0.10))
	sculpt.box(Vector3(0, 0.03, -0.06), Vector3(0.44, 0.12, 0.64), CHROMA_DIM)
	sculpt.tube(Vector3(0, 0, 0.44), 0.17, 0.2, 0.34, BLACK, 12, ahead)
	sculpt.tube(Vector3(0, 0, 0.615), 0.14, 0.14, 0.01, Color("#6f93b4"), 12, ahead)
	sculpt.box(Vector3(0, 0.15, 0.62), Vector3(0.5, 0.03, 0.34), BLACK, Basis(Vector3.RIGHT, 0.2))
	for side: float in [-1.0, 1.0]: sculpt.box(Vector3(side * 0.24, 0.02, 0.62), Vector3(0.03, 0.34, 0.3), BLACK)
	sculpt.box(Vector3(0, 0.36, -0.28), Vector3(0.3, 0.24, 0.3), BLACK.lightened(0.05), Basis(Vector3.RIGHT, -0.2))
	sculpt.box(Vector3(0, -0.28, -0.05), Vector3(0.3, 0.12, 0.3), STEEL)
	for side: float in [-1.0, 1.0]: Rig.line(sculpt, Vector3(side * 0.16, -0.28, -0.2), Vector3(side * 0.3, -0.44, -0.62), STEEL, 0.04)
	return sculpt.mesh()


## Tungsten lamp on a stand, barn doors open; `yaw` aims it. Returns the lens.
static func fresnel(cold: ColdKit, at: Vector3, yaw: float, height := 1.8, tilt := 0.25) -> Vector3:
	var trim := cold.kit.detail
	var turn := Basis(Vector3.UP, yaw)
	for leg in 3:
		var out := Basis(Vector3.UP, TAU * leg / 3.0 + yaw) * Vector3(0.42, 0, 0)
		Rig.line(trim, at + out, at + Vector3(0, 0.62, 0), STEEL, 0.045)
	trim.tube(at + Vector3(0, height * 0.5 + 0.1, 0), 0.03, 0.035, height - 0.2, STEEL, 6)
	var aim := turn * Basis(Vector3.RIGHT, tilt)
	var head := at + Vector3(0, height, 0)
	trim.tube(head, 0.23, 0.26, 0.38, BLACK.lightened(0.05), 11, aim * Basis(Vector3.RIGHT, PI * 0.5))
	trim.box(head + aim * Vector3(0, 0.27, -0.03), Vector3(0.3, 0.04, 0.2), IRON, aim)
	cold.led(head + aim * Vector3(0, 0, 0.2), Vector3(0.36, 0.36, 0.03), TUNGSTEN, aim)
	for side: float in [-1.0, 1.0]:
		trim.box(head + aim * Vector3(side * 0.31, 0, 0.3), Vector3(0.03, 0.42, 0.26), BLACK, aim * Basis(Vector3.UP, side * 0.55))
		trim.box(head + aim * Vector3(0, side * 0.31, 0.3), Vector3(0.42, 0.03, 0.26), BLACK, aim * Basis(Vector3.RIGHT, -side * 0.55))
	cold.kit.contact(at, 1.1, 1.0)
	return head + aim * Vector3(0, 0, 0.24)


## Wheeled flight case with corner balls and a stencilled number.
static func flight_case(cold: ColdKit, at: Vector3, size: Vector3, yaw := 0.0, paint := IRON) -> void:
	var turn := Basis(Vector3.UP, yaw)
	cold.slab("panel", at + Vector3(0, size.y * 0.5 + 0.1, 0), size, paint, yaw)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var corner := turn * Vector3(x * size.x, 0, z * size.z)
			cold.kit.detail.box(at + corner + Vector3(0, size.y * 0.5 + 0.1, 0), Vector3(0.07, size.y + 0.03, 0.07), STEEL, turn)
			cold.kit.detail.ball(at + corner * 0.8 + Vector3(0, 0.06, 0), 0.06, BLACK, Color.TRANSPARENT, 5, 3)
	cold.kit.detail.box(at + turn * Vector3(0, size.y * 0.62 + 0.1, 0), Vector3(size.x + 0.03, 0.05, size.z + 0.03), STEEL, turn)
	cold.kit.contact(at, size.x * 1.35, size.z * 1.4, turn)


## Folding chair with a cloth back, seen from any side.
static func canvas_chair(sculpt: Kit.Sculpt, at: Vector3, yaw: float) -> void:
	sculpt.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	for side: float in [-1.0, 1.0]:
		Rig.line(sculpt, Vector3(side * 0.27, 0, 0.2), Vector3(side * 0.27, 0.5, -0.2), TIMBER, 0.05)
		Rig.line(sculpt, Vector3(side * 0.27, 0, -0.2), Vector3(side * 0.27, 0.5, 0.2), TIMBER, 0.05)
		Rig.line(sculpt, Vector3(side * 0.27, 0.48, -0.22), Vector3(side * 0.27, 1.05, -0.26), TIMBER, 0.05)
		sculpt.box(Vector3(side * 0.28, 0.7, 0.0), Vector3(0.07, 0.04, 0.46), TIMBER)
	sculpt.box(Vector3(0, 0.49, 0), Vector3(0.54, 0.04, 0.42), CHROMA_DIM)
	sculpt.box(Vector3(0, 0.92, -0.25), Vector3(0.58, 0.26, 0.035), CHROMA_DIM)
	sculpt.box(Vector3(0, 0.92, -0.228), Vector3(0.3, 0.06, 0.012), PAPER)
	sculpt.box(Vector3(0, 0.92, -0.272), Vector3(0.3, 0.06, 0.012), PAPER)
	sculpt.frame = Transform3D.IDENTITY


## Coil of cable left on the floor.
static func coil(sculpt: Kit.Sculpt, at: Vector3, radius := 0.32, paint := BLACK) -> void:
	for turn in 3:
		Rig.ring(sculpt, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0.03 * (turn - 1), 0.04 + turn * 0.045, 0.02 * turn)), radius - turn * 0.03, paint.lightened(0.05 * turn), 0.05, 12)


## The plaza at one to forty, on a table: arch, fountain, stalls, and a red figure
## glued where the visitor stands. The wheel behind it is a separate mesh.
static func model_plaza(cold: ColdKit, at: Vector3) -> void:
	var trim := cold.kit.detail
	cold.slab("planks", at + Vector3(0, 0.8, 0), Vector3(1.9, 0.1, 1.3), PLY)
	for x: float in [-0.85, 0.85]:
		for z: float in [-0.55, 0.55]: trim.box(at + Vector3(x, 0.38, z), Vector3(0.08, 0.76, 0.08), TIMBER)
	var top := at + Vector3(0, 0.85, 0)
	trim.box(top + Vector3(0, 0.015, 0), Vector3(1.74, 0.03, 1.14), Color("#5c7a5a"))
	trim.box(top + Vector3(0, 0.035, 0.08), Vector3(1.0, 0.02, 0.86), Color("#cbb98f"))
	trim.box(top + Vector3(0, 0.035, -0.42), Vector3(0.24, 0.02, 0.28), Color("#cbb98f"))
	# Fountain, four stalls, the gate and its wall of light.
	trim.tube(top + Vector3(0, 0.07, 0.06), 0.16, 0.18, 0.07, Color("#d6d8d0"), 12)
	trim.tube(top + Vector3(0, 0.108, 0.06), 0.13, 0.13, 0.01, Color("#3f86a6"), 12)
	for stall: Array in [[-0.5, -0.12], [-0.56, 0.32], [0.56, 0.3], [0.6, -0.1]]:
		trim.box(top + Vector3(float(stall[0]), 0.1, float(stall[1])), Vector3(0.24, 0.14, 0.18), Color("#d6d8d0"))
		trim.box(top + Vector3(float(stall[0]), 0.18, float(stall[1])), Vector3(0.28, 0.03, 0.22), Color("#1f3547"))
	for side: float in [-1.0, 1.0]: trim.box(top + Vector3(side * 0.24, 0.16, -0.36), Vector3(0.06, 0.28, 0.07), Color("#d6d8d0"))
	trim.box(top + Vector3(0, 0.33, -0.36), Vector3(0.56, 0.13, 0.08), Color("#1f3547"))
	cold.led(top + Vector3(0, 0.33, -0.315), Vector3(0.46, 0.09, 0.012), Color("#ffd08a"))
	# People at this size are rice grains of paint; one is red and stands alone.
	for person in 16:
		var angle := person * 2.4
		var spot := top + Vector3(cos(angle) * (0.26 + 0.013 * person), 0.08, 0.1 + sin(angle) * (0.2 + 0.008 * person))
		trim.box(spot, Vector3(0.024, 0.075, 0.02), PAPER if person % 3 != 0 else Color("#7f97a8"))
	trim.box(top + Vector3(0.02, 0.095, 0.44), Vector3(0.034, 0.10, 0.03), TALLY)
	for tree in 7:
		var x := -0.78 + tree * 0.26
		trim.ball(top + Vector3(x, 0.10, -0.5 + 0.03 * float(tree % 2)), 0.075, Color("#48684b"), Color.TRANSPARENT, 6, 4)
	cold.kit.contact(at, 2.3, 1.7)


static func model_wheel_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	Rig.ring(sculpt, Transform3D.IDENTITY, 0.32, Color("#d6d8d0"), 0.028, 18)
	for spoke in 4: Rig.line(sculpt, Basis(Vector3.BACK, PI * spoke / 4.0) * Vector3(-0.32, 0, 0), Basis(Vector3.BACK, PI * spoke / 4.0) * Vector3(0.32, 0, 0), Color("#8f989d"), 0.016)
	for car in 8: sculpt.box(Basis(Vector3.BACK, TAU * car / 8.0) * Vector3(0.32, 0, 0), Vector3(0.07, 0.06, 0.07), [Color("#b5493f"), Color("#3a68a8"), Color("#c9a24a")][car % 3])
	return sculpt.mesh()


## Drum fan as tall as a person; returns the hub, where the blades go.
static func wind_machine(cold: ColdKit, at: Vector3, yaw: float) -> Transform3D:
	var frame := Transform3D(Basis(Vector3.UP, yaw), at)
	var trim := cold.kit.detail
	trim.box(at + Vector3(0, 0.12, 0), Vector3(1.1, 0.16, 0.8), IRON, frame.basis)
	for side: float in [-1.0, 1.0]: Rig.line(trim, frame * Vector3(side * 0.5, 0.15, 0), frame * Vector3(side * 0.62, 0.95, 0), STEEL, 0.08)
	var hub := frame * Vector3(0, 0.95, 0)
	for depth: float in [-0.16, 0.16]: Rig.ring(trim, Transform3D(frame.basis, hub + frame.basis.z * depth), 0.66, IRON.lightened(0.1), 0.08, 18)
	for bar in 8:
		var out := Basis(Vector3.BACK, TAU * bar / 8.0)
		Rig.line(trim, hub + frame.basis * (out * Vector3(0.66, 0, -0.18)), hub + frame.basis * (out * Vector3(0.1, 0, -0.22)), STEEL.darkened(0.2), 0.03)
	cold.kit.contact(at, 1.5, 1.2)
	return Transform3D(frame.basis, hub)


static func fan_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for blade in 5:
		var turn := Basis(Vector3.BACK, TAU * blade / 5.0)
		sculpt.box(turn * Vector3(0, 0.34, 0), Vector3(0.24, 0.5, 0.03), STEEL, turn * Basis(Vector3.UP, 0.55))
	sculpt.tube(Vector3.ZERO, 0.12, 0.12, 0.2, BLACK, 9, Basis(Vector3.RIGHT, PI * 0.5))
	return sculpt.mesh()


## Dish on a footing in the water, pointed at a sky that is not painted.
static func dish(cold: ColdKit, at: Vector3, radius: float, yaw: float) -> void:
	var trim := cold.kit.detail
	cold.slab("concrete", at + Vector3(0, 0.0, 0), Vector3(1.6, 1.0, 1.6), Color("#5f6468"))
	trim.tube(at + Vector3(0, 1.3, 0), 0.16, 0.24, 1.7, IRON, 9)
	var aim := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.75)
	var middle := at + Vector3(0, 2.4, 0)
	const RINGS := 4
	const SIDES := 16
	for ring in RINGS:
		for side in SIDES:
			var a := TAU * side / SIDES
			var b := TAU * (side + 1) / SIDES
			var near := radius * ring / RINGS
			var far := radius * (ring + 1) / RINGS
			var corner := func(angle: float, reach: float) -> Vector3: return middle + aim * Vector3(cos(angle) * reach, reach * reach * 0.22 / radius, sin(angle) * reach)
			var paint := Color("#8f979b").darkened(0.08 * float((ring + side) % 3))
			trim.quad(corner.call(a, near), corner.call(a, far), corner.call(b, far), corner.call(b, near), paint)
			trim.quad(corner.call(b, near), corner.call(b, far), corner.call(a, far), corner.call(a, near), paint.darkened(0.35))
	for leg in 3: Rig.line(trim, middle + aim * (Basis(Vector3.UP, TAU * leg / 3.0) * Vector3(radius * 0.8, radius * 0.16, 0)), middle + aim * Vector3(0, radius * 0.72, 0), STEEL, 0.05)
	trim.box(middle + aim * Vector3(0, radius * 0.72, 0), Vector3(0.24, 0.24, 0.24), BLACK, aim)
	cold.led(middle + aim * Vector3(0, radius * 0.72 + 0.14, 0), Vector3(0.09, 0.09, 0.09), TALLY)
