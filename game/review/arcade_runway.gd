extends "res://game/review/ending_check.gd"
## A reproducible moving comparison. Keep the same outfit, seed and inputs
## through the real presentation. Stream JPEG frames to a private directory.
const Shows = preload("res://game/core/rift_catalog.gd")
const Visitor = preload("res://game/minigames/arcade/arcade_guest.gd")
const Session = preload("res://game/minigames/session.gd")
const Pilot = preload("res://game/tests/arcade_controls.gd")
const MODES := "star_net,shuttle_updraft,lantern_sneak,bee_herd,quiet_steps,page_corridor,rope_bridge,dew_bridge,ghost_window"
const EARLY := {"hat_catching":"game-005", "tide_sandbar":"game-014", "scent_trail":"game-041"}
const FRAMES := 120
const DT := 1.0 / 30.0
var film: FileAccess
var total := 0


func _ready() -> void:
	if not prepare() or not native: return
	get_window().size = Vector2i(896, 504)
	Progress.settings.reduced_motion = OS.get_environment("SNAPLAND_RUN_STILL") == "1"
	Progress.appearance.merge({"skin":"deep", "species":"elf", "hair":"bob", "hair_color":"silver"}, true)
	if OS.get_environment("SNAPLAND_RUN_LIGHT") == "1":
		Progress.appearance.merge({"skin":"warm", "species":"human", "hair":"short", "hair_color":"ink"}, true)
		Progress.equipped.outfit = "outfit-gold"
		Progress.equipped.hat = "hat-none"
	var modes := OS.get_environment("SNAPLAND_RUN_MODES")
	film = FileAccess.open(target.path_join("stride.mjpeg"), FileAccess.WRITE)
	if film == null:
		push_error("Cannot open the private reel")
		get_tree().quit(2)
		return
	var session := Session.new()
	session.avatar_source = Visitor.Renderer.new()
	add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if modes.is_empty(): modes = MODES
	for mode in modes.split(",", false): await _runway(session, mode)
	film.close()
	session.free()
	await _settle()
	for message in errors: push_error(message)
	if errors.is_empty(): print("PASS: native character travel ", total, " frames")
	get_tree().quit(int(not errors.is_empty()))


func _runway(session: Node, mode: String) -> void:
	if EARLY.has(mode):
		await _pier(session,mode)
		return
	var row := Catalog.find(mode)
	session.encounter = {}
	for show: Dictionary in Shows.SHOWS.values():
		if show.mode == mode:
			session.encounter = show
			row = show
			break
	if row.is_empty():
		_check(false, "unknown stage " + mode)
		return
	session.start(row.id)
	session.set_paused(false)
	session.set_process(false)
	var game = session.active_driver
	if game == null or session.presentation == null:
		_check(false, "absent driver or stage " + mode)
		return
	var pilot := Pilot.new()
	pilot.pad = total / FRAMES % 2 == 1
	game.round_seed = 271
	game.reset(false, "noon")
	for tick in 85:
		if game.stage == "play": break
		session._process(DT)
	for frame in FRAMES:
		_drive(game, pilot, mode, frame)
		session._process(DT)
		await _record(mode)
	game.clear_input()
	_check(game.touched, "sent control input " + mode)
	print("Review ", mode, " reached ", total, " frames")


func _record(mode: String) -> void:
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	if not film.store_buffer(picture.save_jpg_to_buffer(0.94)):
		_check(false, "record " + mode)
		return
	total += 1


func _pier(session: Node, mode: String) -> void:
	session.encounter = {}
	session.start(EARLY[mode])
	session.set_paused(false)
	session.set_process(false)
	session._process(DT)
	if session.presentation == null:
		_check(false, "missing presentation " + mode)
		return
	var model: RefCounted = session.hat_model if mode == "hat_catching" else session.active_driver._model
	if mode == "hat_catching": model.reset(false, "noon", 0.0)
	var held_pose := false
	var steps := {}
	var still := bool(Progress.settings.reduced_motion)
	var hold := OS.get_environment("SNAPLAND_RUN_LIGHT") == "1"
	await RenderingServer.frame_post_draw
	for frame in 150:
		match mode:
			"hat_catching":
				if frame == 6: model.set_axis(-1.0)
				if frame == 25: model.set_target_x(550.0)
				if hold and frame == 28: model.set_axis(0)
				if frame == (63 if hold else 55): model.set_catch(true)
				if frame == (72 if hold else 64): model.set_catch(false)
				if frame == 84: model.set_axis(1.0)
				if frame == 112: model.set_axis(-1.0)
				if frame == 144: model.set_axis(0.0)
			"tide_sandbar":
				if frame == 5: model.set_move(Vector2.RIGHT)
				if frame == 35: model.set_running(true)
				if frame == 84: model.set_move(Vector2.ZERO)
				if frame == 95: model.set_move(Vector2.LEFT)
				if frame == 127: model.set_running(false)
			"scent_trail":
				if frame == 6: model.set_walk_axis(Vector2.UP)
				if frame == 38: model.set_walk_axis(Vector2.LEFT)
				if frame == 60: model.set_walk_axis(Vector2(-1,-1))
				if frame == 76: model.set_walk_axis(Vector2.ZERO)
				if frame in [13, 27, 48, 68, 80, 85, 90, 95]: model.turn_sampler(1)
				if frame == 97: model.set_walk_axis(Vector2(1,1))
				if frame == 113: model.set_walk_axis(Vector2.RIGHT)
				if frame == 136: model.set_walk_axis(Vector2.DOWN)
		session._process(DT)
		var gait: Visitor.Stride = session.presentation._stride
		if gait.active: steps[gait.exposure()] = true
		if mode == "hat_catching" and session.presentation.visible_catch_frame_index() >= 0:
			held_pose = true
		await _record(mode)
	_check(steps.is_empty() if still else steps.size() >= 11, "measured travel " + mode + " " + str(steps.size()))
	if hold and mode == "hat_catching": _check(held_pose, "stationary catch after a walk")
	print("Review ",mode," reached ",total," frames")


func _drive(game, pilot: Pilot, mode: String, frame: int) -> void:
	var tick := frame % 60
	match mode:
		"lantern_sneak", "bee_herd":
			pilot.button(game, &"right", frame > 3 and frame < 53)
			pilot.button(game, &"up", frame >= 29 and frame < 78)
			pilot.button(game, &"left", frame >= 78 and frame < 108)
		"quiet_steps":
			pilot.button(game, &"right", tick > 4 and tick < 46)
		"page_corridor":
			if frame == 36 or frame == 92: pilot.tap(game)
		"rope_bridge":
			var beat: int = game.next_beat()
			if absf(game.beat_offset(beat)) < DT / 2: pilot.tap(game, game.wanted_button(beat))
		_:
			pilot.button(game, &"right", tick > 3 and tick <= 14 or tick >= 42 and tick < 53)
			pilot.button(game, &"left", tick >= 17 and tick < 39)
