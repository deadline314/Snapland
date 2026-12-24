extends RefCounted
## Machines, scrap and unfinished mascots of the wind-up works. Textured masses go
## through the region's ColdKit; bespoke trim merges into the scenery kit's detail
## mesh, and the few parts that move come back as their own meshes.
##
## A mascot body here is moulded vinyl over a steel armature. Hollow, never wet:
## where something is missing you see rod, spring or an empty socket.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const CONCRETE := Color("#cfcabf")
const ASH := Color("#9b978c")
const GREASE := Color("#6f5b47")
const STEEL := Color("#757b7d")
const IRON := Color("#4a4d4e")
const INK := Color("#23211f")
const RUST := Color("#7c452a")
const HAZARD := Color("#f3b21a")
const EMBER := Color("#ff7a28")
const EYE := Color("#ffc531")
## Moulded skins, before the paint shop: bone, flesh-pink primer and dead blue.
const VINYL: Array[Color] = [Color("#cbbfae"), Color("#b9988c"), Color("#8b989c"), Color("#b3a477")]
const FACING := Basis(Vector3.RIGHT, PI * 0.5)
const ACROSS := Basis(Vector3.BACK, PI * 0.5)
## Pitch radius of a gear is teeth * GEAR_MODULE / 2, so gears of any size mesh.
const GEAR_MODULE := 0.125


# --- Clockwork ----------------------------------------------------------------------

static func gear_mesh(teeth: int) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var pitch := float(teeth) * GEAR_MODULE * 0.5
	sculpt.tube(Vector3.ZERO, pitch - 0.07, pitch - 0.07, 0.1, Color(0.9, 0.9, 0.9), teeth * 2, FACING)
	for tooth in teeth:
		var turn := Basis(Vector3.BACK, TAU * float(tooth) / float(teeth))
		sculpt.box(turn * Vector3(pitch, 0, 0), Vector3(0.2, 0.17, 0.1), Color(0.78, 0.78, 0.78), turn)
	var holes := 4 if teeth < 12 else 6
	for hole in holes:
		var turn := Basis(Vector3.BACK, TAU * (float(hole) + 0.5) / float(holes))
		sculpt.tube(turn * Vector3(pitch * 0.56, 0, 0.051), pitch * 0.15, pitch * 0.15, 0.006, Color(0.2, 0.19, 0.18), 8, FACING)
	sculpt.tube(Vector3(0, 0, 0.065), pitch * 0.26, pitch * 0.22, 0.05, Color(0.62, 0.62, 0.62), 10, FACING)
	sculpt.tube(Vector3(0, 0, 0.1), 0.05, 0.05, 0.04, Color(0.3, 0.3, 0.3), 6, FACING)
	return sculpt.mesh()


## The key every mascot carries in its back.
static func key_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0, 0.1), 0.045, 0.045, 0.24, RUST, 6, FACING)
	for side: float in [-1.0, 1.0]:
		sculpt.tube(Vector3(side * 0.2, 0, 0.2), 0.17, 0.17, 0.05, Color("#a07a3a"), 10, FACING)
		sculpt.tube(Vector3(side * 0.2, 0, 0.228), 0.08, 0.08, 0.006, INK, 8, FACING)
	sculpt.box(Vector3(0, 0, 0.2), Vector3(0.14, 0.1, 0.05), Color("#b48a44"))
	return sculpt.mesh()


static func hand_mesh(length: float, width: float, paint: Color) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3(0, length * 0.42, 0), Vector3(width, length * 1.08, 0.03), paint)
	sculpt.tri(Vector3(-width, length * 0.94, 0.015), Vector3(0, length * 1.12, 0.015), Vector3(width, length * 0.94, 0.015), paint)
	return sculpt.mesh()


## Pendulum weighted with a mascot's head instead of a bob; pivots at its origin.
static func pendulum_mesh(length: float) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3(0, -length * 0.5, 0), Vector3(0.045, length, 0.03), STEEL)
	face(sculpt, Vector3(0, -length, 0.0), 0.21, 1, 0)
	return sculpt.mesh()


# --- Mascots ---------------------------------------------------------------------------

