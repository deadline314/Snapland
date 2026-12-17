extends RefCounted
## A single painted mesh. The player stands on the front mark, not inside
## the legs. Leave the central aisle clear for the stage's mirror gate.
const Kit := preload("res://game/world/scenery_kit.gd")
const Layout := preload("res://game/world/island_layout.gd")
const Party := preload("res://game/story/closing_party.gd")
const BRASS := Color("#e5a644")
const LIGHT := Color("#ffe9a3")
const LEATHER := Color("#b23834")
const DARK := Color("#402735")


static func place(world: Node3D) -> void:
	var base := Layout.district_point("stage", Vector3(-4.8, 0.18, -39.4))
	var prop := Kit.Sculpt.new()
	for side in 3:
		var axis := Vector3.BACK.rotated(Vector3.UP, TAU * (side + 0.5) / 3.0)
		var low := axis * 0.57
		var high := Vector3(0, 1.05, 0) + axis * 0.12
		var leg := high - low
		prop.tube((low + high) * 0.5, 0.065, 0.094, leg.length(), Color("#9b5133"), 7, Basis(Quaternion(Vector3.UP, leg.normalized())))
		prop.tube(low + Vector3.UP * 0.06, 0.087, 0.078, 0.12, BRASS)
	prop.tube(Vector3.UP * 1.02, 0.24, 0.32, 0.16, DARK, 12)
	prop.box(Vector3.UP * 1.46, Vector3(1.04, 0.78, 0.62), LEATHER)
	prop.box(Vector3(0, 1.52, 0.317), Vector3(1.01, 0.52, 0.035), Color("#ffe4a8"))
	for y in [1.1, 1.8]:
		prop.box(Vector3.UP * y, Vector3(1.09, 0.07, 0.66), BRASS)
	for x in [-0.48, 0.48]:
		prop.box(Vector3(x, 1.45, 0.34), Vector3(0.07, 0.7, 0.05), DARK)
	var forward := Basis(Vector3.RIGHT, PI * 0.5)
	prop.tube(Vector3(0, 1.45, 0.38), 0.32, 0.33, 0.16, DARK, 16, forward)
	prop.tube(Vector3(0, 1.45, 0.49), 0.31, 0.27, 0.09, BRASS, 16, forward)
	prop.tube(Vector3(0, 1.45, 0.545), 0.225, 0.21, 0.04, Color("#165275"), 16, forward)
	prop.tube(Vector3(-0.075, 1.54, 0.57), 0.05, 0.055, 0.015, Color("#85e6ed"), 8, forward)
	prop.tube(Vector3(0.35, 1.89, 0), 0.1, 0.1, 0.09, BRASS)
	prop.tube(Vector3(-0.1, 1.94, 0), 0.08, 0.08, 0.29, DARK)
	prop.tube(Vector3(-0.1, 2.2, 0), 0.12, 0.37, 0.29, BRASS, 14, forward)
	prop.tube(Vector3(-0.1, 2.2, 0.156), 0.325, 0.325, 0.03, LIGHT, 14, forward)
	prop.ball(Vector3(-0.1, 2.2, 0.17), 0.115, Color("#fff8ed"))
	var camera: MeshInstance3D = world._mesh(prop.mesh(), base, world._vertex_color_material("party-camera"))
	camera.name = "PartyCamera"
	camera.rotation.y = 0.27
	# Unlike the four walkers, this fixed camera never needs a dynamic
	# ground anchor or per-frame shadow updates.
	var footprint := PlaneMesh.new()
	footprint.size = Vector2(1.65, 1.32)
	var shadow: MeshInstance3D = world._mesh(footprint, base + Vector3.UP * 0.013, world.contact_shadow_material)
	shadow.name = "TripodFootprint"
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foot := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var hull := CylinderShape3D.new()
	hull.radius = 0.52
	hull.height = 1.86
	collision.shape = hull
	collision.position.y = hull.height * 0.5
	foot.add_child(collision)
	camera.add_child(foot)
	world._point(Party.POINT, "閉園派對・員工合照", base + Vector3(0.6, 0, 1.32), 1.85)
