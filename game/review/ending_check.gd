extends Node
## Shared, isolated walk-ups for the two ending sequences. Never create
## souvenirs in a live save, and never count a headless retry as a photograph.
const Main = preload("res://game/main.tscn")
const Guard = preload("res://game/core/test_save_guard.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Party = preload("res://game/story/closing_party.gd")
var target := ""
var errors: Array[String] = []
var native := false
var main: Node
var small := false
var save_path := ""


func prepare() -> bool:
	save_path = OS.get_environment("SNAPLAND_SAVE_PATH")
	if not Guard.validate_save_path(save_path, OS.get_user_data_dir()).is_empty():
		push_error("Isolated save required")
		get_tree().quit(2)
		return false
	native = DisplayServer.get_name() != "headless"
	small = OS.get_environment("SNAPLAND_REVIEW_SMALL") == "1"
	target = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var extent := Vector2i(800, 600) if small else Vector2i(1280, 720)
	get_window().content_scale_size = extent
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	get_window().size = extent
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.fullscreen = false
	Progress.settings.island_events = false
	Progress.settings.roaming_thief = false
	Progress.settings.reduced_motion = small
	Progress.settings.ui_scale = 1.25 if small else 1.0
	Progress.owned_clothes.append("hat-flower")
	Progress.equipped.hat = "hat-flower"
	Progress.equipped.outfit = "outfit-rainvest"
	return true


func launch() -> void:
	_check(Progress.save_progress(), "seed isolated save")
	main = Main.instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _settle()


func finish(marker: String) -> void:
	var streams := Release.capture(main.audio)
	main.queue_free()
	await _settle()
	_check(await Release.wait_for_release(get_tree(), streams), "free audio players")
	for issue in errors: push_error(issue)
	if errors.is_empty(): print(marker)
	get_tree().quit(int(not errors.is_empty()))


func approach(id: String) -> bool:
	var point: Dictionary = main.world._point_by_id(id)
	_check(not point.is_empty(), "presence of " + id)
	if point.is_empty(): return false
	main.world.place_player(point.position)
	main.world.settle_avatar()
	for i in 6: await get_tree().physics_frame
	await get_tree().process_frame
	var found: String = main.world.nearest.get("id", "")
	_check(found == id, "reachable %s nearest %s" % [id, found])
	return found == id


func check_layout(panel: Control) -> void:
	var bounds := Rect2(Vector2.ZERO, panel.size)
	var seen: Array[Rect2] = []
	for view: Control in [panel.stage, panel.line, panel.hint, panel.speaker, panel.accept, panel.previous, panel.next, panel.leave, panel.skip]:
		if not view.visible: continue
		var rect := view.get_rect()
		var key: String = "%s · %s" % [panel.line.text, view.name]
		_check(bounds.encloses(rect), "in bounds " + key + " " + str(rect))
		for other in seen: _check(not rect.grow(-2).intersects(other), "no overlap " + key + " " + str(rect) + " over " + str(other))
		seen.append(rect)


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event)


func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		get_viewport().push_input(event)


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		get_viewport().push_input(event, true)


func _check(value: bool, message: String) -> void:
	if not value:
		errors.append(message)
		print("Review failure ", message)


func _settle() -> void:
	for i in 6: await get_tree().process_frame


func _snap(key: String) -> void:
	if not native or target.is_empty(): return
	await _settle()
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	_check(picture.save_png(target.path_join(key + ".png")) == OK, key + " capture")


func picture() -> Image:
	if native:
		await RenderingServer.frame_post_draw
		return get_viewport().get_texture().get_image()
	var frame := Image.create(640,360,false,Image.FORMAT_RGB8)
	frame.fill(Color("#28bda2"))
	return frame


func confirm_rollback(id: String, image: Image) -> void:
	# Only invoked by the headless runner, which checks the one expected
	# write failure against its own exact path. All other errors still fail.
	var blocker := save_path + ".tmp"
	var created := DirAccess.make_dir_absolute(blocker) == OK
	_check(created, "install isolated failure fixture")
	if not created: return
	var previous := FileAccess.get_sha256(save_path)
	var saved: bool = main._save_region_story_photo(main.world_region, id, image)
	_check(DirAccess.remove_absolute(blocker) == OK, "remove isolated failure fixture")
	_check(not saved and not Progress.photos.has(id) and FileAccess.get_sha256(save_path) == previous, "real failed write retains prior save")
