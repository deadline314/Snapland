extends RefCounted
## What stands at the six stops of the coastal loop, next to each plaque
## (coastal_circuit.gd). Every prop here backs up something the plaque says.
## coastal_play.gd and coastal_discoveries.gd look up the bell, the wheel rotor and
## the water channel by name, so those stay loose nodes beside the merged scenery.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")

const GALVANISED := Color("#9aa4a6")
const WHITEWASH := Color("#c4c6bd")
const CANVAS := Color("#a9a48f")
const BRASS := Color("#8f7442")
const PAPER := Color("#d8d2bd")
const ALARM := Color("#ff4030")
const SODIUM := Color("#ffb066")
const COLD_LIGHT := Color("#cfe6ff")
## Night brightness of the lamp beside every plaque.
const POST_STRENGTH := 1.7


static func build(world: Node3D, id: String, plaque: Vector3, at: Vector3) -> void:
	var blocker: StaticBody3D = world._district_occlusion_blocker(world, "Coastal%sBlocker" % id.to_pascal_case())
	world.occlusion_controller.begin_building()
	var solid := ColdKit.new(Kit.new(world))
	solid.kit.share_body = true
	var lit := ColdKit.new(Kit.new(world))
	_post(solid, lit, plaque)
	match id:
		"sail-loft": _sail_loft(solid, lit, at)
		"storm-bell": _bell(solid, lit, at)
		"lighthouse": _lighthouse(solid, lit, at)
		"star-court": _star_court(solid, lit, at)
		"glass-garden": _glasshouse(solid, lit, at)
		"tide-wheel": _waterwheel(solid, lit, at)
		_: push_warning("No coastal landmark is built for '%s'." % id)
	solid.kit.commit()
	world.occlusion_controller.finish_building(blocker)
	lit.kit.commit()
	# Loose parts and light parts are made after the reveal group closes.
	match id:
		"storm-bell": _hang_bell(world, at)
		"glass-garden": _glaze(world, at)
		"tide-wheel": _hang_wheel(world, at)


## The plaque on its steel stand, and the lamp that finds it after dark.
static func _post(solid: ColdKit, lit: ColdKit, p: Vector3) -> void:
	var trim := solid.kit.detail
	trim.box(p + Vector3(1.9, 0.5, 0.3), Vector3(0.09, 1.0, 0.09), ColdKit.STEEL)
	trim.box(p + Vector3(1.9, 1.05, 0.3), Vector3(0.82, 0.52, 0.06), Color("#39464a"), Basis(Vector3.RIGHT, -0.4))
	trim.box(p + Vector3(1.9, 1.09, 0.33), Vector3(0.7, 0.4, 0.04), PAPER, Basis(Vector3.RIGHT, -0.4))
	trim.tube(p + Vector3(-1.9, 1.3, 0.3), 0.06, 0.045, 2.6, ColdKit.STEEL, 8)
	trim.box(p + Vector3(-1.66, 2.6, 0.3), Vector3(0.62, 0.09, 0.2), Color("#4d5559"))
	lit.led(p + Vector3(-1.55, 2.54, 0.3), Vector3(0.36, 0.04, 0.15), SODIUM)
	lit.kit.lamp_light(p + Vector3(-1.5, 2.3, 0.4), 7.5, SODIUM, POST_STRENGTH)


# --- Forty-one sails, no sailing -----------------------------------------------------------

