extends RefCounted
## The fight's own InputMap actions and the words for them on screen. Actions
## are only added when missing, so a player's rebinding always wins.

const KEYS := {
	&"combat_light": [KEY_J], &"combat_heavy": [KEY_K], &"combat_dodge": [KEY_L, KEY_SHIFT, KEY_SPACE], &"combat_shutter": [KEY_I, KEY_Q],
}
const PADS := {
	&"combat_light": [JOY_BUTTON_X], &"combat_heavy": [JOY_BUTTON_Y], &"combat_dodge": [JOY_BUTTON_A, JOY_BUTTON_B], &"combat_shutter": [JOY_BUTTON_RIGHT_SHOULDER],
}
const MICE := {&"combat_light": MOUSE_BUTTON_LEFT, &"combat_heavy": MOUSE_BUTTON_RIGHT}
const VERBS := {&"combat_light": "light", &"combat_heavy": "heavy", &"combat_dodge": "dodge", &"combat_shutter": "shutter"}
const PAD_NAMES := {JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_RIGHT_SHOULDER: "RB"}

static var on_pad := false


static func ensure() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action): continue
		InputMap.add_action(action, 0.4)
		for code: Key in KEYS[action]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			InputMap.action_add_event(action, key)
		for button: JoyButton in PADS[action]:
			var pad := InputEventJoypadButton.new()
			pad.device = -1
			pad.button_index = button
			InputMap.action_add_event(action, pad)
		if MICE.has(action):
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MICE[action]
			InputMap.action_add_event(action, mouse)


## The verb this event presses, or "".
static func verb(event: InputEvent) -> String:
	if event.is_echo(): return ""
	for action: StringName in VERBS:
		if InputMap.has_action(action) and event.is_action_pressed(action): return VERBS[action]
	return ""


static func notice(event: InputEvent) -> void:
	if event is InputEventJoypadButton: on_pad = true
	elif event is InputEventKey or event is InputEventMouseButton: on_pad = false


## Short key name for a verb on the device in use.
static func label(verb_id: String) -> String:
	for action: StringName in VERBS:
		if VERBS[action] != verb_id or not InputMap.has_action(action): continue
		for event: InputEvent in InputMap.action_get_events(action):
			if on_pad and event is InputEventJoypadButton: return str(PAD_NAMES.get(event.button_index, "鍵%d" % event.button_index))
			if not on_pad and event is InputEventKey: return OS.get_keycode_string(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	return "?"
