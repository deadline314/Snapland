extends RefCounted
## Arcade drivers send chromatic (MIDI) pitches. A few short, original bell
## samples cover the range without stretching a high chime into a long bass
## drone. Allocate the four voices once and steal the oldest at saturation.
const Orchestra = preload("res://game/audio/theatre_instruments.gd")
const LOW := 33
const HIGH := 105
const CENTERS := [42, 60, 78, 96]
const VOICES := 4
const RATE := 22050
const SECONDS := 0.27
const TRIM_DB := -4.0

var voices: Array[AudioStreamPlayer] = []
var samples: Array[AudioStreamWAV] = []
var _foley := preload("res://game/audio/arcade_foley.gd").new()
var _orchestra := Orchestra.new()
var _next := 0
var _paused := false
var _muted := false


func setup(parent: Node) -> void:
	if voices.is_empty():
		for index in VOICES:
			var player := AudioStreamPlayer.new()
			player.name = "ArcadeChime%d" % index
			parent.add_child(player)
			voices.append(player)
	if samples.is_empty():
		for center: int in CENTERS:
			samples.append(_chime(center))


func play(note: int) -> void:
	if _paused or _muted or samples.is_empty():
		return
	var instrument := Orchestra.accepts(note)
	var effect := _orchestra.sample(note) if instrument else (_foley.sample(note) if note > 127 else null)
	if effect == null and (note < LOW or note > HIGH):
		return
	var bank := mini(CENTERS.size() - 1, (note - LOW) / 18)
	var voice := voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = effect if effect else samples[bank]
	if instrument:
		voice.pitch_scale = Orchestra.pitch(note)
	else:
		voice.pitch_scale = 1.0 if effect else pow(2.0, (note - CENTERS[bank]) / 12.0)
	voice.play()


func set_gain(db: float) -> void:
	_muted = db == -INF
	for player in voices:
		player.volume_db = db + TRIM_DB
	if _muted:
		stop()


func set_paused(paused: bool) -> void:
	_paused = paused
	for player in voices:
		player.stream_paused = paused


func stop() -> void:
	for player in voices:
		player.stop()
		player.stream = null
	_next = 0


func shutdown() -> void:
	stop()
	set_paused(false)
	samples.clear()
	_foley.samples.clear()
	_orchestra.samples.clear()


static func _chime(center: int) -> AudioStreamWAV:
	var frequency := 440.0 * pow(2.0, (center - 69) / 12.0)
	var count := roundi(RATE * SECONDS)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var phase := TAU * frequency * t
		var envelope := smoothstep(0.0, 0.005, t) * exp(-12.0 * t) * (1.0 - smoothstep(0.21, SECONDS, t))
		var tone := sin(phase) + 0.24 * sin(phase * 2.01) * exp(-22.0 * t)
		pcm.encode_s16(i * 2, roundi(tone * envelope * 6300.0))
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.data = pcm
	return sample
