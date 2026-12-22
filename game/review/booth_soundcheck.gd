extends Node
## Enter Main, solve three real tables with seat keys, pause, retry, leave,
## and reload the isolated profile. Native runs also save picture and mix.
const Main := preload("res://game/main.tscn")
const Take := preload("res://game/review/mix_take.gd")
const Guard := preload("res://game/core/test_save_guard.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
const ID := "game-011"
var take := Take.new()
var main: Node
var failed := false


func _ready() -> void:
	if not preload("res://game/review/silent_output.gd").prepare():
		get_tree().quit(2)
		return
	call_deferred("_run")


func _run() -> void:
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	await _enter()
	if not take.start(get_viewport(), "soundcheck"):
		push_error("Soundcheck could not start a fresh mix")
		get_tree().quit(2)
		return
	await _play()
	await _leave()
	# The second Main must really read the saved controls.
	Progress.settings.master_volume = 1.0
	Progress.load_progress()
	await _enter()
	_check(is_zero_approx(float(main.audio._settings.master)), "saved mute survives a new Main")
	take.mark("reopen-muted")
	await _wait(1.1)
	take.mark("unmute")
	Progress.set_setting("master_volume", 0.7)
	await _wait(1.0)
	take.mark("harbor", true)
	_check(main.audio._music_players[main.audio._active_music].volume_linear > 0.0, "restored live mixer")
	await _wait(1.0)
	if DisplayServer.get_name() != "headless" and not failed: await _check_instruments()
	_check(take.finish(), "picture and sound ended together")
	await _leave()
	if not failed: print("PASS: three bench tables, reward, replay, pause, retry, confirmed leave, saved mute and reopen")
	get_tree().quit(int(failed))


func _enter() -> void:
	main = Main.instantiate()
	get_tree().root.add_child(main)
	await _wait(1.0)


func _leave() -> void:
	var players := Release.capture(main.audio)
	main.audio.shutdown()
	main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), players), "old voices released")


func _play() -> void:
	take.mark("island")
	await _wait(0.72)
	main._launch_game(ID, false)
	await _wait(1.25)
	if not _check(main.session != null and main.audio.active_game_profile_id() == ID, "welcome game is active"): return
	take.mark("seats", true)
	var prior: int = main.session.get_instance_id()
	# The third table changes its mind, so the number of swaps is not fixed.
	for swap in 12:
		if main.session == null or main.session.ended: break
		var pair: Array = main.session.bench_model._next_optimal_swap()
		if not _check(pair.size() == 2, "a legal exchange exists"): return
		for seat in pair:
			await _key(KEY_1 + int(seat))
			await _wait(0.22)
		await _wait(0.46)
	for beat in 20:
		if main.session == null: break
		await _wait(0.1)
	take.mark("result", true)
	if not _check(main.session == null and main.modal_kind == "result" and Progress.photos.has("photo-welcome-game-11"), "actual bench result"): return
	_check(main.audio._reward.playing and main.audio._reward.music_gain() < 0.7, "result audible on island return")
	await _wait(2.34)
	if not _press(main.overlay, "再玩一次"): return
	await _wait(1.24)
	if not _check(main.session != null and main.session.get_instance_id() != prior, "fresh retry session"): return
	take.mark("replay")
	await _key(KEY_ESCAPE)
	await _wait(0.24)
	var player: AudioStreamPlayer = main.audio._music_players[main.audio._active_music]
	var position := player.get_playback_position()
	_check(main.session.paused and main.audio._paused and player.stream_paused, "round pause includes music")
	take.mark("pause", true)
	await _wait(0.82)
	take.mark("resume-command")
	_check(absf(player.get_playback_position() - position) < 0.05, "transport remains paused")
	main.session.minigame_hud.retry_requested.emit()
	await _wait(0.75)
	take.mark("restart")
	_check(not main.session.paused and not main.audio._paused and not player.stream_paused, "HUD retry resumes the music")
	await _key(KEY_ESCAPE)
	await _wait(0.36)
	if not _press(main.session.minigame_hud, "離開小遊戲"): return
	await _wait(0.38)
	if not _press(main.session.minigame_hud, "確定"): return
	await _wait(1.2)
	_check(main.session == null and not main.audio._paused and main.audio.active_game_profile_id().is_empty(), "confirmed leave returns to island")
	take.mark("exit")
	await _wait(0.7)
	Progress.set_setting("master_volume", 0.0)
	_check(Progress.save_progress(), "silent setting saved")
	take.mark("mute")
	await _wait(1.0)


func _check_instruments() -> void:
	for id: String in ["game-006", "game-012"]:
		main._launch_game(id, false)
		await _wait(1.2)
		if not _check(main.session != null and main.session.owns_music(), "active instrument " + id): return
		var group: Node = main.session._ribbon_groove if id == "game-006" else main.session._melody_voices
		var setting := "music_volume" if id == "game-006" else "sfx_volume"
		var saved: float = Progress.settings[setting]
		take.mark(id, true)
		Progress.set_setting(setting, 0.0)
		for player: Node in group.get_children():
			if player is AudioStreamPlayer: _check(player.volume_linear == 0.0, "true silent " + id)
		take.mark(id + "-muted")
		await _wait(1.1)
		Progress.set_setting(setting, saved)
		for player: Node in group.get_children():
			if player is AudioStreamPlayer: _check(player.volume_linear > 0.0, "live restore " + id)
		take.mark(id + "-restored")
		main.session.minigame_hud.retry_requested.emit()
		await _wait(3.0)
		main._cancel_game()
		await _wait(1.0)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _press(parent: Node, caption: String) -> bool:
	for button: Button in parent.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.disabled and button.text.contains(caption):
			button.pressed.emit()
			return true
	return _check(false, "control missing " + caption)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(ok: bool, detail: String) -> bool:
	if not ok:
		failed = true
		push_error(detail)
	return ok
