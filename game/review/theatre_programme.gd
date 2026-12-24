extends Node
## This fixture restores a save on the islet to exercise the two levels,
## counters and exit independently of the gate test in test_districts.gd.
const MainScene := preload("res://game/main.tscn")
const Films := preload("res://game/story/cutscene_book.gd")
const Guard := preload("res://game/core/test_save_guard.gd")
const Programme := preload("res://game/core/theatre_programme.gd")
const Routes := preload("res://game/core/region_routes.gd")
const Catalog := preload("res://game/core/game_catalog.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
var target := ""
var errors: Array[String] = []


func _ready() -> void:
	# Arrival films (MAIN-127) stay out: this walks on by itself.
	Films.use({"none": {}})
	target = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		push_error("An isolated save is required for the programme review")
		get_tree().quit(2)
		return
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.fullscreen = false
	Progress.settings.reduced_motion = true
	var small := OS.get_environment("SNAPLAND_REVIEW_SMALL") == "1"
	if small:
		Progress.settings.ui_scale = 1.25
	var window := get_window()
	var extent := Vector2i(800, 600) if small else Vector2i(1280, 720)
	window.content_scale_size = extent
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	window.size = extent
	await get_tree().process_frame
	Progress.player_position = Vector3.INF
	_check(Progress.set_current_region("theatre"), "restore the correct district")
	_check(Catalog.definitions("theatre").size() == Programme.ACTS and Programme.ACTS == 8, "all eight acts exist")
	_check(Programme.count({"photo-theatre-game-9":{}, "photo-theatre-game-02":{}, "photo-sky-game-1":{}}) == 0, "only canonical programme numbers count")
	var main := MainScene.instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _settle()
	if main.world_region != "theatre" or main.region_world() == main.world:
		push_error("Restored walker did not reach theatre islet")
		get_tree().quit(1)
		return
	var gate := Progress.normal_count()
	var place = main.region_world()
	_check(not main.premiere_stub.visible, "no programme outside the theatre")
	place.pass_through(true)
	await _settle()
	var stub: Button = main.premiere_stub
	print("Review entrance ", main.world_region, " ", main.area_label.text, " ", stub.text, " ", stub.get_global_rect())
	_check(stub.is_visible_in_tree() and stub.text.contains("0 / 8"), "show an empty premiere after entering")
	_check(not stub.tooltip_text.is_empty() and not main.ticket_button.get_global_rect().intersects(stub.get_global_rect()), "tooltip and separate hit targets")
	_check(get_viewport().get_visible_rect().grow(0.5).encloses(stub.get_global_rect()),
		"programme %s inside viewport %s" % [stub.get_global_rect(), get_viewport().get_visible_rect()])
	_check(Progress.complete_game("game-121", true), "award first act")
	_check(Progress.complete_game("game-122", false), "award second act")
	_check(Progress.complete_game("game-121", true), "replay first act")
	if DisplayServer.get_name() != "headless":
		# Let the real achievement notification finish before capturing.
		await get_tree().create_timer(3.65).timeout
	await _snap("programme")
	_check(stub.text.contains("2 / 8") and main.devil_count_label.text.contains("1 / 8"), "no duplicate and separate devil credit")
	stub.pressed.emit()
	await _snap("book")
	var normal := main.overlay.find_child("AlbumTab_normal", true, false) as Button
	var devil := main.overlay.find_child("AlbumTab_devil", true, false) as Button
	var selector := main.overlay.find_child("AlbumRegionSelector", true, false) as OptionButton
	if normal == null or devil == null or selector == null:
		_check(false, "stub opens album")
	else:
		_check(normal.text.contains("2 / 8") and devil.text.contains("1 / 8"), "tab counts mirror the programme")
		selector.item_selected.emit(Routes.ORDER.find("welcome"))
		_check(normal.text.contains("/ 18") and devil.text.contains("/ 12"), "album region change resets limits")
		selector.item_selected.emit(Routes.ORDER.find("theatre"))
		_check(normal.text.contains("2 / 8") and not normal.tooltip_text.is_empty(), "revisit programme")
	main._close()
	main._show_pause()
	await _snap("pause")
	var stats := _text_of(main.overlay.find_child("PauseCollectionStatus", true, false))
	_check(stats.contains("2 / 8") and stats.contains("1 / 8") and not stats.contains("/ 18"), "pause counters use eight acts")
	main._close()
	_check(Progress.normal_count() == gate and Progress.normal_count_for_zone("theatre") == 0, "programme excluded from gate")
	place.pass_through(false)
	await _settle()
	_check(not stub.visible, "islet hides underground ticket")
	_check(main._travel_to_region("welcome"), "leave the theatre")
	for i in 360:
		await get_tree().process_frame
		if not main.changing_region and not main._transition_busy():
			break
	await _snap("home")
	_check(main.world_region == "welcome" and not stub.visible and main.normal_count_label.text.contains("/ 18") and main.devil_count_label.text.contains("/ 12"), "switch back to regular district counters")
	Progress.load_progress()
	_check(Programme.count(Progress.photos) == 2 and Programme.count(Progress.photos, true) == 1, "programme and encore persist across reload")
	var streams := Release.capture(main.audio)
	main.queue_free()
	await _settle()
	_check(await Release.wait_for_release(get_tree(), streams), "audio streams released")
	for problem in errors:
		push_error(problem)
	if errors.is_empty():
		print("PASS: theatre programme, album, counters, persistence and exit")
	get_tree().quit(int(not errors.is_empty()))


func _check(value: bool, message: String) -> void:
	if not value:
		errors.append(message)


func _settle() -> void:
	for i in 8:
		await get_tree().process_frame


func _text_of(node: Node) -> String:
	if node == null:
		return ""
	var text := str(node.text) if node is Label else ""
	for child in node.get_children():
		text += _text_of(child)
	return text


func _snap(key: String) -> void:
	await _settle()
	if DisplayServer.get_name() == "headless" or target.is_empty():
		return
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	_check(picture.save_png(target.path_join(key + ".png")) == OK, key + " capture")
