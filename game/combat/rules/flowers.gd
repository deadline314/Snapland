extends "res://game/combat/combat_rules.gd"
## Greenhouse: the flowers are light-hungry. A flash beside one opens it; the
## breath stuns machines and closes the hero's cuts.

const REACH := 2.3
const OPEN := 200
const CLOSED := 620

var _clocks: Array[int] = [0, 0, 0]


func lesson() -> String:
	return "對著花按快門，花就會開。"


func begin() -> void:
	for at: Vector3 in [Vector3(-4.6, 0, -1.6), Vector3(0.6, 0, 1.75), Vector3(5.0, 0, -1.5)]: _prop("flower", at, REACH).hot = 1.0


func step() -> void:
	for index in range(props.size()):
		if _clocks[index] > 0: _clocks[index] -= 1
		var open := _clocks[index] > CLOSED
		props[index].state = move_toward(float(props[index].state), 1.0 if open else 0.0, 0.06)
		props[index].hot = 1.0 if _clocks[index] <= 0 else 0.0
		if not open: continue
		if model.tick % 20 == 0 and _near(model.hero.pos, props[index].pos, REACH): model.hero.hp = minf(model.hero.hp_max, model.hero.hp + 0.8)


func flashed(at: Vector3, facing: int) -> void:
	for index in range(props.size()):
		var away: float = (props[index].pos.x - at.x) * facing
		if _clocks[index] > 0 or away < -1.2 or away > 5.0: continue
		_clocks[index] = OPEN + CLOSED
		model.say("bloom", props[index].pos, {"radius": REACH})
		for foe: Actor in model.foes:
			if not foe.threatening() or foe.fake or not _near(foe.pos, props[index].pos, REACH + 0.4): continue
			foe.poise -= 60.0
			if foe.poise <= 0.0: model._break_poise(foe)
			elif not foe.sturdy(): model._flinch(foe, 40, 2.0, 1 if foe.pos.x > props[index].pos.x else -1)
