extends RefCounted
## Small proscenium for a backstage entrance. All scenery and lit bulbs join
## the host's existing batches. Only the closed curtain needs a solid body.
const Kit = preload("res://game/world/scenery_kit.gd")
const Shows = preload("res://game/core/rift_catalog.gd")
const GOLD := Color("#eab250")
const PALE := Color("#ffe8a7")
const INK := Color("#302343")
const AXLE := Basis(Vector3.RIGHT, PI * 0.5)
const REACH := 1.60


static func place(kit: Kit, zone: String, point: Vector3, velvet: Color, frame: Color) -> void:
	var ground := point - Vector3(0, 0, REACH)
	var trim := kit.detail
	var shine := kit.glow
	kit.world._point(Shows.point_id(zone), "查看" + str(Shows.SHOWS[zone].place), point)
	kit.blocker(ground + Vector3(0, 1.22, 0), Vector3(2.08, 2.44, 0.65))
	kit.contact(ground, 2.6, 1.23)
	trim.box(ground + Vector3(0, 0.085, 0), Vector3(2.22, 0.17, 0.92), frame)
	trim.box(ground + Vector3(0, 0.19, 0), Vector3(2.20, 0.06, 0.94), GOLD)
	trim.box(ground + Vector3(0, 1.24, -0.15), Vector3(1.82, 2.06, 0.29), INK)
	for side: float in [-1.0, 1.0]:
		var base := ground + Vector3(side * 0.94, 0, 0)
		trim.tube(base + Vector3.UP * 1.26, 0.13, 0.115, 2.18, frame)
		for y in [0.32, 2.23]:
			trim.tube(base + Vector3.UP * y, 0.18, 0.17, 0.22, GOLD)
		for fold in 4:
			var at := ground + Vector3(side * (0.185 + 0.165 * fold), 1.23, 0.08)
			trim.tube(at, 0.107, 0.138, 2.03, velvet.darkened(0.19 if fold % 2 == 0 else 0.0), 8)
		trim.ball(base + Vector3.UP * 2.63, 0.135, GOLD)
		shine.ball(base + Vector3.UP * 2.79, 0.085, PALE, Color.TRANSPARENT, 8, 4)
	trim.box(ground + Vector3(0, 2.41, 0), Vector3(2.29, 0.28, 0.74), frame)
	trim.box(ground + Vector3(0, 2.57, 0), Vector3(2.33, 0.07, 0.8), GOLD)
	for bulb in 10:
		shine.ball(ground + Vector3((bulb - 4.5) * 0.22, 2.41, 0.37), 0.064, PALE, Color.TRANSPARENT, 8, 4)
	var center := ground + Vector3(0, 1.49, 0.30)
	trim.tube(center, 0.63, 0.63, 0.13, GOLD, 16, AXLE)
	trim.tube(center + Vector3.BACK * 0.08, 0.545, 0.545, 0.06, INK, 16, AXLE)
	_emblem(trim, zone, center + Vector3.BACK * 0.135)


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
			var foam := Color("#a2edff")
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
				trim.tube(tip, 0.19, 0.19, 0.07, Color("#85d8be"), 12, AXLE)
				trim.tube(tip + Vector3.BACK * 0.05, 0.065, 0.065, 0.04, PALE, 8, AXLE)
				trim.tube(at + Vector3(side * 0.18, -0.17, 0), 0.145, 0.145, 0.07, Color("#ed97b1"), 12, AXLE)
			trim.tube(at + Vector3.BACK * 0.05, 0.064, 0.086, 0.48, GOLD)
			trim.ball(at + Vector3(0, 0.28, 0.06), 0.104, PALE)
		"toy":
			trim.box(at + Vector3.DOWN * 0.12, Vector3(0.11, 0.57, 0.05), GOLD)
			for side: float in [-1.0, 1.0]:
				var hole := at + Vector3(side * 0.19, 0.14, 0)
				trim.tube(hole, 0.22, 0.22, 0.07, GOLD, 12, AXLE)
				trim.tube(hole + Vector3.BACK * 0.045, 0.10, 0.10, 0.025, INK, 10, AXLE)
