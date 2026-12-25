extends "res://game/tests/test_welcome_deals.gd"
## The first twelve games on a gamepad alone (SG-164): every one is started, played to
## the end, paused and left with nothing but fake events of one pad, sent through the
## window the way a real pad's are, and the words on screen name the pad's buttons.

const Prompts := preload("res://game/ui/input_prompts.gd")
const Arcade := preload("res://game/minigames/arcade/arcade_driver.gd")
const Watch := preload("res://game/core/pad_watch.gd")
const PAD_NUMBER := 2
## Words that only somebody with a keyboard can use.
const KEYBOARD_WORDS := ["Space", "SPACE", "空白鍵", "Enter", "WASD", "Shift"]
const BUTTONS := {KEY_LEFT: JOY_BUTTON_DPAD_LEFT, KEY_RIGHT: JOY_BUTTON_DPAD_RIGHT, KEY_UP: JOY_BUTTON_DPAD_UP, KEY_DOWN: JOY_BUTTON_DPAD_DOWN,
	KEY_SPACE: JOY_BUTTON_A, KEY_E: JOY_BUTTON_X, KEY_ENTER: JOY_BUTTON_X}

## The steady player with a pad in its hands instead of the keyboard.
class PadPlayer extends SteadyPlayer:
	var press: Callable

	func _key(session: Control, code: int, down: bool) -> void:
		if _held.has(code) == down: return
		if down: _held[code] = true
		else: _held.erase(code)
		if session.mode == "crowd_traffic": press.call(JOY_BUTTON_DPAD_LEFT if code == KEY_Q else JOY_BUTTON_DPAD_RIGHT, down)
		else: press.call(BUTTONS[code], down)

var _left := false


func _run() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Welcome pad tests need an isolated SNAPLAND_SAVE_PATH")
		quit(1)
		return
	# The game itself adds A to "accept" while it starts (main.gd).
	var accept := InputEventJoypadButton.new()
	accept.button_index = JOY_BUTTON_A
	if not InputMap.action_has_event(&"ui_accept", accept): InputMap.action_add_event(&"ui_accept", accept)
	Watch.open_to_any_pad()
	root.add_child(Watch.new())
	await process_frame
	for number in range(1, 13):
		var id := "game-%03d" % number
		await _pause_and_leave(id)
		await _play_through(id)
	await _slanted_stick()
	_leave_the_dance_floor()
	if _failures == 0: print("PASS: welcome games on a pad")
	quit(1 if _failures > 0 else 0)


func _begin(id: String) -> Control:
	_player = PadPlayer.new()
	_player.press = _press
	var session: Control = Session.new()
	session.size = Vector2(1280, 720)
	root.add_child(session)
	session.set_process(false)
	session.reduced_motion = true
	session.start(id)
	await process_frame
	return session


## Start pauses, A carries on, Start pauses again, and the menu lets go of the round.
func _pause_and_leave(id: String) -> void:
	var session := await _begin(id)
	_left = false
	session.cancelled.connect(func() -> void: _left = true)
	_press(JOY_BUTTON_DPAD_LEFT, true)
	_press(JOY_BUTTON_DPAD_LEFT, false)
	session._process(STEP)
	_expect(Prompts.pad, id + " knows a pad is playing")
	for word: String in KEYBOARD_WORDS: _expect(not str(session.prompt).contains(word), "%s says %s to a pad player" % [id, word])
	_expect(root.gui_get_focus_owner() == null or not root.gui_get_focus_owner() is BaseButton, id + ": the d-pad plays and does not walk over the buttons")
	_press(JOY_BUTTON_A, true)
	_press(JOY_BUTTON_START, true)
	_press(JOY_BUTTON_START, false)
	_expect(session.paused, id + " pauses with Start")
	_expect(session._pad_held.is_empty(), id + " lets go of everything in the pause")
	_press(JOY_BUTTON_A, false)
	await _settle()
	_expect(root.gui_get_focus_owner() is BaseButton, id + ": the pause menu is ready for the pad")
	_tap(JOY_BUTTON_A)
	await _settle()
	_expect(not session.paused, id + " carries on with A")
	_tap(JOY_BUTTON_START)
	await _settle()
	_expect(session.paused, id + " pauses again")
	for step in 8:
		var chosen := root.gui_get_focus_owner()
		if chosen != null and chosen.name == "LeaveButton": break
		_tap(JOY_BUTTON_DPAD_DOWN)
		await process_frame
	_tap(JOY_BUTTON_A)
	await _settle()
	_expect(root.gui_get_focus_owner() is Button and (root.gui_get_focus_owner() as Button).text == "確定", id + ": the question is ready for the pad")
	_tap(JOY_BUTTON_A)
	await _settle()
	_expect(_left, id + " can be left with the pad")
	session.free()


