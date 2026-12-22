extends Node

const DIALOGUE_PANEL_PATH := "res://game/ui/dialogue_panel.gd"
const AudioDirectorScript := preload("res://game/audio/audio_director.gd")
const MainScene := preload("res://game/main.tscn")

var _panel: Variant
var _audio: Node
var _main: Node
var _finished := false


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set SNAPLAND_SAVE_PATH to an isolated test profile before island dialogue tests.")
		get_tree().quit(1)
		return
	var dialogue_panel_script := load(DIALOGUE_PANEL_PATH) as Script
	if dialogue_panel_script == null:
		push_error("FAIL: the reusable island dialogue panel is missing")
		get_tree().quit(1)
		return
	_panel = dialogue_panel_script.new()
	_audio = AudioDirectorScript.new()
	add_child(_panel)
	add_child(_audio)
	await get_tree().process_frame
	_check_faces(dialogue_panel_script.Bust)
	_panel.finished.connect(func(): _finished = true)
	_panel.advance_requested.connect(_advance_test_line)
	_panel.show_line("票票", "職稱被刮掉了，只剩一個『班』字。", 0)
	assert(_panel.visible and _panel.speaker_label.text == "票票", "the dialogue panel shows the current speaker")
	assert(_panel.text_label.text == "職稱被刮掉了，只剩一個『班』字。", "the dialogue panel keeps the complete subtitle visible to assistive readers")
	assert(_panel.text_label.visible_characters == 0, "the dialogue line starts with typewriter reveal")
	assert(_panel.advance_button.text == _panel.ADVANCE_REVEAL_TEXT and _panel.is_revealing(), "while text is revealing the one advance control offers to show the whole line")
	_panel.reveal_all()
	assert(_panel.text_label.visible_characters == -1, "the first advance reveals the full line")
	assert(_panel.advance_button.text == _panel.ADVANCE_NEXT_TEXT and not _panel.is_revealing(), "a fully shown line offers the next line")
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_panel.fit(screen, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var note := _panel.find_child("DialoguePlaque", true, false) as Control
	var bust := _panel.find_child("DialoguePortrait", true, false) as Control
	assert(note.size.x <= screen.x * 0.7, "the note never spans the whole screen")
	assert(bust.size.x > 96.0 and bust.size.y >= 150.0, "the bust is larger than the old thumbnail")
	assert(_panel.side == "left" and bust.get_global_rect().position.x < note.get_global_rect().position.x, "a host's note docks left with the bust beside it")
	_panel.show_line("主角", "好。", 1)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(_panel.side == "right" and bust.get_global_rect().position.x > note.get_global_rect().position.x, "the walker answers from the right")
	assert(get_viewport().get_visible_rect().encloses(note.get_global_rect()) and get_viewport().get_visible_rect().encloses(bust.get_global_rect()), "the docked note and bust stay on screen")
	_panel.show_line("票票", "員工證拿正，這台掃描機比我還老，你急也沒用。", 1, false, "right")
	assert(_panel.side == "right", "a caller can dock the note to the speaker's side")
	var bobbed := false
	for frame in 12:
		_panel.text_label.visible_characters = mini(frame + 1, 4)
		# Stepped by hand: a fast headless run finishes twelve frames within one beat.
		_panel._process(0.03)
		bobbed = bobbed or _panel._bust.bob != 0.0
	assert(bobbed, "the bust bobs while its line is spoken")
	_panel.reduced_motion = true
	_panel.text_label.visible_characters = 1
	await get_tree().process_frame
	assert(_panel._bust.bob == 0.0, "reduced motion keeps the bust still")
	_panel.reduced_motion = false
	_panel.show_line("票票", "最後一句。", 2, true)
	_panel.text_label.visible_characters = _panel.text_label.text.length()
	await get_tree().process_frame
	assert(_panel.advance_button.text == _panel.ADVANCE_LAST_TEXT, "a naturally finished last line offers to finish the conversation")
	_panel.show_line("票票", "職稱被刮掉了，只剩一個『班』字。", 0)
	_panel.reveal_all()
	_panel.advance_button.pressed.emit()
	assert(_panel.speaker_label.text == "小角", "the advance button proceeds to the next speaker")
	_panel.cancel_button.pressed.emit()
	assert(_finished and not _panel.visible, "the cancel button safely finishes and hides dialogue")

	_audio.apply_settings({"master_volume": 1.0, "sfx_volume": 0.0})
	assert(not _audio.play_dialogue_beep("票票", "你"), "dialogue beeps respect zero SFX volume")
	_audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0})
	assert(not _audio.play_dialogue_beep("票票", "，"), "punctuation never triggers a dialogue beep")
	for quiet_glyph in ["「", "」", "（", "…", "—", "　", " ", "!", "・"]:
		assert(not _audio.play_dialogue_beep("票票", quiet_glyph), "quotes, brackets, spaces and marks stay silent: %s" % quiet_glyph)
	assert(_audio.play_dialogue_beep("票票", "你"), "a spoken character triggers the synthesized dialogue beep")
	assert(not _audio.play_dialogue_beep("小角", "好"), "rapid reveal characters are bounded by the shared beep interval")
	assert(_audio.play_dialogue_beep("阿浪", "好", 1000), "a caller-supplied game clock can start a beep")
	assert(not _audio.play_dialogue_beep("阿浪", "好", 1020), "beeps 20 ms apart on the game clock are merged")
	assert(_audio.play_dialogue_beep("阿浪", "好", 1060), "the next beep follows the speaker's own game-time interval")
	await get_tree().create_timer(0.1).timeout
	assert(_audio._dialogue_beep_streams["票票"].data != _audio._dialogue_beep_streams["小角"].data, "each actor uses a distinct synthesized pitch")
	assert(_audio.Voices.CAST["票票"].gap != _audio.Voices.CAST["小角"].gap, "each actor has a distinct but bounded beep cadence")
	assert(_audio._dialogue_beep_streams.size() == 9)
	assert(_audio._dialogue_beep_player.max_polyphony == 1)
	for actor: String in _audio._dialogue_beep_streams:
		var voice: AudioStreamWAV = _audio._dialogue_beep_streams[actor]
		var pcm := voice.data
		assert(voice.get_length() * 1000 < _audio.Voices.CAST[actor].gap)
		assert(pcm.decode_s16(0) == 0 and pcm.decode_s16(pcm.size() - 2) == 0)
		var peak := 0
		for index in range(0, pcm.size(), 2):
			peak = maxi(peak, absi(pcm.decode_s16(index)))
		assert(peak > 7000 and peak < 12000, "tone stays audible without saturating")
		assert(_audio.play_dialogue_beep(actor, "字", 2000 + _audio.dialogue_beeps_started() * 100))
		assert(_audio._dialogue_beep_player.stream == voice, "reuse a single precomputed stream per speaker")
	await get_tree().create_timer(0.1).timeout
	_audio.set_dialogue_active(true)
	var signatures: Array[int] = []
	for actor: String in ["主角","票票","阿浪","小角","糖姨","露露","幕幕","怪盜","團長"]:
		assert(_audio.play_dialogue_phrase(actor, "台詞"))
		var phrase: AudioStreamWAV = _audio._dialogue_beep_player.stream
		assert(phrase.get_length() < 0.38 and phrase.get_length() > 0.18, "short voice with room for a click")
		assert(phrase.data.decode_s16(0) == 0 and phrase.data.decode_s16(phrase.data.size() - 2) == 0)
		assert(not signatures.has(hash(phrase.data)), "each speaker has their own phrase")
		signatures.append(hash(phrase.data))
		assert(_audio.play_dialogue_phrase(actor, "下一句") and _audio._dialogue_beep_player.stream == phrase, "one cached phrase")
	assert(not _audio.play_dialogue_phrase("旁白","劇場") and _audio._dialogue_beep_player.stream == null)
	assert(not _audio.play_dialogue_phrase("幕幕","…！　"))
	assert(_audio.play_dialogue_phrase("露露","快門"))
	_audio.apply_settings({"sfx_volume":0.0})
	assert(_audio._dialogue_beep_player.stream == null and not _audio.play_dialogue_phrase("糖姨","點心"))
	_audio.apply_settings({"sfx_volume":1.0})
	_audio.set_paused(true)
	assert(not _audio.play_dialogue_phrase("露露","合照"))
	_audio.set_paused(false)
	_audio.set_dialogue_active(false)
	assert(not _audio.play_dialogue_phrase("露露","合照"))
	_audio.shutdown()
	assert(_audio._dialogue_phrases.is_empty())
	await get_tree().create_timer(0.15).timeout
	_panel.queue_free()
	_audio.queue_free()
	await get_tree().process_frame
	Progress.reset_progress()
	Progress.prologue_seen = true # This fixture exercises the original arrival.
	Progress.intro_seen = false
	Progress.save_progress()
	_main = MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(3)
	assert(_main.modal_kind == "dialogue" and _main.world.blocked, "first arrival starts a world-pausing dialogue")
	_main._next_dialogue()
	assert(_main.dialogue_label.visible_characters == -1, "first advance reveals the current line without skipping it")
	_main._next_dialogue()
	assert(_main.dialogue_index == 1, "second advance moves to the next subtitle")
	_main._finish_dialogue()
	assert(_main.modal_kind == "" and not _main.world.blocked and Progress.intro_seen, "cancel completes arrival progress and unblocks the park")
	_main._interact("quest-001", "小角")
	assert(_main.dialogue_panel.speaker_label.text == "小角", "mascot interaction routes through regular dialogue")
	_main._finish_dialogue()
	assert(_main.modal_kind == "quest" and int(Progress.quests.get("quest-001", 0)) == 1, "mascot dialogue preserves the existing mission interaction event")
	_main._close()
	_main._interact("quest-001", "小角")
	_main._cancel_dialogue()
	assert(_main.modal_kind == "" and int(Progress.quests.get("quest-001", 0)) == 1 and not Progress.photos.has("photo-welcome-quest-1"), "cancelling an actor conversation records the encounter without opening a quest or awarding a photo")
	_main._interact("quest-001", "小角")
	_main._finish_dialogue()
	assert(_main.modal_kind == "quest", "natural actor conversation completion still opens the existing quest")
	_main._close()
	_main._interact("quest-002", "阿浪")
	assert(_main.dialogue_panel.speaker_label.text == "阿浪", "announcer interaction routes through regular dialogue")
	_main._finish_dialogue()
	assert(_main.modal_kind == "quest" and int(Progress.quests.get("quest-002", 0)) == 1, "announcer dialogue preserves the existing mission interaction event")
	_main._close()
	_main._interact("guide","票票")
	for window_size in [Vector2i(1280,720),Vector2i(800,450)]:
		get_tree().root.content_scale_size=Vector2i(1280,720)
		get_tree().root.size=window_size
		await _frames(4)
		var bounds := get_tree().root.get_visible_rect()
		var plaque := _main.dialogue_panel.find_child("DialoguePlaque",true,false) as Control
		assert(bounds.encloses(plaque.get_global_rect()),"whole dialogue card stays within the viewport")
		assert(bounds.encloses(_main.dialogue_label.get_global_rect()),"subtitle is not clipped below the screen")
		assert(bounds.encloses(_main.dialogue_panel.advance_button.get_global_rect()),"dialogue next button remains visible")
	_main.audio.shutdown()
	await get_tree().create_timer(0.15).timeout
	_main.queue_free()
	await get_tree().process_frame
	print("PASS: island dialogue panel and bounded, speaker-pitched beep")
	get_tree().quit(0)


