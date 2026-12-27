extends Node
## Walks through a whole evening of people playing together, from the title screen
## to the group sticker in the album, by sending real key and pad events. The hands
## are a script: this shows that the screens hang together and what they look like,
## not that anybody had fun.
## Arguments after `--`: `seed=4 people=3 lost=1 stop=score|booth|... speed=4 skip=2`
## (skip: that many games are over at once; games=chairs,duck,fish: these instead of a draw).
## With SNAPLAND_CAPTURE_DIR set, pictures of the interesting moments are kept there.
const MainScene := preload("res://game/main.tscn")
const LIMIT_SECONDS := 240.0

var options := {"seed": "4", "people": "3", "lost": "1", "stop": "", "speed": "1", "skip": "0", "games": ""}
var main: Node
var party: Control
var out := ""
var clock := 0.0
## device -> button -> true, as the script holds them now.
var _down: Dictionary = {}
var _devices: Array[String] = []
var _next: Dictionary = {}
var _dice := RandomNumberGenerator.new()
var _last := ""
var _since := 0.0
var _taken: Dictionary = {}
var _dropped := false
var _back := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("The party tour needs an isolated SNAPLAND_SAVE_PATH")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	_dice.seed = int(options.seed)
	_devices.assign(["left", "right", "pad:0", "pad:1"].slice(0, clampi(int(options.people), 1, 4)))
	Engine.time_scale = float(options.speed)
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings["fullscreen"] = false
	# A hero that nobody can take for one of the regulars.
	Progress.appearance.merge({"hair": "bob", "hair_color": "ink"}, true)
	Progress.equipped.merge({"outfit": "outfit-navy", "hat": "hat-straw"}, true)
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _wait(0.6)
	if not is_instance_valid(main.title_screen): main.show_title()
	(main.title_screen.find_child("TitleParty", true, false) as Button).grab_focus()
	await _wait(1.3)
	await _shoot("title")
	(main.title_screen.find_child("TitleParty", true, false) as Button).pressed.emit()
	party = main.ui.get_node("PartyScreen")
	party._dice.seed = int(options.seed)
	if not options.games.is_empty():
		var wanted: Array[Dictionary] = party.Games.named(options.games.split(","))
		wanted.reverse()
		party.games._bag = wanted
	await _wait(1.2)
	for device in _devices:
		await _tap(device, &"act")
		await _wait(0.7)
	_shoot("lobby")
	await _wait(0.4)
	for device in _devices:
		await _tap(device, &"act")
		await _wait(0.25)
	while party.mode == "lobby" and clock < LIMIT_SECONDS: await get_tree().process_frame
	while is_instance_valid(party) and party.mode != "done" and clock < LIMIT_SECONDS:
		await get_tree().process_frame
		_play(get_process_delta_time())
		if options.stop == _name(): break
	await _wait(1.9)
	_shoot("done")
	await _wait(1.2)
	print("PARTY: %s after %.1f s, %d stickers in the album, winners %s, pranks %s" % [_name(), clock, Progress.prints.size(), party.booth.winners if party.booth != null else [], party.booth.pranks if party.booth != null else []])
	if options.stop.is_empty():
		await _tap("left", &"leave")
		await _wait(1.6)
		_shoot("album")
	get_tree().quit(0)


func _name() -> String:
	if not is_instance_valid(party): return ""
	return party.evening[party.game].id if party.mode == "play" else party.mode


func _process(delta: float) -> void: clock += delta


func _wait(seconds: float) -> void:
	var until := clock + seconds
	while clock < until: await get_tree().process_frame


func _tap(device: String, button: StringName) -> void:
	_send(device, button, true)
	await _wait(0.12)
	_send(device, button, false)


