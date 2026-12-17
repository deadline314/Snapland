extends SceneTree
## Traveller's two-step drawing board. Run at authoring time only:
## godot --headless --path . --script res://tools/island_avatar/draw_boardwalk.gd
## The costume, both cuffs, both shins and the soles are inked together.
## No extracted limbs, shoe rotation, or body deformation.
const Art := preload("res://tools/island_avatar/boot_art.gd")
const Steps := preload("res://game/world/boardwalk_steps.gd")
const Actor := preload("res://game/world/avatar_renderer.gd")
const STRIDES := "res://assets/characters/walk-stride-calibration.json"
const INK := "#100a1b"
const REACH := [0.875, 0.625, 0.375, 0.125, -0.125, -0.375, -0.625, -0.875,
	-0.95, -0.78, -0.50, -0.17, 0.18, 0.54, 0.83, 0.95]
const LIFT := [0, 0, 0, 0, 0, 0, 0, 1, 4, 8, 11, 13, 12, 8, 4, 1]
const KNEE := [0, 0, 0, 0, 0, 0, 2, 4, 7, 9, 12, 14, 14, 11, 6, 3]
# Left and right outer seams just below the jacket of each approved pose.
const WAIST := [
	[[105,172], [106,172], [109,175], [106,174], [111,172], [107,171], [107,174], [103,172], [106,174]],
	[[103,178], [105,175], [102,174], [103,174], [101,177], [101,175], [102,173], [106,174]],
	[[114,192], [109,181], [106,177], [102,175], [99,173], [99,171], [96,163], [90,166]],
	[[94,176], [98,176], [103,176], [96,170], [92,174], [97,176], [105,176], [96,175]],
	[[108,189], [105,184], [102,183], [100,183], [107,182], [92,180], [94,183], [105,181]],
	[[105,190], [106,181], [104,177], [104,181], [105,189], [108,185], [104,175], [104,179]],
	[[112,186], [118,188], [109,177], [100,174], [98,172], [100,173], [98,163], [100,179]],
	[[110,187], [109,184], [111,183], [108,180], [108,190], [109,184], [110,181], [108,181]],
]
var strides: Dictionary
var plate := Image.create(Steps.TILE.x * Steps.KEYS, Steps.TILE.y * Steps.VIEWS.size(), false, Image.FORMAT_RGBA8)


func _initialize() -> void:
	var values: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STRIDES))
	strides = values.directions
	var actor := Actor.new()
	var signatures := {}
	for row in Steps.VIEWS.size():
		var view: String = Steps.VIEWS[row]
		var sources := []
		var drawings: Array[Image] = []
		for frame in Steps.source_count(view):
			var reference := actor.original_garment_pose("idle", view, 0) if frame == Steps.HOLD else actor._walk_pose_image(view, frame)
			drawings.append(reference)
			sources.append(actor.head_source_signature(reference))
		for key in Steps.KEYS:
			var source := Steps.source_frame(view, key)
			var cel := _draw(row, key, drawings[source])
			if cel == null:
				push_error("Missing costume at %s/%d" % [view, key])
				quit(1)
				return
			plate.blit_rect(cel, Rect2i(Vector2i.ZERO, Steps.TILE), Vector2i(key, row) * Steps.TILE)
		signatures[view] = sources
	var result := plate.save_png(Steps.PATH)
	if result != OK:
		push_error(error_string(result))
		quit(1)
		return
	var bindings := FileAccess.open(Steps.BINDINGS, FileAccess.WRITE)
	if bindings == null:
		quit(1)
		return
	bindings.store_line(JSON.stringify({"sources":signatures, "order": Steps.timing_signature(), "palette": Steps.PALETTE, "sheet": Steps.checksum(plate)}, "\t"))
	bindings.close()
	print("Drew 128 paired costume cels including two camera handovers")
	quit(0)


