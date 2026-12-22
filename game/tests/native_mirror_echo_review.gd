extends "res://game/tests/native_review.gd"
## Native review of 鏡背舞台 (MAIN-78) through the real main scene: the gate in
## the circus, the door with eleven devil stickers then twelve, a duel played by
## an echoing bot (stills of a call, the silhouette beat, the answer row, a duo
## flash, the mirror act; a 12-frame strip of 雙雙 striking a pose), a wrong
## answer with 雙雙 snickering, the shattered-mirror finale, the result, then an
## untouched duel ending with the traveller shut in the mirror.
## python tools/run_native_capture.py res://game/tests/native_mirror_echo_review.tscn --out <dir> --timeout 1500

const Game = preload("res://game/minigames/arcade/mirror_echo_driver.gd")
const ProgressScript = preload("res://game/core/progress.gd")
const KEYS := {&"left": KEY_LEFT, &"right": KEY_RIGHT, &"up": KEY_UP, &"down": KEY_DOWN}

var out := ""
var shots := {}
var strip: Array[Image] = []
var _fumbled := false


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if out.is_empty() or DisplayServer.get_name() == "headless" or OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Native echo review needs a GPU window, SNAPLAND_CAPTURE_DIR and an isolated save")
		get_tree().quit(1)
		return
	progress = get_tree().root.get_node_or_null("Progress")
	progress.reset_progress()
	progress.intro_seen = true
	# Thirty normal cards open the circus road: twelve per zone count.
	for index in range(30):
		progress.photos["photo-%s-game-%d" % [["welcome", "harbor", "candy"][index / 12], index % 12 + 1]] = {"game_id": "game-%03d" % (index + 1)}
	for index in range(1, 12):
		progress.photos["photo-circus-devil-%d" % index] = {"devil": true}
	main = _instantiate_main()
	get_tree().root.add_child(main)
	await get_tree().create_timer(1.5).timeout
	if not await _see_the_gate():
		return
	main._open_rift("circus", "查看鏡背舞台")
	await _settle(8)
	if main.overlay.find_child("RiftEnter", true, false) != null or _find_label(main.overlay, "還差 1 張") == null:
		await _fail("The circus door with eleven devil stickers should stay shut and say one is missing")
		return
	_save("door-locked")
	main._close()
	await _settle()
	progress.photos["photo-circus-devil-12"] = {"devil": true}
	var coins_before: int = progress.coins
	var normal_before: int = progress.normal_count()
	main._open_rift("circus", "查看鏡背舞台")
	await _settle()
	var enter := main.overlay.find_child("RiftEnter", true, false) as BaseButton
	if enter == null:
		await _fail("The circus door with twelve devil stickers has no way in")
		return
	enter.pressed.emit()
	await _settle()
	if main.session == null or main.session.game_id != "rift-circus":
		await _fail("The duel did not start")
		return
	if not await _play(true):
		return
	await _settle(30)
	_save("result")
	var photo: Dictionary = progress.photos.get(ProgressScript.rift_photo_id("circus"), {})
	if photo.is_empty() or (photo.get("frames", []) as Array).is_empty() or progress.coins != coins_before + ProgressScript.RIFT_FIRST_COINS or progress.normal_count() != normal_before:
		await _fail("The curtain call should keep one framed photo, pay and change no counts: %s" % str(photo))
		return
	main._close()
	await _settle()
	main._launch_rift("circus")
	await _settle()
	Engine.time_scale = 6.0
	if not await _play(false):
		return
	Engine.time_scale = 1.0
	await _settle(8)
	if (progress.photos.get(ProgressScript.rift_photo_id("circus", true), {}).get("frames", []) as Array).is_empty():
		await _fail("An untouched duel should keep the trapped photo")
		return
	_save_strip()
	print("PASS: mirror echo native gate, door, duel, finale, result and trapped: %s" % ", ".join(shots.keys()))
	await main._quit_game()


func _see_the_gate() -> bool:
	main._travel_to_region("circus")
	var deadline := Time.get_ticks_msec() + 60000
	while (main.world_region != "circus" or main.changing_region) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var point: Dictionary = main.world._point_by_id("circus:rift")
	if main.world_region != "circus" or point.is_empty():
		await _fail("Could not reach the circus gate (region %s)" % main.world_region)
		return false
	deadline = Time.get_ticks_msec() + 15000
	while str(main.world.nearest.get("id", "")) != "circus:rift" and Time.get_ticks_msec() < deadline:
		main.world.player.global_position = (point.position as Vector3) + Vector3(0, 0.3, 0.3)
		await get_tree().create_timer(0.5).timeout
	print("gate nearest: %s" % str(main.world.nearest.get("id", "")))
	await get_tree().create_timer(2.5).timeout
	await _settle(10)
	_save("gate")
	return true


