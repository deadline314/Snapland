extends SceneTree
## The maintained plaza: its services stay where they were, its broadcast leaves
## out a visitor with no photograph on file, and its cameras follow the walker.

var failures := 0


func _check(condition: bool, message: String) -> void:
	if condition: return
	failures += 1
	push_error("Showroom: " + message)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world: Node3D = load("res://game/world/park_world.gd").new()
	root.add_child(world)
	await physics_frame
	await physics_frame
	for id: String in ["guide", "album", "settings", "clock", "quest-001", "quest-002", "ride-tide"]:
		_check(not world._point_by_id(id).is_empty(), "%s is still in the plaza" % id)
	var room: Node3D = world.showroom
	var caption := world.find_child("BroadcastCaption", true, false) as Label3D
	_check(caption != null and caption.text == "查無此人", "a visitor with no photograph is not on file")
	var hidden: Array[String] = [room._look_at_camera(), room._wave_at_mascot()]
	world.set_sticker_count(1)
	_check(caption.text == "在冊", "the first photograph puts them on file")
	_check(room._look_at_camera() != hidden[0] and room._wave_at_mascot() != hidden[1], "the plaza answers a filed visitor differently")
	for visual: Node in world.player.find_children("*", "Sprite3D", true, false):
		_check((visual as VisualInstance3D).layers == room.HERO_LAYER, "%s can be left out of the broadcast" % visual.name)
	var head: Node3D = room._heads[1]
	world.player.position = Vector3(2, 0.2, 6)
	for frame in 90: await process_frame
	var aim := head.global_basis.z
	var way: Vector3 = (world.player.position - head.global_position) * Vector3(1, 0, 1)
	_check(Vector2(aim.x, aim.z).normalized().dot(Vector2(way.x, way.z).normalized()) > 0.9, "a camera keeps the walker in frame")
	world.queue_free()
	await process_frame
	print("Showroom checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)