## A mascot's head around `at`. `kind` 0 rabbit, 1 bear, 2 clown. `eyes` counts the
## eyes that are fitted; the rest are dark sockets.
static func face(sculpt: Kit.Sculpt, at: Vector3, size: float, kind: int, eyes := 1, turn := Basis.IDENTITY, skin := Color.TRANSPARENT) -> void:
	var paint: Color = VINYL[kind % VINYL.size()] if skin == Color.TRANSPARENT else skin
	var pale := paint.lightened(0.25)
	var part := func(spot: Vector3, radius: float, color: Color, squash := 1.0, sides := 8, rings := 4) -> void:
		sculpt.ball(at + turn * (spot * size), radius * size, color, Color.TRANSPARENT, sides, rings, squash)
	part.call(Vector3.ZERO, 1.0, paint, 0.92, 14, 7)
	match kind % 3:
		0:
			for side: float in [-1.0, 1.0]:
				var lean := turn * Basis(Vector3.BACK, side * (-0.14 if side < 0.0 else -0.5))
				sculpt.tube(at + turn * (Vector3(side * 0.42, 1.3, -0.05) * size), 0.2 * size, 0.13 * size, 1.1 * size, paint.darkened(0.06), 9, lean)
				sculpt.box(at + turn * (Vector3(side * 0.42, 1.28, 0.12) * size), Vector3(0.17, 0.8, 0.05) * size, VINYL[1], lean)
		1:
			for side: float in [-1.0, 1.0]:
				part.call(Vector3(side * 0.72, 0.68, -0.08), 0.34, paint.darkened(0.08))
				part.call(Vector3(side * 0.74, 0.68, 0.14), 0.2, GREASE)
		2:
			for side: float in [-1.0, 1.0]:
				for tuft in 3: part.call(Vector3(side * (0.8 + 0.08 * tuft), 0.34 - 0.3 * tuft, -0.16), 0.3, RUST.lightened(0.06 * tuft))
			sculpt.tube(at + turn * (Vector3(0, 1.15, -0.05) * size), 0.42 * size, 0.05 * size, 0.8 * size, IRON, 10, turn)
	part.call(Vector3(0, -0.24, 0.66), 0.44, pale, 0.72, 10, 5)
	part.call(Vector3(0, 0.0, 1.03), 0.13, INK if kind % 3 != 2 else RUST, 0.85, 8, 4)
	for side in 2:
		var x := -0.36 if side == 0 else 0.36
		part.call(Vector3(x, 0.24, 0.72), 0.22, INK, 1.0, 10, 5)
		if side < eyes:
			part.call(Vector3(x, 0.24, 0.8), 0.19, CONCRETE.lightened(0.4), 1.0, 10, 5)
			part.call(Vector3(x + 0.02, 0.23, 0.95), 0.08, INK, 1.0, 8, 4)
	# The painted smile and the seam where the two halves of the mould met.
	for step in 7:
		var angle := lerpf(-0.95, 0.95, step / 6.0)
		sculpt.box(at + turn * (Vector3(sin(angle) * 0.36, -0.26 - cos(angle) * 0.14, 1.06 - absf(sin(angle)) * 0.16) * size), Vector3(0.12, 0.045, 0.04) * size, INK, turn * Basis(Vector3.BACK, angle * 0.75))
	sculpt.box(at + turn * (Vector3(0, 0.72, 0.6) * size), Vector3(0.025, 0.5, 0.025) * size, paint.darkened(0.35), turn * Basis(Vector3.RIGHT, -0.75))


## Torso and limbs under a head, hung from the origin (which is the hook's eye).
## About 1.9 m from hook to toe. `kind` picks the animal and what is missing.
static func hanging_mesh(kind: int) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var skin: Color = VINYL[kind % VINYL.size()]
	# Trolley, chain and hook.
	sculpt.box(Vector3(0, 0.0, 0), Vector3(0.3, 0.16, 0.12), HAZARD.darkened(0.35))
	for wheel: float in [-0.1, 0.1]: sculpt.tube(Vector3(wheel, 0.1, 0), 0.06, 0.06, 0.16, INK, 8, FACING)
	for link in 4: sculpt.box(Vector3(0, -0.13 - 0.1 * link, 0), Vector3(0.06 if link % 2 == 0 else 0.03, 0.1, 0.03 if link % 2 == 0 else 0.06), STEEL)
	sculpt.tube(Vector3(0.05, -0.55, 0), 0.025, 0.025, 0.2, STEEL, 6, Basis(Vector3.BACK, 0.5))
	# Armature through the neck: the hook holds the frame, not the shell.
	sculpt.tube(Vector3(0, -0.72, 0), 0.04, 0.04, 0.34, IRON, 6)
	var headed := kind != 1
	if headed: face(sculpt, Vector3(0, -0.98, 0.03), 0.3, kind, 1 if kind == 0 else 0, Basis(Vector3.RIGHT, 0.3))
	else:
		for rib in 3: sculpt.tube(Vector3(0, -0.86 - 0.09 * rib, 0), 0.1 - 0.02 * rib, 0.1 - 0.02 * rib, 0.03, STEEL, 9)
	# Shell in two halves, chest open on the ones that failed inspection.
	sculpt.ball(Vector3(0, -1.56, 0), 0.36, skin, Color.TRANSPARENT, 12, 7, 1.2)
	sculpt.ball(Vector3(0, -1.6, 0.13), 0.26, skin.lightened(0.18), Color.TRANSPARENT, 10, 5, 1.15)
	sculpt.box(Vector3(0, -1.56, 0.385), Vector3(0.2, 0.26, 0.02), INK)
	for spring in 3: sculpt.tube(Vector3(-0.05 + 0.05 * spring, -1.56, 0.4), 0.018, 0.018, 0.2, STEEL, 5)
	sculpt.tube(Vector3(0, -1.26, 0), 0.2, 0.15, 0.1, IRON, 10)
	for side: float in [-1.0, 1.0]:
		if not (kind == 2 and side > 0.0):
			var arm := Basis(Vector3.BACK, side * 0.16)
			sculpt.tube(Vector3(side * 0.42, -1.6, 0), 0.085, 0.1, 0.58, skin.darkened(0.06), 9, arm)
			sculpt.ball(Vector3(side * 0.47, -1.94, 0.02), 0.13, CONCRETE, Color.TRANSPARENT, 9, 5, 0.9)
		else:
			sculpt.tube(Vector3(side * 0.44, -1.42, 0), 0.025, 0.025, 0.3, STEEL, 5, Basis(Vector3.BACK, side * 0.3))
		if not (kind == 0 and side < 0.0):
			sculpt.tube(Vector3(side * 0.17, -2.1, 0), 0.12, 0.13, 0.5, skin.darkened(0.1), 9)
			sculpt.ball(Vector3(side * 0.17, -2.38, 0.08), 0.17, IRON, Color.TRANSPARENT, 9, 5, 0.65)
		else:
			sculpt.tube(Vector3(side * 0.17, -2.06, 0), 0.03, 0.03, 0.4, STEEL, 5)
			sculpt.box(Vector3(side * 0.17, -2.26, 0), Vector3(0.12, 0.04, 0.12), STEEL)
	# Paper tag with a stripe: passed or not.
	sculpt.box(Vector3(-0.3, -1.3, 0.24), Vector3(0.16, 0.22, 0.012), CONCRETE.lightened(0.2), Basis(Vector3.BACK, 0.2))
	sculpt.box(Vector3(-0.3, -1.34, 0.25), Vector3(0.13, 0.05, 0.012), HAZARD if kind == 0 else RUST, Basis(Vector3.BACK, 0.2))
	return sculpt.mesh()


