extends SceneTree
## Districts, fights and ambience: every cue opens, stems share a clock, and the dials move them.
const Director := preload("res://game/audio/audio_director.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
const Routes := preload("res://game/core/region_routes.gd")
const Book := Director.Book
const Bed := Director.Ambience
var failures: Array[String] = []


func _initialize() -> void:
	_check_catalogue()
	var audio := Director.new()
	root.add_child(audio)
	await process_frame
	audio.apply_settings({"master_volume": 1.0, "music_volume": 1.0, "ambience_volume": 0.5})
	await _check_wear(audio)
	await _check_fight(audio)
	await _check_rounds(audio)
	await _check_ambience(audio)
	var players := Release.capture(audio)
	audio.shutdown()
	audio.queue_free()
	await process_frame
	_check(await Release.wait_for_release(self, players), "release all playback")
	if failures.is_empty(): print("PASS: district music, fight layers and ambience beds")
	quit(int(not failures.is_empty()))


func _check_catalogue() -> void:
	for region: String in Routes.ORDER:
		_check(Book.CUES.has(region) and Bed.PLACES.has(region), "%s has music and a bed" % region)
	for cue: String in Book.CUES:
		var began := Time.get_ticks_usec()
		var stream := Book.open(cue)
		var opened := Time.get_ticks_usec() - began
		_check(stream != null, "%s opens" % cue)
		if opened > 60000: print("NOTE: %s took %.1f ms to open" % [cue, opened / 1000.0])
		var length := 0.0
		for path in Book.paths(cue):
			var loop := Book.open_loop(path)
			_check(length == 0.0 or is_equal_approx(length, loop.get_length()), "%s stems share one length" % cue)
			length = loop.get_length()
		_check(length > 40.0, "%s is not a short jingle" % cue)
	for place: String in Bed.PLACES:
		_check(ResourceLoader.exists(Bed.ROOT + place + ".ogg"), "%s bed exists" % place)
		var rule: Dictionary = Bed.PLACES[place]
		_check(float(rule.gap[0]) >= 10.0 and float(rule.gap[1]) > float(rule.gap[0]), "%s leaves room between distant sounds" % place)
		for spot: String in rule.spots + rule.get("worn", []):
			_check(ResourceLoader.exists("%sspots/%s.ogg" % [Bed.ROOT, spot]), "%s exists" % spot)
	_check(Book.round_cue("game-006") == "shift" and Book.round_cue("game-013") == "harbor" and Book.round_cue("game-128") == "theatre" and Book.round_cue("nonsense") == "shift", "rounds belong to their district")
	# Crossing the line never leaves a hole: the two recordings overlap.
	var stems: Array = Book.CUES.welcome.stems
	for step in 11:
		var heard := pow(Book.stem_gain(stems[0], step / 10.0), 2.0) + pow(Book.stem_gain(stems[1], step / 10.0), 2.0)
		_check(heard > 0.9 and heard < 1.7, "welcome stays present at wear %.1f" % (step / 10.0))


func _check_wear(audio: Director) -> void:
	audio.set_island_state("welcome", "noon")
	audio.hear_from(Vector3.ZERO)
	audio.play_context("welcome")
	var stack := audio._music_players[audio._active_music].stream as AudioStreamSynchronized
	_check(stack != null and stack.stream_count == 2, "welcome carries its worn recording")
	_check(is_zero_approx(stack.get_sync_stream_volume(0)) and stack.get_sync_stream_volume(1) <= Book.SILENT_DB, "swept ground plays clean")
	audio.hear_from(Vector3(200.0, 0.0, 0.0))
	await create_timer(1.8).timeout
	_check(is_zero_approx(stack.get_sync_stream_volume(1)) and stack.get_sync_stream_volume(0) <= Book.SILENT_DB, "past the line only the worn recording is left")
	_check(is_equal_approx(audio.ambience.wear, 1.0), "the bed knows the ground is worn")


func _check_fight(audio: Director) -> void:
	audio.play_context("harbor")
	audio.set_fight(0.0)
	_check(audio._active_context == "combat", "a fight takes the music")
	var player := audio._music_players[audio._active_music]
	var stack := player.stream as AudioStreamSynchronized
	_check(stack.stream_count == 3 and is_zero_approx(stack.get_sync_stream_volume(0)) and stack.get_sync_stream_volume(1) <= Book.SILENT_DB, "it opens with the pulse alone")
	audio.set_fight(2.0)
	await create_timer(1.2).timeout
	_check(player.stream == stack and audio._active_context == "combat", "heat never restarts the score")
	_check(is_zero_approx(stack.get_sync_stream_volume(1)) and is_zero_approx(stack.get_sync_stream_volume(2)), "a losing fight has every layer")
	audio.set_fight(1.0, true)
	_check(audio._active_context == "boss", "a boss has its own score")
	audio.set_dialogue_active(true)
	audio.set_dialogue_active(false)
	audio.end_fight()
	_check(audio._active_context == "harbor" and is_zero_approx(audio._heat), "the harbor gets its music back")
	audio.end_fight()
	_check(audio._active_context == "harbor", "ending twice is harmless")


func _check_rounds(audio: Director) -> void:
	audio.play_context("candy")
	var candy := audio._music_players[audio._active_music].stream
	audio.play_context("game", "game-030")
	_check(audio._active_context == "game" and audio._music_players[audio._active_music].stream == candy, "a candy round keeps the candy line running")
	_check(audio.is_playing_round(), "the round still counts as a round")
	audio.play_context("game", "game-004")
	_check(audio._active_context == "game:game-004", "a profiled round brings its own bed")
	audio.play_context("candy")
	await create_timer(Director.FADE_SECONDS + 0.1).timeout
	_check(audio._music_players[1 - audio._active_music].stream == null, "the finished bed is let go")


func _check_ambience(audio: Director) -> void:
	audio.set_island_state("hotel", "night")
	var bed := audio.ambience
	await create_timer(Bed.FADE_SECONDS + 0.3).timeout
	_check(bed.place == "hotel" and is_equal_approx(bed.bed_player().volume_linear, 0.5), "the night bed is at the player's setting")
	_check(bed._beds[1 - bed._front].stream == null, "the last place is let go")
	bed._wait = 0.0
	await create_timer(0.1).timeout
	_check(bed._spot.playing, "something sounds far off")
	bed._spot.stop()
	audio.set_dialogue_active(true)
	bed._wait = 0.0
	await create_timer(0.5).timeout
	_check(not bed._spot.playing, "announcements wait for a conversation to finish")
	_check(bed.bed_player().volume_linear < 0.4, "the place steps back under speech")
	audio.set_dialogue_active(false)
	audio.apply_settings({"ambience_volume": 0.0})
	_check(bed.bed_player().volume_linear == 0.0 and not bed.is_audible(), "the setting silences the place")
	_check(audio._music_players[audio._active_music].volume_linear > 0.0, "and leaves the music alone")
	audio.set_paused(true)
	_check(bed.bed_player().stream_paused, "pause holds the bed")
	audio.set_paused(false)


func _check(ok: bool, detail: String) -> void:
	if ok: return
	failures.append(detail)
	push_error(detail)
