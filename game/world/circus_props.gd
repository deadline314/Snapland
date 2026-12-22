extends RefCounted
## Equipment of the mirror circus, which the company turned into a training ground
## for its face-recognition cameras. Builders are static and draw into a sculpt
## (merged trim), the shared cold kit (textured batches) or a Canvas (torn cloth),
## so a prop never costs a node of its own.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Pictures := preload("res://game/world/picture_batch.gd")
const SOOT := Color("#15181a")
const CHAR := Color("#262b2e")
const IRON := Color("#3b4347")
const STEEL := Color("#69757a")
const BONE := Color("#b7b4a8")
## The old circus red, seven years faded. The only warm colour left here.
const RED := Color("#7a2c27")
const OLD_RED := Color("#54241f")
## Cold white: every lamp, line and marker of the training ground.
const COLD := Color("#e2eefa")
const COLD_DIM := Color("#8fa6b4")
const ALARM := Color("#ff3b2c")

## What is left of the striped canvas, merged into one mesh (see circus_canvas.gdshader).
class Canvas:
	var _tool := SurfaceTool.new()

	func _init() -> void:
		_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	## Cloth between a pinned edge and a hem with the same number of points.
	## `stripe` is the stripe width in metres; `scallops` cuts the hem per stripe.
	func strip(pinned: PackedVector3Array, hem: PackedVector3Array, dye: Color, stripe := 0.8, scallops := 0.0, billow := 0.0) -> void:
		var colour := dye.srgb_to_linear()
		var along := 0.0
		for index in range(pinned.size() - 1):
			var span := maxf(pinned[index].distance_to(pinned[index + 1]), hem[index].distance_to(hem[index + 1]))
			var next := along + span / stripe
			# A cone roof pins every point at its tip, so take the direction from the hem.
			var normal := (hem[index + 1] - hem[index]).cross(hem[index] - pinned[index]).normalized()
			var corners := [[pinned[index], along, 0.0], [pinned[index + 1], next, 0.0], [hem[index + 1], next, 1.0], [pinned[index], along, 0.0], [hem[index + 1], next, 1.0], [hem[index], along, 1.0]]
			for corner: Array in corners:
				_tool.set_color(colour)
				_tool.set_normal(normal)
				_tool.set_uv(Vector2(corner[1], corner[2]))
				_tool.set_uv2(Vector2(scallops, billow))
				_tool.add_vertex(corner[0])
			along = next

	func mesh() -> ArrayMesh:
		return _tool.commit()

## Mirror glass for the whole district, merged into one mesh (see circus_mirror.gdshader).
class Glass:
	var count := 0
	var _tool := SurfaceTool.new()

	func _init() -> void:
		_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	func pane(frame: Transform3D, outline: PackedVector2Array, size: Vector2, bend: Color) -> void:
		count += 1
		for index in range(outline.size()):
			for point: Vector2 in [Vector2(0, size.y * 0.5), outline[index], outline[(index + 1) % outline.size()]]:
				_tool.set_color(bend)
				_tool.set_normal(frame.basis.z)
				_tool.set_uv(Vector2(point.x / size.x + 0.5, point.y / size.y))
				_tool.add_vertex(frame * Vector3(point.x, point.y, 0.0))

	func mesh() -> ArrayMesh:
		return _tool.commit()

