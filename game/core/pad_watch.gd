extends Node
## Lets any gamepad play. The system numbers pads as it likes and may give the
## same pad another number after it was unplugged, so no action is tied to one.
## A pad that goes away sends no releases of its own: this lets go of whatever it
## still held and says so when it was the one in use.

## The pad the player was using is gone.
signal lost

const Prompts = preload("res://game/ui/input_prompts.gd")
const ANY_PAD := -1
## A stick this close to the middle is at rest.
const REST := 0.15

## Per pad number, the last event of every button and stick that is not at rest.
var _held: Dictionary[int, Dictionary] = {}


## Frees every pad binding from its pad number.
static func open_to_any_pad() -> void:
	for action in InputMap.get_actions():
		for bound: InputEvent in InputMap.action_get_events(action):
			if bound is InputEventJoypadButton or bound is InputEventJoypadMotion: bound.device = ANY_PAD


func _ready() -> void:
	# The window hears an event before any page can use it up.
	get_tree().root.window_input.connect(_note)
	Input.joy_connection_changed.connect(_on_connection)


func _note(event: InputEvent) -> void:
	Prompts.note(event)
	if event is InputEventJoypadButton: _mark(event, "button:%d" % event.button_index, event.pressed)
	elif event is InputEventJoypadMotion: _mark(event, "axis:%d" % event.axis, absf(event.axis_value) > REST)


func _mark(event: InputEvent, part: String, active: bool) -> void:
	if active: _held.get_or_add(event.device, {})[part] = event
	elif _held.has(event.device): _held[event.device].erase(part)


func _on_connection(device: int, connected: bool) -> void:
	if connected: return
	var held: Dictionary = _held.get(device, {})
	_held.erase(device)
	if Prompts.pad and Prompts.device == device:
		Prompts.forget_pad()
		lost.emit()
	for event: InputEvent in held.values():
		var rest: InputEvent = event.duplicate()
		if rest is InputEventJoypadMotion: rest.axis_value = 0.0
		else: rest.pressed = false
		Input.parse_input_event(rest)
