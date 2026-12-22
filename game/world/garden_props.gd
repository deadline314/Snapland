extends RefCounted
## Plants, vessels and lab clutter of the runaway greenhouse, as merged sculpt
## parts or small meshes for batches. Alpha 0.9 marks the luminous parts the
## plant shader lights; everything else stays near black, so the plants are what
## you see by.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")

const IRON := Color("#26312e")
const IRON_LIGHT := Color("#3c4a45")
const ENAMEL := Color("#8d9b91")
const STEEL := Color("#6d7a77")
const RUBBER := Color("#141918")
const LEAF := Color("#1f3d2a")
const LEAF_DARK := Color("#12251a")
const LEAF_LIGHT := Color("#33583a")
const BARK := Color("#2a2a20")
const ROOT := Color("#4a4a38")
const SOIL := Color("#14110d")
const CLAY := Color("#6d4a38")
const PAPER := Color("#c3c6b4")
const ACCENT := Color("#4dffb8")
## Luminous paint: the accent, and its pale core.
const LIT := Color(0.302, 1.0, 0.722, 0.9)
const LIT_PALE := Color(0.72, 1.0, 0.90, 0.9)


## Repeatable 0..1 scatter, so the place is identical on every visit.
static func scatter(seed_value: float) -> float:
	return fposmod(sin(seed_value * 12.9898) * 43758.5453, 1.0)


static func _yaw(angle: float) -> Basis:
	return Basis(Vector3.UP, angle)


## Folded leaf from root to tip, seen from both sides.
static func leaf(sculpt: Kit.Sculpt, root: Vector3, tip: Vector3, width: float, tone: Color) -> void:
	var along := (tip - root).normalized()
	var across := along.cross(Vector3.UP)
	if across.length_squared() < 0.01: across = Vector3.RIGHT
	across = across.normalized() * width * 0.5
	var middle := root.lerp(tip, 0.45)
	var fold := Vector3(0, width * 0.16, 0)
	sculpt.sheet(root, middle + across + fold, tip, tone)
	sculpt.sheet(root, tip, middle - across + fold, tone.darkened(0.18))


## Round-sided limb through `points`, thinning from `thick` to `thin`.
static func limb(sculpt: Kit.Sculpt, points: Array[Vector3], thick: float, thin: float, tone: Color, sides := 7) -> void:
	for index in points.size() - 1:
		var from := points[index]
		var to := points[index + 1]
		var low := lerpf(thick, thin, float(index) / float(points.size() - 1))
		var high := lerpf(thick, thin, float(index + 1) / float(points.size() - 1))
		sculpt.tube((from + to) * 0.5, low, high, from.distance_to(to) + low * 0.5, tone.darkened(0.12 * float(index % 2)), sides, ColdKit._along(to - from))


## Smooth run of points through a few hand-placed ones.
static func curve(knots: Array[Vector3], steps := 4) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for index in knots.size() - 1:
		var before := knots[maxi(index - 1, 0)]
		var after := knots[mini(index + 2, knots.size() - 1)]
		for step in steps:
			points.append(knots[index].cubic_interpolate(knots[index + 1], before, after, float(step) / float(steps)))
	points.append(knots[-1])
	return points


## Turned shape from [radius, height] rows, each band with its own colour, seen
## from both sides: bells, pods, caps.
static func turned(sculpt: Kit.Sculpt, base: Vector3, rows: Array[Vector2], tones: Array[Color], basis := Basis.IDENTITY, sides := 9, wave := 0.0) -> void:
	for row in rows.size() - 1:
		for side in sides:
			var corners: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(side, row), Vector2i(side, row + 1), Vector2i(side + 1, row + 1), Vector2i(side + 1, row)]:
				var angle := TAU * float(corner.x) / float(sides)
				var ripple := 1.0 + (wave * float(corner.y) / float(rows.size() - 1) if corner.x % 2 == 0 else 0.0)
				corners.append(base + basis * Vector3(cos(angle) * rows[corner.y].x * ripple, rows[corner.y].y, sin(angle) * rows[corner.y].x * ripple))
			sculpt.quad(corners[0], corners[1], corners[2], corners[3], tones[row])
			sculpt.quad(corners[3], corners[2], corners[1], corners[0], tones[row] if tones[row].a < 0.95 else tones[row].lightened(0.06))


