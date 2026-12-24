extends RefCounted
## Machines and fittings of the sweetener plant. Each builder draws through the
## region's ColdKit, so textured masses batch and small steel merges into one
## mesh. Anything liquid goes into the shared Pools mesh, the only thing here
## with a colour of its own.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const WHITE := Color("#e0dccf")
## Fresh white enamel under the dirt; above 1 so the worn texture still ends up pale.
const PALE := Color(1.22, 1.19, 1.11)
const CHALK := Color("#f2efe6")
const LEAD := Color("#8d959a")
const STEEL := Color("#5b656b")
const INK := Color("#22272b")
const RUST := Color("#74412a")
const TOXIC := Color("#ff3d8f")
const STAIN := Color("#8f2b57")
const TEMPERATURE_TONES: Array[Color] = [Color("#aebcc4"), Color("#d8668f"), Color("#ff2f86")]
## Colours the old park painted on sweets; only the last wrappers still have them.
const FADED: Array[Color] = [Color("#a56a6e"), Color("#a3986f"), Color("#71897f"), Color("#8a8292")]


## Every open surface of syrup, merged into one mesh: channels, tanks, runs, spills.
class Pools:
	## Solid lumps that shine like the syrup does: flasks, sight glasses, drops.
	var stock := Kit.Sculpt.new()
	var _tool := SurfaceTool.new()

	func _init() -> void:
		_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	func _corner(at: Vector3, uv: Vector2, lane: float, normal: Vector3) -> void:
		_tool.set_normal(normal)
		_tool.set_uv(uv)
		_tool.set_uv2(Vector2(lane, 0))
		_tool.add_vertex(at)

	## Level round surface. `ragged` above 0 makes a spill with an uneven edge.
	func disc(center: Vector3, radius: float, ragged := 0.0, sides := 22, squash := 1.0) -> void:
		for side in sides:
			var rim: Array[Vector3] = []
			for step in 2:
				var angle := TAU * float(side + step) / float(sides)
				var reach := radius * (1.0 + ragged * (sin(angle * 3.0 + center.x * 5.0) * 0.6 + sin(angle * 5.0 + center.z * 3.0) * 0.4))
				rim.append(center + Vector3(cos(angle) * reach, 0, sin(angle) * reach * squash))
			_corner(rim[1], Vector2(rim[1].x, rim[1].z), 0.0, Vector3.UP)
			_corner(center, Vector2(center.x, center.z), 0.5, Vector3.UP)
			_corner(rim[0], Vector2(rim[0].x, rim[0].z), 0.0, Vector3.UP)

	## Strip between two rails, flowing from the first point to the last.
	func strip(left: PackedVector3Array, right: PackedVector3Array) -> void:
		var along := 0.0
		for index in left.size() - 1:
			var step := ((left[index + 1] + right[index + 1]) * 0.5).distance_to((left[index] + right[index]) * 0.5)
			var normal := (left[index + 1] - left[index]).cross(right[index] - left[index]).normalized()
			var wide := [left[index].distance_to(right[index]), left[index + 1].distance_to(right[index + 1])]
			for corner: Array in [[right[index], 1.0, 0], [right[index + 1], 1.0, 1], [left[index + 1], 0.0, 1], [right[index], 1.0, 0], [left[index + 1], 0.0, 1], [left[index], 0.0, 0]]:
				_corner(corner[0], Vector2(float(corner[1]) * float(wide[corner[2]]), along + step * float(corner[2])), corner[1], normal)
			along += step

	## Overflow running down the outside of an upright drum, `angle` 0 facing +X.
	func run_down(foot: Vector3, radius: float, top: float, bottom: float, angle: float, width: float) -> void:
		var left := PackedVector3Array()
		var right := PackedVector3Array()
		for step in 5:
			var share := float(step) / 4.0
			var half := width * 0.5 * (1.0 - 0.35 * sin(share * 5.0 + angle * 3.0) * share) / radius
			var y := lerpf(top, bottom, share)
			var reach := radius + (0.05 if step > 0 else -0.06)
			for side: float in [1.0, -1.0]:
				var turn := angle + half * side
				(left if side > 0.0 else right).append(foot + Vector3(cos(turn) * reach, y, sin(turn) * reach))
		strip(left, right)

	func mesh() -> ArrayMesh:
		return _tool.commit()


# --- Tanks ------------------------------------------------------------------------

## Closed storage tank: plinth, banded drum, domed cap, ladder, manhole, dribbles.
static func tank(cold: ColdKit, at: Vector3, diameter: float, height: float, paint: Color, number: String, yaw := 0.0) -> void:
	var detail := cold.kit.detail
	var radius := diameter * 0.5
	cold.drum("concrete", at + Vector3(0, 0.2, 0), diameter + 0.7, 0.4, WHITE.darkened(0.25))
	cold.drum("panel", at + Vector3(0, 0.4 + height * 0.5, 0), diameter, height, paint)
	cold.dome("panel", at + Vector3(0, 0.4 + height, 0), diameter, diameter * 0.17, paint.darkened(0.08))
	for band: float in [0.02, 0.36, 0.7, 0.98]:
		detail.tube(at + Vector3(0, 0.4 + height * band, 0), radius + 0.05, radius + 0.05, 0.09, LEAD.darkened(0.35), 20)
	var turn := Basis(Vector3.UP, yaw)
	cold.ladder(at + turn * Vector3(radius * 0.62, 0.3, radius * 0.86), height + 0.4, yaw, STEEL)
	# Safety hoops round the climb.
	for hoop in int(height / 0.9):
		detail.box(at + turn * Vector3(radius * 0.62, 1.9 + hoop * 0.9, radius * 0.86 + 0.42), Vector3(0.62, 0.05, 0.05), STEEL, turn)
		for side: float in [-0.3, 0.3]:
			detail.box(at + turn * Vector3(radius * 0.62 + side, 1.9 + hoop * 0.9, radius * 0.86 + 0.2), Vector3(0.05, 0.05, 0.44), STEEL, turn)
	# Manhole, sight glass and the pipe stub it feeds from.
	var face_on := turn * Basis(Vector3.RIGHT, PI * 0.5)
	var front := at + turn * Vector3(0, 0, radius)
	detail.tube(front + Vector3(0, 1.15, 0.02), 0.42, 0.42, 0.14, LEAD.darkened(0.15), 14, face_on)
	for bolt in 8:
		var out := Basis(Vector3.BACK, TAU * bolt / 8.0) * Vector3(0.34, 0, 0)
		detail.box(front + Vector3(0, 1.15, 0.1) + turn * out, Vector3(0.06, 0.06, 0.05), INK, turn)
	if not number.is_empty():
		var label := cold.stencil(number, front + Vector3(0, 0, 0), 0.95, INK)
		label.position = front + Vector3(0, 0.4 + height * 0.55, 0) + turn * Vector3(0, 0, 0.09)
		label.basis = turn


