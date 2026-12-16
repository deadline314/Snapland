extends Node
## Isolated Master output, no microphone, playback device or player profile.
const Director = preload("res://game/audio/audio_director.gd")
const Session = preload("res://game/minigames/session.gd")
const Foley = preload("res://game/audio/arcade_foley.gd")


func _ready() -> void:
	var dir := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if dir.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		get_tree().quit(2)
		return
	var audio := Director.new()
	add_child(audio)
	audio.apply_settings({"master":1.0, "sfx":1.0, "music":0.0})
	var recorder := AudioEffectRecord.new()
	var bus := AudioServer.get_bus_index("Master")
	var slot := AudioServer.get_bus_effect_count(bus)
	AudioServer.add_bus_effect(bus, recorder)
	var ok := true
	for pitch in [48, 60, 72, 84, 0]:
		if pitch == 0:
			audio.apply_settings({"sfx":0.0})
		recorder.set_recording_active(true)
		await get_tree().create_timer(0.08).timeout
		audio.play_note(pitch if pitch else 72)
		await get_tree().create_timer(0.55).timeout
		recorder.set_recording_active(false)
		var recording := recorder.get_recording()
		if not _verify_mix(recording, pitch) or recording.save_to_wav(dir.path_join("note-%d.wav" % pitch)) != OK:
			ok = false
	audio.apply_settings({"sfx":1.0})
	if not await _foley_check(audio, recorder, dir):
		ok = false
	var game := Session.new()
	add_child(game)
	game.set_process(false)
	game.note_played.connect(audio.play_note)
	game.start("game-084")
	game.active_driver.round_seed = 0
	game.reset_round()
	await get_tree().process_frame
	recorder.set_recording_active(true)
	for i in 211:
		if i == 155:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_SPACE
			key.pressed = true
			game._unhandled_input(key)
		game._process(1.0 / 60.0)
		if i == 172:
			await RenderingServer.frame_post_draw
			var frame := get_viewport().get_texture().get_image()
			if frame.save_png(dir.path_join("blower.png")) != OK:
				ok = false
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	recorder.set_recording_active(false)
	var mix := recorder.get_recording()
	# Clearing the two leaves in the centre bed plays 69 + 2 * 3.
	if not _verify_mix(mix, 75) or mix.save_to_wav(dir.path_join("blower.wav")) != OK or game.score <= 0:
		ok = false
	AudioServer.remove_bus_effect(bus, slot)
	audio.shutdown()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit(int(not ok))


func _foley_check(audio: Node, recorder: AudioEffectRecord, dir: String) -> bool:
	var ok := true
	for cue: int in Foley.SECONDS:
		recorder.set_recording_active(true)
		await get_tree().create_timer(0.06).timeout
		audio.play_note(cue)
		await get_tree().create_timer(Foley.SECONDS[cue] + 0.16).timeout
		recorder.set_recording_active(false)
		var mix := recorder.get_recording()
		if mix == null or mix.format != AudioStreamWAV.FORMAT_16_BITS:
			push_error("No Foley mix for %d" % cue)
			ok = false
			continue
		var peak := 0
		var pcm := mix.data
		for i in range(0, pcm.size(), 2):
			peak = maxi(peak, absi(pcm.decode_s16(i)))
		if peak < 256 or peak == 32767 or peak == 32768 or mix.save_to_wav(dir.path_join("foley-%d.wav" % cue)) != OK:
			push_error("Foley cue %d was silent, clipped or could not be saved" % cue)
			ok = false
		print("Review cue ", cue, " peak ", peak)
	return ok


## Positive-going crossings in the audible part of the first bell. Relative
## error guards the pitch, irrespective of render frame rate and mix latency.
func _verify_mix(recording: AudioStreamWAV, pitch: int) -> bool:
	if recording == null or recording.format != AudioStreamWAV.FORMAT_16_BITS or recording.data.is_empty():
		push_error("Expected a 16-bit Master recording")
		return false
	var pcm := recording.data
	var stride := 4 if recording.stereo else 2
	var first := -1
	var last := -1
	var crossings := 0
	var armed := false
	var peak := 0
	for offset in range(0, pcm.size(), stride):
		var sample := pcm.decode_s16(offset)
		peak = maxi(peak, absi(sample))
		if sample < -160:
			armed = true
		elif sample > 160 and armed:
			armed = false
			crossings += 1
			last = offset
			if first < 0:
				first = offset
	if pitch == 0:
		print("Muted peak: ", peak)
		return peak == 0
	if crossings < 4 or last <= first or peak >= 32767:
		push_error("Missing or clipped note %d" % pitch)
		return false
	var hz := float(crossings - 1) * stride * recording.mix_rate / (last - first)
	var expected := 440.0 * pow(2.0, (pitch - 69) / 12.0)
	print("Pitch %d measured %.1f Hz, expected %.1f Hz" % [pitch, hz, expected])
	return absf(hz - expected) < expected * 0.025
