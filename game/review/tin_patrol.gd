extends "res://game/review/actor_reel.gd"
const Yard = preload("res://game/world/toy_world.gd")
const Life = preload("res://game/world/toy_life.gd")
var guard: Life
var portrait := false


func _make_world() -> Park:
	start_position = Yard.ENTRY
	return Yard.new()


func _scene(_args: PackedStringArray) -> void:
	guard = (world as Yard)._life
	world.camera.size = 3.23
	world.set_time_of_day("noon")
	process_priority = 50
	_mark("巡邏　·　鐘樓西側")
	await _shoot(270)
	world.set_time_of_day("night")
	_mark("夜間轉身")
	await _shoot(237)
	portrait = true
	world.set_time_of_day("noon")
	world.camera.size = 4.10
	world.place_player(Vector3(-1.30, Yard.GROUND_Y, 9.05))
	world.facing = "front"
	world.settle_avatar()
	_mark("入口　·　敬禮")
	await _shoot(70)
	print("Review meeting place ", world.player.global_position, " guard ", guard.soldier_position(0))
	if guard.salute(0) < 0.9: failed = true
	world.apply_settings({"reduced_motion":true})
	_mark("減少動態")
	await _shoot(35)


func _process(_delta: float) -> void:
	if guard == null or not is_instance_valid(world): return
	aim = Vector3(-2.53, 1.00, 9.63) if portrait else guard.soldier_position(4) + Vector3.UP * 0.86
	world.camera.position = aim + (Vector3(4.4, 7.5, 9.8) if portrait else Vector3(1.4, 6.6, 10.0))
	world.camera.look_at(aim)
	world._update_sprite_grounding()
