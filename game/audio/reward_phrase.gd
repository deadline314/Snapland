extends AudioStreamPlayer
## One result melody. Keep the UI player free for actions while it rings.
## Its phrase ends at 2.14s, with another 1.64s of silence in the source.
signal level_changed

const ATTACK := 0.075
const RELEASE_START := 1.93
const RECOVERY := 0.46
const FLOOR := 0.48

var _shape: Tween
var _level := 0.0
var _strength := 0.0


func _ready() -> void:
	name = "RewardPhrase"
	max_polyphony = 1


func start(clip: AudioStreamWAV) -> void:
	if clip == null or stream_paused or not is_inside_tree(): return
	if _shape != null and _shape.is_valid(): return
	stream = clip
	play()
	_shape = create_tween().set_trans(Tween.TRANS_SINE)
	_shape.tween_method(_set_level, 0.0, 1.0, ATTACK)
	_shape.tween_interval(RELEASE_START - ATTACK)
	_shape.tween_method(_set_level, 1.0, 0.0, RECOVERY)
	_shape.tween_callback(_finish)


func _set_level(value: float) -> void:
	_level = clampf(value, 0.0, 1.0)
	level_changed.emit()


func music_gain() -> float:
	return lerpf(1.0, FLOOR, _level * _strength)


func set_mix(db: float, effects_gain: float) -> void:
	volume_db = db
	_strength = clampf(effects_gain / 0.5, 0.0, 1.0)
	if db == -INF: cancel()


func suspend(value: bool) -> void:
	stream_paused = value
	if _shape == null or not _shape.is_valid(): return
	if value: _shape.pause()
	else: _shape.play()


func cancel() -> void:
	if _shape != null and _shape.is_valid(): _shape.kill()
	_finish()


func _finish() -> void:
	_shape = null
	stop()
	stream = null
	if _level > 0.0: _set_level(0.0)
