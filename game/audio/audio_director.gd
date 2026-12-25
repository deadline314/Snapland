extends Node

const Book = preload("res://game/audio/music_book.gd")
const Ambience = preload("res://game/audio/ambience_bed.gd")
const RideBed = preload("res://game/audio/ride_bed.gd")
const CrowdBed = preload("res://game/audio/crowd_bed.gd")
const WORN_GROUND_SETTING := "shader_globals/snapland_upkeep"
## Which bell and how much faster, for each note above the four recorded ones.
const HIGH_BELLS := [[1, 2.0], [2, 2.0], [3, 2.0], [1, 4.0]]
const REWARD_PATH := "res://assets/audio/quest_complete.wav"
## Words the rest of the game already uses, and the sound each one means now.
const SFX_ALIASES := {
	"ui_click": "ui_confirm",
	"interact": "ui_confirm",
	"tap": "ui_confirm",
	"soft_error": "ui_deny",
	"photo_shutter": "photo_snap",
	"shutter": "photo_snap",
	"hit": "hit_light",
	"miss": "game_miss",
	"success": "quest_complete",
}
## Feedback for games that have no sound set of their own.
const SHARED_FEEDBACK := {"interact": "game_touch", "success": "game_score", "miss": "game_miss"}
const Sounds = preload("res://game/audio/combat_audio.gd")
const Bank = preload("res://game/audio/sound_bank.gd")
const UiSounds = preload("res://game/audio/ui_sounds.gd")
## Per-game music and feedback sounds. Missing or invalid entries fall back to the shared game set.
const GAME_AUDIO_PROFILES_PATH := "res://game/data/game_audio.json"
const GAME_AUDIO_FEEDBACK_KINDS := ["interact", "success", "miss"]
const GAME_AUDIO_ROOT := "res://assets/audio/"
const FADE_SECONDS := Book.FADE_SECONDS
const ISLAND_MUSIC_PHASE_GAIN := {"dawn": 0.9, "noon": 1.0, "dusk": 0.84, "night": 0.66}
## The park itself gets louder as the music and the visitors leave.
const AMBIENCE_PHASE_GAIN := {"dawn": 0.86, "noon": 0.76, "dusk": 0.9, "night": 1.0}
const FIGHT_AMBIENCE_GAIN := 0.45
const DIALOGUE_MUSIC_GAIN := 0.56
const DIALOGUE_AMBIENCE_GAIN := 0.62
const DIALOGUE_ATTACK_SECONDS := 0.1
const SFX_REPEAT_GATE_MSEC := 40
const SILENCE_DB := -INF
const DEFAULT_SETTINGS := {"master": 1.0, "music": 0.8, "sfx": 0.9, "ambience": 0.7}
const Voices = preload("res://game/audio/cast_voices.gd")
const DIALOGUE_PUNCTUATION := "，。！？；：、…—,.!?;:·「」『』（）()《》〈〉“”‘’\"'～~・　"
const SETTING_KEYS := {
	"master": "master_volume",
	"music": "music_volume",
	"sfx": "sfx_volume",
	"ambience": "ambience_volume",
}

var _music_players: Array[AudioStreamPlayer] = []
## Bed and distant sounds of the district the player stands in.
var ambience: Ambience
## The nearest ride; the park feeds it through hear_ride().
var rides: RideBed
## The people around the player; fed through hear_crowd().
var crowd: CrowdBed
var _sfx: AudioStreamPlayer
## Pooled melee, camera and terminal voices. Combat scenes reach it with CombatAudio.of(self).
var combat: Sounds
var _duck_tween: Tween
var _duck_gain := 1.0
const Reward = preload("res://game/audio/reward_phrase.gd")
var _reward: Reward
var _notes: AudioStreamPlayer
var _chimes := preload("res://game/audio/arcade_chimes.gd").new()
var _note_streams: Array[AudioStreamWAV] = []
var _dialogue_beep_player: AudioStreamPlayer
var _dialogue_beep_streams: Dictionary = {}
var _dialogue_phrases: Dictionary = {}
var _speaking_phrase := false
var _last_dialogue_beep_msec := -100000
var _dialogue_beeps_started := 0
var _active_music := -1
var _active_context := ""
var _active_cue := ""
## Per music player: which cue it plays and where that cue's dial stands.
var _decks: Array[Dictionary] = [{}, {}]
var _fight := ""
var _heat := 0.0
var _place_context := ""
var _worn_ground := Vector4(0.0, 0.0, 1.0e9, 2.0e9)
var _settings := DEFAULT_SETTINGS.duplicate(true)
var _fade_tween: Tween
var _fade_tween_paused := false
var _music_gain := 1.0
var _music_player_gains: Array[float] = [0.0, 0.0]
var _music_scene_gain := 1.0
var _island_area := ""
var _time_phase := ""
var _dialogue_active := false
var _paused := false
var _last_sfx_msec: Dictionary = {}
var _game_profiles: Dictionary = {}
var _active_game_profile: Dictionary = {}
var _scene_tween: Tween
var _scene_tween_paused := false
## True while a minigame plays its own beat-locked track (see set_music_suppressed).
var _music_suppressed := false