## Hanging bell flower: dark hood, luminous throat and lip. `at` is where the stem holds it.
static func bell(sculpt: Kit.Sculpt, at: Vector3, size: float, tilt := Basis.IDENTITY) -> void:
	var rows: Array[Vector2] = [Vector2(0.05, 0.05), Vector2(0.20, -0.06), Vector2(0.29, -0.30), Vector2(0.31, -0.62), Vector2(0.42, -0.86), Vector2(0.52, -0.915)]
	for index in rows.size(): rows[index] *= size
	turned(sculpt, at, rows, [LEAF_LIGHT, Color("#3d6a4c"), Color("#2f5a44"), Color("#2c6a52"), LIT], tilt, 10, 0.16)
	# Lit veins down the hood, so the bell reads against the dark.
	for vein in 5:
		var out := tilt * _yaw(TAU / 5.0 * float(vein) + 0.3)
		for row in range(1, 4): sculpt.ribbon(at + out * Vector3(rows[row].x * 1.05, rows[row].y, 0), at + out * Vector3(rows[row + 1].x * 1.05, rows[row + 1].y, 0), 0.028 * size, LIT)
	# Throat and clapper: what the light comes from.
	turned(sculpt, at, [Vector2(0.24, -0.34) * size, Vector2(0.26, -0.62) * size, Vector2(0.35, -0.84) * size], [LIT_PALE, LIT], tilt, 8)
	sculpt.ball(at + tilt * Vector3(0, -0.98 * size, 0), 0.085 * size, LIT_PALE, Color.TRANSPARENT, 6, 4)
	sculpt.ribbon(at + tilt * Vector3(0, -0.5 * size, 0), at + tilt * Vector3(0, -0.95 * size, 0), 0.03 * size, LIT)
	for sepal in 5:
		var out := tilt * _yaw(TAU / 5.0 * float(sepal))
		leaf(sculpt, at + tilt * Vector3(0, 0.03 * size, 0), at + out * Vector3(0.42, -0.16, 0) * size, 0.2 * size, LEAF_DARK)


# --- Meshes for batches ------------------------------------------------------------

## Clay pot of black soil with one seedling; its tip is luminous. Origin on the ground.
static func pot_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.10, 0), 0.10, 0.15, 0.20, Color.WHITE, 7)
	sculpt.tube(Vector3(0, 0.205, 0), 0.17, 0.17, 0.05, Color(0.84, 0.84, 0.84), 7)
	sculpt.tube(Vector3(0, 0.232, 0), 0.14, 0.14, 0.01, Color(0.12, 0.12, 0.11), 6)
	return sculpt.mesh()


## The seedling that stands in a pot; separate so a dead one can lie down.
static func seedling_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3(0, 0.12, 0), Vector3(0.022, 0.24, 0.022), LEAF_LIGHT)
	for side in 3:
		var out := _yaw(TAU / 3.0 * float(side) + 0.4)
		leaf(sculpt, Vector3(0, 0.08, 0), out * Vector3(0.15, 0.17, 0), 0.10, LEAF_LIGHT if side == 0 else LEAF)
	sculpt.tube(Vector3(0, 0.265, 0), 0.03, 0.055, 0.07, LIT, 5)
	sculpt.tube(Vector3(0, 0.315, 0), 0.055, 0.0, 0.04, LIT_PALE, 5)
	return sculpt.mesh()