func _draw(row: int, key: int, reference: Image) -> Image:
	var view: String = Steps.VIEWS[row]
	var heading := Vector2(sin(row * PI / 4), cos(row * PI / 4)).snapped(Vector2.ONE * 0.0001)
	var movement := Steps.balance(view, key)
	var source := Steps.source_frame(view, key)
	var waist: Array = WAIST[row][source]
	var centre: float = 140.0 + 0.35 * ((waist[0] + waist[1]) * 0.5 - 140)
	var span := float(strides[view].stride_world) * 360.0 / (4.0 * 2.4)
	var feet: Array[Dictionary] = []
	for side in [-1, 1]:
		var moment := posmod(key + (8 if side > 0 else 0), 16)
		var reach := float(REACH[moment]) * span
		var separation: float = side * 23.0
		var depth := heading.y * reach - heading.x * separation
		var x := roundi(140 + heading.x * reach + heading.y * separation - movement.x)
		var depth_step := clampf(-depth * (0.32 if absf(heading.x) > 0.9 else 0.43), 0.0, 15.0)
		# The fixed lens gives the far boot almost the same width. Show
		# depth by overlap and sole height instead of shrinking a limb.
		var size: float = 0.98 - depth_step * 0.0035 - LIFT[moment] * 0.0016
		var y := clampi(roundi(343.0 - depth_step + movement.y - LIFT[moment] * (0.72 - depth_step * 0.022)), 324, 345)
		var hip := roundi(centre + side * heading.y * 17.5)
		var stamp := Art.stamp(mini(row, 8-row), moment)
		var ankle := Vector2i(x, y - roundi((stamp[1] - 6) * size))
		var travel := (x - hip) * 0.49 + heading.x * float(KNEE[moment])
		var knee := hip + clampi(roundi(travel), -22, 22)
		var hem := clampi(278 + roundi(heading.y * side) - roundi(LIFT[moment] * 0.34), 270, maxi(271, ankle.y - 12))
		var extension := clampi(ankle.y - hem + 3, 10, 22)
		knee = clampi(knee, x - extension, x + extension)
		feet.append({"size":size, "side":side, "ankle":ankle, "knee":knee, "hem":hem, "depth":depth, "stamp":stamp, "moment":moment})
	if feet[0].depth > feet[1].depth: feet.reverse()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="92" viewBox="40 260 200 92" stroke-linecap="round" stroke-linejoin="round">'
	svg += Art.DEFINITIONS
	for index in 2:
		var leg := feet[index]
		svg += _stocking(leg, index == 0)
		var mirror := -1 if row > 4 or (row in [0,4] and leg.ankle.x < 140) else 1
		var pen: Vector2i = leg.ankle - Vector2i(roundi(leg.stamp[0] * mirror * leg.size), roundi(6 * leg.size))
		svg += '<g transform="translate(%d %d) scale(%.3f %.3f)">%s</g>' % [pen.x, pen.y, leg.size * mirror, leg.size, leg.stamp[2]]
		svg += _trousers(waist, feet, row, index)
	svg += '</svg>'
	var drawing := Image.new()
	if drawing.load_svg_from_string(svg) != OK or drawing.get_size() != Steps.TILE: return null
	drawing.convert(Image.FORMAT_RGBA8)
	_finish_plate(drawing, row, source, waist, reference)
	return drawing


func _stocking(leg: Dictionary, far: bool) -> String:
	var x: int = leg.knee
	var y: int = leg.hem
	var a: Vector2i = leg.ankle
	# Green is the dye channel in the sketch. Its lightness alone is
	# exported, so a blue coat or a brown boot cannot steal the skin dye.
	var width := 11 if far else 12
	var mid := (x + a.x) / 2
	var height := (y + a.y) / 2
	var path := "M%d %d Q%d %d %d %d L%d %d Q%d %d %d %d Z" % [
		x - width, y-5, mid-width-1, height, a.x-width+1, a.y+5,
		a.x+width-1, a.y+5, mid+width+1, height, x+width, y-5]
	var stroke := Art.path(path, "url(#far_skin)" if far else "url(#near_skin)")
	stroke += Art.line("M%d %d Q%d %d %d %d" % [x-8,y-2,mid-9,height,a.x-8,a.y], "#00aa00" if far else "#00c500", 2.4)
	return stroke + Art.line(path, INK, 4.1)


func _trousers(waist: Array, feet: Array[Dictionary], row: int, layer: int) -> String:
	var foot := feet[layer]
	var left: int = waist[0] + 1
	var right: int = waist[1] - 1
	var centre := (left + right) / 2
	var knee: int = foot.knee
	var on_left: bool = knee < feet[1-layer].knee
	var side := row in [2, 6]
	var depth_view := row in [0, 4]
	var overlap := 3 if depth_view else (11 if side else 7)
	var hip_left := left if on_left else centre - overlap
	var hip_right := centre + overlap if on_left else right
	var draw := ""
	if layer == 0:
		# The seat behind the two cuffs remains closed through a wide stride.
		draw = Art.path("M%d 252 L%d 252 L%d 265 Q162 275 140 275 Q118 275 %d 265 Z" % [left,right,right-3,left+3], "url(#shade)", INK, 3.4)
	# Follow the projected thigh from the waistband into a rounded cuff.
	# Both sides have a minimum width even when the legs cross in profile.
	var half := 18 if side else 19
	var x0 := knee - half
	var x1 := knee + half
	var h: int = foot.hem
	var tilt := clampi(roundi((knee - (hip_left + hip_right) * 0.5) * 0.16), -3, 3)
	var y0 := h+tilt
	var y1 := h-tilt
	var forward: bool = foot.moment in [15,0,1,2] if row in [0,1,7] else foot.moment in [7,8,9,10] and row in [3,4,5]
	var arc := -7 if forward else 3
	var outline := "M%d 251 L%d 260 Q%d 265 %d %d Q%d %d %d %d" % [
		hip_left, hip_left, (hip_left+x0)/2, x0,y0-4, x0,y0, x0+5,y0]
	outline += " Q%d %d %d %d Q%d %d %d %d Q%d 265 %d 260 L%d 251 Z" % [
		knee, h+arc, x1-5,y1, x1,y1, x1,y1-4, (hip_right+x1)/2, hip_right, hip_right]
	draw += Art.path(outline, "url(#trousers)" if layer == 1 else "url(#shade)", INK, 4.0)
	if h >= 273:
		draw += Art.line("M%d %d Q%d %d %d %d" % [x0+5,y0-4,knee,h-4+arc,x1-5,y1-4], "#fff1d6" if layer == 1 else "#efc89d", 1.6)
	return draw