static func _sail_loft(solid: ColdKit, lit: ColdKit, p: Vector3) -> void:
	var trim := solid.kit.detail
	solid.slab("concrete", p + Vector3(0, 0.05, 0), Vector3(4.6, 0.16, 4.0), Color("#8d918c"))
	for x: float in [-2.0, 2.0]:
		for z: float in [-1.6, 1.6]:
			trim.box(p + Vector3(x, 1.5, z), Vector3(0.14, 2.9 + (0.5 if z < 0 else 0.0), 0.14), ColdKit.STEEL)
			solid.kit.blocker(p + Vector3(x, 1.0, z), Vector3(0.3, 2.0, 0.3))
	# One sheet of the lean-to roof slid down and stayed there.
	for sheet in 5:
		var slid := 0.55 if sheet == 3 else 0.0
		solid.kit.surface(solid.material("corrugated")).add(p + Vector3(-1.9 + sheet * 0.95, 3.12 - slid * 0.14, slid), Vector3(0.93, 0.07, 4.2), Basis(Vector3.RIGHT, 0.14), GALVANISED if sheet % 3 != 1 else Color("#7a5a44"))
	solid.slab("corrugated", p + Vector3(0, 1.6, -1.66), Vector3(4.0, 3.0, 0.08), Color("#7d8a8c"))
	# The rack: rolled sails, end on, up to the roof.
	for row in 4:
		trim.box(p + Vector3(0, 0.42 + row * 0.62, -1.15), Vector3(3.8, 0.05, 0.8), ColdKit.STEEL)
		for roll in 10:
			if (row * 7 + roll * 3) % 11 == 0: continue
			var tint: Color = [CANVAS, Color("#8f9a96"), Color("#7e6a58"), CANVAS.darkened(0.15)][(row + roll) % 4]
			trim.tube(p + Vector3(-1.7 + roll * 0.375, 0.62 + row * 0.62, -1.12), 0.17, 0.17, 0.9, tint, 9, Basis(Vector3.RIGHT, PI * 0.5))
	# Today's sail across the sewing bench, still under the needle.
	solid.slab("planks", p + Vector3(0.1, 0.78, 0.7), Vector3(2.3, 0.08, 0.95), Color("#6d5d4b"), 0.0, true)
	for leg: float in [-0.95, 1.15]: trim.box(p + Vector3(leg, 0.42, 0.7), Vector3(0.08, 0.72, 0.8), ColdKit.STEEL)
	trim.box(p + Vector3(-0.1, 0.85, 0.74), Vector3(1.7, 0.05, 1.02), CANVAS)
	trim.box(p + Vector3(-0.1, 0.54, 1.26), Vector3(1.7, 0.6, 0.04), CANVAS.darkened(0.08), Basis(Vector3.RIGHT, 0.1))
	trim.box(p + Vector3(-0.35, 0.56, 1.3), Vector3(0.42, 0.34, 0.03), Color("#7e6a58"), Basis(Vector3.RIGHT, 0.1))
	trim.box(p + Vector3(0.75, 1.02, 0.6), Vector3(0.5, 0.3, 0.2), Color("#23292c"))
	trim.tube(p + Vector3(0.52, 0.94, 0.6), 0.03, 0.02, 0.22, GALVANISED, 6)
	trim.tube(p + Vector3(1.4, 0.4, 1.2), 0.2, 0.2, 0.06, Color("#6d5d4b"), 10)
	trim.tube(p + Vector3(1.4, 0.22, 1.2), 0.04, 0.05, 0.36, ColdKit.STEEL, 6)
	solid.crate(p + Vector3(-1.6, 0.13, 1.0), 0.6, Color("#75684f"), 0.4)
	solid.kit.contact(p, 5.0, 4.4)
	lit.led(p + Vector3(0.1, 2.5, 0.6), Vector3(1.1, 0.05, 0.08), COLD_LIGHT, Basis.IDENTITY, 0.8)
	lit.kit.lamp_light(p + Vector3(0.1, 2.2, 1.0), 6.0, COLD_LIGHT, 1.5)


# --- Three strokes for fog ------------------------------------------------------------------

static func _bell(solid: ColdKit, lit: ColdKit, p: Vector3) -> void:
	var trim := solid.kit.detail
	solid.slab("concrete", p + Vector3(0, 0.1, 0), Vector3(3.4, 0.24, 2.0), Color("#8d918c"))
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.7, 0.7]:
			var foot := p + Vector3(side * 1.35, 0.2, z)
			var head := p + Vector3(side * 1.15, 3.45, 0)
			trim.tube((foot + head) * 0.5, 0.08, 0.07, foot.distance_to(head), ColdKit.STEEL, 7, ColdKit._along(head - foot))
		trim.box(p + Vector3(side * 1.27, 1.5, 0), Vector3(0.07, 0.07, 0.86), ColdKit.RUST)
		solid.kit.blocker(p + Vector3(side * 1.25, 1.0, 0), Vector3(0.4, 2.0, 1.4))
	trim.box(p + Vector3(0, 3.5, 0), Vector3(3.1, 0.22, 0.26), ColdKit.HAZARD.darkened(0.25))
	for bolt: float in [-0.3, 0.3]: trim.tube(p + Vector3(bolt, 3.3, 0), 0.05, 0.05, 0.3, ColdKit.DARK, 6)
	# A fog horn was bolted on later; its cable was cut.
	trim.tube(p + Vector3(1.5, 3.72, 0.3), 0.08, 0.34, 0.8, Color("#7a2f28"), 12, Basis(Vector3.RIGHT, PI * 0.5))
	solid.cable(p + Vector3(1.5, 3.6, 0), p + Vector3(1.75, 1.2, 0.2), 0.1, 0.03)
	solid.kit.contact(p, 3.8, 2.4)
	lit.led(p + Vector3(0, 3.68, 0), Vector3(0.12, 0.12, 0.12), ALARM, Basis.IDENTITY, 0.5)