func _ready() -> void:
	if _music_players.is_empty():
		for index in 2:
			var player := AudioStreamPlayer.new()
			player.name = "MusicPlayer%d" % index
			add_child(player)
			_music_players.append(player)
	if not is_instance_valid(ambience):
		ambience = Ambience.new()
		ambience.name = "AmbienceBed"
		add_child(ambience)
	if not is_instance_valid(rides):
		rides = RideBed.new()
		rides.name = "RideBed"
		add_child(rides)
		rides.presence_changed.connect(_set_active_music_volume)
	if not is_instance_valid(crowd):
		crowd = CrowdBed.new()
		crowd.name = "CrowdBed"
		add_child(crowd)
	_worn_ground = ProjectSettings.get_setting(WORN_GROUND_SETTING, {}).get("value", _worn_ground)
	if not is_instance_valid(_sfx):
		_sfx = AudioStreamPlayer.new()
		_sfx.name = "SFXPlayer"
		_sfx.max_polyphony = 4
		add_child(_sfx)
	if not is_instance_valid(combat):
		combat = Sounds.new()
		combat.name = "CombatAudio"
		add_child(combat)
		combat.duck_requested.connect(duck_music)
		var buttons := UiSounds.new()
		buttons.name = "UiSounds"
		buttons.director = self
		add_child(buttons)
	if not is_instance_valid(_reward):
		_reward = Reward.new()
		add_child(_reward)
		_reward.level_changed.connect(_set_active_music_volume)
	if not is_instance_valid(_notes):
		_notes = AudioStreamPlayer.new()
		_notes.max_polyphony = 4
		add_child(_notes)
	_chimes.setup(self)
	if not is_instance_valid(_dialogue_beep_player):
		_dialogue_beep_player = AudioStreamPlayer.new()
		_dialogue_beep_player.name = "DialogueBeepPlayer"
		# Several reveal events can land in one large mixer block. Coalesce them
		# instead of summing identical attacks on high-latency devices.
		_dialogue_beep_player.max_polyphony = 1
		add_child(_dialogue_beep_player)
	_dialogue_beep_streams.clear()
	_dialogue_phrases.clear()
	for speaker: String in Voices.CAST:
		_dialogue_beep_streams[speaker] = Voices.syllable(speaker)
	_note_streams.clear()
	for index in range(4):
		var note_path := "res://assets/audio/note_%d.wav" % index
		var note_stream: AudioStreamWAV
		if ResourceLoader.exists(note_path):
			note_stream = load(note_path) as AudioStreamWAV
		if note_stream == null:
			push_warning("Unable to load note stream at %s" % note_path)
		_note_streams.append(note_stream)
	_game_profiles = load_game_profiles(GAME_AUDIO_PROFILES_PATH)
	apply_settings(_settings)