func _send(device: String, button: StringName, pressed: bool) -> void:
	if _down.get_or_add(device, {}).has(button) == pressed: return
	if pressed: _down[device][button] = true
	else: _down[device].erase(button)
	var event: InputEvent
	if device.begins_with("pad:"):
		event = InputEventJoypadButton.new()
		event.device = int(device.trim_prefix("pad:"))
		event.button_index = {&"act": JOY_BUTTON_A, &"leave": JOY_BUTTON_B, &"left": JOY_BUTTON_DPAD_LEFT, &"right": JOY_BUTTON_DPAD_RIGHT, &"up": JOY_BUTTON_DPAD_UP, &"down": JOY_BUTTON_DPAD_DOWN}[button]
	else:
		event = InputEventKey.new()
		var keys := {&"act": KEY_F, &"leave": KEY_Q, &"left": KEY_A, &"right": KEY_D, &"up": KEY_W, &"down": KEY_S} if device == "left" else {&"act": KEY_ENTER, &"leave": KEY_BACKSPACE, &"left": KEY_LEFT, &"right": KEY_RIGHT, &"up": KEY_UP, &"down": KEY_DOWN}
		event.physical_keycode = keys[button]
		event.keycode = keys[button]
	event.pressed = pressed
	Input.parse_input_event(event)


## The scripted hands look at the same things the computer's do.
func _play(delta: float) -> void:
	var here := _name()
	if here != _last:
		print("SCENE %s %.2f" % [here, clock])
		_last = here
		_since = 0.0
		for device in _devices:
			for button: StringName in _down.get(device, {}).keys(): _send(device, button, false)
	_since += delta
	if party.mode == "play": _play_round()
	else: _play_booth(delta)
	_lose_a_pad()
	_pictures()


func _play_round() -> void:
	var rules: RefCounted = party.round_state
	if rules.phase != "play": return
	if party.game < int(options.skip):
		for seat: int in rules.seats: rules.scores[seat] = _dice.randi_range(1, 99)
		rules.phase = "over"
		return
	for device in _devices:
		var seat: int = party.crew.seat_of(device)
		if seat < 0: continue
		var want: Array[StringName] = rules._bot(seat, get_process_delta_time())
		for button: StringName in [&"left", &"right", &"act"]: _send(device, button, button in want)


func _play_booth(delta: float) -> void:
	for device in _devices:
		for button: StringName in _down.get(device, {}).keys(): _send(device, button, false)
		_next[device] = float(_next.get(device, _dice.randf_range(0.3, 1.0))) - delta
		if _next[device] > 0.0: continue
		_next[device] = _dice.randf_range(0.5, 1.1)
		if party.mode != "booth": continue
		if party.booth.phase == "shoot": _send(device, &"act" if _dice.randf() < 0.35 else &"right", true)
		elif party.booth.phase == "choose": _send(device, &"act" if party.booth.time > 3.6 else [&"right", &"down"][_dice.randi_range(0, 1)], true)


## In the second game somebody trips over the cable, and plugs it in again.
func _lose_a_pad() -> void:
	if options.lost != "1" or not _devices.has("pad:0") or party.mode != "play" or party.game != 1: return
	if not _dropped and party.round_state.play_time > 4.0:
		_dropped = true
		_down.erase("pad:0")
		Input.joy_connection_changed.emit(0, false)
	elif _dropped and not _back and party.round_state.play_time > 8.0:
		_back = true
		_send("pad:0", &"act", true)


func _pictures() -> void:
	match _name():
		"balloon": if party.round_state.play_time > 8.0: _shoot("balloon")
		"director": if party.round_state.play_time > 5.0: _shoot("director")
		"squeeze": if party.round_state.play_time > 15.0: _shoot("squeeze")
		"chairs", "fish", "stare", "duck", "treats":
			# A look every few seconds, and one of the first thing that goes wrong.
			if party.round_state.clock < 3.0 and party.round_state.clock > 1.0: _shoot(_name() + "-0")
			elif party.round_state.play_time > 0.5 and not party.round_state.word.good and party.round_state.clock - party.round_state.word.at > 0.5: _shoot(_name() + "-oops")
			elif party.round_state.play_time > 0.5: _shoot("%s-%d" % [_name(), 1 + int(party.round_state.play_time / 5.0)])
		"score": if _since > 2.6: _shoot("score-%d" % party.game)
		"booth":
			var state: RefCounted = party.booth
			if state.phase == "shoot" and state.shots.size() == 2 and state.left() > 0.4 and state.left() < 1.6: _shoot("booth")
			elif state.phase == "choose" and state.time > 2.4: _shoot("choose")
			elif state.phase == "slam" and state.time > 0.8: _shoot("slam")


func _shoot(title: String) -> void:
	if out.is_empty() or _taken.has(title) or DisplayServer.get_name() == "headless": return
	_taken[title] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(title + ".png"))
