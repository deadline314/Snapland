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


## Feed every input event through here; true when the device just changed.
static func note(event: InputEvent) -> bool:
	var using_pad := pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length_squared() > 4.0):
		using_pad = false
	if using_pad == pad:
		return false
	pad = using_pad
	return true


static func cap(action: String) -> String:
	var pair: Array = CAPS.get(action, [action, action])
	return str(pair[1 if pad else 0])
