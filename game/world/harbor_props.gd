extends RefCounted
## Signature props of the drowned container port. Big faces come from the cold
## kit's textured masses, small parts merge into the region's one trim mesh.

const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
const LIGHT_BEAM := preload("res://game/world/light_beam.gdshader")
## The port's only bright colour. Everything else stays low in saturation.
const SODIUM := Color("#ff9438")
const BONE := Color("#a7a397")
const STEEL := Color("#4c565a")
const DARK := Color("#161c1f")
const RUST := Color("#6a3826")
const GREEN := Color("#30473f")
const SLATE := Color("#3c4b56")
const OCHRE := Color("#6b5733")
const WOOD := Color("#4a3e33")
const PAINTS: Array[Color] = [Color("#8a4128"), Color("#3f6156"), Color("#48637a"), Color("#8a7038"), Color("#6f787a"), Color("#6a3632")]


# --- The watchtower ---------------------------------------------------------------

## The old lighthouse, taken over by the camera network: stained shaft, steel
## gallery full of lenses, one searchlight. Returns the parts the world drives:
## the turning head, its cone, the pool it throws and the spot light.
static func watchtower(world: Node3D, kit: Kit, cold: Cold, at: Vector3) -> Dictionary:
	const SHAFT := 6.2
	cold.drum("concrete", at + Vector3(0, 0.45, 0), 2.5, 0.9, BONE.darkened(0.25))
	cold.drum("concrete", at + Vector3(0, 1.1, 0), 2.1, 0.5, BONE.darkened(0.1))
	# What is left of the white paint, then bare concrete above it.
	cold.drum("concrete", at + Vector3(0, 2.6, 0), 1.86, 2.6, Color("#c9c6ba"))
	cold.drum("concrete", at + Vector3(0, 5.05, 0), 1.72, 2.4, BONE.darkened(0.2))
	kit.blocker(at + Vector3(0, SHAFT * 0.5, 0), Vector3(1.9, SHAFT, 1.9), 0.0, "metal")
	kit.contact(at, 3.6, 3.2)
	var trim := Kit.Sculpt.new()
	trim.frame = Transform3D(Basis.IDENTITY, at)
	for y: float in [1.36, 2.35, 3.9, 5.1]:
		trim.tube(Vector3(0, y, 0), 0.97, 0.97, 0.1, STEEL.darkened(0.2), 16)
	# Steel door, its canopy, and the cable trunk that feeds the head.
	trim.box(Vector3(-0.1, 1.0, 1.12), Vector3(0.86, 1.8, 0.2), DARK)
	trim.box(Vector3(-0.1, 0.96, 1.22), Vector3(0.68, 1.62, 0.06), RUST.darkened(0.2))
	for y: float in [0.55, 1.4]: trim.box(Vector3(-0.1, y, 1.26), Vector3(0.6, 0.07, 0.04), STEEL)
	trim.box(Vector3(-0.1, 2.02, 1.3), Vector3(1.2, 0.07, 0.6), STEEL.darkened(0.25), Basis(Vector3.RIGHT, 0.12))
	for x: float in [0.42, 0.56, 0.72]:
		trim.tube(Vector3(x, 3.4, sqrt(0.93 - x * x) + 0.02), 0.045, 0.045, 5.6, DARK.lightened(0.05), 6)
	for y in 7: trim.box(Vector3(0.57, 1.0 + y * 0.8, 0.78), Vector3(0.5, 0.06, 0.12), STEEL)
	# Caged ladder up the west side.
	for z: float in [-0.2, 0.2]: trim.box(Vector3(-1.06, 3.5, z), Vector3(0.05, 5.6, 0.05), STEEL)
	for rung in 17: trim.box(Vector3(-1.06, 0.9 + rung * 0.33, 0), Vector3(0.04, 0.04, 0.4), STEEL)
	for hoop in 5: trim.box(Vector3(-1.38, 2.6 + hoop * 0.75, 0), Vector3(0.05, 0.05, 0.62), STEEL)
	# Gallery on brackets.
	trim.tube(Vector3(0, SHAFT, 0), 1.0, 1.62, 0.3, STEEL.darkened(0.35), 12)
	trim.tube(Vector3(0, SHAFT + 0.2, 0), 1.72, 1.72, 0.1, STEEL.darkened(0.1), 12)
	for post in 12:
		var out := Basis(Vector3.UP, TAU * post / 12.0)
		trim.box(out * Vector3(0, SHAFT + 0.68, 1.64), Vector3(0.05, 0.9, 0.05), STEEL)
		if post % 5 == 3: continue
		var chord := Basis(Vector3.UP, TAU * (post + 0.5) / 12.0)
		for y: float in [0.7, 1.12]: trim.box(chord * Vector3(0, SHAFT + y, 1.59), Vector3(0.84, 0.045, 0.045), STEEL, chord)
	# Watch room with a slit of black glass, then the roof and its aerials.
	trim.tube(Vector3(0, SHAFT + 0.62, 0), 0.92, 0.92, 0.8, Color("#59605f"), 8)
	trim.tube(Vector3(0, SHAFT + 1.22, 0), 0.86, 0.86, 0.42, Color("#07090a"), 8)
	trim.tube(Vector3(0, SHAFT + 1.52, 0), 1.06, 0.98, 0.18, STEEL.darkened(0.25), 8)
	for corner in 4:
		var turn := Basis(Vector3.UP, TAU * (corner + 0.5) / 4.0)
		# Cameras hang off the gallery and look down at the quays.
		trim.box(turn * Vector3(0, SHAFT + 0.08, 1.86), Vector3(0.06, 0.06, 0.4), DARK, turn)
		var aim := turn * Basis(Vector3.RIGHT, 0.55)
		trim.box(turn * Vector3(0, SHAFT - 0.12, 2.1), Vector3(0.24, 0.22, 0.46), BONE.darkened(0.3), aim)
		trim.tube(turn * Vector3(0, SHAFT - 0.12, 2.1) + aim * Vector3(0, 0, 0.26), 0.09, 0.09, 0.08, Color("#050607"), 8, aim * Basis(Vector3.RIGHT, PI * 0.5))
	# Two horns that read the weather every morning.
	for side: float in [-1.0, 1.0]:
		var horn := Basis(Vector3.UP, side * 0.9) * Basis(Vector3.RIGHT, PI * 0.5 + 0.2)
		trim.tube(Vector3(side * 0.95, SHAFT + 1.0, 1.0), 0.06, 0.3, 0.5, BONE.darkened(0.35), 10, horn)
	for y in 6:
		var level := SHAFT + 1.6 + y * 0.62
		for x: float in [-0.16, 0.16]: trim.box(Vector3(x, level + 0.31, 0), Vector3(0.05, 0.62, 0.05), STEEL)
		trim.box(Vector3(0, level + 0.31, 0), Vector3(0.44, 0.04, 0.04), STEEL.darkened(0.2), Basis(Vector3.BACK, 0.95 * (1.0 if y % 2 == 0 else -1.0)))
	for dish: Vector3 in [Vector3(0.42, SHAFT + 2.7, 0.1), Vector3(-0.4, SHAFT + 3.6, 0.1)]:
		trim.tube(dish, 0.34, 0.12, 0.12, BONE.darkened(0.2), 10, Basis(Vector3.BACK, signf(dish.x) * 1.2))
	var tower: MeshInstance3D = world._mesh(trim.mesh(), Vector3.ZERO, world._vertex_color_material("scenery-detail"))
	tower.name = "HarborLighthouse"
	kit.glow.box(at + Vector3(-0.1, 1.92, 1.42), Vector3(0.46, 0.1, 0.12), SODIUM)
	kit.glow.box(at + Vector3(0, SHAFT + 5.4, 0), Vector3(0.16, 0.2, 0.16), SODIUM)
	kit.lamp_light(at + Vector3(0, 1.9, 2.0), 6.5, SODIUM)
	cold.reflection(at + Vector3(-0.1, 0, 1.4), 1.9, SODIUM, 0.9, 0.5, false)
	for guy: Vector3 in [Vector3(-3.6, 0, 3.4), Vector3(1.4, 0, -4.4)]:
		cold.cable(at + Vector3(0, SHAFT + 4.6, 0), at + guy * 0.99 + Vector3(0, 0.1, 0), 0.25, 0.022)
	return _searchlight(world, at + Vector3(0, SHAFT + 1.95, 0.55))


