extends "res://game/review/ending_check.gd"
## A real approach, correct inputs, curtain photo and retried timeout. Select
## a district with SNAPLAND_SHOW. The optional reel writes one MJPEG stream.
const Shows = preload("res://game/core/rift_catalog.gd")
var zone := ""
var seen := {}
var reel: FileAccess
var written := 0
var recording := false


func _ready() -> void:
	if not prepare(): return
	zone = OS.get_environment("SNAPLAND_SHOW")
	if not native or target.is_empty() or not Shows.SHOWS.has(zone):
		push_error("Use run_native_capture.py with SNAPLAND_SHOW and a capture directory")
		get_tree().quit(2)
		return
	for id in range(1, 121):
		Progress.photos[Catalog.identity("game-%03d" % id).photo_id] = {}
	for index in range(1, 13): Progress.photos["photo-%s-devil-%d" % [zone, index]] = {}
	Progress.visited[zone] = true
	recording = OS.get_environment("SNAPLAND_REEL") == "1"
	await launch()
	await visit()
	Engine.time_scale = 1.0
	if reel != null: reel.close()
	print("Review backstage ", zone, " frames ", written, " cues ", seen.keys())
	await finish("PASS: approach, curtain call, rewards, retry and stage exit " + zone)


func visit() -> void:
	main.world.district_host.ensure(zone)
	var id := Shows.point_id(zone)
	if not await approach(id): return
	for i in 45: await get_tree().process_frame
	await _snap("gate")
	_key(KEY_E)
	await _settle()
	var start := main.overlay.find_child("RiftEnter", true, false) as Button
	if start == null:
		_check(false, "no entry from " + id + " modal " + main.modal_kind)
		return
	for i in 22: await get_tree().process_frame
	await _snap("door")
	var coins := int(Progress.coins)
	var normal := int(Progress.normal_count())
	start.pressed.emit()
	if recording: reel = FileAccess.open(target.path_join("stride.mjpeg"), FileAccess.WRITE)
	if not await perform(true): return
	if reel != null:
		reel.close()
		reel = null
	await _snap("result")
	_check(Progress.coins == coins + 80, "first completion pays 80")
	var again := main.overlay.find_child("RiftAgain", true, false) as Button
	if again == null:
		_check(false, "retry missing")
		return
	again.pressed.emit()
	if not await perform(false): return
	main._close()
	_check(Progress.coins == coins + 80 and Progress.normal_count() == normal and Progress.devil_count(zone) == 12, "timeout changes no currency or cards")
	for lost in [false, true]:
		var record: Dictionary = Progress.photos.get(Shows.photo_id(zone, lost), {})
		_check(record.get("frames", []).size() == 1 and record.get("original_frames", []).size() == 1, "original plus thumb " + str(lost))
		for path in record.get("original_frames", []): _check(FileAccess.file_exists(path), "original file " + str(path))
	_check(main.world.visible and not main.world.blocked, "stage returns to the park")


func perform(win: bool) -> bool:
	if main.session == null:
		_check(false, "missing session")
		return false
	var game = main.session.active_driver
	var reader = load("res://game/tests/%s_player.gd" % main.session.mode).new()
	reader.input_sink = func(event: InputEvent): get_viewport().push_input(event)
	reader.pad = small
	var tag := "bow" if win else "gag"
	var elapsed := 0
	var fumbled := not win
	while main.session != null and elapsed < 6000:
		if main.session.paused: main.session.set_paused(false)
		Engine.time_scale = 1.0 if recording and win else (3.0 if win else 15.0)
		if game.stage == "play" and game.ending.is_empty() and win:
			if not fumbled:
				reader.miss(game)
				fumbled = game.mistakes > 0 or game.play_time > 5.0
			else: reader.play(game)
		if game.stage == "play" and game.round_seconds - game.play_time <= 4.0: Engine.time_scale = 1.0
		if not game.ending.is_empty(): Engine.time_scale = 1.0
		await RenderingServer.frame_post_draw
		elapsed += 1
		var state: Dictionary = game.snapshot()
		var key := ""
		if state.photo_ready:
			key = str(game.ending)
			_check(not main.session.minigame_hud.visible, "clear frame for the album")
		elif win and game.stage == "play": key = reader.frame(game)
		var take := not key.is_empty() and not seen.has(key)
		if reel != null or take:
			var image := get_viewport().get_texture().get_image()
			if reel != null:
				_check(reel.store_buffer(image.save_jpg_to_buffer(0.91)), "write review frame")
				written += 1
			if take:
				seen[key] = written
				_check(image.save_png(target.path_join(key + ".png")) == OK, "write " + key)
	Engine.time_scale = 1.0
	print("Review stage ", tag, " ", game.ending, " ", game.score, " in ", elapsed, " frames")
	await _settle()
	_check(main.session == null and main.modal_kind == "result" and seen.has(tag), "expected result and original " + tag)
	return seen.has(tag)
