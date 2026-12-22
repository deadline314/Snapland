extends RefCounted
## The way into a district's other side: a blast door somebody failed to shut.
## All scenery and lit parts join the host's existing batches. Only the closed
## door needs a solid body.
const Kit = preload("res://game/world/scenery_kit.gd")
const ColdKit = preload("res://game/world/cold_kit.gd")
const Shows = preload("res://game/core/rift_catalog.gd")
## Worn brass and bone paint, for the district's mark on the plate.
const GOLD := Color("#94733c")
const PALE := Color("#c9ccc0")
const INK := Color("#12171a")
const STEEL := Color("#4b565b")
const HAZARD := Color("#b98a24")
## The light of the other side is the same colour behind every door.
const LEAK := Color("#7a55e6")
const WARN := Color("#b81c0c")
const AXLE := Basis(Vector3.RIGHT, PI * 0.5)
const REACH := 1.60
## How far the right leaf has been forced, in radians.
const AJAR := 0.30


static func place(kit: Kit, zone: String, point: Vector3, enamel: Color, frame: Color) -> void:
	var ground := point - Vector3(0, 0, REACH)
	var trim := kit.detail
	var shine := kit.glow
	kit.world._point(Shows.point_id(zone), "查看" + str(Shows.SHOWS[zone].place), point)
	kit.blocker(ground + Vector3(0, 1.22, 0), Vector3(2.08, 2.44, 0.65))
	kit.contact(ground, 2.6, 1.23)
	# Threshold, striped where the leaves used to meet the floor.
	trim.box(ground + Vector3(0, 0.05, 0.08), Vector3(2.5, 0.10, 1.0), frame.darkened(0.35))
	for stripe in 9:
		trim.box(ground + Vector3((stripe - 4) * 0.26, 0.105, 0.50), Vector3(0.13, 0.012, 0.13), HAZARD if stripe % 2 == 0 else INK, Basis(Vector3.UP, 0.5))
	# Frame: two ribbed posts and a lintel that carries the cable box.
	for side: float in [-1.0, 1.0]:
		var post := ground + Vector3(side * 1.06, 0, 0)
		trim.box(post + Vector3.UP * 1.25, Vector3(0.30, 2.5, 0.56), frame)
		trim.box(post + Vector3(-side * 0.17, 1.25, 0.10), Vector3(0.06, 2.4, 0.40), INK)
		for y: float in [0.35, 0.95, 1.55, 2.15]:
			trim.box(post + Vector3(0, y, 0.29), Vector3(0.34, 0.09, 0.05), STEEL)
			trim.ball(post + Vector3(side * 0.10, y, 0.33), 0.03, PALE.darkened(0.3), Color.TRANSPARENT, 6, 3)
	trim.box(ground + Vector3(0, 2.58, 0), Vector3(2.50, 0.34, 0.66), frame.darkened(0.12))
	trim.box(ground + Vector3(0, 2.79, -0.02), Vector3(2.62, 0.08, 0.74), STEEL)
	trim.box(ground + Vector3(-0.78, 2.96, 0.05), Vector3(0.46, 0.28, 0.34), INK)
	for lead in 3:
		trim.tube(ground + Vector3(-0.92 + lead * 0.13, 2.50, 0.36), 0.022, 0.022, 0.5 + lead * 0.09, INK, 5)
	# Behind the leaves there is only that light.
	trim.box(ground + Vector3(0, 1.24, -0.24), Vector3(1.86, 2.30, 0.08), INK)
	_leaf(trim, ground + Vector3(-0.93, 0, 0.10), Basis.IDENTITY, 1.0, enamel)
	_leaf(trim, ground + Vector3(0.93, 0, 0.10), Basis(Vector3.UP, AJAR), -1.0, enamel)
	# It stands in the gap and falls out across the threshold.
	var leak := Kit.Sculpt.new()
	for pane in 3:
		leak.box(Vector3(0.13, 0.52 + pane * 0.70, -0.17), Vector3(0.52 - pane * 0.04, 0.70, 0.03), LEAK)
	leak.box(Vector3(0.10, 0.106, 0.30), Vector3(0.20, 0.008, 0.62), LEAK, Basis(Vector3.UP, 0.22))
	_light(kit, ground, leak, LEAK, 1.4)
	# One caged warning lamp, and a strip that gives the lettering its light.
	var warning := Kit.Sculpt.new()
	warning.ball(Vector3(0.80, 2.94, 0.14), 0.10, WARN, Color.TRANSPARENT, 8, 4)
	_light(kit, ground, warning, WARN, 1.3)
	trim.tube(ground + Vector3(0.80, 2.85, 0.14), 0.13, 0.13, 0.06, INK, 8)
	shine.box(ground + Vector3(0, 2.46, 0.35), Vector3(1.3, 0.035, 0.03), PALE)
	# A strip of barrier tape, snapped on one side.
	trim.box(ground + Vector3(-0.34, 1.02, 0.42), Vector3(1.34, 0.075, 0.012), HAZARD, Basis(Vector3.BACK, -0.24))
	trim.box(ground + Vector3(0.98, 0.72, 0.36), Vector3(0.075, 0.62, 0.012), HAZARD, Basis(Vector3.BACK, 0.10))
	# The mark of the show that is still running, bolted over the left leaf.
	var center := ground + Vector3(-0.44, 1.62, 0.24)
	trim.tube(center, 0.50, 0.50, 0.08, STEEL, 16, AXLE)
	trim.tube(center + Vector3.BACK * 0.05, 0.44, 0.44, 0.05, INK, 16, AXLE)
	_emblem(trim, zone, center + Vector3.BACK * 0.10)


