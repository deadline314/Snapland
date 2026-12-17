extends Node
## Same marker and eye level for every arrival. The stand may change but
## the public interaction point may not move with it.
const Park := preload("res://game/world/park_world.gd")
const Guard := preload("res://game/core/test_save_guard.gd")


func _ready() -> void:
	var target := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or not target.is_absolute_path() or not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	get_window().content_scale_size = get_window().size
	var world := Park.new()
	add_child(world)
	world.allow_follow_interpolation = false
	for i in 8: await get_tree().physics_frame
	world.set_physics_process(false)
	var args := OS.get_cmdline_user_args()
	var fail := false
	for phase in ["noon", "night"]:
		world.set_time_of_day(phase)
		if phase == "night" and "short" in args: break
		world.camera.size = Park.ISLAND_VIEW_HEIGHT if "play" in args else 8.9
		for i in 12:
			var id := "game-%03d" % (i + 1)
			var at: Vector3 = world._point_by_id(id).position
			var feet := at + Vector3(0.35, 0, 0.34)
			feet.y = world.ground_surface_y(feet) + 0.1
			world.place_player(feet)
			world.facing = "back_left"
			world.settle_avatar()
			var focus := at + Vector3(0, 1.35, -0.85)
			world.camera.position = focus - Vector3.UP * 1.1 + Park.CAMERA_OFFSET
			world.camera.look_at(focus)
			world._update_sprite_grounding()
			world._update_lamp_selection(true)
			world._update_district_label_visibility()
			for tick in 5: await RenderingServer.frame_post_draw
			var frame := get_viewport().get_texture().get_image()
			if frame.save_jpg(target.path_join("%s-%02d.jpg" % [phase, i + 1]), 0.95) != OK: fail = true
	world.queue_free()
	for i in 3: await get_tree().process_frame
	if not fail: print("PASS: welcome station approaches")
	get_tree().quit(int(fail))