static func _searchlight(world: Node3D, at: Vector3) -> Dictionary:
	var head := Node3D.new()
	head.name = "HarborLighthouseBeam"
	head.position = at
	world.add_child(head)
	# Local -Z points where the light goes.
	var body := Kit.Sculpt.new()
	var aim := Basis(Vector3.RIGHT, PI * 0.5)
	body.tube(Vector3(0, 0, 0.02), 0.30, 0.38, 0.62, Color("#3a4347"), 12, Basis(Vector3.RIGHT, -PI * 0.5))
	body.tube(Vector3(0, 0, -0.32), 0.42, 0.42, 0.08, DARK, 12, aim)
	body.box(Vector3(0, -0.42, 0.05), Vector3(0.9, 0.1, 0.3), STEEL)
	for side: float in [-1.0, 1.0]: body.box(Vector3(side * 0.43, -0.16, 0.05), Vector3(0.07, 0.56, 0.2), STEEL)
	var shell: MeshInstance3D = world._mesh(body.mesh(), Vector3.ZERO, world._vertex_color_material("scenery-detail"), false)
	shell.reparent(head, false)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.34
	disc.bottom_radius = 0.34
	disc.height = 0.03
	disc.radial_segments = 14
	var lens_paint := StandardMaterial3D.new()
	lens_paint.albedo_color = Color("#d8d2bd")
	lens_paint.emission_enabled = true
	lens_paint.emission = Color("#fff0cf")
	lens_paint.emission_energy_multiplier = 0.0
	world.material_cache["harbor:lens"] = lens_paint
	var lens: MeshInstance3D = world._mesh(disc, Vector3(0, 0, -0.38), lens_paint, false)
	lens.rotation.x = PI * 0.5
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.reparent(head, false)
	var beam_material := ShaderMaterial.new()
	beam_material.shader = LIGHT_BEAM
	beam_material.set_shader_parameter("beam_length", 1.0)
	beam_material.set_shader_parameter("beam_color", Color("#fff0d0"))
	world.material_cache["harbor:beam"] = beam_material
	var cone := CylinderMesh.new()
	cone.top_radius = 0.24
	cone.bottom_radius = 1.5
	cone.height = 1.0
	cone.radial_segments = 20
	cone.cap_top = false
	cone.cap_bottom = false
	# The holder is stretched to the pool's distance, so its cone always lands.
	var reach := Node3D.new()
	reach.name = "Reach"
	head.add_child(reach)
	var beam: MeshInstance3D = world._mesh(cone, Vector3(0, 0, -0.5), beam_material, false)
	beam.rotation.x = PI * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.reparent(reach, false)
	var spot := SpotLight3D.new()
	spot.light_color = Color("#fff0d0")
	spot.spot_range = 24.0
	spot.spot_angle = 9.0
	spot.spot_attenuation = 0.5
	spot.light_energy = 0.0
	spot.set_meta(&"level", true)
	head.add_child(spot)
	world.lamps.append(spot)
	return {"head": head, "reach": reach, "lens": lens, "beam_material": beam_material, "spot": spot, "at": at}


# --- Game booths ------------------------------------------------------------------

## Ticket booth of the port that shut, put back to work. Faces local +Z.
## `variation` picks a cut-open container, a drowned concrete kiosk or a hut of
## scrap panels, so a row never reads as one repeated box.
static func stall(world: Node3D, kit: Kit, cold: Cold, ground: Vector3, yaw: float, title: String, tint: Color, emblem_kind: String, variation: int) -> void:
	var frame := Transform3D(Basis(Vector3.UP, yaw), ground)
	var detail := kit.detail
	match variation % 3:
		0: _container_booth(kit, cold, frame, tint)
		1: _concrete_booth(kit, cold, frame, tint)
		2: _scrap_booth(kit, cold, frame, tint)
	detail.frame = frame
	# Sign on its own frame, with the game's machine welded above it.
	for side: float in [-1.0, 1.0]: detail.box(Vector3(side * 0.8, 2.42, -0.36), Vector3(0.07, 0.7, 0.07), STEEL)
	detail.frame = frame * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.5), Vector3(0.0, 3.0, -0.36))
	emblem(detail, emblem_kind)
	detail.frame = Transform3D.IDENTITY
	cold.sign_board(frame * Vector3(0, 2.68, -0.3), title, Vector2(2.0, 0.5), Color("#12181a"), Color("#ffd9a8"), yaw).set_meta(&"stand_sign", true)
	cold.neon_frame(frame * Vector3(0, 2.68, -0.23), Vector2(2.06, 0.56), SODIUM, yaw, 1.0 if variation % 4 != 2 else 0.6)
	# One caged bulb lights the counter; its streak lies on the wet ground.
	var lamp := frame * Vector3(-1.02, 2.04, 0.92)
	detail.box(frame * Vector3(-1.02, 2.18, 0.62), Vector3(0.05, 0.05, 0.7), STEEL, frame.basis)
	detail.tube(lamp + Vector3(0, 0.11, 0), 0.17, 0.08, 0.1, STEEL.darkened(0.3), 8)
	kit.glow.tube(lamp, 0.075, 0.06, 0.15, SODIUM, 6)
	var foot := Vector3(lamp.x, ground.y, lamp.z)
	cold.pool(foot, 1.5, SODIUM, 0.34)
	cold.reflection(foot, 1.9, SODIUM, 0.75, 0.55, false)
	kit.contact(ground + frame.basis * Vector3(0, -0.02, 0.1), 2.8, 1.9, frame.basis)
	kit.blocker(frame * Vector3(0, 0.95, -0.02), Vector3(1.9, 1.9, 1.24), yaw, "stall")