## Open vat boiling over, on a steel frame above a catch tray. Returns the middle
## of its surface.
static func vat(cold: ColdKit, pools: Pools, at: Vector3, diameter: float, height: float) -> Vector3:
	var detail := cold.kit.detail
	var radius := diameter * 0.5
	for corner in 6:
		var out := Basis(Vector3.UP, TAU * (corner + 0.5) / 6.0) * Vector3(radius * 0.92, 0, 0)
		detail.box(at + out + Vector3(0, 0.34, 0), Vector3(0.14, 0.68, 0.14), INK)
	cold.slab("concrete", at + Vector3(0, 0.07, 0), Vector3(diameter + 0.5, 0.14, diameter + 0.5), WHITE.darkened(0.3))
	cold.taper("panel", at + Vector3(0, 0.36, 0), diameter, 0.34, LEAD.darkened(0.2), true, 0.55)
	cold.drum("panel", at + Vector3(0, 0.7 + (height - 0.7) * 0.5, 0), diameter, height - 0.7, PALE)
	for band: float in [0.72, 1.3, height - 0.1]:
		detail.tube(at + Vector3(0, band, 0), radius + 0.05, radius + 0.05, 0.08, LEAD.darkened(0.4), 20)
	# The rim stands proud, so the surface reads as brim-full.
	for piece in 20:
		var turn := Basis(Vector3.UP, TAU * piece / 20.0)
		detail.box(at + turn * Vector3(radius, height + 0.03, 0), Vector3(0.1, 0.12, radius * 0.33), LEAD, turn)
	pools.disc(at + Vector3(0, height + 0.02, 0), radius - 0.03)
	for spill: Array in [[1.15, 0.5], [1.75, 0.26], [2.25, 0.38]]:
		pools.run_down(at, radius, height + 0.08, 0.12, float(spill[0]), float(spill[1]))
	pools.disc(at + Vector3(0.1, 0.152, radius + 0.15), radius * 0.72, 0.22, 20, 0.6)
	gauge(detail, at + Vector3(-radius * 0.5, 1.35, radius * 0.9), 0.8)
	return at + Vector3(0, height + 0.04, 0)


## Upright dosing tank with a hose rack on its side.
static func dosing_tank(cold: ColdKit, pools: Pools, at: Vector3, paint: Color, level: float) -> void:
	var detail := cold.kit.detail
	for foot in 3:
		var out := Basis(Vector3.UP, TAU * foot / 3.0 + 0.5) * Vector3(0.5, 0, 0)
		detail.box(at + out + Vector3(0, 0.3, 0), Vector3(0.1, 0.6, 0.1), INK)
	cold.taper("panel", at + Vector3(0, 0.3, 0), 1.3, 0.4, paint.darkened(0.2), true, 0.3)
	cold.drum("panel", at + Vector3(0, 1.75, 0), 1.3, 2.1, paint)
	cold.dome("panel", at + Vector3(0, 2.8, 0), 1.3, 0.34, paint.darkened(0.1))
	for band: float in [0.78, 1.7, 2.76]: detail.tube(at + Vector3(0, band, 0), 0.68, 0.68, 0.07, LEAD.darkened(0.4), 18)
	detail.tube(at + Vector3(0, 3.2, 0), 0.12, 0.12, 0.3, STEEL, 8)
	# Sight glass: the only honest instrument in the building.
	detail.box(at + Vector3(0.2, 1.7, 0.63), Vector3(0.18, 1.6, 0.07), INK)
	pools.stock.box(at + Vector3(0.2, 0.95 + 0.72 * level, 0.67), Vector3(0.09, 1.44 * level, 0.03), TOXIC)
	gauge(detail, at + Vector3(-0.3, 2.3, 0.6), level * 1.6 - 0.8, 0.17)
	valve(detail, at + Vector3(-0.3, 1.15, 0.6))
	cold.kit.contact(at, 1.8, 1.6)


