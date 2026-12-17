extends Node
## Exercise the fitting room through its real buttons, without saving draft gear.
const Main := preload("res://game/main.tscn")
const Paper := preload("res://game/ui/paper_ui.gd")
const Mirror := preload("res://game/ui/fitting_mirror.gd")
const Guard := preload("res://game/core/test_save_guard.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
var main: Node
var errors: Array[String] = []
var out := ""


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	if DisplayServer.get_name() != "headless": out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var small := OS.get_environment("SNAPLAND_REVIEW_SMALL") == "1"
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
	Progress.save_progress()
	var before := FileAccess.get_sha256(OS.get_environment("SNAPLAND_SAVE_PATH"))
	main = Main.instantiate()
	get_tree().root.add_child(main)
	await _frames(6)
	main._show_wardrobe()
	var panel = main.wardrobe_panel
	var mirror: Mirror = panel.mirror
	await _frames(8)
	_check(mirror._room != null and not mirror.is_processing(), "room ready and still")
	_check(panel.preview.texture == main.world.avatar_renderer.texture(Progress.appearance, Progress.equipped), "original island pose")
	var fallback := Mirror.new()
	fallback.mount(TextureRect.new(), "res://missing-preview.webp")
	_check(fallback._room == null and not fallback.is_processing(), "missing backdrop can use a static board")
	fallback.free()
	_pick(panel, "skin", 2)
	_pick(panel, "species", 2)
	await _capture("appearance")
	if panel.appearance_pages.size() > 1:
		_enter("AppearancePage_2")
		await _frames(3)
	_pick(panel, "hair", 2)
	_pick(panel, "hair_color", 1)
	await _capture("styles")
	_enter("PreviewWalk")
	_check(mirror.playing and mirror.is_processing(), "Enter starts the walk")
	var seen := {}
	for _tick in 32:
		seen[mirror.exposure] = true
		await get_tree().process_frame
	_check(seen.size() > 1, "clock advanced")
	_enter("PreviewWalk")
	_check(mirror.exposure == -1 and not mirror.is_processing(), "Enter restores the standing pose")
	_enter("Tab_shop")
	await _frames(8)
	_enter("WardrobeItem_hat-flower")
	await _frames(8)
	_check_page(panel, "after selection")
	_check(panel.draft_equipped.hat == "hat-flower" and Progress.equipped.hat == "hat-none", "shop hat in draft only")
	_enter("Preview_front_right")
	_enter("PreviewStep")
	_check(mirror.exposure == 0 and not mirror.is_processing(), "manual step from rest")
	await _capture("flower")
	_enter("Tab_closet")
	await _frames(8)
	_enter("WardrobeItem_outfit-rainvest")
	_check(panel.walk_button.disabled and panel.step_button.disabled, "unverified garment blocks playback")
	for _frame in 300:
		if not panel.walk_button.disabled: break
		await get_tree().process_frame
	_check(not panel.walk_button.disabled and not panel.step_button.disabled, "walk available when coat is ready")
	_enter("Preview_right")
	_enter("PreviewStep")
	_enter("PreviewStep")
	_enter("PreviewStep")
	await _capture("vest")
	var renderer = panel.renderer
	var clock_pose := mirror.exposure
	var samples := 0
	for direction: String in panel.direction_buttons:
		_enter("Preview_" + direction)
		_check(panel.preview_direction == direction and mirror.exposure == clock_pose, "turn without restarting")
		for index in Mirror.Steps.KEYS:
			var expected: Texture2D = renderer.texture(panel.draft_appearance, panel.draft_equipped, direction, mirror.exposure / 2, "walk", mirror.exposure)
			_check(panel.preview.texture == expected and expected != null, "same island pose %s/%d" % [direction, mirror.exposure])
			_enter("PreviewStep")
			samples += 1
			if index % 4 == 3: await get_tree().process_frame
		_check(mirror.exposure == clock_pose, "stride loops once")
	_check(renderer._cache.size() <= renderer.CACHE_LIMIT, "bounded renderer cache")
	_enter("Preview_front_left")
	_enter("PreviewWalk")
	Paper.set_reduced_motion(true)
	_enter("PreviewWalk")
	await _frames(14)
	_check(not mirror.is_processing() and mirror.exposure == 0, "reduced motion waits for input")
	_enter("PreviewStep")
	await _frames(7)
	_check(not mirror.playing and mirror.exposure == 1, "reduced motion single-step")
	await _capture("reduced")
	_enter("CancelFitting")
	await _frames(4)
	_check(not is_instance_valid(mirror) and main.modal_kind == "", "cancel releases stage")
	_check(Progress.equipped == Progress.DEFAULT_EQUIPPED and Progress.appearance == Progress.DEFAULT_APPEARANCE, "draft discarded")
	_check(FileAccess.get_sha256(OS.get_environment("SNAPLAND_SAVE_PATH")) == before, "walking never writes a save")
	Paper.set_reduced_motion(false)
	main._show_wardrobe()
	await _frames(6)
	_check(main.wardrobe_panel.mirror.exposure == -1 and not main.wardrobe_panel.mirror.is_processing(), "reopen at rest")
	main._close()
	var voices := Release.capture(main.audio)
	main.audio.shutdown()
	main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release trial room audio")
	print("Review tailor ", extent, " poses ", samples, " cache ", renderer._cache.size())
	if errors.is_empty(): print("PASS: fitting mirror keyboard, eight directions, all 128 walk poses, draft, reduced motion and reopen")
	else:
		for error in errors: push_error(error)
	get_tree().quit(int(not errors.is_empty()))


func _pick(panel: RefCounted, field: String, index: int) -> void:
	var selector := panel.content.find_child("Appearance_" + field, true, false) as OptionButton
	_check(selector.is_visible_in_tree(), "visible " + field)
	selector.select(index)
	selector.item_selected.emit(index)


func _enter(name_on_panel: String) -> void:
	var control := main.overlay.find_child(name_on_panel, true, false) as Button
	if control == null or not control.is_visible_in_tree() or control.disabled:
		_check(false, "button unavailable " + name_on_panel)
		return
	control.grab_focus()
	for down in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_ENTER
		key.keycode = KEY_ENTER
		key.pressed = down
		get_viewport().push_input(key)


func _capture(label: String) -> void:
	await _frames(7)
	var panel = main.wardrobe_panel
	var bounds := get_viewport().get_visible_rect().grow(1.0)
	for control: Control in [panel.walk_button, panel.step_button, panel.preview_caption, panel.mirror, panel.balance_label, panel.action_row, panel.item_scroll]:
		_check(bounds.encloses(control.get_global_rect()), label + " in viewport " + str(control.name))
	for button: Button in panel.direction_buttons.values():
		_check(bounds.encloses(button.get_global_rect()), label + " turn " + str(button.name))
	if panel.current_tab != "appearance": _check_page(panel, label)
	if not out.is_absolute_path(): return
	await RenderingServer.frame_post_draw
	_check(get_viewport().get_texture().get_image().save_png(out.path_join(label + ".png")) == OK, label)


func _check_page(panel: RefCounted, label: String) -> void:
	var viewport: Rect2 = panel.item_scroll.get_global_rect()
	var first: int = panel.item_page * panel.items_per_page
	for i in panel.visible_items.size():
		var id: String = panel.visible_items[i].id
		var item := main.overlay.find_child("WardrobeItem_" + id, true, false) as Button
		var row: Rect2 = item.get_parent().get_global_rect()
		if i >= first and i < first + panel.items_per_page:
			_check(viewport.grow(1).encloses(row), label + " visible row " + id)
		else:
			_check(not viewport.grow(-1).intersects(row), label + " clipped extra row " + id)


func _frames(count: int) -> void:
	for _i in count: await get_tree().process_frame


func _check(ok: bool, detail: String) -> void:
	if not ok and not errors.has(detail): errors.append(detail)
