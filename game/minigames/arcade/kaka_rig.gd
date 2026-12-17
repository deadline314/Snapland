extends RefCounted
## The brass horn hangs from the left cuff and swings up to the beak.
## Keep all three expressions registered at the buttons and the feet.
const Rig = preload("res://game/minigames/arcade/part_rig.gd")
const Stage = preload("res://game/minigames/arcade/curtain_stage.gd")
const PATH := "res://assets/characters/director-kaka.webp"
const BOUNDS := Vector2i(516, 360)
const ORIGIN := Vector2(280, 169)
const FEET := 128.0


static func build(sheet: Texture2D) -> Rig:
	if sheet == null: return null
	var rig := Rig.new()
	rig.breath = 0.008
	rig.sway = 0.0
	rig.bob = 0.0
	var faces := []
	for x in [17, 282, 549]:
		faces.append(Stage.piece(sheet, Rect2(x, 0, 246, 276)))
	rig.add_part("kaka", faces, Vector2(123, 137))
	var wing := Stage.piece(sheet, Rect2(19, 326, 230, 185))
	var horn := Stage.piece(sheet, Rect2(277, 307, 251, 199))
	rig.add_part("wave", wing, Vector2(189, 48), "kaka", Vector2(79, 39), 1)
	rig.add_part("call", wing, Vector2(189, 48), "kaka", Vector2(-79, 39), 1)
	rig.add_part("horn", horn, Vector2(127, 168), "call", Vector2(-116, 76), 2)
	_pose(rig, "wait", 0, 0, -26, 23, -32)
	_pose(rig, "go", 1, 1, 51, -63, -2)
	_pose(rig, "hold", 0, 0, 40, -25, 3)
	_pose(rig, "look", 2, -4, -37, -38, -22)
	_pose(rig, "smile", 1, 0, -23, -51, -26)
	rig.add_move("boss", [[0,"wait","linear"], [0.74,"hold","inout"], [1.25,"go","out"], [2.0,"go","linear"], [2.45,"wait","inout"]], true)
	rig.add_move("call", [[0,"wait","linear"], [0.24,"go","out"], [1,"go","linear"]])
	rig.add_move("proud", [[0,"wait","linear"], [0.28,"smile","out"], [1,"smile","linear"]])
	rig.add_move("oops", [[0,"wait","linear"], [0.21,"look","back"], [1,"look","linear"]])
	return rig


static func _pose(rig: Rig, name: String, face: int, lean: float, left: float, right: float, horn: float) -> void:
	rig.add_pose(name, {
		"kaka":{"frame":face, "rot":lean},
		"wave":{"rot":right, "scale":Vector2(-0.55, 0.55)},
		"call":{"rot":left, "scale":Vector2.ONE * 0.55},
		"horn":{"rot":horn - left, "scale":Vector2.ONE * 1.22},
	})
