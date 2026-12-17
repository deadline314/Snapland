extends "res://game/review/actor_reel.gd"
## Same shoes, lens and input in four light profiles. Use "short" to
## inspect static colour without waiting for a full route.


func _scene(args: PackedStringArray) -> void:
	var short := "short" in args
	world.camera.size = 5.0
	for row in [
		["noon", "warm", "windswept", "ink", "outfit-tide", "hat-none"],
		["noon", "deep", "bob", "silver", "outfit-rainvest", "hat-flower"],
		["dusk", "deep", "windswept", "chestnut", "outfit-gold", "hat-none"],
		["night", "warm", "curly", "ink", "outfit-rainvest", "hat-sailor"],
		["dawn", "deep", "bob", "silver", "outfit-rainvest", "hat-flower"],
	]:
		world.set_time_of_day(row[0])
		var look := world.avatar_appearance.duplicate()
		look.merge({"skin":row[1], "hair":row[2], "hair_color":row[3]}, true)
		world.set_avatar_look(look, {"outfit":row[4], "hat":row[5]})
		world.place_player(POSITION)
		world.facing = "front"
		world.settle_avatar()
		_mark(row[0] + " / " + row[1])
		await _shoot(12)
		if short: continue
		Input.action_press("move_down")
		await _shoot(22)
		Input.action_press("move_right")
		await _shoot(19)
		Input.action_release("move_down")
		await _shoot(24)
		Input.action_release("move_right")
		await _shoot(13)
	if short: return
	world.set_avatar_look({"skin":"deep","hair":"windswept"}, {"outfit":"outfit-gold", "hat":"hat-none"})
	world.camera.size = 6.4
	for role in STAFF:
		world.set_time_of_day("night" if role == "imp" else "noon")
		var actor := world._npc_record_for_role(role)
		var spot: Vector3 = actor.activity_root.global_position
		var side := -1.0 if role == "announcer" else 1.0
		var at := spot + Vector3.RIGHT * side * 1.94
		at.y = world.ground_surface_y(at) + 0.12
		world.place_player(at)
		world.facing = "front"
		world.settle_avatar()
		current = role
		aim = spot.lerp(at, 0.5)
		_mark(STAFF[role])
		await _shoot(90)
