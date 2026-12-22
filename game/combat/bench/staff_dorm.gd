extends Node3D
## The staff dorm on the edge of the plaza: two stacked containers, a lit
## doorway, bounties pinned beside it. Pressing the door opens the workbench.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const IslandLayout := preload("res://game/world/island_layout.gd")
const POINT := "staff-dorm"
## West lawn, a few steps off the plaza paving.
const SITE := Vector2(-23.6, -0.6)
const LAMP := Color("#ffb45a")
const FRONT := 1.1

var cold: ColdKit


static func attach(world: Node3D, open: Callable) -> Node3D:
	if not world.has_method("_register_interaction_point"): return null
	var dorm: Node3D = new()
	dorm.name = "StaffDorm"
	world.add_child(dorm)
	dorm._build(world)
	# Not add_curio(): the world has already settled its marker animations by now.
	var spot := Vector3(SITE.x + 0.9, IslandLayout.LAWN_Y, SITE.y + 2.3)
	var point: Dictionary = world._register_interaction_point(POINT, "進去員工宿舍", spot, world._label("◇", spot + Vector3(0, 1.75, 0), 38, LAMP))
	point["sound"] = "ui_open"
	point["act"] = func() -> String:
		open.call()
		return ""
	return dorm


func _build(world: Node3D) -> void:
	var kit := Kit.new(world)
	cold = ColdKit.new(kit)
	var o := Vector3(SITE.x, IslandLayout.LAWN_Y, SITE.y)
	cold.container(o, 5.6, Color("#33545a"))
	cold.container(o + Vector3(-0.7, 2.44, -0.1), 4.2, Color("#6c4030"), 0.0, false)
	_door(o + Vector3(0.9, 0, FRONT))
	_wall(o + Vector3(-1.5, 0, FRONT))
	_roof(o)
	_yard(o)
	kit.commit()
	cold.set_night(0.8, 0.35)


func _door(at: Vector3) -> void:
	var trim := cold.kit.detail
	trim.box(at + Vector3(0, 1.02, 0.03), Vector3(1.05, 2.04, 0.08), Color("#172024"))
	cold.kit.glow.box(at + Vector3(0, 1.5, 0.08), Vector3(0.62, 0.42, 0.02), LAMP)
	for x: float in [-0.24, 0.0, 0.24]: trim.box(at + Vector3(x, 1.5, 0.1), Vector3(0.03, 0.44, 0.02), Color("#10171a"))
	trim.box(at + Vector3(0.38, 0.98, 0.1), Vector3(0.06, 0.2, 0.05), ColdKit.STEEL)
	trim.box(at + Vector3(0, 0.07, 0.36), Vector3(1.5, 0.14, 0.7), ColdKit.STEEL)
	trim.box(at + Vector3(0, 2.3, 0.4), Vector3(1.7, 0.07, 0.85), ColdKit.RUST, Basis(Vector3.RIGHT, 0.16))
	cold.sign_board(at + Vector3(0, 2.66, 0.12), "員工宿舍", Vector2(1.7, 0.42), Color("#141c20"), Color("#ffcf8a"))
	cold.led(at + Vector3(0.72, 1.35, 0.06), Vector3(0.1, 0.1, 0.04), Color("#ff4a36"), Basis.IDENTITY, 0.6)
	cold.light_cone(at + Vector3(0, 2.2, 0.5), at + Vector3(0, 0, 1.2), 1.15, LAMP, 0.22)
	cold.kit.lamp_light(at + Vector3(0, 1.8, 1.1), 4.5, LAMP)


## Bounties under a strip light, one corner lifted.
func _wall(at: Vector3) -> void:
	var trim := cold.kit.detail
	trim.box(at + Vector3(0, 1.42, 0.03), Vector3(1.9, 1.05, 0.05), Color("#3a2f22"))
	var slips := [[-0.62, 1.6, 0.06], [-0.1, 1.66, -0.05], [0.44, 1.56, 0.03], [-0.46, 1.16, -0.04], [0.14, 1.14, 0.07], [0.66, 1.2, -0.08]]
	for slip: Array in slips:
		var turn := Basis(Vector3.BACK, float(slip[2]))
		trim.box(at + Vector3(float(slip[0]), float(slip[1]), 0.065), Vector3(0.36, 0.42, 0.012), Color("#cfc7b0"), turn)
		trim.box(at + Vector3(float(slip[0]), float(slip[1]) + 0.08, 0.075), Vector3(0.24, 0.03, 0.006), Color("#7a2a1c"), turn)
		trim.box(at + Vector3(float(slip[0]), float(slip[1]) - 0.02, 0.075), Vector3(0.26, 0.02, 0.006), Color("#4a4438"), turn)
	cold.led(at + Vector3(0, 2.02, 0.12), Vector3(1.3, 0.05, 0.05), Color("#bfe8f0"), Basis.IDENTITY, 0.85)


func _roof(o: Vector3) -> void:
	cold.vent(o + Vector3(1.9, 2.5, -0.3), 0.3)
	cold.ladder(o + Vector3(2.3, 0, FRONT + 0.05), 2.5)
	cold.railing(o + Vector3(1.5, 2.46, FRONT - 0.1), o + Vector3(2.75, 2.46, FRONT - 0.1), 0.8, ColdKit.STEEL, 0.0, false)
	cold.screen(o + Vector3(-1.9, 3.7, FRONT - 0.05), Vector2(1.0, 0.62), Color("#6fdcff"), 0.0, 0.35)
	cold.kit.glow.box(o + Vector3(0.1, 3.75, FRONT - 0.05), Vector3(0.9, 0.5, 0.03), LAMP.darkened(0.25))
	for x: float in [-0.2, 0.1, 0.4]: cold.kit.detail.box(o + Vector3(x, 3.75, FRONT - 0.02), Vector3(0.03, 0.54, 0.02), Color("#10171a"))
	cold.cable(o + Vector3(-2.6, 4.9, 0.6), o + Vector3(1.3, 4.9, 0.9), 0.35)
	cold.pipe([o + Vector3(-2.72, 0.2, FRONT + 0.1), o + Vector3(-2.72, 4.9, FRONT + 0.1)] as Array[Vector3], 0.07, ColdKit.RUST)
	# Washing hung out between two poles nobody took in.
	for x: float in [-2.1, -1.55, -1.0]: cold.kit.detail.box(o + Vector3(x, 5.0 - 0.36, 0.72), Vector3(0.38, 0.55, 0.02), [Color("#5b6a70"), Color("#8a857a"), Color("#74392c")][int((x + 2.1) / 0.55)])


func _yard(o: Vector3) -> void:
	cold.crate(o + Vector3(-3.2, 0, 1.5), 0.7, ColdKit.BONE, 0.25)
	cold.barrel(o + Vector3(3.3, 0, 0.7))
	cold.barrel(o + Vector3(3.9, 0, 0.1), ColdKit.HAZARD)
