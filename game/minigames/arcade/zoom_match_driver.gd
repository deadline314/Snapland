extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/zoom_match_view.gd")
const HEIGHT := 216.0
## Long enough that sweeping straight past the right size never counts.
const FOCUS_SECONDS := 0.72
const NAMES := ["城堡","月亮","小恐龍"]
## What zooming in too far costs, so holding the button all along never pays. The first one in a round is free.
const MISS_COST := 10
var size_now := 0.0
var subject := 0
var focused := 0.0
var flashed := 0.0
var drift := 0.0
var _size := 0.0
var _phase := 0.0


func _init() -> void:
	verb = "拉近遠景，讓它跟演員一樣高"
	hint = [["按住空白鍵", "拉近"], ["放開", "拉遠"]]
	round_seconds = 38.0
	thresholds = [45, 130, 225]
	verdicts = [
		"整張照片都是鼻孔。",
		"勉強看起來像站在一起。",
		"高度剛好，看不出來是假的。",
		"外面的家人有收到照片了。",
	]
	variants = [{"id":"lunar", "label":"有月亮的晚上", "first":1}, {"id":"lizard", "label":"恐龍來了", "first":2}]
	view_script = View


func _start() -> void:
	subject = -1
	_resume_play()


func _resume_play() -> void:
	focused = 0
	flashed = 0
	_size = rng.randf_range(70, 123)
	size_now = _size
	drift = 0.0
	_phase = rng.randf_range(0, TAU)
	if subject < 0:
		subject = int(variant.first)
	else:
		subject = (subject + rng.randi_range(1, 2)) % 3


func tolerance() -> float:
	return window(26.0 - 11.0 * heat())


func _warm_up(_delta: float) -> void:
	size_now = lerpf(_size, HEIGHT, smoothstep(0.21, 1.4, clock))
	focused = smoothstep(1.4, 1.87, clock)


func _advance(delta: float) -> void:
	if flashed > 0:
		flashed += delta
		if flashed >= 0.64:
			_resume_play()
		return
	var near := absf(size_now - HEIGHT) < tolerance() * 1.28
	var velocity := pace(135.0 + heat() * 89.0) * (0.61 if near else 1.0)
	_size = maxf(54, _size + delta * (velocity if held(&"action") else -velocity * 0.62))
	_phase += delta * pace(1.65 + heat())
	var sway := smoothstep(0.36, 0.82, heat())
	drift = 52 * sin(_phase) * sway
	size_now = _size + 18.0 * sway * sin(_phase * 0.87)
	if size_now > 307:
		stumble(_fine("太近了！"), 1.43)
	elif absf(size_now - HEIGHT) <= tolerance():
		focused += delta / FOCUS_SECONDS
		if focused >= 1:
			flashed = 0.001
			reward(15 if absf(size_now - HEIGHT) <= 10.5 else 10, "剛剛好！", 80)
	else:
		focused = maxf(0, focused - delta * 4.5)


func _picture(into: Dictionary) -> void:
	into.height = size_now
	into.subject = subject
	into.target_name = NAMES[subject]
	into.focused = minf(1, focused)
	into.flash_age = flashed
	into.drift = drift
	into.error = tolerance()


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
