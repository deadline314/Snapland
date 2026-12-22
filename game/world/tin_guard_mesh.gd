extends RefCounted
## Drab enamel and worn brass for the six sentries. All dimensions are metres.
## The boot is built about its ankle and the collar covers its moving joint.
const Kit = preload("res://game/world/scenery_kit.gd")
const INK := Color("#23211f")
const DARK := Color("#2c2b29")
const BLUE := Color("#4b4d4a")
const GOLD := Color("#a8791f")
const LIGHT := Color("#d8c48c")
const RED := Color("#6d5f47")
const TEAL := Color("#8a6a22")
const MILK := Color("#c9c1b1")
const PEACH := Color("#cbbfae")
const ANKLE := 0.12
const JOINT := 0.244
const EYE := Basis(Vector3.RIGHT, PI * 0.5)


static func coat() -> ArrayMesh:
	var wood := Kit.Sculpt.new()
	# Body origin is halfway between the hip pins.
	wood.tube(Vector3(0, 0.22, 0), 0.235, 0.255, 0.44, RED, 12)
	wood.tube(Vector3(0, 0.018, 0), 0.24, 0.24, 0.064, INK, 12)
	wood.tube(Vector3(0, 0.427, 0), 0.255, 0.252, 0.046, GOLD, 12)
	wood.tube(Vector3(0, 0.472, 0), 0.17, 0.18, 0.057, TEAL, 12)
	wood.box(Vector3(0, 0.226, 0.244), Vector3(0.068, 0.45, 0.027), MILK, Basis(Vector3.BACK, -0.65))
	wood.box(Vector3(0, 0.02, 0.245), Vector3(0.127, 0.083, 0.025), GOLD)
	wood.box(Vector3(0, 0.02, 0.261), Vector3(0.071, 0.038, 0.011), INK)
	for side: float in [-1.0, 1.0]:
		for row in 3:
			wood.ball(Vector3(side * 0.142, 0.115 + row * 0.116, 0.191), 0.032, LIGHT, Color.TRANSPARENT, 8, 4)
		wood.ball(Vector3(side * 0.258, 0.407, 0), 0.118, GOLD, Color.TRANSPARENT, 10, 5, 0.65)
	# A larger face, a small curled moustache and two painted glints.
	wood.ball(Vector3(0, 0.672, 0), 0.309, PEACH, Color.TRANSPARENT, 16, 9, 0.86)
	wood.ball(Vector3(0, 0.638, 0.287), 0.044, Color("#23211f"), Color.TRANSPARENT, 8, 4)
	for side: float in [-1.0, 1.0]:
		wood.ball(Vector3(side * 0.30, 0.654, 0.01), 0.061, Color("#a99a86"), Color.TRANSPARENT, 8, 4)
		wood.ball(Vector3(side * 0.115, 0.675, 0.282), 0.044, DARK, Color.TRANSPARENT, 10, 6, 1.4)
		wood.ball(Vector3(side * 0.115 - 0.012, 0.699, 0.321), 0.013, MILK, Color.TRANSPARENT, 6, 3)
		wood.ball(Vector3(side * 0.195, 0.601, 0.219), 0.054, Color("#8d6f5e"), Color.TRANSPARENT, 10, 5, 0.73)
		wood.ball(Vector3(side * 0.052, 0.583, 0.274), 0.06, INK, Color.TRANSPARENT, 8, 4, 0.49)
		wood.box(Vector3(side * 0.263, 0.762, 0.116), Vector3(0.046, 0.125, 0.084), INK)
		wood.ball(Vector3(side * 0.105, 0.689, -0.151), 0.195, INK, Color.TRANSPARENT, 10, 6, 0.82)
	wood.tube(Vector3(0, 0.928, 0), 0.314, 0.35, 0.282, BLUE, 14)
	wood.tube(Vector3(0, 1.076, 0), 0.353, 0.348, 0.042, GOLD, 14)
	wood.tube(Vector3(0, 1.101, 0), 0.314, 0.306, 0.022, BLUE, 14)
	wood.tube(Vector3(0, 1.114, 0), 0.237, 0.237, 0.01, INK, 14)
	wood.tube(Vector3(0, 1.123, -0.04), 0.105, 0.105, 0.015, GOLD, 8)
	wood.tube(Vector3(0, 0.81, 0), 0.33, 0.326, 0.074, RED, 14)
	wood.tube(Vector3(0, 0.776, 0), 0.33, 0.33, 0.029, GOLD, 14)
	wood.tube(Vector3(0, 0.789, 0.128), 0.234, 0.258, 0.038, DARK, 12)
	wood.tube(Vector3(0, 0.927, 0.326), 0.091, 0.091, 0.035, GOLD, 10, EYE)
	wood.box(Vector3(0, 0.927, 0.354), Vector3(0.08, 0.08, 0.022), RED, Basis(Vector3.BACK, PI * 0.25))
	wood.ball(Vector3(0, 1.134, 0.217), 0.094, TEAL, Color.TRANSPARENT, 10, 6, 1.29)
	wood.ball(Vector3(0, 1.068, 0.31), 0.061, LIGHT, Color.TRANSPARENT, 8, 4)
	# A key like the parade leader's, with the bow proud of the tunic.
	wood.tube(Vector3(0, 0.24, -0.304), 0.037, 0.037, 0.17, GOLD, 8, EYE)
	for side: float in [-1.0, 1.0]:
		wood.tube(Vector3(side * 0.093, 0.24, -0.398), 0.107, 0.107, 0.036, GOLD, 10, EYE)
		wood.tube(Vector3(side * 0.093, 0.24, -0.42), 0.046, 0.046, 0.01, INK, 8, EYE)
	return wood.mesh()