## Overgrown rosette: long arching fronds with luminous spore tips.
static func frond_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for frond in 9:
		var around := _yaw(TAU / 9.0 * float(frond) + 0.2 * float(frond % 2))
		var long := 0.75 + 0.35 * scatter(float(frond) * 2.3)
		var tall := 0.55 + 0.4 * scatter(float(frond) * 5.1)
		var previous := Vector3.ZERO
		for joint in range(1, 6):
			var share := float(joint) / 5.0
			var point := around * Vector3(long * share, tall * sin(share * 2.35), 0)
			var tone := [LEAF_DARK, LEAF, LEAF, LEAF_LIGHT, LEAF_LIGHT][joint - 1] as Color
			sculpt.ribbon(previous, point, 0.035, LEAF_DARK)
			if joint > 1:
				for side: float in [-1.0, 1.0]:
					leaf(sculpt, previous.lerp(point, 0.4), previous.lerp(point, 0.8) + around * Vector3(0.06, -0.05, side * (0.30 - 0.04 * float(joint))), 0.12, tone)
			previous = point
		sculpt.ball(previous, 0.038, LIT if frond % 2 == 0 else LIT_PALE, Color.TRANSPARENT, 5, 3)
	return sculpt.mesh()


## Tall stalk with three hanging bells; the outdoor beds are full of them.
static func stalk_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var stem := curve([Vector3.ZERO, Vector3(0.10, 0.9, 0.02), Vector3(-0.04, 1.8, 0.05), Vector3(0.30, 2.5, 0.12), Vector3(0.78, 2.42, 0.2)], 4)
	limb(sculpt, stem, 0.075, 0.022, BARK, 6)
	bell(sculpt, stem[-1], 0.62)
	bell(sculpt, stem[11] + Vector3(-0.42, 0.0, 0.1), 0.46)
	limb(sculpt, [stem[10], stem[11] + Vector3(-0.25, 0.14, 0.05), stem[11] + Vector3(-0.42, 0.0, 0.1)], 0.03, 0.018, BARK, 5)
	bell(sculpt, stem[7] + Vector3(0.36, 0.06, 0.18), 0.36)
	limb(sculpt, [stem[7], stem[7] + Vector3(0.2, 0.16, 0.1), stem[7] + Vector3(0.36, 0.06, 0.18)], 0.025, 0.016, BARK, 5)
	for blade in 7:
		var out := _yaw(0.9 * float(blade))
		var knee := out * Vector3(0.42, 0.42 + 0.07 * float(blade % 3), 0)
		leaf(sculpt, out * Vector3(0.03, 0.05, 0), knee, 0.26, LEAF)
		leaf(sculpt, knee * 0.9, knee + out * Vector3(0.34, -0.26, 0), 0.24, LEAF_DARK)
	return sculpt.mesh()


## Broad ragged leaves, waist high, for corners and wall feet.
static func broad_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for blade in 8:
		var out := _yaw(TAU / 8.0 * float(blade) + 0.3 * scatter(float(blade)))
		var tall := 0.55 + 0.6 * scatter(float(blade) * 3.7)
		var stem := out * Vector3(0.22, tall, 0)
		var tone := LEAF if blade % 3 != 0 else LEAF_LIGHT
		limb(sculpt, [Vector3.ZERO, out * Vector3(0.06, tall * 0.6, 0), stem], 0.03, 0.018, BARK, 4)
		var tip := stem + out * Vector3(0.62, -0.10 - 0.22 * scatter(float(blade) * 7.0), 0)
		var side := out * Vector3(0, 0, 0.30)
		var middle := stem.lerp(tip, 0.4)
		for edge: float in [-1.0, 1.0]:
			# Split leaf: three fingers a side, and a lit midrib.
			for finger in 3:
				var root := stem.lerp(tip, 0.02 + 0.27 * float(finger))
				var end := root + side * edge * (1.0 - 0.22 * float(finger)) + out * Vector3(0.24, -0.09, 0)
				sculpt.sheet(root, end, stem.lerp(tip, 0.30 + 0.27 * float(finger)), tone.darkened(0.14 if edge > 0.0 else 0.0))
		sculpt.ribbon(stem + Vector3(0, 0.012, 0), middle + Vector3(0, 0.02, 0), 0.022, LIT)
		sculpt.ribbon(middle + Vector3(0, 0.02, 0), tip + Vector3(0, 0.012, 0), 0.014, LIT)
	return sculpt.mesh()


