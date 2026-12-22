extends RefCounted
## One timbre across walking conversations and the two group photographs.
## Character reveals need a single syllable. Fully visible captions use
## one short phrase with a lead-in to leave space for the preceding cue.
const RATE := 22050
const SECONDS := 0.035
# Timbre: second and third partials, then the bend in Hz after the attack.
# Notes are semitones from this speaker's pitch. Gap is in milliseconds.
const CAST := {
	"票票": {"hz":760.0, "tone":Vector3(0.32,0.06,105.0), "gap":54, "notes":[0,2,-2]},
	"小角": {"hz":910.0, "tone":Vector3(0.08,0.25,-205.0), "gap":42, "notes":[0,-3,0]},
	"阿浪": {"hz":620.0, "tone":Vector3(0.42,0.16,-72.0), "gap":50, "notes":[0,-5]},
	"主角": {"hz":700.0, "tone":Vector3(0.06,0.03,160.0), "gap":48, "notes":[0,2]},
	"怪盜": {"hz":465.0, "tone":Vector3(0.12,0.37,224.0), "gap":58, "notes":[0,4,-1]},
	"糖姨": {"hz":554.0, "tone":Vector3(0.16,0.04,-108.0), "gap":66, "notes":[0,-2,-5]},
	"露露": {"hz":842.0, "tone":Vector3(0.36,0.12,-32.0), "gap":46, "notes":[0,3]},
	"幕幕": {"hz":509.0, "tone":Vector3(0.07,0.18,76.0), "gap":72, "notes":[-2,0,5]},
	# The register borrows his face, not his voice: lower, with a tired fall.
	"團長": {"hz":431.0, "tone":Vector3(0.21,0.26,-126.0), "gap":74, "notes":[0,-3,-5]},
}


static func syllable(speaker: String) -> AudioStreamWAV:
	var voice: Dictionary = CAST[speaker]
	return _stream(_tone(voice.hz, voice.tone))


static func phrase(speaker: String) -> AudioStreamWAV:
	var voice: Dictionary = CAST[speaker]
	var samples := PackedByteArray()
	samples.resize(2 * roundi(0.09 * RATE))
	samples.fill(0)
	var gap := PackedByteArray()
	gap.resize(2 * roundi(voice.gap * 0.0008 * RATE))
	gap.fill(0)
	for note: int in voice.notes:
		var frequency: float = voice.hz * pow(2.0, note / 12.0)
		samples.append_array(_tone(frequency, voice.tone))
		samples.append_array(gap)
	return _stream(samples)


static func _tone(frequency: float, timbre: Vector3) -> PackedByteArray:
	var sample_count := int(RATE * SECONDS)
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	var duration := float(sample_count - 1) / RATE
	var bend_start := 0.016
	var gain := 8250.0 / sqrt(1.0 + timbre.x * timbre.x + timbre.y * timbre.y)
	for index in range(sample_count):
		var t := float(index) / RATE
		var bend := maxf(t - bend_start, 0.0)
		var phase := TAU * (frequency * t + 0.5 * timbre.z * bend * bend / (duration - bend_start))
		var fade := smoothstep(0.0, 0.003, t) * smoothstep(0.0, 0.014, duration - t)
		var tone := sin(phase) + (timbre.x * sin(2.0 * phase) + timbre.y * sin(3.0 * phase)) * (1.0 - t / duration)
		samples.encode_s16(index * 2, roundi(tone * gain * fade))
	return samples


static func _stream(samples: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = samples
	return stream
