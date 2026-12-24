extends Node
## Capture the live, unmodified follow camera at nine standing positions.
## Run through tools/run_native_capture.py. Record peak draw calls after
## settling, and the difference with this district hidden as an estimate.
const Main = preload("res://game/main.tscn")
const Films = preload("res://game/story/cutscene_book.gd")
const Guard = preload("res://game/core/test_save_guard.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
const VIEWS := {
	"cinema": {
		"carpet": Vector3(13.7, 1, -9.0), "projector": Vector3(-9.0, 0.8, -2.4),
		"street": Vector3(-6.7, 0.20, 9.7), "camera": Vector3(13.0, 1.1, 4.3),
	},
	"theatre": {
		"islet": Vector3(-7.5, 1.6, 1.4), "corridor": Vector3(-24.1, -40.0, 10.2),
		"seats": Vector3(-10.1, -39.55, 11.4), "stage": Vector3(-9.3, -38.8, -3.6),
		"bow": Vector3(2.8, -38.3, -4.9),
	},
}
var main: Node
var out := ""
var failures: Array[String] = []
var rows: Array[Dictionary] = []


func _ready() -> void:
	# Arrival films (MAIN-127) stay out: this walks on by itself.
	Films.use({"none": {}})
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or not out.is_absolute_path() or not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		push_error("Need a native renderer, output directory and isolated save")
		get_tree().quit(2)
		return
	get_window().content_scale_size = Vector2i(1280, 720)
	get_window().size = Vector2i(1280, 720)
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.fullscreen = false
	Progress.settings.ui_scale = 1.0
	Progress.settings.roaming_thief = false
	Progress.settings.island_events = false
	Progress.arrival_stamps = {"cinema":true, "theatre":true, "welcome":true}
	for region in Progress.ZONES:
		for i in range(1, 13):
			Progress.photos["photo-%s-game-%d" % [region, i]] = {}
		for suffix in ["explore-1", "explore-2", "explore-3", "story-1", "quest-1", "quest-2"]:
			Progress.photos["photo-%s-%s" % [region, suffix]] = {}
	Progress.save_progress()
	main = Main.instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _frames(6)
	for region in VIEWS:
		if not main._travel_to_region(region):
			failures.append("admission " + region)
			continue
		for i in 360:
			await get_tree().process_frame
			if not main.changing_region and not main._transition_busy():
				break
		var district: Node3D = main.region_world()
		var below := false
		for label in VIEWS[region]:
			if region == "theatre" and label != "islet" and not below:
				district.pass_through(true)
				for frame in 300:
					await get_tree().process_frame
					if not district.is_passing():
						break
				if district.is_passing():
					failures.append("passage timeout")
				below = true
			var spot: Vector3 = VIEWS[region][label]
			if not district.is_walkable(spot):
				failures.append("not walkable " + label)
			main.world.place_player(district.to_global(spot))
			main.world.settle_avatar()
			await _frames(12)
			var before := district.find_children("*", "", true, false).size()
			for phase in ["noon", "night"]:
				Progress.settings.time_phase = phase
				main._refresh()
				await _frames(8)
				await _sample(region, label, phase, district, spot)
			if district.find_children("*", "", true, false).size() > before:
				failures.append("unexpected new nodes on time change " + label)
	if main._travel_to_region("welcome"):
		for i in 360:
			await get_tree().process_frame
			if not main.changing_region and not main._transition_busy(): break
		await _frames(10)
	if main.world_region != "welcome" or not is_equal_approx(main.world.camera.size, main.world.ISLAND_VIEW_HEIGHT) or not is_zero_approx(main.world.camera.v_offset):
		failures.append("restore island framing")
	var file := FileAccess.open(out.path_join("metrics.json"), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(rows, "\t"))
		file.close()
	else:
		failures.append("cannot write draw statistics")
	var streams := Release.capture(main.audio)
	main.queue_free()
	await _frames(8)
	if not await Release.wait_for_release(get_tree(), streams):
		failures.append("release audio")
	for problem in failures:
		push_error(problem)
	if failures.is_empty():
		print("PASS: cinema and theatre nine views at noon and night")
	get_tree().quit(int(not failures.is_empty()))


func _sample(region: String, label: String, phase: String, district: Node3D, spot: Vector3) -> void:
	var peak := 0
	var visible := 0
	for frame in 6:
		await RenderingServer.frame_post_draw
		peak = maxi(peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		visible = maxi(visible, get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	var key := label + "-" + phase
	if not is_equal_approx(main.world.camera.size, district.exploration_height()):
		failures.append("framing " + key)
	for sign: Label3D in district.local_sign_labels:
		if sign.is_visible_in_tree() and not district._sign_fits_view(sign):
			failures.append("cut off sign " + sign.text + " at " + key)
	var image := get_viewport().get_texture().get_image()
	var nodes := district.find_children("*", "", true, false).size() + 1
	if image.get_size() != Vector2i(1280, 720) or image.save_png(out.path_join(key + ".png")) != OK:
		failures.append("capture " + key)
	if main.world_region != region or main.world.player.global_position.distance_to(district.to_global(spot)) > 0.65:
		failures.append("moved " + key)
	district.hide()
	await _frames(4)
	var remaining := get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	district.show()
	await _frames(3)
	var delta := visible - remaining
	var area := str(main.area_label.text)
	rows.append({"key":key, "area":area, "nodes":nodes, "total":peak, "visible":visible, "district_estimate":delta})
	print("Review ", key, " ", area, " nodes ", nodes, " total ", peak, " visible ", visible, " district ", delta)
	if peak <= 0 or peak > 2200 or nodes > 900 or delta <= 0 or delta > 800:
		failures.append("render budget " + key)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