## Strand of vine that hangs from its origin, a lit bud every hand's width or two.
static func vine_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for link in 8:
		var y := -0.24 * float(link)
		var wander := 0.08 * sin(float(link) * 1.7)
		sculpt.box(Vector3(wander, y - 0.12, 0), Vector3(0.035, 0.27, 0.035), LEAF_DARK)
		for side: float in [-1.0, 1.0]:
			var base := Vector3(wander, y - 0.08 - 0.05 * side, 0)
			leaf(sculpt, base, base + Vector3(side * (0.24 - 0.014 * float(link)), -0.14, 0.09 * side), 0.17, LEAF if (link + int(side)) % 2 == 0 else LEAF_LIGHT)
		if link % 3 == 2: sculpt.ball(Vector3(wander + 0.07, y - 0.22, 0.06), 0.045, LIT, Color.TRANSPARENT, 5, 3)
	return sculpt.mesh()


## Cluster of thin-stemmed mushrooms with lit gills.
static func fungus_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for stem in 6:
		var out := _yaw(1.05 * float(stem)) * Vector3(0.05 + 0.13 * scatter(float(stem) * 3.1), 0, 0)
		var tall := 0.10 + 0.22 * scatter(float(stem) * 1.7)
		var cap := 0.05 + 0.055 * scatter(float(stem) * 4.3)
		sculpt.tube(out + Vector3(0, tall * 0.5, 0), 0.014, 0.012, tall, PAPER.darkened(0.35), 4)
		sculpt.tube(out + Vector3(0, tall, 0), cap * 1.0, cap * 0.9, 0.018, LIT, 7)
		sculpt.tube(out + Vector3(0, tall + 0.035, 0), cap * 1.15, cap * 0.25, 0.055, Color("#2c3a33"), 7)
	return sculpt.mesh()


## Culture dish floating on the raceway: glass rim, dark agar, lit colonies.
static func dish_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.02, 0), 0.47, 0.5, 0.05, Color("#4e5f59"), 14)
	sculpt.tube(Vector3(0, 0.047, 0), 0.45, 0.45, 0.008, Color("#0e1a16"), 14)
	for colony in 7:
		var out := _yaw(2.4 * float(colony)) * Vector3(0.10 + 0.045 * float(colony), 0, 0)
		sculpt.tube(out + Vector3(0, 0.055, 0), 0.03 + 0.05 * scatter(float(colony) * 2.9), 0.02, 0.02, LIT if colony % 3 != 0 else LIT_PALE, 6)
	return sculpt.mesh()


## Three seedlings in a clip, repeated down every hydroponic tube.
static func sprig_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.02, 0), 0.05, 0.06, 0.06, PAPER.darkened(0.3), 6)
	for blade in 5:
		var out := _yaw(TAU / 5.0 * float(blade))
		leaf(sculpt, Vector3(0, 0.04, 0), out * Vector3(0.15, 0.15 + 0.05 * float(blade % 2), 0), 0.10, LEAF_LIGHT if blade % 2 == 0 else LEAF)
	sculpt.box(Vector3(0, 0.21, 0), Vector3(0.05, 0.05, 0.05), LIT)
	return sculpt.mesh()


## Crop flower of the phytolamp trays: a stem with one head the instance tints.
static func flower_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for blade in 4: leaf(sculpt, Vector3.ZERO, _yaw(1.57 * float(blade) + 0.4) * Vector3(0.16, 0.2, 0), 0.12, LEAF_LIGHT)
	sculpt.box(Vector3(0, 0.15, 0), Vector3(0.025, 0.3, 0.025), LEAF_LIGHT)
	sculpt.tube(Vector3(0, 0.33, 0), 0.05, 0.11, 0.08, Color(1, 1, 1, 0.9), 6)
	sculpt.tube(Vector3(0, 0.38, 0), 0.10, 0.02, 0.04, Color(1, 1, 1, 0.9), 6)
	return sculpt.mesh()


