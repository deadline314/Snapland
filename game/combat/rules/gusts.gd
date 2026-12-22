extends "res://game/combat/combat_rules.gd"
## Sky park: the wind picks a side. It bends shots and carries whatever is in
## the air, so a launch with the wind ends in the railing.

const EVERY := 430
const NOTICE := 55
const FORCE := 13.0
const DRIFT := 0.55

var way := 1.0
var _clock := 0


func lesson() -> String:
	return "順著風把人挑起來，他會撞上護欄。"


func begin() -> void:
	_prop("wind", Vector3.ZERO, 1.0).state = way


func step() -> void:
	_clock += 1
	var left := EVERY - _clock % EVERY
	if left == NOTICE: _tell("風要換方向了", model.hero.pos)
	if left == EVERY:
		way = -way
		model.say("gust", model.hero.pos, {"dir": int(way)})
	# The gust dies before it turns.
	props[0].state = way * (1.0 if left > NOTICE else float(left) / NOTICE)
	for foe: Actor in model.foes:
		if foe.hover() > 0.0 and foe.state == State.FREE: foe.pos.x += float(props[0].state) * DRIFT / 60.0


func wind() -> Vector3:
	return Vector3(float(props[0].state) * FORCE, 0, 0)


func hud_line() -> String:
	return "風　→" if way > 0.0 else "風　←"
