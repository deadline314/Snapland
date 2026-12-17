extends RefCounted
## Wing roots sit underneath the ruff. Hinge the front and trailing pairs
## separately so that the body and antennae keep their size on each beat.
const Rig = preload("res://game/minigames/arcade/part_rig.gd")
const Stage = preload("res://game/minigames/arcade/curtain_stage.gd")
const PATH := "res://assets/characters/moon-moth.webp"
const BOUNDS := Vector2i(692, 606)
const ORIGIN := Vector2(346, 301)


static func build(sheet: Texture2D) -> Rig:
	if sheet == null: return null
	var rig := Rig.new()
	rig.bob = 0.0
	rig.sway = 0.0
	rig.breath = 0.0
	var heads := []
	for center in [138, 380, 630]:
		heads.append(Stage.piece(sheet, Rect2(center - 111, 3, 222, 246)))
	rig.add_part("queen", heads, Vector2(111, 142))
	var fringe := Stage.piece(sheet, Rect2(524, 267, 231, 239))
	for pair in ["left", "right"]:
		var side := -1 if pair == "left" else 1
		var start := 0 if side == -1 else 276
		var fore := Stage.piece(sheet, Rect2(start, 255, 232, 237))
		rig.add_part(pair, fore, Vector2(212 if side == -1 else 19, 202), "queen", Vector2(side * 50, -4), -1)
		rig.add_part(pair + "_tail", fringe, Vector2(209, 19), "queen", Vector2(side * 46, 8), -2)
	_pose(rig, "out", 0, -8, 0, 1.0)
	_pose(rig, "up", 0, -28, -24, 0.53)
	_pose(rig, "dip", 0, 15, -6, 0.91)
	_pose(rig, "rest", 1, 27, 17, 0.48)
	_pose(rig, "breath", 1, 18, 11, 0.58)
	_pose(rig, "glow", 1, -2, 13, 0.95)
	_pose(rig, "sneeze", 2, 7, 3, 1.0)
	rig.add_move("fly", [[0,"out","linear"], [0.17,"up","inout"], [0.33,"dip","inout"], [0.46,"out","out"]], true)
	rig.add_move("rest", [[0,"out","linear"], [0.19,"rest","out"], [1.5,"breath","inout"], [2.6,"rest","inout"]])
	rig.add_move("hold", [[0,"rest","linear"], [0.75,"glow","inout"], [1,"out","out"]])
	rig.add_move("portrait", [[0,"out","linear"], [1,"out","linear"]])
	rig.add_move("sneeze", [[0,"breath","linear"], [0.15,"up","in"], [0.24,"sneeze","back"], [1,"sneeze","inout"]])
	return rig


static func _pose(rig: Rig, name: String, face: int, front: float, back: float, spread: float) -> void:
	var pose := {"queen":{"frame":face}}
	for pair in ["left", "right"]:
		var side := -1 if pair == "left" else 1
		pose[pair] = {"rot":side * front, "scale":Vector2(spread, 1)}
		pose[pair + "_tail"] = {"rot":side * back, "scale":Vector2(-side * (spread + 0.16) * 0.78, 0.84)}
	rig.add_pose(name, pose)
