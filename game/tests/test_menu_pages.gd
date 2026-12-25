extends Node
## Menus start where the player wants to go, not on the way out, and a book turns
## from wherever the choice stands: shoulder buttons or Q and E for the page, the
## triggers for the kind of page (MAIN-133). Sends fake events.

const MainScene = preload("res://game/main.tscn")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Machine = preload("res://game/photo/sticker_machine.gd")
const Names = preload("res://game/combat/data/missing_names.gd")
const Results = preload("res://game/combat/combat_results.gd")

var _checks := 0
var _failures: Array[String] = []
var _main: Node


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before the menu pages test.")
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
	_main = MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(6)
	await _check_ticket()
	await _check_map()
	await _check_album()
	await _check_register()
	_check_names_after_a_fight()
	await _check_tasks()
	await _check_page_buttons()
	await _check_pen_words()
	var voices := Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release audio")
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: menus open on their first item and books turn from anywhere (%d checks)" % _checks)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check_ticket() -> void:
	_main._show_ticket()
	await _frames(4)
	_check(_chosen() == "TicketAction0", "the staff card opens on its first item: " + _chosen())
	await _button(JOY_BUTTON_B)
	_check(_main.modal_kind == "", "B leaves the staff card")


func _check_map() -> void:
	var next: Dictionary = _main.next_stop()
	_main._show_map()
	await _frames(4)
	var place: Vector3 = next.get("position", Vector3.INF)
	_check(place.is_finite(), "there is a next place to go to")
	var panel: Control = _main.overlay.find_child("IslandChartCanvas", true, false)
	_check(_chosen().begins_with("Map"), "the map opens on a place: " + _chosen())
	var button := get_viewport().gui_get_focus_owner()
	if button != null and place.is_finite():
		var map: Node = panel
		while map != null and not map.has_method("start"): map = map.get_parent()
		_check(str(next.text) in map._detail_text.text, "and says what the note says: " + map._detail_text.text)
		for goal: String in ["game-007", "gate:harbor"]:
			map.next = {"point": goal, "position": map._position(goal), "text": "過去看看"}
			map.start()
			_check(_chosen() == ("MapStop_game-007" if goal == "game-007" else "MapGate_harbor"), "%s chooses its own button: %s" % [goal, _chosen()])
	await _button(JOY_BUTTON_B)
	_check(_main.modal_kind == "", "B leaves the map")


func _check_album() -> void:
	_main._show_album()
	await _frames(4)
	var book: Control = _main.album_book
	_check(_chosen().begins_with("AlbumPhoto_") and _tile_index() == 0, "the album opens on its first sticker: " + _chosen())
	_check(book.pages > 1 and _main.hint_line.pages and _main.hint_line.shelves, "it says that pages turn")
	await _button(JOY_BUTTON_LEFT_SHOULDER)
	_check(book._page == 0, "there is no page before the first")
	for page in range(1, book.pages):
		await _button(JOY_BUTTON_RIGHT_SHOULDER)
		_check(book._page == page and _on_page(book), "RB turns to page %d and chooses its first sticker" % (page + 1))
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	_check(book._page == book.pages - 1 and _on_page(book), "the last page stays")
	await _button(JOY_BUTTON_LEFT_SHOULDER)
	_check(book._page == book.pages - 2, "LB turns back")
	await _key(KEY_E)
	_check(book._page == book.pages - 1 and _main.modal_kind == "album", "E turns on")
	await _key(KEY_Q)
	_check(book._page == book.pages - 2, "Q turns back")
	(book.get_node("AlbumPageControls/AlbumPreviousPage") as Button).grab_focus()
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	_check(book._page == book.pages - 1, "it turns from a button as well")
	var seen: Array[String] = [book._category]
	for pull in 12:
		await _trigger(JOY_AXIS_TRIGGER_RIGHT)
		if seen.has(book._category): break
		seen.append(book._category)
	var kinds := book.get_node("AlbumCategoryTabs").get_children().filter(func(tab: Node) -> bool: return tab.visible)
	_check(seen.size() == kinds.size() and seen.size() > 3 and book._category == "normal", "RT goes through every kind once and starts again: %s" % [seen])
	_check(_tile_index() == 0, "and chooses the first sticker of it")
	await _trigger(JOY_AXIS_TRIGGER_LEFT)
	_check(book._category == seen[-1], "LT goes the other way")
	while book._category != "own": await _trigger(JOY_AXIS_TRIGGER_RIGHT)
	_check(_chosen() == "AlbumTab_own", "an empty kind keeps the choice on its tab: " + _chosen())
	book._set_category("normal")
	var viewer := Button.new()
	book._find_modal_overlay().add_child(viewer)
	viewer.grab_focus()
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	_check(book._page == 0, "the book is still while a photo is open over it")
	viewer.free()
	book.select_first()
	await _button(JOY_BUTTON_B)
	_check(_main.modal_kind == "", "B leaves the album")


