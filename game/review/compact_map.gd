extends Node
## Use the isolated native runner. Test real menu rectangles after text reflows.
const MainScene := preload("res://game/main.tscn")
const Films := preload("res://game/story/cutscene_book.gd")
const Guard := preload("res://game/core/test_save_guard.gd")


func _ready() -> void:
	# Arrival films (MAIN-127) stay out: this walks on by itself.
	Films.use({"none": {}})
	var target := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var error := Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir())
	if not error.is_empty() or target.is_empty():
		get_tree().quit(2)
		return
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for zone in ["welcome", "harbor", "candy", "nightmarket", "circus"]:
		for i in range(1, 13):
			Progress.photos["photo-%s-game-%d" % [zone, i]] = {}
	Progress.settings.fullscreen = false
	Progress.settings.reduced_motion = true
	Progress.settings.ui_scale = 1.25
	if not Progress.save_progress():
		get_tree().quit(1)
		return
	var window := get_window()
	window.content_scale_size = Vector2i(800, 600)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	window.size = Vector2i(800, 600)
	await get_tree().process_frame
	var main := MainScene.instantiate()
	get_tree().root.add_child(main)
	for i in 6:
		await get_tree().process_frame
	var ok := true
	for zone in ["circus", "cinema"]:
		if not main._travel_to_region(zone):
			ok = false
			break
		for i in 360:
			await get_tree().process_frame
			if not main.changing_region and not main._transition_busy():
				break
		main._show_map()
		for i in 8:
			await get_tree().process_frame
		var map: Control = main.overlay.find_child("*MapPanel", true, false)
		if map == null:
			push_error("No regional map after travel to " + zone)
			ok = false
			break
		var nodes := [map, main.modal_footer, main.overlay.find_child("*MapLocations", true, false), main.overlay.find_child("*MapTerrain", true, false)]
		for node: Control in nodes:
			if node == null:
				ok = false
				continue
			print("Review ", zone, " ", node.name, " ", node.get_global_rect(), " min ", node.get_combined_minimum_size())
			ok = ok and window.get_visible_rect().grow(0.5).encloses(node.get_global_rect())
		var chart = nodes[3]
		var locations: HFlowContainer = nodes[2]
		if chart == null or locations == null:
			ok = false
			break
		var count := locations.get_child_count()
		if count != chart.markers.size() or count < 1:
			push_error("Expected a numbered pin for each location")
			ok = false
			break
		for i in count:
			var entry := locations.get_child(i) as Label
			var pin: Vector2 = chart.markers[i]
			entry.mouse_entered.emit()
			if chart.hot != i or chart._pin_at(pin) != i or not entry.tooltip_text.begins_with(chart._get_tooltip(pin)):
				push_error("Map popover does not match stop %d" % i)
				ok = false
			entry.mouse_exited.emit()
			ok = ok and chart.hot == -1 and entry.get_line_count() == 1
		locations.get_child(count - 1).mouse_entered.emit()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		if pic.save_png(target.path_join(zone + ".png")) != OK:
			ok = false
		main._close()
		main._travel_to_region("welcome")
		for i in 360:
			await get_tree().process_frame
			if not main.changing_region and not main._transition_busy():
				break
	main.queue_free()
	for i in 8:
		await get_tree().process_frame
	if ok:
		print("PASS: small regional maps fit at 125%")
	get_tree().quit(int(not ok))