## Finished head of one animal, one metre in radius, shared by every rack and heap.
static func heads(kit: Kit, kind: int) -> Kit.Batch:
	var key := "scrap-head%d" % (kind % 3)
	if kit._batches.has(key): return kit._batches[key]
	var sculpt := Kit.Sculpt.new()
	face(sculpt, Vector3.ZERO, 1.0, kind % 3, [1, 0, 2][kind % 3], Basis.IDENTITY, Color("#d8d3c8"))
	return kit.batch(key, sculpt.mesh(), kit.world._vertex_color_material("scenery-detail"))


## Loose arm (even) or leg (odd) about 0.9 m long, lying along its own Y.
static func limbs(kit: Kit, kind: int) -> Kit.Batch:
	var key := "scrap-limb%d" % (kind % 2)
	if kit._batches.has(key): return kit._batches[key]
	var sculpt := Kit.Sculpt.new()
	var skin := Color("#d8d3c8")
	sculpt.tube(Vector3.ZERO, 0.1, 0.12, 0.6, skin, 8)
	sculpt.tube(Vector3(0, 0.34, 0), 0.05, 0.05, 0.12, STEEL, 6)
	if kind % 2 == 0:
		sculpt.ball(Vector3(0, -0.4, 0), 0.16, CONCRETE.lightened(0.2), Color.TRANSPARENT, 8, 5, 0.85)
		sculpt.ball(Vector3(-0.14, -0.36, 0), 0.07, CONCRETE.lightened(0.2), Color.TRANSPARENT, 6, 4)
	else:
		sculpt.ball(Vector3(0, -0.36, 0.08), 0.18, IRON, Color.TRANSPARENT, 8, 5, 0.7)
	return kit.batch(key, sculpt.mesh(), kit.world._vertex_color_material("scenery-detail"))


## Pile of rejects: limbs and heads settled round a point.
static func reject_heap(kit: Kit, at: Vector3, spread: float, pieces: int, salt := 0.0) -> void:
	for index in pieces:
		var reach := spread * sqrt(float(index) / float(pieces))
		var angle := index * 2.4 + salt
		var spot := at + Vector3(cos(angle) * reach, 0.1 + (spread - reach) * 0.55, sin(angle) * reach * 0.8)
		var kind := index + int(salt)
		var skin: Color = VINYL[(kind * 3) % VINYL.size()].lightened(0.12 * (kind % 3))
		if index % 5 == 2:
			heads(kit, kind).add(spot + Vector3(0, 0.12, 0), Vector3.ONE * (0.3 + 0.08 * (index % 3)), Basis.from_euler(Vector3(-0.5 + sin(index * 3.0) * 0.4, sin(index * 1.3 + salt) * 1.3, sin(index * 2.0) * 0.8)), skin)
		else:
			limbs(kit, kind).add(spot, Vector3.ONE * (0.95 + 0.25 * sin(index * 1.1)), Basis.from_euler(Vector3(1.2 + sin(index * 1.7 + salt) * 0.7, index * 1.9 + salt, sin(index * 2.9) * 0.9)), skin)
	kit.contact(at, spread * 2.4, spread * 2.1)