func _play(bot: bool) -> bool:
	var deadline := Time.get_ticks_msec() + 400000
	var game: Game = main.session.active_driver
	var next_report := 0
	while main.session != null and not main.session.ended and Time.get_ticks_msec() < deadline:
		if main.session.paused:
			main.session.set_paused(false)
		var state: Dictionary = game.snapshot()
		if Time.get_ticks_msec() >= next_report:
			next_report = Time.get_ticks_msec() + 10000
			print("echo review: stage %s, %.0f s played, %d shards, phrase %d, shots %s" % [game.stage, game.play_time, game.shards, game.phrases, ", ".join(shots.keys())])
		if bot:
			_bot(game)
			await _collect(game, state)
		elif bool(state.get("photo_ready", false)) and not shots.has("trapped"):
			Engine.time_scale = 1.0
			await _settle(30)
			if main.session != null and main.session.paused:
				main.session.set_paused(false)
				await _settle(3)
			_save("trapped")
		await get_tree().process_frame
	if main.session != null and not main.session.ended:
		await _fail("The duel did not end in time")
		return false
	return true


func _collect(game: Game, state: Dictionary) -> void:
	if game.stage != "play":
		return
	var into := game.clock - game.bar_at
	if game.bar_kind == "phrase" and game.phase == "duel":
		if not shots.has("call") and into > game.beat_len * 1.1 and into < game.beat_len * 1.4:
			_save("call")
		if not shots.has("answer") and game.results[1] == "hit" and into > game.beat_len * 5.3 and into < game.beat_len * 5.6:
			_save("answer")
		if not shots.has("silhouette") and game.shadow >= 0 and into > game.shadow * game.beat_len + 0.05 and into < game.shadow * game.beat_len + 0.2:
			_save("silhouette")
		if not shots.has("mirror") and game.mirrored and into > game.beat_len * 0.2 and into < game.beat_len * 0.5:
			_save("mirror")
		# A strip of 雙雙 winding up and striking the first pose of a phrase.
		if strip.is_empty() and game.phrases == 2 and into >= 0.0 and into < 0.05:
			for i in 12:
				for skip in 2:
					await RenderingServer.frame_post_draw
				var frame := get_viewport().get_texture().get_image()
				frame.convert(Image.FORMAT_RGB8)
				strip.append(frame)
	if game.bar_kind == "count" and game.banner == "鏡像！要反過來擺" and not shots.has("mirror-banner") and game.clock - game.flash_at > 1.5:
		_save("mirror-banner")
	if game.react == "wrong" and game.clock - game.react_at > 0.25 and game.clock - game.react_at < 0.4 and not shots.has("snicker"):
		_save("snicker")
	var flash := game.clock - game.flash_at
	if flash > 0.3 and flash < 0.5 and not shots.has("flash"):
		_save("flash")
	if game.phase == "finale" and game.clock - game.phase_at > 1.2 and not shots.has("finale"):
		_save("finale")
	if bool(state.get("photo_ready", false)) and not shots.has("curtain-call"):
		await _settle(6)
		_save("curtain-call")


## Echo on the beat, except one deliberate wrong answer in the third phrase so
## the snicker can be seen.
func _bot(game: Game) -> void:
	if game.stage != "play" or game.phase != "duel" or game.bar_kind != "phrase":
		return
	var step := 1.0 / maxf(30.0, Engine.get_frames_per_second())
	for k in 3:
		var due := game.response_time(k)
		if game.results[k].is_empty() and game.clock + step * 0.5 >= due and game.clock < due + 0.06:
			var pose := game.expected(k)
			if game.phrases == 3 and k == 1 and not _fumbled:
				_fumbled = true
				pose = Game.MIRROR[pose]
			_send(game, KEYS[pose], true)
			_send(game, KEYS[pose], false)


func _send(game: Game, code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	game.handle_input(event, Vector2.ZERO)


func _save(name: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(out.path_join("echo-%s.png" % name))
	shots[name] = true


func _save_strip() -> void:
	if strip.is_empty():
		return
	var cell := Vector2i(320, 180)
	var sheet := Image.create(cell.x * 6, cell.y * 2, false, Image.FORMAT_RGB8)
	for i in strip.size():
		var frame := strip[i].duplicate() as Image
		frame.resize(cell.x, cell.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, cell), Vector2i((i % 6) * cell.x, (i / 6) * cell.y))
	sheet.save_png(out.path_join("echo-strike-strip.png"))
	shots["strike-strip"] = true


func _find_label(node: Node, needle: String) -> Label:
	if node is Label and (node as Label).text.contains(needle):
		return node
	for child in node.get_children():
		var found := _find_label(child, needle)
		if found != null:
			return found
	return null


func _settle(count := 4) -> void:
	for i in count:
		await RenderingServer.frame_post_draw