## Points of a circle or arc in the ground plane; angles run from +X toward -Z.
static func arc(center: Vector3, radius: float, from: float, to: float, steps: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for index in range(steps + 1):
		var angle := lerpf(from, to, float(index) / float(steps))
		points.append(center + Vector3(cos(angle) * radius, 0, -sin(angle) * radius))
	return points

static func lifted(points: PackedVector3Array, height: float) -> PackedVector3Array:
	var raised := PackedVector3Array()
	for point in points:
		raised.append(point + Vector3(0, height, 0))
	return raised

## A rope or wire between two points.
static func line(sculpt: Kit.Sculpt, from: Vector3, to: Vector3, tint := IRON, thickness := 0.035) -> void:
	var span := to - from
	if span.length() < 0.01: return
	var up := Vector3.RIGHT if absf(span.normalized().y) > 0.98 else Vector3.UP
	sculpt.box((from + to) * 0.5, Vector3(thickness, thickness, span.length()), tint, Basis.looking_at(span.normalized(), up))

## Points of a line that sags in the middle, ends included.
static func sagging(from: Vector3, to: Vector3, sag: float, steps: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for index in range(steps + 1):
		var along := float(index) / float(steps)
		points.append(from.lerp(to, along) - Vector3(0, sag * 4.0 * along * (1.0 - along), 0))
	return points

## Outline of a mirror standing on its bottom edge, counter-clockwise.
static func mirror_outline(shape: String, size: Vector2) -> PackedVector2Array:
	var half := size.x * 0.5
	var points := PackedVector2Array()
	match shape:
		"oval":
			for index in range(18):
				var angle := TAU * float(index) / 18.0
				points.append(Vector2(cos(angle) * half, size.y * 0.5 + sin(angle) * size.y * 0.5))
		"gem":
			var cut := minf(half, size.y * 0.5) * 0.55
			points = PackedVector2Array([Vector2(half - cut, 0), Vector2(half, cut), Vector2(half, size.y - cut), Vector2(half - cut, size.y), Vector2(-half + cut, size.y), Vector2(-half, size.y - cut), Vector2(-half, cut), Vector2(-half + cut, 0)])
		_:
			# An arch: straight sides under a round head.
			points.append(Vector2(half, 0))
			for index in range(11):
				var angle := PI * float(index) / 10.0
				points.append(Vector2(cos(angle) * half, size.y - half + sin(angle) * half))
			points.append(Vector2(-half, 0))
	return points

## Hoop in the local XY plane around the frame origin (the sculpt frame is kept).
static func ring(sculpt: Kit.Sculpt, frame: Transform3D, radius: float, tint: Color, thickness := 0.06, sides := 12) -> void:
	for index in range(sides):
		var middle := TAU * (float(index) + 0.5) / float(sides)
		var chord := 2.0 * radius * sin(PI / float(sides)) + thickness * 0.5
		sculpt.box(frame * Vector3(cos(middle) * radius, sin(middle) * radius, 0), Vector3(chord, thickness, thickness), tint if index % 2 == 0 else tint.lightened(0.18), frame.basis * Basis(Vector3.BACK, middle + PI * 0.5))

## Lattice beam between two points: two chords and a zigzag between them.
static func truss(sculpt: Kit.Sculpt, from: Vector3, to: Vector3, depth := 0.34, paint := IRON) -> void:
	var run := to - from
	var length := run.length()
	if length < 0.05: return
	var along := run / length
	var side := along.cross(Vector3.BACK if absf(along.z) < 0.8 else Vector3.UP).normalized() * depth * 0.5
	line(sculpt, from + side, to + side, paint, 0.1)
	line(sculpt, from - side, to - side, paint, 0.1)
	var bays := maxi(1, roundi(length / (depth * 2.0)))
	for bay in bays:
		var a := from + run * (float(bay) / bays)
		var b := from + run * (float(bay + 1) / bays)
		var flip := 1.0 if bay % 2 == 0 else -1.0
		line(sculpt, a + side * flip, b - side * flip, paint.lightened(0.1), 0.055)


## A flat arrow, bar or number block painted on a floor, a hair above it.
static func paint_bar(sculpt: Kit.Sculpt, center: Vector3, size: Vector2, paint: Color, yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var u := turn.x * size.x * 0.5
	var v := turn.z * size.y * 0.5
	var at := center + Vector3(0, 0.014, 0)
	sculpt.quad(at - u - v, at + u - v, at + u + v, at - u + v, paint)


## Worn painted line; every few pieces are missing where feet have rubbed it off.
static func paint_line(sculpt: Kit.Sculpt, from: Vector3, to: Vector3, width: float, paint: Color, worn := 0.2) -> void:
	var run := to - from
	var pieces := maxi(1, roundi(run.length() / 0.5))
	for index in pieces:
		if ColdKit._chance(from + run * (float(index) / pieces) + Vector3(0.31, 0, 0.17)) < worn: continue
		paint_bar(sculpt, from + run * ((index + 0.5) / pieces), Vector2(run.length() / pieces + 0.01, width), paint, atan2(-run.z, run.x))


## Circle painted on the floor, broken where it has worn.
static func paint_circle(sculpt: Kit.Sculpt, center: Vector3, radius: float, width: float, paint: Color, worn := 0.15, sides := 40) -> void:
	for index in sides:
		if ColdKit._chance(center + Vector3(index * 0.73, radius, 0)) < worn: continue
		var angle := TAU * (index + 0.5) / sides
		paint_bar(sculpt, center + Vector3(cos(angle), 0, sin(angle)) * radius, Vector2(TAU * radius / sides + 0.01, width), paint, -angle + PI * 0.5)


## A measuring stick up a wall or frame: a tick every 10 cm, a long one every 50.
static func height_chart(sculpt: Kit.Sculpt, frame: Transform3D, height: float, paint := BONE) -> void:
	sculpt.frame = frame
	sculpt.box(Vector3(0, height * 0.5, 0), Vector3(0.16, height, 0.03), SOOT)
	for tick in int(height / 0.1):
		var long := tick % 5 == 0
		sculpt.box(Vector3(0.0 if long else 0.03, 0.05 + tick * 0.1, 0.02), Vector3(0.14 if long else 0.07, 0.022, 0.015), RED.lightened(0.15) if long else paint)
	sculpt.frame = Transform3D.IDENTITY


## One-way mirror in a steel frame, bottom edge at the frame origin, facing local
## +Z. `bend` reshapes the reflection (see circus_mirror.gdshader); a `bend` alpha
## of 0 shows the walker a moment late. Without `glass` the pane is only painted.
static func mirror(sculpt: Kit.Sculpt, glass: Glass, frame: Transform3D, shape: String, size: Vector2, bend: Color, backing := CHAR) -> void:
	var outline := mirror_outline(shape, size)
	sculpt.frame = frame
	if glass != null:
		glass.pane(frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.03)), outline, size, bend)
	else:
		for index in outline.size():
			var to := outline[(index + 1) % outline.size()]
			sculpt.tri(Vector3(0, size.y * 0.5, 0.03), Vector3(to.x, to.y, 0.03), Vector3(outline[index].x, outline[index].y, 0.03), Color("#3d4b54") if index % 2 == 0 else Color("#46565f"))
	var middle := Vector3(0, size.y * 0.5, -0.04)
	for index in outline.size():
		var from := outline[index]
		var to := outline[(index + 1) % outline.size()]
		var grown_from := Vector3(from.x, from.y, 0) + (Vector3(from.x, from.y, 0) - middle) * 0.1
		var grown_to := Vector3(to.x, to.y, 0) + (Vector3(to.x, to.y, 0) - middle) * 0.1
		sculpt.tri(middle, Vector3(grown_to.x, grown_to.y, -0.04), Vector3(grown_from.x, grown_from.y, -0.04), backing)
		sculpt.tri(middle - Vector3(0, 0, 0.05), Vector3(grown_from.x, grown_from.y, -0.09), Vector3(grown_to.x, grown_to.y, -0.09), backing.darkened(0.25))
		var edge := to - from
		sculpt.box(Vector3((from.x + to.x) * 0.5, (from.y + to.y) * 0.5, 0.02), Vector3(edge.length() + 0.06, 0.1, 0.14), IRON if index % 2 == 0 else IRON.lightened(0.08), Basis(Vector3.BACK, edge.angle()))
	# Clamps, and the camera behind the top edge that does the looking.
	for side: float in [-1.0, 1.0]:
		sculpt.box(Vector3(side * (size.x * 0.5 + 0.03), size.y * 0.5, 0.03), Vector3(0.14, 0.24, 0.18), STEEL)
		sculpt.box(Vector3(side * (size.x * 0.5 + 0.02), 0.08, 0.02), Vector3(0.2, 0.16, 0.2), CHAR)
	sculpt.box(Vector3(0, size.y + 0.15, 0.0), Vector3(0.3, 0.18, 0.26), CHAR)
	sculpt.tube(Vector3(0, size.y + 0.15, 0.17), 0.06, 0.07, 0.1, SOOT, 8, Basis(Vector3.RIGHT, PI * 0.5))
	sculpt.frame = Transform3D.IDENTITY


## Weighted steel feet for a mirror that stands free on the floor.
static func mirror_stand(sculpt: Kit.Sculpt, frame: Transform3D, width: float, lift: float) -> void:
	sculpt.frame = frame
	sculpt.box(Vector3(0, 0.05, 0), Vector3(width + 0.4, 0.1, 0.16), CHAR)
	for side: float in [-1.0, 1.0]:
		var x := side * (width * 0.5 + 0.1)
		sculpt.box(Vector3(x, 0.06, 0), Vector3(0.14, 0.12, 0.86), CHAR)
		sculpt.box(Vector3(x, 0.17, -0.3), Vector3(0.24, 0.14, 0.2), OLD_RED)
		sculpt.box(Vector3(x, lift * 0.5 + 0.3, -0.05), Vector3(0.09, lift + 0.6, 0.09), IRON)
		sculpt.box(Vector3(x, 0.4, -0.2), Vector3(0.05, 0.8, 0.05), IRON, Basis(Vector3.RIGHT, 0.55))
	sculpt.frame = Transform3D.IDENTITY


## Bench of numbered steel seats facing local +Z, on a stepped riser.
static func bench(cold: ColdKit, at: Vector3, width: float, seat: float, first_number: int) -> void:
	cold.slab("plates", at + Vector3(0, (seat - 0.3) * 0.5, 0.02), Vector3(width + 0.1, seat - 0.3, 0.74), CHAR.lightened(0.12))
	var sculpt := cold.kit.detail
	var seats := roundi(width / 0.55)
	for index in seats:
		var x := (index + 0.5) * width / seats - width * 0.5
		var spot := at + Vector3(x, 0, 0)
		var worn := ColdKit._chance(spot)
		var shell := OLD_RED.lerp(IRON, 0.75 if worn < 0.3 else worn * 0.3)
		sculpt.box(spot + Vector3(0, seat, 0.04), Vector3(0.46, 0.07, 0.44), shell)
		sculpt.box(spot + Vector3(0, seat + 0.3, -0.2), Vector3(0.46, 0.5, 0.06), shell.darkened(0.15), Basis(Vector3.RIGHT, -0.12))
		sculpt.box(spot + Vector3(0, seat - 0.16, 0.0), Vector3(0.08, 0.28, 0.3), CHAR)
		if (index + first_number) % 3 != 0:
			sculpt.box(spot + Vector3(0, seat - 0.05, 0.268), Vector3(0.14, 0.08, 0.01), BONE)
	sculpt.box(at + Vector3(0, seat - 0.24, 0.38), Vector3(width + 0.12, 0.05, 0.05), STEEL)


## Row of siren horns on a steel cart where the steam organ used to play.
static func siren_organ(cold: ColdKit, at: Vector3) -> void:
	cold.slab("panel", at + Vector3(0, 0.78, 0), Vector3(2.6, 0.8, 1.1), Color("#5b6668"))
	var sculpt := cold.kit.detail
	sculpt.frame = Transform3D(Basis.IDENTITY, at)
	sculpt.box(Vector3(0, 0.34, 0), Vector3(2.8, 0.12, 1.24), CHAR)
	sculpt.box(Vector3(0, 1.22, 0), Vector3(2.76, 0.08, 1.2), CHAR)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.5, 0.5]:
			sculpt.tube(Vector3(side * 1.0, 0.18, z), 0.18, 0.18, 0.12, SOOT, 10, Basis(Vector3.RIGHT, PI * 0.5))
	# The old keyboard is still there, wired to the relays.
	sculpt.box(Vector3(0, 1.2, 0.66), Vector3(1.6, 0.08, 0.26), OLD_RED)
	for key in 9:
		sculpt.box(Vector3(-0.64 + 0.16 * key, 1.255, 0.68), Vector3(0.12, 0.03, 0.2), BONE if key != 4 else SOOT)
	for bank in 3:
		sculpt.box(Vector3(-0.8 + bank * 0.8, 0.8, 0.565), Vector3(0.62, 0.5, 0.02), Color("#404a4c"))
		for slot in 3: sculpt.box(Vector3(-0.8 + bank * 0.8, 0.66 + slot * 0.14, 0.58), Vector3(0.46, 0.04, 0.02), SOOT)
	for horn in 7:
		var across := float(horn - 3) / 3.0
		var reach := 1.55 - 0.7 * across * across
		var foot := Vector3(across * 1.08, 1.24, -0.2)
		sculpt.tube(foot + Vector3(0, reach * 0.5, 0), 0.05, 0.05, reach, STEEL, 6)
		var aim := Basis(Vector3.UP, across * 0.55) * Basis(Vector3.RIGHT, PI * 0.5 - 0.12)
		var mouth := foot + Vector3(0, reach, 0)
		sculpt.tube(mouth + aim * Vector3(0, 0.16, 0), 0.07, 0.27 - absf(across) * 0.06, 0.4, BONE.darkened(0.12 * float(horn % 2)), 10, aim)
		sculpt.tube(mouth + aim * Vector3(0, 0.365, 0), 0.22 - absf(across) * 0.05, 0.22 - absf(across) * 0.05, 0.02, SOOT, 10, aim)
		sculpt.tube(mouth - aim * Vector3(0, 0.12, 0), 0.11, 0.09, 0.2, CHAR, 8, aim)
	sculpt.frame = Transform3D.IDENTITY
	cold.kit.contact(at, 3.2, 1.7)


