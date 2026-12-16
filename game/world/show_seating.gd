extends RefCounted
## Both houses use the same sized seat. The brass fittings keep their
## colour because the batch tint varies only the seats' overall brightness.
const Kit := preload("res://game/world/scenery_kit.gd")
const VELVET := Color("#bf3457")
const PIPING := Color("#feaa61")
const FRAME := Color("#431f37")


static func seats(kit: Kit) -> Kit.Batch:
	var seat := Kit.Sculpt.new()
	seat.box(Vector3(0, 0.018, 0.02), Vector3(0.42, 0.035, 0.47), FRAME.darkened(0.42))
	seat.box(Vector3(0, 0.11, 0.04), Vector3(0.16, 0.2, 0.16), FRAME)
	seat.box(Vector3(0, 0.2, 0.01), Vector3(0.46, 0.10, 0.43), FRAME)
	seat.box(Vector3(0, 0.265, 0), Vector3(0.45, 0.11, 0.44), VELVET)
	seat.box(Vector3(0, 0.51, 0.2), Vector3(0.49, 0.54, 0.11), FRAME)
	seat.box(Vector3(0, 0.54, 0.252), Vector3(0.42, 0.43, 0.034), VELVET.darkened(0.26))
	seat.ball(Vector3(0, 0.75, 0.2), 0.242, VELVET, Color("#ef6968"), 8, 3, 0.44, true)
	seat.box(Vector3(0, 0.722, 0.275), Vector3(0.37, 0.03, 0.025), PIPING)
	seat.box(Vector3(0, 0.565, 0.276), Vector3(0.078, 0.078, 0.022), PIPING, Basis(Vector3.BACK, PI / 4))
	for side: float in [-1.0, 1.0]:
		seat.box(Vector3(side * 0.255, 0.3, 0.02), Vector3(0.044, 0.16, 0.46), FRAME)
		seat.box(Vector3(side * 0.255, 0.403, 0.02), Vector3(0.048, 0.045, 0.46), PIPING)
	return kit.batch("velvet-seats", seat.mesh(), kit.world._vertex_color_material("velvet-seats"))


static func tone(index: int) -> Color:
	return Color.WHITE.darkened(0.045 * float(index % 3))
