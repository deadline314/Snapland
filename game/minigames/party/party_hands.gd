extends RefCounted
## Turns key and pad events into the few buttons a party needs, per device: left,
## right, up, down, act, leave and menu. Both halves of the keyboard count as a
## device of their own, so this reads physical keys and pad numbers and leaves the
## game's own actions (which any pad may press) alone.

const LEFT := "left"
const RIGHT := "right"
const PAD := "pad:"
const KEYS := {
	KEY_A: [LEFT, &"left"], KEY_D: [LEFT, &"right"], KEY_W: [LEFT, &"up"], KEY_S: [LEFT, &"down"],
	KEY_F: [LEFT, &"act"], KEY_SPACE: [LEFT, &"act"], KEY_Q: [LEFT, &"leave"],
	KEY_LEFT: [RIGHT, &"left"], KEY_RIGHT: [RIGHT, &"right"], KEY_UP: [RIGHT, &"up"], KEY_DOWN: [RIGHT, &"down"],
	KEY_ENTER: [RIGHT, &"act"], KEY_KP_ENTER: [RIGHT, &"act"], KEY_BACKSPACE: [RIGHT, &"leave"],
}
const BUTTONS := {
	JOY_BUTTON_A: &"act", JOY_BUTTON_X: &"act", JOY_BUTTON_B: &"leave", JOY_BUTTON_START: &"menu",
	JOY_BUTTON_DPAD_LEFT: &"left", JOY_BUTTON_DPAD_RIGHT: &"right", JOY_BUTTON_DPAD_UP: &"up", JOY_BUTTON_DPAD_DOWN: &"down",
}
const AXES := {JOY_AXIS_LEFT_X: [&"left", &"right"], JOY_AXIS_LEFT_Y: [&"up", &"down"]}
const PRESS := 0.55
const REST := 0.35
## What to print for a button: act, sideways, leave.
const CAPS := {LEFT: ["F", "A D", "Q"], RIGHT: ["Enter", "← →", "Backspace"], PAD: ["A", "左搖桿", "B"]}

## device -> button -> the keys or sticks that hold it down.
var _held: Dictionary = {}


## The kind of device a seat has: LEFT, RIGHT or PAD.
static func kind(device: String) -> String:
	return PAD if device.begins_with(PAD) else device


static func cap(device: String, button := &"act") -> String:
	var row: Array = CAPS.get(kind(device), ["", "", ""])
	return row[{&"act": 0, &"move": 1, &"leave": 2}.get(button, 0)]


static func device_name(device: String) -> String:
	return {LEFT: "鍵盤左邊", RIGHT: "鍵盤右邊", PAD: "手把"}.get(kind(device), "")


## Each entry is {device, button, pressed}; a stick that jumps across gives two.
func read(event: InputEvent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if event is InputEventKey:
		if event.echo: return out
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if key == KEY_ESCAPE: out.append({"device": "", "button": &"menu", "pressed": event.pressed})
		elif KEYS.has(key): _put(out, KEYS[key][0], KEYS[key][1], "key:%d" % key, event.pressed)
	elif event is InputEventJoypadButton and BUTTONS.has(event.button_index):
		_put(out, PAD + str(event.device), BUTTONS[event.button_index], "button:%d" % event.button_index, event.pressed)
	elif event is InputEventJoypadMotion and AXES.has(event.axis):
		var device := PAD + str(event.device)
		for side in 2:
			var push: float = event.axis_value * (1.0 if side == 1 else -1.0)
			var button: StringName = AXES[event.axis][side]
			var source := "axis:%d" % event.axis
			var down: bool = _held.get(device, {}).get(button, {}).has(source)
			_put(out, device, button, source, push > (REST if down else PRESS))
	return out


func is_held(device: String, button: StringName) -> bool:
	return not _held.get(device, {}).get(button, {}).is_empty()


## The device went away: let go of everything it held.
func drop(device: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for button: StringName in _held.get(device, {}):
		if not _held[device][button].is_empty(): out.append({"device": device, "button": button, "pressed": false})
	_held.erase(device)
	return out


func drop_all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for device: String in _held.keys(): out.append_array(drop(device))
	return out


func _put(out: Array[Dictionary], device: String, button: StringName, source: String, down: bool) -> void:
	var sources: Dictionary = _held.get_or_add(device, {}).get_or_add(button, {})
	var before := not sources.is_empty()
	if down: sources[source] = true
	else: sources.erase(source)
	if before == sources.is_empty(): out.append({"device": device, "button": button, "pressed": down})
