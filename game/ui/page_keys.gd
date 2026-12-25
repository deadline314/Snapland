extends RefCounted
## The keys that turn pages in a menu without going to a button first: the shoulder
## buttons or Q and E for the page, the triggers for the kind of page.

const PULLED := 0.55
const LET_GO := 0.35

## Triggers that are down, per pad: a trigger reports every step of its way.
static var _down: Dictionary = {}


## -1 for the page before, 1 for the next one, 0 for anything else.
static func page(event: InputEvent) -> int:
	if event is InputEventJoypadButton and event.pressed:
		return -1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0
	if event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed and not event.alt_pressed:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return -1 if key == KEY_Q else 1 if key == KEY_E else 0
	return 0


## The same for the kind of page, once per pull.
static func shelf(event: InputEvent) -> int:
	if not event is InputEventJoypadMotion or not event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]: return 0
	var trigger := "%d:%d" % [event.device, event.axis]
	if event.axis_value < LET_GO: _down.erase(trigger)
	if event.axis_value < PULLED or _down.has(trigger): return 0
	_down[trigger] = true
	return -1 if event.axis == JOY_AXIS_TRIGGER_LEFT else 1
