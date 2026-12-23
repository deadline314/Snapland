extends Node
## The talk of the people who are out: one loop, louder the more of them stand
## around the player. Owned by the audio director. The park calls hear() every
## frame; when the calls stop (a minigame, a menu, a district) it fades out.
const CLIP := "res://assets/audio/ambience/crowd.ogg"
const FADE_SECONDS := 1.6
## Seconds without a hear() after which nobody is listening any more.
const PATIENCE := 0.3
const HUSH := 0.35

var hushed := false
var level := 0.0
var _target := 0.0
var _silence := 0.0
var _volume := 0.0
var _loop: AudioStreamPlayer


func _ready() -> void:
	if is_instance_valid(_loop): return
	_loop = AudioStreamPlayer.new()
	_loop.name = "CrowdLoop"
	add_child(_loop)
	set_process(false)


func _exit_tree() -> void:
	shutdown()


## 0 for nobody about, 1 for a full square.
func hear(amount: float) -> void:
	_silence = 0.0
	_target = clampf(amount, 0.0, 1.0)
	if _target > 0.0 or level > 0.0: set_process(true)


func set_volume(value: float) -> void:
	_volume = clampf(value, 0.0, 1.0)
	_apply()


func set_paused(paused: bool) -> void:
	if is_instance_valid(_loop): _loop.stream_paused = paused


func shutdown() -> void:
	if is_instance_valid(_loop):
		_loop.stop()
		_loop.stream = null
	level = 0.0
	_target = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_silence += delta
	if _silence > PATIENCE: _target = 0.0
	level = move_toward(level, _target, delta / FADE_SECONDS)
	if level > 0.0 and _loop.stream == null: _begin()
	if level <= 0.0 and _target <= 0.0: shutdown()
	_apply()


func _begin() -> void:
	var clip := load(CLIP) as AudioStreamOggVorbis if ResourceLoader.exists(CLIP) else null
	if clip == null:
		push_warning("Unable to load the crowd at " + CLIP)
		shutdown()
		return
	clip.loop = true
	_loop.stream = clip
	# Not the same sentence every time the square fills up.
	_loop.play(randf() * clip.get_length())


func _apply() -> void:
	if is_instance_valid(_loop): _loop.volume_linear = _volume * level * (HUSH if hushed else 1.0)
