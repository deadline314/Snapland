extends RefCounted
## Integer cue IDs above the MIDI range travel through the same four-voice
## mixer as chimes. Deterministic, mono one-shots. Bake at most once per bank.
enum { DOOR = 128, WATER, STORM, QUACK, LAUGH }
const SECONDS := {DOOR:0.52, WATER:0.37, STORM:0.68, QUACK:0.31, LAUGH:0.63}
const RATE := 16000
var samples := {}


func sample(cue: int) -> AudioStreamWAV:
	if not SECONDS.has(cue):
		return null
	if not samples.has(cue):
		samples[cue] = _bake(cue)
	return samples[cue]


static func _bake(cue: int) -> AudioStreamWAV:
	var length: float = SECONDS[cue]
	var count := roundi(RATE * length)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var random := RandomNumberGenerator.new()
	random.seed = 913 + cue
	var low := 0.0
	var smooth := 0.0
	var phase := 0.0
	var pulse := 0.0
	var voices := Vector3.ZERO
	for i in count:
		var t := float(i) / RATE
		var noise := random.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.055)
		smooth = lerpf(smooth, noise, 0.56)
		var value := 0.0
		match cue:
			DOOR:
				# Two clicks at the latch. Each slip excites both wood and metal.
				value = (smooth + sin(TAU * 128 * t)) * exp(-48 * t)
				if t >= 0.074:
					value += (noise + 0.63 * sin(TAU * 295 * t)) * exp(-92 * (t - 0.074))
					phase += (25 + 75 * sin(PI * t / length) + 14 * sin(42 * t)) / RATE
					if phase >= 1:
						phase = random.randf_range(-0.18, 0.16)
						pulse = 0.0
					pulse += 1.0 / RATE
					var hinge := sin(TAU * 1091 * pulse) + 0.54 * sin(TAU * 1766 * pulse)
					value += (0.46 * hinge + 0.6 * sin(TAU * 298 * pulse) + 0.25 * smooth) * exp(-183 * pulse)
			WATER:
				var drop := fmod(t, 0.084)
				var f := 460 + 190 * floorf(t / 0.084)
				var bubble := sin(TAU * (f + 3600 * drop) * drop) * sin(PI * drop / 0.084)
				value = (smooth * 1.1 + 0.5 * bubble) * exp(-5.5 * t)
			STORM:
				var roll := 1.0 + 0.4 * sin(49 * t) + 0.28 * sin(83 * t)
				value = smooth * exp(-36 * t) + (low * 3.3 + 0.14 * sin(TAU * (84 - 31 * t) * t)) * roll * exp(-3.3 * t)
			QUACK:
				phase += (285 - 146 * smoothstep(0.02, 0.23, t) + 31 * smooth) / RATE
				var u := fmod(phase, 1.0) / 238.0
				var reed := sin(TAU * 725 * u) + sin(TAU * 1470 * u) + 0.57 * sin(TAU * 2150 * u)
				value = tanh(reed * exp(-348 * u) + 0.24 * smooth) * (1 - smoothstep(0.16, 0.28, t))
			LAUGH:
				# Breathy attack and an open vowel, three staggered spectators.
				for voice in 3:
					var beat := fmod(t + voice * 0.018, 0.186 + voice * 0.011)
					var f := 268.0 + 61 * voice - 78 * smoothstep(0.028, 0.136, beat)
					voices[voice] = fmod(voices[voice] + (f + 5 * noise) / RATE, 1.0)
					var u := voices[voice] / f
					var throat := 0.87 * sin(TAU * (740 + voice * 49) * u) + 0.64 * sin(TAU * (1190 + voice * 92) * u) + 0.26 * sin(TAU * 2490 * u)
					var attack := smoothstep(0.0, 0.038, beat)
					var syllable := lerpf(0.66 * smooth, throat * exp(-445 * u), attack)
					value += 0.68 * syllable * (1.0 - smoothstep(0.07, 0.16, beat)) * smoothstep(0, 0.017, beat)
		var edge := smoothstep(0, 0.003, t) * (1 - smoothstep(length - 0.055, length, t))
		pcm.encode_s16(i * 2, roundi(clampf(value, -1.7, 1.7) * 8100.0 * edge))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream
