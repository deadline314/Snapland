extends SceneTree

const AudioDirector = preload("res://game/audio/audio_director.gd")
const NativeAudioReview = preload("res://game/tests/native_cc0_audio_review.gd")

func _initialize() -> void:
	var audio := AudioDirector.new()
	root.add_child(audio)
	await process_frame

	audio.apply_settings(Progress.DEFAULT_SETTINGS)
	assert(is_equal_approx(audio._settings.master, Progress.DEFAULT_SETTINGS.master_volume))
	assert(is_equal_approx(audio._settings.music, Progress.DEFAULT_SETTINGS.music_volume))
	assert(is_equal_approx(audio._settings.sfx, Progress.DEFAULT_SETTINGS.sfx_volume))
	audio.play_context("plaza")
	var plaza_player: AudioStreamPlayer = audio._music_players[audio._active_music]
	assert(plaza_player.stream is AudioStreamOggVorbis)
	assert((plaza_player.stream as AudioStreamOggVorbis).loop)
	assert(plaza_player.stream.resource_path == "res://assets/audio/cc0/plaza.ogg")
	await create_timer(0.2).timeout
	audio.apply_settings({"master_volume": 0.4, "music_volume": 0.5, "sfx_volume": 0.25})
	assert(is_equal_approx(audio._settings.master, 0.4))
	assert(is_equal_approx(audio._music_players[audio._active_music].volume_db, linear_to_db(0.4 * 0.5 * audio._music_gain)))
	assert(is_equal_approx(audio._sfx.volume_db, linear_to_db(0.4 * 0.25)))
	assert(is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))))
	assert(is_equal_approx(audio._settings.music, 0.5))
	assert(is_equal_approx(audio._settings.sfx, 0.25))
	assert(is_equal_approx(plaza_player.volume_db, linear_to_db(0.4 * 0.5 * audio._music_gain)))
	await create_timer(AudioDirector.FADE_SECONDS + 0.1).timeout
	assert(is_equal_approx(audio._music_gain, 1.0))
	# Completed fades may still be referenced briefly; pause toggles must not replay them.
	audio.set_paused(true)
	audio.set_paused(false)
	assert(is_equal_approx(audio._music_gain, 1.0))
	assert(is_equal_approx(plaza_player.volume_db, linear_to_db(0.2)))

	audio.play_context("game")
	var game_player: AudioStreamPlayer = audio._music_players[audio._active_music]
	assert(audio._active_context == "game")
	assert(game_player.stream is AudioStreamOggVorbis)
	assert((game_player.stream as AudioStreamOggVorbis).loop)
	assert(game_player.stream.resource_path == "res://assets/audio/cc0/game.ogg")
	audio.apply_settings({"master": 0.8, "music": 0.6, "sfx": 0.5})
	await create_timer(AudioDirector.FADE_SECONDS + 0.1).timeout
	assert(is_equal_approx(game_player.volume_db, linear_to_db(0.8 * 0.6)))
	assert(plaza_player.volume_db == AudioDirector.SILENCE_DB)

	# Rapid context changes should reuse the two players without leaving the old fade active.
	audio.play_context("harbor")
	var harbor_player: AudioStreamPlayer = audio._music_players[audio._active_music]
	assert(harbor_player.stream.resource_path == "res://assets/audio/cc0/harbor.ogg")
	assert(audio._ambience.playing)
	await create_timer(0.1).timeout
	audio.play_context("plaza")
	var fast_plaza_player: AudioStreamPlayer = audio._music_players[audio._active_music]
	assert(fast_plaza_player.stream.resource_path == "res://assets/audio/cc0/plaza.ogg")
	audio.apply_settings({"master": 0.0, "music": 1.0, "sfx": 1.0})
	for player: AudioStreamPlayer in [audio._sfx, audio._reward, audio._notes, audio._dialogue_beep_player, audio._ambience]:
		assert(player.volume_linear == 0.0)
	for player: AudioStreamPlayer in audio._music_players:
		assert(player.volume_db == AudioDirector.SILENCE_DB)
		assert(player.volume_linear == 0.0)
	await create_timer(0.1).timeout
	for player: AudioStreamPlayer in audio._music_players:
		assert(player.volume_db == AudioDirector.SILENCE_DB)
		assert(player.volume_linear == 0.0)
	audio.apply_settings({"master": 0.8, "music": 0.6, "sfx": 0.5})

	# Pausing freezes the music fade so it cannot finish silently and resume at full volume.
	audio.set_paused(true)
	var gain_before_pause := audio._music_gain
	await create_timer(0.1).timeout
	assert(is_equal_approx(audio._music_gain, gain_before_pause))
	audio.set_paused(false)
	await create_timer(AudioDirector.FADE_SECONDS + 0.1).timeout
	assert(is_equal_approx(audio._music_gain, 1.0))

	# Switching contexts while a fade is paused kills its tween and resumes the replacement.
	audio.play_context("game")
	await create_timer(0.1).timeout
	audio.set_paused(true)
	var paused_fade: Tween = audio._fade_tween
	audio.play_context("harbor")
	assert(not paused_fade.is_valid())
	audio.set_paused(false)
	await create_timer(AudioDirector.FADE_SECONDS + 0.1).timeout
	assert(audio._active_context == "harbor")
	assert(is_equal_approx(audio._music_gain, 1.0))
	assert(is_equal_approx(audio._music_players[audio._active_music].volume_db, linear_to_db(0.8 * 0.6)))
	assert(audio._ambience.playing)

	# Observe uninterrupted playback for longer than a complete ambience cycle.
	var ambience_stream := audio._ambience.stream as AudioStreamWAV
	assert(ambience_stream != null)
	assert(ambience_stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	assert(ambience_stream.loop_begin == 0)
	assert(ambience_stream.loop_end == roundi(ambience_stream.get_length() * ambience_stream.mix_rate))
	assert(ambience_stream.loop_end > 0)
	var cycle_seconds := ambience_stream.get_length()
	assert(cycle_seconds > 0.0 and cycle_seconds < 30.0)
	var loop_check_started := Time.get_ticks_msec()
	var loop_check_msec := ceili((cycle_seconds + 0.3) * 1000.0)
	while Time.get_ticks_msec() - loop_check_started <= loop_check_msec:
		await create_timer(0.1).timeout
		assert(audio._ambience.playing)
	print("PASS: ambience remained playing beyond full cycle: %.3fs, %d frames, format %d" % [cycle_seconds, ambience_stream.loop_end, ambience_stream.format])

	audio.set_paused(true)
	assert(audio._paused)
	audio.set_paused(false)
	assert(not audio._paused)

	audio.play_sfx("interact")
	assert(audio._sfx.stream.resource_path == "res://assets/audio/ui_click.wav")
	audio.play_sfx("success")
	assert(audio._reward.stream.resource_path == "res://assets/audio/quest_complete.wav")
	audio.play_sfx("miss")
	assert(audio._sfx.stream.resource_path == "res://assets/audio/soft_error.wav")
	audio.play_sfx("shutter")
	assert(audio._sfx.stream.resource_path == "res://assets/audio/photo_shutter.wav")
	assert(is_equal_approx(audio._sfx.volume_db, linear_to_db(0.8 * 0.5)))
	# Mark the click as just played so the repeat-gate check never depends on machine speed.
	audio._last_sfx_msec["ui_click"] = Time.get_ticks_msec()
	var ui_click_time := int(audio._last_sfx_msec["ui_click"])
	var current_sfx_stream: AudioStream = audio._sfx.stream
	audio.play_sfx("ui_click")
	assert(audio._sfx.stream == current_sfx_stream)
	assert(int(audio._last_sfx_msec["ui_click"]) == ui_click_time)
	await create_timer(float(AudioDirector.SFX_REPEAT_GATE_MSEC + 10) / 1000.0).timeout
	audio.play_sfx("interact")
	assert(int(audio._last_sfx_msec["ui_click"]) > ui_click_time)
	audio.play_gameplay_feedback("success")
	assert(audio._sfx.stream.resource_path == "res://assets/audio/cc0/game_hit.wav")
	var last_sfx_stream: AudioStream = audio._sfx.stream
	audio.apply_settings({"master": 0.0, "sfx": 1.0})
	audio.play_sfx("ui_click")
	assert(audio._sfx.stream == last_sfx_stream)
	audio.apply_settings({"master": 0.8, "sfx": 0.5})
	audio.set_paused(true)
	audio.play_sfx("ui_click")
	assert(audio._sfx.stream == last_sfx_stream)
	audio.set_paused(false)
	for note in range(4):
		audio.play_note(note)
		assert(audio._notes.stream.resource_path == "res://assets/audio/note_%d.wav" % note)
		assert(is_equal_approx(audio._notes.volume_db, linear_to_db(0.8 * 0.5)))
	audio.set_paused(true)
	assert(audio._notes.stream_paused)
	audio.set_paused(false)
	assert(not audio._notes.stream_paused)
	await create_timer(0.7).timeout

	# MIC-2: each profiled game uses its own track and feedback set; others keep the shared game set.
	var profiles: Dictionary = AudioDirector.load_game_profiles(AudioDirector.GAME_AUDIO_PROFILES_PATH)
	assert(profiles.size() >= 10)
	var crowd: Dictionary = profiles["game-004"]
	audio.play_context("game", "game-004")
	var crowd_player: AudioStreamPlayer = audio._music_players[audio._active_music]
	assert(audio._active_context == "game:game-004")
	assert(crowd_player.stream.resource_path == crowd.music)
	assert((crowd_player.stream as AudioStreamOggVorbis).loop)
	var crowd_stream: AudioStream = crowd_player.stream
	audio.play_context("game", "game-004")
	assert(audio._music_players[audio._active_music].stream == crowd_stream)
	for kind: String in ["interact", "success", "miss"]:
		await create_timer(float(AudioDirector.SFX_REPEAT_GATE_MSEC + 10) / 1000.0).timeout
		audio.play_gameplay_feedback(kind)
		assert(audio._sfx.stream.resource_path == crowd.sfx[kind])
	# Switching to another profiled game crossfades to that game's own track.
	audio.play_context("game", "game-011")
	assert(audio._active_context == "game:game-011")
	assert(audio._music_players[audio._active_music].stream.resource_path == profiles["game-011"].music)
	# A game without a profile (or an unknown id) uses the shared track and hit sound.
	audio.play_context("game", "game-006" if not profiles.has("game-006") else "game-unknown")
	assert(audio._active_context == "game")
	assert(audio._music_players[audio._active_music].stream.resource_path == "res://assets/audio/cc0/game.ogg")
	await create_timer(float(AudioDirector.SFX_REPEAT_GATE_MSEC + 10) / 1000.0).timeout
	audio.play_gameplay_feedback("success")
	assert(audio._sfx.stream.resource_path == "res://assets/audio/cc0/game_hit.wav")
	# Leaving the game clears its feedback set.
	audio.play_context("game", "game-004")
	audio.play_context("plaza")
	assert(audio.active_game_profile_id().is_empty())
	await create_timer(float(AudioDirector.SFX_REPEAT_GATE_MSEC + 10) / 1000.0).timeout
	audio.play_gameplay_feedback("success")
	assert(audio._sfx.stream.resource_path == "res://assets/audio/cc0/game_hit.wav")
	# Malformed or out-of-tree routes are rejected instead of reaching the players.
	var bad_path := "user://bad_game_audio.json"
	var bad := FileAccess.open(bad_path, FileAccess.WRITE)
	bad.store_string(JSON.stringify({"games": {"game-001": {"music": "res://game/main.gd", "sfx": {"success": "user://x.wav", "boom": "res://assets/audio/ui_click.wav", "miss": "res://assets/audio/soft_error.wav"}}, "game-002": "oops"}}))
	bad.close()
	var bad_profiles := AudioDirector.load_game_profiles(bad_path)
	assert(bad_profiles.size() == 1)
	assert(str(bad_profiles["game-001"].music).is_empty())
	assert(bad_profiles["game-001"].sfx.keys() == ["miss"])
	assert(AudioDirector.load_game_profiles("res://missing_game_audio.json").is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(bad_path))
	print("PASS: per-game audio profiles route %d games" % profiles.size())

	# Dialogue beeps: letters start one beep each (after the speaker interval), punctuation and spaces never do.
	var beeps_before := audio.dialogue_beeps_started()
	assert(audio.play_dialogue_beep("票票", "歡", 0))
	assert(not audio.play_dialogue_beep("票票", "。", 1000))
	assert(not audio.play_dialogue_beep("票票", " ", 2000))
	assert(audio.play_dialogue_beep("票票", "迎", 3000))
	assert(audio.dialogue_beeps_started() == beeps_before + 2, "only real letters count as started beeps")
	audio.shutdown()
	assert(audio.dialogue_beeps_started() == 0, "shutdown resets the beep counter")
	for player: AudioStreamPlayer in audio._music_players:
		assert(player.stream == null)
	assert(audio._ambience.stream == null)
	assert(audio._sfx.stream == null)
	assert(audio._reward.stream == null and is_equal_approx(audio._reward.music_gain(), 1.0))
	assert(audio._notes.stream == null)
	assert(audio._dialogue_beep_player.stream == null)
	assert(audio._active_context.is_empty())
	assert(audio._active_music == -1)
	assert(is_zero_approx(audio._music_gain))
	assert(audio._last_sfx_msec.is_empty())
	await create_timer(0.15).timeout
	audio.free()
	await process_frame
	var native_review := NativeAudioReview.new()
	native_review._mark("mute_json_test")
	assert(native_review.timeline[0].volume_db == "-inf")
	assert(native_review.timeline[0].volume_linear == 0.0)
	var parsed_timeline: Variant = JSON.parse_string(JSON.stringify(native_review.timeline))
	assert(parsed_timeline is Array)
	assert(parsed_timeline[0].volume_db == "-inf")
	assert(parsed_timeline[0].volume_linear == 0.0)
	native_review.free()
	print("PASS: audio runtime checks")
	quit(0)