## Lab toad: skin gone glassy, a row of lit glands down its back and a number on
## its leg. Sits at its origin and faces +Z.
static func toad_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var skin := Color("#33473a")
	sculpt.box(Vector3(0, 0.085, 0), Vector3(0.23, 0.14, 0.26), skin, Basis(Vector3.RIGHT, -0.3))
	sculpt.box(Vector3(0, 0.15, 0.12), Vector3(0.2, 0.1, 0.14), skin.lightened(0.08))
	sculpt.box(Vector3(0, 0.07, 0.13), Vector3(0.16, 0.06, 0.1), Color("#8b9a80"))
	for gland in 4: sculpt.box(Vector3(0.06 if gland % 2 == 0 else -0.06, 0.18 - 0.014 * float(gland), 0.05 - 0.055 * float(gland)), Vector3(0.05, 0.035, 0.045), LIT)
	for side: float in [-1.0, 1.0]:
		sculpt.box(Vector3(side * 0.08, 0.215, 0.14), Vector3(0.06, 0.06, 0.06), LIT_PALE)
		sculpt.box(Vector3(side * 0.08, 0.22, 0.172), Vector3(0.05, 0.018, 0.012), RUBBER)
		sculpt.box(Vector3(side * 0.15, 0.05, -0.07), Vector3(0.09, 0.09, 0.2), skin.darkened(0.2))
		sculpt.box(Vector3(side * 0.12, 0.02, 0.16), Vector3(0.06, 0.04, 0.1), skin.darkened(0.12))
	sculpt.box(Vector3(0.2, 0.05, -0.05), Vector3(0.02, 0.07, 0.09), PAPER)
	return sculpt.mesh()


## Eight-bladed fan in the XY plane, for the intake and the roof.
static func fan_mesh(radius: float, blades := 7) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for blade in blades:
		var turn := Basis(Vector3.BACK, TAU * float(blade) / float(blades))
		var tone := IRON_LIGHT if blade != 2 else ColdKit.RUST
		sculpt.sheet(turn * Vector3(-0.10, 0.12, 0.04) * radius, turn * Vector3(-0.20, 0.94, 0.12) * radius, turn * Vector3(0.24, 0.90, -0.10) * radius, tone)
		sculpt.sheet(turn * Vector3(-0.10, 0.12, 0.04) * radius, turn * Vector3(0.24, 0.90, -0.10) * radius, turn * Vector3(0.10, 0.12, -0.04) * radius, tone.darkened(0.2))
	sculpt.tube(Vector3.ZERO, 0.17 * radius, 0.13 * radius, 0.22 * radius, IRON, 9, Basis(Vector3.RIGHT, PI * 0.5))
	return sculpt.mesh()


## Paddle wheel about the local X axis that keeps the raceway moving.
static func paddle_mesh(radius: float, width: float) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3.ZERO, 0.05, 0.05, width + 0.3, IRON_LIGHT, 8, Basis(Vector3.BACK, PI * 0.5))
	for blade in 8:
		var turn := Basis(Vector3.RIGHT, TAU * float(blade) / 8.0)
		sculpt.box(turn * Vector3(0, radius * 0.72, 0), Vector3(width, radius * 0.5, 0.045), STEEL if blade != 3 else ColdKit.RUST, turn)
		sculpt.box(turn * Vector3(0, radius * 0.93, 0), Vector3(width * 0.98, 0.07, 0.06), Color(LEAF_LIGHT), turn)
		for side: float in [-0.42, 0.0, 0.42]: sculpt.box(turn * Vector3(side * width, radius * 0.36, 0), Vector3(0.06, radius * 0.72, 0.05), IRON, turn)
	return sculpt.mesh()


## Roof turbine vent, spinning about Y.
static func turbine_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.02, 0), 0.34, 0.34, 0.06, STEEL, 12)
	for fin in 12:
		var out := _yaw(TAU * float(fin) / 12.0)
		var low := out * Vector3(0.33, 0.05, 0)
		var belly := out * _yaw(0.3) * Vector3(0.44, 0.32, 0)
		var high := out * _yaw(0.55) * Vector3(0.26, 0.58, 0)
		sculpt.sheet(low, belly, high, STEEL.darkened(0.25 * float(fin % 2)))
		sculpt.sheet(low, high, out * Vector3(0.2, 0.55, 0), IRON_LIGHT)
	sculpt.tube(Vector3(0, 0.62, 0), 0.28, 0.08, 0.1, STEEL, 12)
	return sculpt.mesh()


