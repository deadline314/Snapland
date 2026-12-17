extends RefCounted
## Compile pigment ownership from a complete drawing. Run offline, or once
## per uncached pose if its source or hair registration has changed.
const Dyes = preload("res://game/world/avatar_dyes.gd")
const REVISION := 2
enum { NONE, WARM, CORE, HIGHLIGHT, VISITED, SKIN }


static func plan(art: Image, hair: PackedInt32Array, foreground: PackedInt32Array, profile: PackedByteArray) -> Dictionary:
	var width := art.get_width()
	var count := width * art.get_height()
	var excluded := PackedByteArray()
	excluded.resize(count)
	for i in foreground: excluded[i] = 1
	for i in hair: excluded[i] = 2
	var mask := PackedByteArray()
	mask.resize(count)
	var starts := PackedInt32Array()
	var highlights := PackedInt32Array()
	var coat := PackedInt32Array()
	var pixels := art.get_data()
	for i in count:
		var p := i * 4
		if pixels[p+3] < 13: continue
		if not profile.is_empty() and profile[i] != 0:
			Dyes.include_pixel(coat, i)
			continue
		if excluded[i] == 2: continue
		var r := pixels[p]
		var g := pixels[p+1]
		var b := pixels[p+2]
		var y := i / width
		# A neutral highlight may be an eye, the map, the forelock or a
		# cheek. Leave the whites intact. Defer the warm cream edges.
		if r > 170 and r - g >= 6 and r - g < 54 and g - b >= 8 and b >= 109:
			if b < 177 or g < 194:
				mask[i] = HIGHLIGHT
				highlights.append(i)
			continue
		# The original face, cuffs, paper, leather and legs share a hue.
		# Use the sunlit centre as a seed; keep the ink as a boundary.
		if r >= 124 and g >= 38 and b > 20 and b < 172 and r - g > 22 and g - b >= 8 and r - b >= 66:
			mask[i] = WARM
			var lit := r >= 206 and g >= 122 and b >= 63 and r - g >= 54 and r - g <= 119 and g - b >= 28 and g - b <= 81 and r - b >= 120
			var ankle := y >= 264 and r >= 200 and g >= 78 and r - g >= 68 and g - b >= 30 and r - b >= 128
			if lit or ankle:
				mask[i] = CORE
				starts.append(i)
		elif profile.is_empty() and excluded[i] == 0 and y >= 152 and y < 295 and b > r:
			# Sleeves can cross the centre of the chest. A rectangular
			# cutout here would leave turquoise patches on diagonal views.
			var cloth := Color8(r, g, b)
			if cloth.h >= 0.43 and cloth.h <= 0.63 and cloth.s > 0.5 and cloth.v > 0.28:
				Dyes.include_pixel(coat, i)
	_mark_regions(mask, starts, width, CORE)
	_mark_regions(mask, highlights, width, HIGHLIGHT)
	var skin := PackedInt32Array()
	for i in count:
		if mask[i] == SKIN: Dyes.include_pixel(skin, i)
	return {"skin":skin, "coat":coat}


## Flood four-connected patches, retaining the original boundary. Sunlit
## cores need enough coverage to distinguish skin from leather. A highlight
## must be small and physically touch an accepted skin patch.
static func _mark_regions(mask: PackedByteArray, starts: PackedInt32Array, width: int, seed: int) -> void:
	var queue := PackedInt32Array()
	var offsets := PackedInt32Array([-1, 1, -width, width])
	for at in starts:
		if mask[at] != seed: continue
		var lit := 1
		var contact := 0
		mask[at] = VISITED
		queue.resize(1)
		queue[0] = at
		var n := 0
		while n < queue.size():
			var here := queue[n]
			n += 1
			for offset in offsets:
				var i := here + offset
				if i < 0 or i >= mask.size(): continue
				if absi(offset) == 1 and i / width != here / width: continue
				if seed == CORE:
					if mask[i] == HIGHLIGHT: contact += 1
					if mask[i] != CORE and mask[i] != WARM: continue
					if mask[i] == CORE: lit += 1
				else:
					if mask[i] == SKIN: contact += 1
					if mask[i] != HIGHLIGHT: continue
				mask[i] = VISITED
				queue.append(i)
		var accept := lit >= 5 and lit * 11 >= queue.size() and contact <= lit
		if seed == HIGHLIGHT: accept = contact > 0 and queue.size() <= mini(contact * 6, 156)
		if accept:
			for i in queue: mask[i] = SKIN
