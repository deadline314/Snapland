extends RefCounted
## Prepare the stolen item once per encounter. The sprite frame drives
## drawing, facing and the shadow without any per-step pixel reads.
const Sketch = preload("res://game/world/thief_sprites.gd")
const Cast = preload("res://game/world/cast_proportions.gd")
const PATH := "res://assets/characters/masquerade.webp"
const LOOT := Sketch.LOOT
const CELL := Vector2i(180, 210)
const SHEET := Vector2i(5, 5)
const SOLE := 200
const STANDING := 168.0
const HEIGHT := Cast.HERO_STANDING / Cast.HERO_CANVAS * 2.35
enum { STAND, LOOK, TAUNT, HOP, DIZZY, SHEEPISH, RUN }
const PUFF := 16
const ITEM := 20
const STEPS := PUFF - RUN
const CYCLE := 1.52
## Heel, weight transfer, compression, toe, flight. Each half has a different
## leading leg. Intervals follow the painted sole travel (about 0.22 m to plant).
const STOPS := [0.0, 0.19, 0.30, 0.47, 0.62, 0.76, 0.96, 1.08, 1.24, 1.38]
const QUIET := [0, 1, 2, 3, 3, 5, 6, 7, 8, 8]
const CLASSIC := [Sketch.STAND, Sketch.LOOK, Sketch.TAUNT, Sketch.HOP, Sketch.DIZZY, Sketch.LOOK]
const SACK := [Vector2i(34, 107), Vector2i(35, 110), Vector2i(34, 104), Vector2i(35, 94)]
const ICON_SIZE := 56

var painted := false
var centre_to_sole := 0.0
var _kind := ""
var _path: String


func _init(path := PATH) -> void:
	_path = path


static func rect(index: int) -> Rect2i:
	return Rect2i(Vector2i(index % SHEET.x, index / SHEET.x) * CELL, CELL)


static func valid_page(image: Image) -> bool:
	if image == null or image.get_size() != CELL * SHEET or image.is_compressed():
		return false
	for i in ITEM + LOOT.size():
		var used := image.get_region(rect(i)).get_used_rect()
		if used.size.x < 16 or used.size.y < 16 or not Rect2i(Vector2i.ONE, CELL - Vector2i.ONE * 2).encloses(used):
			return false
		if i < PUFF and (used.size.y < 130 or used.size.y > 194):
			return false
		if i >= ITEM and (used.size.x > ICON_SIZE or used.size.y > ICON_SIZE):
			return false
	return true


static func _source(path: String) -> Image:
	if not ResourceLoader.exists(path): return null
	var sheet := load(path) as Texture2D
	if sheet == null: return null
	var pixels := sheet.get_image()
	if pixels == null: return null
	if pixels.is_compressed() and pixels.decompress() != OK: return null
	if not valid_page(pixels): return null
	if pixels.get_format() != Image.FORMAT_RGBA8: pixels.convert(Image.FORMAT_RGBA8)
	return pixels


static func portrait(pose: int) -> Texture2D:
	var image := _source(PATH)
	if image != null:
		return ImageTexture.create_from_image(image.get_region(rect(pose)))
	var original := AtlasTexture.new()
	original.atlas = Sketch.atlas()
	original.region = Rect2(Vector2(CLASSIC[pose] * Sketch.CELL.x, 0), Vector2(Sketch.CELL))
	return original


static func gait(travel: float, quiet: bool) -> int:
	var at := fposmod(travel, CYCLE)
	for i in range(STEPS - 1, 0, -1):
		if at >= STOPS[i]: return RUN + (int(QUIET[i]) if quiet else i)
	return RUN


func show_pose(sprite: Sprite3D, kind: String, pose: int) -> void:
	if _kind != kind or sprite.texture == null:
		_kind = kind
		_dress(sprite, Sketch.loot_index(kind))
	if painted:
		if sprite.frame != pose: sprite.frame = pose
		return
	var legacy: int
	if pose >= PUFF:
		legacy = Sketch.PUFF_A if pose < PUFF + 2 else Sketch.PUFF_B
	elif pose >= RUN:
		legacy = Sketch.RUN_A if pose < RUN + STEPS / 2 else Sketch.RUN_B
	else:
		legacy = CLASSIC[pose]
	var coords := Vector2i(legacy, Sketch.loot_index(kind))
	if sprite.frame_coords != coords: sprite.frame_coords = coords


func _dress(sprite: Sprite3D, item: int) -> void:
	var image := _source(_path)
	painted = image != null
	sprite.frame = 0
	if not painted:
		push_warning("Masked visitor page unavailable. Using the original poses.")
		var rows := Sketch.visible_rows()
		sprite.hframes = Sketch.POSE_COUNT
		sprite.vframes = LOOT.size()
		sprite.pixel_size = HEIGHT / float(rows.y - rows.x + 1)
		centre_to_sole = rows.y + 1.0 - Sketch.CELL.y * 0.5
		sprite.texture = Sketch.atlas()
		return
	var page := image.get_region(Rect2i(Vector2i.ZERO, CELL * Vector2i(SHEET.x, ITEM / SHEET.x)))
	var icon := Rect2i(rect(ITEM + item).get_center() - Vector2i.ONE * (ICON_SIZE / 2), Vector2i.ONE * ICON_SIZE)
	for i in PUFF:
		# The player has the loot back in both caught poses.
		if i == DIZZY or i == SHEEPISH: continue
		var pin: Vector2i = SACK[i] if i < RUN else Vector2i(33, 90)
		page.blend_rect(image, icon, rect(i).position + pin - icon.size / 2)
	sprite.hframes = SHEET.x
	sprite.vframes = ITEM / SHEET.x
	sprite.pixel_size = HEIGHT / STANDING
	centre_to_sole = SOLE - CELL.y * 0.5
	sprite.texture = ImageTexture.create_from_image(page)


func release(sprite: Sprite3D) -> void:
	sprite.texture = null
	_kind = ""
	painted = false
	centre_to_sole = 0.0
