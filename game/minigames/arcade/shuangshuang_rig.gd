extends RefCounted
## 雙雙, keeper of 鏡背舞台 (design/01-park/other-space.md §5e): a mirror acrobat
## in a diamond leotard that is rose on its left half and mirror-silver on its
## right, a pierrot face with a silver half mask, a ruff, and a two-pointed cap
## with a bell on each point. Drawn facing the viewer; "left" is screen left.

const Rig = preload("res://game/minigames/arcade/part_rig.gd")
const Pixels = preload("res://game/minigames/arcade/arcade_pixels.gd")

const STAGE := Vector2i(96, 100)
## The hip pivot inside the stage; the shoes rest 19 texels below it.
const ROOT := Vector2(48, 74)
const FEET := 19.0
const POSES: Array[StringName] = [&"left", &"right", &"up", &"down"]
const MOVES := ["idle", "strike_left", "strike_right", "strike_up", "strike_down", "cue", "watch", "snicker", "gasp", "bow", "wave"]

const ROSE := Color("#e8607a")
const ROSE_DARK := Color("#a83a58")
const SILVER := Color("#c6d2e6")
const SILVER_DARK := Color("#7f8cab")
const GLINT := Color("#f6fbff")
const FACE := Color("#fbf0e2")
const MASK := Color("#b4c3df")
const RUFF := Color("#fff4e2")
const GOLD := Color("#e9b85c")
const INK := Color("#2a2140")
const CHEEK := Color("#f3a0a8")
const GLOVE := Color("#fff7ec")


static func build() -> Rig:
	var rig: Rig = Rig.new()
	rig.sway = 1.2
	rig.add_part("torso", _torso(), Vector2(8, 21))
	rig.add_part("leg_l", _leg(true), Vector2(3, 1), "torso", Vector2(-4, -1), -1)
	rig.add_part("leg_r", _leg(false), Vector2(3, 1), "torso", Vector2(4, -1), -1)
	rig.add_part("arm_l", _arm(true), Vector2(2, 2), "torso", Vector2(-8, -18), 1, {"smear": true, "drag": 0.2})
	rig.add_part("arm_r", _arm(false), Vector2(3, 2), "torso", Vector2(8, -18), 1, {"smear": true, "drag": 0.2})
	rig.add_part("head", [_head(0), _head(1), _head(2), _head(3)], Vector2(8, 17), "torso", Vector2(0, -20), 2, {"drag": 0.2})
	rig.add_part("cap", _cap(), Vector2(11, 10), "head", Vector2(0, -11), 3, {"drag": 0.7, "wobble": Vector2(4, 1.6)})
	_poses(rig)
	_moves(rig)
	return rig