## A steel box with a serving hatch cut into its side.
static func _container_booth(kit: Kit, cold: Cold, frame: Transform3D, tint: Color) -> void:
	var yaw := frame.basis.get_euler().y
	cold.slab("corrugated", frame * Vector3(0, 1.12, -0.14), Vector3(2.36, 2.12, 1.1), tint, yaw)
	var detail := kit.detail
	detail.frame = frame
	for x: float in [-1.16, 1.16]:
		for z: float in [-0.66, 0.4]: detail.box(Vector3(x, 1.1, z), Vector3(0.12, 2.2, 0.12), tint.darkened(0.42))
	for y: float in [0.07, 2.17]: detail.box(Vector3(0, y, 0.41), Vector3(2.36, 0.12, 0.12), tint.darkened(0.42))
	_hatch(kit, frame, 1.7, 1.3, 0.44)
	# Shutter jammed halfway.
	for slat in 4: detail.box(Vector3(0, 1.86 - slat * 0.085, 0.47 + slat * 0.006), Vector3(1.72, 0.075, 0.05), BONE.darkened(0.42 + 0.06 * (slat % 2)), Basis(Vector3.BACK, 0.035))
	detail.box(Vector3(0, 0.84, 0.6), Vector3(1.9, 0.07, 0.42), STEEL.lightened(0.08))
	for x: float in [-0.7, 0.7]: detail.box(Vector3(x, 0.66, 0.55), Vector3(0.05, 0.4, 0.05), STEEL, Basis(Vector3.RIGHT, 0.6))
	detail.frame = Transform3D.IDENTITY
	cold.vent(frame * Vector3(1.18, 1.5, -0.2), yaw + PI * 0.5, 0.7, BONE.darkened(0.3))
	# Behind the sign board, so the fan never covers the last letter.
	cold.vent(frame * Vector3(0.62, 2.42, -0.66), yaw, 0.6, BONE.darkened(0.4))


## A concrete kiosk that has stood in water: tiles gone, bars over the window.
static func _concrete_booth(kit: Kit, cold: Cold, frame: Transform3D, tint: Color) -> void:
	var yaw := frame.basis.get_euler().y
	cold.slab("tile", frame * Vector3(0, 0.44, -0.1), Vector3(2.2, 0.88, 1.12), BONE.darkened(0.2), yaw)
	cold.slab("concrete", frame * Vector3(0, 1.42, -0.52), Vector3(2.2, 1.1, 0.28), BONE.darkened(0.28), yaw)
	for side: float in [-1.0, 1.0]: cold.slab("concrete", frame * Vector3(side * 1.0, 1.42, -0.05), Vector3(0.2, 1.1, 1.0), BONE.darkened(0.2), yaw)
	kit.surface(cold.material("concrete")).add(frame * Vector3(0.04, 2.08, 0.02), Vector3(2.62, 0.2, 1.62), frame.basis * Basis.from_euler(Vector3(0.05, 0, -0.045)), BONE.darkened(0.12))
	var detail := kit.detail
	detail.frame = frame
	_hatch(kit, frame, 1.8, 1.42, 0.34)
	for bar in 9: detail.box(Vector3(-0.8 + bar * 0.2, 1.42, 0.42), Vector3(0.035, 1.08, 0.035), STEEL.darkened(0.1), Basis(Vector3.BACK, 0.12 if bar == 6 else 0.0))
	detail.box(Vector3(0, 0.92, 0.52), Vector3(2.0, 0.08, 0.46), BONE.darkened(0.35))
	# Two broken roof bars and the paint band that named the ferry line.
	detail.box(Vector3(0, 0.58, 0.47), Vector3(2.2, 0.16, 0.015), tint.darkened(0.1))
	for bar: float in [0.5, 0.72]: detail.tube(Vector3(bar + 0.6, 2.16, 0.86), 0.018, 0.018, 0.46, RUST, 4, Basis(Vector3.RIGHT, 1.2 + bar * 0.4))
	detail.frame = Transform3D.IDENTITY
	cold.drip(frame * Vector3(0.9, 1.98, 0.86), 1.95)


## Panels, planks and tarpaulin wired to a pallet frame.
static func _scrap_booth(kit: Kit, cold: Cold, frame: Transform3D, tint: Color) -> void:
	var yaw := frame.basis.get_euler().y
	cold.slab("planks", frame * Vector3(-0.1, 0.44, 0.1), Vector3(2.0, 0.88, 0.8), WOOD.lightened(0.25), yaw)
	cold.slab("panel", frame * Vector3(-0.52, 1.05, -0.52), Vector3(1.16, 2.1, 0.12), tint, yaw)
	cold.slab("corrugated", frame * Vector3(0.6, 1.0, -0.56), Vector3(1.16, 2.0, 0.1), SLATE, yaw)
	kit.surface(cold.material("corrugated")).add(frame * Vector3(0, 2.1, 0.08), Vector3(2.5, 0.07, 1.8), frame.basis * Basis.from_euler(Vector3(0.24, 0, 0.03)), RUST.lightened(0.05))
	var detail := kit.detail
	detail.frame = frame
	detail.box(Vector3(0, 1.3, -0.44), Vector3(1.9, 1.0, 0.03), Color("#0a0d0e"))
	for side: float in [-1.0, 1.0]:
		detail.tube(Vector3(side * 1.02, 0.95, 0.72), 0.045, 0.045, 1.9, STEEL, 6)
		detail.tube(Vector3(side * 1.02, 1.1, -0.6), 0.045, 0.045, 2.2, STEEL, 6)
	detail.box(Vector3(-0.1, 0.92, 0.18), Vector3(2.16, 0.07, 0.96), WOOD.lightened(0.12))
	kit.glow.frame = frame
	kit.glow.box(Vector3(0, 1.82, -0.38), Vector3(1.1, 0.05, 0.05), SODIUM)
	kit.glow.frame = Transform3D.IDENTITY
	# Stock: jars, a cash tin and filters nobody can afford.
	for item in 5: detail.tube(Vector3(-0.8 + item * 0.3, 1.05, 0.0 + 0.08 * (item % 2)), 0.07, 0.07, 0.2, [BONE, GREEN, RUST, SLATE, OCHRE][item], 8)
	detail.box(Vector3(0.6, 1.03, 0.34), Vector3(0.36, 0.16, 0.26), STEEL)
	detail.frame = Transform3D.IDENTITY
	tarp(kit, frame * Vector3(-1.2, 1.94, 0.95), Vector2(1.3, 0.62), yaw, tint.darkened(0.25))
	cold.barrel(frame * Vector3(1.45, 0, 0.35), RUST, false, 0.6)


## Black opening with one strip light inside: somebody is in there.
static func _hatch(kit: Kit, frame: Transform3D, wide: float, y: float, z: float) -> void:
	kit.detail.box(Vector3(0, y, z), Vector3(wide, 0.98, 0.06), Color("#080b0c"))
	kit.detail.box(Vector3(wide * 0.18, y - 0.18, z + 0.02), Vector3(0.5, 0.52, 0.05), Color("#14191a"))
	kit.glow.frame = frame
	kit.glow.box(Vector3(-wide * 0.14, y + 0.36, z + 0.04), Vector3(wide * 0.55, 0.05, 0.02), SODIUM)
	kit.glow.frame = Transform3D.IDENTITY


