extends SceneTree
## Bake complete 2D costume cels once at authoring time.
## godot --headless --path . --script res://tools/island_avatar/draw_boardwalk.gd
## No rotations, deformation or animation code at run time.
const Steps = preload("res://game/world/boardwalk_steps.gd")
const OUTPUT := "res://assets/characters/boardwalk-boots.png"
const BOOTS := "res://tools/island_avatar/boot-poses.webp"
const STRIDES := "res://assets/characters/walk-stride-calibration.json"
const TILE := Steps.TILE
# x, y, width, height of the single authored shoe and its collar center.
const ART := [
	[64,101,245,186,68], [416,92,259,197,66], [777,73,239,231,111], [1143,74,240,226,100],
	[93,435,177,220,87], [455,424,179,235,89], [792,431,226,227,72], [1158,426,226,226,71],
	[92,804,179,212,89], [458,786,168,230,84], [786,800,233,216,87], [1157,785,225,237,81],
]
const SIZE := [Vector2i(32,24), Vector2i(34,25), Vector2i(29,28), Vector2i(30,26),
	Vector2i(24,25), Vector2i(24,26), Vector2i(28,25), Vector2i(28,26),
	Vector2i(24,25), Vector2i(23,26), Vector2i(28,25), Vector2i(28,26)]
# Half-cycle of contact and weight transfer, then toe-off, passing and reach.
const REACH := [0.875, 0.625, 0.375, 0.125, -0.125, -0.375, -0.625, -0.875,
	-1.045, -1.0, -0.72, -0.29, 0.24, 0.68, 0.95, 1.015]
const RISE := [0, 0, 0, 0, 0, 0, 0, 0, 1, 3, 5, 6, 6, 5, 3, 1]
const INK := Color("#130e1c")
const SOCK := Color("#fffdfdfd")
const CREAM := Color("#ffe7ce")
const TWILL := Color("#edc39c")
const TAN := Color("#c59271")
const FOLD := Color("#946851")
# Trouser openings under the jacket in the eight original walk drawings.
# Measurements are horizontal pixels at y = 267 on the 280 × 360 canvas.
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
const JOIN := (Steps.HEM - Steps.DEST.y) / 2
var sheet := Image.create(TILE.x * 16, TILE.y * 8, false, Image.FORMAT_RGBA8)
var origin: Vector2i
var shade := 1.0
var source := Image.new()
var strides: Dictionary


func _initialize() -> void:
	if source.load_webp_from_buffer(FileAccess.get_file_as_bytes(BOOTS)) != OK or source.get_size() != Vector2i(1448, 1086):
		push_error("Expected the twelve reviewed walking boots")
		quit(1)
		return
	var values: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STRIDES))
	strides = values.directions
	for row in Steps.VIEWS.size():
		for pose in Steps.KEYS:
			origin = Vector2i(pose * TILE.x, row * TILE.y)
			_draw_costume(row, pose)
	var result := sheet.save_png(OUTPUT)
	if result != OK: push_error(error_string(result))
	else: print("Baked 128 boardwalk costume poses")
	quit(0 if result == OK else 1)


func _fill(x: int, y: int, width: int, height: int, color: Color) -> void:
	if width < 1 or height < 1: return
	assert(x >= 0 and x + width <= TILE.x and y >= 0 and y + height <= TILE.y, str([origin, x, y, width, height]))
	sheet.fill_rect(Rect2i(origin + Vector2i(x, y), Vector2i(width, height)), color.darkened(1.0 - shade))


func _illustration(row: int, moment: int) -> int:
	var toe := moment in [8, 9, 10, 11]
	var heel := moment in [14, 15, 0]
	match row:
		0: return 5 if heel else 4
		1, 7: return 7 if heel else 6
		2, 6:
			if moment in [9, 10]: return 2
			if toe or moment == 12: return 3
			return 1 if heel else 0
		3, 5: return 11 if toe else 10
		_: return 9 if toe else 8


func _boot(id: int, flip: bool, x: int, floor_y: int, size: Vector2i) -> void:
	var r: Array = ART[id]
	var image := source.get_region(Rect2i(r[0], r[1], r[2], r[3]))
	var anchor := roundi(float(r[4]) * size.x / r[2])
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	if flip:
		image.flip_x()
		anchor = size.x - anchor
	for iy in size.y:
		for ix in size.x:
			var pixel := image.get_pixel(ix, iy).darkened(1.0 - shade * 0.88)
			pixel.a = 1.0 if pixel.a >= 0.4 else 0.0
			image.set_pixel(ix, iy, pixel)
	var dst := Vector2i(x - anchor, floor_y + 1 - size.y)
	assert(Rect2i(Vector2i.ZERO, TILE).encloses(Rect2i(dst, size)), str([origin, dst, size]))
	sheet.blend_rect(image, Rect2i(Vector2i.ZERO, size), origin + dst)


