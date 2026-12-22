extends Node
## The sound of a place without music: one looping bed, and now and then something far off.
## Owned by the audio director; gains are linear and already include the player's settings.
const ROOT := "res://assets/audio/ambience/"
const Sounds = preload("res://game/audio/combat_audio.gd")
const FADE_SECONDS := 1.6
## spots: what may be heard far off. worn: what joins in past the maintained line.
## gap: shortest and longest silence between two of them, in seconds.
const PLACES := {
	"welcome": {"spots": ["pa_1", "pa_3", "servo"], "worn": ["pa_2", "metal_2", "mascot", "mascot"], "gap": [16.0, 34.0]},
	"harbor": {"spots": ["foghorn", "metal_1", "metal_2", "creak", "bird"], "gap": [12.0, 26.0]},
	"candy": {"spots": ["metal_1", "servo", "pa_2"], "gap": [14.0, 30.0]},
	"nightmarket": {"spots": ["thunder", "servo", "pa_2", "tube"], "gap": [12.0, 28.0]},
	"circus": {"spots": ["creak", "mascot", "gust", "metal_2"], "gap": [14.0, 30.0]},
	"toy": {"spots": ["servo", "metal_1", "metal_2", "mascot"], "gap": [10.0, 24.0]},
	"garden": {"spots": ["bird", "gust", "tube"], "gap": [16.0, 36.0]},
	"hotel": {"spots": ["tube", "pa_3", "creak"], "gap": [16.0, 36.0]},
	"sky": {"spots": ["gust", "bird", "metal_1", "creak"], "gap": [12.0, 26.0]},
	"cinema": {"spots": ["pa_1", "tube", "servo"], "gap": [16.0, 34.0]},
	"theatre": {"spots": ["creak", "metal_1", "tube"], "gap": [18.0, 40.0]},
}
const WORN_FROM := 0.5
const SPOT_GAIN := 0.9

var place := ""
## 0 on maintained ground, 1 where nobody has swept for seven years.
var wear := 0.0
var _beds: Array[AudioStreamPlayer] = []
var _fades: Array[float] = [0.0, 0.0]
var _front := 0
var _spot: AudioStreamPlayer
var _wait := 0.0
var _last := ""
var _volume := 0.0
var _scene := 0.0
var _scene_target := 0.0
var _hushed := false
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	if not _beds.is_empty(): return
	for index in 2:
		var bed := AudioStreamPlayer.new()
		bed.name = "Bed%d" % index
		add_child(bed)
		_beds.append(bed)
	_spot = AudioStreamPlayer.new()
	_spot.name = "Spot"
	add_child(_spot)
	_random.randomize()


func _exit_tree() -> void:
	shutdown()


func go_to(next: String) -> void:
	if next == place: return
	if not PLACES.has(next):
		push_warning("Unknown ambience place: %s" % next)
		return
	var path := ROOT + next + ".ogg"
	var loop := load(path) as AudioStreamOggVorbis if ResourceLoader.exists(path) else null
	if loop == null: push_warning("Unable to load ambience at %s" % path)
	else: loop.loop = true
	place = next
	_front = 1 - _front
	_fades[_front] = 0.0
	_beds[_front].stream = loop
	_rest()
	_apply()
	if loop != null and _scene_target > 0.0: _beds[_front].play()


## How present the place is: 1 while walking, less in a fight, 0 inside a minigame.
## `hushed` keeps distant announcements from talking over a conversation.
func set_scene(level: float, hushed := false) -> void:
	_scene_target = clampf(level, 0.0, 1.0)
	_hushed = hushed
	if _scene_target > 0.0:
		var front := _beds[_front]
		if front.stream != null and not front.playing: front.play()


func set_volume(level: float) -> void:
	_volume = clampf(level, 0.0, 1.0)
	_apply()


func set_paused(paused: bool) -> void:
	set_process(not paused)
	for bed in _beds: bed.stream_paused = paused
	_spot.stream_paused = paused


func shutdown() -> void:
	for bed in _beds:
		bed.stop()
		bed.stream = null
	if _spot:
		_spot.stop()
		_spot.stream = null
	place = ""
	wear = 0.0
	_fades = [0.0, 0.0]
	_scene = 0.0
	_scene_target = 0.0
	_hushed = false


func bed_player() -> AudioStreamPlayer:
	return _beds[_front]


func is_audible() -> bool:
	return _beds[_front].playing and _volume * _scene > 0.0


func _process(delta: float) -> void:
	if place.is_empty(): return
	var step := delta / FADE_SECONDS
	if not is_equal_approx(_scene, _scene_target) or _fades[_front] < 1.0 or _fades[1 - _front] > 0.0:
		_scene = move_toward(_scene, _scene_target, step * 2.0)
		_fades[_front] = move_toward(_fades[_front], 1.0, step)
		_fades[1 - _front] = move_toward(_fades[1 - _front], 0.0, step)
		_apply()
		_release_silent()
	if _scene <= 0.0 or _hushed or _volume <= 0.0: return
	_wait -= delta
	if _wait <= 0.0 and not _spot.playing: _sound_far_off()


func _apply() -> void:
	for index in _beds.size():
		_beds[index].volume_linear = _volume * _scene * sin(_fades[index] * PI * 0.5)
	_spot.volume_linear = _volume * _scene * SPOT_GAIN


func _release_silent() -> void:
	var old := _beds[1 - _front]
	if _fades[1 - _front] <= 0.0 and old.stream != null:
		old.stop()
		old.stream = null
	if _scene <= 0.0 and _scene_target <= 0.0:
		_beds[_front].stop()
		_spot.stop()


func _rest() -> void:
	var gap: Array = PLACES[place].gap
	_wait = _random.randf_range(float(gap[0]), float(gap[1]))


func _sound_far_off() -> void:
	_rest()
	var choices: Array = PLACES[place].spots
	if wear >= WORN_FROM: choices = choices + PLACES[place].get("worn", [])
	var pick: String = choices[_random.randi_range(0, choices.size() - 1)]
	if pick == _last: pick = choices[(choices.find(pick) + 1) % choices.size()]
	_last = pick
	var path := "%sspots/%s.ogg" % [ROOT, pick]
	if not ResourceLoader.exists(path):
		push_warning("Unable to load ambience at %s" % path)
		return
	_spot.stream = load(path)
	_spot.pitch_scale = _random.randf_range(0.93, 1.05)
	_spot.bus = Sounds.bus_for(_random.randf_range(-0.9, 0.9))
	_spot.play()
