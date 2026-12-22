extends "res://game/combat/combat_rules.gd"
## Toy works: the belt carries everyone, and two presses come down in turn.
## They crush whoever is under them; machines take twice as much.

const SPEED := 1.05
const TURN := 720
const EVERY := 230
const WARN := 74
const LANE := 0.95
const REACH := 1.2

var _way := 1.0
var _next := 0
var _wait := 200


func lesson() -> String:
	return "輸送帶會把人送走，壓床誰都會壓。"


func begin() -> void:
	_prop("belt", Vector3.ZERO, LANE).state = 1.0
	for x: float in [-3.3, 3.3]: _prop("press", Vector3(x, 0, 0), REACH)


func step() -> void:
	if model.tick % TURN == TURN - 1:
		_way = -_way
		model.say("belt_turn", Vector3.ZERO)
	props[0].state = _way
	_carry(model.hero, model.hero.state in [State.FREE, State.CHARGE, State.HURT, State.DOWN])
	for foe: Actor in model.foes: _carry(foe, foe.state in [State.FREE, State.HURT, State.STAGGER, State.DOWN, State.FROZEN] and foe.hover() <= 0.0)
	for index in [1, 2]: props[index].state = maxf(0.0, float(props[index].state) - 1.0 / 34.0)
	_wait -= 1
	if _wait == WARN:
		model.add_zone({"shape": "circle", "radius": REACH, "active": 6, "damage": 17, "push": 5.0, "hits_all": true, "kind": "press"}, props[1 + _next].pos, Vector2.RIGHT, WARN, -7, true)
	props[1 + _next].hot = clampf(1.0 - float(_wait) / WARN, 0.0, 1.0)
	if _wait <= 0:
		props[1 + _next].state = 1.0
		props[1 + _next].hot = 0.0
		_next = 1 - _next
		_wait = EVERY


func _carry(actor: Actor, standing: bool) -> void:
	if standing and actor.pos.y < 0.1 and absf(actor.pos.z) < LANE: actor.pos.x += _way * SPEED / 60.0
