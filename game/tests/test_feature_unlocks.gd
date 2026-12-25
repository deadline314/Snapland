extends Node
## Features open one by one (game/data/feature_unlocks.json): in the planned order for
## a new save, all at once for a save from before or with the setting on, the same
## after a restart, and never later than the first line that mentions them.
## Runs without a display.
const MainScene := preload("res://game/main.tscn")
const TitleClock := preload("res://game/ui/title_clock.gd")
const Unlocks := preload("res://game/core/feature_unlocks.gd")
const FirstLoop := preload("res://game/story/first_loop.gd")
const NextStop := preload("res://game/story/next_stop.gd")
const Wishes := preload("res://game/photo/photo_wishes.gd")
const Lessons := preload("res://game/ui/coach_lessons.gd")
const StoryDirector := preload("res://game/story/story_director.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
const Machine := preload("res://game/photo/sticker_machine.gd")

## What a player has done -> what that opens, step by step along the note's own way.
## A step holds everything counted so far; this is the table in
## design/08-photo-park/feature-unlocks.md, kept as a check.
const ROUTE := [
	[{}, []],
	[{"reported": 1, "cards": 1}, ["album", "camera"]],
	[{"cards": 2}, []],
	[{"prints": 1}, ["rides", "fights", "pen"]],
	[{"met": 1, "fights": 1}, ["dorm", "film"]],
	[{"jobs": 1}, ["tasks"]],
	[{"cards": 3}, ["achievements"]],
	[{"cards": 4}, ["wardrobe"]],
	[{"cards": 5}, []],
	[{"prints": 2, "rides": 1}, ["frames", "time", "events"]],
	[{"cards": 6}, []],
	[{"registered": 1}, ["ticket", "thief", "replay"]],
	[{"regions": 1}, ["wishes", "jobs"]],
	[{"prints": 3}, ["story_strip"]],
	[{"cards": 9}, ["strip"]],
	[{"cards": 12}, ["marathon"]],
	[{"cards": 24}, ["party"]],
]
const PAUSE_START := ["PauseResumeButton", "PauseMapButton", "PauseAlbumButton", "PauseControlsButton", "PauseSettingsButton"]
## Never locked: how to go on, where to go, saving, settings and the keys.
const ALWAYS := ["PauseResumeButton", "PauseMapButton", "PauseControlsButton", "PauseSettingsButton", "PauseQuitButton"]
const NEWS_LONGEST := 44

var _failures: Array[String] = []
var _main: Node


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Set SNAPLAND_SAVE_PATH to an isolated test profile before running feature unlock checks.")
		get_tree().quit(1)
		return
	# The park starts at the computer's hour; a check may not depend on it.
	TitleClock.pretend = 12.0
	_run.call_deferred()


func _run() -> void:
	_check_table()
	_check_route()
	_check_mentions()
	_check_saves()
	_check_setting()
	await _check_park()
	if _failures.is_empty():
		print("PASS: feature unlocks, %d features in order, earlier saves, restarts, the setting and every mention" % Unlocks.rows().size())
		get_tree().quit(0)
		return
	for failure in _failures: push_error(failure)
	get_tree().quit(1)


# --- The table --------------------------------------------------------------------

func _check_table() -> void:
	var ids := {}
	_check(Unlocks.rows().size() >= 20, "the table is read")
	for row in Unlocks.rows():
		_check(not ids.has(row.id), "%s is in the table once" % row.id)
		ids[row.id] = true
		for key: String in ["name", "place", "news", "soon"]: _check(row.get(key) is String, "%s says its %s" % [row.id, key])
		_check(not str(row.name).is_empty() and not str(row.place).is_empty(), "%s has a name and a place" % row.id)
		_check(row.get("words") is Array and not row.words.is_empty(), "%s knows how texts call it" % row.id)
		_check(str(row.news).length() <= NEWS_LONGEST, "%s is announced in one line: %d" % [row.id, str(row.news).length()])
		_check(not row.when.is_empty(), "%s opens some day" % row.id)
		for group: Dictionary in row.when:
			for name: String in group: _check(name in Unlocks.MEASURES and int(group[name]) > 0, "%s waits for something that is counted: %s" % [row.id, name])
	_check(Unlocks.is_open("no-such-feature", Progress), "an unknown name never locks anybody out")


func _done(steps: int) -> Dictionary:
	var done := {}
	for index in steps: done.merge(ROUTE[index][0], true)
	return done


func _open_with(done: Dictionary) -> Array:
	var open := []
	for row in Unlocks.rows():
		if Unlocks.holds(row.when, func(name: String) -> int: return int(done.get(name, 0))): open.append(row.id)
	return open


func _check_route() -> void:
	var open := []
	for index in ROUTE.size():
		var now := _open_with(_done(index + 1))
		var fresh := now.filter(func(id: String) -> bool: return not open.has(id))
		var wanted: Array = (ROUTE[index][1] as Array).duplicate()
		fresh.sort()
		wanted.sort()
		_check(fresh == wanted, "step %d %s opens %s, not %s" % [index, ROUTE[index][0], wanted, fresh])
		_check(open.all(func(id: String) -> bool: return now.has(id)), "nothing closes again at step %d" % index)
		open = now
	_check(open.size() == Unlocks.rows().size(), "everything is open well before the end")


# --- What is said and when --------------------------------------------------------------

func _check_words(text: String, open: Array, where: String) -> void:
	for row in Unlocks.rows():
		if open.has(row.id): continue
		for word: String in row.words: _check(not text.contains(word), "%s mentions %s before it is open: %s" % [where, row.name, text])


## Every line that can ask for something, at the least progress it can appear with.
func _check_mentions() -> void:
	# The note, along the whole way.
	var photos := {}
	for index in ROUTE.size():
		var done := _done(index + 1)
		if done.has("reported"): photos[FirstLoop.REPORT] = true
		if int(done.get("cards", 0)) >= 2: photos["photo-welcome-game-3"] = true
		var open := _open_with(done)
		for witness: int in ([0] if not done.has("jobs") else [0, 1, 2, 3]):
			for guarantor: int in ([0] if not done.has("jobs") else [0, 1, 2, 3]):
				for fought: bool in [false, true]:
					var stop := NextStop.pick({"region": "welcome", "cards": int(done.get("cards", 0)), "photos": photos, "steps": {"quest-002": witness, "quest-001": guarantor},
						"goals": _goals(), "prints": int(done.get("prints", 0)), "powered": open.has("rides"), "rides": int(done.get("rides", 0)), "fought": fought,
						"registered": done.has("registered"), "errand": -1, "here": Vector3.ZERO, "place": func(_id: String) -> Vector3: return Vector3.ONE, "going": ""})
					_check_words(str(stop.get("text", "")), open, "the note at step %d" % index)
					if stop.get("id", "") == "ride": _check(open.has("rides"), "the note only sends to a ride that runs")
					if stop.get("id", "") == "fight": _check(open.has("fights"), "the note only sends to machines that fight")
	# Conversations and requests, by what their conditions already prove.
	var director := StoryDirector.new()
	for character: String in director._story_data.get("conversations", {}):
		for entry: Dictionary in director._story_data.conversations[character]:
			var open := _open_with(_proved(entry.get("when", {})))
			for line: Dictionary in entry.get("lines", []): _check_words(str(line.get("text", "")), open, "%s in %s" % [character, entry.id])
	_check_quests(director)
	# One line lessons: the ones that can come up while the first trip leads.
	for id: String in Lessons.TABLE:
		var open := _open_with(_done({"photo": 2, "fight": 4, "dodge": 4, "shutter": 4, "upgrade": 5, "film": 5, "camera": 2}.get(id, 1)))
		_check_words(str(Lessons.get_lesson(id).text), open, "the lesson " + id)
	# A feature's own announcement may name itself and what is open by then.
	for index in ROUTE.size():
		for id: String in ROUTE[index][1]: _check_words(str(Unlocks.row(id).news), _open_with(_done(index + 1)), "the news of " + id)
	# Somebody's wish has to be possible the moment it can be heard.
	for group: Dictionary in Unlocks.row("wishes").when:
		var open := _open_with(_implied(group))
		for who: String in Wishes.table():
			var row: Dictionary = Wishes.table()[who]
			for line: String in row.ask: _check_words(line, open, "%s's wish" % who)
			for need: String in row.need:
				var tool: String = {"pen": "pen", "light": "frames", "border": "frames", "phase": "time"}.get(need, "album")
				_check(open.has(tool), "%s's wish can be printed when it is asked with %s: %s" % [who, group, need])


func _goals() -> Dictionary:
	return {"quest-001": {"point": "explore-003", "goal": "去借用道具拿小角的立牌"}, "quest-002": {"point": "game-004", "goal": "去玩遊戲"}}


## The least a condition proves about the player.
func _proved(when: Dictionary) -> Dictionary:
	var done := {}
	if bool(when.get("story_photo", false)): done = {"reported": 1, "cards": 1}
	if when.get("cards") is Array: done["cards"] = int(when.cards[0])
	if bool(when.get("started_any", false)): done["jobs"] = 1
	for step: Variant in (when.get("steps", {}) as Dictionary).values():
		if int(step) > 0: done["jobs"] = 1
	if when.has("complete"): done["jobs"] = 1
	return done


## Being let into another district took the ticket clerk's six photographs.
func _implied(group: Dictionary) -> Dictionary:
	var done := group.duplicate()
	if group.has("regions") or group.has("registered"): done.merge({"cards": 6, "reported": 1}, true)
	return done


func _check_quests(director: Variant) -> void:
	for quest: Variant in director._story_data.get("quests", []):
		var row: Dictionary = quest if quest is Dictionary else director._story_data.quests[quest]
		var open := _open_with({"reported": 1, "cards": 1, "jobs": 1, "prints": 1})
		_check_words(JSON.stringify(row), open, "the request " + str(row.get("id", "")))


# --- Saves -------------------------------------------------------------------------

func _check_saves() -> void:
	var path := OS.get_environment("SNAPLAND_SAVE_PATH")
	# A save from before features opened one by one.
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.grant_photo(FirstLoop.REPORT)
	Progress.coins = 77
	_check(Progress.save_progress(), "the profile can be saved")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(saved.has("unlocks"), "what is open is saved")
	saved.erase("unlocks")
	_write(path, saved)
	Progress.load_progress()
	_check(_all_open(), "an earlier save has everything open")
	_check(Progress.open_features().is_empty() and not Progress.feature_is_new("wardrobe"), "and nothing is announced or marked in it")
	_check(Progress.coins == 77 and Progress.photos.has(FirstLoop.REPORT), "and the rest of it is as it was")
	Progress.save_progress()
	Progress.load_progress()
	_check(_all_open() and Progress.open_features().is_empty(), "and that stays so once it has been saved again")
	# Damaged: never take anything away.
	saved["unlocks"] = "oops"
	_write(path, saved)
	Progress.load_progress()
	_check(_all_open(), "a damaged list leaves everything open")
	saved["unlocks"] = {"opened": ["camera", 4, "camera"], "seen": 7}
	_write(path, saved)
	Progress.load_progress()
	_check(Progress.unlocks.opened == ["camera"] and Progress.unlocks.seen.is_empty(), "a half damaged list keeps what can be read")
	# Never begun: starts like a new one.
	Progress.reset_progress()
	Progress.save_progress()
	saved = JSON.parse_string(FileAccess.get_file_as_string(path))
	saved.erase("unlocks")
	_write(path, saved)
	Progress.load_progress()
	_check(not Progress.has_feature("wardrobe") and not Progress.has_feature("album"), "a save that never reached the island begins like a new one")
	# The same after closing the game in the middle.
	Progress.intro_seen = true
	Progress.grant_photo(FirstLoop.REPORT)
	Progress.add_print({"frame": "user://none.webp", "zone": "welcome", "title": "一", "source": "studio:welcome"})
	var told := Progress.open_features().map(func(row: Dictionary) -> String: return row.id)
	_check(told.has("album") and told.has("rides") and told.has("pen") and not told.has("dorm"), "a new save opens what it has earned: %s" % [told])
	Progress.mark_feature_seen("pen")
	Progress.save_progress()
	var before := [_ids_open(), _ids_new()]
	Progress.load_progress()
	_check([_ids_open(), _ids_new()] == before and Progress.open_features().is_empty(), "the same is open, new and already told after a restart")
	_check(Progress.feature_is_new("album") and not Progress.feature_is_new("pen"), "a mark stays until it has been looked at, and not longer")
	# What is open stays open even when its reason is gone.
	Progress.prints.clear()
	_check(Progress.has_feature("rides"), "what has been opened stays open")


func _check_setting() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	_check(not Progress.has_feature("wardrobe"), "a new save starts small")
	Progress.set_setting("unlock_all", true)
	_check(_all_open() and Progress.open_features().is_empty() and _ids_new().is_empty(), "the setting opens everything and announces nothing")
	Progress.grant_photo(FirstLoop.REPORT)
	Progress.open_features()
	Progress.save_progress()
	Progress.load_progress()
	_check(_all_open(), "the setting is kept")
	Progress.set_setting("unlock_all", false)
	_check(Progress.has_feature("album") and not Progress.has_feature("wardrobe"), "without it the save goes by its own progress again")
	_check(Progress.open_features().is_empty(), "and what was earned meanwhile is not announced in a heap")


func _all_open() -> bool:
	return Unlocks.rows().all(func(row: Dictionary) -> bool: return Progress.has_feature(row.id))


func _ids_open() -> Array:
	return Unlocks.rows().filter(func(row: Dictionary) -> bool: return Progress.has_feature(row.id)).map(func(row: Dictionary) -> String: return row.id)


func _ids_new() -> Array:
	return Unlocks.rows().filter(func(row: Dictionary) -> bool: return Progress.feature_is_new(row.id)).map(func(row: Dictionary) -> String: return row.id)


func _write(path: String, saved: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()


# --- The real park ---------------------------------------------------------------------

func _check_park() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for setting: String in ["roaming_thief", "island_events"]: Progress.settings[setting] = false
	_main = MainScene.instantiate()
	add_child(_main)
	await _frames(12)
	_main._leave_title()
	await _frames(4)
	_check(not _main._raise_camera() or _main.modal_kind == "", "the camera waits for the report")
	_check(_main.modal_kind == "", "and nothing opens instead")
	Progress.grant_photo(FirstLoop.REPORT)
	_main._refresh_quest_line()
	var shown := await _pause_keys()
	var wanted := PAUSE_START.duplicate()
	for name: String in ["PauseSkipGuideButton", "PauseQuitButton"]: wanted.append(name)
	shown.sort()
	wanted.sort()
	_check(shown == wanted, "the first menu holds only what is of use: %s" % [shown])
	_check(_art("PauseAlbumButton").fresh, "the new sticker book is marked")
	_press("PauseAlbumButton")
	await _frames(3)
	_check(_main.modal_kind == "album" and not Progress.feature_is_new("album"), "looking at it takes the mark away")
	_main._close()
	await _pause_keys()
	_check(not _art("PauseAlbumButton").fresh, "and it does not come back")
	_main._close()
	_check(not _main.stock_labels.film.visible and _main.ticket_button.text.begins_with("園區地圖"), "the numbers and the staff card are not up yet")
	_check_slips()
	await _check_doors()
	await _check_machine()
	Progress.set_setting("unlock_all", true)
	await _frames(2)
	shown = await _pause_keys()
	for row in Unlocks.rows():
		if row.has("button"): _check(shown.has(row.button), "with everything open the menu has " + row.button)
	for name: String in ALWAYS: _check(shown.has(name), name + " is always there")
	_check(shown.all(func(name: String) -> bool: return _art(name) == null or not _art(name).fresh), "and nothing is marked")
	_main._close()
	_check(_main.stock_labels.film.visible and _main.ticket_button.text.begins_with("員工證") and _main.world.shut_points.is_empty() and _main.world.ride_host.live, "and every door and number is there")
	_main.quitting = true
	var voices: Array[WeakRef] = Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await _frames(3)
	_check(await Release.wait_for_release(get_tree(), voices), "release feature unlock audio")


## Every closed point either says why or is not offered at all; none of them acts.
## Every button of the open menu can be walked to from the one it opens on.
func _check_walkable(when: String) -> void:
	var first := get_viewport().gui_get_focus_owner()
	_check(first != null, "%s: the menu opens with a button chosen" % when)
	if first == null: return
	var reached: Array[Control] = [first]
	var at := 0
	while at < reached.size():
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var next := reached[at].find_valid_focus_neighbor(side)
			if next != null and next not in reached: reached.append(next)
		at += 1
	for button: Button in _main.overlay.find_children("Pause*", "Button", true, false):
		if button.is_visible_in_tree(): _check(button in reached, "%s: a pad reaches %s" % [when, button.name])


## A slip is broken at a comma only when both halves then fit on their line.
func _check_slips() -> void:
	var toast: Label = _main.toast
	for size: int in [toast.get_theme_font_size("font_size"), 25]:
		toast.add_theme_font_size_override("font_size", size)
		for row: Dictionary in Unlocks.rows():
			var lines: PackedStringArray = _main._two_lines(str(row.news)).split("\n")
			var wide := toast.offset_right - toast.offset_left
			_check(lines.size() == 1 or Array(lines).all(func(line: String) -> bool: return toast.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= wide), "%s: the slip leaves no word on a line of its own at %d" % [row.id, size])
	toast.remove_theme_font_size_override("font_size")


func _check_doors() -> void:
	var world: Node3D = _main.world
	for id: String in ["staff-dorm", "clock"]:
		_check(not world.shut_row(id).is_empty() and not str(world.shut_row(id).soon).is_empty(), id + " says when it opens")
		var night: bool = world.night
		_main._interact(id, "")
		await _frames(2)
		_check(_main.modal_kind == "" and world.night == night, id + " stays shut")
	_check(world._unheard_of("wish:yubo:coast:0") and not world._unheard_of("staff-dorm") and not world._unheard_of("guide"), "somebody who wants nothing yet is not offered")
	_check(world.shut_row("road:clock").is_empty() and world.shut_row("settings").is_empty(), "a point with a similar name is left alone")
	for key: int in [KEY_C, KEY_T]:
		_send(key)
		await _frames(2)
		_check(_main.modal_kind == "", "a key for something closed opens nothing")
	_send(KEY_M)
	await _frames(3)
	_check(_main.modal_kind == "map", "M shows the map until there is a staff card: " + _main.modal_kind)
	_main._close()


func _check_machine() -> void:
	var first := await _machine()
	_check(not first._open.pen and not first._live("knob:pen") and not first._live("knob:light") and not first._knob_hint("knob:pen").is_empty(), "the first print has stamps only, and the machine says what comes next")
	first.press("close")
	await _frames(2)
	for index in 2: Progress.add_print({"frame": "user://none.webp", "zone": "welcome", "title": "一", "source": "studio:welcome"})
	_main._refresh_quest_line()
	var next := await _machine()
	_check(next._open.pen and next._open.frames and next._fresh.has("pen") and not next._open.story_strip, "two prints later there are a pen and frames, marked as new")
	next.press("shot0")
	_check(not next._fresh_words().is_empty(), "the machine says so itself")
	next.press("tool:pen")
	_check(not next._fresh.has("pen") and not Progress.feature_is_new("pen") and next._fresh.has("frames"), "trying one takes only its own mark away")
	next.press("close")
	await _frames(2)


func _machine() -> Control:
	var shot := ImageTexture.create_from_image(Image.create(64, 36, false, Image.FORMAT_RGBA8))
	_main.photo_park.open_shots("welcome", "測試", "game:game-003", [shot, shot, shot, shot])
	await _frames(2)
	return _main.photo_park.machine


func _pause_keys() -> Array:
	_main._show_pause()
	await _frames(3)
	_check_walkable("with %d features" % Progress.unlocks.size())
	var names := []
	for button: Button in _main.overlay.find_children("Pause*Button", "Button", true, false):
		if button.is_visible_in_tree(): names.append(str(button.name))
	return names


func _art(name: String) -> Control:
	var button: Button = _main.overlay.find_child(name, true, false)
	return button.get_node_or_null("CollageArt") if button != null else null


func _press(name: String) -> void:
	(_main.overlay.find_child(name, true, false) as Button).pressed.emit()


func _send(key: int) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	get_viewport().push_input(event)


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition: _failures.append(message)
