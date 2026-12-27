extends Node
## A whole evening of people playing together, from the title screen and back
## (MAIN-117): keys and pads sit down, leave, get lost and come back, the three
## games run, the group sticker goes into the album, and nothing else in the save
## has changed. Sends fake events per device.

const PrintCopy = preload("res://game/photo/print_copy.gd")
const MainScene = preload("res://game/main.tscn")
const TitleClock := preload("res://game/ui/title_clock.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Store = preload("res://game/photo/print_store.gd")
const TICK := 1.0 / 20.0

var _checks := 0
var _failures: Array[String] = []
var _main: Node
var _party: Control


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before the party test.")
		get_tree().quit(1)
		return
	# The park starts at the computer's hour; a check may not depend on it.
	TitleClock.pretend = 12.0
	_run.call_deferred()


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.coins = 37
	# A hero in the same coat as one of the regulars.
	Progress.appearance["hair"] = "bob"
	Progress.equipped["outfit"] = "outfit-navy"
	Progress.settings["reduced_motion"] = true
	Progress.save_progress()
	_main = MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(6)
	if not is_instance_valid(_main.title_screen): _main.show_title()
	await _frames(2)
	var before := _facts()
	await _check_door()
	await _check_lobby()
	await _check_games()
	await _check_photograph(before)
	await _check_full_album()
	await _check_everybody_gone()
	var voices := Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release audio")
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: people play together from the title and back, and only the sticker is new in the save (%d checks)" % _checks)
	get_tree().quit(0 if _failures.is_empty() else 1)


## Everything the save would write, without the stickers.
func _facts() -> Dictionary:
	var facts: Dictionary = {}
	for row: Dictionary in Progress.get_property_list():
		if row.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not str(row.name).begins_with("_") and row.name != "prints": facts[row.name] = var_to_str(Progress.get(row.name)) if not Progress.get(row.name) is Object else ""
	return facts


func _open() -> void:
	(_main.title_screen.find_child("TitleParty", true, false) as Button).pressed.emit()
	await _frames(2)
	_party = _main.ui.get_node_or_null("PartyScreen")


func _check_door() -> void:
	await _open()
	_check(_party != null and not _main.title_screen.visible and _main.modal_kind == "machine", "the title opens the lobby")
	if _party == null: return
	await _key(KEY_ESCAPE)
	_check(_main.title_screen.visible and _main.modal_kind == "" and get_viewport().gui_get_focus_owner() != null, "Esc in the lobby goes back to the title")
	await _open()


func _check_lobby() -> void:
	var crew: RefCounted = _party.crew
	_check_hero()
	await _key(KEY_F)
	await _key(KEY_ENTER)
	await _pad(3, JOY_BUTTON_A)
	_check(crew.humans() == ([0, 1, 2] as Array[int]) and crew.device(2) == "pad:3", "both halves of the keyboard and a pad sit down")
	await _key(KEY_BACKSPACE)
	_check(crew.humans() == ([0, 2] as Array[int]) and _party.mode == "lobby", "one press leaves the seat")
	Input.joy_connection_changed.emit(3, false)
	_check(crew.humans() == ([0] as Array[int]), "an unplugged pad gives its seat back")
	await _key(KEY_ENTER)
	await _pad(3, JOY_BUTTON_A)
	_check(crew.humans().size() == 3, "they can sit down again")
	await _key(KEY_F)
	_party._process(1.0)
	_check(_party.mode == "lobby", "it waits until everybody is ready")
	await _key(KEY_ENTER)
	await _pad(3, JOY_BUTTON_A)
	_party._process(1.0)
	_check(_party.mode == "play" and crew.players().size() == 4 and crew.is_cpu(3), "all ready starts the first game, the computer in the last seat")


## The first seat is the hero of the save, as a copy, and nobody else wears that coat.
func _check_hero() -> void:
	var cast: RefCounted = _party.cast
	_check(cast.has_hero and cast._dressed[0] == [Progress.appearance, Progress.equipped], "the first seat looks like the hero")
	_check(not is_same(cast._dressed[0][0], Progress.appearance) and not is_same(cast._dressed[0][1], Progress.equipped), "but only as a copy")
	var coats: Array = cast._dressed.map(func(row: Array) -> String: return row[1].outfit)
	for coat: String in coats: _check(coats.count(coat) == 1, "nobody wears the same coat: %s" % [coats])


func _check_games() -> void:
	var crew: RefCounted = _party.crew
	var played: Array[String] = []
	for index in 3:
		_check(_party.mode == "play" and _party.game == index, "game %d runs" % (index + 1))
		if _party.mode != "play": return
		played.append(_party.round_state.title)
		_advance(func() -> bool: return _party.round_state.phase == "play")
		_send_key(KEY_F, true)
		await _frames(1)
		_check(_party.round_state.held(0, &"act"), "a key reaches its own player")
		_check(not _party.round_state.held(1, &"act"), "and nobody else")
		_send_key(KEY_F, false)
		await _frames(1)
		if index == 1: await _check_leaving(crew)
		await _frames(2)
		_advance(func() -> bool: return _party.mode != "play")
		_check(_party.mode == "score" and _party.tally.games.size() == index + 1, "game %d gives points" % (index + 1))
		await _frames(2)
		_advance(func() -> bool: return _party.mode != "score")
	_check(played.size() == 3 and played[0] != played[1] and played[1] != played[2] and played[0] != played[2], "three different games")


func _check_leaving(crew: RefCounted) -> void:
	_send_pad(3, JOY_BUTTON_A, true)
	await _frames(1)
	Input.joy_connection_changed.emit(3, false)
	_check(crew.is_cpu(2) and not _party.paused and _party.mode == "play", "a lost pad does not stop the others")
	_check(not _party.hands.is_held("pad:3", &"act"), "and holds nothing any more")
	await _pad(3, JOY_BUTTON_A)
	_check(crew.is_human(2) and not _party.round_state.is_bot(2), "the pad takes its own seat back")
	await _key(KEY_BACKSPACE)
	_check(crew.is_human(1), "a short press does not throw anybody out of a game")
	_send_key(KEY_BACKSPACE, true)
	await _frames(1)
	for step in 20: _party._process(TICK)
	_send_key(KEY_BACKSPACE, false)
	await _frames(1)
	_check(crew.is_cpu(1) and _party.round_state.is_bot(1), "a long press leaves, and the computer plays on")
	await _key(KEY_ENTER)
	_check(crew.is_human(1), "and Enter comes back")
	await _key(KEY_ESCAPE)
	var clock: float = _party.round_state.clock
	_party._process(0.5)
	_check(_party.paused and _party.round_state.clock == clock and get_viewport().gui_get_focus_owner() is Button, "Esc stops the game with a card that keys can work")
	await _key(KEY_ESCAPE)
	_check(not _party.paused, "Esc again goes on")


func _check_photograph(before: Dictionary) -> void:
	_check(_party.mode == "booth" and _party.booth.winners == _party.tally.winners(), "everybody goes to the machine with the winner")
	if _party.mode != "booth": return
	_advance(func() -> bool: return _party.mode != "booth")
	await _until(func() -> bool: return _party.mode == "done")
	_check(_party.mode == "done" and Progress.prints.size() == 1, "the group sticker is in the album")
	_check(not Progress.prints.is_empty() and Progress.prints[0].source == "party" and "贏了" in Progress.prints[0].title, "and says who won")
	_check(_party.booth.shots.size() == 4 and not _party.booth.pranks.is_empty() and _party.booth.pranks.all(func(row: Dictionary) -> bool: return row.by in _party.booth.winners and row.on != row.by), "a winner stamped somebody else")
	await _check_copy()
	var after := _facts()
	for key: String in before: _check(after[key] == before[key], "playing together must not touch %s" % key)
	_party._process(2.0)
	await _key(KEY_F)
	_check(_party.mode == "lobby" and _party.crew.humans().size() == 3, "one press plays again with the same people")
	await _key(KEY_ESCAPE)
	_check(_main.title_screen.visible and _main.audio._active_context == "menu", "and back at the title")


## Pressing up makes a picture file of the group sticker (a renderer would have written
## the sticker itself; here a plain one stands in).
func _check_copy() -> void:
	PrintCopy.folder = OS.get_environment("SNAPLAND_SAVE_PATH").get_base_dir().path_join("copies")
	var frame := OS.get_environment("SNAPLAND_SAVE_PATH").get_base_dir().path_join("print-1798185000-1.png")
	var picture := Image.create(48, 60, false, Image.FORMAT_RGBA8)
	picture.fill(Color.PINK)
	picture.save_png(frame)
	var kept: Dictionary = _party.record.duplicate()
	_party.record = {"frame": "", "title": "合照"}
	_party._process(2.0)
	await _key(KEY_W)
	_check(_party._copied.is_empty(), "without a sticker there is nothing to take along")
	_party.record = {"frame": frame, "title": "合照"}
	await _key(KEY_W)
	await _frames(2)
	_check(FileAccess.file_exists(_party._copied) and "存好了" in _party._machine.closing_line, "one press up saves the sticker as a picture")
	_check(_party.mode == "done", "and stays on the page")
	_party.record = kept
	PrintCopy.folder = ""


func _check_full_album() -> void:
	var one: Dictionary = Progress.prints[0].duplicate(true)
	Progress.prints.clear()
	for index in Store.MAX_PRINTS:
		var row := one.duplicate(true)
		row.title = "舊的 %d" % index
		Progress.prints.append(row)
	for round_index in 2:
		await _open()
		await _key(KEY_F)
		await _key(KEY_F)
		_party._process(1.0)
		for index in 3:
			_party.round_state.scores = {0: 9, 1: 1, 2: 2, 3: 3}
			_party.round_state.phase = "over"
			_party._process(TICK)
			await _frames(1)
			_advance(func() -> bool: return _party.mode != "score")
		_advance(func() -> bool: return _party.mode != "booth")
		await _until(func() -> bool: return _party.mode == "keep")
		_check(_party.mode == "keep", "a full album asks first")
		_party._process(2.0)
		if round_index == 0:
			Input.joy_connection_changed.emit(0, false)
			await _pad(6, JOY_BUTTON_B)
			_check(_party.mode == "done" and Progress.prints.size() == Store.MAX_PRINTS and Progress.prints[0].title == "舊的 0", "any pad may say no, and every old sticker stays")
		else:
			await _key(KEY_D)
			await _key(KEY_F)
			_check(Progress.prints.size() == Store.MAX_PRINTS and Progress.prints[-1].source == "party" and not Progress.prints.any(func(row: Dictionary) -> bool: return row.title == "舊的 1"), "only the chosen one is swapped")
		await _key(KEY_ESCAPE)
		await _frames(2)


func _check_everybody_gone() -> void:
	await _open()
	await _pad(0, JOY_BUTTON_A)
	await _pad(0, JOY_BUTTON_A)
	_party._process(1.0)
	_check(_party.mode == "play", "one person can play with the computer")
	Input.joy_connection_changed.emit(0, false)
	_check(_party.paused, "it waits when nobody is left")
	await _pad(1, JOY_BUTTON_A)
	_check(not _party.paused and _party.crew.device(0) == "pad:1", "any key goes on from there")
	Input.joy_connection_changed.emit(1, false)
	await _frames(1)
	(_party.get_node("CenterContainer") if _party.has_node("CenterContainer") else _party).find_children("*", "Button", true, false)[-1].pressed.emit()
	await _frames(3)
	_check(_main.title_screen.visible and _main.ui.get_node_or_null("PartyScreen") == null, "the card leads out")
	Progress.prologue_seen = false
	Progress.intro_seen = false
	await _open()
	_check(not _party.cast.has_hero, "before the story has begun the first seat is one of the regulars")
	await _key(KEY_ESCAPE)


func _advance(until: Callable) -> void:
	for step in 2400:
		if until.call(): return
		_party._process(TICK)


func _until(done: Callable) -> void:
	for step in 120:
		if done.call(): return
		await get_tree().process_frame


func _key(code: Key) -> void:
	_send_key(code, true)
	await _frames(1)
	_send_key(code, false)
	await _frames(1)


func _send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _pad(id: int, button: JoyButton) -> void:
	_send_pad(id, button, true)
	await _frames(1)
	_send_pad(id, button, false)
	await _frames(1)


func _send_pad(id: int, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = id
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _frames(count: int) -> void:
	for index in count: await get_tree().process_frame


func _check(fine: bool, what: String) -> void:
	_checks += 1
	if not fine: _failures.append(what)