static func _hang_bell(world: Node3D, p: Vector3) -> void:
	var pivot := _pivot(world, "CoastalBellSwing", p + Vector3(0, 3.15, 0))
	var shell := Kit.Sculpt.new()
	# Bell wall from the lip up to the crown.
	var profile: Array[Vector2] = [Vector2(0.84, -1.32), Vector2(0.78, -1.18), Vector2(0.6, -0.9), Vector2(0.5, -0.45), Vector2(0.42, -0.22), Vector2(0.16, -0.08)]
	for ring in profile.size() - 1:
		var low := profile[ring]
		var high := profile[ring + 1]
		shell.tube(Vector3(0, (low.y + high.y) * 0.5, 0), low.x, high.x, high.y - low.y, BRASS.darkened(0.12 if ring == 0 else ring * 0.03), 20)
	shell.tube(Vector3(0, -1.0, 0), 0.67, 0.65, 0.05, Color("#5f7a68"), 20)
	shell.box(Vector3(0, -0.02, 0), Vector3(0.12, 0.2, 0.12), ColdKit.STEEL)
	shell.ball(Vector3(0, -1.42, 0), 0.15, ColdKit.DARK)
	shell.tube(Vector3(0, -1.95, 0), 0.025, 0.025, 1.0, Color("#b3a27d"), 6)
	shell.ball(Vector3(0, -2.45, 0), 0.07, Color("#b3a27d"))
	_loose(world, pivot, shell)


# --- Three water lines -----------------------------------------------------------------------

