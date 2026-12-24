extends Node
## Contact pictures of real minigame sessions (HUD, air, grade and feedback
## included). Arguments after `--`:
##   games=game-001,game-050  or  games=welcome  or  games=jobs  at=1.0,6.0  reduced=0  phase=dusk
##   twist=1  opens a welcome game at the point where its extra offer stands
##   who=harbor:2 home=1  whose strip it is, and whether they are back; endless=1  the run without an end
##   speed=3  plays that much faster
##   pad=1  names the gamepad's buttons on screen
##   end=8  jumps an arcade round to its last second at that mark, to see the closing card
## Arcade games are played by the pilot of their rule test when it has one.
## Not a claim that a person played them.
const Session = preload("res://game/minigames/session.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const SideJobs = preload("res://game/core/side_jobs.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts = preload("res://game/ui/input_prompts.gd")

var options := {"games": "welcome", "at": "3.0,9.0", "reduced": "0", "phase": "dusk", "pilot": "play", "seed": "-1", "end": "-1", "twist": "0", "who": "harbor:2", "home": "0", "endless": "0", "speed": "1", "pad": "0"}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty():
		push_error("Minigame tour needs a GPU and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	var ids: Array[String] = []
	for token: String in options.games.split(","):
		if Catalog.DATA_PATHS.has(token):
			for row: Dictionary in Catalog.definitions(token): ids.append(str(row.id))
		elif token == "jobs":
			for row in SideJobs.all(): ids.append(str(row.id))
		else:
			ids.append(token)
	var progress := get_node_or_null("/root/Progress")
	if progress != null: progress.settings["reduced_motion"] = options.reduced == "1"
	Engine.time_scale = float(options.speed)
	Prompts.pad = options.pad == "1"
	# The whole game picks its typeface while starting; a lone round has to ask.
	Paper.font()
	for id in ids: await _visit(id, out)
	print("CAPTURED: minigame tour, %d games; acceptance requires image inspection" % ids.size())
	get_tree().quit(0)


func _visit(id: String, out: String) -> void:
	var session := Session.new()
	add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session.set_time_of_day(options.phase)
	session.encounter = SideJobs.find(id)
	session.strip_person = options.who
	session.strip_home = options.home == "1"
	session.endless = options.endless == "1"
	session.start(id)
	if int(options.seed) >= 0 and session.active_driver != null and "round_seed" in session.active_driver:
		session.active_driver.round_seed = int(options.seed)
		session.reset_round()
	if options.twist == "1": _to_the_twist(session)
	var pilot: RefCounted
	var path := "res://game/tests/test_%s.gd" % session.mode
	if options.pilot != "none" and ResourceLoader.exists(path):
		var constants: Dictionary = (load(path) as Script).get_script_constant_map()
		if constants.has("Pilot"):
			pilot = constants.Pilot.new()
			if "input_sink" in pilot: pilot.input_sink = session._unhandled_input
	var marks: Array = Array(options.at.split(",")).map(func(value: String) -> float: return value.to_float())
	var spent := 0.0
	var ending: String = options.end
	while not marks.is_empty() and is_instance_valid(session):
		await get_tree().process_frame
		spent += get_process_delta_time()
		if pilot != null and session.active_driver != null and str(session.active_driver.get("stage")) == "play":
			pilot.call(options.pilot, session.active_driver)
		if float(options.end) >= 0.0 and spent >= float(options.end) and session.active_driver != null and "play_time" in session.active_driver:
			options.end = "-1"
			session.active_driver.play_time = session.active_driver.round_seconds - 1.0
		if spent < float(marks[0]) and not session.ended: continue
		var mark: float = marks.pop_front()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s-%s-%04.1f.png" % [id, options.phase, mark]))
	options.end = ending
	session.queue_free()
	await get_tree().process_frame


func _to_the_twist(session: Control) -> void:
	match session.mode:
		"balloon_delivery":
			session._launch_balloon()
			session.balloon_delivery_index = 2
			session._award_points("mailbag_2", "第二站", 150)
		"kite_rings": session.kite_model.set_boost(true)
		"fountain_timing":
			session.fountain_attempts = 2
			session.devil_progress = 2
		"crowd_traffic": session._request_crowd_lane(0)
		"ribbon_rhythm":
			for beat in 3: session.twist.awarded("ribbon", 100)
		"sign_balance": session.sign_model.stage = 4
		"shadow_alignment": session.shadow_model.round = 2
		"bubble_photo": session.bubble_model.start_bubble_charge()
		"bench_swap":
			session.bench_model.level = 2
			session.bench_model._start_level()
			session.bench_model.select_seat(0)
			session.bench_model.select_seat(1)
