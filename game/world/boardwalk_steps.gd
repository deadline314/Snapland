extends RefCounted
## Whole paired costumes registered to complete source poses. No leg
## geometry, pivots or colour guessing on the game thread.
const Fingerprint = preload("res://game/world/avatar_lookups.gd")
const BINDINGS := "res://assets/characters/boardwalk-steps.json"
const PATH := "res://assets/characters/boardwalk-boots.png"
const TILE := Vector2i(200, 92)
const CANVAS := Vector2i(280, 360)
const DEST := Vector2i(40, 260)
const PALETTE := 2
const KEEP := 251
const OPEN := 252
const DYE := 253
# Keep the tips of the jacket and the hand on the outside of the
# drawing. The cuffs meet the inside of each original jacket at the waist.
const FRONT_EDGE := [
	Vector2i(106, 173), Vector2i(106, 173), Vector2i(107, 176), Vector2i(104, 177),
	Vector2i(108, 174), Vector2i(107, 174), Vector2i(108, 176), Vector2i(105, 177), Vector2i(106, 174),
]
const CLOTH := Rect2i(0, 262, CANVAS.x, CANVAS.y - 262)
const KEYS := 16
const VIEWS := ["front", "front_right", "right", "back_right", "back", "back_left", "left", "front_left"]
# Column order on the original contact sheets is not timing. Anchor the
# camera hand opposite the loaded foot. Both hands meet at each pass.
const HOLD := 8
const ORDER := {
	"front": [3, 6, 5, 4, 1, 0, 7, 2],
	"front_right": [4, 0, 1, 5, 2, 6, 3, 7],
	"right": [6, 5, 4, 2, 0, 1, 3, 7],
	"back_right": [4, 3, 7, 6, 2, 5, 1, 0],
	"back": [6, 2, 7, 4, 0, 1, 3, 5],
	"back_left": [7, 2, 6, 3, 4, 0, 1, 5],
	"left": [6, 4, 5, 3, 2, 1, 0, 7],
	"front_left": [1, 4, 0, 3, 7, 2, 6, 5],
}
# Low on the loaded step, high just after passing. Measured in canvas pixels.
const HEIGHT := [0, -2, -2, -1, 1, 3, 3, 1]
const SHIFT := [0, -1, -2, -3, -3, -2, -1, 0, 0, 1, 2, 3, 3, 2, 1, 0]
var sheet: Image
var _sources := {}


func _init(path := PATH, manifest := BINDINGS) -> void:
	if not ResourceLoader.exists(path) or not FileAccess.file_exists(manifest): return
	var file := FileAccess.open(manifest, FileAccess.READ)
	if file == null or file.get_length() > 16384: return
	var contract := JSON.new()
	if contract.parse(file.get_as_text()) != OK or not contract.data is Dictionary: return
	var binding: Dictionary = contract.data
	if binding.get("palette") != PALETTE or not binding.get("sources") is Dictionary: return
	if binding.get("order") != timing_signature(): return
	for view: String in VIEWS:
		var family: Variant = binding.sources.get(view)
		if not family is Array or family.size() != source_count(view): return
		for fingerprint in family:
			if not fingerprint is String or fingerprint.length() != 64: return
	var texture := load(path) as Texture2D
	if texture == null or texture.get_size() != Vector2(TILE * Vector2i(KEYS, VIEWS.size())): return
	var data := texture.get_image()
	if data == null or data.is_empty() or (data.is_compressed() and data.decompress() != OK): return
	data.convert(Image.FORMAT_RGBA8)
	if checksum(data) != binding.get("sheet"): return
	sheet = data
	_sources = binding.sources


static func checksum(image: Image) -> String:
	return Fingerprint.digest(image.get_data())


func fits(view: String, frame: int, image: Image) -> bool:
	return sheet != null and frame >= 0 and frame < source_count(view) and _sources.has(view) \
		and image != null and checksum(image) == _sources[view][frame]


static func source_count(view: String) -> int:
	return 9 if view == "front" else 8


static func source_frame(view: String, step: int) -> int:
	if step < 0 or step >= KEYS or not ORDER.has(view): return -1
	if view == "front" and step in [4, 12]: return HOLD
	return ORDER[view][step / 2]


static func timing_signature() -> String:
	var sequence := PackedByteArray()
	for view: String in VIEWS:
		for step in KEYS: sequence.append(source_frame(view, step))
	return sequence.hex_encode().sha256_text()


static func exposure(distance: float, period: float) -> int:
	if not is_finite(distance) or not is_finite(period) or period <= 0: return 0
	return clampi(floori(fposmod(distance, period) * KEYS / period), 0, KEYS - 1)


static func balance(view: String, pose: int) -> Vector2:
	var row := VIEWS.find(view)
	if row == -1 or pose < 0 or pose >= KEYS: return Vector2.ZERO
	return Vector2(roundf(cos(row * PI / 4) * SHIFT[pose]), HEIGHT[pose % 8])


func draw_pose(canvas: Image, view: String, pose: int, skin: Color, coat: Image = null) -> void:
	var row := VIEWS.find(view)
	if sheet == null or row < 0 or pose < 0 or pose >= KEYS or canvas.get_size() != CANVAS: return
	var cel := sheet.get_region(Rect2i(TILE * Vector2i(pose, row), TILE))
	var pixels := cel.get_data()
	# Hand and jacket coverage belongs to each drawing. A straight
	# horizontal crop would truncate fingertips or leave a second cuff.
	var coverage := pixels.duplicate()
	for a in range(3, pixels.size(), 4):
		match pixels[a]:
			KEEP: coverage[a] = 0
			OPEN: pixels.encode_u32(a-3, 0)
			DYE:
				var light := pixels[a-3]
				pixels[a-3] = roundi(light * skin.r)
				pixels[a-2] = roundi(light * skin.g)
				pixels[a-1] = roundi(light * skin.b)
				pixels[a] = 255
	var stencil := Image.create_from_data(TILE.x, TILE.y, false, Image.FORMAT_RGBA8, coverage)
	cel.set_data(TILE.x, TILE.y, false, Image.FORMAT_RGBA8, pixels)
	if source_frame(view, pose) == HOLD:
		# The standing sheet has faint pixels outside the boot plate.
		# Remove that padding before fitting the walking soles.
		canvas.fill_rect(Rect2i(0, CLOTH.position.y, DEST.x, CLOTH.size.y), Color.TRANSPARENT)
		canvas.fill_rect(Rect2i(DEST.x + TILE.x, CLOTH.position.y, CANVAS.x - DEST.x - TILE.x, CLOTH.size.y), Color.TRANSPARENT)
		canvas.fill_rect(Rect2i(0, DEST.y + TILE.y, CANVAS.x, CANVAS.y - DEST.y - TILE.y), Color.TRANSPARENT)
	canvas.blit_rect_mask(cel, stencil, Rect2i(Vector2i.ZERO, TILE), DEST)
	if coat != null: canvas.blend_rect(coat, CLOTH, CLOTH.position)
