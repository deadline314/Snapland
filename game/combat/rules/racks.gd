extends "res://game/combat/combat_rules.gd"
## Under the theatre: the film racks let go, one row at a time. Everybody in
## that row is under them.

const EVERY := 400
const WARN := 80

var _wait := 220


func lesson() -> String:
	return "底片架會一排一排倒下來，記得換一排站。"


func step() -> void:
	_wait -= 1
	if _wait > 0: return
	_wait = EVERY
	# Aimed at the row the player likes, so nobody camps in one.
	var row := clampi(int((model.hero.pos.z / model.half.y + 1.0) * 1.5), 0, 2)
	model.add_zone({"shape": "row", "row": row, "active": 8, "damage": 15, "push": 5.0, "hits_all": true, "kind": "rack"}, Vector3.ZERO, Vector2.RIGHT, WARN, -7, true)
