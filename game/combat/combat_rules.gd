extends RefCounted
## The one thing each district's arena does differently. A rule is a named set
## of answers to the model's questions; the base answers change nothing, so an
## arena without a rule costs nothing.

const Actor = preload("res://game/combat/combat_actor.gd")
const State = Actor.State

## rule id -> script. An encounter names one in its "rule" column.
const RULES := {
	"searchlight": preload("res://game/combat/rules/searchlight.gd"), "vats": preload("res://game/combat/rules/vats.gd"),
	"odds": preload("res://game/combat/rules/odds.gd"), "mirrors": preload("res://game/combat/rules/mirrors.gd"),
	"presses": preload("res://game/combat/rules/presses.gd"), "flowers": preload("res://game/combat/rules/flowers.gd"),
	"blackout": preload("res://game/combat/rules/blackout.gd"), "gusts": preload("res://game/combat/rules/gusts.gd"),
	"cues": preload("res://game/combat/rules/cues.gd"), "racks": preload("res://game/combat/rules/racks.gd"),
}

var model: Object
var id := ""
## What the stage draws: {"kind", "pos", "radius", "state" 0..1, "hot" 0..1}.
## Filled once in begin(); the rule moves the entries, never adds or removes any.
var props: Array[Dictionary] = []


## The encounter's rule, or the plain one when it names none.
static func of(owner: Object, rule_id: String) -> RefCounted:
	var made: RefCounted = (RULES[rule_id] as GDScript).new() if RULES.has(rule_id) else load("res://game/combat/combat_rules.gd").new()
	made.model = owner
	made.id = rule_id
	return made


## After hero and first wave are standing.
func begin() -> void:
	pass


## One line that teaches the arena, at most 24 characters. "" says nothing.
func lesson() -> String:
	return ""


func _prop(kind: String, at: Vector3, radius: float) -> Dictionary:
	var made := {"kind": kind, "pos": at, "radius": radius, "state": 0.0, "hot": 0.0}
	props.append(made)
	return made


func _tell(text: String, at := Vector3.ZERO) -> void:
	model.say("rule", at, {"text": text})


static func _near(a: Vector3, b: Vector3, radius: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length_squared() < radius * radius


func step() -> void:
	pass


func wind() -> Vector3:
	return Vector3.ZERO


func hero_pace() -> float:
	return 1.0


func foe_pace(_foe: Actor) -> float:
	return 1.0


func hero_damage(_foe: Actor) -> float:
	return 1.0


## A heavy blow landed on the ground around `at`.
func hero_blow(_at: Vector3, _radius: float) -> void:
	pass


## The camera flash went off.
func flashed(_at: Vector3, _facing: int) -> void:
	pass


func hero_hurt() -> void:
	pass


func reward_scale() -> float:
	return 1.0


## 1 = the arena's normal light, 0 = lights out.
func house_level() -> float:
	return 1.0


## One short readout for the HUD, or "".
func hud_line() -> String:
	return ""
