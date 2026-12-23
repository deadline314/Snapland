extends Node
## Pictures for the how-to pages, taken from real arcade rounds: two moments of
## ordinary play, then two right after something went wrong. Arguments after `--`:
##   keys=space,left (only these are pressed)  grip=mix|tap|hold  warm=1 (press them from the start)
##   games=game-049,circus  seed=3  phase=noon  after=0.5 (seconds between a mistake and its picture)
## tools/art/pack_lessons.py turns the ones somebody chose into tutorial pictures.
const Session = preload("res://game/minigames/session.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const PATIENCE := 32.0

var options := {"games": "circus", "seed": "3", "phase": "noon", "after": "0.5", "play": "4.5,12.0", "speed": "2.5", "keys": "", "grip": "mix", "warm": ""}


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
