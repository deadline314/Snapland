extends "res://game/combat/combat_rules.gd"
## Harbour: a searchlight walks the quay. Half a second in it calls a sweeper.
## Machines caught in it are blinded and take more.

const REACH := 1.55
const PATIENCE := 32
const REST := 660
const MOST_CALLED := 2

var _lit := 0
var _rest := 180
var _called := 0
var _light: Dictionary


func lesson() -> String:
	return "不要站在燈光裡。機器被照到會看不見。"


func begin() -> void:
	_light = _prop("spot", Vector3(3.5, 0, 0), REACH)
	_light.state = 1.0


func step() -> void:
	var t: float = model.tick / 60.0
	# Two uneven swings: readable from one second to the next, never a pattern to sit out.
	var pace := 0.62 if _rest <= 0 else 0.34
	_light.pos = Vector3(sin(t * pace + 0.9) * (model.half.x - 2.0), 0, sin(t * pace * 1.63) * (model.half.y - 0.6))
	if _rest > 0:
		_rest -= 1
		_light.hot = move_toward(float(_light.hot), 0.0, 0.01)
		return
	_lit = _lit + 1 if _near(model.hero.pos, _light.pos, REACH) else maxi(0, _lit - 2)
	_light.hot = clampf(float(_lit) / PATIENCE, 0.0, 1.0)
	if _lit < PATIENCE: return
	_lit = 0
	_rest = REST
	_light.hot = 1.0
	if _called >= MOST_CALLED or model.foes.size() >= 4: return
	_called += 1
	var side := -1.0 if model.hero.pos.x > 0.0 else 1.0
	model.add_foe("sweeper", Vector3(side * (model.half.x - 0.6), 0, 0))
	_tell("你被照到了，清場機要來了。", model.hero.pos)


func hero_damage(foe: Actor) -> float:
	return 1.35 if _near(foe.pos, _light.pos, REACH) else 1.0


func hud_line() -> String:
	return "燈正在找人" if _rest <= 0 else "警報中"