static func _lighthouse(solid: ColdKit, lit: ColdKit, p: Vector3) -> void:
	var trim := solid.kit.detail
	solid.drum("concrete", p + Vector3(0, 0.25, 0), 3.7, 0.5, Color("#83867f"), true)
	# Cast rings, each a little narrower, with rust weeping from the joints.
	for ring in 5:
		var width := 2.3 - ring * 0.12
		solid.drum("concrete", p + Vector3(0, 1.0 + ring * 1.08, 0), width, 1.1, WHITEWASH if ring % 2 == 0 else Color("#8c4238"))
		trim.tube(p + Vector3(0, 0.5 + ring * 1.08, 0), width * 0.5 + 0.04, width * 0.5 + 0.04, 0.08, ColdKit.RUST, 20)
	solid.kit.blocker(p + Vector3(0, 1.6, 0), Vector3(1.9, 3.2, 1.9))
	# The marks the plaque talks about, on the side that faces the trail.
	for mark in 3:
		var high: float = [0.95, 1.7, 2.75][mark]
		trim.box(p + Vector3(0, high, 1.19 - mark * 0.035), Vector3(1.0, 0.05, 0.06), Color("#2f5f78") if mark < 2 else Color("#c2382c"))
		for tick in 3: trim.box(p + Vector3(-0.42 + tick * 0.42, high - 0.09, 1.19 - mark * 0.035), Vector3(0.03, 0.14, 0.05), ColdKit.DARK)
	trim.box(p + Vector3(-0.98, 1.1, 0.62), Vector3(0.62, 1.2, 0.08), Color("#3b484c"), Basis(Vector3.UP, -1.0))
	# Gallery, lamp cage and cap.
	solid.drum("plates", p + Vector3(0, 5.94, 0), 2.9, 0.12, Color("#5c6468"))
	for post in 12:
		var out := Basis(Vector3.UP, TAU * post / 12.0) * Vector3(0, 0, 1.38)
		var next := Basis(Vector3.UP, TAU * (post + 1) / 12.0) * Vector3(0, 0, 1.38)
		trim.box(p + out + Vector3(0, 6.3, 0), Vector3(0.05, 0.66, 0.05), ColdKit.STEEL)
		if post == 4: continue
		for rail: float in [6.32, 6.62]: trim.tube(p + (out + next) * 0.5 + Vector3(0, rail, 0), 0.025, 0.025, out.distance_to(next), ColdKit.STEEL, 5, ColdKit._along(next - out))
	for bar in 8:
		var out := Basis(Vector3.UP, TAU * bar / 8.0) * Vector3(0, 0, 0.78)
		trim.box(p + out + Vector3(0, 6.62, 0), Vector3(0.06, 1.3, 0.06), ColdKit.DARK)
	trim.tube(p + Vector3(0, 7.34, 0), 1.0, 0.92, 0.16, Color("#4d5559"), 20)
	trim.tube(p + Vector3(0, 7.66, 0), 0.92, 0.12, 0.5, Color("#8c4238"), 20)
	trim.tube(p + Vector3(0, 8.3, 0), 0.03, 0.015, 0.9, ColdKit.DARK, 6)
	solid.pipe([p + Vector3(0.95, 0.5, 0.75), p + Vector3(0.86, 3.2, 0.68), p + Vector3(0.78, 5.8, 0.6)] as Array[Vector3], 0.05)
	solid.rubble(p + Vector3(-1.9, 0.0, 0.9), 0.6, 6)
	solid.kit.contact(p, 4.4, 4.2)
	lit.sign_board(p + Vector3(0.0, 3.02, 1.2), "23:58", Vector2(0.82, 0.3))
	lit.led(p + Vector3(0, 8.78, 0), Vector3(0.12, 0.12, 0.12), ALARM, Basis.IDENTITY, 0.5)
	lit.led(p + Vector3(0, 6.64, 0), Vector3(0.36, 0.7, 0.36), Color("#ffe2a8"))
	lit.kit.lamp_light(p + Vector3(0.6, 2.6, 2.4), 7.0, COLD_LIGHT, 1.6)


# --- A pointer worth two hundred --------------------------------------------------------------

static func _star_court(solid: ColdKit, lit: ColdKit, p: Vector3) -> void:
	var trim := solid.kit.detail
	solid.drum("concrete", p + Vector3(0, 0.1, 0), 6.0, 0.2, Color("#7f837d"))
	solid.drum("concrete", p + Vector3(0, 0.28, 0), 4.4, 0.18, Color("#979a92"))
	solid.drum("concrete", p + Vector3(0, 0.95, 0), 1.15, 1.3, Color("#8a8d86"), true)
	for step in 24:
		var turn := Basis(Vector3.UP, TAU * step / 24.0)
		trim.box(p + turn * Vector3(0, 0.385, 1.9), Vector3(0.05 if step % 6 != 0 else 0.14, 0.04, 0.34), BRASS, turn)
	# Three hoops round nothing: the pointer's mount is bent open.
	for hoop in 3:
		var tilt := Basis.from_euler(Vector3(0.35 + hoop * 0.6, 0.4, 0.25 + hoop * 0.7))
		_hoop(trim, p + Vector3(0, 2.75, 0), 1.45 - hoop * 0.14, 0.05, BRASS.darkened(hoop * 0.1), tilt)
	trim.tube(p + Vector3(0, 1.75, 0), 0.16, 0.1, 0.4, ColdKit.STEEL, 10)
	trim.ball(p + Vector3(0, 2.75, 0), 0.2, Color("#4a6660"))
	for claw: float in [-1.0, 1.0]: trim.box(p + Vector3(claw * 0.16, 3.05, 0), Vector3(0.05, 0.34, 0.1), Color("#c9ccc6"), Basis(Vector3.BACK, -claw * 0.7))
	trim.box(p + Vector3(0.75, 0.42, 1.3), Vector3(0.9, 0.05, 0.06), ColdKit.RUST, Basis(Vector3.UP, 0.5))
	for side: float in [-1.0, 1.0]:
		solid.slab("concrete", p + Vector3(side * 2.35, 0.48, 0.7), Vector3(0.6, 0.42, 1.8), Color("#979a92"), 0.0, true)
	# Someone sleeps here when it does not rain.
	trim.box(p + Vector3(2.35, 0.75, 0.75), Vector3(0.56, 0.1, 1.6), Color("#4f5d54"))
	trim.box(p + Vector3(2.35, 0.84, 0.05), Vector3(0.46, 0.14, 0.3), Color("#7e6a58"))
	solid.kit.contact(p, 6.4, 5.8)
	lit.led(p + Vector3(0, 0.4, -1.55), Vector3(0.5, 0.04, 0.1), ALARM, Basis.IDENTITY, 0.8)
	lit.kit.lamp_light(p + Vector3(0, 2.4, 1.8), 7.5, COLD_LIGHT, 1.7)


