extends Node
## Films the park as a player sees it, without the menus: a walk through every
## district by day and by night, or a stretch of every ride. The walker is steered
## by pressed keys and the rides by their own clock; nobody is playing.
## Arguments after `--`: `show=districts|rides spots=harbor,... rides=pier_swing,...
## phases=noon,night seconds=5.6 stills=1`. `seconds` is one stop, all phases
## together; `stills=1` photographs each district standing still instead.
## Prints FILM_CUT {"first", "last"} for the frames worth keeping: the tool
## leaves the building and the waiting out of the film.
const MainScene := preload("res://game/main.tscn")
const RideCatalog := preload("res://game/rides/ride_catalog.gd")
const RegionRoutes := preload("res://game/core/region_routes.gd")
const DistrictSites := preload("res://game/world/district_sites.gd")
const FontProfiles := preload("res://game/ui/font_profiles.gd")

const PHASE_NAMES := {"dawn": "清晨", "noon": "白天", "dusk": "傍晚", "night": "晚上"}
## One row per district, in its own x/z metres (the island's for "welcome"):
## where it is photographed, and the corners of the walk that is filmed. The
## walker runs 3.6 m a second and stops at the last corner.
const STOPS := {
	"welcome": {"still": Vector2(0, 7), "walk": [Vector2(0, 25), Vector2(0, 9), Vector2(5, 3), Vector2(4, -9)]},
	"harbor": {"still": Vector2(0, 10), "walk": [Vector2(-12, 1), Vector2(-12, 10.5), Vector2(12, 10.5)]},
	"candy": {"still": Vector2(0, 7), "walk": [Vector2(0, 15), Vector2(0, -9)]},
	"nightmarket": {"still": Vector2(0, 7), "walk": [Vector2(0, 9), Vector2(0, -12)]},
	"circus": {"still": Vector2(0, 4), "walk": [Vector2(0, 15), Vector2(0, -5)]},
	"toy": {"still": Vector2(0, 5), "walk": [Vector2(0, 14), Vector2(-1, 0), Vector2(-5, -6)]},
	"garden": {"still": Vector2(0, 7), "walk": [Vector2(0, 18), Vector2(0, 5), Vector2(8, 6), Vector2(10, -4)]},
	"hotel": {"still": Vector2(-9, -9), "walk": [Vector2(-9, -12), Vector2(-9, 1), Vector2(4, 1)]},
	"sky": {"still": Vector2(-4, -13), "walk": [Vector2(-4, -15), Vector2(-4, -12), Vector2(10, -11), Vector2(11, -3)]},
	"cinema": {"still": Vector2(2.6, -11), "walk": [Vector2(2.6, -12), Vector2(4.4, -9), Vector2(4.6, 2.6), Vector2(12, 3)]},
	"theatre": {"still": Vector2(4, 0.6), "walk": [Vector2(24, 0), Vector2(5, 0), Vector2(-10, 0)]},
}
## Frames before a picture counts: lamps, air and the lens settle, shaders compile.
const SETTLE := 16
const ARRIVED := 0.4
const STEERING := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "move_up": Vector2.UP, "move_down": Vector2.DOWN}

var options := {"show": "districts", "spots": "", "rides": "", "phases": "noon,night", "seconds": "5.6", "stills": "0"}
var main: Node
var world: Node3D
var caption: Label
var out := ""
var count := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		_fail("The park film needs a display, an isolated save and SNAPLAND_CAPTURE_DIR")
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() != 2 or not options.has(pair[0]):
			_fail("Unknown argument '%s'; the park film knows %s" % [argument, ", ".join(options.keys())])
			return
		options[pair[0]] = pair[1]
	var rides: bool = options.show == "rides"
	var known: Array = RideCatalog.ROWS.keys() if rides else STOPS.keys()
	var stops := _wanted(options.rides if rides else options.spots, known)
	var phases := _wanted(options.phases, PHASE_NAMES.keys())
	if stops.is_empty() or phases.is_empty(): return
	await _open_park(phases[0])
	for stop: String in stops:
		if rides: await _film_ride(stop, phases)
		else: await _visit(stop, phases, known.find(stop))
	main.queue_free()
	await _frames(2)
	print("CAPTURED: park film, %d stops, %d pictures; acceptance requires image inspection" % [stops.size(), count])
	get_tree().quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	get_tree().quit(1)


## The names in a comma list, or all known ones; none at all when one is unknown.
func _wanted(list: String, known: Array) -> Array:
	var names: Array = Array(list.split(",", false)) if not list.is_empty() else known
	for name: String in names:
		if name not in known:
			_fail("'%s' is not one of %s" % [name, ", ".join(known)])
			return []
	return names