## Reads and validates per-game audio routes; any malformed entry is dropped with a warning
## so a bad data edit can never stop a game from starting.
static func load_game_profiles(path: String) -> Dictionary:
	var profiles := {}
	if not FileAccess.file_exists(path):
		push_warning("Game audio profiles are missing at %s; using the shared game sounds" % path)
		return profiles
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or not (parsed.get("games") is Dictionary):
		push_warning("Game audio profiles at %s are malformed; using the shared game sounds" % path)
		return profiles
	for game_id: Variant in parsed.games:
		var entry: Variant = parsed.games[game_id]
		if not (entry is Dictionary):
			push_warning("Game audio profile %s is not an object" % str(game_id))
			continue
		var profile := {"music": "", "sfx": {}}
		var music := str(entry.get("music", ""))
		if not music.is_empty():
			if music.begins_with(GAME_AUDIO_ROOT) and music.get_extension() == "ogg":
				profile.music = music
			else:
				push_warning("Game audio profile %s has an invalid music path: %s" % [str(game_id), music])
		var sfx: Variant = entry.get("sfx", {})
		if sfx is Dictionary:
			for kind: Variant in sfx:
				var sfx_path := str(sfx[kind])
				if str(kind) in GAME_AUDIO_FEEDBACK_KINDS and sfx_path.begins_with(GAME_AUDIO_ROOT) and sfx_path.get_extension() == "wav":
					profile.sfx[str(kind)] = sfx_path
				else:
					push_warning("Game audio profile %s has an invalid %s sound: %s" % [str(game_id), str(kind), sfx_path])
		profiles[str(game_id)] = profile
	return profiles

func game_profile(game_id: String) -> Dictionary:
	return _game_profiles.get(game_id, {}).duplicate(true)

func active_game_profile_id() -> String:
	return str(_active_game_profile.get("id", ""))

func _exit_tree() -> void:
	shutdown()

func shutdown() -> void:
	_chimes.shutdown()
	if combat: combat.shutdown()
	if _duck_tween and _duck_tween.is_valid(): _duck_tween.kill()
	_duck_gain = 1.0
	if _reward: _reward.cancel()
	_music_suppressed = false
	if _fade_tween and _fade_tween.is_valid(): _fade_tween.kill()
	if _scene_tween and _scene_tween.is_valid(): _scene_tween.kill()
	for player in _music_players:
		player.stop()
		player.stream = null
	if ambience: ambience.shutdown()
	if rides: rides.shutdown()
	if crowd: crowd.shutdown()
	if _sfx:
		_sfx.stop()
		_sfx.stream = null
	if _notes:
		_notes.stop()
		_notes.stream = null
	if _dialogue_beep_player:
		_dialogue_beep_player.stop()
		_dialogue_beep_player.stream = null
	_dialogue_beep_streams.clear()
	_dialogue_phrases.clear()
	_note_streams.clear()
	_active_context = ""
	_active_cue = ""
	_decks = [{}, {}]
	_fight = ""
	_place_context = ""
	_active_music = -1
	_music_gain = 0.0
	_music_player_gains = [0.0, 0.0]
	_music_scene_gain = 1.0
	_island_area = ""
	_time_phase = ""
	_dialogue_active = false
	_speaking_phrase = false
	_scene_tween_paused = false
	_last_sfx_msec.clear()
	_active_game_profile = {}
	_last_dialogue_beep_msec = -100000
	_dialogue_beeps_started = 0
	_paused = false

