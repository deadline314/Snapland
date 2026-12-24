extends Node
## One player, any pad: whatever number the system gives a gamepad, it plays; a
## pad that goes away lets go of everything it held and stops the round; the next
## pad or the keyboard carries on (MAIN-115). Sends fake events per device.

const MainScene = preload("res://game/main.tscn")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Fight = preload("res://game/combat/combat_session.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Prompts = preload("res://game/ui/input_prompts.gd")
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"interact", &"pause",
	&"ui_accept", &"ui_left", &"ui_right", &"ui_up", &"ui_down"]
const ARCADE := "game-025"

class Flow extends Node:
	var fight: Control

var _checks := 0
var _failures: Array[String] = []
var _main: Node


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before the pad test.")
		get_tree().quit(1)
		return
	_run.call_deferred()


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.settings["unlock_all"] = true
	Progress.prologue_seen = true
	Progress.settings["reduced_motion"] = true
	_main = MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(6)
	_check_bindings()
	await _check_walk()
	await _check_camera()
	await _check_round()
	await _check_idle_pad()
	await _check_fight()
	var voices := Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release audio")
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: any pad plays, a lost pad lets go and stops the round, the next one carries on (%d checks)" % _checks)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check_bindings() -> void:
	for action in ACTIONS:
		var pads := 0
		for bound: InputEvent in InputMap.action_get_events(action):
			if not (bound is InputEventJoypadButton or bound is InputEventJoypadMotion): continue
			pads += 1
			for device in [0, 1, 5]:
				var event: InputEvent = bound.duplicate()
				event.device = device
				if event is InputEventJoypadButton: event.pressed = true
				_check(event.is_action_pressed(action), "%s answers pad %d (%s, bound to %d)" % [action, device, bound.get_class(), bound.device])
		_check(pads > 0, "%s has a pad binding" % action)


## The stick is pushed on pad 1, and the pad goes away with the stick still over.
func _check_walk() -> void:
	await _stick(1, 1.0)
	_check(_push().x > 0.5, "pad 1 walks")
	await _unplug(1)
	_check(_push().is_zero_approx(), "a lost pad stops walking")
	_check(not Prompts.pad, "the keys on screen go back to the keyboard")
	await _stick(3, -1.0)
	_check(_push().x < -0.5, "the pad walks again under another number")
	_check(Prompts.pad, "the keys on screen follow the pad")
	await _stick(3, 0.0)


## The hand camera follows the pad in use, not the first one.
func _check_camera() -> void:
	await _tap(2, JOY_BUTTON_X)
	_check(_main.modal_kind == "camera", "X on pad 2 raises the camera")
	if _main.modal_kind != "camera": return
	var camera: Control = _main.photo_park.camera
	await _frames(20)
	var turn: float = camera.turn
	await _stick(2, 1.0)
	_check(camera.turn > turn, "the stick of pad 2 turns the camera")
	await _stick(2, 0.0)
	var height: float = camera.height
	await _button(2, JOY_BUTTON_RIGHT_SHOULDER, true)
	_check(not is_equal_approx(camera.height, height), "RB on pad 2 zooms")
	await _button(2, JOY_BUTTON_RIGHT_SHOULDER, false)
	await _tap(2, JOY_BUTTON_B)
	for frame in 300:
		if _main.modal_kind == "": break
		await get_tree().process_frame
	_check(_main.modal_kind == "", "B on pad 2 puts the camera away")


func _check_round() -> void:
	Progress.current_region = Catalog.identity(ARCADE).zone
	_main._launch_game(ARCADE, false, true)
	await _frames(4)
	var played: Node = _main.session
	_check(played != null and played.active_driver != null, "a minigame opens")
	if played == null or played.active_driver == null: return
	await _button(2, JOY_BUTTON_A, true)
	_check(played.active_driver._held.size() == 1, "pad 2 holds the action key")
	await _unplug(2)
	_check(played.paused, "losing the pad in use pauses the round")
	_check(played.active_driver._held.is_empty(), "nothing stays held")
	var clock: float = played.active_driver.clock
	await _frames(6)
	_check(is_equal_approx(played.active_driver.clock, clock), "the clock waits")
	await _tap(0, JOY_BUTTON_A)
	_check(not played.paused, "A on another pad carries on")
	await _tap(0, JOY_BUTTON_START)
	_check(played.paused, "Start pauses a minigame")
	await _tap(0, JOY_BUTTON_START)
	_check(not played.paused, "Start carries on")


## Someone plays on the keyboard while a pad lies on the table.
func _check_idle_pad() -> void:
	var played: Node = _main.session
	if played == null or played.active_driver == null: return
	await _button(1, JOY_BUTTON_A, true)
	await _key(KEY_SPACE, true)
	_check(played.active_driver._held.size() == 2, "keyboard and pad both hold")
	await _unplug(1)
	_check(not played.paused, "losing a pad nobody uses does not stop the round")
	_check(played.active_driver._held.size() == 1, "only the lost pad lets go")
	_check(not Prompts.pad, "the keys on screen stay with the keyboard")
	await _key(KEY_SPACE, false)
	_main._cancel_game(false)
	await _frames(4)


func _check_fight() -> void:
	var fight := Fight.new()
	fight.encounter = {"name": "測試"}
	fight.phase = Fight.Phase.FIGHT
	var flow := Flow.new()
	flow.fight = fight
	var before: Node = _main.encounters
	_main.encounters = flow
	_main.add_child(fight)
	fight.set_process(false)
	# The fight's own keys need a model; the stick only tells which pad is in use.
	await _stick(4, 1.0)
	await _unplug(4)
	_check(fight.paused, "losing the pad in use pauses a fight")
	_main.encounters = before
	fight.queue_free()
	flow.free()
	await _frames(2)


func _push() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _stick(device: int, push: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = push
	await _send(event)


func _button(device: int, button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = down
	await _send(event)


func _tap(device: int, button: JoyButton) -> void:
	await _button(device, button, true)
	await _button(device, button, false)


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	await _send(event)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(3)


func _unplug(device: int) -> void:
	Input.joy_connection_changed.emit(device, false)
	Input.flush_buffered_events()
	await _frames(3)


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
