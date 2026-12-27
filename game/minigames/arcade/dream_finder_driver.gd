extends "res://game/minigames/arcade/curtain_driver.gd"
## Hold the camera up to see the dream. Releasing locks what was actually
## under the finder. A second tap develops that plate before the lamp fades.
const VIEW = preload("res://game/minigames/arcade/dream_finder_view.gd")
const ROOMS := [0, 2, 1, 0, 2, 1]
var section := "dark"
var since := 0.0
var length := 0.0
var cursor := 1
var target := 0
var start := 0
var taken := 0
var _combo := 0
var _mirrored := false
var _clearing := false


func _init() -> void:
	verb = "按住去找星星枕頭，放開以後再按一下就拍！"
	hint = [["空白 / A", "按住看，放開再按一下拍"], ["← →", "選窗戶"]]
	participation_buttons = [&"action", &"left", &"right"]
	thresholds = [960, 1230, 1430]
	score_label = "好夢"
	verdicts = ["一覺睡到明天了。", "枕頭有還給原來的人。", "你找到六個好夢！", "沒有吵醒任何人！"]
	variants = [{"id":"west", "label":"西邊房間先關燈"}, {"id":"east", "label":"東邊房間先關燈"}]
	view_script = VIEW


func _begin_round(choice: Dictionary) -> void:
	_mirrored = choice.id == "east"
	_clearing = false
	_combo = 0
	cursor = 1
	taken = 0
	_dark()


func _dark() -> void:
	start = 2 - ROOMS[taken] if _mirrored else ROOMS[taken]
	target = start
	_change("dark", round_seconds)


func _change(next: String, duration: float) -> void:
	since = 0.0
	length = duration
	section = next


func _play(button: StringName) -> void:
	if section in ["oops", "print"]: return
	if button != &"action":
		if section == "still": return
		var aim := clampi(cursor + (1 if button == &"right" else -1), 0, 2)
		if aim != cursor:
			cursor = aim
			sound(56 + 3 * aim)
		return
	if section == "dark":
		_change("peek", window(0.50 if taken < 4 or assisted else 0.87))
		sound(62)
	elif section == "still":
		_combo += 1
		taken += 1
		add_score(160 + roundi(52.0 * (1.0 - since / length)) + 20 * mini(_combo, 3))
		_change("print", 0.82)
		sound(82)


func clear_input() -> void:
	_clearing = true
	super.clear_input()
	_clearing = false


func _release(button: StringName) -> void:
	if button != &"action" or _held.find_key(&"action") != null or not ending.is_empty(): return
	if section not in ["peek", "drift", "focus"]: return
	if _clearing:
		_dark()
	elif section != "focus":
		_miss("等它停好！")
	elif target != cursor:
		_miss("要找抱著星星枕頭的！")
	else:
		_change("still", window(1.53 - 0.10 * taken))
		sound(77)


func _miss(line: String) -> void:
	_combo = 0
	funny_fail(line)
	_change("oops", 1.04)
	sound(46)


func _perform(delta: float) -> void:
	var left := delta
	while left > 0.00001 and ending.is_empty():
		if section == "dark":
			since += left
			break
		var part := minf(left, length - since)
		since += part
		left -= part
		if since >= length - 0.00001: _next()


func _next() -> void:
	match section:
		"peek":
			if taken >= 4 and not assisted:
				target = 1 if taken == 4 else (2 if _mirrored else 0)
				_change("drift", 0.80)
				sound(59)
			else: _settle()
		"drift": _settle()
		"focus": _miss("夢飄走了")
		"still": _miss("定住的時候再按一次")
		"print", "oops":
			if taken == ROOMS.size(): finish_show(true)
			else: _dark()


func _settle() -> void:
	_change("focus", window(3.3 - 0.24 * taken))
	sound(72)


func _pose(into: Dictionary) -> void:
	into.section = section
	into.fraction = clampf(since / maxf(0.01, length), 0.0, 1.0)
	into.pressed = _held.find_key(&"action") != null
	into.target = target
	into.start = start
	into.cursor = cursor
	into.taken = taken
	into.trick = taken >= 4 and not assisted
