extends RefCounted
## Which device the player last used, and what to print for each action on it.
## Hint lines, onboarding lines and the interact prompt all read from here, so a
## key cap never shows a letter to someone holding a gamepad.

const CAPS := {
	"move": ["WASD", "左搖桿"],
	"interact": ["E", "A"],
	"photo": ["R", "X"],
	"menu": ["Esc", "Menu"],
	"map": ["M", "Menu"],
	"confirm": ["Enter", "A"],
	"back": ["Esc", "B"],
	"attack": ["左鍵", "X"],
	"dodge": ["Space", "A"],
	"shutter": ["Q", "RB"],
}

static var pad := false
## Number of the pad used last; -1 before any.
static var device := -1


## Feed every input event through here; true when the device just changed.
static func note(event: InputEvent) -> bool:
	var using_pad := pad
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		using_pad = true
		device = event.device
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length_squared() > 4.0):
		using_pad = false
	if using_pad == pad:
		return false
	pad = using_pad
	return true


## The pad in use was unplugged: show keys again unless another pad is there.
static func forget_pad() -> void:
	device = -1
	pad = not Input.get_connected_joypads().is_empty()


## The line for whoever is playing: keys and mouse, or the gamepad.
static func pick(keys: String, on_pad: String) -> String:
	return on_pad if pad else keys


static func cap(action: String) -> String:
	var pair: Array = CAPS.get(action, [action, action])
	return str(pair[1 if pad else 0])