## The painted cast change face with the line; a mood nobody painted shows the plain one.
func _check_faces(bust_class: Variant) -> void:
	for who: String in ["票票", "小角", "阿浪", "糖姨", "露露", "幕幕"]:
		var faces: Array = ["neutral", "sharp", "crack"].map(func(mood: String) -> Texture2D: return bust_class._photo(who, mood))
		assert(not faces.has(null) and faces[0] != faces[1] and faces[1] != faces[2] and faces[0] != faces[2], who + " has three different faces")
		assert(bust_class._photo(who, "unpainted") == faces[0], who + " falls back to the plain face")
	assert(bust_class._photo("風帆修繕所", "neutral") == null, "a signboard has no face")
	var bust: Control = bust_class.new()
	for pose: Array in [["idle", "neutral"], ["interact", "sharp"], ["sweat", "crack"], ["greet", "neutral"]]:
		bust.show_speaker("票票", pose[0])
		assert(bust.painted and bust.texture == bust_class._photo("票票", pose[1]), "a %s line shows the %s face" % pose)
	bust.show_speaker("主角", "crack")
	assert(not bust.painted and bust.texture != null, "a drawn figure keeps its own worried frame")
	bust.free()


func _advance_test_line() -> void:
	if _panel.text_label.visible_characters != -1 and _panel.text_label.visible_characters < _panel.text_label.text.length():
		_panel.reveal_all()
	else:
		_panel.show_line("小角", "少騙我了，那扇門七年沒有理過我。", 1)


func _frames(count: int) -> void:
	for _index in count:
		await get_tree().process_frame
