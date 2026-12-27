extends RefCounted
## The fight's own InputMap actions and the words for them on screen.
## The player may move each verb's first key; the spare keys, the mouse and the
## gamepad stay as they are, so a verb can always be reached.

const KEYS := {
	&"combat_light": [KEY_J], &"combat_heavy": [KEY_K], &"combat_dodge": [KEY_L, KEY_SHIFT, KEY_SPACE], &"combat_shutter": [KEY_I, KEY_Q],
}
const PADS := {
	&"combat_light": [JOY_BUTTON_X], &"combat_heavy": [JOY_BUTTON_Y], &"combat_dodge": [JOY_BUTTON_A, JOY_BUTTON_B], &"combat_shutter": [JOY_BUTTON_RIGHT_SHOULDER],
}
const MICE := {&"combat_light": MOUSE_BUTTON_LEFT, &"combat_heavy": MOUSE_BUTTON_RIGHT}
const VERBS := {&"combat_light": "light", &"combat_heavy": "heavy", &"combat_dodge": "dodge", &"combat_shutter": "shutter"}
## Walking, pausing and the system keep these.
const HELD := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ESCAPE, KEY_META, KEY_ALT, KEY_PRINT, KEY_CAPSLOCK, KEY_NUMLOCK]
const PAD_NAMES := {JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_RIGHT_SHOULDER: "RB"}

static var on_pad := false


static func ensure() -> void:
	if not InputMap.has_action(&"combat_light"): use({})


## Rebuilds the four actions from the player's choice: verb -> physical key.
static func use(keys: Dictionary) -> void:
	var firsts: Array = VERBS.values().map(func(verb_id: String) -> int: return code_of(keys, verb_id))
	for action: StringName in KEYS:
		if InputMap.has_action(action): InputMap.action_erase_events(action)
		else: InputMap.add_action(action, 0.4)
		var codes: Array = [code_of(keys, VERBS[action])]
		for spare: Key in KEYS[action].slice(1):
			if not firsts.has(int(spare)): codes.append(spare)
		for code: Key in codes:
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


## The key that leads a verb under this choice.
static func code_of(keys: Dictionary, verb_id: String) -> int:
	return int(keys.get(verb_id, KEYS[VERBS.find_key(verb_id)][0]))


static func allowed(code: int) -> bool:
	return code > 0 and not HELD.has(code) and not key_name(code).is_empty()


## The choice after giving `code` to a verb; whoever had it takes the old key.
static func rebound(keys: Dictionary, verb_id: String, code: int) -> Dictionary:
	var next := {}
	for other: String in VERBS.values(): next[other] = code_of(keys, other)
	for other: String in next:
		if next[other] == code: next[other] = next[verb_id]
	next[verb_id] = code
	return clean(next)


## A saved choice made safe: all four verbs on four different allowed keys, or
## the standard layout.
static func clean(value: Variant) -> Dictionary:
	if not value is Dictionary: return {}
	var kept := {}
	for verb_id: String in VERBS.values():
		var code: Variant = value.get(verb_id)
		if typeof(code) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(code)): return {}
		if not allowed(int(code)) or kept.values().has(int(code)): return {}
		kept[verb_id] = int(code)
	return kept


static func key_name(code: int) -> String:
	if code == KEY_SPACE: return "空白鍵"
	return OS.get_keycode_string(code)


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
			if not on_pad and event is InputEventKey: return key_name(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	return "?"