## The old giant gumball machine, still on its red coin base, now a culture tank.
## Returns the globe's centre and radius; the glass itself is drawn by the caller.
static func culture_globe(cold: ColdKit, pools: Pools, at: Vector3) -> Dictionary:
	const RADIUS := 1.75
	var detail := cold.kit.detail
	cold.slab("concrete", at + Vector3(0, 0.2, 0), Vector3(4.2, 0.4, 3.6), WHITE.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		detail.box(at + Vector3(side * 1.98, 0.42, 0), Vector3(0.16, 0.05, 3.5), INK)
	# Its old paint: red and cream, mostly gone.
	cold.drum("panel", at + Vector3(0, 0.95, 0), 2.7, 1.1, Color("#b05a58"))
	cold.taper("panel", at + Vector3(0, 1.5, 0), 2.7, 0.42, WHITE.darkened(0.12), false, 0.74)
	for band: float in [0.45, 1.48, 1.92]: detail.tube(at + Vector3(0, band, 0), 1.42 if band < 1.9 else 1.06, 1.42 if band < 1.9 else 1.06, 0.1, LEAD.darkened(0.35), 20)
	detail.box(at + Vector3(0, 1.02, 1.36), Vector3(0.9, 0.8, 0.08), LEAD)
	detail.box(at + Vector3(0, 1.22, 1.42), Vector3(0.08, 0.26, 0.04), INK)
	detail.box(at + Vector3(0, 0.66, 1.42), Vector3(0.7, 0.36, 0.16), INK)
	var center := at + Vector3(0, 1.95 + RADIUS * 0.9, 0)
	# Cradle ring and four clamps, then the lid with its feed.
	for clamp in 4:
		var turn := Basis(Vector3.UP, TAU * (clamp + 0.5) / 4.0)
		detail.box(at + turn * Vector3(1.32, 2.4, 0), Vector3(0.14, 1.1, 0.24), STEEL, turn * Basis(Vector3.BACK, -0.42))
		detail.box(center + turn * Vector3(1.78, 0.0, 0), Vector3(0.12, 1.5, 0.2), STEEL, turn)
	detail.tube(center + Vector3(0, 0, 0), 1.82, 1.82, 0.1, LEAD.darkened(0.3), 24)
	cold.drum("panel", center + Vector3(0, RADIUS * 0.96, 0), 1.7, 0.34, Color("#b05a58"))
	detail.tube(center + Vector3(0, RADIUS * 0.96 + 0.22, 0), 0.9, 0.9, 0.1, LEAD, 18)
	detail.tube(center + Vector3(0, RADIUS * 0.96 + 0.5, 0), 0.22, 0.22, 0.5, STEEL, 10)
	pools.disc(at + Vector3(0.5, 0.415, 1.55), 0.7, 0.25, 18, 0.45)
	return {"centre": center, "radius": RADIUS}


## Three-legged centrifuge; the basket inside is a separate, spinning mesh.
static func centrifuge(cold: ColdKit, at: Vector3) -> void:
	var detail := cold.kit.detail
	cold.slab("concrete", at + Vector3(0, 0.1, 0), Vector3(2.7, 0.2, 2.6), WHITE.darkened(0.3))
	for foot in 3:
		var out := Basis(Vector3.UP, TAU * foot / 3.0 + PI * 0.5) * Vector3(1.24, 0, 0)
		cold.drum("panel", at + out + Vector3(0, 0.5, 0), 0.36, 0.8, INK.lightened(0.25))
		detail.tube(at + out + Vector3(0, 0.96, 0), 0.24, 0.12, 0.14, STEEL, 10)
	cold.taper("panel", at + Vector3(0, 0.28, 0), 2.1, 0.3, LEAD.darkened(0.25), true, 0.6)
	# The casing is a ring wall, so the basket and its glow show from above.
	for piece in 24:
		var turn := Basis(Vector3.UP, TAU * piece / 24.0)
		cold.slab("panel", at + turn * Vector3(1.04, 0.92, 0), Vector3(0.1, 0.72, 0.29), WHITE, TAU * piece / 24.0)
	for band: float in [0.62, 1.26]: detail.tube(at + Vector3(0, band, 0), 1.12, 1.12, 0.07, LEAD.darkened(0.35), 24)
	# Hinged lid thrown back against its stay.
	var lid := Basis(Vector3.RIGHT, -1.15)
	detail.tube(at + Vector3(0, 1.72, -1.24), 1.06, 1.06, 0.09, WHITE.darkened(0.12), 24, lid)
	detail.tube(at + Vector3(0, 1.72, -1.24) + lid * Vector3(0, 0.08, 0), 0.4, 0.34, 0.12, STEEL, 12, lid)
	# Drive housing.
	cold.slab("panel", at + Vector3(-1.32, 0.55, -0.75), Vector3(0.6, 0.9, 0.7), LEAD.darkened(0.1))
	cold.kit.contact(at, 3.2, 3.1)


static func centrifuge_basket_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.02, 0), 0.9, 0.9, 0.05, STAIN.darkened(0.3), 20)
	sculpt.tube(Vector3(0, 0.22, 0), 0.24, 0.1, 0.44, LEAD, 10)
	for rib in 14:
		var turn := Basis(Vector3.UP, TAU * rib / 14.0)
		sculpt.box(turn * Vector3(0.9, 0.24, 0), Vector3(0.05, 0.46, 0.14), LEAD.darkened(0.15 + 0.25 * float(rib % 2)), turn)
		if rib % 2 == 0: sculpt.box(turn * Vector3(0.55, 0.07, 0), Vector3(0.6, 0.06, 0.05), TOXIC, turn)
	# A button and a scrap of wrapper nobody fished out.
	sculpt.tube(Vector3(0.5, 0.08, 0.3), 0.08, 0.08, 0.05, CHALK, 8)
	sculpt.box(Vector3(-0.4, 0.08, -0.34), Vector3(0.24, 0.03, 0.16), FADED[1], Basis(Vector3.UP, 0.7))
	return sculpt.mesh()


# --- Lines -------------------------------------------------------------------------

## Raised belt between two points at ground height along Z.
static func conveyor(cold: ColdKit, from: Vector3, to: Vector3, belt_y: float) -> void:
	var detail := cold.kit.detail
	var length := absf(to.z - from.z)
	var middle := (from + to) * 0.5
	cold.slab("plates", Vector3(middle.x, belt_y - 0.05, middle.z), Vector3(1.0, 0.08, length), INK.lightened(0.18))
	cold.slab("panel", Vector3(middle.x, belt_y - 0.24, middle.z), Vector3(1.12, 0.26, length - 0.3), LEAD.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		detail.box(Vector3(middle.x + side * 0.57, belt_y + 0.06, middle.z), Vector3(0.07, 0.16, length + 0.1), WHITE.darkened(0.18))
	var legs := maxi(2, roundi(length / 1.6))
	for index in legs + 1:
		var z := lerpf(from.z, to.z, float(index) / legs)
		for side: float in [-1.0, 1.0]:
			detail.box(Vector3(middle.x + side * 0.46, (belt_y - 0.3 + from.y) * 0.5, z), Vector3(0.09, belt_y - 0.3 - from.y, 0.09), STEEL.darkened(0.2))
		detail.box(Vector3(middle.x, from.y + 0.14, z), Vector3(0.94, 0.06, 0.06), STEEL.darkened(0.3))
	for z: float in [from.z, to.z]:
		detail.tube(Vector3(middle.x, belt_y - 0.09, z), 0.1, 0.1, 1.24, STEEL.lightened(0.15), 10, Basis(Vector3.BACK, PI * 0.5))
	cold.kit.contact(Vector3(middle.x, from.y, middle.z), 1.5, length + 0.4)


## Hooded tunnel at either end of a line, with rubber strips over its mouth.
static func hood(cold: ColdKit, at: Vector3, size: Vector3, paint: Color) -> void:
	var detail := cold.kit.detail
	cold.slab("panel", at + Vector3(0, size.y * 0.5, 0), size, paint)
	detail.box(at + Vector3(0, size.y + 0.03, 0), Vector3(size.x + 0.1, 0.08, size.z + 0.1), LEAD.darkened(0.3))
	for face: float in [-1.0, 1.0]:
		detail.box(at + Vector3(0, size.y * 0.5 + 0.12, face * (size.z * 0.5 + 0.005)), Vector3(1.1, size.y * 0.52, 0.02), INK.darkened(0.4))
		for strip in 6:
			detail.box(at + Vector3(-0.45 + 0.18 * strip, size.y * 0.54 + 0.04 * float(strip % 2), face * (size.z * 0.5 + 0.03)), Vector3(0.15, size.y * 0.42, 0.02), INK if strip % 2 == 0 else INK.lightened(0.12))


## Tablet press over the belt; the ram is separate.
static func press_frame(cold: ColdKit, at: Vector3) -> void:
	var detail := cold.kit.detail
	for side: float in [-1.0, 1.0]:
		cold.slab("panel", at + Vector3(side * 0.86, 1.25, 0), Vector3(0.34, 2.5, 0.8), LEAD)
		cold.slab("concrete", at + Vector3(side * 0.86, 0.12, 0), Vector3(0.6, 0.24, 1.1), WHITE.darkened(0.35))
		detail.tube(at + Vector3(side * 0.6, 1.6, 0.2), 0.05, 0.05, 1.8, CHALK.darkened(0.2), 8)
	cold.slab("panel", at + Vector3(0, 2.75, 0), Vector3(2.3, 0.7, 1.1), WHITE)
	cold.drum("panel", at + Vector3(0, 3.3, 0), 0.8, 0.5, LEAD.darkened(0.2))
	detail.box(at + Vector3(0, 2.4, 0), Vector3(2.4, 0.08, 1.2), INK)
	gauge(detail, at + Vector3(-0.7, 2.76, 0.58), 0.9, 0.2)
	cold.kit.contact(at, 2.8, 1.7)


static func press_head_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.8, 0), 0.12, 0.12, 1.4, CHALK.darkened(0.15), 10)
	sculpt.tube(Vector3(0, 0.2, 0), 0.42, 0.24, 0.26, STEEL, 12)
	sculpt.tube(Vector3(0, 0.04, 0), 0.45, 0.45, 0.08, INK.lightened(0.2), 12)
	return sculpt.mesh()


