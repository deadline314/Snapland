extends RefCounted
## Whale body pivots at the ribcage. Leave the gold star uncovered while
## the flipper sculls forward. Tail stock and water jet ride the root.
const Rig = preload("res://game/minigames/arcade/part_rig.gd")
const Stage = preload("res://game/minigames/arcade/curtain_stage.gd")
const PATH := "res://assets/characters/cloud-whale.webp"
const BOUNDS := Vector2i(516, 437)
const ORIGIN := Vector2(197, 261)
const STAR := Vector2(-61, 54)


static func build(sheet: Texture2D) -> Rig:
	if sheet == null: return null
	var rig := Rig.new()
	rig.bob = 0.0
	rig.sway = 0.0
	rig.breath = 0.0
	var bodies := []
	for x in [15, 284, 552]:
		bodies.append(Stage.piece(sheet, Rect2(x, 41, 267, 216)))
	rig.add_part("whale", bodies, Vector2(133, 108))
	var fluke := Stage.piece(sheet, Rect2(39, 304, 239, 231))
	var flipper := Stage.piece(sheet, Rect2(303, 324, 209, 196))
	var fountain := Stage.piece(sheet, Rect2(553, 308, 274, 219))
	rig.add_part("tail", fluke, Vector2(21, 192), "whale", Vector2(100, 23), -1)
	rig.add_part("fin", flipper, Vector2(27, 36), "whale", Vector2(0, 4), 1)
	rig.add_part("jet", fountain, Vector2(134, 206), "whale", Vector2(-42, -80), -1)
	_pose(rig, "float", 0, 0, -3, 4)
	_pose(rig, "dip", 0, -4, -22, 26)
	_pose(rig, "high", 0, 3, 18, -18)
	_pose(rig, "puff", 2, -6, 21, 22)
	_pose(rig, "laugh", 1, 3, -9, -20)
	_pose(rig, "jet", 1, 0, -1, -5, 0.78)
	rig.add_move("sail", [[0,"float","linear"], [0.54,"dip","inout"], [1.62,"high","inout"], [2.18,"float","inout"]], true)
	rig.add_move("gasp", [[0,"float","linear"], [0.19,"puff","back"], [0.78,"puff","linear"], [0.96,"float","out"]])
	rig.add_move("hello", [[0,"float","linear"], [0.21,"laugh","out"], [0.91,"laugh","inout"]])
	rig.add_move("spout", [[0,"puff","linear"], [0.29,"puff","in"], [0.69,"jet","out"], [1.2,"jet","inout"]])
	return rig


static func _pose(rig: Rig, name: String, face: int, turn: float, tail: float, fin: float, spray := 0.01) -> void:
	rig.add_pose(name, {
		"whale":{"frame":face, "rot":turn},
		"fin":{"rot":fin, "scale":Vector2.ONE * 0.55},
		"tail":{"rot":tail, "scale":Vector2.ONE * 0.63},
		"jet":{"scale":Vector2.ONE * spray},
	})