## Cube of pressed bodies, strapped, with whatever would not fold sticking out.
static func bale(cold: ColdKit, at: Vector3, size: float, yaw: float, salt: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	cold.slab("plates", at + Vector3(0, size * 0.5, 0), Vector3(size, size, size), [GREASE.lightened(0.3), STEEL, RUST.lightened(0.25)][salt % 3], yaw)
	for strap: float in [-0.25, 0.25]:
		cold.kit.detail.box(at + turn * Vector3(strap * size, size * 0.5, 0), Vector3(0.05, size + 0.03, size + 0.03), INK, turn)
	for piece in 3:
		var side := turn * Vector3((piece - 1) * size * 0.3, size * (0.3 + 0.24 * piece), size * 0.5)
		limbs(cold.kit, salt + piece).add(at + side, Vector3.ONE * 0.8, turn * Basis.from_euler(Vector3(PI * 0.5 + 0.4 * sin(salt + piece), 0.5 * sin(salt * 2.0 + piece), 0)), VINYL[(salt + piece) % 4])
	cold.kit.contact(at, size * 1.4, size * 1.4, turn)


## The landmark: the first mascot's parade head, sunk to the cheek in the yard and
## tipped back. One eye still has power. `size` is its radius. Returns the lit
## eye's centre and the direction it looks.
static func colossus(cold: ColdKit, at: Vector3, size: float, turn: Basis) -> Transform3D:
	var kit := cold.kit
	var skin := Color("#cfc3b1")
	# Shell in courses, so rust and seams show on something this big.
	var shell: Array[Vector2] = []
	for step in 15:
		var angle := lerpf(-1.25, PI * 0.5, step / 14.0)
		shell.append(Vector2(cos(angle) * size, sin(angle) * size * 0.93))
	var dome: MeshInstance3D = cold.lathe("panel", at, shell, skin, 30)
	dome.name = "ColossusHead"
	dome.basis = turn
	var parts := Kit.Sculpt.new()
	for band in 3:
		var y := (-0.25 + 0.42 * band) * size
		var reach := sqrt(maxf(0.0, size * size - pow(y / 0.93, 2.0)))
		parts.tube(Vector3(0, y, 0), reach + 0.02, reach + 0.02, 0.05, GREASE, 30)
	for rib in 10:
		var angle := TAU * rib / 10.0
		for step in 5:
			var rise := lerpf(-0.3, 1.25, step / 4.0)
			var out := Vector3(cos(rise) * sin(angle), sin(rise) * 0.93, cos(rise) * cos(angle)) * (size + 0.01)
			parts.ball(out, 0.05, IRON, Color.TRANSPARENT, 5, 3)
	# Ears: one whole, one down to its frame.
	parts.ball(Vector3(-0.7, 0.72, -0.05) * size, 0.36 * size, skin.darkened(0.12), Color.TRANSPARENT, 14, 8, 0.95)
	parts.ball(Vector3(-0.74, 0.74, 0.18) * size, 0.21 * size, GREASE, Color.TRANSPARENT, 12, 6)
	for hoop in 3:
		for piece in 12:
			var spin := Basis(Vector3.UP, hoop * PI / 3.0) * Basis(Vector3.BACK, TAU * piece / 12.0)
			parts.box(Vector3(0.72, 0.74, -0.05) * size + spin * Vector3(0.34 * size, 0, 0), Vector3(0.07, 0.19 * size, 0.07), RUST, spin)
	# Muzzle, nose and a grin with the paint flaking off.
	parts.ball(Vector3(0, -0.12, 0.7) * size, 0.43 * size, skin.lightened(0.12), Color.TRANSPARENT, 18, 9, 0.72)
	parts.ball(Vector3(0, 0.12, 1.06) * size, 0.14 * size, INK, Color.TRANSPARENT, 12, 6, 0.8)
	for step in 13:
		var angle := lerpf(-1.0, 1.0, step / 12.0)
		if step in [4, 9]: continue
		parts.box(Vector3(sin(angle) * 0.38, -0.14 - cos(angle) * 0.13, 1.115 - absf(sin(angle)) * 0.17) * size, Vector3(0.085, 0.07, 0.05) * size, INK, Basis(Vector3.BACK, angle * 0.75))
		if step % 2 == 0: parts.box(Vector3(sin(angle) * 0.385, -0.125 - cos(angle) * 0.13, 1.13 - absf(sin(angle)) * 0.17) * size, Vector3(0.05, 0.045, 0.04) * size, CONCRETE, Basis(Vector3.BACK, angle * 0.75))
	# Left eye: powered. Right eye: cracked open, wires out.
	var lit := Vector3(-0.38, 0.32, 0.8) * size
	parts.tube(lit, 0.27 * size, 0.27 * size, 0.16 * size, IRON, 18, FACING)
	var dead := Vector3(0.38, 0.32, 0.8) * size
	parts.tube(dead, 0.27 * size, 0.27 * size, 0.16 * size, IRON, 18, FACING)
	parts.tube(dead + Vector3(0, 0, 0.05 * size), 0.21 * size, 0.21 * size, 0.12 * size, INK.darkened(0.4), 14, FACING)
	for wire in 4:
		parts.tube(dead + Vector3(-0.1 + 0.07 * wire, -0.22 - 0.04 * wire, 0.12) * size, 0.025, 0.025, (0.3 + 0.08 * wire) * size, [HAZARD.darkened(0.3), RUST, INK, STEEL][wire], 5, Basis(Vector3.BACK, 0.12 * (wire - 1.5)))
	for shard in 5:
		var spin := Basis(Vector3.BACK, 0.7 + shard * 1.25)
		parts.tri(dead + spin * Vector3(0.21, -0.04, 0.09) * size, dead + spin * Vector3(0.21, 0.06, 0.09) * size, dead + spin * Vector3(0.11, 0.0, 0.11) * size, CONCRETE)
	# Hatch in the forehead where the crew climbed in.
	parts.box(Vector3(0.05, 0.86, 0.5) * size, Vector3(0.3, 0.04, 0.3) * size, IRON, Basis(Vector3.RIGHT, 0.6))
	var trim: MeshInstance3D = kit.world._mesh(parts.mesh(), at, kit.world._vertex_color_material("scenery-detail"))
	trim.name = "ColossusFace"
	trim.basis = turn
	return Transform3D(turn, at + turn * (lit + Vector3(0, 0, 0.1 * size)))


# --- Things that turn and swing ------------------------------------------------------------

static func jack_lid_mesh(size: float) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3(0, 0.03, size * 0.5), Vector3(size + 0.08, 0.07, size + 0.08), IRON)
	for stripe in 5: sculpt.box(Vector3((stripe - 2) * size * 0.21, 0.068, size * 0.5), Vector3(size * 0.1, 0.012, size + 0.04), HAZARD, Basis(Vector3.UP, 0.4))
	return sculpt.mesh()


static func jack_spring_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for ring in 9:
		sculpt.tube(Vector3(0.02 * sin(ring * 1.9), (ring + 0.5) / 9.0, 0.02 * cos(ring * 1.9)), 0.13, 0.13, 0.05, STEEL if ring % 2 == 0 else INK, 10)
	return sculpt.mesh()


## What comes out of the crate: a finished head on a bare armature, arms out.
static func jack_head_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	face(sculpt, Vector3(0, 0.34, 0.02), 0.33, 2, 2, Basis(Vector3.RIGHT, -0.2), CONCRETE.lightened(0.1))
	sculpt.tube(Vector3(0, 0.02, 0), 0.17, 0.12, 0.12, HAZARD.darkened(0.2), 10)
	for side: float in [-1.0, 1.0]:
		sculpt.tube(Vector3(side * 0.26, 0.02, 0.06), 0.02, 0.02, 0.36, STEEL, 5, Basis(Vector3.BACK, side * 1.15))
		sculpt.ball(Vector3(side * 0.44, 0.1, 0.06), 0.1, CONCRETE, Color.TRANSPARENT, 8, 4)
	return sculpt.mesh()


