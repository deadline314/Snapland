extends Node
## Capture the bus behind the real session. A trace of note IDs alone cannot
## reveal silence, broken polyphony or a clipped chord on the loudest beat.
const Director = preload("res://game/audio/audio_director.gd")
const Session = preload("res://game/minigames/session.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Guard = preload("res://game/core/test_save_guard.gd")
const BandTest = preload("res://game/tests/test_baton_band.gd")
const Pit = preload("res://game/audio/theatre_instruments.gd")
var _parts := {}


func _ready() -> void:
	var dir := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var save := OS.get_environment("SNAPLAND_SAVE_PATH")
	if dir.is_empty() or not Guard.validate_save_path(save, OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	var audio := Director.new()
	add_child(audio)
	audio.apply_settings({"master":1.0, "sfx":1.0, "music":1.0})
	var recorder := AudioEffectRecord.new()
	var bus := AudioServer.get_bus_index("Master")
	var slot := AudioServer.get_bus_effect_count(bus)
	AudioServer.add_bus_effect(bus, recorder)
	var game := Session.new()
	add_child(game)
	game.set_process(false)
	game.note_played.connect(audio.play_note)
	game.note_played.connect(func(note: int) -> void:
		if Pit.accepts(note):
			_parts[int((note - Pit.BASE) / 16.0)] = true)
	game.start("game-122")
	audio.play_context("game", "game-122")
	audio.set_music_suppressed(game.owns_music())
	game.active_driver.round_seed = 3
	game.reset_round()
	var pilot := BandTest.Pilot.new()
	pilot.input_sink = game._unhandled_input
	var act = game.active_driver
	while act.stage == "ready":
		game._process(1.0 / 60.0)
	await get_tree().create_timer(1.4).timeout
	recorder.set_recording_active(true)
	var captured := false
	while act.stage == "play" and act.play_time < 21:
		pilot.play(act)
		game._process(clampf(get_process_delta_time(), 0.0005, 0.045))
		if act.play_time > 16 and not captured:
			captured = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("encore.png"))
		await get_tree().process_frame
	await get_tree().create_timer(0.48).timeout
	recorder.set_recording_active(false)
	var mix := recorder.get_recording()
	var ok: bool = mix != null and _parts.size() == Pit.COUNT and act.misses == 0 and audio.is_music_suppressed()
	if mix:
		var pcm := mix.data
		var peak := 0
		var sum_sq := 0.0
		for i in range(0, pcm.size(), 2):
			var value := pcm.decode_s16(i)
			peak = maxi(peak, absi(value))
			sum_sq += float(value) * value
		var rms := sqrt(sum_sq / maxf(1, pcm.size() * 0.5))
		print("Review band: %d instruments, %d points, %d misses, peak %d, rms %.2f" % [_parts.size(), act.score, act.misses, peak, rms])
		ok = ok and peak < 32767 and rms > 45 and mix.save_to_wav(dir.path_join("encore.wav")) == OK
	AudioServer.remove_bus_effect(bus, slot)
	pilot.input_sink = Callable()
	game.free()
	var streams := Release.capture(audio)
	audio.shutdown()
	audio.free()
	if not await Release.wait_for_release(get_tree(), streams):
		push_error("The theatre orchestra kept an audio playback")
		ok = false
	await get_tree().create_timer(0.25).timeout
	get_tree().quit(int(not ok))
