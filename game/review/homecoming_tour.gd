extends Node
## Photographs the people the stickers brought back, in the real park.
## Arguments after `--`: `people=180 spots=plaza,harbor,candy night=0 wait=240
## look=stroll,talk,photo,album,gain rides=coaster,wheel quality=low`. `look=seats` also
## cuts out who sits in a ride at ten moments of a run, three of them posing. counts.txt holds how many were out
## and what a frame cost with and without them. A picture survey, not a playtest.
const MainScene := preload("res://game/main.tscn")
const Rides := preload("res://game/rides/ride_catalog.gd")
const DistrictSites := preload("res://game/world/district_sites.gd")
const PLACES := {"plaza": Vector3(0, 0.3, 4), "avenue": Vector3(0.4, 0.3, -30), "pier": Vector3(16, 0.5, 34), "pier_end": Vector3(24, 0.5, 52), "west": Vector3(-22, 0.3, 2)}

var options := {"people": "180", "spots": "plaza", "night": "0", "wait": "240", "look": "stroll", "rides": "", "quality": ""}
var main: Node
var out := ""
var rows: PackedStringArray = []


func _ready() -> void:
	_run.call_deferred()


## `many` ordinary stickers, dealt round the zones, or a whole zone at a time for "zone:18".
static func stickers(many: int) -> Array[String]:
	var kinds := []
	for number in range(1, 13): kinds.append("game-%d" % number)
	for number in range(1, 4): kinds.append("explore-%d" % number)
	kinds.append_array(["story-1", "quest-1", "quest-2"])
	var found: Array[String] = []
	for kind: String in kinds:
		for zone: String in Progress.ZONES:
			if found.size() < many: found.append("photo-%s-%s" % [zone, kind])
	return found


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("The homecoming tour needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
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
	if not options.quality.is_empty(): Progress.settings["graphics_quality"] = options.quality
	for id in stickers(int(options.people)): Progress.photos[id] = {}
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	preload("res://game/ui/title_clock.gd").pretend = 21.0 if options.night == "1" else 12.0
	main._leave_title()
	main.coach.hide()
	print("STICKERS %d, back %d" % [Progress.normal_count(), main.world.homecomers.total()])
	for spot: String in options.spots.split(",", false): await _visit(spot)
	for ride: String in options.rides.split(",", false): await _ride(ride)
	if options.look.contains("album"): await _album()
	if options.look.contains("gain"): await _gain()
	var sheet := FileAccess.open(out.path_join("counts.txt"), FileAccess.WRITE)
	sheet.store_string("\n".join(rows))
	sheet.close()
	print("CAPTURED: homecoming tour; acceptance requires image inspection")
	print("\n".join(rows))
	get_tree().quit(0)


func _visit(spot: String) -> void:
	var world: Node3D = main.world
	var at: Vector3 = PLACES.get(spot, Vector3.INF)
	if DistrictSites.SITES.has(spot):
		world.district_host.ensure(spot)
		at = DistrictSites.SITES[spot].at + DistrictSites.SITES[spot].arrival
	world.place_player(at)
	await _frames(int(options.wait))
	var people: Node3D = world.homecomers
	var seen: int = people.figures.filter(func(figure: Node3D) -> bool: return people._in_view(figure.position)).size()
	rows.append("%s: out %d of %d wanted, %d in view, frame %.2f ms with, %.2f ms without" % [spot, people.figures.size(), people.wanted(), seen, await _cost(true), await _cost(false)])
	if options.look.contains("stroll"): await _shoot(spot)
	if people.figures.is_empty(): return
	if options.look.contains("talk"):
		var who: Node3D = people.figures.reduce(func(best: Node3D, one: Node3D) -> Node3D: return one if one.position.distance_to(world.player.position) < best.position.distance_to(world.player.position) else best)
		who.told = false
		world.place_player(who.position + Vector3(1.2, 0.1, 0.4))
		await _frames(30)
		await _shoot(spot + "-talk")
	if options.look.contains("photo"):
		if not main._raise_camera():
			push_error("The camera would not come up at " + spot)
			return
		var camera: Control = main.photo_park.camera
		await _frames(150)
		camera.strike("cheer")
		await _frames(8)
		await _shoot(spot + "-hold")
		camera.snap()
		await _frames(4)
		if camera.shots[0].image != null: camera.shots[0].image.save_png(out.path_join(spot + "-photo.png"))
		rows.append("%s photo: %s" % [spot, str(camera.shots[0].who)])
		while camera._busy > 0.0: await _frames(2)
		camera.lower()
		await _frames(10)
		main.photo_park.machine.press("close")
		await _frames(20)


## The machine from its gate, then the pictures its own camera takes.
func _ride(id: String) -> void:
	var host: Node3D = main.world.ride_host
	if DistrictSites.SITES.has(str(Rides.ROWS[id].zone)): main.world.district_host.ensure(str(Rides.ROWS[id].zone))
	if not host.sites.has(id): host._raise(id)
	main.world.place_player(Rides.gate_point(id) + Vector3(0, 0.1, 0.6))
	await _frames(40)
	var site: Node3D = host.sites[id]
	site.clock = site.rig.seconds * 0.45
	await _frames(20)
	await _shoot("ride-" + id)
	rows.append("%s: %d of %d seats taken" % [id, site.riders.size(), site.rig.seats.size()])
	if not host.start_ride(id):
		push_error("Could not board " + id)
		return
	host.manual = true
	var close: bool = options.look.contains("seats")
	var sheet := Image.create(420 * 5, 420 * 2, false, Image.FORMAT_RGB8)
	var cut := 0
	while host.is_riding() and host.clock < site.rig.seconds - 0.2 and (close or host.shots.size() < 4):
		var next: float = site.rig.flashes()[host.shots.size()] - host.clock if host.shots.size() < 4 else INF
		if close and next < 1.0: host.strike(["cheer", "wave", "camera", ""][host.shots.size()])
		host.advance(0.05)
		await get_tree().process_frame
		if not close or cut > 9 or host.clock < site.rig.seconds * (cut + 0.5) / 10.0: continue
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		var middle: Vector2 = main.world.camera.unproject_position(site.rig.seats[0].global_position + Vector3(0, 0.6, 0))
		var part := Rect2i(Vector2i(middle) - Vector2i(210, 210), Vector2i(420, 420)).intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
		sheet.blit_rect(picture, part, Vector2i(cut % 5, cut / 5) * 420)
		cut += 1
	if close: sheet.save_jpg(out.path_join("seats-%s.jpg" % id), 0.9)
	for number in host.shots.size():
		if host.shots[number].image != null: host.shots[number].image.save_png(out.path_join("ride-%s-%d.png" % [id, number + 1]))
	host.end_ride()
	host.manual = false
	await _frames(20)


func _cost(shown: bool) -> float:
	main.world.homecomers.visible = shown
	main.world.homecomers.set_process(shown)
	await _frames(8)
	var began := Time.get_ticks_usec()
	for number in 40: await get_tree().process_frame
	main.world.homecomers.visible = true
	main.world.homecomers.set_process(true)
	return (Time.get_ticks_usec() - began) / 40000.0


func _album() -> void:
	main._show_album()
	await _frames(20)
	var book: Control = main.overlay.find_child("AlbumCategoryTabs", true, false).get_parent()
	book._set_category("back")
	await _frames(20)
	await _shoot("album")
	main._close()
	await _frames(20)


func _gain() -> void:
	main.hud.hide()
	Progress.photos["photo-sky-quest-2"] = {}
	main._refresh()
	main._hud_seen = {"normal": Progress.normal_count() - 1, "devil": 0, "coins": 0}
	main.hud.show()
	main._announce_gains()
	await _frames(70)
	await _shoot("gain")


func _shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))


func _frames(count: int) -> void:
	for number in count: await get_tree().process_frame