## Balancing rotor left spinning on its point: a stack of worn discs.
static func top_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.12, 0), 0.02, 0.1, 0.24, STEEL, 10)
	sculpt.tube(Vector3(0, 0.34, 0), 0.16, 0.5, 0.2, IRON, 18)
	sculpt.tube(Vector3(0, 0.48, 0), 0.52, 0.52, 0.08, STEEL, 18)
	sculpt.tube(Vector3(0, 0.56, 0), 0.4, 0.34, 0.1, RUST, 16)
	sculpt.tube(Vector3(0, 0.72, 0), 0.06, 0.05, 0.3, STEEL, 8)
	for mark in 6:
		var turn := Basis(Vector3.UP, TAU * mark / 6.0)
		sculpt.box(turn * Vector3(0.42, 0.525, 0), Vector3(0.16, 0.012, 0.1), HAZARD if mark % 2 == 0 else INK, turn)
	return sculpt.mesh()


## Paint carousel: a mast with six arms, a body part drying on each.
static func rotor_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 1.5, 0), 0.16, 0.13, 3.0, IRON, 12)
	sculpt.tube(Vector3(0, 2.7, 0), 0.34, 0.34, 0.3, HAZARD.darkened(0.25), 12)
	for arm in 6:
		var turn := Basis(Vector3.UP, TAU * arm / 6.0)
		sculpt.box(turn * Vector3(1.0, 2.76, 0), Vector3(1.8, 0.1, 0.12), STEEL, turn)
		sculpt.box(turn * Vector3(0.6, 2.5, 0), Vector3(1.0, 0.06, 0.06), RUST, turn * Basis(Vector3.BACK, 0.5))
		sculpt.tube(turn * Vector3(1.8, 2.45, 0), 0.02, 0.02, 0.6, STEEL, 5)
		var hang := turn * Vector3(1.8, 1.9, 0)
		var out := turn * Basis(Vector3.UP, PI * 0.5)
		if arm % 2 == 0: face(sculpt, hang, 0.42, arm / 2, arm / 2, out)
		else:
			sculpt.ball(hang, 0.34, VINYL[(arm + 1) % 4], Color.TRANSPARENT, 12, 7, 1.2)
			sculpt.tube(hang + Vector3(0, 0.42, 0), 0.15, 0.12, 0.1, IRON, 9)
	return sculpt.mesh()


## Crane hook on its cable, with a head still in the sling; pivots at the origin.
static func crane_hook_mesh(length: float, kind: int) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, -length * 0.5, 0), 0.03, 0.03, length, INK, 6)
	sculpt.box(Vector3(0, -length, 0), Vector3(0.34, 0.4, 0.22), HAZARD.darkened(0.12))
	for stripe in 2: sculpt.box(Vector3(-0.08 + 0.16 * stripe, -length, 0.112), Vector3(0.07, 0.4, 0.01), INK, Basis(Vector3.BACK, 0.4))
	sculpt.tube(Vector3(0, -length - 0.3, 0), 0.045, 0.045, 0.24, STEEL, 7)
	for side: float in [-1.0, 1.0]: sculpt.tube(Vector3(side * 0.24, -length - 0.62, 0), 0.02, 0.02, 0.7, INK, 4, Basis(Vector3.BACK, side * 0.7))
	face(sculpt, Vector3(0, -length - 1.2, 0), 0.58, kind, 0, Basis(Vector3.RIGHT, -0.25))
	return sculpt.mesh()


## Four-bladed extractor fan, one metre across, turning in the XY plane.
static func fan_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for blade in 4:
		var turn := Basis(Vector3.BACK, TAU * blade / 4.0)
		sculpt.box(turn * Vector3(0.27, 0, 0), Vector3(0.44, 0.24, 0.03), STEEL if blade % 2 == 0 else ASH, turn * Basis(Vector3.RIGHT, 0.55))
	sculpt.tube(Vector3(0, 0, 0.02), 0.1, 0.08, 0.12, INK, 10, FACING)
	return sculpt.mesh()


## The guard round a fan. Drawn into the static trim.
static func fan_cage(cold: ColdKit, at: Vector3, radius: float, post_height := 0.0) -> void:
	var detail := cold.kit.detail
	for piece in 16:
		var turn := Basis(Vector3.BACK, TAU * piece / 16.0)
		detail.box(at + turn * Vector3(0, radius, -0.06), Vector3(radius * 0.41, 0.09, 0.3), IRON, turn)
	detail.box(at + Vector3(0, 0, -0.2), Vector3(radius * 1.9, radius * 1.9, 0.02), INK)
	for bar in 3: detail.box(at + Vector3(0, 0, 0.1), Vector3(radius * 2.0, 0.035, 0.03), STEEL, Basis(Vector3.BACK, bar * PI / 3.0))
	if post_height > 0.0:
		for side: float in [-1.0, 1.0]: detail.box(at + Vector3(side * radius * 0.7, -radius * 0.5 - post_height * 0.5, -0.06), Vector3(0.1, post_height + radius, 0.1), STEEL)


# --- Machines -------------------------------------------------------------------------------

