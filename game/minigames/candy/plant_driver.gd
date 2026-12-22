extends "res://game/minigames/arcade/arcade_driver.gd"
## What the twelve candy-plant games share: which buttons are down right now,
## and the comic cutaway that suspends the rules while the round clock runs on.

var cut_at := -99.0
var cut_seconds := 0.0
var cut_spot := Vector2.ZERO
var _down: Dictionary[StringName, bool] = {}


func _begin_round(choice: Dictionary) -> void:
	cut_at = -99.0
	cut_seconds = 0.0
	_down.clear()
	_set_up(choice)


func _press(button: StringName) -> void:
	_down[button] = true
	if not cut(): _push(button)


func _release(button: StringName) -> void:
	_down.erase(button)
	if not cut(): _lift(button)


func holding(button: StringName) -> bool:
	return _down.has(button)


func stick() -> Vector2:
	return Vector2(float(holding(&"right")) - float(holding(&"left")), float(holding(&"down")) - float(holding(&"up")))


## Is the failure still playing out?
func cut() -> bool:
	return clock - cut_at < cut_seconds


## The failure takes the stage for a moment; `_back()` puts the game together again.
func blunder(word: String, seconds: float, spot := Vector2.INF) -> void:
	cut_at = clock
	cut_seconds = seconds
	cut_spot = spot
	sound(0)
	funny_fail(word)


func _tick(delta: float) -> void:
	if cut():
		_during(delta)
		return
	if cut_seconds > 0.0:
		cut_seconds = 0.0
		_back()
	_play(delta)


func _snapshot(into: Dictionary) -> void:
	into.cut_at = cut_at
	into.cut_seconds = cut_seconds
	into.cut = cut()
	into.cut_spot = cut_spot
	_picture(into)


# --- Hooks ------------------------------------------------------------------

func _set_up(_choice: Dictionary) -> void:
	pass


func _play(_delta: float) -> void:
	pass


## The world keeps moving behind the failure.
func _during(_delta: float) -> void:
	pass


func _back() -> void:
	pass


func _push(_button: StringName) -> void:
	pass


func _lift(_button: StringName) -> void:
	pass


func _picture(_into: Dictionary) -> void:
	pass