## What the machine inside is made of, welded over the sign: at most 0.6 m wide,
## base at the frame origin.
static func emblem(sculpt: Kit.Sculpt, kind: String) -> void:
	var pale := BONE.lightened(0.05)
	match kind:
		"boat":
			sculpt.box(Vector3(0, 0.09, 0), Vector3(0.56, 0.14, 0.2), RUST)
			sculpt.box(Vector3(0, 0.18, 0), Vector3(0.62, 0.04, 0.24), pale)
			for side: float in [-1.0, 1.0]: sculpt.box(Vector3(side * 0.14, 0.24, 0.06), Vector3(0.62, 0.035, 0.035), SODIUM.darkened(0.2), Basis(Vector3.BACK, side * 0.5))
		"flags":
			for side: float in [-1.0, 1.0]:
				sculpt.box(Vector3(side * 0.16, 0.26, 0), Vector3(0.03, 0.52, 0.03), STEEL)
				sculpt.sheet(Vector3(side * 0.16, 0.5, 0), Vector3(side * 0.16, 0.34, 0), Vector3(side * 0.16 + 0.2, 0.42, 0), SODIUM.darkened(0.15) if side < 0.0 else pale)
			sculpt.tube(Vector3(0, 0.04, 0), 0.3, 0.24, 0.08, Color("#3a342b"), 8)
		"rope":
			for side: float in [-1.0, 1.0]: sculpt.tube(Vector3(side * 0.2, 0.24, 0), 0.24, 0.24, 0.05, STEEL, 12, Basis(Vector3.BACK, PI * 0.5))
			for turn in 5: sculpt.tube(Vector3(-0.14 + turn * 0.07, 0.24, 0), 0.17, 0.17, 0.06, OCHRE.lightened(0.12 * (turn % 2)), 10, Basis(Vector3.BACK, PI * 0.5))
			sculpt.box(Vector3(0, 0.03, 0), Vector3(0.6, 0.06, 0.3), STEEL.darkened(0.2))
		"crab":
			sculpt.box(Vector3(0, 0.16, 0), Vector3(0.36, 0.15, 0.2), RUST.lightened(0.1))
			for side: float in [-1.0, 1.0]:
				for leg in 3: sculpt.box(Vector3(side * 0.24, 0.08, -0.08 + leg * 0.08), Vector3(0.2, 0.035, 0.035), RUST, Basis(Vector3.BACK, side * -0.5))
				sculpt.box(Vector3(side * 0.28, 0.32, 0), Vector3(0.14, 0.15, 0.1), SODIUM.darkened(0.25))
				sculpt.box(Vector3(side * 0.08, 0.27, 0.02), Vector3(0.05, 0.1, 0.05), DARK)
		"crates":
			sculpt.box(Vector3(-0.15, 0.13, 0), Vector3(0.27, 0.26, 0.24), GREEN)
			sculpt.box(Vector3(0.15, 0.13, 0), Vector3(0.27, 0.26, 0.24), RUST)
			sculpt.box(Vector3(0.03, 0.4, 0), Vector3(0.27, 0.26, 0.22), SODIUM.darkened(0.3), Basis(Vector3.BACK, 0.12))
		"buoy":
			sculpt.tube(Vector3(0, 0.1, 0), 0.2, 0.17, 0.2, RUST, 8)
			for leg in 3: sculpt.tube(Basis(Vector3.UP, leg * TAU / 3.0) * Vector3(0.07, 0.36, 0), 0.018, 0.018, 0.36, STEEL, 4, Basis(Vector3.UP, leg * TAU / 3.0) * Basis(Vector3.BACK, 0.22))
			sculpt.tube(Vector3(0, 0.58, 0), 0.07, 0.06, 0.1, SODIUM, 6)
		"sail":
			sculpt.box(Vector3(0, 0.3, 0), Vector3(0.04, 0.6, 0.04), STEEL)
			sculpt.sheet(Vector3(0.03, 0.08, 0), Vector3(0.03, 0.58, 0), Vector3(0.36, 0.08, 0), pale)
			sculpt.sheet(Vector3(-0.03, 0.14, 0), Vector3(-0.03, 0.5, 0), Vector3(-0.24, 0.14, 0), SODIUM.darkened(0.25))
		"shell":
			for rib in 5:
				var lean := Basis(Vector3.BACK, 0.42 * float(rib - 2))
				sculpt.box(lean * Vector3(0, 0.2, 0) + Vector3(0, 0.04, 0), Vector3(0.09, 0.34, 0.05), pale if rib % 2 == 0 else BONE.darkened(0.3), lean)
			sculpt.box(Vector3(0, 0.05, 0), Vector3(0.2, 0.08, 0.08), SODIUM.darkened(0.25))
		"anchor":
			sculpt.box(Vector3(0, 0.3, 0), Vector3(0.07, 0.52, 0.06), STEEL.lightened(0.2))
			sculpt.box(Vector3(0, 0.48, 0), Vector3(0.32, 0.06, 0.06), STEEL.lightened(0.2))
			for side: float in [-1.0, 1.0]:
				sculpt.box(Vector3(side * 0.12, 0.1, 0), Vector3(0.28, 0.07, 0.06), STEEL.lightened(0.2), Basis(Vector3.BACK, side * 0.6))
			sculpt.tube(Vector3(0, 0.62, 0), 0.08, 0.08, 0.05, SODIUM.darkened(0.15), 8, Basis(Vector3.RIGHT, PI * 0.5))
		"gull":
			sculpt.box(Vector3(0, 0.1, 0), Vector3(0.04, 0.2, 0.04), STEEL)
			sculpt.box(Vector3(0, 0.27, 0), Vector3(0.3, 0.13, 0.13), pale)
			sculpt.box(Vector3(0.19, 0.3, 0), Vector3(0.1, 0.05, 0.05), SODIUM.darkened(0.1))
			for side: float in [-1.0, 1.0]:
				sculpt.box(Vector3(-0.04, 0.4, side * 0.02), Vector3(0.36, 0.03, 0.14), BONE.darkened(0.15), Basis(Vector3.BACK, 0.5 * side + 0.2))
		"bell":
			for side: float in [-1.0, 1.0]:
				sculpt.box(Vector3(side * 0.22, 0.26, 0), Vector3(0.05, 0.52, 0.05), STEEL)
			sculpt.box(Vector3(0, 0.52, 0), Vector3(0.52, 0.06, 0.07), STEEL)
			sculpt.tube(Vector3(0, 0.34, 0), 0.17, 0.08, 0.26, OCHRE.lightened(0.15), 8)
			sculpt.tube(Vector3(0, 0.2, 0), 0.2, 0.18, 0.04, SODIUM.darkened(0.25), 8)


# --- Landmarks on the quays -------------------------------------------------------