## Four-post stamping press straddling a belt that runs along Z. The ram is
## separate. Returns the ram's rest position.
static func press(cold: ColdKit, at: Vector3, number: String) -> Vector3:
	var detail := cold.kit.detail
	cold.slab("concrete", at + Vector3(0, 0.12, 0), Vector3(2.5, 0.24, 2.3), CONCRETE.darkened(0.2))
	for x: float in [-1.0, 1.0]:
		cold.slab("panel", at + Vector3(x * 0.96, 0.62, 0), Vector3(0.5, 0.8, 1.9), IRON.lightened(0.3))
		for z: float in [-0.72, 0.72]: detail.tube(at + Vector3(x * 0.98, 1.95, z), 0.13, 0.13, 2.1, STEEL.lightened(0.2), 10)
	cold.slab("panel", at + Vector3(0, 3.3, 0), Vector3(2.5, 0.9, 2.0), Color("#c2952c"))
	cold.drum("panel", at + Vector3(0, 4.0, 0), 1.0, 0.6, IRON.lightened(0.25))
	for side: float in [-1.0, 1.0]: detail.tube(at + Vector3(side * 0.85, 3.95, 0), 0.18, 0.18, 0.5, STEEL, 10)
	for stripe in 8: detail.box(at + Vector3(-1.09 + 0.31 * stripe, 2.94, 1.012), Vector3(0.15, 0.17, 0.02), INK, Basis(Vector3.BACK, 0.5))
	cold.sign_board(at + Vector3(0, 3.38, 1.04), number, Vector2(1.7, 0.42), INK, HAZARD)
	detail.box(at + Vector3(1.26, 1.45, 0.6), Vector3(0.12, 0.55, 0.36), STEEL)
	cold.lit_panel(at + Vector3(1.33, 1.58, 0.52), Vector3(0.02, 0.1, 0.1), EMBER, Basis.IDENTITY, 0.6)
	cold.lit_panel(at + Vector3(1.33, 1.58, 0.68), Vector3(0.02, 0.1, 0.1), HAZARD)
	cold.kit.contact(at, 3.0, 2.7)
	return at + Vector3(0, 2.45, 0)


static func press_ram_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.62, 0), 0.24, 0.24, 1.24, STEEL.lightened(0.25), 12)
	sculpt.box(Vector3.ZERO, Vector3(1.7, 0.3, 1.35), IRON)
	sculpt.box(Vector3(0, -0.21, 0), Vector3(1.2, 0.14, 1.0), STEEL)
	for stripe in 6: sculpt.box(Vector3(-0.72 + 0.29 * stripe, 0, 0.68), Vector3(0.14, 0.28, 0.015), HAZARD if stripe % 2 == 0 else INK, Basis(Vector3.BACK, 0.45))
	return sculpt.mesh()


## What rides the belt: a bare shell, then the same shell with a face pressed in.
static func blank_mesh(stamped: bool) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var lying := Basis(Vector3.RIGHT, -PI * 0.42)
	if stamped: face(sculpt, Vector3(0, 0.08, 0), 0.34, 1, 0, lying)
	else: sculpt.ball(Vector3(0, 0.02, 0), 0.36, VINYL[0], Color.TRANSPARENT, 12, 6, 0.75)
	sculpt.box(Vector3(0, -0.03, 0), Vector3(0.86, 0.05, 0.8), IRON)
	return sculpt.mesh()


## Crusher at the end of the hook line: hopper mouth, two toothed drums (separate),
## chute and a skip of what came out.
static func crusher(cold: ColdKit, at: Vector3) -> void:
	var detail := cold.kit.detail
	for side: float in [-1.0, 1.0]:
		cold.slab("panel", at + Vector3(side * 1.12, 0.95, 0), Vector3(0.24, 1.9, 1.9), GREASE.lightened(0.35))
		cold.slab("panel", at + Vector3(0, 0.95, side * 0.95), Vector3(2.4, 1.9, 0.24), GREASE.lightened(0.28))
		detail.box(at + Vector3(side * 1.12, 1.94, 0), Vector3(0.32, 0.1, 2.2), HAZARD.darkened(0.1))
		detail.box(at + Vector3(0, 1.94, side * 0.95), Vector3(2.5, 0.1, 0.32), HAZARD.darkened(0.1))
	for stripe in 8: detail.box(at + Vector3(-1.05 + 0.3 * stripe, 1.62, 1.075), Vector3(0.15, 0.34, 0.015), HAZARD if stripe % 2 == 0 else INK, Basis(Vector3.BACK, 0.45))
	detail.box(at + Vector3(0, 0.6, 1.08), Vector3(1.0, 0.7, 0.05), INK.darkened(0.4))
	cold.kit.contact(at, 3.0, 2.6)


static func crusher_drum_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3.ZERO, 0.3, 0.3, 1.9, IRON, 12, ACROSS)
	for ring in 7:
		for tooth in 6:
			var turn := Basis(Vector3.RIGHT, TAU * tooth / 6.0 + ring * 0.45)
			sculpt.box(Vector3(-0.84 + 0.28 * ring, 0, 0) + turn * Vector3(0, 0.36, 0), Vector3(0.15, 0.2, 0.12), STEEL.lightened(0.15), turn)
	return sculpt.mesh()