## Wrapping machine that stopped with the paper still in it.
static func wrapper(cold: ColdKit, at: Vector3) -> void:
	hood(cold, at, Vector3(1.7, 1.45, 1.6), WHITE.darkened(0.1))
	var detail := cold.kit.detail
	var across := Basis(Vector3.BACK, PI * 0.5)
	for side: float in [-0.7, 0.7]: detail.box(at + Vector3(side, 1.75, -0.3), Vector3(0.06, 0.6, 0.3), STEEL)
	detail.tube(at + Vector3(0, 1.95, -0.3), 0.26, 0.26, 1.2, FADED[0], 12, across)
	detail.tube(at + Vector3(0, 1.95, -0.3), 0.05, 0.05, 1.7, STEEL, 8, across)
	# The web of paper still hanging out, torn.
	detail.sheet(at + Vector3(-0.5, 1.74, -0.05), at + Vector3(0.46, 1.74, -0.05), at + Vector3(-0.44, 1.0, 1.02), FADED[0].lightened(0.2))
	detail.sheet(at + Vector3(0.46, 1.74, -0.05), at + Vector3(0.2, 1.16, 0.98), at + Vector3(-0.44, 1.0, 1.02), FADED[0].lightened(0.1))
	detail.box(at + Vector3(0.62, 0.7, 0.82), Vector3(0.28, 0.4, 0.06), INK)


# --- Lab --------------------------------------------------------------------------

## Test bench with its hot plate and the big dial. Returns the needle's pivot.
static func bench(cold: ColdKit, pools: Pools, at: Vector3) -> Vector3:
	var detail := cold.kit.detail
	cold.slab("panel", at + Vector3(0, 0.6, 0), Vector3(2.3, 1.1, 2.9), LEAD.lightened(0.1))
	cold.slab("tile", at + Vector3(0, 1.22, 0), Vector3(2.5, 0.12, 3.1), CHALK)
	detail.box(at + Vector3(0, 0.06, 0), Vector3(2.36, 0.12, 2.96), INK)
	for door in 3:
		detail.box(at + Vector3(-0.75 + 0.75 * door, 0.62, 1.47), Vector3(0.66, 0.92, 0.04), WHITE.darkened(0.08 + 0.09 * float(door % 2)))
		detail.box(at + Vector3(-0.53 + 0.75 * door, 0.66, 1.51), Vector3(0.05, 0.26, 0.05), INK)
	detail.tube(at + Vector3(0.3, 1.36, 0), 0.82, 0.88, 0.16, STEEL, 18)
	detail.tube(at + Vector3(0.3, 1.45, 0), 0.7, 0.7, 0.04, INK, 18)
	# Dial on its post, three painted ranges.
	detail.box(at + Vector3(-0.85, 2.0, -0.6), Vector3(0.12, 1.4, 0.12), STEEL)
	var face_on := Basis(Vector3.RIGHT, PI * 0.5)
	detail.tube(at + Vector3(-0.85, 2.85, -0.6), 0.54, 0.54, 0.14, INK, 18, face_on)
	detail.tube(at + Vector3(-0.85, 2.85, -0.54), 0.46, 0.46, 0.06, CHALK, 18, face_on)
	for mark in 13:
		var turn := Basis(Vector3.BACK, 1.3 - 2.6 * mark / 12.0)
		var tone: Color = TEMPERATURE_TONES[clampi(mark / 5, 0, 2)]
		detail.box(at + Vector3(-0.85, 2.85, -0.505) + turn * Vector3(0, 0.36, 0), Vector3(0.05, 0.12, 0.02), tone if tone != TEMPERATURE_TONES[0] else STEEL, turn)
	# Beakers, a rack of test tubes and a clipboard.
	for flask: Array in [[-0.8, 1.05, 0.13], [-0.42, 1.24, 0.1], [0.95, 1.2, 0.15], [0.3, -1.2, 0.12]]:
		var foot := at + Vector3(float(flask[0]), 1.28, float(flask[1]))
		var size := float(flask[2])
		detail.tube(foot + Vector3(0, size, 0), size, size * 0.8, size * 2.0, LEAD.lightened(0.35), 10)
		detail.tube(foot + Vector3(0, size * 2.3, 0), size * 0.32, size * 0.32, size * 0.8, LEAD.lightened(0.45), 8)
		pools.stock.tube(foot + Vector3(0, size * 0.62, 0), size * 1.03, size * 0.96, size * 0.9, TOXIC, 10)
	for tube in 6:
		detail.tube(at + Vector3(-0.98 + 0.13 * tube, 1.46, -1.18), 0.035, 0.035, 0.34, TOXIC.darkened(0.15 * (tube % 3)), 6)
	detail.box(at + Vector3(-0.66, 1.42, -1.18), Vector3(0.9, 0.05, 0.16), RUST)
	detail.box(at + Vector3(0.78, 1.3, -1.0), Vector3(0.34, 0.03, 0.46), RUST.lightened(0.15), Basis(Vector3.UP, 0.35))
	detail.box(at + Vector3(0.78, 1.32, -1.0), Vector3(0.28, 0.02, 0.38), CHALK, Basis(Vector3.UP, 0.35))
	return at + Vector3(-0.85, 2.85, -0.49)


