extends Node
## Walks every zone and photographs what the player sees there, with a list of the
## things in each picture: what they are, how tall, where. Arguments after `--`:
## `zones=harbor,candy spots=6 night=0 at=x:z;x:z`. A picture survey, not a playtest.
const MainScene := preload("res://game/main.tscn")
const DistrictSites := preload("res://game/world/district_sites.gd")

var options := {"zones": "welcome", "spots": "6", "night": "0", "at": "", "wait": "50", "touch": "0"}
var main: Node
var out := ""


func _ready() -> void: _run.call_deferred()


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("The prop survey needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for setting: String in ["roaming_thief", "island_events", "fullscreen"]: Progress.settings[setting] = false
	Progress.settings["time_phase"] = "night" if options.night == "1" else "noon"
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	main._leave_title()
	main.coach.hide()
	main.hud.hide()
	for zone: String in options.zones.split(",", false):
		if DistrictSites.SITES.has(zone): main.world.district_host.ensure(zone)
		await _frames(30)
		var spots := _spots(zone)
		for number in spots.size():
			main.world.place_player(spots[number])
			# The district wakes at once instead of within the next moments.
			main.world.district_host.track(spots[number], 1.0)
			await _frames(int(options.wait))
			main.hud.hide()
			if options.touch == "1": await _brush(spots[number])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s-%d%s.png" % [zone, number + 1, "n" if options.night == "1" else ""]))
			_list("%s-%d" % [zone, number + 1])
	print("CAPTURED: prop survey; acceptance requires image inspection")
	get_tree().quit(0)


## Everything within a few steps answers at once, as if somebody had just run past it.
func _brush(at: Vector3) -> void:
	var touch: Node3D = main.world.prop_touch
	for cell: Vector2i in touch._cells:
		for spot: Object in touch._cells[cell]:
			var side := Vector2(at.x - spot.at.x, at.z - spot.at.z)
			if side.length() < 7.0: touch._answer(spot, side)
	await _frames(16)


## Places to stand, as far from each other as the zone allows.
func _spots(zone: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	if not options.at.is_empty():
		for pair: String in options.at.split(";", false):
			var numbers := pair.split(":")
			found.append(_ground(Vector3(float(numbers[0]), 0, float(numbers[1]))))
		return found
	var claim := Rect2(-34, -44, 68, 100)
	var middle := Vector3.ZERO
	var start := Vector3(0, 0, 4)
	if DistrictSites.SITES.has(zone):
		claim = DistrictSites.SITES[zone].claim
		middle = DistrictSites.SITES[zone].at
		start = middle + DistrictSites.SITES[zone].arrival
	var open: Array[Vector3] = []
	var x := claim.position.x
	while x < claim.end.x:
		var z := claim.position.y
		while z < claim.end.y:
			var spot := middle + Vector3(x, 0, z)
			if main.world.is_walkable(spot): open.append(spot)
			z += 1.5
		x += 1.5
	found.append(_ground(start))
	while found.size() < int(options.spots) and not open.is_empty():
		var best := open[0]
		var far := -1.0
		for spot in open:
			var near := INF
			for taken in found: near = minf(near, Vector2(taken.x - spot.x, taken.z - spot.z).length())
			if near > far:
				far = near
				best = spot
		found.append(_ground(best))
	return found


func _ground(spot: Vector3) -> Vector3:
	return Vector3(spot.x, main.world.ground_surface_y(spot) + 0.05, spot.z)


## Every picture and body in view: screen place, height over the ground, size, source.
func _list(shot: String) -> void:
	var camera := get_viewport().get_camera_3d()
	var rows: PackedStringArray = []
	for node in main.world.find_children("*", "GeometryInstance3D", true, false):
		var body := node as GeometryInstance3D
		if not body.is_visible_in_tree() or body is GPUParticles3D or body is CPUParticles3D or body is Label3D: continue
		var box := body.get_aabb()
		var size := box.size * body.global_basis.get_scale()
		if maxf(size.x, maxf(size.y, size.z)) < 0.35: continue
		var at := body.global_transform * box.get_center()
		if camera.is_position_behind(at): continue
		var place := camera.unproject_position(at)
		if not Rect2(0, 0, 1280, 720).has_point(place): continue
		rows.append("%s\t%d,%d\t%s\t%.1fx%.1fx%.1f\t%.1f\t%.1f,%.1f\t%s\t%s\t%.1f" % [shot, place.x, place.y, body.get_class().left(6), size.x, size.y, size.z, at.y - size.y * 0.5 - main.world.ground_surface_y(at), at.x, at.z, _look(body), str(main.world.get_path_to(body)), _answer(at)])
	var sheet := FileAccess.open(out.path_join(shot + ".tsv"), FileAccess.WRITE)
	sheet.store_string("\n".join(rows))
	sheet.close()


## How far the nearest thing that answers a touch stands from here.
func _answer(at: Vector3) -> float:
	var near := INF
	var touch: Node3D = main.world.prop_touch
	for cell: Vector2i in touch._cells:
		for spot: Object in touch._cells[cell]: near = minf(near, Vector2(spot.at.x - at.x, spot.at.z - at.z).length())
	return near


func _look(body: GeometryInstance3D) -> String:
	if body is Sprite3D: return "sprite " + _name(body.texture)
	var material: Material = body.material_override
	if material == null and body is MeshInstance3D and body.mesh != null and body.mesh.get_surface_count() > 0: material = body.get_active_material(0)
	if material is ShaderMaterial: return "shader " + (material.shader.resource_path.get_file() if material.shader != null else "?")
	if material is BaseMaterial3D: return ("texture " + _name(material.albedo_texture)) if material.albedo_texture != null else "colour " + material.albedo_color.to_html(false)
	return "?"


func _name(texture: Texture2D) -> String:
	if texture == null: return "none"
	if texture is AtlasTexture: return _name(texture.atlas) + "@" + str(texture.region)
	return texture.resource_path.get_file() if not texture.resource_path.is_empty() else "made"


func _frames(count: int) -> void:
	for number in count: await get_tree().process_frame
