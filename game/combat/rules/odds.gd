extends "res://game/combat/combat_rules.gd"
## Night market: somebody is taking bets. Every ten blows without being touched
## raise the odds; one hit and the money is gone.

const STEP_HITS := 10
const RAISE := 0.25
const MOST := 3.0

var odds := 1.0
var _run := 0
var _last := 0


func lesson() -> String:
	return "連打十下都沒有被打到，賠率就會漲。"


func step() -> void:
	if model.combo > _last: _run += model.combo - _last
	_last = model.combo
	if _run >= STEP_HITS and odds < MOST:
		_run -= STEP_HITS
		odds = minf(MOST, odds + RAISE)
		_tell("賠率 %.2f" % odds, model.hero.pos)


func hero_hurt() -> void:
	if odds > 1.0: _tell("被莊家贏走了", model.hero.pos)
	odds = 1.0
	_run = 0


func reward_scale() -> float:
	return odds


func hud_line() -> String:
	return "賠率 ×%.2f" % odds
