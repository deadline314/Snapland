extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/clay_pose_view.gd")
const REST := -1.21
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 5
var angles := Vector2.ZERO
var targets := Vector2.ZERO
var arm := 0
var double_arm := false
var rolling := false
var printed := 0.0
var frame := 0
var _up := true


func _init() -> void:
	verb = "按住轉小怪的手，跟影子一樣就放開"
	hint = [["按住空白鍵", "轉手臂"], ["放開", "拍一格"]]
	round_seconds = 42.0
	thresholds = [40, 125, 205]
	verdicts = [
		"替身的手掉了，他們繼續拍。",
		"有像，不要拍特寫就好。",
		"每一格都有對上。",
		"本人的經紀人打電話來了。",
	]
	variants = [{"id":"mint", "label":"薄荷色的角", "first":0}, {"id":"berry", "label":"莓果色的耳朵", "first":1}]
	view_script = View


func _start() -> void:
	frame = 0
	_resume_play()


func _resume_play() -> void:
	angles = Vector2(REST, REST)
	targets = angles
	double_arm = heat() >= 0.42
	arm = (frame + int(variant.first)) % 2
	targets[arm] = rng.randf_range(-0.57, 1.02)
	if double_arm:
		targets[1 - arm] = rng.randf_range(-0.58, 0.02) if targets[arm] > 0.17 else rng.randf_range(0.42, 1.06)
	rolling = false
	_up = true
	printed = 0.0


func _warm_up(_delta: float) -> void:
	angles[arm] = lerpf(REST, targets[arm], smoothstep(0.2, 1.55, clock))
	rolling = clock < 1.55
	if not rolling:
		printed = clock - 1.55


func _advance(delta: float) -> void:
	if printed > 0:
		printed += delta
		if printed >= 0.77:
			_resume_play()
	elif rolling:
		var travel := delta * pace(1.68 + 1.44 * heat())
		var span := -REST * 2.0
		var offset := angles[arm] - REST if _up else span * 2 - (angles[arm] - REST)
		var phase := fposmod(offset + travel, span * 2)
		angles[arm] = REST + minf(phase, span * 2 - phase)
		_up = phase < span


func _push(button: StringName) -> void:
	if button == &"action" and printed <= 0:
		rolling = true


func clear_input() -> void:
	rolling = false
	super.clear_input()


func tolerance() -> float:
	return window(0.32 - heat() * 0.10)


func _lift(button: StringName) -> void:
	if button != &"action" or not rolling:
		return
	rolling = false
	var error := absf(angles[arm] - targets[arm])
	if error > tolerance():
		stumble(_fine("黏在一起了！"), 1.58)
		return
	angles[arm] = targets[arm]
	if double_arm and is_equal_approx(angles[1 - arm], REST):
		arm = 1 - arm
		_up = true
		say("換另一隻手！", true)
		sound(69)
	else:
		frame += 1
		printed = 0.001
		reward(20 if double_arm else 12, "喀嚓！", 83)


func _picture(into: Dictionary) -> void:
	into.angles = angles
	into.targets = targets
	into.arm = arm
	into.printed = printed
	into.radius = tolerance()
	into.frame = frame


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
