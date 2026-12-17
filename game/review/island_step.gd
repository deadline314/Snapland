extends Node
## Snapshot the same live island Sprite, hair viewport, equipment and lighting
## as ordinary travel. Freeze only the physics clock between the selected poses.
const Park = preload("res://game/world/park_world.gd")
const Guard = preload("res://game/core/test_save_guard.gd")
const VIEWS := ["front", "front_right", "right", "back_right", "back", "back_left", "left", "front_left"]
const STEPS := [Vector2.DOWN, Vector2(1, 1), Vector2.RIGHT, Vector2(1, -1), Vector2.UP, Vector2(-1, -1), Vector2.LEFT, Vector2(-1, 1)]
const TILE := Vector2i(280, 360)
var world: Park
var out: String
var failed := false
var complete := false


func _ready() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or not out.is_absolute_path() or not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		push_error("Need an isolated native review directory and save")
		get_tree().quit(2)
		return
	get_window().content_scale_size = Vector2i(1280, 720)
	get_window().size = get_window().content_scale_size
	world = Park.new()
	add_child(world)
	world.player.position = Vector3(0, 0.3, -26)
	for i in 5:
		await get_tree().physics_frame
	world.set_physics_process(false)
	world.set_process(false)
	world.camera.size = 4.8
	world.allow_follow_interpolation = false
	var store := world.avatar_equipped.duplicate()
	var look := world.avatar_appearance.duplicate()
	for preset in OS.get_cmdline_user_args():
		if preset == "complete": complete = true
		if preset.begins_with("outfit-"): store.outfit = preset
		if preset.begins_with("hat-"): store.hat = preset
		if preset in ["bob", "curly"]: look.hair = preset
		if preset in ["deep", "olive", "bronze", "cool"]: look.skin = preset
		if preset in ["elf", "imp"]: look.species = preset
	world.set_avatar_look(look, store)
	for row in VIEWS.size():
		await _survey(row)
	await _change_pace()
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if not failed:
		print("PASS: eight native travel rows with approach, stride and rest")
	get_tree().quit(1 if failed else 0)


func _survey(row: int) -> void:
	var view: String = VIEWS[row]
	var heading: Vector2 = STEPS[row].normalized()
	var columns := 16 if complete else 8
	var sheet := Image.create(TILE.x * (columns + 2), TILE.y, false, Image.FORMAT_RGB8)
	world.player.position = Vector3(0, 0.3, -26)
	world.player.velocity = Vector3.ZERO
	world.facing = view
	world._sync_external_avatar_reposition()
	world.walk_distance_phase = 0.0
	world._physics_process(1.0 / 60.0)
	await _collect(sheet, 0)
	var pressed := []
	if heading.x != 0: pressed.append("move_right" if heading.x > 0 else "move_left")
	if heading.y != 0: pressed.append("move_down" if heading.y > 0 else "move_up")
	for key in pressed: Input.action_press(key)
	var column := 1
	for i in 142:
		await get_tree().physics_frame
		world._physics_process(1.0 / 60.0)
		if world.last_avatar_direction != view or world.last_avatar_source_action != "walk": continue
		var expected := (column - 1) if complete else column * 2 - 1
		if world.last_step_exposure == expected:
			await _collect(sheet, column)
			column += 1
			if column == columns + 1: break
	for key in pressed: Input.action_release(key)
	for tick in 17:
		await get_tree().physics_frame
		world._physics_process(1.0 / 60.0)
	await _collect(sheet, columns+1)
	if column != columns+1 or world.avatar_is_walking or sheet.save_png(out.path_join(view + ".png")) != OK:
		push_error("Incomplete native walk row " + view + " column " + str(column))
		failed = true
	print("Review " + view + " at " + str(world.player.position) + "  " + str(world.last_avatar_source_action))


func _change_pace() -> void:
	var strip := Image.create(TILE.x * 10, TILE.y, false, Image.FORMAT_RGB8)
	world.player.position = Vector3(0, 0.3, -26)
	world.facing = "right"
	world._sync_external_avatar_reposition()
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.physical_keycode = KEY_SHIFT
	shift.pressed = true
	Input.parse_input_event(shift)
	Input.flush_buffered_events()
	Input.action_press("move_right")
	var captures := [10, 32, 60, 77, 87, 92, 94, 101, 111, 130]
	var slow := 0.0
	var quick := 0.0
	for tick in 132:
		await get_tree().physics_frame
		if tick == 61:
			shift.pressed = false
			Input.parse_input_event(shift)
			Input.flush_buffered_events()
		if tick == 84:
			Input.action_release("move_right")
			Input.action_press("move_left")
		if tick == 107: world.apply_settings({"reduced_motion":true})
		if tick == 114: Input.action_release("move_left")
		world._physics_process(1.0 / 60.0)
		if tick == 60: slow = world.player.velocity.x
		if tick == 77: quick = world.player.velocity.x
		if tick in captures: await _collect(strip, captures.find(tick))
	print("Review shift=", slow, " brisk=", quick, " turn=", world.facing, " rest=", world.last_avatar_action)
	if not is_equal_approx(slow, Park.AVATAR_WALK_SPEED) or not is_equal_approx(quick, Park.AVATAR_RUN_SPEED) or world.facing != "left" or world.last_avatar_action != "idle" or world.avatar.offset != Vector2.ZERO or strip.save_png(out.path_join("turn.png")) != OK:
		push_error("Pace or reversal did not reach a stable stance")
		failed = true


func _collect(sheet: Image, column: int) -> void:
	# Keep the optical scale identical and center on the physical walker.
	world.camera.position = world.player.position + Park.CAMERA_OFFSET
	world.camera.look_at(world.player.position + Vector3.UP)
	world._update_sprite_grounding()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	frame.convert(Image.FORMAT_RGB8)
	var center := Vector2i(world.camera.unproject_position(world.avatar.global_position).round())
	sheet.blit_rect(frame, Rect2i(center - TILE / 2, TILE), Vector2i(column * TILE.x, 0))
