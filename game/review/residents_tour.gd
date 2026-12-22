extends Node3D
## Stands the walker beside every resident and takes a picture of each; checks
## placing, light and scale by eye, not gameplay.
## Arguments after `--`: `regions=harbor,coast phases=noon,night near=1 pose=a grid=1`.
## near=1 has the walker close enough to be looked at, pose= holds one cell and
## crop=1 keeps only the surroundings of the figure,
## grid=1 marks metres on the ground in the region's own coordinates.

const Residents := preload("res://game/world/residents.gd")

var options := {"regions": "", "phases": "noon", "near": "0", "pose": "", "grid": "0", "points": "", "crop": "0"}
const NEAR := [Vector3(1.5, 0, 0.5), Vector3(-1.5, 0, 0.5), Vector3(0.6, 0, 1.6), Vector3(-0.6, 0, 1.8), Vector3(0.4, 0, 2.4)]
const FAR := [Vector3(0.6, 0, 4.4), Vector3(4.4, 0, 1.0), Vector3(-4.4, 0, 1.0), Vector3(-3, 0, 4.0)]


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var out := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("Residents tour needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	var world: Node3D = load("res://game/world/park_world.gd").new()
	add_child(world)
	await get_tree().process_frame
	world.set_sticker_count(180)
	world.apply_settings({"graphics_quality": "high"})
	var wanted: PackedStringArray = str(options.regions).split(",", false)
	var stops: Array = []
	if not str(options.points).is_empty():
		for spot: String in str(options.points).split(","): stops.append({"who": spot.replace("@", "_").replace("/", "_"), "region": spot.get_slice("@", 0), "at": Array(spot.get_slice("@", 1).split_floats("/"))})
	else:
		stops = Residents.table().posts.filter(func(post: Dictionary) -> bool: return wanted.is_empty() or str(post.region) in wanted)
	var taken := 0
	for post: Dictionary in stops:
		var region := str(post.region)
		var place: Node3D = world if region == "coast" else world.district_host.ensure(region)
		var spot := Vector3(post.at[0], 0.0, post.at[1])
		var beside := spot
		for offset: Vector3 in [Vector3.ZERO] if not str(options.points).is_empty() else (NEAR if options.near == "1" else FAR) + [_nearest_point(world, place, spot)]:
			beside = spot + offset
			beside.y = place.ground_surface_y(world.to_global(beside)) if region == "coast" else place.district_ground_y(beside)
			world.place_player(place.to_global(beside) + Vector3(0, 0.05, 0))
			# A blocked spot sends the walker elsewhere; try the next side.
			if place.to_global(beside).distance_to(world.player.global_position) < 0.5: break
		world.settle_avatar()
		world.district_host.track(world.player.position, 1.0)
		if options.grid == "1": _grid(place, spot, beside.y)
		for phase: String in str(options.phases).split(","):
			world.set_time_of_day(phase)
			for frame in 20: await get_tree().process_frame
			if not str(options.pose).is_empty() and is_instance_valid(place.residents):
				for figure in place.residents.figures:
					figure.set_process(false)
					figure._show(str(options.pose), figure._works_left)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var picture := get_viewport().get_texture().get_image()
			if options.crop == "1":
				var middle := Vector2i(world.camera.unproject_position(place.to_global(Vector3(spot.x, beside.y + 0.9, spot.z))) * get_viewport().get_screen_transform().get_scale())
				var frame := Rect2i(middle - Vector2i(200, 150), Vector2i(400, 300)).intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
				if frame.has_area(): picture = picture.get_region(frame)
			picture.save_png(out.path_join("%s-%s%d-%s.png" % [region, post.who, taken, phase]))
			taken += 1
	print("CAPTURED: residents tour, %d views; acceptance requires image inspection" % taken)
	get_tree().quit(0)


## The way from `spot` to the closest thing to do, where the walker can always stand.
func _nearest_point(world: Node3D, place: Node3D, spot: Vector3) -> Vector3:
	var best := Vector3(0, 0, INF)
	for point: Dictionary in world.points:
		var way: Vector3 = place.to_local(point.position) - spot
		way.y = 0.0
		if way.length() < best.length(): best = way
	return best


## Metre lines over the ground, labelled every second metre.
func _grid(place: Node3D, middle: Vector3, height: float) -> void:
	var lines := ImmediateMesh.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.no_depth_test = true
	paint.vertex_color_use_as_albedo = true
	var origin := Vector2(roundf(middle.x), roundf(middle.z))
	lines.surface_begin(Mesh.PRIMITIVE_LINES, paint)
	for step in range(-8, 9):
		for along in 2:
			var strong := posmod(int(origin[along]) + step, 2) == 0
			lines.surface_set_color(Color(0.2, 1, 0.4) if strong else Color(0.1, 0.45, 0.2))
			var across := origin[along] + step
			var from := Vector3(across, height + 0.05, origin.y - 8) if along == 0 else Vector3(origin.x - 8, height + 0.05, across)
			lines.surface_add_vertex(from)
			lines.surface_set_color(Color(0.2, 1, 0.4) if strong else Color(0.1, 0.45, 0.2))
			lines.surface_add_vertex(from + (Vector3(0, 0, 16) if along == 0 else Vector3(16, 0, 0)))
	lines.surface_end()
	var mesh := MeshInstance3D.new()
	mesh.mesh = lines
	place.add_child(mesh)
	for x in range(int(origin.x) - 6, int(origin.x) + 7, 2):
		for z in range(int(origin.y) - 6, int(origin.y) + 7, 2):
			if posmod(x, 2) + posmod(z, 2) > 0: continue
			var label := Label3D.new()
			label.text = "%d,%d" % [x, z]
			label.font_size = 60
			label.outline_size = 16
			label.no_depth_test = true
			label.fixed_size = false
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.position = Vector3(x, height + 0.1, z)
			place.add_child(label)