## Registration window facing local +Z: a guard booth with a slot and a bent grille.
static func register_booth(cold: ColdKit, at: Vector3) -> void:
	cold.slab("corrugated", at + Vector3(0, 0.55, 0), Vector3(2.0, 1.1, 1.5), Color("#4d585b"))
	cold.slab("corrugated", at + Vector3(0, 1.7, -0.56), Vector3(2.0, 1.3, 0.36), Color("#414b4e"))
	cold.slab("panel", at + Vector3(0, 2.42, 0.1), Vector3(2.4, 0.16, 1.9), CHAR)
	var sculpt := cold.kit.detail
	sculpt.frame = Transform3D(Basis.IDENTITY, at)
	for side: float in [-1.0, 1.0]:
		sculpt.box(Vector3(side * 0.95, 1.72, 0.7), Vector3(0.1, 1.28, 0.1), IRON)
		sculpt.box(Vector3(side * 0.95, 1.72, 0.1), Vector3(0.06, 1.28, 1.2), CHAR)
	sculpt.box(Vector3(0, 1.13, 0.4), Vector3(2.12, 0.07, 1.0), STEEL)
	for bar in 9:
		if bar == 5: continue
		sculpt.box(Vector3(-0.8 + bar * 0.2, 1.74, 0.72), Vector3(0.03, 1.16, 0.03), STEEL, Basis(Vector3.BACK, 0.22 if bar == 4 else 0.0))
	# A clerk's stool, a stamp and the pile of forms nobody collected.
	sculpt.tube(Vector3(-0.3, 1.3, -0.1), 0.2, 0.2, 0.06, OLD_RED, 10)
	sculpt.box(Vector3(0.5, 1.22, 0.45), Vector3(0.34, 0.12, 0.26), BONE, Basis(Vector3.UP, 0.2))
	sculpt.box(Vector3(0.52, 1.31, 0.45), Vector3(0.32, 0.05, 0.24), BONE.lightened(0.15), Basis(Vector3.UP, -0.15))
	sculpt.tube(Vector3(0.05, 1.22, 0.55), 0.05, 0.05, 0.1, SOOT, 6)
	sculpt.box(Vector3(0, 0.62, 0.77), Vector3(0.9, 0.5, 0.03), BONE.darkened(0.3))
	for row in 4: sculpt.box(Vector3(-0.05 * (row % 2), 0.78 - row * 0.1, 0.79), Vector3(0.7 - 0.12 * (row % 3), 0.03, 0.01), SOOT)
	sculpt.frame = Transform3D.IDENTITY
	cold.kit.contact(at, 2.6, 2.1)


