extends "res://game/combat/combat_rules.gd"
## Candy works: a heavy blow beside a vat, or a body thrown into it, tips it.
## The syrup holds everyone, and whoever is stuck cannot brace.

const REACH := 1.35
const POOL := 2.1
const FLOWS := 430
const REFILLS := 560

var _clocks: Array[int] = [0, 0]


func lesson() -> String:
	return "用重擊打翻糖缸，誰被黏住都會變慢。"


func begin() -> void:
	for x: float in [-4.7, 4.7]:
		_prop("vat", Vector3(x, 0, -1.75), REACH).state = 1.0
		_prop("puddle", Vector3(x * 0.82, 0, -0.35), POOL)


func step() -> void:
	for index in range(2):
		if _clocks[index] <= 0:
			for foe: Actor in model.foes:
				if foe.state in [State.AIR, State.HURT] and absf(foe.vel.x) > 4.0 and _near(foe.pos, props[index * 2].pos, REACH): _tip(index)
			continue
		_clocks[index] -= 1
		var age := FLOWS + REFILLS - _clocks[index]
		var pool := props[index * 2 + 1]
		pool.state = clampf(age / 22.0, 0.0, 1.0) * clampf((FLOWS - age) / 50.0, 0.0, 1.0)
		pool.radius = POOL * (0.4 + 0.6 * clampf(age / 40.0, 0.0, 1.0))
		# 1 standing and full, 0 lying on its side.
		props[index * 2].state = 0.0 if _clocks[index] > 60 else 1.0 - _clocks[index] / 60.0


func hero_blow(at: Vector3, radius: float) -> void:
	for index in range(2):
		if _clocks[index] <= 0 and _near(at, props[index * 2].pos, radius + REACH * 0.7): _tip(index)


func _tip(index: int) -> void:
	_clocks[index] = FLOWS + REFILLS
	model.say("vat", props[index * 2].pos, {"dir": 1 if index == 0 else -1})


func stuck(at: Vector3, height: float) -> bool:
	if height > 0.25: return false
	for index in [1, 3]:
		if float(props[index].state) > 0.4 and _near(at, props[index].pos, props[index].radius): return true
	return false


func hero_pace() -> float:
	return 0.45 if stuck(model.hero.pos, model.hero.pos.y) else 1.0


func foe_pace(foe: Actor) -> float:
	return 0.4 if stuck(foe.pos, foe.pos.y - foe.hover()) else 1.0


func hero_damage(foe: Actor) -> float:
	return 1.3 if stuck(foe.pos, foe.pos.y - foe.hover()) else 1.0
