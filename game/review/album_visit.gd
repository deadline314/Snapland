extends Node
## Exercises the viewer itself, including a return from a different
## district and an interrupted opening. Does not borrow personal saves.
const Main := preload("res://game/main.tscn")
const Films := preload("res://game/story/cutscene_book.gd")
const Guard := preload("res://game/core/test_save_guard.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
const PHOTO := "photo-welcome-story-1"
const REMOTE := "harbor"

var main: Node
var output := ""
var issues: Array[String] = []
var save := ""
var small := false


func _ready() -> void:
	# Arrival films (MAIN-127) stay out: this walks on by itself.
	Films.use({"none": {}})
	save = OS.get_environment("SNAPLAND_SAVE_PATH")
	if not Guard.validate_save_path(save, OS.get_user_data_dir()).is_empty():
		push_error("Need an isolated save")
		get_tree().quit(2)
		return
	if DisplayServer.get_name() != "headless":
		output = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	small = OS.get_environment("SNAPLAND_REVIEW_SMALL") == "1"
	var extent := Vector2i(800, 600) if small else Vector2i(1280, 720)
	get_window().content_scale_size = extent
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	get_window().size = extent
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.fullscreen = false
	Progress.settings.island_events = false
	Progress.settings.roaming_thief = false
	Progress.settings.ui_scale = 1.25 if small else 1.0
	Progress.settings.reduced_motion = false
	Progress.arrival_stamps = {"welcome": true, "harbor": true}
	for i in range(1, 13): Progress.photos["photo-welcome-game-%d" % i] = {}
	Progress.photos[PHOTO] = {}
	Progress.save_progress()
	main = Main.instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(8)
	await _replay(false, false, false)
	if not main._travel_to_region(REMOTE): issues.append("remote admission")
	for i in 600:
		await get_tree().process_frame
		if not main.changing_region and not main._transition_busy(): break
	await _frames(8)
	if main.world_region != REMOTE: issues.append("remote arrival")
	await _replay(true, false, false)
	await _replay(true, false, true)
	await _replay(true, true, false)
	await _harbor_photo()
	var streams := Release.capture(main.audio)
	main.quitting = true
	main.audio.shutdown()
	main.queue_free()
	await _frames(5)
	if not await Release.wait_for_release(get_tree(), streams): issues.append("release")
	for description in issues: push_error(description)
	if issues.is_empty():
		print("PASS: same photo, on-site staging, remote backdrop, cancellation, reduced motion and unchanged save")
	get_tree().quit(int(not issues.is_empty()))


func _snapshot() -> Array:
	return [FileAccess.get_sha256(save), Progress.photos.duplicate(true), Progress.quests.duplicate(true),
		Progress.visited.duplicate(true), Progress.arrival_stamps.duplicate(true), Progress.achievements.duplicate(true),
		Progress.coins, Progress.current_region, main.world.player.global_position]


func _replay(remote: bool, still: bool, interrupt: bool) -> void:
	var tag := "still" if still else ("away" if remote else "here")
	if interrupt: tag = "interrupt"
	Progress.settings.reduced_motion = still
	main._refresh()
	var before := _snapshot()
	print("Review album ", tag, " at ", main.world_region)
	main._show_album("welcome")
	await _frames(6)
	var tile: Button
	for i in 10:
		tile = main.overlay.find_child("AlbumPhoto_" + PHOTO, true, false)
		if tile != null and tile.is_visible_in_tree(): break
		var next := main.overlay.find_child("AlbumNextPage", true, false) as Button
		if next == null or next.disabled: break
		next.pressed.emit()
		await _frames(3)
	if tile == null or not tile.is_visible_in_tree():
		issues.append(tag + " cannot find card")
		main._close()
		return
	var page := main.overlay.find_child("AlbumPageLabel", true, false) as Label
	var page_number := page.text
	tile.grab_focus()
	tile.pressed.emit()
	await _frames(6)
	var viewer: Control = main.overlay.get_node_or_null("PhotoViewer")
	var replay := main.overlay.find_child("PhotoViewerReplayStory", true, false) as Button
	if viewer == null or replay == null or viewer.photo_source().texture == null:
		issues.append(tag + " missing picture or replay button")
		main._close()
		return
	var picture: Texture2D = viewer.photo_source().texture
	replay.grab_focus()
	if not interrupt and not still: await _capture(tag + "-open")
	replay.pressed.emit()
	var memory: Control = main.album_memory
	if main.modal_kind != "dialogue" or not is_instance_valid(memory):
		issues.append(tag + " failed to enter replay")
		main._close()
		return
	if memory._photo != picture or is_instance_valid(main.stage_cues) == remote:
		issues.append(tag + " borrowed picture and actor ownership")
	if interrupt:
		await _frames(1)
		await _cancel(false)
	else:
		await get_tree().create_timer(0.70).timeout
		if memory.visible != remote or main.overlay.visible:
			issues.append(tag + " wrong layer")
		if still and (memory._motion != null or memory._zoom != 0.0): issues.append("moving under reduced motion")
		if not still and memory._zoom < 0.99: issues.append(tag + " unfinished expansion")
		main._next_dialogue()
		await _frames(2)
		await _capture(tag + "-scene")
		if remote:
			await _cancel(still)
		else:
			for i in 80:
				if main.modal_kind != "dialogue": break
				main._next_dialogue()
	await get_tree().create_timer(0.49).timeout
	if main.modal_kind != "album" or not is_instance_valid(viewer) or not viewer.is_visible_in_tree():
		issues.append(tag + " did not restore viewer")
		main._close()
		return
	if main.overlay.get_node_or_null("PhotoViewer") != viewer or viewer.photo_source().texture != picture or is_instance_valid(memory):
		issues.append(tag + " recreated original or leaked replay")
	if replay != get_viewport().gui_get_focus_owner(): issues.append(tag + " lost replay focus")
	if not interrupt and not still: await _capture(tag + "-return")
	await _cancel(false)
	await _frames(3)
	if not is_instance_valid(page) or page.text != page_number or not is_instance_valid(tile) or not tile.has_focus():
		issues.append(tag + " lost page or focus")
	if not interrupt and not still: await _capture(tag + "-page")
	if before != _snapshot(): issues.append(tag + " mutated saved or live progress")
	main._close()
	await _frames(3)


func _harbor_photo() -> void:
	const ID := "photo-harbor-story-1"
	var stop: Dictionary = main.PostcardStops.lookup(ID)
	Progress.settings.reduced_motion = false
	main._refresh()
	if output.is_empty():
		# A legacy card without a frame still opens an identified illustration.
		Progress.photos[ID] = {}
	else:
		main._open_postcard(stop)
		await _frames(4)
		for beat in stop.steps:
			main.postcard_panel.confirm()
			await _frames(2)
		await _frames(6)
		if not main.postcard_panel.developed or not Progress.photos.has(ID):
			issues.append("actual harbor photo not developed")
			return
		main.postcard_panel.confirm()
		await _frames(4)
	var before := _snapshot()
	var original := ""
	var digest := ""
	if not output.is_empty():
		original = Progress.photos[ID].original_frames[0]
		digest = FileAccess.get_sha256(original)
	main._show_album("harbor")
	await _frames(4)
	var tile := main.overlay.find_child("AlbumPhoto_" + ID, true, false) as Button
	if tile == null:
		issues.append("missing harbor card")
		return
	tile.pressed.emit()
	await _frames(4)
	var viewer: Control = main.overlay.get_node_or_null("PhotoViewer")
	if viewer == null or viewer.photo_source().texture == null:
		issues.append("missing harbor frame or illustration")
		return
	if (viewer.source_label == "存檔照片") != output.is_empty():
		issues.append("confused the original with fallback art")
	var original_texture: Texture2D = viewer.photo_source().texture
	await _capture("harbor-original")
	viewer.find_child("PhotoViewerReplayStory", true, false).pressed.emit()
	await get_tree().create_timer(0.65).timeout
	if main.modal_kind != "postcard" or not main.postcard_panel.replay:
		issues.append("harbor replay did not restage")
		return
	await _capture("harbor-replay")
	for beat in stop.steps:
		main.postcard_panel.confirm()
		await _frames(2)
	await get_tree().create_timer(0.52).timeout
	if main.modal_kind != "album" or viewer.photo_source().texture != original_texture or before != _snapshot():
		issues.append("local photo, progress or page changed")
	if not output.is_empty() and (digest.is_empty() or digest != FileAccess.get_sha256(original)):
		issues.append("harbor original bytes changed")
	await _capture("harbor-return")
	main._close()


func _cancel(pad: bool) -> void:
	var event: InputEvent
	if pad:
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_B
		button.pressed = true
		event = button
	else:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = true
		event = key
	get_viewport().push_input(event)
	await _frames(2)


func _frames(count: int) -> void:
	for i in count: await get_tree().process_frame


func _capture(tag: String) -> void:
	if output.is_empty() or not output.is_absolute_path(): return
	await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_png(output.path_join(tag + ".png")) != OK:
		issues.append("write " + tag)
