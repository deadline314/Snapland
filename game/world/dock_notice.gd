extends RefCounted
## The board on the sand beside the dock that tells arrivals where they are and
## what to have ready (ART-151). Two posts, a plank board and a small tiled roof,
## like the island's other signs.

const Kit := preload("res://game/world/scenery_kit.gd")
const LINES := ["碼頭", "請出示編號"]
const BOARD := Vector2(2.1, 0.94)
## Middle of the board above the ground under it.
const BOARD_Y := 1.3
const PLANK := 1
const CANVAS_BLUE := Color("#2f8f8c")
const POST := Color("#7a4a34")
const INK := Color("#fff4d6")


## `foot` is the ground straight under the middle of the board.
static func build(world: Node3D, foot: Vector3) -> Node3D:
	var kit := Kit.new(world)
	var middle := foot + Vector3(0, BOARD_Y, 0)
	kit.surface(world._coastal_surface(PLANK, 0.9, Color("#a8794c"))).add(middle, Vector3(BOARD.x, BOARD.y, 0.1))
	var trim := kit.detail
	for side: float in [-1.0, 1.0]:
		var x := side * (BOARD.x * 0.5 - 0.1)
		trim.box(foot + Vector3(x, 0.92, -0.1), Vector3(0.13, 1.96, 0.13), POST)
		trim.box(foot + Vector3(x, 0.06, -0.1), Vector3(0.34, 0.14, 0.32), Color("#8d8674"))
		trim.box(middle + Vector3(side * BOARD.x * 0.5, 0, 0.01), Vector3(0.08, BOARD.y + 0.08, 0.15), POST)
		trim.box(middle + Vector3(0, side * BOARD.y * 0.5, 0.01), Vector3(BOARD.x + 0.08, 0.08, 0.15), POST)
	# Two slopes meeting over the posts; short in front so they never cover the words.
	var roof := kit.surface(world._coastal_surface(4, 0.7, CANVAS_BLUE))
	for side: float in [-1.0, 1.0]:
		roof.add(middle + Vector3(0, BOARD.y * 0.5 + 0.2, -0.06 + side * 0.12), Vector3(BOARD.x + 0.36, 0.06, 0.32), Basis(Vector3.RIGHT, side * 0.6))
	kit.contact(foot, BOARD.x, 0.6)
	kit.blocker(foot + Vector3(0, 0.7, -0.05), Vector3(BOARD.x, 1.4, 0.3), 0.0, "sign")
	kit.commit()
	var group := Node3D.new()
	group.name = "DockNotice"
	world.add_child(group)
	for index in LINES.size():
		var words: Label3D = world._label(LINES[index], middle + Vector3(0, 0.2 - 0.41 * index, 0.065), 30 if index == 0 else 26, INK)
		words.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		words.pixel_size = 0.0135
		words.outline_size = 5
		words.outline_modulate = Color("#3a241a")
		words.visibility_range_end = 0.0
		words.reparent(group)
	return group
