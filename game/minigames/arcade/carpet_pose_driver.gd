extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/carpet_pose_view.gd")
const POSE_KEYS := [&"left", &"up", &"right"]
var request := 0
var partner := -1
var previous := -1
var pose := -1
var until := 0.0
var lead_time := 0.0
var turns := 0
var _reword := false
var _advance_after := 0.0


func _init() -> void:
	verb = "燈亮的時候，按記者喊的方向"
	hint = [["←", "揮手"], ["↑", "比讚"], ["→", "轉圈"]]
	round_seconds = 40.0
	thresholds = [36, 108, 186]
	verdicts = [
		"頭條的照片是你的鼻子。",
		"只有第一張可以登。",
		"連續拍都跟得上。",
		"本人看了，也以為那是自己。",
	]
	variants = [{"id":"double", "label":"會連續拍", "even":0}, {"id":"change", "label":"會臨時改口", "even":1}]
	view_script = View


func _start() -> void:
	turns = 0
	partner = -1
	_call()


func _resume_play() -> void:
	partner = -1
	_call()


func _call() -> void:
	pose = -1
	previous = -1
	_reword = false
	_advance_after = 0
	if partner >= 0:
		request = partner
		partner = -1
		lead_time = 0.66
	else:
		turns += 1
		request = rng.randi_range(0, 2)
		lead_time = 1.61 - 0.63 * heat()
		if heat() > 0.40:
			if turns % 2 == variant.even:
				partner = (request + rng.randi_range(1, 2)) % 3
			else:
				_reword = true
				lead_time += 0.28
	until = lead_time
	sound(64 + request * 4)


func _push(button: StringName) -> void:
	if not POSE_KEYS.has(button) or pose >= 0:
		return
	if until > 0 or POSE_KEYS[request] != button:
		stumble("你上頭條了！", 1.63)
		return
	pose = request
	_advance_after = 0.42
	reward(12 if until >= -0.18 else 9, "", 79 + request * 2)


func _warm_up(_delta: float) -> void:
	until = maxf(-0.2, lead_time - clock)
	if until <= 0:
		pose = request


func _advance(delta: float) -> void:
	if pose >= 0:
		_advance_after -= delta
		if _advance_after <= 0:
			_call()
		return
	var before := until
	until -= pace(delta)
	if _reword and until < lead_time * 0.63:
		previous = request
		request = (request + rng.randi_range(1, 2)) % 3
		_reword = false
		sound(64 + request * 4)
	if before > 0 and until <= 0:
		sound(88)
	if until <= -window(0.47 - 0.094 * heat()):
		stumble("你眨眼了！", 1.63)


func _picture(into: Dictionary) -> void:
	into.prompt = request
	into.partner = partner
	into.previous = previous
	into.pose = pose
	into.countdown = clampf(until / lead_time, 0, 1)
	into.flash = until <= 0.0
