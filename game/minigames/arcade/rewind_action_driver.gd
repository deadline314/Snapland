extends "res://game/minigames/arcade/curtain_driver.gd"
## The film really runs backward. Expose one cue at a time and never leak
## the hidden answer to the normal finder. Lost frames replay only the suffix.
const VIEW = preload("res://game/minigames/arcade/rewind_action_view.gd")
const LAST_SCENE := 3
const REVEAL := 0.71
var section := "rewind"
var since := 0.0
var length := 0.0
var cursor := 1
var act := 1
var developed := 0
var taken := 0
var head := 0
var _shots: Array[int] = []
var _streak := 0
var _first := 0


func _init() -> void:
	verb = "先看倒帶，再從第一格開始拍回來！"
	hint = [["← →", "選窗戶"], ["空白 / A", "拍一格"]]
	participation_buttons = [&"action", &"left", &"right"]
	thresholds = [960, 1230, 1400]
	score_label = "底片"
	verdicts = ["底片捲起來了。", "開拍成功！", "卡卡找到很好的搭檔了。", "一次就拍完，大功告成！"]
	variants = [{"id":"left", "label":"從左邊開始"}, {"id":"right", "label":"從右邊開始"}]
	view_script = VIEW


func _begin_round(choice: Dictionary) -> void:
	cursor = 1
	_first = 0 if choice.id == "left" else 2
	_streak = 0
	taken = 0
	act = 1
	_scene()


func _scene() -> void:
	developed = 0
	_shots.clear()
	var lane := _first if act == 1 else (cursor + rng.randi_range(1, 2)) % 3
	for i in act:
		_shots.append(lane)
		# A return to an earlier mark is intentional. Never repeat adjacent
		# marks, so mashing the shutter cannot complete the second act.
		lane = (lane + rng.randi_range(1, 2)) % 3
	_rewind()


func _rewind() -> void:
	head = _shots.size() - 1
	_preview()


func _preview() -> void:
	_change("rewind", window(1.43 - 0.12 * act))
	sound(61 + _shots[head] * 4)


func _change(next: String, seconds: float) -> void:
	section = next
	length = seconds
	since = 0.0


func _expose() -> void:
	_change("shoot", window(3.85 - act * 0.43))
	sound(74)


func _play(button: StringName) -> void:
	if section == "print" or section == "pie": return
	if button != &"action":
		var next := clampi(cursor + (1 if button == &"right" else -1), 0, 2)
		if next != cursor:
			cursor = next
			sound(51 + 3 * cursor)
		return
	if section != "shoot":
		_miss("等場記板合起來！")
	elif cursor != _shots[developed]:
		_miss("再看一次！")
	else:
		_streak += 1
		taken += 1
		developed += 1
		add_score(160 + roundi(48 * (1.0 - since / length)) + 20 * mini(3, _streak))
		_change("print", REVEAL)
		sound(78 + taken)


func _miss(line: String) -> void:
	_streak = 0
	funny_fail(line)
	sound(48)
	_change("pie", 1.08)


func _perform(delta: float) -> void:
	var left := delta
	while left > 0.00001 and ending.is_empty():
		var part := minf(left, length - since)
		since += part
		left -= part
		if since >= length - 0.00001: _next()


func _next() -> void:
	match section:
		"rewind":
			if head > developed:
				head -= 1
				_preview()
			else:
				_change("slate", window(0.83))
				sound(56)
		"slate": _expose()
		"shoot": _miss("按太慢了！")
		"pie": _rewind()
		"print":
			if developed < act: _expose()
			elif act == LAST_SCENE: finish_show(true)
			else:
				act += 1
				_scene()


func _pose(into: Dictionary) -> void:
	into.section = section
	into.since = since
	into.fraction = clampf(since / maxf(0.01, length), 0.0, 1.0)
	into.act = act
	into.cursor = cursor
	into.developed = developed
	into.taken = taken
	into.cue_number = head + 1 if section == "rewind" else mini(act, developed + 1)
	into.show_at = _shots[head] if section == "rewind" else (cursor if section == "print" else -1)
	into.guide = _shots[developed] if assisted and section == "shoot" else -1