## Pump-house gauge: the hand shows the water, the siren turns when it changes.
static func tide_clock(world: Node3D, kit: Kit, cold: Cold, at: Vector3) -> Dictionary:
	cold.slab("concrete", at + Vector3(0, 0.25, 0), Vector3(1.5, 0.5, 0.9), BONE.darkened(0.25))
	cold.slab("panel", at + Vector3(0, 1.15, -0.05), Vector3(0.9, 1.4, 0.55), GREEN.lightened(0.08))
	kit.blocker(at + Vector3(0, 1.0, 0), Vector3(1.4, 2.0, 0.8), 0.0, "bell")
	kit.contact(at, 2.2, 1.7)
	var detail := kit.detail
	detail.frame = Transform3D(Basis.IDENTITY, at)
	var face_on := Basis(Vector3.RIGHT, PI * 0.5)
	detail.tube(Vector3(0, 2.34, 0), 0.68, 0.68, 0.24, STEEL.darkened(0.25), 16, face_on)
	detail.tube(Vector3(0, 2.34, 0.1), 0.57, 0.57, 0.08, Color("#b9b4a2"), 16, face_on)
	for mark in 9:
		var spoke := Basis(Vector3.BACK, lerpf(1.3, -1.3, mark / 8.0))
		detail.box(Vector3(0, 2.34, 0.15) + spoke * Vector3(0, 0.46, 0), Vector3(0.035, 0.13 if mark % 2 == 0 else 0.08, 0.02), DARK if mark < 6 else RUST, spoke)
	detail.tube(Vector3(0, 2.34, 0.17), 0.07, 0.07, 0.05, DARK, 8, face_on)
	for x: float in [-0.62, 0.62]:
		detail.tube(Vector3(x, 1.3, 0), 0.09, 0.09, 2.2, RUST, 8)
		for y: float in [0.7, 1.7]: detail.tube(Vector3(x, y, 0), 0.13, 0.13, 0.08, RUST.darkened(0.3), 8)
	detail.tube(Vector3(-0.62, 1.2, 0.2), 0.2, 0.2, 0.05, SODIUM.darkened(0.3), 10, face_on)
	detail.box(Vector3(0.62, 2.62, 0), Vector3(0.9, 0.07, 0.07), STEEL)
	detail.frame = Transform3D.IDENTITY
	kit.glow.box(at + Vector3(0, 3.1, 0.06), Vector3(0.5, 0.08, 0.14), SODIUM)
	detail.box(at + Vector3(0, 3.18, 0), Vector3(0.62, 0.06, 0.3), DARK)
	var hand_sculpt := Kit.Sculpt.new()
	hand_sculpt.box(Vector3(0, 0.2, 0), Vector3(0.06, 0.48, 0.03), DARK)
	hand_sculpt.box(Vector3(0, 0.44, 0), Vector3(0.13, 0.1, 0.03), SODIUM)
	var hand: MeshInstance3D = world._mesh(hand_sculpt.mesh(), at + Vector3(0, 2.34, 0.2), world._vertex_color_material("scenery-detail"))
	hand.name = "HarborTideHand"
	var bell_sculpt := Kit.Sculpt.new()
	bell_sculpt.box(Vector3(0, -0.08, 0), Vector3(0.04, 0.16, 0.04), STEEL)
	bell_sculpt.tube(Vector3(0, -0.3, 0), 0.2, 0.09, 0.3, OCHRE.lightened(0.1), 10)
	bell_sculpt.tube(Vector3(0, -0.46, 0), 0.23, 0.21, 0.04, OCHRE.darkened(0.2), 10)
	bell_sculpt.box(Vector3(0, -0.52, 0), Vector3(0.06, 0.1, 0.06), DARK)
	var bell: MeshInstance3D = world._mesh(bell_sculpt.mesh(), at + Vector3(0.98, 2.6, 0), world._vertex_color_material("scenery-detail"))
	bell.name = "HarborTideBell"
	return {"hand": hand, "bell": bell}


## The 逆潮港 sluice across the west quay, where water runs the wrong way: a gate
## leaf stuck overhead with the weed line at its top, an anchor hanging upside
## down, and wet streaks climbing the guides. `wide` is the clear span.
static func rift_gate(world: Node3D, kit: Kit, cold: Cold, at: Vector3, wide: float) -> Label3D:
	var detail := kit.detail
	for side: float in [-1.0, 1.0]:
		var x := side * wide * 0.5
		cold.slab("concrete", at + Vector3(x, 0.3, 0), Vector3(1.0, 0.6, 1.0), BONE.darkened(0.3))
		cold.slab("concrete", at + Vector3(x, 2.2, 0), Vector3(0.62, 3.8, 0.66), BONE.darkened(0.16))
		kit.blocker(at + Vector3(x, 1.0, 0), Vector3(0.8, 2.0, 0.8), 0.0, "metal")
		kit.contact(at + Vector3(x, 0, 0), 1.7, 1.5)
		detail.frame = Transform3D(Basis.IDENTITY, at)
		detail.box(Vector3(x - side * 0.34, 2.2, 0), Vector3(0.1, 3.7, 0.24), STEEL.darkened(0.2))
		# The high-water band sits at the top, weed and all.
		detail.box(Vector3(x, 3.72, 0), Vector3(0.68, 0.62, 0.72), Color("#1d2b23"))
		for strand in 4: detail.box(Vector3(x - 0.24 + strand * 0.16, 4.2, 0.36), Vector3(0.06, 0.46 + 0.14 * (strand % 3), 0.03), Color("#2c3d2b"), Basis(Vector3.BACK, 0.2 * sin(strand * 1.7)))
		for band: float in [1.0, 1.24]: detail.box(Vector3(x, band, 0.335), Vector3(0.62, 0.12, 0.02), Cold.HAZARD.darkened(0.25) if band > 1.1 else DARK)
		kit.glow.box(at + Vector3(x, 3.3, 0.38), Vector3(0.14, 0.2, 0.1), SODIUM)
		detail.box(Vector3(x, 3.44, 0.38), Vector3(0.2, 0.05, 0.16), DARK)
		cold.reflection(at + Vector3(x, 0, 0.4), 3.1, SODIUM, 0.8, 0.45, false)
	detail.frame = Transform3D.IDENTITY
	# The leaf, lifted for good, with its ribs and lifting gear.
	kit.surface(cold.material("plates")).add(at + Vector3(0, 4.0, 0), Vector3(wide - 0.5, 1.0, 0.2), Basis(Vector3.BACK, 0.03), RUST.lightened(0.04))
	detail.frame = Transform3D(Basis.IDENTITY, at)
	for y: float in [3.62, 4.0, 4.38]: detail.box(Vector3(0, y, 0.14), Vector3(wide - 0.5, 0.09, 0.1), RUST.darkened(0.3), Basis(Vector3.BACK, 0.03))
	detail.box(Vector3(0, 4.86, 0), Vector3(wide + 1.1, 0.3, 0.5), STEEL.darkened(0.12))
	for x: float in [-1.2, 1.2]:
		detail.tube(Vector3(x, 5.12, 0), 0.24, 0.24, 0.4, STEEL, 10, Basis(Vector3.BACK, PI * 0.5))
		detail.tube(Vector3(x, 4.68, 0), 0.03, 0.03, 0.4, DARK, 4)
	# Anchor, point upward.
	detail.box(Vector3(1.45, 3.1, 0.26), Vector3(0.09, 0.62, 0.07), OCHRE)
	detail.box(Vector3(1.45, 3.0, 0.26), Vector3(0.4, 0.07, 0.07), OCHRE)
	for side: float in [-1.0, 1.0]: detail.box(Vector3(1.45 + side * 0.17, 3.38, 0.26), Vector3(0.32, 0.08, 0.07), OCHRE.darkened(0.15), Basis(Vector3.BACK, side * -0.55))
	detail.frame = Transform3D.IDENTITY
	for x: float in [-1.7, -0.9, 0.7]: cold.drip(at + Vector3(x, 3.5, 0.1), 3.4)
	cold.haze(at + Vector3(0, 1.7, -0.3), Vector2(wide - 0.4, 3.2), Color("#5a6d6c"), 0.22, Vector2(0.0, 0.10))
	return cold.sign_board(at + Vector3(-0.35, 3.05, 0.24), "逆潮港", Vector2(1.7, 0.5), Color("#12181a"), Color("#ffd9a8"))


# --- Street furniture -------------------------------------------------------------