## One petal of the closed bud, hinged at its origin and curving up over it.
static func petal_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var rows := [[0.0, 0.12, 0.16], [0.45, 0.42, 0.44], [1.05, 0.52, 0.52], [1.6, 0.36, 0.36], [2.05, 0.04, 0.02]]
	for row in rows.size() - 1:
		var low: Array = rows[row]
		var high: Array = rows[row + 1]
		var tone := [LEAF_DARK, LEAF_DARK, LEAF, LEAF_LIGHT][row] as Color
		for side: float in [-1.0, 1.0]:
			var corners: Array[Vector3] = [Vector3(0, low[0], low[1] + 0.06), Vector3(0, high[0], high[1] + 0.06), Vector3(side * high[2], high[0], high[1] - 0.12), Vector3(side * low[2], low[0], low[1] - 0.12)]
			sculpt.sheet(corners[0], corners[1], corners[2], tone if side > 0.0 else tone.darkened(0.2))
			sculpt.sheet(corners[0], corners[2], corners[3], tone if side > 0.0 else tone.darkened(0.2))
			# Lit seam where two petals meet.
			sculpt.ribbon(corners[3], corners[2], 0.035, LIT)
		sculpt.ribbon(Vector3(0, low[0], low[1] + 0.075), Vector3(0, high[0], high[1] + 0.075), 0.025, LIT)
	return sculpt.mesh()


# --- Set pieces ---------------------------------------------------------------------