## A district id, "menu", "game", "combat" or "boss". For "game", `game_id` picks that
## game's own bed and feedback set; without one the round keeps its district's music.
func play_context(name: String, game_id: String = "") -> void:
	if name != "game" and not Book.CUES.has(name):
		push_warning("Unknown audio context: %s" % name)
		return
	var cue := name
	var context_key := name
	set_round_pace(1.0)
	if name != "game" or game_id != active_game_profile_id():
		_chimes.stop()
	if name == "game":
		var profile: Dictionary = _game_profiles.get(game_id, {})
		_active_game_profile = {"id": game_id, "sfx": profile.get("sfx", {})}
		cue = Book.round_cue(game_id)
		var bed := str(profile.get("music", ""))
		if not bed.is_empty() and ResourceLoader.exists(bed):
			cue = bed
			context_key = "game:" + game_id
		elif not bed.is_empty():
			push_warning("Game music for %s is missing at %s; using the district music" % [game_id, bed])
	else:
		_active_game_profile = {}
	if name in ["combat", "boss"]: _fight = name
	else:
		_fight = ""
		if name != "game": _place_context = name
	if cue == _active_cue and _active_music >= 0 and _music_players[_active_music].stream != null:
		if name == "game" and context_key != _active_context and _reward: _reward.cancel()
		_active_context = context_key
		_retarget_scene_gains()
		return
	var incoming_stream := Book.open_loop(cue) if cue.begins_with(GAME_AUDIO_ROOT) else Book.open(cue)
	if incoming_stream == null: return
	if name == "game" and _reward: _reward.cancel()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween_paused = false
	var target := 0 if _active_music != 0 else 1
	if _active_music < 0:
		target = 0
	var source := _active_music
	var incoming := _music_players[target]
	incoming.stop()
	incoming.stream = incoming_stream
	incoming.volume_db = SILENCE_DB
	_music_player_gains[target] = 0.0
	_decks[target] = {"cue": cue, "dial": _dial_of(cue)}
	_set_stems(target)
	incoming.play()
	incoming.stream_paused = _paused
	_active_music = target
	_active_context = context_key
	_active_cue = cue
	_music_gain = 0.0
	var seconds := Book.fade(cue)
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_method(_set_music_player_gain.bind(target), 0.0, 1.0, seconds)
	if source >= 0:
		_fade_tween.tween_method(_set_music_player_gain.bind(source), _music_player_gains[source], 0.0, seconds)
		_fade_tween.chain().tween_callback(_stop_music_player.bind(source))
	if _paused:
		_fade_tween.pause()
		_fade_tween_paused = true
	_retarget_scene_gains()

## Fight music in layers: 0 someone is in the room, 1 blows are traded, 2 it could be lost.
## `boss` picks the other score. Call it as often as you like; the layers move smoothly.
func set_fight(heat: float, boss := false) -> void:
	_heat = clampf(heat, 0.0, 2.0)
	var wanted := "boss" if boss else "combat"
	if _fight != wanted: play_context(wanted)

## Hands the music back to wherever the player stands.
func end_fight() -> void:
	if _fight.is_empty(): return
	_heat = 0.0
	play_context(_place_context if not _place_context.is_empty() else "welcome")

## Where the walker is; cheap enough to call every frame. The welcome music and its
## announcements break down on the same line as the paint does.
func hear_from(position: Vector3) -> void:
	var away := Vector2(position.x, position.z).distance_to(Vector2(_worn_ground.x, _worn_ground.y))
	ambience.wear = smoothstep(_worn_ground.z, _worn_ground.w, away)

func _dial_of(cue: String) -> float:
	match cue:
		"welcome": return ambience.wear
		"combat", "boss": return _heat
	return 0.0

func _process(delta: float) -> void:
	if _paused: return
	for index in _decks.size():
		var deck := _decks[index]
		if deck.is_empty() or not _music_players[index].stream is AudioStreamSynchronized: continue
		var wanted := _dial_of(deck.cue)
		if is_equal_approx(deck.dial, wanted): continue
		var rule: Dictionary = Book.CUES[deck.cue]
		deck.dial = move_toward(deck.dial, wanted, delta * float(rule.rise if wanted > deck.dial else rule.fall))
		_set_stems(index)

func _set_stems(index: int) -> void:
	var stack := _music_players[index].stream as AudioStreamSynchronized
	if stack == null: return
	var stems: Array = Book.CUES[_decks[index].cue].stems
	for stem in stems.size():
		stack.set_sync_stream_volume(stem, maxf(linear_to_db(Book.stem_gain(stems[stem], _decks[index].dial)), Book.SILENT_DB))

func set_island_state(area: String, phase: String) -> void:
	var safe_area := area if Ambience.PLACES.has(area) else "welcome"
	var safe_phase := phase if ISLAND_MUSIC_PHASE_GAIN.has(phase) else "noon"
	if safe_area != area:
		push_warning("Unknown audio area '%s'; using the welcome mix" % area)
	if safe_phase != phase:
		push_warning("Unknown audio phase '%s'; using noon mix" % phase)
	if safe_area == _island_area and safe_phase == _time_phase:
		return
	_island_area = safe_area
	_time_phase = safe_phase
	ambience.go_to(safe_area)
	_retarget_scene_gains()

