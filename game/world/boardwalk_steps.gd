extends RefCounted
## Extra costume exposure between consecutive whole-body drawings. The
## distance clock belongs to the walker. Here the two gaiters and both boots
## are ONE painted cel, always in the same view as the coat and camera.
const PATH := "res://assets/characters/boardwalk-boots.png"
const TILE := Vector2i(112, 52)
const CANVAS := Vector2i(280, 360)
const DEST := Vector2i(28, 248)
const HEM := 268
# Keep the tips of the jacket and the hand on the outside of the
# drawing. The cuffs meet the inside of each original jacket at the waist.
const FRONT_EDGE := [
	Vector2i(106, 173), Vector2i(106, 173), Vector2i(107, 176), Vector2i(104, 177),
	Vector2i(108, 174), Vector2i(107, 174), Vector2i(108, 176), Vector2i(105, 177),
]
const CLEAR := Rect2i(0, HEM, CANVAS.x, CANVAS.y - HEM)
const CLOTH := Rect2i(0, 262, CANVAS.x, CANVAS.y - 262)
const KEYS := 16
const VIEWS := ["front", "front_right", "right", "back_right", "back", "back_left", "left", "front_left"]
# Low on the loaded step, high just after passing. Measured in canvas pixels.
const HEIGHT := [0, -2, -2, -1, 1, 3, 3, 1]
const SHIFT := [0, -1, -2, -3, -3, -2, -1, 0, 0, 1, 2, 3, 3, 2, 1, 0]
var sheet: Image


func _init(path := PATH) -> void:
	if not ResourceLoader.exists(path): return
	var texture := load(path) as Texture2D
	if texture == null or texture.get_size() != Vector2(TILE * Vector2i(KEYS, VIEWS.size())): return
	var data := texture.get_image()
	if data == null or data.is_empty() or (data.is_compressed() and data.decompress() != OK): return
	data.convert(Image.FORMAT_RGBA8)
	sheet = data


static func exposure(distance: float, period: float) -> int:
	if not is_finite(distance) or not is_finite(period) or period <= 0: return 0
	return clampi(floori(fposmod(distance, period) * KEYS / period), 0, KEYS - 1)


static func balance(view: String, pose: int) -> Vector2:
	var row := VIEWS.find(view)
	if row == -1 or pose < 0 or pose >= KEYS: return Vector2.ZERO
	return Vector2(roundf(cos(row * PI / 4) * SHIFT[pose]), HEIGHT[pose % 8])


func _clear_previous(canvas: Image, row: int, frame: int) -> void:
	var left := 0
	var right := CANVAS.x
	var height := 0
	if row == 0:
		var edges: Vector2i = FRONT_EDGE[frame]
		left = edges.x
		right = edges.y
		height = 11
	elif row == 1 and frame in [4, 7]:
		left = 96
		height = 4
	elif row == 5 and frame in [0, 3, 4]:
		left = 100
		height = 2
	elif row == 7 and frame in [3, 7]:
		right = 186
		height = 5
	if height > 0:
		canvas.fill_rect(Rect2i(left, HEM, right - left, height), Color.TRANSPARENT)
		canvas.fill_rect(Rect2i(0, HEM + height, CANVAS.x, CANVAS.y - HEM - height), Color.TRANSPARENT)
	else:
		canvas.fill_rect(CLEAR, Color.TRANSPARENT)


func draw_pose(canvas: Image, view: String, pose: int, skin: Color, coat: Image = null) -> void:
	var row := VIEWS.find(view)
	if sheet == null or row < 0 or pose < 0 or pose >= KEYS or canvas.get_size() != CANVAS: return
	var cel := sheet.get_region(Rect2i(TILE * Vector2i(pose, row), TILE))
	# Only the 112 × 52 tile is scanned, once per cache miss. Authored
	# channel 253 marks skin unambiguously, including the far-side shadow.
	var pixels := cel.get_data()
	for a in range(3, pixels.size(), 4):
		if pixels[a] != 253: continue
		var light := pixels[a - 3]
		pixels[a - 3] = roundi(light * skin.r)
		pixels[a - 2] = roundi(light * skin.g)
		pixels[a - 1] = roundi(light * skin.b)
		pixels[a] = 255
	cel.set_data(TILE.x, TILE.y, false, Image.FORMAT_RGBA8, pixels)
	cel.resize(TILE.x * 2, TILE.y * 2, Image.INTERPOLATE_NEAREST)
	_clear_previous(canvas, row, pose / 2)
	canvas.blend_rect(cel, Rect2i(Vector2i.ZERO, TILE * 2), DEST)
	if coat != null: canvas.blend_rect(coat, CLOTH, CLOTH.position)