# --- Fined three times ---------------------------------------------------------------------

static func _glasshouse(solid: ColdKit, lit: ColdKit, p: Vector3) -> void:
	var trim := solid.kit.detail
	solid.slab("brick", p + Vector3(0, 0.35, 0), Vector3(3.7, 0.7, 4.4), Color("#8d7a6c"), 0.0, true)
	for x: float in [-1.75, 1.75]:
		for bay in 5: trim.box(p + Vector3(x, 1.65, -2.1 + bay * 1.05), Vector3(0.09, 1.95, 0.09), GALVANISED)
		trim.box(p + Vector3(x, 2.62, 0), Vector3(0.12, 0.1, 4.4), GALVANISED)
	for bay in 5:
		for side: float in [-1.0, 1.0]:
			var eave := p + Vector3(side * 1.75, 2.62, -2.1 + bay * 1.05)
			var ridge := p + Vector3(0, 3.7, -2.1 + bay * 1.05)
			trim.tube((eave + ridge) * 0.5, 0.045, 0.045, eave.distance_to(ridge), GALVANISED, 5, ColdKit._along(ridge - eave))
	trim.box(p + Vector3(0, 3.72, 0), Vector3(0.12, 0.1, 4.4), GALVANISED)
	for x: float in [-0.62, 0.62]: trim.box(p + Vector3(x, 1.75, 2.16), Vector3(0.08, 2.1, 0.08), GALVANISED)
	trim.box(p + Vector3(0, 2.62, 2.16), Vector3(3.5, 0.1, 0.1), GALVANISED)
	# Penalty notices over the cracks, stamped red.
	for notice in 9:
		var front := notice < 5
		var spot := Vector3(-1.4 + notice * 0.7, 1.2 + (notice * 37 % 5) * 0.27, 2.23) if front else Vector3(1.8, 1.2 + (notice * 23 % 4) * 0.3, -1.5 + (notice - 5) * 0.9)
		if front and absf(spot.x) < 0.5: continue
		var turn := Basis(Vector3.UP, 0.0 if front else PI * 0.5) * Basis(Vector3.BACK, (notice % 3 - 1) * 0.18)
		trim.box(p + spot, Vector3(0.36, 0.48, 0.015), PAPER.darkened(notice % 3 * 0.07), turn)
		trim.box(p + spot + turn * Vector3(0.05, -0.1, 0.01), Vector3(0.16, 0.12, 0.012), Color("#b0342a"), turn)
	# Beds inside, on scrap racks.
	for side: float in [-1.0, 1.0]:
		trim.box(p + Vector3(side * 1.05, 1.1, -0.2), Vector3(0.9, 0.16, 3.4), Color("#5b4a3a"))
		for plant in 6:
			var root := p + Vector3(side * (1.05 + (plant % 2) * 0.16), 1.18, -1.65 + plant * 0.58)
			trim.tube(root + Vector3(0, 0.3, 0), 0.02, 0.015, 0.6, Color("#4e6b3c"), 5)
			for leaf in 3: trim.ball(root + Vector3(sin(leaf * 2.1) * 0.12, 0.3 + leaf * 0.14, cos(leaf * 2.1) * 0.12), 0.13, Color("#557a45").darkened(leaf * 0.06))
	# The four pots by the door; coastal_discoveries.gd opens a flower over each.
	for pot in 4:
		var foot := p + Vector3(-1.2 + pot * 0.8, 0.0, 2.65)
		trim.tube(foot + Vector3(0, 0.3, 0), 0.22, 0.28, 0.5, [Color("#8a5a44"), Color("#5b6f6d"), Color("#8f9690"), Color("#7a5a44")][pot], 10)
		trim.tube(foot + Vector3(0, 0.95, 0), 0.03, 0.02, 0.9, Color("#4e6b3c"), 5)
		for leaf in 4: trim.ball(foot + Vector3(cos(leaf * 1.6) * 0.17, 0.7 + leaf * 0.1, sin(leaf * 1.6) * 0.17), 0.13, Color("#5e8449").darkened(leaf * 0.04))
	solid.kit.contact(p, 4.4, 5.2)
	# Grow lights: the only warm-pink thing on this shore.
	for side: float in [-1.0, 1.0]: lit.led(p + Vector3(side * 1.05, 2.35, -0.2), Vector3(0.07, 0.05, 3.2), Color("#ff6fb8"), Basis.IDENTITY, 0.9 if side > 0 else 1.0)
	lit.kit.lamp_light(p + Vector3(0, 2.2, 0.6), 6.5, Color("#ff8cc8"), 1.9)