## Furnace set into a brick wall: arch, open doors, bed of coals.
static func furnace(cold: ColdKit, at: Vector3, width := 1.8) -> void:
	var detail := cold.kit.detail
	cold.slab("brick", at + Vector3(0, 1.4, -0.35), Vector3(width + 1.5, 2.8, 1.0), Color("#b07f63"))
	cold.slab("concrete", at + Vector3(0, 2.9, -0.35), Vector3(width + 1.8, 0.24, 1.2), CONCRETE.darkened(0.25))
	cold.slab("concrete", at + Vector3(0, 0.2, 0.0), Vector3(width + 1.0, 0.4, 0.7), CONCRETE.darkened(0.35))
	for piece in 9:
		var angle := PI * (piece + 0.5) / 9.0
		var turn := Basis(Vector3.BACK, angle - PI * 0.5)
		detail.box(at + Vector3(cos(angle) * width * 0.5, 1.25 + sin(angle) * width * 0.42, 0.18), Vector3(width * 0.2, 0.2, 0.14), IRON, turn)
	cold.lit_panel(at + Vector3(0, 0.98, 0.16), Vector3(width * 0.94, 1.1, 0.04), Color("#ff5a14"), Basis.IDENTITY, 0.45)
	cold.lit_panel(at + Vector3(0, 1.62, 0.16), Vector3(width * 0.7, 0.36, 0.04), Color("#c23a0c"), Basis.IDENTITY, 0.5)
	for bar in 5: detail.box(at + Vector3((bar - 2) * width * 0.21, 0.92, 0.22), Vector3(0.05, 1.0, 0.05), INK)
	for coal in 10: cold.lit_panel(at + Vector3((coal - 4.5) * width * 0.095, 0.46 + 0.05 * (coal % 3), 0.28), Vector3(0.16, 0.13, 0.14), [EMBER, Color("#ffb04a"), Color("#d8400e")][coal % 3], Basis.from_euler(Vector3(coal, coal * 1.7, 0.4)), 0.4 + 0.05 * coal)
	for side: float in [-1.0, 1.0]:
		var door := Basis(Vector3.UP, side * 1.2)
		detail.box(at + Vector3(side * (width * 0.5 + 0.22), 1.1, 0.5), Vector3(0.8, 1.4, 0.08), IRON, door)
		detail.box(at + Vector3(side * (width * 0.5 + 0.22), 1.1, 0.5) + door * Vector3(0, 0, 0.06), Vector3(0.6, 0.06, 0.05), RUST, door)
	cold.kit.contact(at + Vector3(0, 0, 0.2), width + 2.0, 1.8)


## Welding arm: base and lower link stand still; the wrist is separate. Returns
## the shoulder it swings from.
static func weld_base(cold: ColdKit, at: Vector3) -> Vector3:
	var detail := cold.kit.detail
	cold.drum("panel", at + Vector3(0, 0.2, 0), 0.9, 0.4, IRON.lightened(0.2))
	detail.tube(at + Vector3(0, 0.55, 0), 0.26, 0.2, 0.4, HAZARD.darkened(0.1), 12)
	detail.box(at + Vector3(0, 0.95, 0), Vector3(0.24, 0.7, 0.28), HAZARD.darkened(0.1))
	detail.tube(at + Vector3(0, 1.28, 0), 0.19, 0.19, 0.4, INK, 12, ACROSS)
	cold.kit.contact(at, 1.4, 1.3)
	return at + Vector3(0, 1.28, 0)


static func weld_arm_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3(0, 0.1, 0.5), Vector3(0.18, 0.2, 1.0), HAZARD.darkened(0.1), Basis(Vector3.RIGHT, -0.15))
	sculpt.tube(Vector3(0, 0.18, 1.0), 0.14, 0.14, 0.32, INK, 10, ACROSS)
	sculpt.box(Vector3(0, -0.06, 1.12), Vector3(0.12, 0.5, 0.14), STEEL, Basis(Vector3.RIGHT, -0.3))
	sculpt.tube(Vector3(0, -0.36, 1.2), 0.02, 0.05, 0.2, RUST, 8)
	sculpt.tube(Vector3(0.1, 0.3, 0.5), 0.03, 0.03, 0.9, INK, 5, Basis(Vector3.RIGHT, PI * 0.5 - 0.2))
	return sculpt.mesh()


## Roller table from `from` to `to`, on legs.
static func roller_table(cold: ColdKit, from: Vector3, to: Vector3, height: float) -> void:
	var detail := cold.kit.detail
	var run := to - from
	var length := run.length()
	var yaw := atan2(run.x, run.z)
	var turn := Basis(Vector3.UP, yaw)
	var middle := (from + to) * 0.5
	for side: float in [-1.0, 1.0]: cold.slab("panel", middle + turn * Vector3(side * 0.56, height - 0.06, 0), Vector3(0.1, 0.24, length), GREASE.lightened(0.3), yaw)
	cold.slab("plates", middle + Vector3(0, height - 0.16, 0), Vector3(1.05, 0.06, length), IRON, yaw)
	for roller in int(length / 0.3): detail.tube(from + turn * Vector3(0, height - 0.04, 0.15 + roller * 0.3), 0.08, 0.08, 1.02, STEEL if roller % 3 else ASH, 7, turn * ACROSS)
	for leg in maxi(2, int(length / 1.8) + 1):
		var along := lerpf(0.2, length - 0.2, float(leg) / maxi(1, int(length / 1.8)))
		for side: float in [-0.5, 0.5]: detail.box(from + turn * Vector3(side, (height - 0.2) * 0.5, along), Vector3(0.1, height - 0.2, 0.1), IRON, turn)
	cold.kit.contact(middle, 1.5, length + 0.3, turn)


## Steel bin for glass eyes; toy_life fills it, because every eye can turn.
static func eye_bin(cold: ColdKit, at: Vector3, size: Vector3) -> void:
	var detail := cold.kit.detail
	var paint := GREASE.lightened(0.35)
	for side: float in [-1.0, 1.0]:
		cold.slab("corrugated", at + Vector3(side * size.x * 0.5, size.y * 0.5, 0), Vector3(0.12, size.y, size.z), paint)
		cold.slab("corrugated", at + Vector3(0, size.y * 0.5, side * size.z * 0.5), Vector3(size.x + 0.12, size.y, 0.12), paint)
		cold.slab("panel", at + Vector3(side * size.x * 0.5, size.y + 0.03, 0), Vector3(0.2, 0.08, size.z + 0.2), HAZARD.darkened(0.1))
		cold.slab("panel", at + Vector3(0, size.y + 0.03, side * size.z * 0.5), Vector3(size.x + 0.2, 0.08, 0.2), HAZARD.darkened(0.1))
	detail.box(at + Vector3(0, size.y - 0.2, 0), Vector3(size.x - 0.1, 0.06, size.z - 0.1), Color("#8f887b"))
	cold.kit.contact(at, size.x + 0.6, size.z + 0.6)