static func _poses(rig: Rig) -> void:
	rig.add_pose("rest", {})
	rig.add_pose("sway", {"torso": {"rot": 2.0}, "head": {"rot": -4.0}, "arm_l": {"rot": 6.0}, "arm_r": {"rot": -6.0}})
	# Anticipation: gather in before every pose.
	rig.add_pose("wind", {"torso": {"squash": 0.14, "at": Vector2(0, 2)}, "head": {"at": Vector2(0, 1), "rot": 0.0}, "arm_l": {"rot": -25.0}, "arm_r": {"rot": 25.0},
		"leg_l": {"rot": 8.0}, "leg_r": {"rot": -8.0}})
	rig.add_pose("left", {"torso": {"rot": -9.0, "at": Vector2(-2, 0)}, "head": {"rot": -12.0}, "arm_l": {"rot": 105.0}, "arm_r": {"rot": 30.0},
		"leg_l": {"rot": 28.0}, "leg_r": {"rot": -4.0}})
	rig.add_pose("right", {"torso": {"rot": 9.0, "at": Vector2(2, 0)}, "head": {"rot": 12.0}, "arm_r": {"rot": -105.0}, "arm_l": {"rot": -30.0},
		"leg_r": {"rot": -28.0}, "leg_l": {"rot": 4.0}})
	rig.add_pose("up", {"torso": {"squash": -0.14, "at": Vector2(0, -4)}, "head": {"at": Vector2(0, -1), "frame": 0}, "arm_l": {"rot": 168.0}, "arm_r": {"rot": -168.0},
		"leg_l": {"rot": 4.0}, "leg_r": {"rot": -4.0}})
	rig.add_pose("down", {"torso": {"squash": 0.2, "at": Vector2(0, 6)}, "head": {"at": Vector2(0, 1), "frame": 3}, "arm_l": {"rot": 78.0}, "arm_r": {"rot": -78.0},
		"leg_l": {"rot": 52.0}, "leg_r": {"rot": -52.0}})
	# "Your turn!": a flick of the hand toward the traveller on the right.
	rig.add_pose("cue", {"torso": {"rot": 7.0}, "head": {"rot": 14.0, "frame": 3}, "arm_r": {"rot": -62.0}, "arm_l": {"rot": -24.0}, "leg_r": {"rot": -10.0}})
	rig.add_pose("watch", {"torso": {"rot": 3.0}, "head": {"rot": 10.0, "frame": 3}, "arm_l": {"rot": -18.0}, "arm_r": {"rot": 18.0}})
	# Hand over the mouth, shoulders shaking.
	rig.add_pose("snicker", {"torso": {"rot": -5.0, "squash": 0.07}, "head": {"rot": -12.0, "frame": 1}, "arm_l": {"rot": -142.0}, "arm_r": {"rot": 34.0}})
	rig.add_pose("snicker2", {"torso": {"rot": -2.0, "squash": -0.02}, "head": {"rot": -5.0, "frame": 1, "at": Vector2(0, -1)}, "arm_l": {"rot": -136.0}, "arm_r": {"rot": 28.0}})
	rig.add_pose("gasp", {"torso": {"squash": -0.12, "at": Vector2(0, -3)}, "head": {"frame": 2, "at": Vector2(0, -2), "scale": Vector2(1.08, 1.08)}, "arm_l": {"rot": 70.0}, "arm_r": {"rot": -70.0},
		"leg_l": {"rot": 10.0}, "leg_r": {"rot": -10.0}})
	rig.add_pose("bow", {"torso": {"squash": 0.12, "at": Vector2(0, 2)}, "head": {"at": Vector2(0, 5), "frame": 1}, "arm_l": {"rot": 42.0}, "arm_r": {"rot": -118.0}, "leg_r": {"rot": -16.0}})
	rig.add_pose("wave", {"torso": {"rot": 4.0}, "head": {"rot": 8.0, "frame": 0}, "arm_r": {"rot": -158.0}, "arm_l": {"rot": -16.0}})
	rig.add_pose("wave2", {"torso": {"rot": 2.0}, "head": {"rot": 4.0, "frame": 0}, "arm_r": {"rot": -128.0}, "arm_l": {"rot": -16.0}})


static func _moves(rig: Rig) -> void:
	rig.add_move("idle", [[0.0, "rest", "linear"], [1.1, "sway", "inout"], [2.2, "rest", "inout"]], true)
	for pose: StringName in POSES:
		# The pose lands 0.16 s in: wind up, snap with overshoot, hold, settle.
		var name := String(pose)
		rig.add_move("strike_" + name, [[0.0, "rest", "linear"], [0.08, "wind", "in"], [0.16, name, "back"], [0.42, name, "linear"], [0.56, "rest", "inout"]])
	rig.add_move("cue", [[0.0, "rest", "linear"], [0.1, "wind", "in"], [0.2, "cue", "back"], [0.5, "cue", "linear"], [0.7, "watch", "inout"]])
	rig.add_move("watch", [[0.0, "watch", "linear"], [0.6, "watch", "linear"]])
	rig.add_move("snicker", [[0.0, "watch", "linear"], [0.1, "snicker", "out"], [0.22, "snicker2", "inout"], [0.34, "snicker", "inout"], [0.46, "snicker2", "inout"],
		[0.58, "snicker", "inout"], [0.9, "watch", "inout"]])
	rig.add_move("gasp", [[0.0, "watch", "linear"], [0.1, "gasp", "out"], [0.6, "gasp", "linear"], [0.95, "watch", "back"]])
	rig.add_move("bow", [[0.0, "rest", "linear"], [0.5, "bow", "inout"], [1.5, "bow", "linear"], [2.0, "rest", "inout"]], true)
	rig.add_move("wave", [[0.0, "rest", "linear"], [0.2, "wave", "out"], [0.45, "wave2", "inout"], [0.7, "wave", "inout"], [0.95, "wave2", "inout"], [1.2, "wave", "inout"]], true)