## Training console facing local +Z with its glass at screen_center(). `trim`
## is the one strip of colour that tells a cabinet from its neighbours.
static func console(sculpt: Kit.Sculpt, frame: Transform3D, trim: Color) -> void:
	sculpt.frame = frame
	sculpt.box(Vector3(0, 0.07, 0), Vector3(1.3, 0.14, 0.92), SOOT)
	for tooth in 6: sculpt.box(Vector3(-0.5 + tooth * 0.2, 0.07, 0.465), Vector3(0.1, 0.1, 0.012), ColdKit.HAZARD.darkened(0.25))
	sculpt.box(Vector3(0, 0.52, -0.02), Vector3(1.08, 0.78, 0.72), IRON)
	sculpt.box(Vector3(0, 0.52, 0.35), Vector3(0.84, 0.6, 0.03), CHAR)
	sculpt.box(Vector3(0, 0.36, 0.375), Vector3(0.36, 0.05, 0.02), SOOT)
	sculpt.box(Vector3(0.3, 0.62, 0.375), Vector3(0.12, 0.16, 0.02), trim)
	sculpt.box(Vector3(0, 0.95, 0.12), Vector3(1.16, 0.1, 1.0), CHAR.lightened(0.08), Basis(Vector3.RIGHT, 0.12))
	sculpt.box(Vector3(0, 0.985, 0.6), Vector3(1.16, 0.05, 0.05), trim, Basis(Vector3.RIGHT, 0.12))
	# One lever, one button: the games ask for nothing else.
	sculpt.tube(Vector3(-0.28, 1.06, 0.4), 0.09, 0.08, 0.06, SOOT, 10)
	sculpt.tube(Vector3(0.24, 1.04, 0.42), 0.12, 0.12, 0.04, SOOT, 10)
	sculpt.tube(Vector3(0.24, 1.08, 0.42), 0.085, 0.08, 0.06, trim.lightened(0.2), 10)
	# The hood round the glass leans back a little so the camera looks into it.
	var lean := Basis(Vector3.RIGHT, -0.2)
	sculpt.box(Vector3(0, 1.46, -0.16), Vector3(1.0, 0.96, 0.4), CHAR, lean)
	for side: float in [-1.0, 1.0]:
		sculpt.box(Vector3(side * 0.47, 1.47, 0.08), Vector3(0.1, 0.98, 0.16), IRON, lean)
		sculpt.box(Vector3(side * 0.54, 0.55, 0.0), Vector3(0.05, 0.84, 0.78), trim.darkened(0.3))
		sculpt.box(Vector3(side * 0.56, 2.12, -0.24), Vector3(0.07, 0.5, 0.07), IRON)
	sculpt.box(Vector3(0, 1.97, -0.02), Vector3(1.06, 0.08, 0.34), IRON, lean)
	sculpt.frame = Transform3D.IDENTITY


