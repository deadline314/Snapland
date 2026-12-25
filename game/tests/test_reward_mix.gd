extends SceneTree

const Director := preload("res://game/audio/audio_director.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
var failures: Array[String] = []


func _initialize() -> void:
	var audio := Director.new()
	root.add_child(audio)
	await process_frame
	audio.apply_settings({"master":0.75, "music":0.60, "sfx":0.8})
	audio.set_island_state("harbor", "noon")
	audio.play_context("harbor")
	await create_timer(Director.Ambience.FADE_SECONDS + 0.16).timeout
	var music := audio._music_players[audio._active_music]
	var waves := audio.ambience.bed_player().volume_linear
	var normal := music.volume_linear
	for n in 12:
		audio.play_gameplay_feedback("success" if n % 2 == 0 else "miss")
	_check(audio._reward.stream == null and is_equal_approx(music.volume_linear, normal), "a hit never ducks the next cue")
	audio.play_sfx("success")
	var phrase := audio._reward
	var envelope: Tween = phrase._shape
	_check(phrase.playing and phrase.max_polyphony == 1, "one result voice")
	audio.play_sfx("shutter")
	await create_timer(0.17).timeout
	_check(phrase.playing and audio.combat.active_voices() > 0, "shutter and reward can coexist")
	_check(is_equal_approx(music.volume_linear, normal * phrase.FLOOR), "music yields after attack")
	_check(is_equal_approx(audio.ambience.bed_player().volume_linear, waves), "waves retained")
	audio.play_sfx("quest_complete")
	_check(phrase._shape == envelope, "rapid alternate alias cannot restart a phrase")
	audio.set_paused(true)
	var elapsed := envelope.get_total_elapsed_time()
	await create_timer(0.12).timeout
	_check(phrase.stream_paused and is_equal_approx(elapsed, envelope.get_total_elapsed_time()), "pause keeps the envelope in place")
	audio.set_paused(false)
	audio.apply_settings({"sfx":0.25, "music":0.50})
	_check(is_equal_approx(music.volume_linear, 0.75 * 0.50 * lerpf(1.0, phrase.FLOOR, 0.5)), "adjustable during the phrase")
	audio.set_dialogue_active(true)
	audio.set_island_state("harbor", "night")
	await create_timer(2.56).timeout
	_check(phrase.stream == null and phrase._shape == null and phrase.music_gain() == 1.0, "released before the empty tail")
	var night := 0.75 * 0.5 * Director.ISLAND_MUSIC_PHASE_GAIN.night * Director.DIALOGUE_MUSIC_GAIN
	_check(is_equal_approx(music.volume_linear, night), "return follows current time and conversation")
	audio.play_sfx("quest_complete")
	audio.apply_settings({"sfx":0.0})
	_check(not phrase.playing and phrase.volume_linear == 0.0 and is_equal_approx(music.volume_linear, night), "SFX mute leaves music alone")
	audio.apply_settings({"sfx":0.75, "master":0.0})
	audio.play_sfx("success")
	_check(phrase.stream == null and phrase.volume_linear == 0.0 and music.volume_linear == 0.0, "muted results do not leave a pending chord")
	audio.apply_settings({"master":0.75})
	await create_timer(0.1).timeout
	audio.play_sfx("quest_complete")
	audio.play_context("game", "game-006")
	audio.set_music_suppressed(true)
	_check(phrase.stream == null, "retry cancels the old result")
	await create_timer(Director.FADE_SECONDS + 0.16).timeout
	audio.play_sfx("success")
	await create_timer(0.16).timeout
	_check(phrase.playing and audio._music_players[audio._active_music].volume_linear == 0.0, "a game with its own beat stays independent")
	audio.set_music_suppressed(false)
	phrase.cancel()
	audio.play_sfx("small_win")
	_check(audio.combat.active_voices() > 0 and phrase.stream == null, "a small step has its own short sound and leaves the melody alone")
	_check(audio.combat.active_voices() > 0 and not audio.rides._crowd.playing, "nobody cheers for a small step")
	audio.play_sfx("quest_complete")
	_check(phrase.playing and not audio.rides._crowd.playing, "a finished errand has the melody without a crowd")
	phrase.cancel()
	audio._last_sfx_msec.clear()
	audio.play_sfx("big_win")
	_check(phrase.playing and audio.rides._crowd.playing, "a new district has the melody and people cheering")
	var players := Release.capture(audio)
	audio.shutdown()
	_check(phrase.stream == null and phrase._shape == null and not audio.is_music_suppressed(), "shutdown resets the reward")
	audio.queue_free()
	await process_frame
	_check(await Release.wait_for_release(self, players), "release all playback")
	if failures.is_empty(): print("PASS: result phrase, ducking, pause, restart, muted and self-scored sessions")
	quit(int(not failures.is_empty()))


func _check(ok: bool, detail: String) -> void:
	if ok: return
	failures.append(detail)
	push_error(detail)