# --- Parts ------------------------------------------------------------------

## The leotard's diamonds: rose on the left half, mirror-silver on the right,
## each diamond lit at its top-left; the silver half catches a glint line.
static func diamond(x: int, y: int, left: bool, offset: Vector2) -> Color:
	var u := posmod(x + y, 6)
	var v := posmod(x - y + 60, 6)
	var dark := (int((x + y) / 6.0) + int((x - y + 60) / 6.0)) % 2 == 0
	var base := (ROSE_DARK if dark else ROSE) if left else (SILVER_DARK if dark else SILVER)
	if not left and posmod(x * 2 + y, 11) == 0:
		base = GLINT
	elif u == 0 or v == 0:
		base = base.lightened(0.12)
	return Pixels.rounded(base, offset)


static func _torso() -> Texture2D:
	return Pixels.bake("shuangshuang|torso", Vector2i(17, 23), func(x: int, y: int) -> Color:
		var dx := x + 0.5 - 8.5
		# Shoulders, a nipped waist, flared hips.
		var half := 7.5 - 2.6 * sin(clampf((y - 2.0) / 16.0, 0.0, 1.0) * PI * 0.9) + (1.2 if y > 18 else 0.0)
		if absf(dx) > half or y < 1:
			return Pixels.CLEAR
		if y == 1 and absf(dx) > half - 1.5:
			return Pixels.CLEAR
		# A gold belt with a buckle.
		if y == 15 or y == 16:
			return GOLD.lightened(0.25) if absf(dx) < 1.2 else Pixels.rounded(GOLD, Vector2(dx / half, 0.0))
		# A row of gold buttons down the seam.
		if absf(dx) < 0.6 and y % 4 == 2 and y < 15:
			return GOLD
		return diamond(x, y, dx < 0.0, Vector2(dx / half, (y - 11.0) / 12.0)))


## Tights in the half's colour and a curled pointed shoe.
static func _leg(left: bool) -> Texture2D:
	return Pixels.bake("shuangshuang|leg|%s" % left, Vector2i(7, 20), func(x: int, y: int) -> Color:
		var dx := x + 0.5 - 3.5
		if y >= 16:
			var toe := (-1.0 if left else 1.0) * (y - 15.0)
			if absf(dx - toe * 0.6) < 2.6 and y < 19:
				return Pixels.rounded(INK.lightened(0.15), Vector2(dx / 3.0, 0.0))
			if y == 16 and absf(dx + (-2.6 if left else 2.6)) < 0.8:
				return GOLD
			return Pixels.CLEAR
		if absf(dx) > 2.2 - y * 0.03:
			return Pixels.CLEAR
		var tone := ROSE if left else SILVER
		if y < 3:
			tone = tone.darkened(0.12)
		return Pixels.rounded(tone, Vector2(dx / 2.2, 0.0)))


## A slim sleeve in the half's colour, a ruffled cuff and a white glove.
static func _arm(left: bool) -> Texture2D:
	return Pixels.bake("shuangshuang|arm|%s" % left, Vector2i(5, 17), func(x: int, y: int) -> Color:
		var dx := x + 0.5 - 2.5
		if y >= 12:
			var hand := Vector2(dx / 2.3, (y - 14.0) / 2.6)
			return Pixels.rounded(GLOVE, hand) if hand.length_squared() <= 1.0 else Pixels.CLEAR
		if y == 11:
			return RUFF if x % 2 == 0 else RUFF.darkened(0.12)
		if absf(dx) > 1.9:
			return Pixels.CLEAR
		return diamond(x + (0 if left else 3), y, left, Vector2(dx / 1.9, 0.0)))


