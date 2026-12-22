extends "res://game/combat/combat_rules.gd"
## Circus: a mirror steps out as a copy of someone. Hitting the copy sets off
## its shards; the camera shows which one it is and breaks it for free.

const EVERY := 520
const MOST := 2
const LIFE := 480

var _wait := 200


func lesson() -> String:
	return "多出來的都是鏡子，拍一張就知道是哪個。"


func step() -> void:
	_wait -= 1
	if _wait > 0: return
	_wait = EVERY
	var real: Array = model.foes.filter(func(foe: Actor) -> bool: return foe.threatening() and not foe.fake)
	var fakes: int = model.foes.size() - real.size()
	if real.is_empty() or fakes >= MOST or real.size() + fakes >= 5: return
	var pick: Actor = real[int(model.rand() * real.size()) % real.size()]
	if pick.boss(): return
	var side := -signf(pick.pos.x - model.hero.pos.x + 0.001)
	var copy: Actor = model.add_foe(pick.kind, Vector3(model.hero.pos.x + side * 2.8, 0, -pick.pos.z), true)
	copy.fake_life = LIFE
	model.say("doubles", Vector3(model.hero.pos.x + side * 2.8, 0, -pick.pos.z), {"id": pick.id})


## The flash empties every mirror it reaches; nothing goes off.
func flashed(at: Vector3, facing: int) -> void:
	for foe: Actor in model.foes:
		if not foe.fake or foe.state == State.GONE: continue
		var away := (foe.pos.x - at.x) * facing
		if away < -0.8 or away > 6.0: continue
		foe.set_state(State.GONE)
		model.say("double_shatter", foe.pos, {"id": foe.id})
