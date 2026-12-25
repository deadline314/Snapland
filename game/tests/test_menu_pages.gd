extends Node
## Menus start where the player wants to go, not on the way out, and a book turns
## from wherever the choice stands: shoulder buttons or Q and E for the page, the
## triggers for the kind of page (MAIN-133). Sends fake events.

const MainScene = preload("res://game/main.tscn")
const Release = preload("res://game/tests/audio_playback_release.gd")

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
	await _check_tasks()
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