## The head: a ruff, a pierrot face, a silver half mask over the right eye.
## 0 smile, 1 snicker (eyes squeezed, wide grin), 2 gasp, 3 smug.
static func _head(kind: int) -> Texture2D:
	return Pixels.bake("shuangshuang|head|%d" % kind, Vector2i(17, 18), func(x: int, y: int) -> Color:
		var dx := x + 0.5 - 8.5
		# The ruff: scalloped, under the chin.
		if y >= 13:
			var scallop := 1.0 + 0.8 * absf(sin(dx * 1.1))
			if absf(dx) < 8.0 - (y - 13.0) * 0.6 and y < 13.0 + scallop + 2.0:
				return RUFF.darkened(0.14 * float(posmod(x, 3) == 0))
			return Pixels.CLEAR
		var face := Vector2(dx / 6.6, (y + 0.5 - 7.0) / 6.8)
		if face.length_squared() > 1.0:
			return Pixels.CLEAR
		var tone := FACE
		# The silver half mask around the right eye, with a glint.
		if dx > 0.5 and y >= 3 and y <= 8 and absf(dx - 3.6) < 3.0:
			tone = MASK if not (x == 12 and y == 4) else GLINT
		var mouth := Vector2(dx, y + 0.5 - 10.5)
		for side: float in [-1.0, 1.0]:
			var eye := Vector2(dx - side * 2.8, y + 0.5 - 6.0)
			match kind:
				1:
					if absf(eye.y + 0.5 - absf(eye.x) * 0.5) < 0.6 and absf(eye.x) < 1.6:
						return INK
				2:
					if eye.length() < 1.6:
						return INK if eye.length() < 0.9 else GLINT
				3:
					if (side < 0.0 and absf(eye.y) < 0.6 and absf(eye.x) < 1.4) or (side > 0.0 and eye.length() < 1.1):
						return INK
				_:
					if eye.length() < 1.1:
						return INK
		# A painted tear under the left eye: the pierrot's mark.
		if x == 5 and (y == 8 or y == 9):
			return Color("#5a7ab8")
		match kind:
			1:
				if absf(mouth.y - 0.3) < 1.0 and absf(mouth.x) < 3.2 - absf(mouth.y):
					return RUFF if mouth.y < 0.0 else ROSE_DARK
			2:
				if Vector2(mouth.x / 1.4, mouth.y / 1.6).length() < 1.0:
					return ROSE_DARK.darkened(0.3)
			3:
				if absf(mouth.y + mouth.x * 0.25) < 0.6 and absf(mouth.x) < 2.4:
					return ROSE_DARK
			_:
				if absf(mouth.y + 0.5 - absf(mouth.x) * 0.35) < 0.6 and absf(mouth.x) < 2.6:
					return ROSE_DARK
		if absf(dx) > 3.6 and absf(dx) < 5.2 and y >= 8 and y <= 9 and kind != 2:
			tone = tone.lerp(CHEEK, 0.6)
		return Pixels.rounded(tone, face * 0.5))


## The two-pointed cap: a rose point curling left, a silver point curling
## right, a gold bell on each tip and a gold band.
static func _cap() -> Texture2D:
	return Pixels.bake("shuangshuang|cap", Vector2i(23, 12), func(x: int, y: int) -> Color:
		var dx := x + 0.5 - 11.5
		if y >= 9:
			return Pixels.rounded(GOLD, Vector2(dx / 8.0, 0.0)) if absf(dx) < 7.5 else Pixels.CLEAR
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(side * 9.5, 2.0)
			if Vector2(dx - tip.x, y + 0.5 - tip.y).length() < 1.6:
				return GOLD.lightened(0.25) if y < 2 else GOLD
			# Each point: a curve from the band up to its tip.
			var along := clampf((side * dx) / 9.5, 0.0, 1.0)
			var centre_y := 8.0 - 6.0 * sin(along * PI * 0.62)
			var width := 3.4 * (1.0 - along) + 0.6
			if side * dx >= -0.5 and absf(y + 0.5 - centre_y) < width:
				var base := ROSE if side < 0.0 else SILVER
				return Pixels.rounded(base, Vector2(0.0, (y + 0.5 - centre_y) / width))
		return Pixels.CLEAR)
