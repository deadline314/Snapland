extends RefCounted
## The loops shown at the refit bench: short tapes of button presses played into
## a practice fight with the refit fitted. Also builds the practice room itself.
##
## A step is [tick, what, ...]:
##   "light" / "heavy" / "dodge" / "shutter"   press
##   "stick", x, y          push the stick        "hold", bool   hold heavy
##   "attack", foe, id      a foe swings          "shot", x, z   something flies in
##   "stagger", foe         loses balance         "face", way    turn the hero
##   "combo", n / "hp", n   start mid-fight
## proof: the event that has to happen in the loop; the test looks for it.

const Modules = preload("res://game/combat/data/modules.gd")
const State = preload("res://game/combat/combat_actor.gd").State
const TAPES := {
	"sweep": {"foes": [["dummy", 0.0, 0.1], ["dummy", -2.7, -0.2], ["dummy", -1.2, 1.1]], "hero": -1.3, "length": 130, "steps": [[20, "light"], [34, "light"], [48, "light"]], "proof": "hits:3"},
	"rechase": {"foes": [["dummy", 0.0, 0.0]], "hero": -1.3, "length": 230, "steps": [[14, "light"], [26, "light"], [38, "heavy"], [62, "light"], [82, "light"], [98, "light"], [116, "heavy"], [146, "light"], [164, "light"], [180, "light"]], "proof": "bounce"},
	"batter": {"foes": [["balloon", 3.4, 0.0]], "hero": -2.0, "length": 190, "steps": [[10, "heavy"], [10, "hold", true], [30, "shot", 3.2, 0.0], [68, "hold", false], [100, "heavy"], [100, "hold", true], [112, "shot", 3.2, 0.0], [136, "hold", false]], "proof": "shot_turned"},
	"scrapburst": {"foes": [["dummy", 0.0, 0.0], ["dummy", 1.8, 0.7], ["dummy", 1.6, -1.0]], "hero": -1.6, "length": 180, "steps": [[4, "stagger", 0], [24, "heavy"]], "proof": "scrapburst"},
	"tempo": {"foes": [["porter", 0.2, 0.0]], "hero": -1.2, "length": 200, "steps": [[4, "combo", 15], [14, "light"], [24, "light"], [34, "light"], [54, "light"], [64, "light"], [74, "light"], [94, "light"], [104, "light"], [114, "light"], [134, "light"], [144, "light"], [154, "light"]], "proof": "hits:9"},
	"powercut": {"foes": [["usher", 1.2, 0.2], ["usher", 2.8, -0.9], ["sweeper", -3.2, 0.6]], "hero": -0.8, "length": 210, "power": 100, "steps": [[30, "light"], [31, "heavy"], [100, "heavy"]], "proof": "ultimate"},
	"twostep": {"foes": [["dummy", 0.4, 0.0]], "hero": -2.8, "length": 170, "steps": [[18, "stick", 1, -0.5], [22, "dodge"], [32, "dodge"], [56, "stick", 0, 0], [58, "light"], [72, "light"], [84, "light"]], "proof": "dodge:2"},
	"afterimage": {"foes": [["usher", 0.2, 0.0]], "hero": -1.5, "length": 200, "steps": [[14, "attack", 0, "usher_snip"], [30, "stick", 1, 0], [38, "dodge"], [58, "stick", 0, 0], [66, "light"], [80, "light"], [94, "light"]], "proof": "decoy"},
	"counter": {"foes": [["usher", 0.6, 0.0]], "hero": -1.0, "length": 230, "steps": [[10, "attack", 0, "usher_snip"], [36, "stick", 1, 0.3], [0, "perfect", 0], [60, "stick", 0, 0], [74, "light"], [104, "heavy"]], "proof": "stagger"},
	"slipstream": {"foes": [["dummy", -0.4, 0.0], ["dummy", 2.8, 0.3]], "hero": -3.2, "length": 170, "steps": [[14, "stick", 1, 0], [16, "dodge"], [21, "light"], [44, "dodge"], [49, "light"], [74, "stick", -1, 0], [78, "dodge"], [83, "light"], [106, "stick", 0, 0]], "proof": "dodge:3"},
	"wallkick": {"foes": [["dummy", 6.6, 0.0], ["dummy", 5.6, 0.7]], "hero": 7.7, "length": 150, "steps": [[20, "stick", 1, 0], [24, "dodge"], [40, "stick", 0, 0]], "proof": "wall_kick"},
	"lightless": {"foes": [["usher", 1.4, 0.2], ["usher", 3.0, -0.8]], "hero": -1.0, "length": 260, "power": 100, "steps": [[20, "light"], [21, "heavy"], [90, "light"], [104, "light"], [118, "light"], [150, "light"], [164, "light"], [178, "heavy"]], "proof": "ultimate"},
	"spread": {"foes": [["usher", 0.8, 0.0], ["usher", 1.8, 1.1], ["usher", 2.1, -1.1]], "hero": -1.0, "length": 200, "steps": [[10, "attack", 0, "usher_snip"], [16, "attack", 1, "usher_snip"], [16, "attack", 2, "usher_snip"], [0, "snap", 0], [90, "light"], [104, "light"], [118, "light"]], "proof": "frozen:3"},
	"latent": {"foes": [["usher", 0.4, 0.0]], "hero": -1.0, "length": 220, "steps": [[10, "attack", 0, "usher_snip"], [0, "snap", 0], [62, "light"], [76, "light"], [90, "light"], [110, "light"]], "proof": "latent_burst"},
	"return": {"foes": [["balloon", 3.2, 0.0], ["balloon", 4.4, 1.0]], "hero": -2.4, "length": 170, "steps": [[14, "shot", 3.0, 0.0], [22, "shot", 4.2, 0.6], [42, "shutter"], [84, "shot", 3.0, 0.0], [112, "shutter"]], "proof": "shot_turned"},
	"fixative": {"foes": [["usher", 0.0, 0.0]], "hero": -1.6, "length": 170, "steps": [[1, "hp", 40], [6, "stagger", 0], [30, "shutter"]], "proof": "heal"},
	"longroll": {"foes": [["usher", 0.8, 0.0]], "hero": -1.0, "length": 220, "steps": [[16, "shutter"], [58, "shutter"], [100, "shutter"], [142, "shutter"], [184, "shutter"]], "proof": "shutter:5"},
	"allflash": {"foes": [["usher", 1.0, 0.2], ["sweeper", 2.8, -0.9], ["usher", -2.8, 0.7]], "hero": -0.9, "length": 230, "power": 100, "steps": [[10, "attack", 0, "usher_snip"], [24, "light"], [25, "heavy"], [84, "light"], [98, "light"], [112, "light"]], "proof": "frozen:3"},
}
## Who is in the practice room when the player takes the pad. They swing but do no harm.
const SPARRING := {"blade": ["dummy", "usher"], "shadow": ["usher", "dummy"], "lens": ["usher", "balloon"]}
const SHOT := {"shot": "flash", "speed": 6.0, "radius": 0.25, "damage": 6.0, "push": 2.0}

