extends "res://game/review/actor_reel.gd"
## Twelve seconds in the actual passenger lens, from mounting to a natural exit.

func _scene(args: PackedStringArray) -> void:
	current = "ride"
	aim = Vector3(-9.7, 0.94, 10)
	world.camera.size = 8.4
	world.place_player(world._point_by_id("ride-tide").position)
	world.facing = "back_left"
	world.settle_avatar()
	var dark := "night" in args
	world.set_time_of_day("night" if dark else "noon")
	_mark("潮汐貝殼輪　·　燈光" if dark else "潮汐貝殼輪　·　木棧道")
	await _shoot(48)
	if not world.start_ride():
		failed = true
		return
	_mark("晚風　·　換裝" if dark else "日光　·　迎風")
	for tick in 390:
		await RenderingServer.frame_post_draw
		if not world.is_riding(): break
		if world.last_avatar_action != "sit": failed = true
		_append(_image())
	if world.is_riding() or count < 396: failed = true
	_mark("回到木棧道")
	await _shoot(48)
	if not is_equal_approx(world.camera.size,8.4) or world.last_avatar_action != "idle": failed = true


func _process(delta: float) -> void:
	if is_instance_valid(world) and world.is_riding(): return
	super._process(delta)
