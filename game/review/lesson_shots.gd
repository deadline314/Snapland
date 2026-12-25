extends Node
## Pictures for the how-to pages, taken from real arcade rounds: two moments of
## ordinary play, then two right after something went wrong. Arguments after `--`:
##   keys=space,left (only these are pressed)  grip=mix|tap|hold  warm=1 (press them from the start)
##   games=game-049,circus  seed=3  phase=noon  after=0.5 (seconds between a mistake and its picture)
## The first twelve games have no arcade driver. They are played by a steady hand and
## leave a row of pictures instead, named after the tenths of a second they were taken at:
##   games=welcome  every=1.5  until=30   or  marks=4.0,9.5 (only these)  speed=1
## tools/art/pack_lessons.py turns the ones somebody chose into tutorial pictures.
const Session = preload("res://game/minigames/session.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const SteadyPlayer = preload("res://game/tests/steady_player.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const PATIENCE := 32.0
## How long somebody thinks between two moves of a puzzle.
const THINKING := 1.1

var options := {"games": "circus", "seed": "3", "phase": "noon", "after": "0.5", "play": "4.5,12.0", "speed": "2.5", "keys": "", "grip": "mix", "warm": "", "every": "1.5", "until": "30", "marks": ""}

var _held: Key = KEY_NONE
var _until := 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty():
		push_error("Lesson shots need a GPU and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	var ids: Array[String] = []
	for token: String in options.games.split(","):
		if not Catalog.DATA_PATHS.has(token):
			ids.append(token)
			continue
		for row: Dictionary in Catalog.definitions(token): ids.append(str(row.id))
	Engine.time_scale = float(options.speed)
	# The whole game picks its typeface while starting; a lone round has to ask.
	Paper.font()
	for id in ids: await _visit(id, out)
	print("CAPTURED: lesson shots, %d games; acceptance requires image inspection" % ids.size())
	get_tree().quit(0)


func _visit(id: String, out: String) -> void:
	var session := Session.new()
	add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session.set_time_of_day(options.phase)
	session.strip_person = "harbor:2"
	session.start(id)
	if session.active_driver == null and id in Catalog.definitions("welcome").map(func(row: Dictionary) -> String: return str(row.id)):
		await _visit_first(session, id, out)
		return
	if session.active_driver == null or not "round_seed" in session.active_driver:
		push_warning("Lesson shots: %s has no arcade driver" % id)
		session.queue_free()
		return
	session.active_driver.round_seed = int(options.seed)
	session.reset_round()
	var pilot: RefCounted
	var path := "res://game/tests/test_%s.gd" % session.mode
	if ResourceLoader.exists(path):
		var constants: Dictionary = (load(path) as Script).get_script_constant_map()
		if constants.has("Pilot"): pilot = constants.Pilot.new()
		if pilot != null and "input_sink" in pilot: pilot.input_sink = session._unhandled_input
	var spent := 0.0
	var marks: Array = Array(options.play.split(",")).map(func(value: String) -> float: return value.to_float())
	for index in marks.size():
		while spent < float(marks[index]) and not session.ended:
			await get_tree().process_frame
			spent += get_process_delta_time()
			if not str(options.warm).is_empty() and str(session.active_driver.get("stage")) == "play": _fidget(session, spent)
			if pilot != null and str(session.active_driver.get("stage")) == "play": pilot.call("play", session.active_driver)
		await _save(out, id, "a%d" % (index + 1))
	# Now nobody helps: first hands off, then random keys, some of them held down.
	for number in 2:
		var before: int = session.mistakes
		var waited := 0.0
		_until = 0.0
		while session.mistakes == before and waited < PATIENCE and not session.ended:
			await get_tree().process_frame
			waited += get_process_delta_time()
			if waited > 4.0 or not str(options.warm).is_empty(): _fidget(session, waited)
		if session.mistakes == before: break
		waited = 0.0
		while waited < float(options.after):
			await get_tree().process_frame
			waited += get_process_delta_time()
		await _save(out, id, "b%d" % (number + 1))
	if _held != KEY_NONE: _key(session, _held, false)
	_held = KEY_NONE
	session.queue_free()
	await get_tree().process_frame


## One of the first twelve, played through its authored round.
func _visit_first(session: Control, id: String, out: String) -> void:
	var player := SteadyPlayer.new()
	var marks: Array = Array(str(options.marks).split(",", false)).map(func(value: String) -> float: return value.to_float())
	var every := float(options.every)
	if marks.is_empty(): marks = range(1, int(float(options.until) / every) + 1).map(func(step: int) -> float: return step * every)
	var spent := 0.0
	var thought := 0.0
	while not marks.is_empty() and not session.ended:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		spent += delta
		thought += delta
		if spent >= float(marks[0]):
			await _save(out, id, "%03d" % roundi(float(marks.pop_front()) * 10.0))
			if session.ended: break
		if session.mode == "balloon_delivery" and not session.balloon_started:
			# A few seconds to try the wind, then off.
			_first_push(session, player, spent)
			continue
		if session.mode == "kite_rings" and session.kite_model.ring_index == 4:
			# Rushes for the last ring, so the line gets as tight as the page warns about.
			player.hold(session, {KEY_UP: true, KEY_DOWN: false, KEY_SPACE: true})
			continue
		player.play(session)
		_puzzle(session, delta, thought)
		if thought >= THINKING: thought = 0.0
	player.let_go(session)
	session.queue_free()
	await get_tree().process_frame


func _first_push(session: Control, player: RefCounted, spent: float) -> void:
	player.hold(session, {KEY_RIGHT: spent > 0.8 and spent < 2.6, KEY_UP: spent > 1.6 and spent < 2.6})
	if spent > 5.0: session._launch_balloon()


## The next step of the puzzle's own answer, one at a time.
func _puzzle(session: Control, delta: float, thought: float) -> void:
	match str(session.mode):
		"flower_pipes":
			var model: RefCounted = session.pipe_model
			if thought < THINKING or model.connected or model.ended: return
			for cell in 16:
				if model.cells[cell] == int(model.orders[model.order_index].solution_cells[cell]): continue
				session._rotate_pipe_index(cell)
				return
		"bench_swap":
			var model: RefCounted = session.bench_model
			if thought < THINKING: return
			var pair: Array[int] = model._next_optimal_swap()
			if not pair.is_empty(): session._bench_key(pair[0] if model.selected_seat < 0 else pair[1] if model.selected_seat == pair[0] else pair[0])
		"shadow_alignment":
			var model: RefCounted = session.shadow_model
			if model.finished: return
			var place: Vector2 = model.round_solution(model.round)
			model._set_lamp_position(model.lamp_position.move_toward(place, delta * 0.35))
			session._sync_presentation()
			if model.lamp_position.is_equal_approx(place) and thought >= THINKING: session._on_shadow_shutter_requested()
		"melody_memory":
			var model: RefCounted = session.melody_model
			if model.phase == "active" and (not model._has_input_anchor or model._input_clock >= model._expected_input_time - 0.011): session._melody_input(model.phrases[model.phrase_index][model.input_index])


## Somebody who only presses keys: one down, up again, the next.
func _fidget(session: Control, now: float) -> void:
	if now <= _until: return
	if _held != KEY_NONE:
		_key(session, _held, false)
		_held = KEY_NONE
		_until = now + (0.07 if options.grip == "tap" else 0.4)
		return
	var keys: Array = [KEY_SPACE, KEY_LEFT, KEY_SPACE, KEY_RIGHT, KEY_UP, KEY_SPACE, KEY_DOWN]
	if not str(options.keys).is_empty(): keys = Array(str(options.keys).split(",")).map(func(named: String) -> Key: return OS.find_keycode_from_string(named))
	_held = keys[randi() % keys.size()]
	_key(session, _held, true)
	_until = now + {"tap": 0.07, "hold": 4.0}.get(options.grip, [0.15, 0.15, 2.5][randi() % 3])


## Through the input state too: holding games read that one.
func _key(session: Control, key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	if is_instance_valid(session): session._unhandled_input(event)


func _save(out: String, id: String, tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("%s-%s.png" % [id, tag]))
