extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/mini_chase_view.gd")
## What speeding past the cars costs, so holding the button all along never pays. The first one in a round is free.
const MISS_COST := 8
var speed := 0.0
var lead_speed := 0.0
var gap := 0.0
var lane := 0.0
var camera_track := 0.0
var out := 0.0
var _turn := 0
var _timer := 0.0
var _plan := 0.0
var _inside := 0.0


func _init() -> void:
	participation_buttons = [&"action"]
	verb = "調整車速，把模型車都留在框裡"
	hint = [["按住空白鍵", "加速"], ["放開", "減速"]]
	round_seconds = 38.0
	thresholds = [40, 115, 185]
	verdicts = [
		"車子開出鞋盒，跑進你的褲管。",
		"有追到，畫面有點晃。",
		"急轉彎也沒有跟丟。",
		"觀眾看到嚇得去報警。",
	]
	variants = [{"id":"bends", "label":"小巷很多", "side":1.0}, {"id":"rise", "label":"上坡會加速", "side":-1.0}]
	view_script = View


func _start() -> void:
	camera_track = 0
	_turn = 0
	_resume_play()


func _resume_play() -> void:
	# A new take starts in frame. Only a player actually driving this take
	# gets credit for keeping the cars together, including a held accelerator.
	touched = held(&"action")
	speed = 204
	lead_speed = 252
	gap = 0
	out = 0
	lane = 0
	_inside = 0
	_next_turn()


func _next_turn() -> void:
	_turn += 1
	_timer = rng.randf_range(1.23, 1.94) - 0.49 * heat()
	if _turn % 2 == 0:
		_plan = rng.randf_range(164, 248)
	else:
		_plan = rng.randf_range(361, 422) + 39 * heat() + (17 if variant.id == "rise" else 0)


func count() -> int:
	return 3 if heat() > 0.54 else 2


func separation() -> float:
	return (98.0 + 21.0 * absf(lane)) * (1.43 if count() == 3 else 1.0)


func tolerance() -> float:
	return 285.0 - separation() + (56.0 if assisted else 0.0)


func _warm_up(_delta: float) -> void:
	camera_track = clock * 219
	gap = 82 * sin(2 * clock)
	speed = 287 + 125 * sin(clock * PI)


func _advance(delta: float) -> void:
	_timer -= delta
	if _timer <= 0:
		_next_turn()
	var alley := _turn % (3 if variant.id == "rise" else 2) == 0
	lane = move_toward(lane, float(variant.side) if alley else 0.0, delta * 1.87)
	lead_speed = move_toward(lead_speed, _plan, delta * pace(342 + 209 * heat()))
	speed = move_toward(speed, 596 if held(&"action") else 72, delta * 592)
	camera_track += pace(speed) * delta
	gap += pace(lead_speed - speed) * delta
	if absf(gap) > tolerance():
		out += delta
		if out > window(0.86):
			stumble(_fine("鑽進你褲管了！") if held(&"action") else "鑽進你褲管了！", 1.73)
		return
	out = maxf(0, out - delta * 1.5)
	if touched:
		_inside += delta
		if _inside > 0.75:
			_inside -= 0.75
			reward(5 if absf(gap) < tolerance() * 0.5 else 3, "", 67 if count() == 2 else 74)


func _picture(into: Dictionary) -> void:
	into.speed = speed
	into.gap = gap
	into.lane = lane
	into.track = camera_track
	into.cars = count()
	into.span = separation()
	into.bound = tolerance()
	into.boost = held(&"action")


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