## Steel shelf of ingredient jars; half of them have been empty for years.
static func shelf(cold: ColdKit, at: Vector3) -> void:
	var detail := cold.kit.detail
	for y: float in [0.2, 0.85, 1.5]: detail.box(at + Vector3(0, y, -0.12), Vector3(2.3, 0.06, 0.56), LEAD.darkened(0.2))
	for x: float in [-1.12, 1.12]:
		for z: float in [-0.36, 0.12]: detail.box(at + Vector3(x, 0.95, z), Vector3(0.06, 1.9, 0.06), STEEL)
	for jar in 14:
		var y := 0.24 if jar < 4 else (0.89 if jar < 9 else 1.54)
		var column := jar if jar < 4 else (jar - 4 if jar < 9 else jar - 9)
		var spot := at + Vector3(-0.9 + column * (0.6 if jar < 4 else 0.44), y, -0.1 + 0.07 * float(jar % 2))
		var size := 0.22 if jar < 4 else 0.15
		detail.tube(spot + Vector3(0, size, 0), size, size, size * 2.0, WHITE.darkened(0.1 * (jar % 3)) if jar % 3 != 1 else LEAD, 10)
		detail.tube(spot + Vector3(0, size * 2.1, 0), size * 0.8, size * 0.8, 0.06, INK, 8)
		if jar % 3 == 1: detail.tube(spot + Vector3(0, size * 0.7, 0), size * 1.04, size * 1.04, size * 0.9, STAIN, 10)
	cold.kit.contact(at, 2.7, 1.0)


## Tilted mould table for the cookie game: trays of grey biscuit.
static func mold_table(cold: ColdKit, at: Vector3) -> void:
	var detail := cold.kit.detail
	for x: float in [-0.52, 0.52]:
		for z: float in [-0.3, 0.3]: detail.box(at + Vector3(x, 0.36, z), Vector3(0.07, 0.72, 0.07), STEEL)
	detail.box(at + Vector3(0, 0.72, 0), Vector3(1.26, 0.06, 0.82), LEAD)
	var tilt := Basis(Vector3.RIGHT, 0.32)
	detail.box(at + Vector3(0, 0.92, 0), Vector3(1.04, 0.07, 0.68), INK.lightened(0.2), tilt)
	for slot in 8:
		var local := Vector3(-0.36 + 0.24 * (slot % 4), 0.05, -0.16 + 0.32 * floorf(slot / 4.0))
		detail.tube(at + Vector3(0, 0.92, 0) + tilt * local, 0.09, 0.09, 0.04, WHITE.darkened(0.15) if slot != 5 else STAIN, 8, tilt)
	cold.kit.contact(at, 1.6, 1.2)


## Fume cupboard: glazed box with a duct, something still glowing inside.
static func fume_hood(cold: ColdKit, pools: Pools, at: Vector3) -> void:
	var detail := cold.kit.detail
	cold.slab("panel", at + Vector3(0, 0.45, 0), Vector3(2.0, 0.9, 0.8), LEAD)
	cold.slab("panel", at + Vector3(0, 2.15, 0), Vector3(2.0, 0.5, 0.8), WHITE)
	for x: float in [-0.95, 0.95]: cold.slab("panel", at + Vector3(x, 1.4, 0), Vector3(0.1, 1.0, 0.8), WHITE)
	cold.slab("tile", at + Vector3(0, 1.4, -0.36), Vector3(1.8, 1.0, 0.06), CHALK)
	detail.box(at + Vector3(0, 1.72, 0.38), Vector3(1.8, 0.05, 0.04), STEEL)
	for flask in 3:
		var spot := at + Vector3(-0.5 + 0.5 * flask, 0.9, 0.02 * flask)
		pools.stock.tube(spot + Vector3(0, 0.16, 0), 0.15, 0.09, 0.3, TOXIC, 10)
		detail.tube(spot + Vector3(0, 0.38, 0), 0.05, 0.05, 0.18, LEAD.lightened(0.3), 8)


## Drench shower for the day somebody gets some on their skin.
static func drench_shower(cold: ColdKit, at: Vector3) -> Vector3:
	var detail := cold.kit.detail
	cold.pipe([at + Vector3(0, 0, 0), at + Vector3(0, 2.7, 0), at + Vector3(0.62, 2.7, 0)] as Array[Vector3], 0.055, LEAD)
	detail.tube(at + Vector3(0.62, 2.6, 0), 0.24, 0.08, 0.16, LEAD, 12)
	detail.tube(at + Vector3(0.62, 0.03, 0), 0.6, 0.6, 0.05, LEAD.darkened(0.3), 14)
	detail.tube(at + Vector3(0.62, 0.06, 0), 0.52, 0.52, 0.03, STAIN.darkened(0.45), 14)
	detail.box(at + Vector3(0.3, 2.2, 0), Vector3(0.02, 0.9, 0.02), STEEL)
	detail.box(at + Vector3(0.3, 1.72, 0), Vector3(0.24, 0.04, 0.04), TOXIC.darkened(0.2))
	detail.tube(at + Vector3(0.02, 1.05, 0.2), 0.22, 0.12, 0.14, LEAD, 12)
	return at + Vector3(0.62, 2.5, 0)


# --- Small parts ---------------------------------------------------------------------

static func valve(sculpt: Kit.Sculpt, at: Vector3, tone := STAIN) -> void:
	var face_on := Basis(Vector3.RIGHT, PI * 0.5)
	sculpt.box(at + Vector3(0, 0, 0.1), Vector3(0.05, 0.05, 0.22), STEEL)
	for spoke in 3: sculpt.box(at + Vector3(0, 0, 0.21), Vector3(0.34, 0.035, 0.03), tone, Basis(Vector3.BACK, spoke * PI / 3.0))
	for piece in 10:
		var turn := Basis(Vector3.BACK, TAU * piece / 10.0)
		sculpt.box(at + Vector3(0, 0, 0.21) + turn * Vector3(0, 0.18, 0), Vector3(0.13, 0.04, 0.05), tone, turn)
	sculpt.tube(at + Vector3(0, 0, 0.24), 0.05, 0.05, 0.05, LEAD, 8, face_on)


## Round dial; `reading` -1 to 1.
static func gauge(sculpt: Kit.Sculpt, at: Vector3, reading: float, radius := 0.2) -> void:
	var face_on := Basis(Vector3.RIGHT, PI * 0.5)
	sculpt.tube(at, radius, radius, 0.09, INK, 12, face_on)
	sculpt.tube(at + Vector3(0, 0, 0.03), radius * 0.82, radius * 0.82, 0.05, CHALK, 12, face_on)
	var turn := Basis(Vector3.BACK, -reading)
	sculpt.box(at + Vector3(0, 0, 0.065) + turn * Vector3(0, radius * 0.3, 0), Vector3(radius * 0.13, radius * 0.72, 0.02), INK, turn)
	sculpt.box(at + Vector3(0, 0, 0.06) + Basis(Vector3.BACK, -1.1) * Vector3(0, radius * 0.6, 0), Vector3(radius * 0.4, radius * 0.18, 0.02), TOXIC, Basis(Vector3.BACK, -1.1))


