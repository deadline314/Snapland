extends "res://game/minigames/arcade/curtain_driver.gd"
## A flash calls a flower. After that the shutter has to stay dark until
## the queen has folded both wings. A sustained press then takes one plate.
const VIEW = preload("res://game/minigames/arcade/moth_watch_view.gd")
const ALBUM := [0, 2, 1, 0, 2, 1]
const HOLD := 0.76
var section := "invite"
var since := 0.0
var length := 0.0
var cursor := 1
var target := 0
var previous := 0
var taken := 0
var flawless := true
var startled_at := ""
var startled_fraction := 0.0
var _focus := 0
var _mirror := false
var _paused := false


func _init() -> void:
	verb = "按一下開花，等蛾蛾收好翅膀再按住"
	hint = [["← →", "移動燈"], ["空白 / A", "按一下開花，停好按住"]]
	participation_buttons = [&"action", &"left", &"right"]
	thresholds = [960, 1200, 1430]
	score_label = "月光"
	verdicts = ["你全身都是金粉。", "月光的照片洗好了。", "六張翅膀的照片都在發光！", "女王送你一輪滿月！"]
	variants = [{"id":"west", "label":"月亮在西邊窗戶"}, {"id":"east", "label":"月亮在東邊窗戶"}]
	view_script = VIEW


func _begin_round(choice: Dictionary) -> void:
	taken = 0
	cursor = 1
	_mirror = choice.id == "east"
	_paused = false
	startled_at = ""
	startled_fraction = 0.0
	flawless = true
	_invite()


func _change(next: String, duration: float) -> void:
	section = next
	length = duration
	since = 0.0


func _invite() -> void:
	target = 2 - ALBUM[taken] if _mirror else ALBUM[taken]
	previous = target
	_change("invite", round_seconds)


func _go() -> void:
	sound(62)


func _play(button: StringName) -> void:
	if section in ["sneeze", "print"]: return
	if button != &"action":
		var aim := clampi(cursor + (1 if button == &"right" else -1), 0, 2)
		if aim == cursor: return
		cursor = aim
		if section == "hold": _sneeze("要留在月牙下面")
		else: sound(55 + 4 * cursor)
		return
	if section == "hold": return
	if cursor != target:
		_sneeze("先移到月牙下面")
	elif section == "invite":
		sound(67)
		_change("approach", 1.36 if taken < 2 or assisted else 0.99)
	elif section == "rest":
		_focus = roundi(65.0 * (1.0 - since / length))
		_change("hold", HOLD)
		sound(72)
	else:
		_sneeze("牠還沒有停好！")


func clear_input() -> void:
	_paused = true
	super.clear_input()
	_paused = false


func _release(button: StringName) -> void:
	if button != &"action" or section != "hold" or not ending.is_empty() or _held.find_key(&"action") != null: return
	if _paused:
		_rest()
	else:
		_sneeze("要按到月環接滿")


func _sneeze(words: String) -> void:
	startled_at = section
	startled_fraction = since / maxf(length, 0.001)
	flawless = false
	funny_fail(words)
	sound(42)
	_change("sneeze", 1.04)


func _perform(delta: float) -> void:
	if section == "invite":
		since += delta
		return
	var left := delta
	while left > 0.00001 and ending.is_empty() and section != "invite":
		var part := minf(left, length - since)
		since += part
		left -= part
		if since >= length - 0.00001: _next()


func _rest() -> void:
	_change("rest", window(2.66 - 0.16 * taken))
	sound(79)


func _next() -> void:
	match section:
		"approach":
			if taken < 2 or assisted:
				_rest()
			elif taken < 4:
				_change("skim", 1.09)
				sound(58)
			else:
				previous = target
				target = 1 if taken == 4 else (2 if _mirror else 0)
				_change("switch", 1.64)
				sound(55 + 4 * target)
		"skim", "switch": _rest()
		"rest": _sneeze("月光跑掉了")
		"hold":
			taken += 1
			add_score(160 + _focus + (35 if flawless else 0))
			flawless = true
			sound(81)
			_change("print", 0.80)
		"print", "sneeze":
			if taken == ALBUM.size(): finish_show(true)
			else: _invite()


func _pose(into: Dictionary) -> void:
	into.section = section
	into.fraction = clampf(since / maxf(0.001, length), 0.0, 1.0)
	into.cursor = cursor
	into.previous = previous
	into.target = target
	into.taken = taken
	into.pressed = _held.find_key(&"action") != null
	into.startled_at = startled_at
	into.startled_fraction = startled_fraction
