extends Node
## Stands the player right behind the park's signs and looks: once with the walking
## view, once with the player's own camera. Pictures only; a person has to judge them.
## Arguments after `--`: `regions=coast,harbor most=8 skip=0 night=0 photo=1 near=0`.
## `near` moves the player that many metres closer to the sign; `pick=coast:1:6,harbor:5`
## visits only those signs of a district, counted from 0.
const MainScene := preload("res://game/main.tscn")
const DistrictSites := preload("res://game/world/district_sites.gd")
const CROP := Vector2i(420, 360)

var options := {"regions": "coast", "most": "8", "skip": "0", "night": "0", "photo": "1", "near": "0", "calm": "0", "pick": ""}
var main: Node
var out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("The sign tour needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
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
	Progress.settings["reduced_motion"] = options.calm == "1"
	Progress.settings["time_phase"] = "night" if options.night == "1" else "noon"
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	main._leave_title()
	main.coach.hide()
	for region: String in options.regions.split(",", false): await _visit(region)
	print("SIGN TOUR: done; acceptance requires image inspection")
	get_tree().quit(0)


func _visit(region: String) -> void:
	var world: Node3D = main.world
	var place := world
	if DistrictSites.SITES.has(region):
		world.district_host.ensure(region)
		world.place_player(DistrictSites.SITES[region].at + DistrictSites.SITES[region].arrival)
		await _frames(30)
		place = world.region_world(region)
	var found: Array[Label3D] = []
	for label: Label3D in place.find_children("*", "Label3D", true, false):
		if _stands(label, place): found.append(label)
	print("SIGN %s has %d signs" % [region, found.size()])
	var picked: Array[Label3D] = []
	for wanted: String in options.pick.split(",", false):
		var parts := wanted.split(":")
		if parts[0] == region:
			for index in range(1, parts.size()): picked.append(found[int(parts[index])])
	found = picked if not picked.is_empty() else found.slice(int(options.skip), int(options.skip) + int(options.most))
	var walks: Array[Image] = []
	var photos: Array[Image] = []
	for label in found:
		var back := -Vector3(world.CAMERA_OFFSET.x, 0, world.CAMERA_OFFSET.z).normalized()
		var at := label.global_position
		var ground: float = world.ground_surface_y(at)
		var gap := clampf((at.y - ground - 1.1) / 0.62, 0.45, 5.0) - float(options.near)
		var spot := at + back * gap
		spot.y = world.ground_surface_y(spot) + 0.2
		world.place_player(spot)
		world.settle_avatar()
		await _frames(4)
		# The lettering is sampled a few times a second and needs a moment to fade.
		await get_tree().create_timer(0.4).timeout
		var stood: Vector3 = world.player.global_position
		print("SIGN %s %d '%s' height %.2f gap %.2f moved %.2f %s" % [region, walks.size(), label.text.replace("\n", "/"), at.y - ground, gap, Vector2(stood.x - spot.x, stood.z - spot.z).length(), label.get_path()])
		# Nobody can stand there: keep the empty cell, so sheets can be compared.
		if Vector2(stood.x - spot.x, stood.z - spot.z).length() > 1.0:
			walks.append(Image.create(CROP.x, CROP.y, false, Image.FORMAT_RGB8))
			photos.append(Image.create(360, 450, false, Image.FORMAT_RGB8))
			continue
		await RenderingServer.frame_post_draw
		var view := get_viewport().get_texture().get_image()
		view.convert(Image.FORMAT_RGB8)
		var middle: Vector2 = world.camera.unproject_position(stood + Vector3.UP) * Vector2(view.get_size()) / get_viewport().get_visible_rect().size
		walks.append(view.get_region(Rect2i(Vector2i(middle) - CROP / 2, CROP)))
		if options.photo == "1": photos.append(await _photograph())
	_sheet(walks, region + "-walk.png", CROP)
	if options.photo == "1": _sheet(photos, region + "-photo.png", Vector2i(360, 450))


## Upright lettering on something solid, low enough to hide a person.
func _stands(label: Label3D, place: Node3D) -> bool:
	if label.billboard != BaseMaterial3D.BILLBOARD_DISABLED or label.text.is_empty(): return false
	if absf(label.global_basis.z.normalized().y) > 0.5 or label.global_basis.z.normalized().z < 0.3: return false
	if place == main.world and str(label.get_path()).contains("District_"): return false
	var high: float = label.global_position.y - main.world.ground_surface_y(label.global_position)
	return high > 0.9 and high < 3.6 and label.get_aabb().size.x > 0.7


func _photograph() -> Image:
	var blank := Image.create(360, 450, false, Image.FORMAT_RGB8)
	if not main._raise_camera():
		print("SIGN no camera here")
		return blank
	var camera: Control = main.photo_park.camera
	while camera._share < 1.0: await _frames(1)
	await _frames(2)
	camera.snap()
	while camera._busy > 0.0 or camera.shots[0].image == null: await _frames(1)
	var taken: Image = camera.shots[0].image
	camera.shots.clear()
	camera.lower()
	while is_instance_valid(main.photo_park.camera): await _frames(1)
	await _frames(2)
	taken.convert(Image.FORMAT_RGB8)
	taken.resize(360, 450)
	return taken


func _sheet(pictures: Array[Image], file: String, cell: Vector2i) -> void:
	if pictures.is_empty(): return
	const ACROSS := 4
	var sheet := Image.create(cell.x * mini(ACROSS, pictures.size()), cell.y * ceili(float(pictures.size()) / ACROSS), false, Image.FORMAT_RGB8)
	for index in pictures.size(): sheet.blit_rect(pictures[index], Rect2i(Vector2i.ZERO, cell), Vector2i(index % ACROSS, index / ACROSS) * cell)
	sheet.save_png(out.path_join(file))


func _frames(number: int) -> void:
	for frame in number: await get_tree().process_frame
