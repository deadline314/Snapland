extends Node3D
## Photographs the ride machines on an empty dark floor, with a hero in a seat.
## Arguments after `--`: `rides=pier_swing,... at=0,0.45 power=1 shots=1`.
## `at` is shares of a run; `shots=1` adds the four on-ride cameras. Shapes and
## motion only: it does not play the game.
const Catalog := preload("res://game/rides/ride_catalog.gd")
const LongLens := preload("res://game/world/long_lens.gd")
const Rig := preload("res://game/rides/ride_rig.gd")
const Poses := preload("res://game/photo/pose_book.gd")

var options := {"rides": "", "at": "0,0.45", "power": "0.4", "shots": "0", "phase": "night"}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty():
		push_error("The ride tour needs a GPU and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	var night: bool = options.phase == "night"
	_stage(night)
	var lens: Camera3D = LongLens.new()
	add_child(lens)
	var close := Camera3D.new()
	close.fov = 42.0
	add_child(close)
	var wanted: Array = Catalog.ROWS.keys() if options.rides.is_empty() else Array(options.rides.split(","))
	var count := 0
	for id: String in wanted:
		var row: Dictionary = Catalog.ROWS[id]
		var rig: Node3D = Catalog.build(id)
		add_child(rig)
		rig.settle()
		rig.set_night(1.0 if night else 0.2)
		rig.set_power(float(options.power))
		var riders: Array = []
		for index in mini(rig.seats.size(), 3): riders.append(_rider(rig.seats[index]))
		var aim: Vector3 = row.get("aim", Vector3(0, 3.2, 0))
		lens.size = row.get("height", 12.0)
		lens.make_current()
		for share: String in options.at.split(","):
			var t: float = share.to_float() * rig.seconds
			rig.pose(t)
			var offset := Vector3(3.5, 16.5, 25)
			lens.global_position = aim + offset
			lens.look_at(aim)
			lens.focus_depth = offset.length()
			for rider: Sprite3D in riders: Rig.face(rider, lens)
			await _shoot(out.path_join("%s-%s.png" % [id, share.replace(".", "_")]))
			count += 1
		if options.shots == "1":
			var number := 0
			for t: float in rig.flashes():
				rig.pose(t)
				var view: Array[Vector3] = rig.photo_view(0, number)
				close.global_position = view[0]
				close.look_at(view[1], rig.photo_up(0))
				close.make_current()
				for rider: Sprite3D in riders: Rig.face(rider, close)
				await _shoot(out.path_join("%s-shot%d.png" % [id, number]))
				number += 1
				count += 1
		print("RIDE %s seconds=%.1f seats=%d nodes=%d" % [id, rig.seconds, rig.seats.size(), rig.find_children("*", "", true, false).size()])
		rig.queue_free()
		await get_tree().process_frame
	print("CAPTURED: %d ride pictures; acceptance requires image inspection" % count)
	get_tree().quit(0)


func _shoot(path: String) -> void:
	for frame in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _rider(seat: Node3D) -> Sprite3D:
	var rider := Sprite3D.new()
	Poses.dress(rider, "sit", Progress.appearance, Progress.equipped)
	rider.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD

	seat.add_child(rider)
	return rider


func _stage(night: bool) -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("#0a1018") if night else Color("#6f8794")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("#5b7488") if night else Color("#b9c6cc")
	air.ambient_light_energy = 0.55 if night else 0.8
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = air
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_color = Color("#8fb2d6") if night else Color("#fff0d6")
	sun.light_energy = 0.55 if night else 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	floor_mesh.mesh = plane
	var ground := StandardMaterial3D.new()
	ground.albedo_texture = load("res://assets/world/cold/planks.png")
	ground.albedo_color = Color("#6d675f")
	ground.uv1_scale = Vector3(40, 40, 1)
	floor_mesh.material_override = ground
	add_child(floor_mesh)