## Sodium street lamp: leaning mast, one arm, one head, one real light.
static func sodium_mast(kit: Kit, cold: Cold, ground: Vector3, arm := 1.0) -> void:
	const TALL := 3.7
	var lean := Basis(Vector3.BACK, -0.03 * signf(arm))
	var top := ground + lean * Vector3(0, TALL, 0)
	var detail := kit.detail
	cold.slab("concrete", ground + Vector3(0, 0.14, 0), Vector3(0.5, 0.28, 0.5), BONE.darkened(0.3))
	detail.tube(ground + lean * Vector3(0, TALL * 0.5, 0), 0.075, 0.05, TALL, STEEL, 8, lean)
	detail.box(ground + lean * Vector3(0, 1.1, 0.07), Vector3(0.2, 0.34, 0.12), STEEL.darkened(0.25), lean)
	var head := top + Vector3(arm * 0.95, 0.08, 0)
	detail.box((top + head) * 0.5, Vector3(absf(arm) * 1.0, 0.06, 0.06), STEEL, Basis(Vector3.BACK, 0.09 * signf(arm)))
	detail.box(head + Vector3(0, 0.05, 0), Vector3(0.62, 0.12, 0.28), DARK)
	kit.glow.box(head - Vector3(0, 0.03, 0), Vector3(0.5, 0.06, 0.2), SODIUM)
	var foot := Vector3(head.x, ground.y, head.z)
	kit.lamp_light(head - Vector3(0, 0.45, -0.2), 7.5, SODIUM)
	cold.light_cone(head - Vector3(0, 0.05, 0), foot, 1.7, SODIUM, 0.085)
	cold.pool(foot, 2.3, SODIUM, 0.30)
	cold.reflection(foot, TALL, SODIUM, 1.1, 0.62, false)
	kit.contact(ground, 0.9, 0.8)


## Bent steel arrow sign.
static func signpost(_world: Node3D, kit: Kit, at: Vector3, text: String, width: float) -> void:
	var cold := Cold.new(kit)
	kit.detail.tube(at + Vector3(0, 0.95, 0), 0.05, 0.05, 1.9, STEEL, 6, Basis(Vector3.BACK, 0.05))
	kit.detail.tube(at + Vector3(0, 0.06, 0), 0.2, 0.14, 0.12, BONE.darkened(0.35), 8)
	var board := cold.sign_board(at + Vector3(0, 1.72, 0.07), text, Vector2(width, 0.42), Color("#27302f"), BONE.lightened(0.15))
	board.modulate.a = 0.92
	kit.contact(at, 0.8, 0.7)


## Lettering stencilled on level ground or on a wall, chipped by its own alpha.
static func stencil(world: Node3D, text: String, at: Vector3, size: float, basis := Basis(Vector3.RIGHT, -PI * 0.5), ink := Color("#8f8a7c")) -> void:
	var label: Label3D = world._label(text, at, 48, ink)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.basis = basis
	label.pixel_size = size / 48.0
	label.outline_size = 0
	label.modulate.a = 0.55
	label.shaded = true
	label.visibility_range_end = 0.0


## Tarpaulin pinned along its top edge; `corner` is the top left.
static func tarp(kit: Kit, corner: Vector3, size: Vector2, yaw := 0.0, paint := SLATE) -> void:
	kit.batch("tarp:%s" % size, Kit.cloth_mesh(size, 6, 4, true), kit.cloth_material("tarp", 0.06)).add(corner, Vector3.ONE, Basis(Vector3.UP, yaw), paint)


## Freight chained to the ground: pallets under a tight cover, drums, a warning.
static func cargo(kit: Kit, at: Vector3, variation: int) -> void:
	var cold := Cold.new(kit)
	var yaw := 0.37 * float(variation)
	var turn := Basis(Vector3.UP, yaw)
	cold.crate(at + turn * Vector3(-0.35, 0, 0), 0.78, WOOD.lightened(0.3), yaw)
	cold.crate(at + turn * Vector3(0.48, 0, 0.06), 0.7, WOOD.lightened(0.18), yaw + 0.2)
	if variation % 2 == 0: cold.crate(at + turn * Vector3(-0.1, 0.78, 0.0), 0.62, OCHRE, yaw - 0.15)
	else: kit.surface(cold.material("panel")).add(at + turn * Vector3(0, 0.98, 0), Vector3(1.5, 0.4, 0.9), turn, GREEN)
	cold.barrel(at + turn * Vector3(0.15, 0, 0.78), [RUST, SLATE, OCHRE][variation % 3])
	cold.barrel(at + turn * Vector3(-0.62, 0, 0.8), RUST.darkened(0.15), variation % 3 == 1, yaw + 1.0)
	for side: float in [-1.0, 1.0]: cold.chain(at + turn * Vector3(side * 0.9, 0.05, -0.5), at + turn * Vector3(side * 0.12, 1.24, 0.42), 0.05)


## Steel bench with half its slats, facing local +Z.
static func bench(kit: Kit, at: Vector3, yaw: float) -> void:
	var detail := kit.detail
	detail.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	for slat in 3: detail.box(Vector3(0.1 * (slat % 2), 0.44, -0.14 + slat * 0.15), Vector3(1.4 - 0.3 * (slat % 2), 0.05, 0.11), WOOD.lightened(0.2))
	detail.box(Vector3(0, 0.76, -0.24), Vector3(1.4, 0.13, 0.05), WOOD.lightened(0.14), Basis(Vector3.RIGHT, -0.15))
	for side: float in [-1.0, 1.0]:
		detail.box(Vector3(side * 0.6, 0.22, 0), Vector3(0.07, 0.44, 0.4), STEEL)
		detail.box(Vector3(side * 0.6, 0.66, -0.22), Vector3(0.07, 0.5, 0.06), STEEL)
	detail.frame = Transform3D.IDENTITY


## Coil of mooring rope with its bollard.
static func bollard(kit: Kit, at: Vector3, roped: bool) -> void:
	kit.detail.tube(at + Vector3(0, 0.2, 0), 0.17, 0.12, 0.4, STEEL.darkened(0.2), 10)
	kit.detail.tube(at + Vector3(0, 0.43, 0), 0.2, 0.2, 0.08, STEEL, 10)
	if not roped: return
	for turn in 3: kit.detail.tube(at + Vector3(0, 0.12 + turn * 0.07, 0), 0.2, 0.2, 0.06, OCHRE.darkened(0.12 * (turn % 2)), 10)


## Tyre, flat on the ground or hung against a wall (`basis`).
static func tyre(kit: Kit, at: Vector3, basis := Basis.IDENTITY) -> void:
	kit.detail.tube(at, 0.34, 0.34, 0.2, Color("#15181a"), 12, basis)
	kit.detail.tube(at, 0.17, 0.17, 0.22, Color("#07090a"), 10, basis)