func _finish_plate(cel: Image, row: int, frame: int, waist: Array, reference: Image) -> void:
	var pixels := cel.get_data()
	var jacket := _jacket_hem(reference)
	for y in Steps.TILE.y:
		for x in Steps.TILE.x:
			var X := 40 + x
			var Y := 260 + y
			var at := (y * Steps.TILE.x + x) * 4
			# Jacket tips, fingertips and pockets stay on their original layer.
			if _foreground(row, frame, waist, X, Y) or (jacket[X] >= Y and reference.get_pixel(X,Y).a > 0.4):
				pixels.encode_u32(at, (Steps.KEEP << 24) | 0x786857)
				continue
			if pixels[at+3] < 108:
				pixels.encode_u32(at, Steps.OPEN << 24)
				continue
			var green := int(pixels[at+1])
			if green >= 33 and green > pixels[at] * 1.45 and green > pixels[at+2] * 1.6:
				pixels.encode_u32(at, (Steps.DYE << 24) | green | (roundi(green * 0.80) << 8) | (roundi(green * 0.62) << 16))
				continue
			if green > pixels[at] and green > pixels[at+2]: pixels[at+1] = mini(pixels[at], pixels[at+2])
			pixels[at+3] = 255
			if Y <= 268:
				# Match each shorts drawing to its own shaded waist. The game
				# never samples pixels from a different wearer or a previous pose.
				var cloth := reference.get_pixel(X, Y)
				if cloth.a > 0.7 and cloth.r8 > 169 and cloth.g8 > 139 and cloth.b8 > 95 and pixels[at] > 138:
					var weight := (269 - Y) / 7.0
					pixels[at] = roundi(lerpf(pixels[at], cloth.r8, weight))
					pixels[at+1] = roundi(lerpf(pixels[at+1], cloth.g8, weight))
					pixels[at+2] = roundi(lerpf(pixels[at+2], cloth.b8, weight))
			var brush := posmod(((x / 2 * 23 + y / 2 * 17) ^ (x * 11 + y / 3 * 7)) * 7, 9) - 4
			for ch in 3: pixels[at+ch] = clampi(pixels[at+ch] + brush, 0, 255)
	cel.set_data(Steps.TILE.x, Steps.TILE.y, false, Image.FORMAT_RGBA8, pixels)


func _foreground(row: int, frame: int, waist: Array, x: int, y: int) -> bool:
	if y < 263: return true
	if y < 265 and (x < waist[0]+2 or x > waist[1]-2): return true
	if row == 0 and y < 279 and (x < Steps.FRONT_EDGE[frame].x or x >= Steps.FRONT_EDGE[frame].y): return true
	if row == 1 and frame in [4,7] and x < 96 and y < 273: return true
	if row == 5 and frame in [0,3,4] and x < 100 and y < 271: return true
	return row == 7 and frame in [3,7] and x >= 186 and y < 274


## Record the original blue jacket and its border at authoring time, before
## the owner selects a colour. This keeps the curved lower edge of each flap.
func _jacket_hem(source: Image) -> PackedInt32Array:
	var edge := PackedInt32Array()
	edge.resize(source.get_width())
	for x in range(46,234):
		for y in range(278,251,-1):
			var pigment := source.get_pixel(x, y)
			if pigment.a < 0.6 or pigment.b8 < 48 or pigment.b8 < pigment.r8 + 32 or pigment.g8 < pigment.r8 + 15: continue
			for dx in range(-3,4):
				edge[x+dx] = maxi(edge[x+dx], y + (4 if absi(dx) < 2 else 3))
			break
	return edge
