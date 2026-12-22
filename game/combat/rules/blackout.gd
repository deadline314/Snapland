extends "res://game/combat/combat_rules.gd"
## Hotel: the lights go at fixed hours. In the dark they lose you and your blows
## land deeper; only their lamps and the red floor lines show. A flash lights
## the corridor for a second.

const LIT := 560
const DARK := 270
const GLIMPSE := 70

var dark := false
var _clock := 0
var _glimpse := 0


func lesson() -> String:
	return "燈過一陣子就會熄掉，暗的時候你打人比較痛。"


func step() -> void:
	_clock += 1
	_glimpse = maxi(0, _glimpse - 1)
	var was := dark
	dark = _clock % (LIT + DARK) >= LIT
	if dark != was: model.say("house_dark" if dark else "lights_on", model.hero.pos)


func house_level() -> float:
	if not dark: return 1.0
	return 0.1 + 0.75 * minf(1.0, _glimpse / 24.0)


func flashed(_at: Vector3, _facing: int) -> void:
	_glimpse = GLIMPSE


func foe_pace(_foe: Actor) -> float:
	return 0.6 if dark else 1.0


func hero_damage(_foe: Actor) -> float:
	return 1.4 if dark else 1.0


func hud_line() -> String:
	return "熄燈" if dark else "%d 秒後熄燈" % ceili((LIT - _clock % (LIT + DARK)) / 60.0)