func _play_through(id: String) -> void:
	var session := await _begin(id)
	if session.mode == "balloon_delivery":
		_expect(not session.balloon_started, id + " waits for the player")
		_tap(JOY_BUTTON_X)
		_expect(session.balloon_started, id + " sets off with X")
	match str(session.mode):
		"flower_pipes": _pipes_by_pad(session)
		"bench_swap": _bench_by_pad(session)
		"shadow_alignment": _shadow_by_pad(session)
		"melody_memory": _melody_by_pad(session)
		_:
			var spent := 0.0
			while not session.ended and spent < 90.0:
				_player.play(session)
				_time(session)
				spent += STEP
	_player.let_go(session)
	_expect(session.ended and session.won, "%s is played to the end on a pad (score %d)" % [id, session.score])
	session.free()


func _pipes_by_pad(session: Control) -> void:
	var spent := 0.0
	var model: RefCounted = session.pipe_model
	while not session.ended and spent < 90.0:
		if not model.connected:
			var order: Dictionary = model.orders[model.order_index]
			for cell in 16:
				if int(order.solution_cells[cell]) == 0: continue
				while session.pipe_cursor / 4 < cell / 4: _tap(JOY_BUTTON_DPAD_DOWN)
				while session.pipe_cursor / 4 > cell / 4: _tap(JOY_BUTTON_DPAD_UP)
				while session.pipe_cursor < cell: _tap(JOY_BUTTON_DPAD_RIGHT)
				while session.pipe_cursor > cell: _tap(JOY_BUTTON_DPAD_LEFT)
				for turn in 4:
					if model.connected or model.cells[cell] == int(order.solution_cells[cell]): break
					_tap(JOY_BUTTON_A)
		_time(session)
		spent += STEP


func _bench_by_pad(session: Control) -> void:
	var spent := 0.0
	var model: RefCounted = session.bench_model
	while not session.ended and spent < 90.0:
		var pair: Array[int] = model._next_optimal_swap()
		if not pair.is_empty():
			for seat in pair:
				for step in 6:
					if session.presentation._keyboard_seat == seat: break
					_tap(JOY_BUTTON_DPAD_RIGHT)
				_tap(JOY_BUTTON_A)
		_time(session, 6)
		spent += STEP * 6


func _shadow_by_pad(session: Control) -> void:
	var spent := 0.0
	var model: RefCounted = session.shadow_model
	while not session.ended and spent < 90.0:
		var off: Vector2 = model.round_solution(int(model.snapshot().round)) - model.lamp_position
		var fits := absf(off.x) <= 0.045 and absf(off.y) <= 0.045
		_player.hold(session, {KEY_LEFT: off.x < -0.03, KEY_RIGHT: off.x > 0.03, KEY_UP: off.y > 0.03, KEY_DOWN: off.y < -0.03, KEY_E: off.length() < 0.2})
		if fits: _tap(JOY_BUTTON_A)
		if is_instance_valid(session.presentation): session.presentation._process(STEP)
		_time(session)
		spent += STEP


func _melody_by_pad(session: Control) -> void:
	var spent := 0.0
	var model: RefCounted = session.melody_model
	var asked := false
	while not session.ended and spent < 120.0:
		if model.phase == "active":
			if not asked:
				asked = true
				_tap(JOY_BUTTON_X)
				_expect(int(model.replay_count) == 1, "game-012 plays the tune again with X")
			elif not model._has_input_anchor or model._input_clock >= model._expected_input_time - 0.02:
				_tap([JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT][model.phrases[model.phrase_index][model.input_index]])
		_time(session)
		spent += STEP


## A slanted push of the stick is one choice, and letting go is not another.
func _slanted_stick() -> void:
	var session := await _begin("game-007")
	_stick(0.9, 0.0)
	_stick(0.9, 0.85)
	_stick(0.7, 0.9)
	_expect(session.pipe_cursor == 1, "a slanted stick moves one pipe (%d)" % session.pipe_cursor)
	_stick(0.0, 0.0)
	_stick(0.0, 0.9)
	_expect(session.pipe_cursor == 5, "the next push moves on (%d)" % session.pipe_cursor)
	_stick(0.0, 0.0)
	session.free()


func _time(session: Control, frames := 1) -> void:
	for frame in frames: session._process(STEP)


func _tap(button: JoyButton) -> void:
	_press(button, true)
	_press(button, false)


func _press(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = PAD_NUMBER
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _stick(x: float, y: float) -> void:
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var event := InputEventJoypadMotion.new()
		event.device = PAD_NUMBER
		event.axis = axis
		event.axis_value = x if axis == JOY_AXIS_LEFT_X else y
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _settle() -> void:
	for frame in 3: await process_frame