## Everybody a camera brought back in a fight, in one place; the others stay unnamed.
func _check_register() -> void:
	var fights: int = Progress.refit.get("fights", 0)
	for row: Array in [[0, 0], [0, 1], [7, 3], [Names.TOTAL, 90]]:
		Progress.refit.names = row[0]
		Progress.refit.fights = row[1]
		_main._show_album()
		await _frames(6)
		var book: Node = _main.overlay.find_child("AlbumCategoryTabs", true, false).get_parent()
		var tab := _main.overlay.find_child("AlbumTab_register", true, false) as Button
		_check(tab.visible == (row[1] > 0), "the register is there from the first fight on: %s" % [row])
		if tab.visible:
			tab.pressed.emit()
			await _frames(6)
			_check(book.pages == ceili(Names.TOTAL / 10.0) and book._page == maxi(0, row[0] - 1) / 10, "it opens where the last one came back: page %d of %d" % [book._page + 1, book.pages])
			_check(str(book._photo_details.text).contains(str(Names.TOTAL - row[0]) if row[0] in range(1, Names.TOTAL) else "都回來了" if row[0] > 0 else "打架"), "it says how many are left: " + str(book._photo_details.text))
			var named := 0
			var asked := 0
			while book._page > 0: await _button(JOY_BUTTON_LEFT_SHOULDER)
			for page in book.pages:
				var shown: Array = book._spread.get_children().filter(func(sheet: Control) -> bool: return sheet.visible)
				_check(shown.size() == mini(2, book._spread.get_child_count() - page * 2), "two sheets on page %d" % (page + 1))
				for sheet: Control in shown:
					for index in range(sheet.first, mini(sheet.first + 5, Names.TOTAL)):
						asked += 1
						var person: Dictionary = sheet.person(index)
						if not person.is_empty(): named += 1
						_check(person.is_empty() == (index >= row[0]) and str(sheet.accessibility_name).contains(Names.person(index).name) == (index < row[0]), "nobody is named before they are back: %d" % index)
				if row[0] == 7: break
				if page + 1 < book.pages: await _key(KEY_E)
			_check(named == row[0] and (row[0] == 7 or asked == Names.TOTAL), "everybody has a place: %d of %d" % [named, asked])
			_check(not (book.get_node("AlbumPageControls/AlbumRegionSelector") as Control).visible, "the register belongs to no district")
		_main._close()
		await _frames(3)
	var posts := {}
	for index in Names.TOTAL: posts[Names.person(index).post] = true
	_check(posts.size() == Names.POST.size() and posts.keys().all(func(post: String) -> bool: return post in Names.POST), "every place of work has its picture")
	Progress.refit.names = 0
	Progress.refit.fights = fights


## The page after a fight has room and time for the line on the small card.
func _check_names_after_a_fight() -> void:
	for count in [0, 1, 3, 6]:
		for shot: Dictionary in [{}, {"kept": true, "page": "海港"}]:
			var page := Results.new()
			var people := []
			for index in count: people.append(Names.person(index))
			page.outcome = {"names": people}
			page.report = {"new_best": true}
			page.shot = shot
			var lines: Array = page._notes().map(func(note: Array) -> String: return note[0])
			_check(lines.size() <= Results.NOTES and lines.any(func(line: String) -> bool: return line.contains("照片")) == (not shot.is_empty()), "every note has its line: %s" % [lines])
			if count > 0: _check(lines.any(func(line: String) -> bool: return line.contains(people[0].line)), "what the card said can be read again: %s" % [lines])
			if count == 6: _check(lines.any(func(line: String) -> bool: return line.contains("名冊")), "and the others are in the register: %s" % [lines])
			page.free()


