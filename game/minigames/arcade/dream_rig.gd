extends RefCounted
## Anchor the three full poses at the mouth, not at the nightcap. The small
## star and bubble can then hang, drift and settle without moving the face.
const Rig = preload("res://game/minigames/arcade/part_rig.gd")
const Stage = preload("res://game/minigames/arcade/curtain_stage.gd")
const PATH := "res://assets/characters/sleeper-104.webp"
const ORIGIN := Vector2(177, 176)
const BOUNDS := Vector2i(378, 344)


static func build(sheet: Texture2D) -> Rig:
	if sheet == null: return null
	var rig := Rig.new()
	rig.breath = 0.0
	rig.sway = 0.0
	rig.bob = 0.0
	var faces := []
	for x in [20, 266, 513]: faces.append(Stage.piece(sheet, Rect2(x, 12, 238, 247)))
	rig.add_part("guest", faces, Vector2(98, 140))
	rig.add_part("star", Stage.piece(sheet, Rect2(9, 273, 234, 226)), Vector2(118, 101), "guest", Vector2(0, 46), 2)
	rig.add_part("bubble", Stage.piece(sheet, Rect2(549, 299, 173, 171)), Vector2(86, 85), "guest", Vector2(-40, -3), 1)
	_pose(rig, "hush", 0, 0.22, 0, -6, 2)
	_pose(rig, "snore", 0, 0.44, -17, 7, -5)
	_pose(rig, "surprise", 1, 0.07, 0, -1, 4)
	_pose(rig, "goodnight", 2, 0.11, 0, 4, 0)
	_pose(rig, "hug", 2, 0.15, 0, -2, -6)
	rig.add_move("snooze", [[0,"hush","linear"], [1.28,"snore","inout"], [2.55,"hush","inout"]], true)
	rig.add_move("flash", [[0,"surprise","linear"], [1,"surprise","linear"]])
	rig.add_move("smile", [[0,"goodnight","linear"], [0.43,"hug","back"], [0.92,"goodnight","inout"]])
	return rig


static func _pose(rig: Rig, name: String, face: int, size: float, breath: float, angle: float, lift: float) -> void:
	rig.add_pose(name, {
		"guest":{"frame":face},
		"star":{"at":Vector2(0, lift), "rot":angle, "scale":Vector2.ONE * 0.43},
		"bubble":{"at":Vector2(breath * 0.78, breath), "scale":Vector2.ONE * size}
	})