static func console_glass(frame: Transform3D) -> Transform3D:
	return frame * Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 1.475, 0.07))


## Steel cage on a flatbed, its long barred side facing local +Z.
static func cage(cold: ColdKit, at: Vector3, yaw: float, length := 3.6, roof := OLD_RED) -> void:
	var frame := Transform3D(Basis(Vector3.UP, yaw), at)
	cold.slab("plates", frame * Vector3(0, 0.62, 0), Vector3(length + 0.2, 0.2, 1.9), CHAR.lightened(0.15), yaw)
	cold.slab("corrugated", frame * Vector3(0, 2.72, 0), Vector3(length + 0.3, 0.16, 2.05), roof, yaw)
	cold.slab("planks", frame * Vector3(0, 1.68, -0.88), Vector3(length, 1.92, 0.08), CHAR.lightened(0.05), yaw)
	var sculpt := cold.kit.detail
	sculpt.frame = frame
	var bars := int(length / 0.24)
	for bar in bars + 1:
		var bent := 0.14 if (bar * 7) % 11 == 3 else 0.0
		sculpt.box(Vector3(-length * 0.5 + length * bar / bars, 1.68, 0.9), Vector3(0.045, 1.94, 0.045), STEEL, Basis(Vector3.BACK, bent))
	for side: float in [-1.0, 1.0]:
		for bar in 6: sculpt.box(Vector3(side * length * 0.5, 1.68, -0.75 + bar * 0.3), Vector3(0.045, 1.94, 0.045), STEEL)
		for axle: float in [-1.0, 1.0]:
			var hub := Vector3(axle * (length * 0.5 - 0.7), 0.36, side * 0.8)
			sculpt.tube(hub, 0.36, 0.36, 0.24, SOOT, 12, Basis(Vector3.RIGHT, PI * 0.5))
			sculpt.tube(hub + Vector3(0, 0, side * 0.125), 0.16, 0.16, 0.02, IRON, 8, Basis(Vector3.RIGHT, PI * 0.5))
	sculpt.box(Vector3(length * 0.5 + 0.6, 0.5, 0), Vector3(1.1, 0.1, 0.12), IRON)
	sculpt.box(Vector3(0, 2.6, 0.95), Vector3(length + 0.2, 0.09, 0.08), roof.lightened(0.1))
	sculpt.frame = Transform3D.IDENTITY
	cold.kit.contact(at, length + 0.8, 2.6, frame.basis)


