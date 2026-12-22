extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/slipper_seek_view.gd")
const START := 290.0
const END := 1110.0
var reach := START
var slipper := 0.0
var trap := 0.0
var extending := false
var caught := false
var fleeing := false
var _rest := 0.0
var _origin := 0.0
var _trap_center := 0.0
var _wave := 0.0
var _escape := 0.0
var _rang := false


func _init() -> void:
	verb = "把夾子伸進床底，夾回兔子拖鞋"
	hint = [["按住空白鍵", "伸夾子"], ["放開", "夾回來"]]
	round_seconds = 40.0
	thresholds = [50, 140, 230]
	verdicts = [
		"拖鞋夾住你，現在換你在床底。",
		"有湊到一雙，押金少了一張。",
		"錢都還在，拖鞋一直掙扎。",
		"整層樓的押金都在你手上。",
	]
	variants = [{"id":"sleep", "label":"拖鞋會慢慢走", "sway":42.0}, {"id":"hop", "label":"拖鞋會逃跑", "sway":68.0}]
	view_script = View


func _start() -> void:
	_rest = 0.0
	_set_pair()


func _set_pair() -> void:
	reach = START
	extending = false
	caught = false
	_rang = false
	fleeing = heat() >= 0.45 and rng.randf() < 0.7
	_escape = 0.0
	_wave = rng.randf_range(0.0, TAU)
	var near_side := rng.randf() < 0.5
	_origin = rng.randf_range(485.0, 630.0) if near_side else rng.randf_range(852.0, 960.0)
	_trap_center = 904.0 if near_side else 550.0
	_targets(0.0)


func _warm_up(_delta: float) -> void:
	extending = clock < 1.2
	caught = not extending
	var k := smoothstep(0.25, 1.2, clock) - smoothstep(1.2, 2.05, clock)
	reach = lerpf(START, slipper, k)


func _advance(delta: float) -> void:
	if _rest > 0.0:
		_rest = maxf(0.0, _rest - delta)
		if _rest == 0.0:
			_set_pair()
		return
	if caught:
		reach = move_toward(reach, START, delta * 920.0)
		if reach == START:
			reward(10 + (5 if fleeing else 0), "跑不掉！" if fleeing else "找到了！", 78)
			_rest = 0.32
		return
	_targets(delta)
	if extending:
		reach = minf(END, reach + pace(354.0 + 184.0 * heat()) * delta)
		if not _rang and absf(slipper - reach) <= 48.0:
			_rang = true
			sound(84)


func _targets(delta: float) -> void:
	_wave += delta * pace(1.0 + 1.8 * heat())
	if fleeing and extending and reach + 138.0 >= slipper:
		_escape = minf(78.0, _escape + delta * pace(132.0))
	slipper = _origin + sin(_wave) * float(variant.sway) + _escape
	trap = _trap_center + cos(_wave * 1.46) * 64.0


func _push(button: StringName) -> void:
	if button == &"action" and not caught and _rest == 0.0:
		extending = true
		sound(62)


func _lift(button: StringName) -> void:
	if button != &"action" or not extending:
		return
	extending = false
	if absf(reach - trap) < 60.0:
		stumble("喀嚓！夾到貓了！")
	elif absf(reach - slipper) <= window(52.0):
		caught = true
		sound(72)
	else:
		stumble("這雙有長鬍鬚！")


func _resume_play() -> void:
	_set_pair()


func _picture(into: Dictionary) -> void:
	into.reach = reach
	into.shoe = reach if caught else slipper
	into.trap = trap
	into.fleeing = fleeing and not caught
	into.caught = caught
	into.lined_up = extending and absf(reach - slipper) <= window(52.0) and absf(reach - trap) >= 60.0
