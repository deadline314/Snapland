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
	[[105,172], [106,172], [109,175], [106,174], [111,172], [107,171], [107,174], [103,172]],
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
		for frame in 8:
			var reference := actor._walk_pose_image(view, frame)
			sources.append(actor.head_source_signature(reference))
			for sub in 2:
				var key := frame * 2 + sub
				var cel := _draw(row, key)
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
	bindings.store_line(JSON.stringify({"sources":signatures, "palette": Steps.PALETTE, "sheet": Steps.checksum(plate)}, "\t"))
	bindings.close()
	print("Drew 128 paired costume cels for 64 complete source drawings")
	quit(0)


func _draw(row: int, key: int) -> Image:
	var view: String = Steps.VIEWS[row]
	var heading := Vector2(sin(row * PI / 4), cos(row * PI / 4)).snapped(Vector2.ONE * 0.0001)
	var movement := Steps.balance(view, key)
	var waist: Array = WAIST[row][key / 2]
	var centre: float = 140.0 + 0.35 * ((waist[0] + waist[1]) * 0.5 - 140)
	var span := float(strides[view].stride_world) * 360.0 / (4.0 * 2.4)
	var feet: Array[Dictionary] = []
	for side in [-1, 1]:
		var moment := posmod(key + (8 if side > 0 else 0), 16)
		var reach := float(REACH[moment]) * span
		var separation: float = side * 23.0
		var depth := heading.y * reach - heading.x * separation
		var x := roundi(140 + heading.x * reach + heading.y * separation - movement.x)
		var depth_step := clampf(-depth * (0.37 if absf(heading.x) > 0.9 else 0.51), 0.0, 19.0)
		var size: float = 0.97 - depth_step * 0.012 - LIFT[moment] * 0.005
		var y := clampi(roundi(343.0 - depth_step + movement.y - LIFT[moment] * (0.75 - depth_step * 0.028)), 321, 344)
		var hip := roundi(centre + side * heading.y * 17.5)
		var stamp := Art.stamp(mini(row, 8-row), moment)
		var ankle := Vector2i(x, y - roundi((stamp[1] - 6) * size))
		var travel := (x - hip) * 0.49 + heading.x * float(KNEE[moment])
		var knee := hip + clampi(roundi(travel), -24, 24)
		var hem := clampi(278 + roundi(heading.y * side) - roundi(LIFT[moment] * 0.28), 274, maxi(275,ankle.y - 11))
		var extension := clampi(ankle.y - hem + 3, 9, 23)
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
	_finish_plate(drawing, row, key, waist)
	return drawing


func _stocking(leg: Dictionary, far: bool) -> String:
	var x: int = leg.knee
	var y: int = leg.hem
	var a: Vector2i = leg.ankle
	# Green is the dye channel in the sketch. Its lightness alone is
	# exported, so a blue coat or a brown boot cannot steal the skin dye.
	var width := 10 if far else 11
	var path := "M%d %d Q%d %d %d %d L%d %d Q%d %d %d %d Z" % [
		x - width, y-5, x-width, y+2, a.x-width, a.y+3,
		a.x+width, a.y+4, x+width+1, y+1, x+width, y-5]
	var color := "#00e500" if far else "#00ff00"
	var stroke := Art.path(path, color)
	stroke += Art.line("M%d %d L%d %d" % [x-8, y-2, a.x-8, a.y], "#00aa00" if far else "#00d000", 2.8)
	return stroke + Art.line(path, INK, 3.8)


func _trousers(waist: Array, feet: Array[Dictionary], row: int, layer: int) -> String:
	var left: int = waist[0] + 2
	var right: int = waist[1] - 2
	var centre := (left + right) / 2
	var near_on_left: bool = feet[1].knee < feet[0].knee
	var order := feet.duplicate()
	if near_on_left: order.reverse()
	var seam := clampi(roundi((order[0].knee + order[1].knee + centre) / 3.0), left+21, right-21)
	var draw := ""
	# Keep the fabric closed all the way round the pelvis, even when the
	# nearest thigh covers the far one at passing.
	if layer == 0:
		draw += Art.path("M%d 254 L%d 254 L%d 268 Q%d 277 %d 268 Z" % [left,right,right,centre,left],"url(#trousers)")
	var foot := feet[layer]
	var on_left: bool = (layer == 1) == near_on_left
	var outside := left if on_left else right
	var direction := 1 if on_left else -1
	var inner: int = seam + (4 * direction if layer == 1 else 0)
	var knee: int = foot.knee
	var h: int = maxi(foot.hem,276)
	var tilt := clampi(roundi((knee - (outside+inner)*0.5) * direction * 0.27), -4, 4)
	var x0 := clampi(knee - 18 * direction, outside-10, outside+10)
	var x1 := knee + 18 * direction
	# A round cuff is tangent to the outer seam on the lifted side.
	var corner := 4 * direction
	var y0 := h-tilt
	var y1 := h+tilt
	var yoke := 267
	var lift: bool = foot.moment in [15,0,1] if row in [0,1,7] else foot.moment in [7,8,9] and row in [3,4,5]
	var arc := -7 if lift else 3
	var path := "M%d 252 L%d %d Q%d %d %d %d Q%d %d %d %d" % [
		outside,outside,yoke, (outside+x0)/2,maxi(yoke,y0-7),x0,y0-3,x0,y0,x0+corner,y0]
	path += " Q%d %d %d %d Q%d %d %d %d" % [knee,h+arc,x1-corner,y1,x1,y1,x1,y1-3]
	path += " Q%d %d %d %d L%d 251 Z" % [(x1+inner)/2,maxi(264,y1-8),inner,yoke-3,inner]
	draw += Art.path(path, "url(#trousers)", INK, 3.9)
	if layer == 1 and h > 272:
		draw += Art.line("M%d %d Q%d %d %d %d" % [knee-direction*7,h-4-tilt/2,knee,h-4+arc,knee+direction*7,h-4+tilt/2], "#ffe2be", 1.7)
	return draw


func _finish_plate(cel: Image, row: int, key: int, waist: Array) -> void:
	var pixels := cel.get_data()
	for y in Steps.TILE.y:
		for x in Steps.TILE.x:
			var X := 40 + x
			var Y := 260 + y
			var at := (y * Steps.TILE.x + x) * 4
			# Jacket tips, fingertips and pockets stay on their original layer.
			if _foreground(row, key / 2, waist, X, Y):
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
			var brush := posmod(((x / 2 * 23 + y / 2 * 17) ^ (x * 11 + y / 3 * 7)) * 7, 15) - 7
			for ch in 3: pixels[at+ch] = clampi(pixels[at+ch] + brush, 0, 255)
	cel.set_data(Steps.TILE.x, Steps.TILE.y, false, Image.FORMAT_RGBA8, pixels)


func _foreground(row: int, frame: int, waist: Array, x: int, y: int) -> bool:
	if y < 263: return true
	if y < 268 and (x < waist[0]+5 or x > waist[1]-5): return true
	if row == 0 and y < 279 and (x < Steps.FRONT_EDGE[frame].x or x >= Steps.FRONT_EDGE[frame].y): return true
	if row == 1 and frame in [4,7] and x < 96 and y < 273: return true
	if row == 5 and frame in [0,3,4] and x < 100 and y < 271: return true
	return row == 7 and frame in [3,7] and x >= 186 and y < 274
