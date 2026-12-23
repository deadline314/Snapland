extends Node
## The nearest ride as it sounds from where the player stands: one loop, and the
## whoop of a crowd at a flash. Owned by the audio director. Whoever knows the
## park calls hear() every frame; when the calls stop (a minigame, a menu, another
## district) the loop fades out by itself.
const ROOT := "res://assets/audio/ambience/"
const WHOOPS: Array[String] = ["whoop_1", "whoop_2", "whoop_3"]
const FADE_SECONDS := 0.9
## Seconds without a hear() after which nobody is listening any more.
const PATIENCE := 0.3
## A machine without its sticker drags: slower, and flat with it.
const WORN_PITCH := 0.89
## How far the district's own music steps back beside a ride.
const MUSIC_DIP := 0.65
const HUSH := 0.35

signal presence_changed

var ride := ""
var hushed := false
var _wanted := ""
var _level := 0.0
var _target := 0.0
var _pitch := 1.0
var _silence := 0.0
var _volume := 0.0
var _loop: AudioStreamPlayer
var _crowd: AudioStreamPlayer
var _next := 0


func _ready() -> void:
	if is_instance_valid(_loop): return
	_loop = AudioStreamPlayer.new()
	_loop.name = "RideLoop"
	add_child(_loop)
	_crowd = AudioStreamPlayer.new()
	_crowd.name = "Crowd"
	_crowd.max_polyphony = 2
	add_child(_crowd)
	set_process(false)


func _exit_tree() -> void:
	shutdown()


## `level` 0..1 by distance; `power` 0..1, 1 for a ride with all its lights.
func hear(sound: String, level: float, power := 1.0) -> void:
	_silence = 0.0
	_wanted = sound
	_target = clampf(level, 0.0, 1.0) if not sound.is_empty() else 0.0
	_pitch = lerpf(WORN_PITCH, 1.0, clampf(power, 0.0, 1.0))
	if _target > 0.0 or _level > 0.0: set_process(true)


## People watching: everyone sees the drop at once.
func whoop() -> void:
	if _volume <= 0.0: return
	var clip := _load("spots/" + WHOOPS[_next])
	_next = (_next + 1) % WHOOPS.size()
	if clip == null: return
	_crowd.stream = clip
	_crowd.play()


## Linear gain for the district's music while this ride is close.
func music_gain() -> float:
	return 1.0 - MUSIC_DIP * _level


func set_volume(level: float) -> void:
	_volume = clampf(level, 0.0, 1.0)
	_apply()


func set_paused(paused: bool) -> void:
	for player: AudioStreamPlayer in [_loop, _crowd]:
		if is_instance_valid(player): player.stream_paused = paused


func shutdown() -> void:
	for player: AudioStreamPlayer in [_loop, _crowd]:
		if not is_instance_valid(player): continue
		player.stop()
		player.stream = null
	ride = ""
	_wanted = ""
	_level = 0.0
	_target = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_silence += delta
	if _silence > PATIENCE: _target = 0.0
	# One loop at a time: the old ride has to be gone before the next one starts.
	var toward := _target if _wanted == ride else 0.0
	_level = move_toward(_level, toward, delta / FADE_SECONDS)
	if _wanted != ride and _level <= 0.0 and _target > 0.0: _turn_to(_wanted)
	if _level <= 0.0 and _target <= 0.0:
		_turn_to("")
		set_process(false)
	_loop.pitch_scale = move_toward(_loop.pitch_scale, _pitch, delta * 0.1)
	_apply()
	presence_changed.emit()


func _turn_to(next: String) -> void:
	ride = next
	_loop.stop()
	_loop.stream = null
	if next.is_empty(): return
	var clip := _load("rides/" + next)
	if clip == null: return
	clip.loop = true
	_loop.stream = clip
	_loop.pitch_scale = _pitch
	_loop.play()


func _load(path: String) -> AudioStreamOggVorbis:
	var whole := ROOT + path + ".ogg"
	var clip := load(whole) as AudioStreamOggVorbis if ResourceLoader.exists(whole) else null
	if clip == null: push_warning("Unable to load ride sound at " + whole)
	return clip


func _apply() -> void:
	if not is_instance_valid(_loop): return
	_loop.volume_linear = _volume * _level * (HUSH if hushed else 1.0)
	_crowd.volume_linear = _volume