## Mast for a tracking camera; returns where its head turns.
static func camera_mast(sculpt: Kit.Sculpt, ground: Vector3, height: float) -> Vector3:
	sculpt.box(ground + Vector3(0, 0.12, 0), Vector3(0.6, 0.24, 0.6), CHAR)
	sculpt.tube(ground + Vector3(0, height * 0.5, 0), 0.08, 0.055, height, IRON, 8)
	sculpt.box(ground + Vector3(0, 1.1, 0.12), Vector3(0.3, 0.44, 0.18), CHAR)
	sculpt.box(ground + Vector3(0.0, height - 0.5, 0), Vector3(0.7, 0.05, 0.05), IRON)
	sculpt.box(ground + Vector3(0.0, height, 0), Vector3(0.2, 0.08, 0.2), STEEL)
	return ground + Vector3(0, height + 0.22, 0)


## Three lenses on one yoke, looking along local +Z.
static func camera_head_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3(0, 0, 0), Vector3(0.86, 0.1, 0.16), IRON)
	for index in 3:
		var x := -0.31 + 0.31 * index
		var drop := 0.08 if index == 1 else -0.02
		sculpt.box(Vector3(x, drop + 0.12, 0.08), Vector3(0.24, 0.24, 0.56), BONE.darkened(0.3 + 0.1 * float(index % 2)))
		sculpt.box(Vector3(x, drop + 0.26, 0.14), Vector3(0.28, 0.03, 0.68), CHAR)
		sculpt.tube(Vector3(x, drop + 0.12, 0.4), 0.09, 0.1, 0.12, SOOT, 8, Basis(Vector3.RIGHT, PI * 0.5))
		sculpt.tube(Vector3(x, drop + 0.12, 0.465), 0.06, 0.06, 0.01, Color("#5f7f92"), 8, Basis(Vector3.RIGHT, PI * 0.5))
	return sculpt.mesh()


