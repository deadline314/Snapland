extends Node
## Exercise a cold family and switch tabs while checking the 216 sources.
const MainScene = preload("res://game/main.tscn")
const Guard = preload("res://game/core/test_save_guard.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
var failures := 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	Progress.reset_progress()
	Progress.intro_seen = true
	var main := MainScene.instantiate()
	get_tree().root.add_child(main)
	for _i in 4: await get_tree().process_frame
	main._show_wardrobe()
	var panel = main.wardrobe_panel
	var family = main.world.avatar_renderer.garment_overlays
	_check(panel.renderer == main.world.avatar_renderer, "fitting and island share the same renderer")
	_check(not family.complete(), "the first coat check is lazy")
	for _i in 5: await get_tree().process_frame
	_check(family._pending.is_empty(), "appearance does not read the long vest")
	var seen := _sources(panel.renderer)
	panel._show_tab("closet")
	(main.overlay.find_child("WardrobeItem_outfit-rainvest", true, false) as Button).pressed.emit()
	_check((main.overlay.find_child("WearSelected", true, false) as Button).disabled, "wear waits for the complete coat")
	await get_tree().process_frame
	_check(not family.complete() and family.cache_snapshot().validated_cels == 0, "a partly checked family stays hidden")
	var checked: int = family._pending.size()
	_check(checked > 0, "the requested item starts its check")
	main._close()
	for _i in 3: await get_tree().process_frame
	_check(family._scan._sheet == null, "no inspection sheet held while away")
	_check(family._pending.size() == checked and _sources(panel.renderer) == seen, "close pauses the scan without filling live caches")
	main._show_wardrobe()
	panel = main.wardrobe_panel
	panel._show_tab("shop")
	panel._show_tab("closet")
	(main.overlay.find_child("WardrobeItem_outfit-rainvest", true, false) as Button).pressed.emit()
	var slices := 0
	var peak := 0
	# Call the same per-frame preparation in isolation so rendering time
	# and the scene's own frame rate do not contaminate this measurement.
	main.set_process(false)
	while not family.complete() and slices < 240:
		var before := Time.get_ticks_usec()
		panel.prepare_clothes()
		peak = maxi(peak, Time.get_ticks_usec() - before)
		slices += 1
		await get_tree().process_frame
	main.set_process(true)
	_check(slices > 1 and family.complete() and family.cache_snapshot().validated_cels == 216, "all cels verified in bounded steps")
	_check(_sources(panel.renderer) == seen, "costume validation does not stock unused walk drawings")
	_check(Progress.equipped.outfit != "outfit-rainvest", "preparing a preview does not equip the garment")
	var wear := main.overlay.find_child("WearSelected", true, false) as Button
	_check(not wear.disabled and panel.preview_caption.text.contains("雨天長背心"), "ready to wear without a second selection")
	var original: Texture2D = panel.preview.texture
	_check(original == panel.renderer.texture(panel.draft_appearance, panel.draft_equipped), "mirror shows the approved garment")
	await _capture("check")
	wear.pressed.emit()
	_check(Progress.equipped.outfit == "outfit-rainvest", "wear once")
	panel._set_preview_direction("front_right")
	await _capture("wear")
	_check(family.cache_snapshot().decoded_images <= 12, "validated family is not pinned in RAM")
	panel._cancel()
	var players := Release.capture(main.audio)
	main.audio.shutdown()
	main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), players), "release fitting room audio")
	print("Review garment slices ", slices, " max us ", peak)
	if failures == 0: print("PASS: fitting room prepares all 216 poses across tab changes, previews and equips once")
	get_tree().quit(int(failures > 0))


func _sources(renderer: RefCounted) -> Array:
	return [renderer._walk_source_image_cache.size(), renderer._stable_walk_pixels.images.size(),
			renderer._stable_idle_pixels.images.size(), renderer.animation_library._images.size()]


func _capture(label: String) -> void:
	var dest := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or not dest.is_absolute_path(): return
	for _frame in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_check(get_viewport().get_texture().get_image().save_png(dest.path_join(label + ".png")) == OK, label)


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