## Wall clock; the hands are fixed here, so three shifts can disagree for ever.
static func shift_clock(cold: ColdKit, at: Vector3, title: String, hour: float, radius := 0.42) -> void:
	var detail := cold.kit.detail
	var face_on := Basis(Vector3.RIGHT, PI * 0.5)
	detail.tube(at, radius, radius, 0.14, INK, 18, face_on)
	detail.tube(at + Vector3(0, 0, 0.05), radius * 0.88, radius * 0.88, 0.06, Color("#e9efe9"), 18, face_on)
	for mark in 12:
		var turn := Basis(Vector3.BACK, TAU * mark / 12.0)
		detail.box(at + Vector3(0, 0, 0.09) + turn * Vector3(0, radius * 0.74, 0), Vector3(0.025 if mark % 3 != 0 else 0.05, radius * 0.16, 0.015), INK, turn)
	if hour >= 0.0:
		for hand: Array in [[TAU * hour / 12.0, 0.46, 0.055], [TAU * fposmod(hour, 1.0), 0.68, 0.035]]:
			var turn := Basis(Vector3.BACK, -float(hand[0]))
			detail.box(at + Vector3(0, 0, 0.1) + turn * Vector3(0, radius * float(hand[1]) * 0.5, 0), Vector3(float(hand[2]), radius * float(hand[1]), 0.02), INK, turn)
	cold.sign_board(at + Vector3(0, -radius - 0.22, 0), title, Vector2(0.92, 0.26), WHITE.darkened(0.1), INK)


## Enamel warning plate on a bent post, or bolted to a rail when `post` is false.
static func placard(cold: ColdKit, at: Vector3, text: String, lean := 0.0, post := true, width := 1.1) -> void:
	var detail := cold.kit.detail
	if post: detail.tube(at + Vector3(0, 0.55, -0.04), 0.03, 0.035, 1.1, STEEL, 6)
	var center := at + Vector3(0, 1.12, 0)
	detail.box(center, Vector3(width, 0.44, 0.04), CHALK.darkened(0.08), Basis(Vector3.BACK, lean))
	detail.box(center + Basis(Vector3.BACK, lean) * Vector3(0, 0.17, 0.022), Vector3(width, 0.1, 0.012), STAIN, Basis(Vector3.BACK, lean))
	var label := cold.stencil(text, center, 0.2, INK)
	label.position = center + Basis(Vector3.BACK, lean) * Vector3(0, -0.05, 0.03)
	label.basis = Basis(Vector3.BACK, lean)
	label.pixel_size = minf(0.2, width * 0.9 / text.length()) / 40.0


## Slumped sacks of powder on a pallet, one split open.
static func sacks(cold: ColdKit, at: Vector3, yaw: float, count := 6) -> void:
	var detail := cold.kit.detail
	var turn := Basis(Vector3.UP, yaw)
	for plank in 5: detail.box(at + turn * Vector3(-0.68 + plank * 0.34, 0.13, 0), Vector3(0.24, 0.05, 1.3), Color("#7c6e5b"), turn)
	for bearer: float in [-0.5, 0.0, 0.5]: detail.box(at + turn * Vector3(0, 0.06, bearer), Vector3(1.6, 0.1, 0.1), Color("#5d5244"), turn)
	var spots: Array[Vector3] = [Vector3(-0.42, 0.3, -0.3), Vector3(0.42, 0.3, -0.26), Vector3(-0.38, 0.3, 0.32), Vector3(0.4, 0.3, 0.34), Vector3(-0.1, 0.6, -0.1), Vector3(0.3, 0.6, 0.2), Vector3(0.0, 0.88, 0.05)]
	for index in mini(count, spots.size()):
		var lay := turn * Basis.from_euler(Vector3(0.05 * (index % 3), 0.4 * sin(index * 2.3), 0.06 * ((index % 2) * 2 - 1)))
		detail.box(at + turn * spots[index], Vector3(0.78, 0.26, 0.5), WHITE.darkened(0.05 * (index % 3)), lay)
		detail.box(at + turn * spots[index], Vector3(0.62, 0.3, 0.4), WHITE.darkened(0.03 + 0.05 * (index % 3)), lay)
		detail.box(at + turn * spots[index] + lay * Vector3(0, 0.152, 0), Vector3(0.26, 0.012, 0.18), STAIN if index % 2 == 0 else LEAD, lay)
	cold.kit.contact(at, 2.1, 1.7, turn)


## Spilled powder drift: a low cone with a ragged foot.
static func powder(cold: ColdKit, at: Vector3, radius: float) -> void:
	# A sifted heap: a wide thin skirt, shoulders that slid off the top, and the
	# shovel somebody left standing in it.
	var pile := cold.kit.detail
	var shade := CHALK.darkened(0.34).lerp(Color("#8f7f8c"), 0.35)
	for lobe: Array in [[0.0, 0.0, 1.0, 0.12, 0.2], [0.62, 0.34, 0.52, 0.1, 0.26], [-0.66, 0.2, 0.46, 0.09, 0.3], [0.1, -0.5, 0.56, 0.12, 0.3], [-0.08, 0.04, 0.68, 0.38, 0.08], [0.2, 0.1, 0.4, 0.62, 0.0], [-0.34, -0.1, 0.34, 0.5, 0.12]]:
		var size := radius * float(lobe[2])
		pile.ball(at + Vector3(float(lobe[0]), 0, float(lobe[1])) * radius, size, CHALK.lerp(shade, float(lobe[4])), Color.TRANSPARENT, 14, 4, float(lobe[3]), true)
	var lean := Basis(Vector3.BACK, -0.34) * Basis(Vector3.RIGHT, 0.2)
	var stuck := at + Vector3(-0.16, 0.2, 0.12) * radius
	pile.box(stuck + lean * Vector3(0, 0.12, 0), Vector3(0.26, 0.34, 0.05), Color("#7d8587"), lean)
	pile.tube(stuck + lean * Vector3(0, 0.72, 0), 0.03, 0.03, 0.92, Color("#8a6038"), 6, lean)
	pile.box(stuck + lean * Vector3(0, 1.18, 0), Vector3(0.22, 0.06, 0.06), Color("#6b4526"), lean)


# --- What is left of the old park ------------------------------------------------------