func set_dialogue_active(active: bool) -> void:
	if _dialogue_active == active:
		return
	_dialogue_active = active
	if not active: stop_dialogue_phrase()
	_retarget_scene_gains(DIALOGUE_ATTACK_SECONDS if active else FADE_SECONDS)

## A minigame with its own beat-locked music (彩帶打卡) asks the shared track to
## fade out so two tempos never play at once; false restores the normal mix.
func set_music_suppressed(suppressed: bool) -> void:
	if _music_suppressed == suppressed:
		return
	_music_suppressed = suppressed
	_retarget_scene_gains()

func is_music_suppressed() -> bool:
	return _music_suppressed

func is_dialogue_active() -> bool:
	return _dialogue_active

func _retarget_scene_gains(music_seconds := FADE_SECONDS) -> void:
	if _scene_tween and _scene_tween.is_valid():
		_scene_tween.kill()
	_scene_tween_paused = false
	var music_target := float(ISLAND_MUSIC_PHASE_GAIN.get(_time_phase, 1.0)) * (DIALOGUE_MUSIC_GAIN if _dialogue_active else 1.0) * (0.0 if _music_suppressed else 1.0)
	ambience.set_scene(_ambience_presence(), _dialogue_active)
	rides.hushed = _dialogue_active
	crowd.hushed = _dialogue_active
	_scene_tween = create_tween().set_parallel(true)
	_scene_tween.tween_method(_set_music_scene_gain, _music_scene_gain, music_target, music_seconds)
	if _paused:
		_scene_tween.pause()
		_scene_tween_paused = true

func _set_music_scene_gain(value: float) -> void:
	_music_scene_gain = clampf(value, 0.0, 1.0)
	_set_active_music_volume()

## The music leans the way the round does: slower, faster, never far off its key.
func set_round_pace(pace: float) -> void:
	for player in _music_players: player.pitch_scale = clampf(1.0 + (pace - 1.0) * 0.45, 0.92, 1.24)

## The closest ride and how close it is; silent inside a minigame or a fight.
func hear_ride(sound: String, level: float, power: float) -> void:
	if rides and _fight.is_empty() and _ambience_presence() > 0.0: rides.hear(sound, level, power)

## How many people are about, 0..1.
func hear_crowd(amount: float) -> void:
	if crowd and _fight.is_empty() and _ambience_presence() > 0.0: crowd.hear(amount)

## A minigame owns its own room; a fight pushes the park back without leaving it.
func _ambience_presence() -> float:
	if _active_context.is_empty() or _active_context.begins_with("game"): return 0.0
	var level := float(AMBIENCE_PHASE_GAIN.get(_time_phase, AMBIENCE_PHASE_GAIN.noon))
	if not _fight.is_empty(): level *= FIGHT_AMBIENCE_GAIN
	return level * (DIALOGUE_AMBIENCE_GAIN if _dialogue_active else 1.0)

## `name` is an alias above or any id in sound_bank.gd. Good news comes in three
## sizes: small_win for a step, quest_complete for a thing done, and big_win, the
## same melody with people cheering, for a new district or somebody coming back.
func play_sfx(name: String) -> void:
	var id: String = SFX_ALIASES.get(name, name)
	if id == "quest_complete":
		_play_sfx_path(id, REWARD_PATH)
	elif id == "big_win":
		_play_sfx_path("quest_complete", REWARD_PATH)
		if rides and _settings.sfx > 0.0: rides.whoop()
	elif Bank.rule(StringName(id)).is_empty():
		push_warning("Unknown sound effect: %s" % name)
	else:
		combat.play(StringName(id))

## Dips the music under one loud moment: fast down, held, then eased back.
func duck_music(floor_gain: float, hold: float, release: float) -> void:
	if _duck_tween and _duck_tween.is_valid(): _duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck_gain, _duck_gain, minf(clampf(floor_gain, 0.0, 1.0), _duck_gain), 0.03)
	_duck_tween.tween_interval(hold)
	_duck_tween.tween_method(_set_duck_gain, floor_gain, 1.0, release).set_trans(Tween.TRANS_SINE)
	if _paused: _duck_tween.pause()

func _set_duck_gain(value: float) -> void:
	_duck_gain = value
	_set_active_music_volume()

