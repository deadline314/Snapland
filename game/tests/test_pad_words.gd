extends Node
## Whoever holds a pad reads pad buttons everywhere (MAIN-132): every line of every
## minigame, lesson, instant game and other-space show, the ride, the staff card and the
## news of an island event. Picking the keyboard up again brings its keys back at once.

const MainScene = preload("res://game/main.tscn")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Prompts = preload("res://game/ui/input_prompts.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Rifts = preload("res://game/core/rift_catalog.gd")
const SideJobs = preload("res://game/core/side_jobs.gd")
const Fields = preload("res://game/world/field/field_registry.gd")
const Tutorials = preload("res://game/ui/tutorial_catalog.gd")
const ArcadeView = preload("res://game/minigames/arcade/arcade_view.gd")
const RideHud = preload("res://game/rides/ride_hud.gd")
const Hints = preload("res://game/ui/ui_hints.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
## Whatever only a keyboard or a mouse has. A lone capital may be a key too, except the
## pad's own A, B, X and Y.
const KEYBOARD := "空白|方向鍵|WASD|W A S D|Esc|Space|SPACE|Enter|Shift|Tab|滑鼠|鍵盤|[上下左右]鍵|(?<![A-Za-z0-9])[C-WZ](?![A-Za-z0-9])"
const PANELS := {
	"pause": ["_show_pause"], "ticket": ["_show_ticket"], "album": ["_show_album"], "map": ["_show_map"],
	"settings": ["_show_settings"], "wardrobe": ["_show_wardrobe"], "time": ["_show_time_panel"], "tasks": ["_show_tasks"],
	"achievements": ["_show_achievements"], "controls": ["_show_controls"], "quest": ["_show_quest", "quest-001"],
	"region games": ["_show_region_games"], "rift": ["_open_rift", "welcome", "底片層"],
	"rules of the first game": ["_show_game_rules", "game-001"], "rules of a harbour game": ["_show_game_rules", "game-018"],
	"rules of a hotel game": ["_show_game_rules", "game-086"],
}

## Words about the two devices themselves.
const BOTH: Array[String] = ["查鍵盤與手把按鍵", "鍵盤與手把", "看鍵盤的按鍵"]

var _checks := 0
var _failures: Array[String] = []
var _main: Node
var _keyboard := RegEx.create_from_string(KEYBOARD)


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before the pad words test.")
		get_tree().quit(1)
		return
	_run.call_deferred()


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings["unlock_all"] = true
	Progress.settings["reduced_motion"] = true
	get_window().size = Vector2i(1280, 720)
	_check_written_lines()
	_check_source()
	_main = MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(6)
	await _check_panels()
	await _check_settings()
	await _check_news()
	await _check_hud()
	var voices := Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release audio")
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: pad players read pad buttons, keyboard players read keys (%d checks)" % _checks)
	get_tree().quit(0 if _failures.is_empty() else 1)


## Every line that is written down somewhere and names a control.
func _check_written_lines() -> void:
	var told := FileAccess.open(OS.get_environment("SNAPLAND_PAD_WORDS_OUT"), FileAccess.WRITE) if not OS.get_environment("SNAPLAND_PAD_WORDS_OUT").is_empty() else null
	var rows: Array = Catalog.all_definitions() + SideJobs.all()
	for zone: String in Rifts.SHOWS: rows.append(Rifts.SHOWS[zone])
	for row: Dictionary in rows:
		for key: String in ["instructions", "goal"]: _line(str(row.id) + " " + key, row, key, told)
		var path := "res://game/minigames/arcade/%s_driver.gd" % str(row.mode)
		if not FileAccess.file_exists(path): continue
		# Read, not loaded: a hundred games with their pictures are not needed for two lines.
		var source := FileAccess.get_file_as_string(path)
		_line(str(row.id) + " verb", {"verb": _declared(source, "verb")}, "verb", told)
		_strip(str(row.id), _declared(source, "hint"), told)
	var lessons := Tutorials.new()
	for id: String in lessons.lesson_ids():
		for step: Dictionary in lessons.get_lesson(id).steps:
			for key: String in ["title", "goal", "input", "success"]: _line("lesson %s %s" % [id, key], step, key, told)
	for region: String in Fields.regions():
		for row: Dictionary in Fields.games(region):
			for key: String in ["hint", "prompt"]: _line(str(row.id) + " " + key, row, key, told)
	for table: Dictionary in [Hints.BY_NAME, Hints.BY_PREFIX, Hints.BY_TEXT]:
		for key: String in table:
			if key != "PauseControlsButton": _line("hint of " + key, table, key, told)
	Prompts.pad = true
	_check(Prompts.words("Back  ·  Esc") == "Back  ·  B", "the English back button names the pad's: " + Prompts.words("Back  ·  Esc"))
	_check(Prompts.words("A guest waits in the East Pier") == "A guest waits in the East Pier", "English words stay as they are")
	_check(Prompts.words("評價要拿到 A。") == "評價要拿到 A。", "a mark is not a button")
	Prompts.pad = false


func _declared(source: String, key: String) -> Variant:
	var found := RegEx.create_from_string("(?m)^\\s*%s = (.*)$" % key).search(source)
	var value: Variant = JSON.parse_string(found.get_string(1)) if found != null else null
	_check(value != null, "a game says its %s in one line" % key)
	return value if value != null else ("" if key == "verb" else [])


func _line(about: String, row: Dictionary, key: String, told: FileAccess) -> void:
	if not row.has(key): return
	Prompts.pad = false
	_check(Prompts.field(row, key) == str(row[key]), about + " is left alone for the keyboard")
	Prompts.pad = true
	var words := Prompts.field(row, key)
	if told != null and words != str(row[key]): told.store_line("%s | %s" % [about, words])
	_check(_clean(words), "%s names a key to a pad player: %s" % [about, words])
	_check(not words.is_empty() and not words.contains("\u0001") and not words.contains("  ") and not words.contains("手把"), "%s reads well: %s" % [about, words])
	Prompts.pad = false


## The control line at the foot of an arcade round, and the room it takes.
func _strip(id: String, hint: Array, told: FileAccess) -> void:
	Prompts.pad = false
	_check(ArcadeView.told_hint(hint) == hint, id + " keeps its keys for the keyboard")
	Prompts.pad = true
	var width := 10.0
	var pairs := ArcadeView.told_hint(hint)
	if told != null and pairs != hint: told.store_line("%s hint | %s" % [id, pairs])
	for pair: Array in pairs:
		_check(_clean(str(pair[0]) + "　" + str(pair[1])), "%s shows a key to a pad player: %s" % [id, pair])
		for index in 2: width += Paper.font().get_string_size(str(pair[index]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		width += 72.0
	_check(width < 1240.0, "%s: the control line fits (%d)" % [id, width])
	Prompts.pad = false


## A script that writes down a key's name has to ask which device is in use, or be one
## of those whose lines are told where they are drawn.
func _check_source() -> void:
	var literal := RegEx.create_from_string("\"[^\"]*(?:空白鍵|方向鍵|WASD|(?:按|用) ?(?:Esc|Space|Enter|Shift|Tab|[C-WZ])(?![A-Za-z]))[^\"]*\"")
	for path in _scripts("res://game"):
		if path.contains("/tests/") or path.contains("/review/") or path.ends_with("_driver.gd") or path.ends_with("input_prompts.gd") or path.get_file() in TOLD_LATER: continue
		var source := FileAccess.get_file_as_string(path)
		if literal.search(source) == null: continue
		_check(source.contains("Prompts.") or source.contains("Pad.on_pad"), "%s names a key and never asks for the pad: %s" % [path, literal.search(source).get_string()])


## The rules of the other-space shows, the places of the postcards, the bar over a ride
## and over the camera, the toast of the park, the album and the line of hints.
## The first lines of a game carry both and the session picks.
## combat_input.gd is what the fight asks for the name of a key.
## localization.gd keeps names of keys that nothing shows any more.
const TOLD_LATER: Array[String] = ["rift_catalog.gd", "postcard_stops.gd", "postcard_take.gd", "ride_hud.gd", "hand_camera.gd",
	"island_event_fireworks.gd", "island_event_shower.gd", "field_registry.gd", "localization.gd", "regional_visit.gd", "keepsake_panel.gd", "first_lines.gd", "combat_input.gd"]


func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".gd"): found.append(folder + "/" + name)
	for name in DirAccess.get_directories_at(folder): found.append_array(_scripts(folder + "/" + name))
	return found


func _check_panels() -> void:
	for id: String in PANELS:
		await _pick_up(false)
		_main.callv(PANELS[id][0], PANELS[id].slice(1))
		await _frames(4)
		var keys := _words(_main.overlay)
		await _pick_up(true)
		for text: String in _words(_main.overlay): _check(_clean(text) or text in BOTH, "%s names a key to a pad player: %s" % [id, text])
		_check_room(id)
		if id == "ticket": _check(str(_main.overlay.find_child("TicketQuickHelp", true, false).get("text")).begins_with("左搖桿"), "the staff card's foot names the pad")
		if id in ["album", "map", "ticket", "settings", "tasks", "controls"]:
			var back := _main.overlay.find_child("MenuBackButton", true, false) as Button
			_check(back != null and back.text.ends_with("B"), id + ": the way back is B")
		await _pick_up(false)
		_check(_words(_main.overlay) == keys, "%s has its keys back" % id)
		_main._close()
		await _frames(2)


## Nothing may be cut off after the words changed under it.
func _check_room(id: String) -> void:
	var screen := get_viewport().get_visible_rect().grow(1.0)
	for control: Control in _main.overlay.find_children("*", "Control", true, false):
		if not control.is_in_group(Prompts.FOLLOWERS) or not control.is_visible_in_tree(): continue
		_check(control.size.x + 1.0 >= control.get_combined_minimum_size().x and control.size.y + 1.0 >= control.get_combined_minimum_size().y, "%s: %s has room for its words" % [id, control.name])
		_check(screen.encloses(control.get_global_rect()), "%s: %s stays on the screen" % [id, control.name])


## Each page of the settings, and the list of keys turning into the pad's. The page for
## fights is where the keyboard's keys are chosen, so it keeps them.
func _check_settings() -> void:
	await _pick_up(true)
	_main._show_settings()
	for tab: String in ["audio", "play", "display", "controls", "text"]:
		(_main.overlay.find_child("SettingsTab_" + tab, true, false) as Button).pressed.emit()
		await _frames(3)
		for text: String in _words(_main.overlay): _check(_clean(text) or text == "手把沒有", "settings %s names a key to a pad player: %s" % [tab, text])
	(_main.overlay.find_child("SettingsTab_controls", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(_words(_main.overlay).has("手把操作") and _words(_main.overlay).has("左搖桿"), "the list of keys is the pad's")
	await _pick_up(false)
	await _frames(3)
	_check(_words(_main.overlay).has("鍵盤操作") and _words(_main.overlay).has("按住 Shift"), "and turns into the keyboard's")
	_main._close()


func _check_news() -> void:
	await _pick_up(false)
	for line: String in ["雨停了，有彩虹。按 E 或 P 拍下來。", "煙火來了。開到最大的時候按 E 或 P。"]:
		_main.island_events.say(line)
		_check(_main.toast.text.replace("\n", "") == line, "the news names the keys: " + _main.toast.text)
		await _pick_up(true)
		_check(_main.toast.text.contains("按 A") and _clean(_main.toast.text), "the news names the pad's button: " + _main.toast.text)
		await _pick_up(false)
		_check(_main.toast.text.replace("\n", "") == line, "and the keys again")


func _check_hud() -> void:
	await _pick_up(true)
	_check(_main.ticket_button.text.ends_with("Menu"), "the staff card in the corner: " + _main.ticket_button.text)
	await _pick_up(false)
	_check(_main.ticket_button.text.ends_with("M"), "and with the keyboard: " + _main.ticket_button.text)
	var ride := RideHud.new()
	for words: Array in [ride.asks, ride.leaves]: _check(not _clean(words[0]) and _clean(words[1]), "a ride names what the player holds: " + words[1])
	ride.free()


func _words(from: Node) -> Array[String]:
	var found: Array[String] = []
	for control: Control in from.find_children("*", "Control", true, false):
		if not control.is_visible_in_tree(): continue
		if control is Label or control is Button: found.append(control.text)
		if control is BaseButton: found.append(Prompts.words(Hints.of(control)))
	return found


func _pick_up(pad: bool) -> void:
	var event: InputEvent = InputEventJoypadButton.new() if pad else InputEventKey.new()
	if pad: event.button_index = JOY_BUTTON_GUIDE
	else: event.keycode = KEY_F24
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(3)
	_check(Prompts.pad == pad, "the device in use is noticed")


func _clean(text: String) -> bool:
	return _keyboard.search(text) == null


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