## Stack of spare mirror panes leaning in a rack.
static func mirror_rack(sculpt: Kit.Sculpt, at: Vector3, yaw: float) -> void:
	sculpt.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	for side: float in [-1.0, 1.0]:
		sculpt.box(Vector3(side * 0.85, 0.08, 0), Vector3(0.12, 0.16, 1.2), CHAR)
		sculpt.box(Vector3(side * 0.85, 0.8, -0.45), Vector3(0.1, 1.5, 0.1), IRON)
	for pane in 4:
		var lean := Basis(Vector3.RIGHT, -0.28 - 0.03 * pane)
		var color := Color("#51626c") if pane % 2 == 0 else Color("#3c4a53")
		sculpt.box(Vector3(0.1 * (pane % 2), 0.92, -0.28 + pane * 0.16), Vector3(1.5 - 0.16 * pane, 1.6 - 0.12 * pane, 0.045), color, lean)
		sculpt.box(Vector3(0.1 * (pane % 2) - 0.2, 1.0, -0.25 + pane * 0.16), Vector3(0.1, 1.3 - 0.12 * pane, 0.048), color.lightened(0.25), lean * Basis(Vector3.BACK, -0.35))
	sculpt.frame = Transform3D.IDENTITY


static func spool(sculpt: Kit.Sculpt, at: Vector3, radius := 0.55, yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	var hub := at + Vector3(0, radius, 0)
	for side: float in [-0.28, 0.28]: sculpt.tube(hub + turn * Vector3(0, side, 0), radius, radius, 0.06, Color("#5a4a38"), 14, turn)
	sculpt.tube(hub, radius * 0.72, radius * 0.72, 0.5, SOOT, 12, turn)
	sculpt.tube(hub + turn * Vector3(0, 0.32, 0), 0.1, 0.1, 0.03, IRON, 8, turn)


## Four-drawer steel cabinet; `open` pulls one drawer out.
static func file_cabinet(sculpt: Kit.Sculpt, at: Vector3, yaw := 0.0, open := -1, paint := Color("#56635f")) -> void:
	sculpt.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	sculpt.box(Vector3(0, 0.72, 0), Vector3(0.52, 1.44, 0.6), paint)
	for drawer in 4:
		var out := 0.34 if drawer == open else 0.0
		var y := 0.2 + drawer * 0.34
		sculpt.box(Vector3(0, y, 0.31 + out), Vector3(0.46, 0.3, 0.03), paint.lightened(0.12))
		sculpt.box(Vector3(0, y + 0.03, 0.335 + out), Vector3(0.14, 0.05, 0.02), BONE)
		if out > 0.0:
			sculpt.box(Vector3(0, y - 0.02, 0.3 + out * 0.5), Vector3(0.44, 0.22, out), paint.darkened(0.3))
			for page in 5: sculpt.box(Vector3(0, y + 0.1, 0.32 + page * 0.055), Vector3(0.36, 0.14, 0.02), BONE.darkened(0.08 * (page % 3)))
	sculpt.frame = Transform3D.IDENTITY