func _draw_costume(row: int, pose: int) -> void:
	var view: String = Steps.VIEWS[row]
	var facing := Vector2(sin(row * PI / 4), cos(row * PI / 4)).snapped(Vector2.ONE * 0.0001)
	var center := TILE.x / 2 + int([0, 1, 2, 0, 0, 0, -2, -1][row])
	var transfer := Steps.balance(view, pose) / 2.0
	var length := float(strides[view].stride_world) / 4.0 / (2 * 2.4 / 360)
	var figures: Array[Dictionary] = []
	for side: int in [-1, 1]:
		var moment := (pose + (8 if side == 1 else 0)) % 16
		var ahead := float(REACH[moment]) * length
		var lateral := side * (10 + 3 * absf(facing.y))
		var x := roundi(center + facing.x * ahead + facing.y * lateral - transfer.x)
		var depth := facing.y * ahead - facing.x * lateral
		var weight := minf(48, 45.3 + depth * 0.265)
		var hip := roundi(center + side * facing.y * 9.5)
		figures.append({
			"x": x, "y": mini(48, roundi(weight + transfer.y)) - RISE[moment], "moment": moment,
			"depth": depth, "hip": hip, "side": side,
		})
	if figures[0].depth > figures[1].depth: figures.reverse()
	var waist: Array = WAIST[row][pose / 2]
	var sides := Vector2i(roundi((waist[0] - Steps.DEST.x) * 0.5), roundi((waist[1] - Steps.DEST.x) * 0.5))
	for i in 2:
		var foot := figures[i]
		var moment: int = foot.moment
		var x: int = foot.x
		var floor_y: int = foot.y
		var hip: int = foot.hip
		var stride := roundi((x - hip) * 0.39 + facing.x * RISE[moment] * 0.65)
		foot.knee = hip + clampi(stride, -12, 12)
		foot.hem = 16 - roundi(RISE[moment] * 0.32) - (1 if i == 0 else 0)
		shade = 0.85 if i == 0 else 1.0
		var shoe := _illustration(row, moment)
		var size: Vector2i = SIZE[shoe] - (Vector2i(2, 3) if i == 0 else Vector2i(0, 1))
		size.y = mini(size.y, floor_y - foot.hem - 1)
		size.x = mini(size.x, roundi(SIZE[shoe].x * size.y / float(SIZE[shoe].y) * 1.10))
		var top := floor_y + 1 - size.y
		# A foreshortened leg must still enter the boot. Constrain the knee
		# to the visible length of the shin, including the two underlaps.
		var reach := maxi(5, top - int(foot.hem) + 4)
		foot.knee = clampi(foot.knee, x - reach, x + reach)
		_leg(foot, top)
		_boot(shoe, facing.x < 0, x, floor_y, size)
	shade = 1.0
	_shorts(figures, sides)


func _leg(foot: Dictionary, top: int) -> void:
	# The inner edge of the collar is a few pixels below the top of the shoe.
	# Finish the calf inside this opening, even on the highest passing frame.
	var cuff: int = foot.hem
	var knee: int = foot.knee
	var heel: int = foot.x
	for y in range(cuff - 3, top + 5):
		var t := clampf(inverse_lerp(cuff - 2.0, top + 2.0, y), 0.0, 1.0)
		var leg := roundi(lerpf(knee, heel, t))
		var w := 8 if y < top else 7 if y < top + 2 else 5
		var edge := 1 if absi(knee - heel) > top - cuff + 1 else 0
		_fill(leg - w - edge, y, 2 * (w + edge) + 1, 1, INK)
		# Alpha 253 is the authoring channel for skin. Red holds its value.
		var light := 0.91 if y <= cuff + 1 else 1.0
		_fill(leg - w + 2, y, 2 * w - 3, 1, SOCK.darkened(1.0 - light))
		_fill(leg - w + 2, y, 1, 1, SOCK.darkened(0.24))
		_fill(leg + w - 3, y, 2, 1, SOCK.darkened(0.16))


func _shorts(figures: Array[Dictionary], sides: Vector2i) -> void:
	var far := figures[0]
	var near := figures[1]
	var opening := (sides.x + sides.y) / 2
	var left_near: bool = near.knee < far.knee
	var divide := opening + (2 if left_near else -2)
	for i in 2:
		var foot := figures[i]
		var left: bool = (i == 1) == left_near
		var outer := sides.x if left else sides.y
		var sign_x := -1 if left else 1
		var hem: int = foot.hem
		var knee: int = foot.knee
		var lip := clampi(roundi((foot.knee - foot.hip) * 0.16), -2, 2)
		for y in range(JOIN - 3, hem + 1):
			var t := smoothstep(float(JOIN) - 0.5, float(hem), y)
			var a := roundi(lerpf(outer, knee + sign_x * 10, t)) - sign_x * maxi(JOIN - y, 0) * 2
			var slope := absf(outer - knee - sign_x * 10) / (hem - JOIN + 1.0)
			var b := roundi(lerpf(divide - sign_x * 2, knee - sign_x * 9, t))
			if y == hem:
				a -= sign_x * 2
				b += sign_x * 2
			var lo := mini(a, b)
			var hi := maxi(a, b)
			for x in range(lo, hi + 1):
				var below := hem - y
				var fold := below - roundi(lip * (x - knee) / 12.0)
				var edge := mini(x - lo, hi - x)
				if y < JOIN and absi(x - a) < 2: continue
				var color := TWILL
				if below <= 1 or fold <= 0 or edge < 2 or (absi(x - a) < 1.25 * slope + 1 and y >= JOIN):
					color = INK
				elif edge == 2 or fold == 2 or (y == JOIN - 3 and edge < 6):
					color = TAN
				elif i == 0 and abs(x - b) <= 5:
					color = FOLD
				elif absi(x - knee + 3) < 3 and fold == 3:
					color = CREAM
				if i == 0: color = color.darkened(0.1)
				if y < JOIN and abs(x - b) <= 2: color = FOLD
				_fill(x, y, 1, 1, color)
