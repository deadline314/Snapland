extends RefCounted
## The belt, shoulder screws and neck are registration marks. A parade
## step pivots from one hip, keeping the other boot on the same floor.
const Rig = preload("res://game/minigames/arcade/part_rig.gd")
const Stage = preload("res://game/minigames/arcade/curtain_stage.gd")
const PATH := "res://assets/characters/parade-bear.webp"
const BOUNDS := Vector2i(568, 520)
const ORIGIN := Vector2(272, 349)
const SOLE := 152.0


static func build() -> Rig:
	var sheet := Stage.Art.open(PATH)
	if sheet == null: return null
	var rig := Rig.new()
	rig.sway = 0.0
	rig.bob = 0.0
	rig.breath = 0.008
	rig.add_part("coat", Stage.piece(sheet, Rect2(18, 190, 170, 182)), Vector2(85, 152))
	rig.add_part("left_boot", Stage.piece(sheet, Rect2(12, 374, 120, 188)), Vector2(82, 30), "coat", Vector2(-39, 0), -1)
	rig.add_part("right_boot", Stage.piece(sheet, Rect2(244, 374, 124, 188)), Vector2(38, 30), "coat", Vector2(39, 0), -1)
	rig.add_part("key", Stage.piece(sheet, Rect2(369, 380, 190, 180)), Vector2(91, 162), "coat", Vector2(61, -74), -2, {"rot":72.0, "drag":0.42, "wobble":Vector2(3, 2.7)})
	rig.add_part("left_arm", Stage.piece(sheet, Rect2(239, 189, 84, 184)), Vector2(42, 30), "coat", Vector2(-77, -116), 1, {"rot":7.0, "drag":0.22})
	rig.add_part("right_arm", Stage.piece(sheet, Rect2(409, 189, 82, 184)), Vector2(42, 30), "coat", Vector2(77, -116), 1, {"rot":-7.0, "drag":0.22})
	var heads := []
	for x in [8, 190, 373]: heads.append(Stage.piece(sheet, Rect2(x, 0, 181, 186)))
	rig.add_part("head", heads, Vector2(90, 174), "coat", Vector2(0, -133), 2, {"drag":0.12})
	_pose(rig, "stand")
	_pose(rig, "wind", 0, -8, 7, 17, 0.4)
	_pose(rig, "toot", 0, 13, -9, -27, -0.5)
	_pose(rig, "stomp", 0, -4, 12, -12, 1.0)
	_pose(rig, "salute", 2, -8, 14, -142, -0.2)
	_pose(rig, "laugh", 2, 8, 57, -56, 0.4)
	_pose(rig, "oops", 1, -3, 42, -43)
	rig.add_move("idle", [[0, "stand", "linear"], [1.2, "toot", "inout"], [2.4, "stand", "inout"]], true)
	rig.add_move("bounce", [[0, "stand", "linear"], [0.14, "wind", "out"], [0.4, "toot", "out"], [1.0, "stand", "inout"]])
	rig.add_move("bow", [[0,"oops","linear"], [0.25,"wind","out"], [0.68,"salute","back"], [1.5,"salute","out"]])
	rig.add_move("gag", [[0,"stand","linear"], [0.18,"wind","in"], [0.45,"laugh","back"], [0.78,"wind","out"], [1.0,"laugh","back"]])
	for side: String in ["left", "right"]:
		var direction := -1.0 if side == "left" else 1.0
		_lift(rig, side + "_peek", side, direction, 0.23, 0)
		_lift(rig, side + "_high", side, direction, 1, 0)
		_lift(rig, side + "_snap", side, direction, 1, 1)
		rig.add_move(side + "_fake", [[0,"stand","linear"], [0.40,side+"_peek","inout"], [0.95,"stand","inout"]])
		rig.add_move(side + "_lift", [[0,"stand","linear"], [0.20,side+"_high","back"], [1,side+"_high","inout"]])
		rig.add_move(side + "_hold", [[0,side+"_snap","linear"], [1,side+"_snap","linear"]])
		rig.add_move(side + "_drop", [[0,side+"_high","linear"], [0.42,"stomp","in"], [0.75,"wind","out"], [1,"stand","inout"]])
	return rig


static func _pose(rig: Rig, name: String, face := 0, tilt := 0.0, left := 0.0, right := 0.0, lean := 0.0) -> void:
	rig.add_pose(name, {
		"head":{"frame":face, "rot":tilt, "at":Vector2(lean * 5.0, lean * 8.0)},
		"key":{"scale":Vector2(0.62, 0.62), "rot":tilt * 1.6},
		"left_arm":{"rot":left}, "right_arm":{"rot":right},
	})


static func _lift(rig: Rig, name: String, side: String, direction: float, height: float, face: int) -> void:
	_pose(rig, name, face, -direction * height * 7.0, 12 + maxf(0, direction) * height * 69, -12 + minf(0, direction) * height * 69, -0.3)
	rig.poses[name][side + "_boot"] = {"rot":-direction * 46.0 * height, "at":Vector2(direction * 4, -12) * height}