var id := ""
## A new take starts after this tick.
var length := 0
var _next := 0
var _steps: Array = []


## The room for a loop. Give it to CombatSession.prepare with modules [id].
static func room(module: String) -> Dictionary:
	var tape: Dictionary = TAPES[module]
	return {"id": "demo", "arena": "road", "practice": true, "power": float(tape.get("power", 0)), "waves": [tape.foes.map(func(row: Array) -> String: return row[0])]}


## The same room for the player: opponents fight back without hurting.
static func gym(module: String) -> Dictionary:
	return {"id": "gym", "arena": "road", "practice": true, "spar": true, "power": 100.0, "waves": [SPARRING[Modules.TABLE[module].line]]}


func _init(module: String) -> void:
	id = module
	length = int(TAPES[module].length)
	_steps = TAPES[module].steps.filter(func(step: Array) -> bool: return int(step[0]) > 0)
	_steps.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))


func finished(model: Object) -> bool:
	return model.tick >= length


## Called before every simulation step.
func act(model: Object) -> void:
	var tape: Dictionary = TAPES[id]
	if model.tick == 0: _place(model, tape)
	_react(model, tape)
	while _next < _steps.size() and int(_steps[_next][0]) <= model.tick:
		_do(model, _steps[_next])
		_next += 1


func _place(model: Object, tape: Dictionary) -> void:
	_next = 0
	model.stick = Vector2.ZERO
	model.heavy_held = false
	model.hero.pos = Vector3(float(tape.hero), 0, 0)
	model.hero.last = model.hero.pos
	for index in range(mini(model.foes.size(), tape.foes.size())):
		var foe: Object = model.foes[index]
		foe.pos = Vector3(float(tape.foes[index][1]), foe.hover(), float(tape.foes[index][2]))
		foe.last = foe.pos
		foe.facing = -1 if foe.pos.x > model.hero.pos.x else 1


## Two steps depend on the opponent's clock, not the tape's: the last instant
## before the blow, for the perfect dodge and the perfect exposure.
func _react(model: Object, tape: Dictionary) -> void:
	for step: Array in tape.steps:
		if int(step[0]) > 0 or int(step[2]) >= model.foes.size(): continue
		var foe: Object = model.foes[int(step[2])]
		if foe.state != State.WARN: continue
		if str(step[1]) == "snap" and foe.warn_left() == 7: model.press("shutter")
		elif str(step[1]) == "perfect" and foe.warn_left() == 2: model.press("dodge")


func _do(model: Object, step: Array) -> void:
	match str(step[1]):
		"light", "heavy", "dodge", "shutter": model.press(str(step[1]))
		"stick": model.stick = Vector2(float(step[2]), float(step[3]))
		"hold": model.heavy_held = bool(step[2])
		"attack": if int(step[2]) < model.foes.size(): model._brain.begin(model.foes[int(step[2])], str(step[3]))
		"stagger": if int(step[2]) < model.foes.size(): model._break_poise(model.foes[int(step[2])], 1)
		"shot": model.add_shot(SHOT, Vector3(float(step[2]), 1.1, float(step[3])), Vector2(-1, 0), -1)
		"face": model.hero.facing = int(step[2])
		"combo":
			model.combo = int(step[2])
			model.combo_ticks = 200
		"hp": model.hero.hp = float(step[2])
