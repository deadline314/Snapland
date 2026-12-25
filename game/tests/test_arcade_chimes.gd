extends SceneTree
const Director = preload("res://game/audio/audio_director.gd")
const Session = preload("res://game/minigames/session.gd")
const Pit = preload("res://game/audio/theatre_instruments.gd")
const Foley = preload("res://game/audio/arcade_foley.gd")
const Chimes = preload("res://game/audio/arcade_chimes.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
var errors: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var audio := Director.new()
	root.add_child(audio)
	var bank: Chimes = audio._chimes
	var session := Session.new()
	root.add_child(session)
	session.set_process(false)
	session.note_played.connect(audio.play_note)
	session.start("game-084")
	session._process(2.41)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	session._unhandled_input(key)
	session._process(0.05)
	_check(bank.voices[0].playing and session.score > 0, "the blower sends an audible pitch through the session")
	_check(not session.owns_music(), "ordinary games retain shared music")
	session.start("game-122")
	_check(session.owns_music(), "conductor replaces the generic track")
	session.free()
	bank.stop()
	for pitch in [-1, 8, 12, Chimes.LOW - 1, Chimes.HIGH + 1, 255]:
		audio.play_note(pitch)
	_check(not bank.voices.any(func(v): return v.playing), "unassigned numbers ignored")
	for index in 4:
		audio.play_note(index)
		_check(audio._notes.stream == audio._note_streams[index] and audio._notes.pitch_scale == 1, "old note still plays")
	var heard := 0.0
	for note in 8:
		audio._notes.stream = null
		audio.play_note(note)
		var bell := [523.25, 659.26, 783.99, 1046.5][audio._note_streams.find(audio._notes.stream)] as float if audio._notes.stream != null else 0.0
		_check(audio._notes.playing and bell * audio._notes.pitch_scale > heard, "park bell %d sounds, and higher than the one before" % note)
		heard = bell * audio._notes.pitch_scale
	for note in [48, 60, 72, 84]:
		audio.play_note(note)
	for i in 4:
		var voice := bank.voices[i]
		var base := int(Chimes.CENTERS[bank.samples.find(voice.stream)])
		var actual := base + 12.0 * log(voice.pitch_scale) / log(2.0)
		_check(voice.playing and absf(actual - (48 + 12 * i)) < 0.001, "voices retain independent pitches")
	var fingerprints := {}
	for cue: int in Foley.SECONDS:
		var slot := bank._next
		audio.play_note(cue)
		var voice := bank.voices[slot]
		var fx := voice.stream as AudioStreamWAV
		_check(voice.playing and fx != null and voice.pitch_scale == 1.0, "play Foley with no inherited pitch shift")
		if fx:
			fingerprints[hash(fx.data)] = true
			_check(fx == bank._foley.sample(cue) and fx.get_length() < 0.7, "reuse short sounds")
	_check(fingerprints.size() == Foley.SECONDS.size(), "distinct sound per cue")
	fingerprints.clear()
	for instrument in Pit.COUNT:
		var slot := bank._next
		audio.play_note(Pit.cue(instrument, 12))
		var voice := bank.voices[slot]
		var sample := voice.stream as AudioStreamWAV
		_check(voice.playing and sample != null and voice.pitch_scale == 2.0, "up an octave")
		if sample:
			fingerprints[hash(sample.data)] = true
			_check(sample == bank._orchestra.sample(Pit.cue(instrument)), "same sample per instrument")
	_check(fingerprints.size() == Pit.COUNT and bank._orchestra.samples.size() == Pit.COUNT, "ten timbres, ten small buffers")
	_check(bank._orchestra.sample(Pit.BASE + Pit.STEPS * Pit.COUNT) == null and Pit.cue(-1) == -1, "invalid instrument is silent")
	var count := audio.get_child_count()
	for i in 72:
		audio.play_note(Chimes.LOW + i)
	_check(audio.get_child_count() == count and bank.voices.size() == 4, "a burst has bounded polyphony")
	audio.set_paused(true)
	var next := bank._next
	audio.play_note(80)
	_check(bank._next == next and bank.voices.all(func(v): return v.stream_paused), "pause freezes and blocks new hits")
	audio.set_paused(false)
	audio.apply_settings({"master":0.45, "sfx":0.6})
	_check(is_equal_approx(bank.voices[0].volume_db, linear_to_db(0.27) + Chimes.TRIM_DB), "master and effects multiply")
	audio.apply_settings({"sfx":0.0})
	audio.play_note(60)
	_check(bank.voices.all(func(v): return v.volume_linear == 0 and not v.playing), "mute clears tails")
	audio.apply_settings({"sfx":1.0})
	audio.play_note(64)
	audio.play_context("welcome")
	_check(bank.voices.all(func(v): return v.stream == null), "leaving the game stops feedback")
	var playbacks := Release.capture(audio)
	audio.shutdown()
	_check(bank.samples.is_empty() and bank._foley.samples.is_empty() and bank._orchestra.samples.is_empty(), "release PCM on teardown")
	audio.free()
	_check(await Release.wait_for_release(self, playbacks), "audio server releases all players")
	for msg in errors:
		push_error(msg)
	if errors.is_empty():
		print("PASS: arcade chimes, live pitch routing, independent voices, mute, pause and teardown")
	quit(int(not errors.is_empty()))


func _check(ok: bool, msg: String) -> void:
	if not ok:
		errors.append(msg)
