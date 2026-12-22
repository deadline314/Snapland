extends RefCounted
## A region's gate, as the checkpoint it is: two ticket pylons, a sign truss with a
## status bar you can read from the far end of the road, and on top one large piece
## of whatever is behind it. Built at the origin and handed to the gate node, which
## ParkWorld turns and places. The barred leaves and the count belong to ParkWorld.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")

const PYLON_X := 1.36
const TRUSS_Y := 2.84
const SHUT := Color("#ff4030")
const OPEN := Color("#6dffb0")
const PAINT := Color("#8f979a")
const DARK := Color("#20272b")
## The one bright colour of each region (design/07-cold-park/art-bible.md).
const ACCENTS := {
	"harbor": Color("#ff9a3c"), "candy": Color("#ff5fae"), "nightmarket": Color("#ff3fc0"),
	"circus": Color("#e6f0ff"), "toy": Color("#ffc21f"), "garden": Color("#4dffb8"),
	"hotel": Color("#b8fff0"), "sky": Color("#ff9f5a"), "cinema": Color("#ffd08a"), "theatre": Color("#ff2f2f"),
}


## `faces_away` gates stand between the camera and a visitor, so they open like a
## building and carry their words on the side the camera sees.
static func build(world: Node3D, gate: Node3D, region: String, faces_away: bool) -> void:
	var accent: Color = ACCENTS.get(region, OPEN)
	if not ACCENTS.has(region): push_warning("Gate '%s' has no accent colour or crown." % region)
	var face := -1.0 if faces_away else 1.0
	var blocker: StaticBody3D = world._district_occlusion_blocker(gate, "GateOcclusionBlocker") if faces_away else null
	if faces_away: world.occlusion_controller.begin_building()
	var first: int = world.get_child_count()
	var solid := ColdKit.new(Kit.new(world))
	var lit := ColdKit.new(Kit.new(world))
	_checkpoint(solid, lit, accent, face)
	_crown(region, solid, lit, accent, face)
	solid.kit.commit()
	world._adopt_district_geometry(gate, first)
	if faces_away: world.occlusion_controller.finish_building(blocker)
	first = world.get_child_count()
	lit.kit.commit()
	var bar: MeshInstance3D = world._box(Vector3(0, TRUSS_Y - 0.42, 0.3 * face), Vector3(2.1, 0.09, 0.09), SHUT)
	bar.name = "GateSignal"
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world._adopt_district_geometry(gate, first)
	gate.set_meta("signal", bar)
	set_signal(gate, false)
	for side: float in [-1.0, 1.0]: _wall(gate, Vector3(side * PYLON_X, 1.35, 0), Vector3(0.66, 2.7, 0.7))


## Red bar while the gate is shut, green once it lets you through.
static func set_signal(gate: Node3D, open: bool) -> void:
	var bar := gate.get_meta("signal", null) as MeshInstance3D
	if bar != null: bar.material_override = ColdKit.light_material(OPEN if open else SHUT, 2.6)


static func _checkpoint(solid: ColdKit, lit: ColdKit, accent: Color, face: float) -> void:
	var trim := solid.kit.detail
	solid.slab("plates", Vector3(0, 0.18, 0), Vector3(3.9, 0.22, 1.5), Color("#6b7478"))
	for z: float in [-0.7, 0.7]: trim.box(Vector3(0, 0.3, z), Vector3(3.9, 0.03, 0.1), ColdKit.HAZARD)
	for side: float in [-1.0, 1.0]:
		var x := side * PYLON_X
		solid.slab("concrete", Vector3(x, 0.42, 0), Vector3(0.92, 0.5, 0.98), Color("#85898a"))
		solid.slab("panel", Vector3(x, 1.65, 0), Vector3(0.66, 2.0, 0.7), PAINT)
		trim.box(Vector3(x, 2.58, 0), Vector3(0.78, 0.2, 0.82), DARK)
		trim.box(Vector3(x, 0.8, 0.36 * face), Vector3(0.5, 0.12, 0.03), ColdKit.HAZARD)
		for bolt: float in [-0.36, 0.36]: trim.tube(Vector3(x + bolt, 0.7, 0.4 * face), 0.04, 0.04, 0.08, ColdKit.DARK, 6)
		# Ticket reader: a hood, a slot, a lens.
		trim.box(Vector3(x, 1.52, 0.4 * face), Vector3(0.4, 0.52, 0.16), DARK)
		trim.box(Vector3(x, 1.8, 0.46 * face), Vector3(0.46, 0.05, 0.3), ColdKit.STEEL)
		trim.box(Vector3(x, 1.36, 0.49 * face), Vector3(0.26, 0.03, 0.03), ColdKit.STEEL)
		lit.led(Vector3(x, 1.6, 0.485 * face), Vector3(0.28, 0.14, 0.02), accent)
		lit.led(Vector3(x - side * 0.34, 1.7, 0), Vector3(0.03, 1.5, 0.05), accent)
		# Camera on an arm, aimed at whoever is standing there.
		trim.box(Vector3(x + side * 0.42, 2.5, 0.25 * face), Vector3(0.3, 0.05, 0.05), ColdKit.STEEL)
		trim.box(Vector3(x + side * 0.52, 2.42, 0.42 * face), Vector3(0.14, 0.14, 0.34), Color("#c6c9c3"), Basis(Vector3.UP, -side * face * 0.4) * Basis(Vector3.RIGHT, 0.35 * face))
	# The sign truss.
	trim.box(Vector3(0, TRUSS_Y, 0), Vector3(3.3, 0.62, 0.5), DARK)
	for y: float in [TRUSS_Y - 0.34, TRUSS_Y + 0.34]: trim.box(Vector3(0, y, 0), Vector3(3.46, 0.08, 0.62), ColdKit.STEEL)
	for rib in 7: trim.box(Vector3(-1.56 + rib * 0.52, TRUSS_Y, -0.27 * face), Vector3(0.06, 0.6, 0.06), ColdKit.STEEL)
	lit.neon([Vector3(-1.58, TRUSS_Y + 0.26, 0.28 * face), Vector3(1.58, TRUSS_Y + 0.26, 0.28 * face)] as Array[Vector3], accent, 0.02)
	solid.cable(Vector3(1.6, TRUSS_Y + 0.2, -0.2 * face), Vector3(1.75, 0.4, -0.35 * face), 0.1, 0.035)


