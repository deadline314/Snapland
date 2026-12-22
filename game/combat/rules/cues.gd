extends "res://game/combat/combat_rules.gd"
## Studio: the booth calls a shot. Do it in time and the take is good: film and
## power. Miss it and a lamp comes down where you stand.

const WORDS := {"dodge": "閃一次", "shutter": "拍一張", "launcher": "把人挑起來", "charge": "蓄力打一下"}
const EVERY := 560
const TIME := 260

var want := ""
var _wait := 170
var _before := 0


func lesson() -> String:
	return "導播喊什麼你就做什麼，每次有四秒。"


func step() -> void:
	# The director brings his own demands.
	for foe: Actor in model.foes:
		if foe.boss(): return
	_wait -= 1
	if want.is_empty():
		if _wait > 0: return
		var list := WORDS.keys()
		want = list[int(model.rand() * list.size()) % list.size()]
		_before = int(model.verbs.get(want, 0))
		_wait = TIME
		model.say("cue", model.hero.pos, {"want": want, "text": WORDS[want]})
		return
	if int(model.verbs.get(want, 0)) > _before:
		want = ""
		_wait = EVERY
		model._gain_exposure(1)
		model._gain_power(20.0)
		for foe: Actor in model.foes:
			if foe.threatening(): foe.poise = maxf(1.0, foe.poise - 18.0)
		model.say("cue_done", model.hero.pos)
	elif _wait <= 0:
		want = ""
		_wait = EVERY
		model.say("cue_missed", model.hero.pos)
		model.add_zone({"shape": "circle", "radius": 1.5, "active": 7, "damage": 14, "push": 6.0, "kind": "lamp", "hits_all": true}, model.hero.pos, Vector2.RIGHT, 46, -7, true)


func hud_line() -> String:
	return "" if want.is_empty() else "%s　%d" % [WORDS[want], ceili(_wait / 60.0)]