func _open_park(phase: String) -> void:
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for setting: String in ["roaming_thief", "island_events", "fullscreen"]: Progress.settings[setting] = false
	Progress.settings["time_phase"] = phase
	main = MainScene.instantiate()
	add_child(main)
	await _frames(4)
	main._leave_title()
	main.coach.hide()
	main.ui.hide()
	world = main.world
	world.set_sticker_count(DistrictSites.regions().size() * 18)
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	caption = Label.new()
	caption.position = Vector2(28, 660)
	caption.add_theme_font_override("font", FontProfiles.role_font("display"))
	caption.add_theme_font_size_override("font_size", 30)
	caption.add_theme_color_override("font_outline_color", Color("#15191c"))
	caption.add_theme_constant_override("outline_size", 10)
	layer.add_child(caption)


# --- Districts ------------------------------------------------------------------

func _visit(region: String, phases: Array, number: int) -> void:
	var stills: bool = options.stills == "1"
	var origin := DistrictSites.origin(region) if DistrictSites.has(region) else Vector3.ZERO
	var path: Array = [STOPS[region].still] if stills else STOPS[region].walk
	var corners: Array = path.map(func(at: Vector2) -> Vector3: return origin + Vector3(at.x, 0.3, at.y))
	if DistrictSites.has(region) and world.district_host.ensure(region) == null:
		_fail("%s could not be built" % region)
		return
	var start: Vector3 = corners.pop_front()
	world.place_player(start)
	world.ride_host.ensure(start)
	world.settle_avatar()
	world.district_host.track(start, 1.0)
	for turn in phases.size():
		await _set_phase(phases[turn], RegionRoutes.title(region))
		if stills:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%02d-%s-%d-%s.png" % [number, region, turn, phases[turn]]))
			count += 1
			continue
		var first := Engine.get_process_frames()
		var walked := 0.0
		for frame in _frames_per_phase(phases):
			var from: Vector3 = world.player.global_position
			if corners.size() > 1 and _flat(from, corners[0]) < 1.0: corners.pop_front()
			_steer(corners[0])
			await get_tree().process_frame
			walked += _flat(from, world.player.global_position)
		_cut(first)
		_steer(world.player.global_position)
		print("WALK %s %s %.1f m" % [region, phases[turn], walked])


static func _flat(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x, from.z).distance_to(Vector2(to.x, to.z))


## Hold the keys that lead to `goal`; none once there.
func _steer(goal: Vector3) -> void:
	var here: Vector3 = world.player.global_position
	var heading := Vector2(goal.x - here.x, goal.z - here.z).normalized() if _flat(here, goal) > ARRIVED else Vector2.ZERO
	for action: String in STEERING:
		var strength := heading.dot(STEERING[action])
		if strength > 0.05: Input.action_press(action, strength)
		else: Input.action_release(action)


# --- Rides ----------------------------------------------------------------------

func _film_ride(id: String, phases: Array) -> void:
	var host: Node3D = world.ride_host
	world.place_player(RideCatalog.gate_point(id) + Vector3(0, 0.3, 0.4))
	host.ensure(world.player.global_position)
	# Mended and fully lit, the way a player leaves it.
	var whole := {}
	for ride: String in RideCatalog.ROWS: whole[ride] = true
	host.set_whole(whole)
	host.manual = true
	await _frames(4)
	if not world.board_ride(id):
		_fail("Could not board " + id)
		return
	host.hud.hide()
	var rig: Node3D = host.sites[id].rig
	var times: Array[float] = rig.flashes()
	# Two seconds before the second picture: every ride is at full swing there.
	host._next = 1
	host.clock = maxf(times[1] - 2.0, 0.0)
	host.advance(0.0)
	for turn in phases.size():
		await _set_phase(phases[turn], str(RideCatalog.ROWS[id].name))
		for step in 60: host.frame_rider()
		var first := Engine.get_process_frames()
		for frame in _frames_per_phase(phases):
			host.strike("cheer")
			host.advance(get_process_delta_time())
			await get_tree().process_frame
		_cut(first)
	host.end_ride()
	await _frames(2)


# --- Pieces ---------------------------------------------------------------------

func _set_phase(phase: String, place: String) -> void:
	caption.text = "%s  %s" % [place, PHASE_NAMES[phase]]
	Progress.settings["time_phase"] = phase
	world.set_time_of_day(phase)
	await _frames(SETTLE)


func _frames_per_phase(phases: Array) -> int:
	return maxi(1, roundi(float(options.seconds) / phases.size() / get_process_delta_time()))


func _cut(first: int) -> void:
	print("FILM_CUT ", JSON.stringify({"first": first, "last": Engine.get_process_frames() - 1}))


func _frames(number: int) -> void:
	for frame in number: await get_tree().process_frame
