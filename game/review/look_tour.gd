extends Node3D
## Rendering and cost survey of real play positions, not a claim of gameplay.
## Arguments after `--`: `spots=harbor,toy,road:phone,-30:-66 phases=noon,night quality=high perf=1`.
## A spot may also name a place in a district's own metres and a view height:
## `spots=harbor@12/-4,harbor@0/0@30`.
## `run=move_right` holds that key for 1.5 s before each picture.
## Writes one PNG per view and look.json (frame time, draws, primitives).

const DistrictSites = preload("res://game/world/district_sites.gd")
const PLACES := {
	"dock": Vector3(0, 0.3, 18.0), "plaza": Vector3(0, 0.3, 2.0), "avenue": Vector3(-6, 0.3, -40.0),
}

var options := {"spots": "", "phases": "noon", "quality": "high", "perf": "0", "run": ""}
var rows: Array = []


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var out := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("Look tour needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var world: Node3D = load("res://game/world/park_world.gd").new()
	add_child(world)
	await get_tree().process_frame
	world.set_sticker_count(180)
	world.apply_settings({"graphics_quality": options.quality})
	var spots: Array = PLACES.keys() + DistrictSites.regions() if options.spots.is_empty() else Array(options.spots.split(","))
	for wanted: String in spots:
		var parts := wanted.split("@")
		var spot := parts[0]
		var at := _place(world, spot)
		if parts.size() > 1 and DistrictSites.SITES.has(spot):
			var local := parts[1].split_floats("/")
			at = DistrictSites.SITES[spot].at + Vector3(local[0], 0.2, local[1])
		world.camera.size = parts[2].to_float() if parts.size() > 2 else world.ISLAND_VIEW_HEIGHT
		if DistrictSites.SITES.has(spot): world.district_host.ensure(spot)
		world.place_player(at)
		world.settle_avatar()
		world.district_host.track(at, 1.0)
		for phase: String in options.phases.split(","):
			world.set_time_of_day(phase)
			for frame in 18: await get_tree().process_frame
			if not options.run.is_empty():
				world.place_player(at)
				Input.action_press(options.run)
				await get_tree().create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			var name := "%s-%s" % [wanted.replace("@", "_").replace("/", "_").replace(":", "_"), phase]
			if options.perf == "1": await _measure(name)
			get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
			if not options.run.is_empty(): Input.action_release(options.run)
	var file := FileAccess.open(out.path_join("look.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(rows, "\t"))
	file.close()
	print("CAPTURED: look tour, %d views; acceptance requires image inspection" % (spots.size() * options.phases.split(",").size()))
	get_tree().quit(0)


## A named place, a region's arrival, an interactable's id or "x:z" in metres.
func _place(world: Node3D, spot: String) -> Vector3:
	if PLACES.has(spot): return PLACES[spot]
	if DistrictSites.SITES.has(spot): return DistrictSites.SITES[spot].at + DistrictSites.SITES[spot].arrival
	var point: Dictionary = world._point_by_id(spot)
	if not point.is_empty(): return point.position + Vector3(0, 0.3, 0)
	return Vector3(spot.get_slice(":", 0).to_float(), 0.4, spot.get_slice(":", 1).to_float())


func _measure(name: String) -> void:
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var gpu := 0.0
	var cpu := 0.0
	var started := Time.get_ticks_usec()
	const FRAMES := 40
	for frame in FRAMES:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
	var row := {
		"view": name, "quality": options.quality, "frame_ms": snappedf((Time.get_ticks_usec() - started) / 1000.0 / FRAMES, 0.01),
		"gpu_ms": snappedf(gpu / FRAMES, 0.01), "cpu_ms": snappedf(cpu / FRAMES, 0.01),
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	}
	rows.append(row)
	print("LOOK ", JSON.stringify(row))