static func _glaze(world: Node3D, p: Vector3) -> void:
	var glass: StandardMaterial3D = world.material_cache.get("coastal-glass")
	if glass == null:
		glass = StandardMaterial3D.new()
		glass.albedo_color = Color("#7fa49b", 0.26)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.12
		glass.metallic_specular = 0.8
		world.material_cache["coastal-glass"] = glass
	var panes := Kit.Sculpt.new()
	for bay in 4:
		var z := -1.575 + bay * 1.05
		for side: float in [-1.0, 1.0]:
			panes.box(Vector3(side * 1.75, 1.65, z), Vector3(0.02, 1.85, 0.94), Color.WHITE)
			# One roof pane is out.
			if bay == 2 and side > 0: continue
			panes.box(Vector3(side * 0.875, 3.16, z), Vector3(2.02, 0.02, 0.94), Color.WHITE, Basis(Vector3.BACK, -side * 0.553))
	for x: float in [-1.17, 1.17]: panes.box(Vector3(x, 1.65, 2.16), Vector3(1.02, 1.85, 0.02), Color.WHITE)
	var glazing: MeshInstance3D = world._mesh(panes.mesh(), p, glass, false)
	glazing.name = "CoastalGlasshouse"
	glazing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- A third of the island's power -----------------------------------------------------------

static func _waterwheel(solid: ColdKit, lit: ColdKit, p: Vector3) -> void:
	var trim := solid.kit.detail
	for z: float in [-0.95, 0.95]:
		solid.slab("concrete", p + Vector3(0, 0.55, z), Vector3(0.9, 1.1, 0.36), Color("#8d918c"), 0.0, true)
		for lean: float in [-0.5, 0.5]:
			var foot := p + Vector3(lean, 1.05, z)
			var head := p + Vector3(0, 2.5, z)
			trim.tube((foot + head) * 0.5, 0.07, 0.07, foot.distance_to(head), ColdKit.STEEL, 6, ColdKit._along(head - foot))
		trim.tube(p + Vector3(0, 2.4, z), 0.2, 0.2, 0.26, ColdKit.DARK, 12, Basis(Vector3.RIGHT, PI * 0.5))
	for side: float in [-1.0, 1.0]: solid.slab("concrete", p + Vector3(side * 1.25, 0.32, 0), Vector3(0.22, 0.44, 5.6), Color("#7f837d"), 0.0, true)
	# Generator behind the wheel, and the cable that leaves for the plaza.
	solid.slab("panel", p + Vector3(0, 0.75, -1.9), Vector3(1.5, 1.2, 0.95), Color("#5f7a72"), 0.0, true)
	trim.tube(p + Vector3(0, 2.0, -1.45), 0.42, 0.42, 0.9, Color("#4d5559"), 16, Basis(Vector3.RIGHT, PI * 0.5))
	for fin in 5: trim.tube(p + Vector3(0, 2.0, -1.8 + fin * 0.17), 0.47, 0.47, 0.04, ColdKit.STEEL, 16, Basis(Vector3.RIGHT, PI * 0.5))
	trim.box(p + Vector3(0, 1.45, -1.6), Vector3(0.7, 0.3, 0.8), ColdKit.STEEL)
	solid.cable(p + Vector3(0.5, 1.35, -2.2), p + Vector3(2.4, 2.9, -2.6), 0.4, 0.05)
	trim.tube(p + Vector3(2.4, 1.5, -2.6), 0.07, 0.05, 3.0, ColdKit.STEEL, 7)
	# Its own lamp: bulb in, wires hanging.
	trim.tube(p + Vector3(-1.75, 1.35, -1.2), 0.05, 0.04, 2.5, ColdKit.STEEL, 7)
	trim.tube(p + Vector3(-1.75, 2.7, -1.2), 0.22, 0.08, 0.2, Color("#4d5559"), 12)
	trim.ball(p + Vector3(-1.75, 2.56, -1.2), 0.1, Color("#8b8f86"))
	solid.cable(p + Vector3(-1.75, 2.5, -1.15), p + Vector3(-1.5, 1.3, -1.1), 0.05, 0.025)
	solid.kit.contact(p, 3.6, 5.0)
	for index in 3: lit.led(p + Vector3(-0.4 + index * 0.4, 1.1, -1.41), Vector3(0.12, 0.05, 0.03), Color("#7dffb4"), Basis.IDENTITY, 1.0 if index < 2 else 0.5)
	lit.kit.lamp_light(p + Vector3(-0.6, 2.4, 2.4), 6.5, COLD_LIGHT, 1.5)


