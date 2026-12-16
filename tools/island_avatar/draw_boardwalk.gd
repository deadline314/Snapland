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
const INK := Color("#161425")
const SOCK := Color("#fffdfdfd")
const CREAM := Color("#ffdba2")
const TWILL := Color("#edbd84")
const TAN := Color("#ca925f")
const FOLD := Color("#8c6142")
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


func _boot(id: int, flip: bool, x: int, floor_y: int) -> void:
	var r: Array = ART[id]
	var image := source.get_region(Rect2i(r[0], r[1], r[2], r[3]))
	var size: Vector2i = SIZE[id]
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
		var hip := roundi(center + side * facing.y * 9.0 + side * absf(facing.x) * 2.5)
		figures.append({
			"x": x, "y": mini(48, roundi(weight + transfer.y)) - RISE[moment], "moment": moment,
			"depth": depth, "hip": hip, "side": side,
		})
	if figures[0].depth > figures[1].depth: figures.reverse()
	for i in 2:
		var foot := figures[i]
		var moment: int = foot.moment
		var x: int = foot.x
		var floor_y: int = foot.y
		var hip: int = foot.hip
		shade = 0.84 if i == 0 else 1.0
		var stride: int = clampi(roundi((x - hip) * 0.44 + facing.x * RISE[moment] * 0.75), -11, 11)
		var hem := 14 - roundi(RISE[moment] * 0.19) - (1 if moment >= 9 else 0)
		var cuff_x := hip + stride
		var shoe := _illustration(row, moment)
		var ankle := maxi(hem + 1, floor_y - SIZE[shoe].y + 7)
		for y in range(hem - 3, ankle + 1):
			var leg := roundi(lerpf(cuff_x, x, inverse_lerp(hem - 3.0, ankle, y)))
			var w := 8 if y <= ankle - 2 else 7
			_fill(leg - w, y, 2 * w + 1, 1, INK)
			# Alpha 253 is the authoring channel for skin. Red holds its value.
			_fill(leg - w + 2, y, 2 * w - 3, 1, SOCK.darkened(0.20 if y <= hem + 2 else 0.06))
			_fill(leg - w + 2, y, 2, 1, SOCK.darkened(0.26))
			_fill(leg + w - 2, y, 1, 1, SOCK.darkened(0.19))
		# Shorts widen towards the folded edge, the back cuff passing behind.
		for y in range(7, hem + 2):
			var t := inverse_lerp(7.0, hem + 1, y)
			var seam := roundi(lerpf(hip, cuff_x, t))
			var w := 11 if t <= 0.74 else 10 if y == hem - 1 else 9 if y == hem else 6
			_fill(seam - w, y, 2 * w + 1, 1, INK)
			if y < hem:
				_fill(seam - w + 2, y, 2 * w - 3, 1, TAN)
				_fill(seam - w + 4, y, 2 * w - 6, 1, TWILL)
				if y == hem - 1: _fill(seam - w + 6, y, 8, 1, CREAM)
		_boot(shoe, facing.x < 0, x, floor_y)
	shade = 1.0
	var spread := roundi(7 + absf(facing.y) * 5)
	for y in range(7, 12):
		var w := maxi(3, spread - (y - 7) * 2)
		_fill(center - w, y, w * 2 + 1, 1, TWILL if y <= 9 else TAN)
	_fill(center - 1, 9, 2, 3, FOLD)
	_fill(center - 2, 11, 4, 1, INK)
	_fill(center - 1, 10, 2, 1, FOLD)
