extends "res://game/minigames/arcade/curtain_driver.gd"
## 噠噠停一下. Only a shutter on the high step opens the road. Travel
## is continuous, awards each new star once, and banks at every pennant.
const VIEW = preload("res://game/minigames/arcade/windup_freeze_view.gd")
const FINISH := VIEW.FINISH
const FLAG := 4
const STEP := VIEW.STEP
const ADVANCE := 1.55
const TOLL := 0.82
const BRAKE := 0.36
const FORWARD := [&"up", &"right"]
var section := "count"
var since := 0.0
var length := 0.0
var stride := 0.0
var best := 0
var distance := 0.0
var leg := 0
var turn := 0
var beat := 1
var false_start := false
var flash := -90.0
var stamp := -90.0
var warning := false
var running := false
var _rush := 0.0
var _quality := 0
var _fall_from := 0.0
var _fall_to := 0.0
var _needs_release := false


func _init() -> void:
	verb = "等它抬腳就拍照，趁噠噠定住往右走！"
	hint = [["空白 / A", "抬腳的時候拍"], ["→ / ↑", "定住才走，咔嗒就停"]]
	participation_buttons = [&"action", &"up", &"right"]
	thresholds = [960, 1240, 1460]
	score_label = "步星"
	verdicts = ["你被包起來當玩具了。", "有趕上大合照了！", "大玩具兵向你敬禮！", "噠噠找你來當隊長！"]
	variants = [{"id":"left", "label":"左腳先走"}, {"id":"right", "label":"右腳先走"}]
	view_script = VIEW


func _begin_round(choice: Dictionary) -> void:
	stride = 0.0
	best = 0
	distance = 0.0
	leg = int(choice.id == "right")
	turn = 0
	flash = -90.0
	stamp = -90.0
	_rush = 0.0
	_quality = 0
	_needs_release = false
	running = false
	_count()


func act() -> int:
	return mini(3, 1 + best / FLAG)


func _change(next: String, duration: float) -> void:
	section = next
	since = 0.0
	length = duration
	warning = false
	running = false


func _beat_length() -> float:
	return window(TOLL - 0.065 * (act() - 1))


func _count() -> void:
	turn += 1
	leg = 1 - leg
	false_start = not assisted and act() == 3 and turn % 2 == 1
	beat = 1
	_change("count", _beat_length())


func _go() -> void:
	sound(50)


func _forward() -> bool:
	for source: String in _held:
		if _held[source] in FORWARD: return true
	return false


func _play(button: StringName) -> void:
	if button != &"action" or section in ["frozen", "tumble", "brake"]: return
	flash = clock
	if section != "lift":
		_tumble("等它把大腳抬高！")
		return
	var precision := 1.0 - absf(2.0 * since / length - 1.0)
	_quality = roundi(50.0 * precision)
	_change("frozen", window(1.62))
	_rush = 0.0
	sound(78)


func _tumble(words: String) -> void:
	_fall_from = stride
	_fall_to = maxf(float((best / FLAG) * FLAG), stride - 1.0)
	_change("tumble", 0.82)
	_needs_release = _forward()
	_rush = 0.0
	stamp = clock
	funny_fail(words)
	sound(39)


func _perform(delta: float) -> void:
	# Carry fractional beat time through transitions at low frame rates.
	var left := delta
	while left > 0.00001 and ending.is_empty():
		var part := minf(left, length - since)
		since += part
		left -= part
		var forward := _forward()
		if not forward:
			_needs_release = false
			_rush = 0.0
		if section == "frozen":
			running = forward and not _needs_release
			if running: _advance(part)
			if not warning and length - since <= window(0.41):
				warning = true
				sound(65)
		elif section == "tumble":
			stride = lerpf(_fall_from, _fall_to, smoothstep(0.0, length, since))
		elif section != "brake" and forward and not _needs_release:
			_rush += part
			if _rush > 0.15:
				_tumble("它定住才能跑！")
				continue
		if since >= length - 0.00001 and ending.is_empty(): _next()


func _advance(delta: float) -> void:
	var old := stride
	stride = minf(FINISH, stride + delta * ADVANCE)
	distance += (stride - old) * STEP
	while best < floori(stride):
		best += 1
		add_score(80 + _quality)
		sound(60 + (best % FLAG) * 3 if best % FLAG else 76)
	if stride >= FINISH: finish_show(true)


func _next() -> void:
	match section:
		"count":
			if beat == 1:
				beat = 2
				var pause := 0.52 if act() >= 2 and turn % 2 == 0 else 0.0
				_change("count", _beat_length() + window(pause))
				sound(55)
			elif false_start:
				_change("feint", 0.63)
				sound(49)
			else: _lift()
		"feint": _lift()
		"lift":
			stamp = clock
			_change("brake", window(BRAKE))
			sound(42)
		"frozen":
			stamp = clock
			_change("brake", window(BRAKE))
			sound(48)
		"brake":
			if _forward() and not _needs_release: _tumble("聽到咔嗒就放開！")
			else:
				_count()
				sound(50)
		"tumble":
			_count()
			sound(50)


func _lift() -> void:
	beat = 3
	_change("lift", window(1.05 - 0.11 * (act() - 1)))
	sound(72)


func _pose(into: Dictionary) -> void:
	into.section = section
	into.fraction = clampf(since / maxf(0.01, length), 0.0, 1.0)
	into.beat = beat
	into.act = act()
	into.leg = leg
	into.stride = stride
	into.best = best
	into.distance = distance
	into.running = running
	into.warning = warning
	into.needs_release = _needs_release
	into.flash = flash
	into.stamp = stamp
