extends "res://game/minigames/arcade/curtain_driver.gd"
## The flags show when the boat can leave the wind. Momentum belongs to the
## boat, not the selected lane. A photograph uses its actual position.
const VIEW = preload("res://game/minigames/arcade/cloud_momentum_view.gd")
const COURSES := [Vector2i(0, 0), Vector2i(2, 2), Vector2i(1, 0), Vector2i(2, 1), Vector2i(0, 2), Vector2i(2, 0)]
const TURN := 0.315
const FLAG := 0.59
const FOCUS := 0.67
const TOP_SPEED := 0.84
const MAX_STEP := 1.0 / 60.0
var wind := 0
var target := 0
var helm := 1
var lane := 1.0
var height := 0.0
var lift := 0.0
var section := "fly"
var since := 0.0
var taken := 0
var clear := false
var open := false
var _mirror := false
var _combo := 0
var _repeat := 0.0
var _held_direction := 0
var _shutter := 0.0
var _last_whale := 1


func _init() -> void:
	verb = "搭風滑到星星下面，抬頭拍下來！"
	hint = [["← →", "換風道"], ["空白 / A", "往上拍"]]
	participation_buttons = [&"action", &"left", &"right"]
	thresholds = [960, 1250, 1400]
	score_label = "星光"
	verdicts = ["小雲船學會噴水了。", "往上拍到了！", "雲上攝影師！", "六顆星星都在發亮！"]
	variants = [{"id":"west", "label":"風從西邊來"}, {"id":"east", "label":"風從東邊來"}]
	view_script = VIEW


func _begin_round(choice: Dictionary) -> void:
	_mirror = choice.id == "east"
	_combo = 0
	helm = 1
	lane = helm
	taken = 0
	target = 1
	_next()


func _next() -> void:
	_last_whale = target
	var course: Vector2i = COURSES[taken]
	wind = 2 - course.x if _mirror else course.x
	target = 2 - course.y if _mirror else course.y
	section = "fly"
	clear = false
	open = false
	height = 0
	lift = 0
	since = 0.0
	_repeat = 0.0
	_held_direction = 0


func _play(button: StringName) -> void:
	if section != "fly": return
	if button != &"action":
		_held_direction = 1 if button == &"right" else -1
		_turn()
		return
	since = 0.0
	_shutter = height
	_held_direction = 0
	if open:
		_combo += 1
		taken += 1
		var focus := 1.0 - clampf(absf(0.93 - height) * 2.5, 0.0, 1.0)
		add_score(160 + roundi(42.0 * focus) + 19 * mini(3, _combo))
		sound(79 + taken)
		section = "print"
	else:
		_combo = 0
		funny_fail("再飛高一點！" if height < _focus_height() else "再往星星那邊一點！")
		sound(47)
		section = "oops"


func _turn() -> void:
	var next := clampi(helm + _held_direction, 0, 2)
	_repeat = TURN + 0.08
	if next != helm:
		helm = next
		sound(57 + helm * 3)
	# Hold to cross two lanes. Do not cruise past a useful stopping point.
	if helm == (target if clear else wind): _held_direction = 0


func _release(button: StringName) -> void:
	if _held_direction == 0 or _held.find_key(button) != null: return
	if button == (&"right" if _held_direction > 0 else &"left"): _held_direction = 0


func _perform(delta: float) -> void:
	var left := delta
	while left > 0.00001 and ending.is_empty():
		var dt := minf(left, MAX_STEP)
		since += dt
		left -= dt
		lane = move_toward(lane, helm, dt / TURN)
		if section == "fly":
			if _held_direction != 0:
				_repeat -= dt
				if _repeat <= 0: _turn()
			_glide(dt)
		else:
			var duration := 0.97 if section == "oops" else 0.89
			height = _shutter * (1.0 - smoothstep(0.23, duration, since))
			if since >= duration:
				if taken == COURSES.size(): finish_show(true)
				else: _next()


func _flag_height() -> float:
	return FLAG - 0.08 if assisted else FLAG


func _focus_height() -> float:
	return FOCUS - 0.13 if assisted else FOCUS


func _glide(dt: float) -> void:
	var in_wind := absf(lane - wind) <= 0.25
	if in_wind:
		var rising := minf(TOP_SPEED, (1.0 - height) * 2.4)
		lift = move_toward(lift, rising, dt * 1.95)
	else:
		lift -= (0.44 if assisted else 0.78) * dt
	height = clampf(height + lift * dt, 0.0, 1.0)
	if height == 1 and lift > 0 or height == 0 and lift < 0: lift = 0.0
	var flags := height >= _flag_height()
	var focused := height >= _focus_height() and absf(lane - target) <= (0.30 if assisted else 0.19)
	if flags and not clear and wind != target: sound(72)
	if focused and not open: sound(76)
	clear = flags
	open = focused


func _pose(into: Dictionary) -> void:
	into.section = section
	into.since = since
	into.target = target
	into.wind = wind
	into.helm = helm
	into.lane = lane
	into.height = height
	into.lift = lift
	into.clear = clear
	into.open = open and section == "fly"
	into.taken = taken
	into.from_lane = _last_whale
	into.needed = COURSES.size()
	into.launch = _flag_height()
	into.focus = _focus_height()