## Head of the old mascot: a smiling bear, one eye gone. It is painted as seen
## through the stock, dark against the light, so only the eye and the smile carry.
static func mascot_head_mesh(size: float) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var fur := Color("#4a1830")
	var pale := Color("#a4506f")
	sculpt.ball(Vector3.ZERO, size, fur, Color.TRANSPARENT, 16, 8, 0.9)
	for side: float in [-1.0, 1.0]:
		sculpt.ball(Vector3(side * size * 0.72, size * 0.66, -size * 0.08), size * 0.34, fur.darkened(0.12), Color.TRANSPARENT, 10, 5)
		sculpt.ball(Vector3(side * size * 0.72, size * 0.66, size * 0.12), size * 0.2, Color("#7a2c4c"), Color.TRANSPARENT, 8, 4)
	sculpt.ball(Vector3(0, -size * 0.2, size * 0.7), size * 0.42, pale, Color.TRANSPARENT, 12, 6, 0.72)
	sculpt.ball(Vector3(0, size * 0.02, size * 1.08), size * 0.12, INK, Color.TRANSPARENT, 8, 4, 0.8)
	# One glass eye, one socket with its wire.
	sculpt.ball(Vector3(-size * 0.4, size * 0.24, size * 0.74), size * 0.2, Color("#fff2f6"), Color.TRANSPARENT, 10, 5)
	sculpt.ball(Vector3(-size * 0.39, size * 0.24, size * 0.91), size * 0.08, INK, Color.TRANSPARENT, 8, 4)
	sculpt.ball(Vector3(size * 0.4, size * 0.24, size * 0.72), size * 0.17, INK.darkened(0.5), Color.TRANSPARENT, 10, 5)
	sculpt.tube(Vector3(size * 0.43, size * 0.08, size * 0.94), 0.015, 0.015, size * 0.4, STEEL, 4, Basis(Vector3.RIGHT, 0.3))
	# The smile is painted on, so it never changed.
	for step in 9:
		var angle := lerpf(-0.95, 0.95, step / 8.0)
		sculpt.box(Vector3(sin(angle) * size * 0.34, -size * 0.2 - cos(angle) * size * 0.14, size * 1.07 - absf(sin(angle)) * size * 0.16), Vector3(size * 0.12, size * 0.06, 0.04), Color("#fff2f6") if step % 2 == 0 else INK, Basis(Vector3.BACK, angle * 0.75))
	return sculpt.mesh()


## White cartoon glove, four fingers, floating palm up.
static func glove_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.ball(Vector3.ZERO, 0.24, CHALK, Color.TRANSPARENT, 10, 5, 0.5)
	for finger in 3: sculpt.ball(Vector3(-0.15 + 0.15 * finger, 0.02, -0.28 - 0.03 * (finger % 2)), 0.1, CHALK, Color.TRANSPARENT, 8, 4, 0.8)
	sculpt.ball(Vector3(0.27, 0.02, -0.06), 0.1, CHALK.darkened(0.05), Color.TRANSPARENT, 8, 4, 0.8)
	sculpt.tube(Vector3(0, 0, 0.24), 0.17, 0.2, 0.14, CHALK.darkened(0.14), 10, Basis(Vector3.RIGHT, PI * 0.5))
	return sculpt.mesh()


## One candy cane left standing, snapped and bleached, its core showing.
static func dead_cane(cold: ColdKit, foot: Vector3, height: float, lean: Basis) -> void:
	var detail := cold.kit.detail
	var bands := int(height / 0.24)
	for band in bands:
		var tone := Color("#9b5a5b") if band % 2 == 0 else WHITE.darkened(0.1)
		if band in [3, 4]: tone = RUST
		detail.tube(foot + lean * Vector3(0, (band + 0.5) * 0.24, 0), 0.14, 0.14 if band != 4 else 0.1, 0.24, tone, 10, lean)
	detail.tube(foot + lean * Vector3(0, bands * 0.24 + 0.16, 0), 0.03, 0.03, 0.34, RUST, 5, lean * Basis(Vector3.BACK, 0.3))
	cold.rubble(foot + Vector3(0.1, 0, 0.1), 0.45, 6, WHITE.darkened(0.2))


# --- Moving parts -----------------------------------------------------------------------

static func slat_mesh(width: float) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3(0, 0.015, 0), Vector3(width - 0.06, 0.03, 0.09), STEEL)
	return sculpt.mesh()


## Heap of damp powder; the press turns it into a tablet by scaling.
static func charge_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.1, 0), 0.22, 0.2, 0.2, Color.WHITE, 12)
	sculpt.ball(Vector3(0, 0.2, 0), 0.2, Color.WHITE, Color.TRANSPARENT, 10, 3, 0.5, true)
	return sculpt.mesh()


## A sweet the wrapper let go of half way: one end twisted, the other open.
static func half_wrapped_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.ball(Vector3.ZERO, 0.16, WHITE.darkened(0.18), Color.TRANSPARENT, 8, 4, 0.8)
	sculpt.tube(Vector3(0, 0, -0.07), 0.17, 0.17, 0.18, Color.WHITE, 8, Basis(Vector3.RIGHT, PI * 0.5))
	sculpt.tube(Vector3(0, 0, -0.24), 0.03, 0.14, 0.15, Color.WHITE, 6, Basis(Vector3.RIGHT, -PI * 0.5))
	sculpt.sheet(Vector3(-0.15, 0.02, 0.02), Vector3(0.16, 0.05, 0.03), Vector3(0.2, -0.11, 0.34), Color.WHITE)
	return sculpt.mesh()


## Drum adrift in the river, half full of what it held.
static func raft_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var side := Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, 0.12)
	sculpt.tube(Vector3(0, 0.06, 0), 0.29, 0.29, 0.9, Color.WHITE, 12, side)
	for band: float in [-0.43, -0.14, 0.14, 0.43]: sculpt.tube(Vector3(0, 0.06, 0) + side * Vector3(0, band, 0), 0.31, 0.31, 0.05, Color(0.45, 0.45, 0.45), 12, side)
	return sculpt.mesh()


## Toothed steel wheel in the XY plane, one metre across.
static func gear_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var face_on := Basis(Vector3.RIGHT, PI * 0.5)
	sculpt.tube(Vector3.ZERO, 0.41, 0.41, 0.1, Color.WHITE, 16, face_on)
	sculpt.tube(Vector3(0, 0, 0.03), 0.3, 0.3, 0.1, Color(0.6, 0.6, 0.6), 14, face_on)
	sculpt.tube(Vector3(0, 0, 0.05), 0.13, 0.13, 0.12, Color(0.85, 0.85, 0.85), 8, face_on)
	for tooth in 12:
		var turn := Basis(Vector3.BACK, TAU * tooth / 12.0)
		sculpt.box(turn * Vector3(0, 0.45, 0), Vector3(0.11, 0.12, 0.1), Color.WHITE, turn)
	return sculpt.mesh()


