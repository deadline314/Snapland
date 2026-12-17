extends Node
## Inspect the same interaction point in the sun, at night, on a rise and on
## the moving carousel. Only the lens and starting positions are staged.
const Park := preload("res://game/world/park_world.gd")
const Guard := preload("res://game/core/test_save_guard.gd")
var world: Park
var target: String
var failed := false


func _ready() -> void:
	target = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or not target.is_absolute_path() or not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	get_window().content_scale_size = get_window().size
	world = Park.new()
	add_child(world)
	world.allow_follow_interpolation = false
	world.camera.size = 5.6
	for tick in 8: await get_tree().physics_frame
	world.set_physics_process(false)
	for row in [
		["avenue", 0.0, -26.0, "front", "noon"],
		["noon", 0.0, -6.0, "front", "noon"],
		["ramp", -5.05, 11.2, "left", "dusk"],
		["deck", -6.35, 11.2, "back_left", "night"],
	]:
		world.set_time_of_day(row[4])
		world.place_player(Vector3(row[1], 0.25, row[2]))
		world.facing = row[3]
		world.settle_avatar()
		await _photo(row[0])
	world.set_time_of_day("noon")
	world.camera.size = 8.4
	world.place_player(Vector3(-5.8, 0.26, 11.2))
	await _photo("exterior")
	world.set_time_of_day("night")
	await _photo("lights")
	world.set_time_of_day("noon")
	world.camera.size = 6.8
	world.place_player(world._point_by_id("ride-tide").position)
	if not world.start_ride():
		failed = true
	else:
		var wheel := world.island_attractions
		wheel.set_process(false)
		for frame in 8:
			if frame > 0: wheel._process(wheel.RIDE_SECONDS / 8.0)
			if frame == 4:
				world.set_avatar_look({"skin":"deep", "hair":"curly"}, {"hat":"hat-sailor", "outfit":"outfit-rainvest"})
			if frame == 6: world.set_time_of_day("night")
			world._physics_process(1.0 / 60.0)
			await _photo("seat%d" % frame)
		world.apply_settings({"reduced_motion":true})
		wheel._process(0.01)
		world._physics_process(1.0 / 60.0)
		await _photo("still")
		world.end_ride()
		await _photo("exit")
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if not failed: print("PASS: native ground and ride views saved")
	get_tree().quit(1 if failed else 0)


func _photo(tag: String) -> void:
	var at := world.player.global_position
	if not world.is_riding():
		if tag in ["exterior", "lights"]: at = Vector3(-9.7, 1.0, 10)
		world.camera.position = at + Park.CAMERA_OFFSET
		world.camera.look_at(at + Vector3.UP * 1.1)
	world._update_sprite_grounding()
	for tick in 4: await RenderingServer.frame_post_draw
	var depth := Park.AvatarRenderer.FEET_BASELINE + Park.SPRITE_FOOT_GUARD_PIXELS - Park.AvatarRenderer.CANVAS_SIZE.y * 0.5
	var feet := world.avatar.global_position - world.camera.global_basis.y * (depth * world.avatar.pixel_size)
	var point := world.camera.unproject_position(feet)
	var center := world.camera.unproject_position(world.avatar_contact_shadow.global_position)
	print("Review ", tag, " sole ", point.round(), " contact ", center.round(), " ground ", snappedf(feet.y,0.001), " player ", snappedf(world.player.global_position.y, 0.001))
	var image := get_viewport().get_texture().get_image()
	if image.save_png(target.path_join(tag + ".png")) != OK: failed = true
