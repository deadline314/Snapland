extends RefCounted
## Scripted player shared by rule tests and native lesson captures. Only send
## real input events. Never set the driver's score, clock or rule state.
const KEYS := {&"left": KEY_LEFT, &"right": KEY_RIGHT, &"up": KEY_UP, &"down": KEY_DOWN, &"action": KEY_SPACE, &"second": KEY_X}
const PAD := {&"left": JOY_BUTTON_DPAD_LEFT, &"right": JOY_BUTTON_DPAD_RIGHT, &"up": JOY_BUTTON_DPAD_UP, &"down": JOY_BUTTON_DPAD_DOWN, &"action": JOY_BUTTON_A, &"second": JOY_BUTTON_X}
var pad := false
var pressed := {}
var input_sink: Callable


func button(game, id: StringName, down: bool) -> void:
	if pressed.has(id) == down:
		return
	if down:
		pressed[id] = true
	else:
		pressed.erase(id)
	if pad:
		var joy := InputEventJoypadButton.new()
		joy.button_index = PAD[id]
		joy.pressed = down
		_send(game, joy)
	else:
		var key := InputEventKey.new()
		key.physical_keycode = KEYS[id]
		key.pressed = down
		_send(game, key)


func _send(game, event: InputEvent) -> void:
	if input_sink.is_valid():
		input_sink.call(event)
	else:
		game.handle_input(event, Vector2.ZERO)


func tap(game, id: StringName = &"action") -> void:
	button(game, id, true)
	button(game, id, false)


func steer(game, offset: float, tolerance := 3.0, less: StringName = &"left", more: StringName = &"right") -> void:
	button(game, less, offset < -tolerance)
	button(game, more, offset > tolerance)


func play(_game) -> void:
	pass


func miss(_game) -> void:
	pass
