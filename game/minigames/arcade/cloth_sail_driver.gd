extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/cloth_sail_view.gd")
const PASS := 0.28
var count := 0
var period := 0.0
var timer := 0.0
var gull := false
var jumped := false
var _launched := -1.0
var _checked := false


func _init() -> void:
	verb = "浪最高就跳，海鷗來了就壓低"
	hint = [["空白鍵", "跳"], ["按住 ↓", "壓低"]]
	round_seconds = 38.0
	thresholds = [36, 110, 193]
	verdicts = [
		"船翻掉了，搖布的人在笑。",
		"有過第一片礁石，他們手很痠。",
		"海鷗沒有碰到你。",
		"船進港了，搖布的人可以下班了。",
	]
	variants = [{"id":"tide", "label":"下午的浪", "offset":1}, {"id":"breeze", "label":"開始吹東風", "offset":3}]
	view_script = View


func _start() -> void:
	count = 0
	_resume_play()


func _resume_play() -> void:
	count += 1
	gull = count > 1 and (count + variant.offset) % (4 if heat() < 0.52 else 3) == 0
	period = 2.19 - heat() * 1.0
	timer = -period * 0.65
	_launched = -1
	jumped = false
	_checked = false


func opening() -> float:
	return window(0.18)


func _warm_up(delta: float) -> void:
	timer += delta
	if timer >= -0.03 and not jumped:
		jumped = true
		_launched = timer
	if timer > period * 0.35:
		_resume_play()


func _advance(delta: float) -> void:
	timer += pace(delta)
	if not _checked and timer >= PASS:
		_checked = true
		var ducking := held(&"down")
		var sailed := ducking and not jumped if gull else jumped and absf(_launched) <= opening()
		if not sailed:
			stumble("紙船戴頭上了！", 1.78)
			return
		reward(12 if gull or absf(_launched) < 0.105 else 9, "", 74 if gull else 81)
	if timer >= period * 0.35:
		_resume_play()


func _push(button: StringName) -> void:
	if button != &"action" or held(&"down") or jumped or _checked:
		return
	jumped = true
	_launched = timer
	sound(67)


func _picture(into: Dictionary) -> void:
	into.angle = TAU * timer / period
	into.gap = (PASS - timer) * 865 / (0.65 * period + PASS)
	into.ready = absf(timer) <= opening() and not jumped
	into.gull = gull
	into.crouched = held(&"down") and not jumped
	into.checked = _checked
	into.jump = sin(clampf((timer - _launched) / 0.65, 0, 1) * PI) if jumped else 0.0
	into.early = jumped and _launched < -opening()