## Stainless bench with a sink of cut stems, scales, jars and a clipboard.
static func harvest_bench(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var trim := cold.kit.detail
	trim.frame = Transform3D(_yaw(yaw), at)
	for end: float in [-1.3, 0.0, 1.3]:
		for side: float in [-0.28, 0.28]: trim.box(Vector3(end, 0.42, side), Vector3(0.06, 0.84, 0.06), IRON)
	trim.box(Vector3(0, 0.86, 0), Vector3(2.8, 0.06, 0.74), STEEL)
	trim.box(Vector3(0, 0.30, 0), Vector3(2.7, 0.04, 0.6), IRON_LIGHT)
	trim.box(Vector3(0, 1.14, -0.34), Vector3(2.8, 0.52, 0.04), STEEL.darkened(0.35))
	trim.box(Vector3(-0.75, 0.90, 0.02), Vector3(0.8, 0.03, 0.46), RUBBER)
	for stem in 9: leaf(trim, Vector3(-1.05 + 0.08 * float(stem), 0.92, -0.12), Vector3(-0.95 + 0.08 * float(stem), 0.97, 0.24), 0.07, LEAF_LIGHT if stem % 2 == 0 else LEAF)
	trim.box(Vector3(0.1, 0.95, 0.05), Vector3(0.36, 0.13, 0.32), ENAMEL.darkened(0.2))
	trim.box(Vector3(0.1, 1.03, 0.05), Vector3(0.42, 0.03, 0.36), STEEL)
	for jar in 5:
		var spot := Vector3(0.55 + 0.17 * float(jar), 0.98, -0.12 + 0.12 * float(jar % 2))
		trim.tube(spot, 0.06, 0.06, 0.18, Color("#1c3a30"), 7)
		trim.tube(spot + Vector3(0, 0.1, 0), 0.063, 0.063, 0.03, IRON, 7)
	trim.box(Vector3(1.2, 0.90, 0.16), Vector3(0.24, 0.015, 0.32), PAPER, _yaw(0.3))
	for crate in 2:
		trim.box(Vector3(-0.7 + 1.0 * float(crate), 0.46, 0), Vector3(0.7, 0.26, 0.46), ENAMEL.darkened(0.3 + 0.1 * float(crate)))
		for tuft in 4: leaf(trim, Vector3(-0.9 + 1.0 * float(crate) + 0.13 * float(tuft), 0.56, 0.1), Vector3(-0.95 + 1.0 * float(crate) + 0.17 * float(tuft), 0.72, 0.28), 0.1, LEAF_LIGHT)
	trim.frame = Transform3D.IDENTITY


## Drip stand: a pole on castors with bags of sap. Returns where the bags hang.
static func drip_stand(cold: ColdKit, at: Vector3, bags := 2) -> Vector3:
	var trim := cold.kit.detail
	for foot in 5:
		var out := _yaw(TAU / 5.0 * float(foot))
		trim.box(at + out * Vector3(0.16, 0.07, 0), Vector3(0.32, 0.03, 0.04), STEEL, out)
		trim.ball(at + out * Vector3(0.32, 0.04, 0), 0.035, RUBBER, Color.TRANSPARENT, 5, 3)
	trim.tube(at + Vector3(0, 0.98, 0), 0.022, 0.018, 1.86, STEEL, 6)
	trim.box(at + Vector3(0, 1.9, 0), Vector3(0.5, 0.03, 0.03), STEEL)
	for bag in bags:
		var hook := at + Vector3(-0.2 + 0.4 * float(bag), 1.86, 0)
		trim.box(hook + Vector3(0, -0.04, 0), Vector3(0.02, 0.1, 0.02), STEEL)
	return at + Vector3(0, 1.8, 0)


## Row of rubber boots, a respirator and a coat nobody came back for.
static func coat_hooks(sculpt: Kit.Sculpt, at: Vector3, yaw: float) -> void:
	sculpt.frame = Transform3D(_yaw(yaw), at)
	sculpt.box(Vector3(0, 1.75, 0), Vector3(1.5, 0.1, 0.04), IRON_LIGHT)
	for hook in 4: sculpt.box(Vector3(-0.6 + 0.4 * float(hook), 1.72, 0.05), Vector3(0.03, 0.03, 0.1), STEEL)
	sculpt.box(Vector3(-0.6, 1.25, 0.08), Vector3(0.34, 0.86, 0.12), ENAMEL.darkened(0.15))
	for sleeve: float in [-0.2, 0.2]: sculpt.box(Vector3(-0.6 + sleeve, 1.3, 0.08), Vector3(0.1, 0.7, 0.1), ENAMEL.darkened(0.3), Basis(Vector3.BACK, sleeve * 0.5))
	sculpt.ball(Vector3(0.2, 1.52, 0.09), 0.13, RUBBER, Color.TRANSPARENT, 8, 5)
	for side: float in [-0.1, 0.1]: sculpt.tube(Vector3(0.2 + side, 1.45, 0.18), 0.05, 0.05, 0.07, STEEL, 7, Basis(Vector3.RIGHT, PI * 0.5))
	for boot in 5:
		var x := -0.62 + 0.3 * float(boot)
		sculpt.box(Vector3(x, 0.16, 0.1), Vector3(0.1, 0.32, 0.12), Color("#3b4a2e").darkened(0.12 * float(boot % 3)))
		sculpt.box(Vector3(x, 0.04, 0.17), Vector3(0.1, 0.09, 0.22), RUBBER)
	sculpt.frame = Transform3D.IDENTITY


## Watering can; the forecourt has one from everybody who denies using it.
static func watering_can(sculpt: Kit.Sculpt, at: Vector3, yaw: float, tint: Color, size := 1.0) -> void:
	sculpt.frame = Transform3D(_yaw(yaw).scaled(Vector3.ONE * size), at)
	sculpt.tube(Vector3(0, 0.14, 0), 0.13, 0.11, 0.28, tint, 8)
	sculpt.tube(Vector3(0, 0.285, 0), 0.10, 0.10, 0.02, SOIL, 8)
	sculpt.tube(Vector3(0.24, 0.2, 0), 0.028, 0.02, 0.36, tint.darkened(0.15), 5, Basis(Vector3.BACK, -0.9))
	sculpt.tube(Vector3(0.39, 0.3, 0), 0.02, 0.06, 0.05, tint.darkened(0.3), 6, Basis(Vector3.BACK, -0.9))
	sculpt.box(Vector3(-0.17, 0.2, 0), Vector3(0.03, 0.2, 0.04), tint.darkened(0.25))
	sculpt.box(Vector3(-0.09, 0.34, 0), Vector3(0.18, 0.03, 0.04), tint.darkened(0.25))
	sculpt.frame = Transform3D.IDENTITY