static func upper_arm() -> ArrayMesh:
	var wood := Kit.Sculpt.new()
	wood.tube(Vector3(0, -0.105, 0), 0.079, 0.093, 0.23, RED, 9)
	wood.ball(Vector3.DOWN * 0.208, 0.084, Color("#54482f"), Color.TRANSPARENT, 8, 4)
	wood.tube(Vector3.DOWN * 0.177, 0.086, 0.084, 0.028, GOLD, 9)
	return wood.mesh()


static func forearm() -> ArrayMesh:
	var wood := Kit.Sculpt.new()
	wood.tube(Vector3.DOWN * 0.111, 0.082, 0.073, 0.22, RED, 9)
	wood.tube(Vector3.DOWN * 0.182, 0.086, 0.083, 0.065, TEAL, 9)
	wood.tube(Vector3.DOWN * 0.219, 0.09, 0.089, 0.024, LIGHT, 9)
	wood.ball(Vector3.DOWN * 0.269, 0.087, MILK, Color.TRANSPARENT, 9, 5)
	wood.ball(Vector3(0, -0.244, 0.076), 0.045, MILK, Color.TRANSPARENT, 8, 4)
	return wood.mesh()


static func leg(upper: bool) -> ArrayMesh:
	var wood := Kit.Sculpt.new()
	var radius := 0.09 if upper else 0.078
	wood.tube(Vector3.DOWN * JOINT * 0.5, radius, radius, JOINT, BLUE if upper else INK, 9)
	wood.ball(Vector3.ZERO, radius + 0.005, BLUE if upper else DARK, Color.TRANSPARENT, 8, 4)
	if upper:
		for side: float in [-1.0, 1.0]:
			wood.box(Vector3(side * 0.085, -0.122, 0), Vector3(0.017, 0.228, 0.039), GOLD)
	else:
		wood.tube(Vector3.DOWN * 0.059, 0.086, 0.086, 0.04, GOLD, 9)
	return wood.mesh()


static func boot() -> ArrayMesh:
	var wood := Kit.Sculpt.new()
	wood.ball(Vector3.ZERO, 0.092, INK, Color.TRANSPARENT, 10, 5, 0.9)
	wood.box(Vector3(0, -0.058, 0.045), Vector3(0.18, 0.092, 0.274), DARK)
	wood.ball(Vector3(0, -0.037, 0.119), 0.10, DARK, Color.TRANSPARENT, 10, 5, 0.60)
	wood.box(Vector3(0, -ANKLE + 0.014, 0.055), Vector3(0.192, 0.028, 0.302), Color("#3b2a20"))
	wood.box(Vector3(0, -0.09, 0.059), Vector3(0.19, 0.019, 0.296), GOLD)
	return wood.mesh()
