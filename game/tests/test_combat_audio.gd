extends SceneTree
## The fight sound pool: every id loads, takes rotate, voices stay capped, and
## important sounds win. Runs on the dummy driver, so it judges routing, not taste.
const Director := preload("res://game/audio/audio_director.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
const Bank := preload("res://game/audio/sound_bank.gd")
var failures: Array[String] = []


func _initialize() -> void:
	var audio := Director.new()
	root.add_child(audio)
	await process_frame
	var sounds := CombatAudio.of(audio)
	_check(sounds == audio.combat, "scenes find the director's pool")
	audio.apply_settings({"master": 1.0, "music": 1.0, "sfx": 1.0})

	_check(sounds._streams.is_empty(), "nothing is loaded before it is needed")
	sounds.warm()
	_check(sounds._streams.is_empty() and not sounds._pending.is_empty(), "warming never blocks")
	var all: Array = Bank.COMBAT.keys() + Bank.GAMES.keys() + Bank.STICKERS.keys() + Bank.STORY.keys() + Bank.TERMINAL.keys()
	for id: StringName in all:
		sounds.stop_all()
		sounds._last_msec.clear()
		_check(sounds.play(id), "%s plays" % id)
		for take in int(Bank.rule(id).takes):
			_check(sounds._stream(Bank.path(id, take)) != null, "%s take %d exists" % [id, take])

	# Round robin: twenty hits never repeat the previous take, and all takes appear.
	var previous := ""
	var used := {}
	for n in 20:
		sounds._last_msec.clear()
		sounds.stop_all()
		sounds.play(&"hit_light", 0.0, 0.5)
		var path: String = _voice(sounds, &"hit_light").stream.resource_path
		_check(path != previous, "no immediate repeat")
		previous = path
		used[path] = true
	_check(used.size() == 4, "all four takes are used")

	# A flurry recycles its own voices and leaves the telegraph alone.
	sounds.stop_all()
	sounds._last_msec.clear()
	sounds.play(&"enemy_telegraph", 0.8)
	for n in 30:
		sounds._last_msec.clear()
		sounds.play(&"hit_light")
		sounds.play(&"pickup_part")
	var copies := 0
	for voice in sounds._voices: copies += int(voice.player.playing and voice.id == &"hit_light")
	_check(copies == 3 and sounds.active_voices() <= CombatAudio.VOICES, "voice caps hold")
	_check(_voice(sounds, &"enemy_telegraph") != null, "a flurry cannot steal the warning")
	_check(not sounds.play(&"hit_light") , "the same id is gated within a few milliseconds")

	# Full of important sounds: a swing is dropped, a finisher still gets through.
	sounds.stop_all()
	for index in CombatAudio.VOICES:
		sounds._last_msec.clear()
		sounds._voices[index].player.stream = sounds._stream(Bank.path(&"boss_intro", 0))
		sounds._voices[index].player.play()
		sounds._voices[index].id = &"filler"
		sounds._voices[index].rank = 8
	_check(not sounds.play(&"swing_light"), "a swing yields to a full pool")
	_check(sounds.play(&"hit_finisher"), "a finisher takes a voice")
	_check(sounds.active_voices() == CombatAudio.VOICES, "the pool never grows")

	# Panning: plain numbers and world positions through a camera.
	sounds.stop_all()
	_check(CombatAudio.bus_for(-1.0) == &"SfxPan0" and CombatAudio.bus_for(0.0) == &"SfxPan2" and CombatAudio.bus_for(1.0) == &"SfxPan4", "pan steps")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	sounds.listener = camera
	_check(sounds._pan_of(Vector3(-2, 0, -4)) < -0.2 and sounds._pan_of(Vector3(2, 0, -4)) > 0.2 and is_zero_approx(sounds._pan_of(Vector3(0, 1, -4))), "world positions pan by camera")
	sounds.listener = null
	camera.free()
	for step in CombatAudio.PAN_STEPS: _check(AudioServer.get_bus_send(AudioServer.get_bus_index("SfxPan%d" % step)) == &"Master", "pan bus %d" % step)

	# Finishers dip the music, then hand it back.
	audio.play_context("harbor")
	await create_timer(Director.FADE_SECONDS + 0.1).timeout
	var music: AudioStreamPlayer = audio._music_players[audio._active_music]
	var normal := music.volume_linear
	sounds._last_msec.clear()
	sounds.play(&"hit_finisher")
	await create_timer(0.12).timeout
	_check(is_equal_approx(music.volume_linear, normal * float(Bank.COMBAT[&"hit_finisher"].duck[0])), "finisher ducks the music")
	await create_timer(1.0).timeout
	_check(is_equal_approx(music.volume_linear, normal), "music returns after the finisher")

	# The charge hum loops, follows its level, pauses, and stops at zero.
	sounds.set_loop(&"charge_loop", 0.4)
	var hum: AudioStreamPlayer = sounds._loops[&"charge_loop"]
	var pitch := hum.pitch_scale
	sounds.set_loop(&"charge_loop", 1.0)
	_check(hum.playing and hum.pitch_scale > pitch and hum.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "charge climbs")
	audio.set_paused(true)
	_check(hum.stream_paused, "charge pauses with the game")
	audio.set_paused(false)
	sounds.set_loop(&"charge_loop", 0.0)
	_check(not hum.playing, "charge stops at zero")

	await _check_buttons(audio)
	var players := Release.capture(audio)
	audio.shutdown()
	_check(sounds._streams.is_empty() and sounds.active_voices() == 0, "shutdown lets go of every sample")
	audio.queue_free()
	await process_frame
	_check(await Release.wait_for_release(self, players), "release all playback")
	if failures.is_empty(): print("PASS: combat and terminal sound pool")
	quit(int(not failures.is_empty()))


func _check_buttons(audio: Node) -> void:
	var sounds: CombatAudio = audio.combat
	var panel := VBoxContainer.new()
	var go := Button.new()
	go.text = "開始"
	var back := Button.new()
	back.text = "返回  ·  Esc"
	var quiet := Button.new()
	quiet.set_meta(&"sound", "")
	for button: Button in [go, back, quiet]: panel.add_child(button)
	root.add_child(panel)
	sounds.stop_all()
	sounds._last_msec.clear()
	go.grab_focus()
	_check(sounds.active_voices() == 0, "opening a panel does not tick")
	go.pressed.emit()
	_check(_voice(sounds, &"ui_confirm") != null, "buttons confirm")
	back.pressed.emit()
	_check(_voice(sounds, &"ui_back") != null, "leaving sounds like leaving")
	sounds.stop_all()
	quiet.pressed.emit()
	audio.play_context("game")
	go.pressed.emit()
	_check(sounds.active_voices() == 0, "muted buttons and minigame boards stay out of it")
	audio.set_paused(true)
	await create_timer(0.1).timeout
	go.pressed.emit()
	_check(_voice(sounds, &"ui_confirm") != null, "the pause menu over a minigame still answers")
	audio.set_paused(false)
	panel.queue_free()


func _voice(sounds: CombatAudio, id: StringName) -> AudioStreamPlayer:
	for voice in sounds._voices + sounds._terminal:
		if voice.player.playing and voice.id == id: return voice.player
	return null


func _check(ok: bool, detail: String) -> void:
	if ok: return
	failures.append(detail)
	push_error(detail)