## True while a minigame round owns the buttons on screen.
func is_playing_round() -> bool:
	return _active_context.begins_with("game") and not _paused

func _play_sfx_path(asset_name: String, path: String) -> void:
	if _paused or _settings.master * _settings.sfx <= 0.000001:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_sfx_msec.get(asset_name, -100000)) < SFX_REPEAT_GATE_MSEC:
		return
	if not ResourceLoader.exists(path):
		push_warning("Unable to load sound effect at %s" % path)
		return
	var stream := load(path) as AudioStreamWAV
	if stream == null:
		push_warning("Unable to load sound effect at %s" % path)
		return
	_last_sfx_msec[asset_name] = now
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	if asset_name == "quest_complete":
		_reward.start(stream)
		return
	_sfx.stream = stream
	_sfx.volume_db = _sfx_volume_db()
	_sfx.play()
	_sfx.stream_paused = _paused

func play_gameplay_feedback(name: String) -> void:
	var game_sfx: Dictionary = _active_game_profile.get("sfx", {})
	if game_sfx.has(name) and ResourceLoader.exists(str(game_sfx[name])):
		_play_sfx_path("game:%s:%s" % [active_game_profile_id(), name], str(game_sfx[name]))
		return
	play_sfx(SHARED_FEEDBACK.get(name, name))

func apply_settings(settings: Dictionary) -> void:
	for name: String in SETTING_KEYS:
		var progress_key: String = SETTING_KEYS[name]
		if settings.has(progress_key):
			_settings[name] = clampf(float(settings[progress_key]), 0.0, 1.0)
		elif settings.has(name):
			# Keep the short names available for callers that used the initial API.
			_settings[name] = clampf(float(settings[name]), 0.0, 1.0)
	if _reward: _reward.set_mix(_sfx_volume_db(), _settings.sfx)
	_set_active_music_volume()
	if ambience: ambience.set_volume(_settings.master * _settings.ambience)
	if rides: rides.set_volume(_settings.master * _settings.ambience)
	if crowd: crowd.set_volume(_settings.master * _settings.ambience)
	if _sfx:
		_sfx.volume_db = _sfx_volume_db()
	if _notes:
		_notes.volume_db = _sfx_volume_db()
	_chimes.set_gain(_sfx_volume_db())
	if combat: combat.set_gain(_sfx_volume_db())
	if _dialogue_beep_player:
		_dialogue_beep_player.volume_db = _sfx_volume_db() - 8.0
		if _settings.master * _settings.sfx <= 0.000001: stop_dialogue_phrase()

## 0..3 are the four bells; 4..7 are the same bells ringing on, an octave or two up.
func play_note(note: int) -> void:
	var pitch := 1.0
	if note >= 4 and note < 4 + HIGH_BELLS.size():
		pitch = HIGH_BELLS[note - 4][1]
		note = HIGH_BELLS[note - 4][0]
	elif note >= 4:
		_chimes.play(note)
		return
	if note < 0 or note >= _note_streams.size() or _note_streams[note] == null: return
	_notes.stream = _note_streams[note]
	_notes.pitch_scale = pitch
	_notes.volume_db = _sfx_volume_db()
	_notes.play()
	_notes.stream_paused = _paused

## clock_msec lets the caller pace beeps on game time (the typewriter's own
## clock), so a hitch or an offline recording keeps the same spacing.
func play_dialogue_beep(speaker: String, character: String, clock_msec: int = -1) -> bool:
	if not _dialogue_beep_streams.has(speaker) or not _is_dialogue_beep_glyph(character):
		return false
	if _settings.master * _settings.sfx <= 0.000001 or _paused:
		return false
	var now := clock_msec if clock_msec >= 0 else Time.get_ticks_msec()
	var elapsed := now - _last_dialogue_beep_msec
	# A negative gap means the caller switched clocks; it never blocks a beep.
	if elapsed >= 0 and elapsed < int(Voices.CAST[speaker].gap):
		return false
	_last_dialogue_beep_msec = now
	_speaking_phrase = false
	if _dialogue_beep_player.stream != _dialogue_beep_streams[speaker]:
		_dialogue_beep_player.stream = _dialogue_beep_streams[speaker]
	_dialogue_beep_player.play()
	_dialogue_beeps_started += 1
	return true

