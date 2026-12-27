extends Node
## Photographs the rides standing in the real park, one run of each, and the
## sticker machine that follows it. The clock is driven by hand: this is a
## picture survey, not a claim that anyone played it.
## Arguments after `--`: `rides=pier_swing,... night=1 look=gate,run,machine extra=pier
## quality=low`. `look=strip` keeps the four on-ride pictures themselves, `back=1` fills
## the seats, `still=1` is reduced motion,
## `hour=dusk` any time of day and `sky=0` the photos without their painted sky. costs.txt beside the pictures holds draws and nodes for each one.
const MainScene := preload("res://game/main.tscn")
const Catalog := preload("res://game/rides/ride_catalog.gd")
const DistrictSites := preload("res://game/world/district_sites.gd")

var options := {"rides": "", "night": "1", "look": "gate,run", "extra": "", "photos": "0", "quality": "", "walk": "", "give": "0", "booth": "", "back": "0", "still": "0", "hour": "", "sky": "1"}
var main: Node
var out := ""
var count := 0
var costs: PackedStringArray = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("The photo tour needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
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
	if not options.hour.is_empty(): Progress.settings["time_phase"] = options.hour
	Progress.settings["reduced_motion"] = options.still == "1"
	if not options.quality.is_empty(): Progress.settings["graphics_quality"] = options.quality
	for number in int(options.photos): Progress.photos["photo-welcome-filler-%d" % number] = {}
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	main._leave_title()
	main.coach.hide()
	var world: Node3D = main.world
	if options.back == "1":
		var counts := {}
		for row: Dictionary in Catalog.ROWS.values(): counts[row.zone] = range(18)
		world.ride_host.set_back(counts)
	for spot: String in options.extra.split(",", false): await _look_at_spot(spot)
	for spot: String in options.walk.split(",", false): await _hold_camera(spot)
	if not options.booth.is_empty(): await _booth(options.booth)
	var wanted: Array = Catalog.ROWS.keys() if options.rides.is_empty() else Array(options.rides.split(","))
	if options.rides == "none": wanted.clear()
	for id: String in wanted:
		world.place_player(Catalog.gate_point(id) + Vector3(0.8, 0.3, 1.2))
		world.ride_host.ensure(world.player.global_position)
		await _frames(40 if not options.look.contains("strip") else 240)
		if options.look.contains("gate"): await _shoot(id + "-gate")
		if options.look.contains("run") or options.look.contains("machine") or options.look.contains("strip"): await _ride(id)
	var sheet := FileAccess.open(out.path_join("costs.txt"), FileAccess.WRITE)
	sheet.store_string("\n".join(costs))
	sheet.close()
	print("CAPTURED: %d park pictures; acceptance requires image inspection" % count)
	get_tree().quit(0)


## Named places without a ride: the pier from the plaza, the pier head.
func _look_at_spot(spot: String) -> void:
	var places := {"plaza": Vector3(0, 0.3, 4), "pier": Vector3(16, 0.5, 34), "pier_end": Vector3(24, 0.5, 52), "beach": Vector3(8, 0.3, 28)}
	if not places.has(spot): return
	main.world.place_player(places[spot])
	main.world.ride_host.ensure(main.world.player.global_position)
	await _frames(40)
	await _shoot("spot-" + spot)


## `region:person[:turn]`: beside that resident with the player's own camera up.
func _hold_camera(spot: String) -> void:
	var world: Node3D = main.world
	var region := spot.get_slice(":", 0)
	if DistrictSites.SITES.has(region): world.place_player(DistrictSites.SITES[region].at + DistrictSites.SITES[region].arrival)
	await _frames(90)
	var place: Node3D = world.region_world(region) if region != "coast" else world
	for figure: Node3D in place.residents.figures:
		if figure.get_meta("person") == spot.get_slice(":", 1):
			world.place_player(figure.global_position + Vector3(1.1, 0.3, 0.5))
			break
	await _frames(60)
	await _shoot("near-" + spot.replace(":", "-"))
	if not main._raise_camera():
		push_error("The camera would not come up at " + spot)
		return
	var camera: Control = main.photo_park.camera
	if spot.get_slice_count(":") > 2: camera.turn = spot.get_slice(":", 2).to_float()
	print("HOLD ", spot, " turn ", camera.turn)
	while camera._share < 1.0: await _frames(2)
	camera.strike("wave")
	await _frames(4)
	var name := "hold-" + spot.replace(":", "-")
	await _shoot(name)
	camera.snap()
	await _frames(4)
	if camera.shots[0].image != null: camera.shots[0].image.save_png(out.path_join(name + "-photo.png"))
	while camera._busy > 0.0: await _frames(2)
	camera.lower()
	await _frames(10)
	await _shoot(name + "-machine")
	main.photo_park.machine.press("close")
	await _frames(20)
	await _shoot(name + "-after")
	if options.give == "1":
		var who := spot.get_slice(":", 1)
		Progress.wishes[who] = {"stage": 2, "frame": out.path_join(name + "-photo.png")}
		get_tree().call_group("wish_corners", "refresh")
		world.place_player(world.player_spot() + Vector3(1.0, 0.1, 0.6))
		await _frames(40)
		await _shoot("gift-" + spot.replace(":", "-"))


## The three extras of the sticker machine by the plaza wall, in the story of `zone`,
## then the wall with every odd guest and somebody who has something to say.
func _booth(zone: String) -> void:
	var world: Node3D = main.world
	world.place_player(world.print_wall.position + world.print_wall.booth + Vector3(-0.4, 0.2, 1.5))
	for number in range(1, 13):
		for from: String in ["welcome", "harbor", "candy"]: Progress.photos["photo-%s-game-%d" % [from, number]] = {}
	main._bring_people_back()
	await _frames(60)
	var park: Node = main.photo_park
	park.open_studio(zone)
	var machine: Control = park.machine
	machine.dice.seed = 5
	machine._focus = "story"
	await _shoot("booth-set")
	machine.press("story")
	var beats: Array = machine.story.beats
	for index in 4:
		# The second one goes wrong on purpose.
		machine.press("pose:%d" % (machine.Poses.STUDIO.find(beats[index].pose) if index != 1 else 0))
		machine._clock = 0.6
		if index < 2: await _shoot("booth-story-call%d" % index)
		machine.press("knob:go")
	await _frames(4)
	await _shoot("booth-story-strip")
	machine.press("knob:back")
	await _shoot("booth-story-pick")
	machine.press("strip")
	machine.press("tool:fill")
	await _shoot("booth-story-deco")
	machine.press("print")
	await get_tree().create_timer(2.6).timeout
	await _shoot("booth-story-done")
	machine.press("close")
	await _frames(50)
	await _shoot("booth-visitor-talks")
	for id: String in ["cat", "gull", "duck", "ghost", "fish", "robot", "octopus"]:
		park.open_studio("welcome" if id != "cat" else zone)
		machine = park.machine
		machine.press("shoot")
		machine._odd = id
		for index in 4:
			machine._pose = [2, 5, 1, 3][index]
			machine._clock = 0.6
			machine._preview()
			if index == 3 and id == "cat":
				machine._flash = 0.0
				await _shoot("booth-covered-shoot")
			machine.press("knob:go")
		await _frames(3)
		if id == "cat": await _shoot("booth-covered-pick")
		machine.press("shot3")
		if id == "cat": await _shoot("booth-covered-deco")
		machine.press("print")
		await get_tree().create_timer(1.6).timeout
		await _shoot("booth-odd-" + id)
		machine.press("close")
		await _frames(4)
	park._saying = {}
	world.place_player(world.print_wall.position + Vector3(3.1, 0.2, 2.2))
	await _frames(300)
	await _shoot("booth-wall")


func _ride(id: String) -> void:
	var world: Node3D = main.world
	var host: Node3D = world.ride_host
	host.manual = true
	if not world.board_ride(id):
		push_error("Could not board " + id)
		return
	if options.sky == "0": host._lens.get_node("PhotoSky").hide()
	var seconds: float = host.sites[id].rig.seconds
	var poses := ["cheer", "wave", "", "duck"]
	var flash := 0
	var picture := 0
	var strip: Array = host.shots
	while host.is_riding():
		var times: Array[float] = host.sites[id].rig.flashes()
		if flash < 4 and host.clock > times[flash] - 1.0:
			if not poses[flash].is_empty(): host.strike(poses[flash])
			flash += 1
			if options.look.contains("run"): await _shoot("%s-run%d" % [id, picture])
			picture += 1
		host.advance(0.1)
		# A picture needs its frame to be drawn before the next one is taken.
		await _frames(2 if host.is_riding() and host.clock < seconds - 0.2 else 4)
	await _frames(6)
	if options.look.contains("strip"):
		for number in strip.size():
			if strip[number].image != null: strip[number].image.save_png(out.path_join("%s-photo%d.png" % [id, number + 1]))
			count += 1
		main._close()
		await _frames(6)
	if not options.look.contains("machine") or not is_instance_valid(main.photo_park.machine): return
	var machine: Control = main.photo_park.machine
	await _shoot(id + "-pick")
	machine._hover = "knob:go"
	machine._push["knob:light"] = 1.0
	machine._held = "knob:light"
	machine.press("knob:light")
	await _shoot(id + "-knobs")
	machine._held = ""
	machine.press("knob:light")
	machine.press("shot2")
	await _shoot(id + "-deco0")
	machine.press("tool:fill")
	for at: Vector2 in [Vector2(150, 170), Vector2(330, 420)]:
		machine.press("stamp:%d" % int(machine._stamps[2].id))
		machine.cursor = at
		machine._put_down()
	machine.press("tool:pen")
	machine.press("ink:0")
	machine._hover = "knob:back"
	machine.work.begin_stroke(0, Vector2(90, 470))
	for step in 30: machine.work.extend_stroke(Vector2(90 + step * 10, 470 + sin(step * 0.6) * 26))
	await _shoot(id + "-deco1")
	machine._hover = ""
	machine.press("tool:border")
	await _shoot(id + "-deco2")
	machine.press("print")
	await get_tree().create_timer(2.6).timeout
	await _shoot(id + "-done")
	machine.press("close")
	await _frames(30)
	await _shoot(id + "-after")
	main.photo_park.open_studio(str(Catalog.ROWS[id].zone))
	await _frames(6)
	await _shoot(id + "-studio")
	main.photo_park.machine.press("shoot")
	await _frames(20)
	await _shoot(id + "-shoot")
	main.photo_park.machine.press("close")
	main._close()
	await _frames(6)


func _frames(number: int) -> void:
	for frame in number: await get_tree().process_frame


func _shoot(file: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(file + ".png"))
	count += 1
	costs.append("%s draws=%d nodes=%d" % [file, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), main.world.find_children("*", "", true, false).size()])