## Someone's bed: cardboard, a blanket, a shoe, a lamp run off the port's cable.
static func bedroll(kit: Kit, cold: Cold, at: Vector3, yaw: float) -> void:
	var detail := kit.detail
	detail.frame = Transform3D(Basis(Vector3.UP, yaw), at)
	detail.box(Vector3(0, 0.035, 0), Vector3(1.9, 0.05, 0.85), Color("#6c5a43"))
	detail.box(Vector3(0.15, 0.13, 0), Vector3(1.35, 0.17, 0.62), GREEN.lightened(0.05), Basis(Vector3.BACK, 0.03))
	detail.box(Vector3(0.4, 0.2, 0.02), Vector3(0.7, 0.14, 0.56), GREEN.darkened(0.1), Basis(Vector3.UP, 0.1))
	detail.box(Vector3(-0.72, 0.13, 0), Vector3(0.3, 0.14, 0.44), BONE.darkened(0.2))
	for shoe: float in [-0.12, 0.1]: detail.box(Vector3(1.05, 0.06, 0.3 + shoe), Vector3(0.28, 0.1, 0.1), DARK, Basis(Vector3.UP, shoe * 2.0))
	detail.frame = Transform3D.IDENTITY
	kit.glow.box(at + Vector3(-0.9, 0.16, 0.35), Vector3(0.1, 0.16, 0.1), SODIUM)
	cold.pool(at + Vector3(-0.8, 0, 0.35), 0.9, SODIUM, 0.4)


# --- Afloat -----------------------------------------------------------------------

## Open boat shell along local +Z, waterline at the origin, built into `sculpt`.
static func hull(sculpt: Kit.Sculpt, length: float, beam: float, depth: float, paint: Color, trim: Color, inside: Color) -> void:
	const STATIONS := 8
	var rings: Array[PackedVector3Array] = []
	for station in range(STATIONS + 1):
		var along := float(station) / float(STATIONS)
		var taper := 1.0 - pow(maxf(0.0, (along - 0.4) / 0.6), 2.2)
		var half := maxf(0.03, beam * 0.5 * lerpf(0.82, 1.0, smoothstep(0.0, 0.35, along)) * taper)
		var top := depth * (1.0 + 0.3 * along * along) - 0.14
		var rim := minf(0.08, half * 0.5)
		var floor_y := depth * 0.3 - 0.14
		var z := (along - 0.5) * length
		rings.append(PackedVector3Array([
			Vector3(-half * 0.55, -0.14, z), Vector3(-half, top - 0.1, z), Vector3(-half, top, z), Vector3(-half + rim, top, z),
			Vector3((-half + rim) * 0.8, floor_y, z), Vector3((half - rim) * 0.8, floor_y, z),
			Vector3(half - rim, top, z), Vector3(half, top, z), Vector3(half, top - 0.1, z), Vector3(half * 0.55, -0.14, z),
		]))
	var strip_colors: Array[Color] = [paint, trim, STEEL, inside.darkened(0.12), inside, inside.darkened(0.12), STEEL, trim, paint]
	for station in range(STATIONS):
		for strip in range(9):
			sculpt.quad(rings[station][strip + 1], rings[station + 1][strip + 1], rings[station + 1][strip], rings[station][strip], strip_colors[strip])
	var stern := rings[0]
	sculpt.quad(stern[9], stern[7], stern[2], stern[0], paint.darkened(0.1))
	sculpt.quad(stern[3] + Vector3(0, 0, 0.06), stern[6] + Vector3(0, 0, 0.06), stern[5] + Vector3(0, 0, 0.06), stern[4] + Vector3(0, 0, 0.06), inside.darkened(0.2))
	sculpt.box(Vector3(0, stern[2].y - 0.02, stern[0].z + 0.03), Vector3(stern[7].x * 2.0, 0.06, 0.08), STEEL)


## Aluminium skiff with bilge water in it.
static func skiff_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	hull(sculpt, 2.5, 1.05, 0.42, Color("#7b8283"), Color("#575f61"), Color("#4a5152"))
	sculpt.box(Vector3(0, 0.02, -0.1), Vector3(0.72, 0.02, 1.7), Color("#12191a"))
	for thwart: float in [-0.55, 0.3]: sculpt.box(Vector3(0, 0.2, thwart), Vector3(0.84, 0.05, 0.2), Color("#6a7072"))
	sculpt.box(Vector3(0.2, 0.26, 0.1), Vector3(0.05, 0.04, 1.6), WOOD, Basis(Vector3.UP, 0.12))
	return sculpt.mesh()


## The free ferry: a flat work barge with a wheelhouse and a passenger cage.
static func ferry_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.box(Vector3(0, 0.14, 0), Vector3(1.8, 0.56, 4.4), SLATE.darkened(0.1))
	for end: float in [-1.0, 1.0]: sculpt.box(Vector3(0, 0.2, end * 2.2), Vector3(1.7, 0.44, 0.5), SLATE.darkened(0.25), Basis(Vector3.RIGHT, end * -0.5))
	sculpt.box(Vector3(0, 0.44, 0), Vector3(1.9, 0.06, 4.5), STEEL.darkened(0.1))
	for stripe in 5: sculpt.box(Vector3(0.93, 0.32, -1.8 + stripe * 0.9), Vector3(0.03, 0.18, 0.45), SODIUM.darkened(0.35))
	# Wheelhouse, forward.
	sculpt.box(Vector3(0, 1.05, 1.15), Vector3(1.2, 1.2, 1.1), GREEN.lightened(0.1))
	sculpt.box(Vector3(0, 1.28, 1.71), Vector3(0.96, 0.4, 0.03), Color("#0b1012"))
	for side: float in [-1.0, 1.0]: sculpt.box(Vector3(side * 0.61, 1.28, 1.15), Vector3(0.03, 0.4, 0.8), Color("#0b1012"))
	sculpt.box(Vector3(0, 1.7, 1.15), Vector3(1.4, 0.1, 1.3), STEEL.darkened(0.2))
	sculpt.tube(Vector3(0.42, 1.95, 0.8), 0.07, 0.07, 0.6, RUST, 6)
	sculpt.box(Vector3(-0.2, 1.84, 1.6), Vector3(0.36, 0.16, 0.14), SODIUM)
	# Cage over the bench: passengers are counted twice.
	for corner_x: float in [-0.8, 0.8]:
		for post in 5: sculpt.box(Vector3(corner_x, 1.0, -2.0 + post * 0.6), Vector3(0.05, 1.1, 0.05), STEEL)
		for y: float in [0.85, 1.52]: sculpt.box(Vector3(corner_x, y, -0.8), Vector3(0.05, 0.05, 2.5), STEEL)
	for bar in 6: sculpt.box(Vector3(0, 1.54, -2.0 + bar * 0.48), Vector3(1.6, 0.04, 0.05), STEEL)
	sculpt.box(Vector3(0, 0.66, -1.0), Vector3(0.44, 0.07, 1.9), WOOD.lightened(0.15))
	for tyre_at: float in [-1.4, 0.0, 1.4]:
		sculpt.tube(Vector3(-0.98, 0.18, tyre_at), 0.26, 0.26, 0.14, Color("#101315"), 10, Basis(Vector3.BACK, PI * 0.5))
	return sculpt.mesh()


