extends RefCounted
## The pit uses the arcade's four existing voices. A cue encodes one of ten
## timbres and a pitch relative to middle C. No per-pitch sample allocation.
enum { BELL, REED, SNARE, CYMBAL, BRASS, BARS, FLUTE, CELLO, HARP, GUITAR, COUNT }
const BASE := 256
const STEPS := 16
const RATE := 22050
const LENGTH := 0.31
var samples := {}


static func cue(instrument: int, semitones: int = 0) -> int:
	if instrument < 0 or instrument >= COUNT or semitones < 0 or semitones >= STEPS:
		return -1
	return BASE + instrument * STEPS + semitones


static func accepts(note: int) -> bool:
	return note >= BASE and note < BASE + COUNT * STEPS


func sample(note: int) -> AudioStreamWAV:
	if not accepts(note):
		return null
	var kind := int((note - BASE) / float(STEPS))
	if not samples.has(kind):
		samples[kind] = _synth(kind)
	return samples[kind]


static func pitch(note: int) -> float:
	return pow(2.0, ((note - BASE) % STEPS) / 12.0)


static func _synth(kind: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 628 + kind
	var pcm := PackedByteArray()
	var frames := roundi(LENGTH * RATE)
	pcm.resize(frames * 2)
	var prev := 0.0
	for i in frames:
		var t := i / float(RATE)
		var phase := TAU * 261.625565 * t
		var noise := rng.randf_range(-1, 1)
		var val := 0.0
		match kind:
			BELL:
				val = (sin(2 * phase) + 0.45 * sin(5.43 * phase)) * exp(-12 * t)
			REED:
				val = (sin(phase) + 0.48 * sin(phase * 1.012) + 0.29 * sin(3 * phase)) * exp(-4 * t)
			SNARE:
				val = (noise + 1.12 * sin(phase * 0.76) * exp(-32 * t)) * exp(-19 * t)
			CYMBAL:
				val = (noise - prev) * (0.72 + 0.14 * sin(t * 513)) * exp(-11 * t)
			BRASS:
				var bend := 0.32 * exp(-62 * t)
				val = tanh(1.27 * sin(phase + bend) + 0.67 * sin(phase * 2)) * exp(-3.4 * t)
			BARS:
				val = (sin(phase * 2) + 0.55 * sin(phase * 7.89)) * exp(-19 * t)
			FLUTE:
				val = (0.85 * sin(phase * 2 + 0.14 * sin(t * 39)) + 0.22 * noise * exp(-35 * t)) * exp(-4.6 * t)
			CELLO:
				val = (sin(0.5 * phase) + 0.39 * sin(phase) + 0.22 * sin(1.5 * phase)) * exp(-2.7 * t)
			HARP:
				val = (sin(phase) + 0.53 * sin(phase * 2.0) + 0.3 * sin(3 * phase)) * exp(-10 * t)
			GUITAR:
				val = tanh(1.4 * sin(phase) + 0.55 * sin(2 * phase) + 0.45 * sin(phase * 3.006)) * exp(-6 * t)
		prev = noise
		var attack := 0.022 if kind in [REED, CELLO, FLUTE, BRASS] else 0.002
		var edge := smoothstep(0, attack, t) * (1.0 - smoothstep(LENGTH - 0.063, LENGTH, t))
		pcm.encode_s16(i * 2, roundi(clampf(val, -1.55, 1.55) * edge * 5480))
	var result := AudioStreamWAV.new()
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.mix_rate = RATE
	result.data = pcm
	return result
