extends "res://game/minigames/arcade/arcade_driver.gd"
## What the twelve night market games share (SG-155): steady buttons whatever
## device holds them, a scripted demonstration while the count runs, a fresh
## start from the same seed, and a comic pause after a blunder.
##
## A game implements _open, _play and _show, and _demo when it can show its own
## verb. The demonstration goes through the same _push and _lift as the player,
## so it can only show what the rules allow. It never scores.

## Seconds left of the comic pause; the player has no control meanwhile.
var stunned := 0.0
var stun_span := 1.0
var stun_at := -99.0
var _down: Dictionary[StringName, int] = {}
var _fresh := 0


func _begin_round(_choice: Dictionary) -> void:
	_fresh = rng.state
	_reopen()


func _go() -> void:
	rng.state = _fresh
	mistakes = 0
	fail_at = -99.0
	_reopen()


func _reopen() -> void:
	_down.clear()
	stunned = 0.0
	stun_at = -99.0
	_open()


func _warm_up(delta: float) -> void:
	_demo(delta)
	_run(delta)


func _tick(delta: float) -> void:
	_run(delta)


func _run(delta: float) -> void:
	if stunned <= 0.0:
		_play(delta)
		return
	stunned = maxf(0.0, stunned - delta)
	_dazed(delta)
	if stunned == 0.0: _recover()


## True while any device holds the button.
func holding(button: StringName) -> bool:
	return _down.get(button, 0) > 0


func way() -> Vector2:
	return Vector2(float(holding(&"right")) - float(holding(&"left")), float(holding(&"down")) - float(holding(&"up")))


func _press(button: StringName) -> void:
	_down[button] = _down.get(button, 0) + 1
	if _down[button] == 1 and stunned <= 0.0: _push(button)


func _release(button: StringName) -> void:
	_down[button] = maxi(0, _down.get(button, 0) - 1)
	if _down[button] == 0 and stunned <= 0.0: _lift(button)


## The demonstration presses a button the way a player would.
func act(button: StringName, pressed: bool) -> void:
	if holding(button) == pressed: return
	if pressed: _press(button)
	else: _release(button)


## Points only count once the player has touched something.
func pay(points: int, word := "", pitch := 76) -> void:
	if stage != "play" or not touched: return
	add_score(points, word)
	sound(pitch)


## Money taken back, but never a medal already earned.
func fine(points: int) -> void:
	var keep := 0
	for line: int in thresholds:
		if score >= line: keep = line
	score = maxi(keep, score - points)


func blunder(word: String, seconds := 1.4, pitch := 49) -> void:
	if stage != "play": return
	funny_fail(word)
	sound(pitch)
	stun_at = clock
	stun_span = seconds
	stunned = seconds


func _snapshot(into: Dictionary) -> void:
	into.stunned = stunned
	into.stun_at = stun_at
	into.stun_span = stun_span
	_show(into)


# --- Hooks ------------------------------------------------------------------

func _open() -> void:
	pass


func _play(_delta: float) -> void:
	pass


## The world may go on while the player is out of it.
func _dazed(_delta: float) -> void:
	pass


func _recover() -> void:
	pass


func _demo(_delta: float) -> void:
	pass


func _push(_button: StringName) -> void:
	pass


func _lift(_button: StringName) -> void:
	pass


func _show(_into: Dictionary) -> void:
	pass