## Paddle that keeps the main channel from setting.
static func paddle_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var face_on := Basis(Vector3.RIGHT, PI * 0.5)
	sculpt.tube(Vector3.ZERO, 0.12, 0.12, 2.0, STEEL, 10, face_on)
	for side: float in [-1.0, 1.0]:
		for piece in 12:
			var turn := Basis(Vector3.BACK, TAU * piece / 12.0)
			sculpt.box(turn * Vector3(0, 0.88, 0) + Vector3(0, 0, side * 0.6), Vector3(0.48, 0.1, 0.09), RUST, turn)
			if piece % 2 == 0: sculpt.box(turn * Vector3(0, 0.44, 0) + Vector3(0, 0, side * 0.6), Vector3(0.08, 0.86, 0.06), STEEL, turn)
	for blade in 8:
		var turn := Basis(Vector3.BACK, TAU * blade / 8.0)
		sculpt.box(turn * Vector3(0, 0.88, 0), Vector3(0.06, 0.44, 1.12), STAIN.lerp(RUST, 0.35 + 0.2 * (blade % 3)), turn)
	return sculpt.mesh()


## Scraper bridge that walks round the settling tank: truss, rail, blades, motor.
static func scraper_mesh(reach: float) -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	for z: float in [-0.34, 0.34]:
		sculpt.box(Vector3(0, 0.42, z), Vector3(reach * 2.0, 0.1, 0.07), LEAD)
		sculpt.box(Vector3(0, 1.02, z), Vector3(reach * 2.0, 0.05, 0.05), LEAD.lightened(0.1))
		for bar in 11:
			sculpt.box(Vector3(lerpf(-reach, reach, bar / 10.0), 0.72, z), Vector3(0.045, 0.6, 0.045), STEEL)
	for tread in 26:
		sculpt.box(Vector3(lerpf(-reach + 0.1, reach - 0.1, tread / 25.0), 0.47, 0), Vector3(0.15, 0.03, 0.66), INK.lightened(0.2))
	for blade in 7:
		var x := lerpf(-reach + 0.5, reach - 0.5, blade / 6.0)
		if absf(x) > 0.5: sculpt.box(Vector3(x, 0.08, 0), Vector3(0.05, 0.62, 0.7), RUST, Basis(Vector3.UP, 0.6))
	sculpt.tube(Vector3(0, 0.4, 0), 0.42, 0.36, 0.9, STEEL, 14)
	sculpt.tube(Vector3(0, 0.95, 0), 0.26, 0.26, 0.34, STAIN, 12)
	for side: float in [-1.0, 1.0]:
		sculpt.box(Vector3(side * reach, 0.3, 0), Vector3(0.36, 0.26, 0.9), INK)
		for z: float in [-0.3, 0.3]: sculpt.tube(Vector3(side * reach, 0.16, z), 0.13, 0.13, 0.12, STEEL, 10, Basis(Vector3.BACK, PI * 0.5))
	return sculpt.mesh()


## Sample tablet in the dispenser cup.
static func tablet_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3.ZERO, 0.15, 0.15, 0.07, CHALK, 14)
	sculpt.tube(Vector3.ZERO, 0.12, 0.12, 0.09, TOXIC, 14)
	return sculpt.mesh()


## Sample post: a jar of tablets on a steel stand. Returns where the sample rests.
static func dispenser(cold: ColdKit, at: Vector3) -> Vector3:
	var detail := cold.kit.detail
	cold.slab("panel", at + Vector3(0, 0.45, 0), Vector3(0.52, 0.9, 0.5), WHITE.darkened(0.12))
	detail.box(at + Vector3(0, 0.92, 0), Vector3(0.6, 0.06, 0.58), INK)
	detail.tube(at + Vector3(0, 1.02, 0), 0.3, 0.3, 0.14, LEAD.darkened(0.25), 14)
	for bar in 4: detail.box(at + Basis(Vector3.UP, TAU * (bar + 0.5) / 4.0) * Vector3(0.29, 1.34, 0), Vector3(0.03, 0.6, 0.03), LEAD)
	for tab in 22:
		var turn := Basis(Vector3.UP, 2.4 * tab)
		detail.tube(at + turn * Vector3(0.05 + 0.16 * fposmod(tab * 0.37, 1.0), 1.12 + 0.018 * tab, 0), 0.09, 0.09, 0.05, CHALK if tab % 4 != 0 else TOXIC, 8, turn * Basis(Vector3.RIGHT, 0.4 * (tab % 3)))
	detail.tube(at + Vector3(0, 1.68, 0), 0.32, 0.26, 0.1, LEAD.darkened(0.25), 14)
	detail.box(at + Vector3(0, 0.72, 0.28), Vector3(0.34, 0.2, 0.06), INK)
	detail.box(at + Vector3(0, 0.98, 0.42), Vector3(0.36, 0.05, 0.3), LEAD)
	cold.kit.contact(at, 0.95, 0.95)
	return at + Vector3(0, 1.06, 0.44)


## The way into the 反重力糖廠: two feed columns cut off at the top, their syrup
## falling upward out of the break. `wide` is the clear span.
static func rift_gate(cold: ColdKit, pools: Pools, at: Vector3, wide: float) -> Label3D:
	var detail := cold.kit.detail
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector3(side * wide * 0.5, 0, 0)
		cold.drum("concrete", foot + Vector3(0, 0.12, 0), 0.9, 0.24, WHITE.darkened(0.3))
		cold.drum("panel", foot + Vector3(0, 1.6, 0), 0.5, 2.8, LEAD)
		for band: float in [0.4, 1.5, 2.6]: detail.tube(foot + Vector3(0, band, 0), 0.29, 0.29, 0.09, INK, 14)
		# Drops climbing out of the broken end, smallest highest.
		for drop in 6:
			var rise := 3.05 + drop * 0.34
			pools.stock.ball(foot + Vector3(sin(drop * 1.9 + side) * 0.12, rise, 0.02), 0.15 - 0.018 * drop, TOXIC, Color.TRANSPARENT, 8, 5, 1.4)
		pools.run_down(foot, 0.26, 3.02, 0.26, PI * 0.5, 0.2)
		cold.kit.blocker(foot + Vector3(0, 1.0, 0), Vector3(0.36, 2.0, 0.36), 0.0, "metal")
	cold.neon([at + Vector3(-wide * 0.5, 0.35, 0.3), at + Vector3(-wide * 0.5, 2.5, 0.3), at + Vector3(wide * 0.5, 2.5, 0.3), at + Vector3(wide * 0.5, 0.35, 0.3)] as Array[Vector3], TOXIC, 0.03, 0.75)
	return cold.sign_board(at + Vector3(0, 2.86, 0.1), "反重力糖廠", Vector2(wide - 0.5, 0.5), INK, Color("#ffb3d2"))