## The shared lamp batch has one colour for the whole region, so these keep their own.
static func _light(kit: Kit, at: Vector3, shape: Kit.Sculpt, color: Color, energy: float) -> void:
	var lit: MeshInstance3D = kit.world._mesh(shape.mesh(), at, ColdKit.light_material(color, energy))
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One leaf hung on its hinge; `inward` points from the hinge to the gap.
static func _leaf(trim: Kit.Sculpt, hinge: Vector3, turn: Basis, inward: float, enamel: Color) -> void:
	var middle := turn * Vector3(inward * 0.45, 0, 0)
	trim.box(hinge + middle + Vector3.UP * 1.22, Vector3(0.90, 2.24, 0.12), enamel, turn)
	for y: float in [0.24, 0.80, 2.24]:
		trim.box(hinge + middle + turn * Vector3(0, y, 0.075), Vector3(0.86, 0.10, 0.05), enamel.darkened(0.32), turn)
	trim.box(hinge + turn * Vector3(inward * 0.86, 1.22, 0.07), Vector3(0.09, 2.24, 0.07), STEEL, turn)
	trim.box(hinge + turn * Vector3(inward * 0.72, 0.52, 0.10), Vector3(0.05, 0.30, 0.07), PALE.darkened(0.35), turn)


static func _emblem(trim: Kit.Sculpt, zone: String, at: Vector3) -> void:
	match zone:
		"cinema":
			trim.tube(at, 0.427, 0.427, 0.08, GOLD, 18, AXLE)
			trim.tube(at + Vector3.BACK * 0.051, 0.085, 0.085, 0.04, PALE, 10, AXLE)
			for i in 6:
				var spoke := Vector2.from_angle(TAU * i / 6.0)
				var hole := at + Vector3(spoke.x * 0.253, spoke.y * 0.253, 0.051)
				trim.tube(hole, 0.091, 0.091, 0.03, INK, 9, AXLE)
		"sky":
			var foam := Color("#7f9aa3")
			for side: float in [-1.0, 1.0]:
				trim.tube(at + Vector3(side * 0.145, 0.07, 0), 0.119, 0.04, 0.42, foam, 10, Basis(Vector3.BACK, side * 1.12))
				trim.ball(at + Vector3(side * 0.28, 0.15, 0), 0.107, foam)
				trim.ball(at + Vector3(side * 0.22, -0.12, 0), 0.062, PALE)
			trim.tube(at + Vector3.DOWN * 0.12, 0.06, 0.12, 0.42, foam, 10)
			trim.ball(at + Vector3.UP * 0.36, 0.071, GOLD)
		"hotel":
			trim.tube(at + Vector3.LEFT * 0.046, 0.385, 0.385, 0.072, PALE, 18, AXLE)
			trim.tube(at + Vector3(0.09, 0.104, 0.057), 0.342, 0.342, 0.048, INK, 18, AXLE)
			for angle in [0.0, PI * 0.5]:
				var star := at + Vector3(0.19, 0.14, 0.105)
				trim.tube(star, 0.05, 0.05, 0.234, GOLD, 4, Basis(Vector3.BACK, angle))
		"garden":
			for side: float in [-1.0, 1.0]:
				var tip := at + Vector3(side * 0.22, 0.14, 0)
				trim.tube(tip, 0.19, 0.19, 0.07, Color("#5f8d79"), 12, AXLE)
				trim.tube(tip + Vector3.BACK * 0.05, 0.065, 0.065, 0.04, PALE, 8, AXLE)
				trim.tube(at + Vector3(side * 0.18, -0.17, 0), 0.145, 0.145, 0.07, Color("#8f5a66"), 12, AXLE)
			trim.tube(at + Vector3.BACK * 0.05, 0.064, 0.086, 0.48, GOLD)
			trim.ball(at + Vector3(0, 0.28, 0.06), 0.104, PALE)
		"toy":
			trim.box(at + Vector3.DOWN * 0.12, Vector3(0.11, 0.57, 0.05), GOLD)
			for side: float in [-1.0, 1.0]:
				var hole := at + Vector3(side * 0.19, 0.14, 0)
				trim.tube(hole, 0.22, 0.22, 0.07, GOLD, 12, AXLE)
				trim.tube(hole + Vector3.BACK * 0.045, 0.10, 0.10, 0.025, INK, 10, AXLE)