## The company's patrol boat, bow toward +Z: tall flared hull, slit-windowed cabin,
## a searchlight, two loudspeakers and a rack of hooks for whatever floats past.
static func patrol_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var plate := Color("#59666c")
	var glass := Color("#0b1012")
	# Hull in five sections, narrowing and rising toward the bow.
	for part: Array in [[-2.9, 1.3, 2.30, 0.95], [-1.6, 1.4, 2.50, 0.98], [-0.2, 1.5, 2.50, 1.04], [1.2, 1.4, 2.10, 1.16], [2.4, 1.1, 1.35, 1.32], [3.15, 0.5, 0.55, 1.46]]:
		var tall: float = part[3]
		sculpt.box(Vector3(0, tall * 0.5 - 0.35, part[0]), Vector3(part[2], tall, part[1] + 0.04), plate)
		sculpt.box(Vector3(0, -0.12, part[0]), Vector3(part[2] + 0.05, 0.34, part[1] + 0.06), RUST.darkened(0.2))
		sculpt.box(Vector3(0, tall - 0.33, part[0]), Vector3(part[2] + 0.10, 0.09, part[1] + 0.06), BONE.darkened(0.25))
		sculpt.box(Vector3(0, tall - 0.27, part[0]), Vector3(part[2] - 0.16, 0.05, part[1]), STEEL.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		# Rust runs from the scuppers; one stripe says who owns the water.
		for run in 5: sculpt.box(Vector3(side * 1.27, 0.24 - 0.05 * (run % 2), -2.8 + run * 0.72), Vector3(0.02, 0.42 + 0.1 * (run % 3), 0.07), RUST)
		sculpt.box(Vector3(side * 1.275, 0.42, -0.9), Vector3(0.025, 0.14, 2.6), SODIUM.darkened(0.3))
		for tyre_at: float in [-2.6, -1.1, 0.3]: sculpt.tube(Vector3(side * 1.34, 0.12, tyre_at), 0.30, 0.30, 0.15, DARK, 10, Basis(Vector3.BACK, PI * 0.5))
		for post in 6: sculpt.box(Vector3(side * 1.12, 0.98, -3.2 + post * 0.55), Vector3(0.04, 0.62, 0.04), BONE.darkened(0.3))
		sculpt.box(Vector3(side * 1.12, 1.28, -1.8), Vector3(0.04, 0.04, 2.9), BONE.darkened(0.3))
	# Cabin: armour below, a band of slits, a roof full of equipment.
	sculpt.box(Vector3(0, 1.20, 0.25), Vector3(1.75, 1.15, 2.0), BONE.darkened(0.22))
	sculpt.box(Vector3(0, 1.42, 1.27), Vector3(1.45, 0.17, 0.05), glass)
	sculpt.box(Vector3(0, 1.10, 1.27), Vector3(1.60, 0.30, 0.04), STEEL)
	for side: float in [-1.0, 1.0]:
		for slit in 3: sculpt.box(Vector3(side * 0.885, 1.44, -0.35 + slit * 0.6), Vector3(0.03, 0.17, 0.42), glass)
		sculpt.box(Vector3(side * 0.89, 1.0, -0.4), Vector3(0.03, 0.30, 0.5), RUST.lightened(0.05))
	sculpt.box(Vector3(0, 1.82, 0.22), Vector3(1.95, 0.10, 2.25), STEEL.darkened(0.15))
	sculpt.box(Vector3(0, 1.25, -0.76), Vector3(0.62, 0.95, 0.04), glass)
	sculpt.tube(Vector3(0, 2.02, 0.9), 0.07, 0.09, 0.3, STEEL, 6)
	sculpt.tube(Vector3(0, 2.26, 0.96), 0.24, 0.24, 0.34, STEEL.darkened(0.2), 10, Basis(Vector3.RIGHT, PI * 0.5 + 0.25))
	sculpt.tube(Vector3(0, 2.22, 1.14), 0.20, 0.20, 0.03, SODIUM.lightened(0.35), 10, Basis(Vector3.RIGHT, PI * 0.5 + 0.25))
	for side: float in [-1.0, 1.0]: sculpt.tube(Vector3(side * 0.62, 2.04, 0.95), 0.10, 0.24, 0.42, BONE.darkened(0.1), 8, Basis(Vector3.RIGHT, PI * 0.5))
	sculpt.box(Vector3(0, 2.75, -0.35), Vector3(0.06, 1.8, 0.06), STEEL)
	for arm in 3: sculpt.box(Vector3(0, 2.7 + arm * 0.32, -0.35), Vector3(0.9 - arm * 0.2, 0.04, 0.04), STEEL)
	sculpt.box(Vector3(0, 3.70, -0.35), Vector3(0.13, 0.13, 0.13), Color("#ff5a30"))
	# Aft deck: a winch, boathooks, and a bundle under a sheet.
	sculpt.tube(Vector3(0, 0.95, -2.9), 0.24, 0.24, 0.8, RUST, 10, Basis(Vector3.BACK, PI * 0.5))
	for hook in 3: sculpt.box(Vector3(-0.75 + hook * 0.12, 1.15, -1.9), Vector3(0.04, 0.04, 2.2), WOOD.lightened(0.2), Basis(Vector3.RIGHT, 0.16))
	sculpt.box(Vector3(0.45, 0.80, -1.75), Vector3(0.62, 0.26, 1.7), Color("#8c9490"))
	sculpt.box(Vector3(0.45, 0.94, -1.35), Vector3(0.40, 0.10, 0.5), Color("#9aa29d"))
	for strap: float in [-2.2, -1.5]: sculpt.box(Vector3(0.45, 0.88, strap), Vector3(0.68, 0.24, 0.07), DARK)
	return sculpt.mesh()


## Channel marker: rusted float, cage, sodium lamp that no longer blinks in time.
static func buoy_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.05, 0), 0.34, 0.3, 0.34, RUST, 10)
	sculpt.tube(Vector3(0, 0.24, 0), 0.3, 0.2, 0.1, RUST.darkened(0.25), 10)
	for leg in 3:
		var out := Basis(Vector3.UP, leg * TAU / 3.0)
		sculpt.tube(out * Vector3(0.1, 0.62, 0), 0.02, 0.02, 0.72, STEEL, 4, out * Basis(Vector3.BACK, 0.16))
	sculpt.tube(Vector3(0, 1.0, 0), 0.08, 0.07, 0.14, SODIUM, 6)
	return sculpt.mesh()


## Things that never sank: a drum, a crate lid, a life vest.
static func flotsam_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	sculpt.tube(Vector3(0, 0.02, 0), 0.2, 0.2, 0.62, Color.WHITE, 10, Basis(Vector3.RIGHT, PI * 0.5))
	for band: float in [-0.26, 0.0, 0.26]: sculpt.tube(Vector3(0, 0.02, band), 0.215, 0.215, 0.04, Color("#5a5a5a"), 10, Basis(Vector3.RIGHT, PI * 0.5))
	sculpt.box(Vector3(0.5, 0.0, 0.2), Vector3(0.36, 0.05, 0.5), Color("#77685a"), Basis(Vector3.UP, 0.5))
	return sculpt.mesh()


static func rat_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	var fur := Color("#3b3431")
	sculpt.box(Vector3(0, 0.1, -0.02), Vector3(0.15, 0.14, 0.3), fur)
	sculpt.box(Vector3(0, 0.1, 0.18), Vector3(0.1, 0.1, 0.16), fur.lightened(0.06))
	sculpt.box(Vector3(0, 0.08, 0.28), Vector3(0.05, 0.05, 0.07), Color("#7c5a52"))
	for side: float in [-1.0, 1.0]: sculpt.box(Vector3(side * 0.045, 0.17, 0.14), Vector3(0.05, 0.05, 0.03), Color("#6b4f48"))
	for joint in 4: sculpt.box(Vector3(0.03 * sin(joint * 1.4), 0.05, -0.23 - joint * 0.09), Vector3(0.026, 0.026, 0.1), Color("#7c5a52"))
	return sculpt.mesh()
