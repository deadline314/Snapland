extends "res://game/review/actor_reel.gd"
## The normal pass uses the game's own follow camera; the close pass is a
## separate art check, using the same ground, light and walking input.
const Harbor = preload("res://game/world/harbor_world.gd")
const Theatre = preload("res://game/world/theatre_world.gd")
var detail := false


func _scene(args: PackedStringArray) -> void:
	if "courts" in args:
		detail = true
		world.camera.size = 8.4
		for row in [["風帆工坊", "game-001"], ["潮池廣場", "game-008"], ["泡泡拍貼", "game-010"], ["月影劇台", "game-012"]]:
			var at: Vector3 = world._point_by_id(row[1]).position
			await _cross(row[0], at + Vector3(-3.0, 0.2, -1.45), "move_right", 62)
		return
	if "districts" in args:
		await _other_routes()
		return
	for pass_name: String in args:
		if pass_name == "quiet": world.apply_settings({"reduced_motion": true})
		detail = pass_name == "detail"
		world.camera.size = 5.7 if detail else Park.ISLAND_VIEW_HEIGHT
		world.allow_follow_interpolation = not detail
		await _cross("迎賓大道", Vector3(0, 0.25, -18.1), "move_down", 177)
		await _cross("風車踏板", Vector3(0, 0.25, -26), "move_right", 84)
		await _cross("路燈", Vector3(-3.3, 0.25, 5.0), "move_right", 88)


func _other_routes() -> void:
	world.camera.size = Park.ISLAND_VIEW_HEIGHT
	await _cross("迎賓碼頭", Vector3(0.0, 0.34, 16.0), "move_down", 90)
	world.queue_free()
	await get_tree().process_frame
	world = Harbor.new()
	add_child(world)
	await _cross("燈塔橋", Vector3(0.25, 0.30, -8.3), "move_down", 96)
	world.queue_free()
	await get_tree().process_frame
	var stage := Theatre.new()
	world = stage
	add_child(stage)
	await _cross("星光橋", Theatre.ENTRY, "move_left", 132)
	stage.pass_through(true)
	for i in 100:
		await get_tree().process_frame
		if not stage.is_passing(): break
	if stage.is_passing(): failed = true
	await _cross("劇院座席", Vector3(-10.1, -39.55, 11.4), "move_right", 78)
	await _cross("舞台", Vector3(-9.3, -38.8, -3.6), "move_left", 82)


func _process(delta: float) -> void:
	if detail: super._process(delta)


func _cross(caption: String, start: Vector3, key: String, length: int) -> void:
	world.place_player(start)
	world.facing = "front" if key == "move_down" else "right"
	world.settle_avatar()
	_mark(caption + ("　·　動作近看" if detail else "　·　遊戲鏡頭"))
	await _shoot(9)
	Input.action_press(key)
	var before := world.player.global_position
	for i in length:
		await RenderingServer.frame_post_draw
		if i % 12 == 0:
			var inspect: Dictionary = world.occlusion_controller.statistics()
			print("Occlusion ", count, " ", world.player.global_position.snappedf(0.01), " ", inspect.active, " ", snappedf(inspect.fade_weight,0.01))
		_append(_image())
	Input.action_release(key)
	if world.player.global_position.distance_to(before) < 1.5:
		printerr("No walking travel at ", caption)
		failed = true
	await _shoot(12)
