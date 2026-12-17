extends RefCounted
## A material is a list of disjoint [first, end) pixel runs. Store neither
## player colors nor source pixels. The same spans work for all skin tones.
const LIMIT := 12
const SKIN := Color("#fdbb7b")
const SKIN_LIGHT := 253 * 2 + 187 * 3
const COAT := Color("#267e83")
const CLEAR := 0x00ffffff # Color.TRANSPARENT in little-endian RGBA8
var _ramps: Dictionary = {}


static func include_pixel(runs: PackedInt32Array, index: int) -> void:
	if not runs.is_empty() and runs[-1] == index:
		runs[-1] += 1
	else:
		runs.append(index)
		runs.append(index + 1)


## Match Image.set_pixel's quantization exactly. Hold only 256 values per dye.
func _ramp(base: Color, target: Color, floor_light := 0.48) -> PackedInt32Array:
	var key := [base, target, floor_light]
	if _ramps.has(key): return _ramps[key]
	var table := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for level in 256:
		var ratio := clampf(Color8(level, level, level).v / maxf(0.08, base.v), floor_light, 1.65)
		table.set_pixel(level, 0, Color(target.r * ratio, target.g * ratio, target.b * ratio, 0.0).clamp())
	if _ramps.size() >= LIMIT: _ramps.erase(_ramps.keys()[0])
	_ramps[key] = table.get_data().to_int32_array()
	return _ramps[key]


static func _paint(pixels: PackedInt32Array, runs: PackedInt32Array, ramp: PackedInt32Array, skin := false) -> bool:
	if runs.size() % 2: return false
	var last := 0
	for pair in range(0, runs.size(), 2):
		var start := runs[pair]
		var end := runs[pair + 1]
		if start < last or end <= start or end > pixels.size(): return false
		last = end
		if ramp.is_empty():
			for at in range(start, end): pixels[at] = CLEAR
			continue
		for at in range(start, end):
			var rgb := pixels[at]
			var light := maxi(rgb & 255, maxi((rgb >> 8) & 255, (rgb >> 16) & 255))
			if skin:
				# In the source faces the red channel often clips at 255.
				# The green channel still holds the cheeks and chin shadows.
				light = mini(255, ((rgb & 255) * 2 + ((rgb >> 8) & 255) * 3) * 253 / SKIN_LIGHT)
			pixels[at] = (rgb & 0xff000000) | ramp[light]
	return true


func apply(image: Image, plan: Dictionary, skin: Color, coat: Color) -> bool:
	if not plan.get("skin") is PackedInt32Array or not plan.get("coat") is PackedInt32Array: return false
	var pixels := image.get_data().to_int32_array()
	if not _paint(pixels, plan.skin, _ramp(SKIN, skin), true): return false
	if not _paint(pixels, plan.coat, _ramp(COAT, coat)): return false
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, pixels.to_byte_array())
	return true


func haircut(hair: Image, entry: Dictionary, color: Color) -> Image:
	var pixels := hair.get_data().to_int32_array()
	var ramp := _ramp(entry.base, color, entry.floor_light)
	if not _paint(pixels, entry.clear_pixels, PackedInt32Array()) or not _paint(pixels, entry.dye_pixels, ramp): return null
	return Image.create_from_data(hair.get_width(), hair.get_height(), false, Image.FORMAT_RGBA8, pixels.to_byte_array())