## What the region makes, keeps or hides, bolted on top.
static func _crown(region: String, solid: ColdKit, lit: ColdKit, accent: Color, face: float) -> void:
	var trim := solid.kit.detail
	var top := TRUSS_Y + 0.38
	match region:
		"harbor": # A container on the hook of a jib crane.
			trim.box(Vector3(-1.25, top + 1.1, 0), Vector3(0.2, 2.2, 0.2), ColdKit.HAZARD.darkened(0.2))
			trim.box(Vector3(0.05, top + 2.1, 0), Vector3(3.4, 0.16, 0.18), ColdKit.HAZARD.darkened(0.2))
			solid.cable(Vector3(-1.25, top + 2.7, 0), Vector3(1.6, top + 2.18, 0), 0.0, 0.03)
			trim.box(Vector3(-1.25, top + 2.45, 0), Vector3(0.12, 0.6, 0.12), ColdKit.STEEL)
			for x: float in [0.1, 1.3]: solid.cable(Vector3(0.7, top + 2.0, 0), Vector3(x, top + 1.22, 0), 0.0, 0.025)
			solid.slab("corrugated", Vector3(0.7, top + 0.84, 0), Vector3(1.5, 0.74, 0.7), Color("#8c4a34"))
			lit.led(Vector3(1.72, top + 2.24, 0), Vector3(0.1, 0.1, 0.1), SHUT, Basis.IDENTITY, 0.55)
		"candy": # Storage tanks, the sight glass running pink.
			for tank in 3:
				var x := -0.95 + tank * 0.95
				var tall := 1.5 if tank == 1 else 1.05
				solid.drum("plates", Vector3(x, top + tall * 0.5, 0), 0.78, tall, Color("#c8c5bd"))
				trim.tube(Vector3(x, top + tall + 0.1, 0), 0.39, 0.16, 0.2, PAINT, 14)
				lit.led(Vector3(x, top + tall * 0.5, 0.4 * face), Vector3(0.07, tall * 0.7, 0.05), accent)
			solid.pipe([Vector3(-0.95, top + 1.24, 0), Vector3(-0.95, top + 1.8, 0), Vector3(0.95, top + 1.8, 0), Vector3(0.95, top + 1.24, 0)] as Array[Vector3], 0.06)
		"nightmarket": # Signs on top of signs.
			for sign_box: Array in [[Vector3(-0.8, 0.5, 0), Vector2(1.1, 0.8), accent], [Vector3(0.45, 0.4, 0.1), Vector2(1.2, 0.55), Color("#4fe6ff")], [Vector3(0.1, 1.15, -0.05), Vector2(1.5, 0.6), accent], [Vector3(1.2, 1.1, 0), Vector2(0.42, 1.5), Color("#4fe6ff")]]:
				var at: Vector3 = sign_box[0] + Vector3(0, top, 0)
				var size: Vector2 = sign_box[1]
				trim.box(at, Vector3(size.x, size.y, 0.2), DARK)
				lit.neon_frame(at + Vector3(0, 0, 0.13 * face), size * 0.84, sign_box[2], 0.0, 0.5 if size.x < 0.5 else 1.0)
				for stroke in 3: lit.led(at + Vector3(0, (stroke - 1) * size.y * 0.2, 0.13 * face), Vector3(size.x * (0.5 - stroke * 0.1), 0.045, 0.03), sign_box[2])
			trim.box(Vector3(0, top + 1.65, 0.1), Vector3(2.7, 0.05, 1.0), Color("#39455a"), Basis(Vector3.RIGHT, 0.2 * face))
		"circus": # A ring of mirrors round one lamp.
			for shard in 9:
				if shard == 2: continue
				var turn := Basis(Vector3.BACK, TAU * shard / 9.0)
				trim.box(Vector3(0, top + 1.1, 0) + turn * Vector3(0, 0.86, 0), Vector3(0.52, 0.34, 0.05), Color("#a9bcc4"), turn * Basis(Vector3.RIGHT, 0.12 * (shard % 3 - 1)))
				trim.box(Vector3(0, top + 1.1, -0.04 * face) + turn * Vector3(0, 0.86, 0), Vector3(0.58, 0.4, 0.05), Color("#5a2a2a"), turn)
			trim.tube(Vector3(0, top + 1.1, 0), 0.3, 0.24, 0.3, DARK, 14, Basis(Vector3.RIGHT, PI * 0.5))
			trim.box(Vector3(0, top + 0.4, 0), Vector3(0.12, 0.8, 0.12), ColdKit.STEEL)
			lit.led(Vector3(0, top + 1.1, 0.18 * face), Vector3(0.34, 0.34, 0.06), accent)
		"toy": # A gear, and the claw that lifts the heads.
			for tooth in 12:
				var turn := Basis(Vector3.BACK, TAU * tooth / 12.0)
				trim.box(Vector3(-0.7, top + 0.72, 0) + turn * Vector3(0, 0.66, 0), Vector3(0.2, 0.22, 0.2), Color("#7a5a3c"), turn)
			trim.tube(Vector3(-0.7, top + 0.72, 0), 0.6, 0.6, 0.18, Color("#7a5a3c"), 20, Basis(Vector3.RIGHT, PI * 0.5))
			trim.tube(Vector3(-0.7, top + 0.72, 0), 0.2, 0.2, 0.28, ColdKit.STEEL, 12, Basis(Vector3.RIGHT, PI * 0.5))
			trim.box(Vector3(0.75, top + 1.9, 0), Vector3(1.5, 0.12, 0.16), accent.darkened(0.25))
			trim.box(Vector3(1.4, top + 0.95, 0), Vector3(0.14, 1.9, 0.14), ColdKit.STEEL)
			trim.box(Vector3(0.6, top + 1.62, 0), Vector3(0.06, 0.5, 0.06), ColdKit.STEEL)
			for finger in 3:
				var out := Basis(Vector3.UP, TAU * finger / 3.0)
				trim.box(Vector3(0.6, top + 1.2, 0) + out * Vector3(0, 0, 0.3), Vector3(0.07, 0.5, 0.06), ColdKit.STEEL, out * Basis(Vector3.RIGHT, -0.35))
			trim.ball(Vector3(0.6, top + 0.88, 0), 0.32, Color("#c9b9a4"), Color.TRANSPARENT, 12, 8)
			for ear: float in [-0.24, 0.24]: trim.ball(Vector3(0.6 + ear, top + 1.14, 0), 0.12, Color("#c9b9a4"))
			lit.led(Vector3(0.7, top + 0.92, 0.3 * face), Vector3(0.08, 0.08, 0.04), accent, Basis.IDENTITY, 0.5)
		"garden": # A specimen that outgrew its tank.
			solid.drum("panel", Vector3(0, top + 0.16, 0), 1.3, 0.32, PAINT)
			solid.drum("panel", Vector3(0, top + 1.72, 0), 1.3, 0.16, PAINT)
			for bar in 6: trim.box(Vector3(0, top + 0.95, 0) + Basis(Vector3.UP, TAU * bar / 6.0) * Vector3(0, 0, 0.58), Vector3(0.05, 1.4, 0.05), ColdKit.STEEL)
			for vine in 7:
				var turn := Basis(Vector3.UP, vine * 0.9)
				var root := Vector3(0, top + 0.3, 0)
				var tip := root + turn * Vector3(0, 0.7 + (vine % 3) * 0.42, 0.5 + (vine % 2) * 0.35)
				trim.tube((root + tip) * 0.5, 0.06, 0.03, root.distance_to(tip), Color("#3d5a35"), 6, ColdKit._along(tip - root))
				trim.ball(tip, 0.2, Color("#4e6f3f").darkened(vine % 3 * 0.1), Color.TRANSPARENT, 8, 5, 0.6)
				lit.led(tip + turn * Vector3(0, 0.08, 0.14), Vector3(0.09, 0.09, 0.09), accent)
		"hotel": # Capsules, billed by the hour; one light is still on.
			for row in 2:
				for column in 3:
					var at := Vector3(-0.95 + column * 0.95, top + 0.4 + row * 0.78, 0)
					solid.slab("panel", at, Vector3(0.9, 0.74, 0.8), Color("#8fa59a"))
					trim.tube(at + Vector3(0, 0, 0.41 * face), 0.27, 0.27, 0.05, DARK, 16, Basis(Vector3.RIGHT, PI * 0.5))
					if row == 1 and column == 0: lit.led(at + Vector3(0, 0, 0.44 * face), Vector3(0.42, 0.42, 0.03), accent, Basis.IDENTITY, 0.5)
			trim.tube(Vector3(1.0, top + 1.95, 0), 0.03, 0.02, 0.9, ColdKit.DARK, 6)
		"sky": # A cabin that came off the wheel, still on its spoke.
			var broken := Basis(Vector3.BACK, 0.35)
			for rail: float in [-0.12, 0.12]: trim.box(Vector3(-0.45, top + 1.0, rail), Vector3(0.09, 2.3, 0.07), ColdKit.STEEL, Basis(Vector3.BACK, -0.7))
			for part in 7:
				var angle := 0.35 + part * 0.2
				trim.box(Vector3(-1.7, top - 0.1, 0) + Basis(Vector3.BACK, -angle) * Vector3(0, 2.5, 0), Vector3(0.54, 0.1, 0.3), Color("#9fb0ba"), Basis(Vector3.BACK, -angle))
			solid.slab("panel", Vector3(0.85, top + 0.62, 0), Vector3(0.95, 0.95, 0.8), Color("#c7793f"), 0.0)
			trim.box(Vector3(0.85, top + 0.76, 0), Vector3(1.0, 0.4, 0.86), DARK)
			trim.box(Vector3(0.75, top + 1.16, 0), Vector3(1.1, 0.12, 0.95), Color("#c6c9c3"), broken)
			lit.led(Vector3(0.85, top + 0.34, 0.42 * face), Vector3(0.6, 0.05, 0.04), accent, Basis.IDENTITY, 0.6)
		"cinema": # Studio lamps, all of them pointed at you.
			trim.box(Vector3(0, top + 1.55, 0), Vector3(3.0, 0.08, 0.08), ColdKit.STEEL)
			for post: float in [-1.4, 1.4]: trim.box(Vector3(post, top + 0.78, 0), Vector3(0.09, 1.56, 0.09), ColdKit.STEEL)
			for lamp in 3:
				var at := Vector3(-0.95 + lamp * 0.95, top + 1.02 + (lamp % 2) * 0.1, 0.1 * face)
				var aim := Basis(Vector3.RIGHT, 0.35 * face)
				trim.tube(at, 0.34 if face > 0 else 0.26, 0.26 if face > 0 else 0.34, 0.5, DARK, 14, aim * Basis(Vector3.RIGHT, -PI * 0.5))
				for flap: float in [-1.0, 1.0]: trim.box(at + aim * Vector3(flap * 0.36, 0, 0.36 * face), Vector3(0.03, 0.5, 0.26), DARK, aim * Basis(Vector3.UP, flap * face * 0.45))
				lit.led(at + aim * Vector3(0, 0, 0.27 * face), Vector3(0.46, 0.46, 0.04), accent, aim, 0.5 if lamp == 2 else 1.0)
			trim.box(Vector3(0, top + 0.25, 0), Vector3(1.0, 0.5, 0.1), Color("#1d3a8c"))
		_: # The theatre: server racks, and the safelight above them.
			for rack in 4:
				var at := Vector3(-1.14 + rack * 0.76, top + 0.78, 0)
				solid.slab("panel", at, Vector3(0.7, 1.56 - rack % 2 * 0.2, 0.7), Color("#33282b"))
				for slot in 7: trim.box(at + Vector3(0, -0.5 + slot * 0.17, 0.36 * face), Vector3(0.56, 0.1, 0.03), Color("#15181a"))
				for slot in 5: lit.led(at + Vector3(-0.2 + (slot * 3 + rack) % 4 * 0.1, -0.48 + slot * 0.22, 0.385 * face), Vector3(0.05, 0.05, 0.02), accent, Basis.IDENTITY, 0.5 if (slot + rack) % 3 == 0 else 1.0)
			trim.tube(Vector3(0, top + 1.85, 0), 0.5, 0.2, 0.28, DARK, 16)
			lit.led(Vector3(0, top + 1.68, 0), Vector3(0.66, 0.1, 0.4), accent)


static func _wall(gate: Node3D, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "GatePylon"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = center
	body.add_child(shape)
	gate.add_child(body)
