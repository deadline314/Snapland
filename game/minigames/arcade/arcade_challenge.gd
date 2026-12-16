extends "res://game/minigames/arcade/arcade_driver.gd"
## A live demonstration, then a fresh start from the same seed. A short comic
## cutaway can suspend the rules, but never stops the shared round clock.
## Keep the input state in ArcadeDriver so pauses and device changes release it.

var recovering := 0.0
var miss_duration := 0.0
var hit_at := -99.0
var misses := 0
var _start_state := 0


func _begin_round(_choice: Dictionary) -> void:
	_start_state = rng.state
	_restart()


func _go() -> void:
	rng.state = _start_state
	_restart()


func _restart() -> void:
	recovering = 0.0
	miss_duration = 0.0
	misses = 0
	hit_at = -99.0
	_start()


func held(button: StringName) -> bool:
	return stage == "play" and _held.values().has(button)


func axis() -> int:
	return int(held(&"right")) - int(held(&"left"))


func reward(points: int, word := "", pitch := 76) -> void:
	if stage != "play" or not touched or recovering > 0.0:
		return
	hit_at = clock
	add_score(points, word)
	sound(pitch)


func stumble(word: String, seconds := 1.35) -> void:
	if stage != "play" or recovering > 0.0:
		return
	misses += 1
	funny_fail(word, misses > 1)
	sound(49)
	miss_duration = seconds
	recovering = seconds


func _tick(delta: float) -> void:
	if recovering > 0.0:
		recovering = maxf(0.0, recovering - delta)
		if recovering == 0.0:
			_resume_play()
		return
	_advance(delta)


func _press(button: StringName) -> void:
	if recovering <= 0.0 and _held.values().count(button) == 1:
		_push(button)


func _release(button: StringName) -> void:
	if recovering <= 0.0 and not held(button):
		_lift(button)


func _snapshot(into: Dictionary) -> void:
	into.hit_at = hit_at
	into.missed = recovering > 0.0
	into.miss_phase = 1.0 - recovering / miss_duration if recovering > 0.0 else 0.0
	_picture(into)


func _start() -> void:
	pass


func _advance(_delta: float) -> void:
	pass


func _push(_button: StringName) -> void:
	pass


func _lift(_button: StringName) -> void:
	pass


func _resume_play() -> void:
	pass


func _picture(_into: Dictionary) -> void:
	pass