static func glass_eye(sculpt: Kit.Sculpt, at: Vector3, radius: float, look: Basis, kind: int) -> void:
	sculpt.ball(at, radius, Color("#cfc4ad") if kind % 4 else Color("#b9a68a"), Color.TRANSPARENT, 8, 5)
	sculpt.tube(at + look * Vector3(0, 0, radius * 0.74), radius * 0.74, radius * 0.6, radius * 0.24, [Color("#8a5f1c"), Color("#4d6266"), Color("#6a3f2a")][kind % 3], 9, look * FACING)
	sculpt.tube(at + look * Vector3(0, 0, radius * 0.88), radius * 0.42, radius * 0.38, radius * 0.18, INK, 8, look * FACING)


static func glass_eye_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	glass_eye(sculpt, Vector3.ZERO, 0.16, Basis.IDENTITY, 3)
	return sculpt.mesh()


# --- Ground and signs ----------------------------------------------------------------------

## Black and yellow bar on the floor; `along_x` false runs it down Z.
static func hazard_bar(sculpt: Kit.Sculpt, center: Vector3, length: float, along_x := true, width := 0.3) -> void:
	var steps := maxi(2, roundi(length / 0.34))
	var turn := Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5)
	for step in steps:
		# Boots have taken the paint off one bar in seven.
		if step % 7 == 5: continue
		sculpt.box(center + turn * Vector3((step + 0.5) * length / steps - length * 0.5, 0.004, 0), Vector3(length / steps * 0.62, 0.008, width), HAZARD.darkened(0.16) if step % 2 == 0 else INK, turn * Basis(Vector3.UP, 0.5))


## Operating console on a pedestal, sloped top, two lamps.
static func console(cold: ColdKit, at: Vector3, tone: Color) -> void:
	var detail := cold.kit.detail
	cold.slab("panel", at + Vector3(0, 0.36, 0), Vector3(0.9, 0.72, 0.54), IRON.lightened(0.25))
	detail.box(at + Vector3(0, 0.78, 0), Vector3(1.04, 0.14, 0.66), tone, Basis(Vector3.RIGHT, 0.06))
	detail.box(at + Vector3(0, 0.44, 0.276), Vector3(0.6, 0.34, 0.02), INK)
	for slit in 4: detail.box(at + Vector3(0, 0.34 + 0.07 * slit, 0.29), Vector3(0.5, 0.02, 0.01), STEEL)
	cold.lit_panel(at + Vector3(0.38, 0.6, 0.28), Vector3(0.1, 0.07, 0.02), HAZARD, Basis.IDENTITY, 0.8)
	hazard_bar(detail, at + Vector3(0, 0.006, 0.75), 1.1, true, 0.18)
	cold.kit.blocker(at + Vector3(0, 0.65, 0), Vector3(0.95, 1.3, 0.6), 0.0, "metal")
	cold.kit.contact(at, 1.3, 0.95)


## Backstage door of the dream city: a shutter jammed half open over a clock that
## has lost its beat. Same footprint as the parade bay it stands in.
static func rift_gate(cold: ColdKit, at: Vector3, caption: String) -> void:
	var detail := cold.kit.detail
	for side: float in [-1.0, 1.0]:
		cold.slab("concrete", at + Vector3(side * 0.95, 1.2, 0), Vector3(0.28, 2.4, 0.62), CONCRETE.darkened(0.2))
		for stripe in 5: detail.box(at + Vector3(side * 0.95, 0.24 + 0.42 * stripe, 0.316), Vector3(0.27, 0.17, 0.012), HAZARD if stripe % 2 == 0 else INK, Basis(Vector3.BACK, 0.3))
	cold.slab("panel", at + Vector3(0, 2.5, 0), Vector3(2.2, 0.36, 0.7), IRON.lightened(0.2))
	detail.box(at + Vector3(0, 1.15, -0.2), Vector3(1.64, 2.3, 0.06), INK.darkened(0.6))
	cold.slab("corrugated", at + Vector3(0, 1.72, -0.02), Vector3(1.64, 1.24, 0.08), ASH)
	detail.box(at + Vector3(0, 1.08, 0.0), Vector3(1.66, 0.08, 0.14), HAZARD.darkened(0.15))
	# Mainspring uncoiling behind the shutter.
	var coil: Array[Vector3] = []
	for step in 22:
		var angle := step * 0.72
		var reach := 0.09 + 0.028 * step
		coil.append(at + Vector3(cos(angle) * reach, 0.62 + sin(angle) * reach * 0.62, -0.14))
	cold.neon(coil, EYE, 0.02, 0.7)
	cold.sign_board(at + Vector3(0, 2.5, 0.36), caption, Vector2(1.9, 0.3), INK, HAZARD)
	cold.lit_panel(at + Vector3(0, 0.03, 0.42), Vector3(1.5, 0.03, 0.06), EYE, Basis.IDENTITY, 0.7)
	cold.kit.blocker(at + Vector3(0, 1.22, 0), Vector3(2.08, 2.44, 0.65), 0.0, "metal")
	cold.kit.contact(at, 2.6, 1.23)