static func _hang_wheel(world: Node3D, p: Vector3) -> void:
	var pivot := _pivot(world, "CoastalWaterwheelRotor", p + Vector3(0, 2.4, 0))
	world.coastal_rotors.append(pivot)
	var wheel := Kit.Sculpt.new()
	for z: float in [-0.5, 0.5]:
		for radius: float in [1.9, 1.45]: _hoop(wheel, Vector3(0, 0, z), radius, 0.07 if radius > 1.5 else 0.04, ColdKit.STEEL, Basis(Vector3.RIGHT, PI * 0.5))
	wheel.tube(Vector3.ZERO, 0.14, 0.14, 2.1, ColdKit.DARK, 10, Basis(Vector3.RIGHT, PI * 0.5))
	for spoke in 12:
		var turn := Basis(Vector3.BACK, TAU * spoke / 12.0)
		for z: float in [-0.5, 0.5]:
			if spoke % 2 == 0: wheel.box(turn * Vector3(0, 0.95, z), Vector3(0.09, 1.9, 0.06), ColdKit.STEEL, turn)
		# One blade is newer than the rest, one is gone.
		if spoke == 7: continue
		wheel.box(turn * Vector3(0.04, 1.72, 0), Vector3(0.07, 0.56, 1.04), GALVANISED if spoke == 3 else ColdKit.RUST.darkened(spoke % 3 * 0.08), turn * Basis(Vector3.BACK, 0.25))
	_loose(world, pivot, wheel)
	var flow: MeshInstance3D = world._box(p + Vector3(0, 0.2, 0), Vector3(2.4, 0.16, 5.4), Color("#22474b"))
	flow.name = "CoastalWaterFlow"


# --- Shared parts ---------------------------------------------------------------------------

## A hoop lying in its own XZ plane before `turn`.
static func _hoop(sculpt: Kit.Sculpt, center: Vector3, radius: float, thickness: float, color: Color, turn: Basis) -> void:
	const SIDES := 24
	for side in SIDES:
		var from := turn * (Basis(Vector3.UP, TAU * side / SIDES) * Vector3(0, 0, radius))
		var to := turn * (Basis(Vector3.UP, TAU * (side + 1) / SIDES) * Vector3(0, 0, radius))
		sculpt.tube(center + (from + to) * 0.5, thickness, thickness, from.distance_to(to) + thickness * 0.4, color, 6, ColdKit._along(to - from))


static func _pivot(world: Node3D, title: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = title
	pivot.position = at
	world.add_child(pivot)
	return pivot


static func _loose(world: Node3D, pivot: Node3D, sculpt: Kit.Sculpt) -> void:
	var part := MeshInstance3D.new()
	part.mesh = sculpt.mesh()
	part.material_override = world._vertex_color_material("scenery-detail")
	pivot.add_child(part)