## The lists that main cuts into pages itself.
func _check_tasks() -> void:
	_main._show_tasks()
	await _frames(4)
	var pager: Node = _main._open_pager()
	if pager == null: return
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	_check(int(pager.get_meta("page_index")) == 1, "RB turns the list of work")
	await _key(KEY_Q)
	_check(int(pager.get_meta("page_index")) == 0, "Q turns it back")
	_main._close()


## A page button looks the way it answers, and the shelf of the player's own prints,
## which holds every district at once, has no district to choose (MAIN-134).
func _check_page_buttons() -> void:
	_main._show_album()
	await _frames(4)
	var book: Control = _main.album_book
	var turns: Array[Button] = [book.get_node("AlbumPageControls/AlbumPreviousPage"), book.get_node("AlbumPageControls/AlbumNextPage")]
	for page in book.pages:
		if page > 0: turns[1].pressed.emit()
		await _frames(3)
		_check(turns[0].disabled == (page == 0) and turns[1].disabled == (page == book.pages - 1), "the ends of the book on page %d" % (page + 1))
		for turn in turns: _check(turn.get_node("CollageArt").muted == turn.disabled, "%s looks the way it answers on page %d" % [turn.name, page + 1])
	var areas := book.get_node("AlbumPageControls/AlbumRegionSelector") as Control
	_check(areas.visible, "the stickers of a district come with a choice of districts")
	var place: float = turns[0].global_position.x
	book._set_category("own")
	await _frames(3)
	_check(absf(turns[0].global_position.x - place) < 1.0, "the page buttons stay where they were")
	_check_words(book)
	book._set_category("own")
	await _frames(1)
	_check(not areas.visible, "the player's own prints do not")
	book._set_category("devil")
	_check(areas.visible, "and it comes back")
	_main._close()


## What the album says about a sticker is for the player: no names from the program,
## and the game is named once.
func _check_words(book: Control) -> void:
	for kind: String in ["normal", "devil", "back", "time", "fail"]:
		book._set_category(kind)
		for entry: Dictionary in book._entries():
			var words := str(entry.title) + "｜" + str(entry.instructions)
			_check(not words.contains("photo-") and not words.contains("-game-"), "plain words: " + words)
			if entry.has("game_id"): _check(words.count(str(entry.title).get_slice(" · ", 0)) == 1, "named once: " + words)


## The line under the stamp or the pen names one device and fits its strip.
func _check_pen_words() -> void:
	_main.photo_park._open({"zone": "welcome", "title": "測試", "source": "studio:welcome"})
	await _frames(3)
	var machine: Control = _main.photo_park.machine
	for tool: String in ["stamp", "pen"]:
		machine.tool = tool
		var said: Array[String] = []
		await _key(KEY_F24)
		said.append((machine._stamp_words() if tool == "stamp" else machine._pen_words()))
		await _button(JOY_BUTTON_GUIDE)
		said.append((machine._stamp_words() if tool == "stamp" else machine._pen_words()))
		await _key(KEY_F24)
		machine._gui_input(InputEventMouseMotion.new())
		said.append((machine._stamp_words() if tool == "stamp" else machine._pen_words()))
		_check(said[0].contains("方向鍵") and not said[0].contains("滑鼠") and not said[0].contains("搖桿"), "keys only: " + said[0])
		_check(said[1].contains("搖桿") and not said[1].contains("鍵") and not said[1].contains("滑鼠"), "pad only: " + said[1])
		_check(not said[2].contains("方向鍵") and not said[2].contains("空白鍵") and not said[2].contains("搖桿"), "mouse only: " + said[2])
		for line in said: _check(Paper.font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x <= Machine.HINT.size.x, "it fits: " + line)
	machine.press("close")
	await _frames(3)


func _on_page(book: Control) -> bool:
	var tile := get_viewport().gui_get_focus_owner()
	return tile != null and tile.is_visible_in_tree() and _tile_index() == book._page * book._page_capacity()


func _tile_index() -> int:
	var tile := get_viewport().gui_get_focus_owner()
	return tile.get_index() if tile != null and str(tile.name).begins_with("AlbumPhoto_") else -1


func _chosen() -> String:
	var owner := get_viewport().gui_get_focus_owner()
	return "" if owner == null else str(owner.name)


func _button(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		await _send(event)


func _trigger(axis: JoyAxis) -> void:
	for pull: float in [0.3, 0.7, 1.0, 0.2, 0.0]:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = pull
		await _send(event)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		await _send(event)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames(2)


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
