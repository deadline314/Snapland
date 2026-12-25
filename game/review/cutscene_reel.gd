extends Node
## Shows the park's films (game/data/cutscenes.json) for a person to look at:
## photographs of chosen moments, or the moving film. Nobody is playing.
## Arguments after `--`:
##   film=opening | arrival:harbor   book=<path to a draft JSON with the same shape>
##   shots=0,2,3   only these; a film cut in parts plays each part from its own shot
##   moments=0.1,0.5,0.95   photograph these shares of every shot; leave out to film
##   phase=noon   the player's own hour   reduced=1   plain=1 (no bars, no words)
##   ask=1   the first moment after the film asks for the shutter shows it waiting
## Prints FILM_CUT {"first", "last"} for the frames worth keeping.
const MainScene := preload("res://game/main.tscn")
const Player := preload("res://game/story/cutscene_player.gd")
const Book := preload("res://game/story/cutscene_book.gd")
const DistrictSites := preload("res://game/world/district_sites.gd")
const SETTLE := 14
const STEP := 0.05
## Seconds left of the wait when the reel presses the shutter.
const PRESS_AT := 3.6

var options := {"film": "opening", "book": "", "shots": "", "moments": "", "phase": "noon", "reduced": "0", "plain": "0", "ask": "0"}
var main: Node
var world: Node3D
var player: Player
var out := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		_fail("The reel needs a display, an isolated save and SNAPLAND_CAPTURE_DIR")
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() != 2 or not options.has(pair[0]):
			_fail("Unknown argument '%s'; the reel knows %s" % [argument, ", ".join(options.keys())])
			return
		options[pair[0]] = pair[1]
	var film := _film()
	if film.is_empty(): return
	await _open_park(str(film.get("region", "welcome")))
	player = Player.new()
	player.manual = true
	world.add_child(player)
	world.blocked = true
	if not player.play(world, main.ui, film, {"appearance": Progress.appearance, "equipped": Progress.equipped, "reduced": options.reduced == "1", "audio": main.audio}):
		_fail("The film did not start")
		return
	if options.plain == "1": player.view.hide()
	while world.ride_host.raise_one(Book.rides(film)): pass
	var shots: Array = range(film.shots.size()) if options.shots.is_empty() else Array(options.shots.split_floats(",")).map(func(number: float) -> int: return int(number))
	if shots.is_empty() or shots.any(func(shot: int) -> bool: return shot < 0 or shot >= film.shots.size()):
		_fail("%s has shots 0 to %d" % [options.film, film.shots.size() - 1])
		return
	if options.moments.is_empty(): await _roll(film, shots)
	else: await _photograph(film, shots, options.moments.split_floats(","))
	player.finish(true)
	main.queue_free()
	for frame in 2: await get_tree().process_frame
	print("CAPTURED: %s, %.1f s of film; acceptance requires image inspection" % [options.film, Book.seconds(film)])
	get_tree().quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	get_tree().quit(1)


func _film() -> Dictionary:
	var films: Dictionary = Book.films()
	if not options.book.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(options.book))
		films = read.films if read is Dictionary and read.get("films") is Dictionary else {}
	var row: Dictionary = films.get(options.film, {})
	var faults := Book.check(row) if not row.is_empty() else PackedStringArray(["there is no such film"])
	if faults.is_empty(): return row
	_fail("%s: %s" % [options.film, "; ".join(faults)])
	return {}


func _open_park(region: String) -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for setting: String in ["roaming_thief", "island_events", "fullscreen"]: Progress.settings[setting] = false
	Progress.settings["time_phase"] = options.phase
	# Or the game would show its own first look at the district on top of this one.
	for known: String in DistrictSites.regions(): Progress.arrival_stamps[known] = true
	main = MainScene.instantiate()
	add_child(main)
	for frame in 4: await get_tree().process_frame
	preload("res://game/ui/title_clock.gd").pretend = {"dawn": 5.0, "dusk": 18.0, "night": 21.0}.get(options.phase, 12.0)
	main._leave_title()
	main.hud.hide()
	main.coach.hide()
	main.hint_line.hide()
	world = main.world
	if not DistrictSites.has(region): return
	world.set_sticker_count(DistrictSites.regions().size() * 18)
	world.district_host.ensure(region)
	world.place_player(world.arrival_point(region))
	world.settle_avatar()
	world.district_host.track(world.player.global_position, 1.0)
	for frame in 4: await get_tree().process_frame


## To the start of a shot, with everything that happened before it.
func _jump(film: Dictionary, shot: int) -> void:
	while player.index < shot: _pass(maxf(0.001, float(film.shots[player.index].seconds) - player._clock))


func _pass(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		var step := minf(left, STEP)
		left -= step
		if player.view.aiming: _press()
		player.advance(step)
		if player.view.aiming and options.ask == "1":
			for wait in 12: player.advance(STEP)
			return
		for id: String in world.ride_host.sites: world.ride_host.sites[id]._process(step)


## Where a film waits for the player's shutter, the reel presses it a moment later.
func _press() -> void:
	while player.running() and player.view.aiming:
		player.advance(STEP)
		if player.view.aiming and player._ask < PRESS_AT: player.view.lower()


func _photograph(film: Dictionary, shots: Array, moments: PackedFloat64Array) -> void:
	for shot: int in shots:
		_jump(film, shot)
		for moment in moments:
			var at := float(film.shots[shot].seconds) * clampf(moment, 0.0, 0.99)
			if at > player._clock: _pass(at - player._clock)
			for frame in SETTLE: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s-%02d-%03d.png" % [options.film.replace(":", "_"), shot, roundi(moment * 100.0)]))


func _roll(film: Dictionary, shots: Array) -> void:
	_jump(film, shots[0])
	for frame in SETTLE: await get_tree().process_frame
	player.manual = false
	var first := Engine.get_process_frames()
	while player.running() and player.index <= int(shots[-1]):
		if player.view.aiming and player._ask < PRESS_AT: player.view.lower()
		await get_tree().process_frame
	print("FILM_CUT ", JSON.stringify({"first": first, "last": Engine.get_process_frames() - 2}))