## An instant caption has no reveal clock. Schedule all syllables in a
## single buffer so dropping frames or skipping cannot queue up voices.
func play_dialogue_phrase(speaker: String, line: String) -> bool:
	stop_dialogue_phrase()
	if not _dialogue_active or _paused or _settings.master * _settings.sfx <= 0.000001: return false
	if not _dialogue_beep_streams.has(speaker): return false
	var spoken := false
	for character in line:
		if _is_dialogue_beep_glyph(character):
			spoken = true
			break
	if not spoken: return false
	if not _dialogue_phrases.has(speaker): _dialogue_phrases[speaker] = Voices.phrase(speaker)
	_speaking_phrase = true
	_dialogue_beep_player.stream = _dialogue_phrases[speaker]
	_dialogue_beep_player.play()
	return true


func stop_dialogue_phrase() -> void:
	if _speaking_phrase and _dialogue_beep_player:
		_speaking_phrase = false
		_dialogue_beep_player.stop()
		_dialogue_beep_player.stream = null


## Total beeps actually started since the last shutdown; reviews read this instead of
## sampling the player, which a short beep can slip between.
func dialogue_beeps_started() -> int:
	return _dialogue_beeps_started

static func _is_dialogue_beep_glyph(character: String) -> bool:
	return not character.strip_edges().is_empty() and not DIALOGUE_PUNCTUATION.contains(character)

func set_paused(paused: bool) -> void:
	_paused = paused
	_chimes.set_paused(paused)
	if combat: combat.set_paused(paused)
	if _duck_tween and _duck_tween.is_valid():
		if paused: _duck_tween.pause()
		else: _duck_tween.play()
	if _reward: _reward.suspend(paused)
	if _fade_tween and _fade_tween.is_valid():
		if paused:
			if _fade_tween.is_running():
				_fade_tween.pause()
				_fade_tween_paused = true
		elif _fade_tween_paused:
			_fade_tween.play()
			_fade_tween_paused = false
	else:
		_fade_tween_paused = false
	if _scene_tween and _scene_tween.is_valid():
		if paused:
			if _scene_tween.is_running():
				_scene_tween.pause()
				_scene_tween_paused = true
		elif _scene_tween_paused:
			_scene_tween.play()
			_scene_tween_paused = false
	else:
		_scene_tween_paused = false
	for player in _music_players:
		player.stream_paused = paused
	if ambience: ambience.set_paused(paused)
	if rides: rides.set_paused(paused)
	if crowd: crowd.set_paused(paused)
	if _sfx:
		_sfx.stream_paused = paused
	if _notes:
		_notes.stream_paused = paused
	if _dialogue_beep_player:
		_dialogue_beep_player.stream_paused = paused

func _set_music_gain(value: float) -> void:
	_music_gain = clampf(value, 0.0, 1.0)
	if _active_music >= 0:
		_set_music_player_gain(_music_gain, _active_music)

func _set_music_player_gain(value: float, index: int) -> void:
	if index < 0 or index >= _music_players.size():
		return
	_music_player_gains[index] = clampf(value, 0.0, 1.0)
	if index == _active_music:
		_music_gain = _music_player_gains[index]
	_update_music_level(index)

func _stop_music_player(index: int) -> void:
	if index >= 0 and index < _music_players.size():
		_music_players[index].stop()
		_music_players[index].stream = null
		_music_player_gains[index] = 0.0
		_decks[index] = {}

func _update_music_level(index: int) -> void:
	var level: float = _settings.master * _settings.music * _music_player_gains[index]
	_music_players[index].volume_db = _linear_to_db(level * _music_scene_gain * _duck_gain * _reward.music_gain() * (rides.music_gain() if rides else 1.0))

func _set_active_music_volume() -> void:
	for index in range(_music_players.size()):
		_update_music_level(index)

func _sfx_volume_db() -> float:
	return _linear_to_db(_settings.master * _settings.sfx)

func _linear_to_db(value: float) -> float:
	if value <= 0.000001:
		return SILENCE_DB
	return linear_to_db(value)
