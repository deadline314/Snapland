extends RefCounted
## A group photograph is wide and a sticker is tall. So the sticker machine gets the
## whole picture mounted on a backdrop, and three tall pieces of it to choose from.
const Stamps := preload("res://game/photo/stamp_book.gd")
const TALL := Vector2i(576, 720)
const MOUNT := 0.92
const RIM := 7
## Where in the width the three pieces have their middle.
const PIECES := [0.5, 0.24, 0.76]
const NAMES: PackedStringArray = ["整張", "中間", "左邊", "右邊"]


## Textures for PhotoPark.open_shots, the whole picture first.
static func of(picture: Image, zone: String) -> Array:
	var shots := [ImageTexture.create_from_image(mounted(picture, zone))]
	for middle: float in PIECES: shots.append(ImageTexture.create_from_image(piece(picture, middle)))
	return shots


static func piece(picture: Image, middle: float) -> Image:
	var wide := mini(picture.get_width(), roundi(float(picture.get_height()) * TALL.x / TALL.y))
	var cut := picture.get_region(Rect2i(clampi(roundi(middle * picture.get_width() - wide * 0.5), 0, picture.get_width() - wide), 0, wide, picture.get_height()))
	cut.resize(TALL.x, TALL.y, Image.INTERPOLATE_LANCZOS)
	return cut


static func mounted(picture: Image, zone: String) -> Image:
	var sheet := Image.create_empty(TALL.x, TALL.y, false, Image.FORMAT_RGBA8)
	var art := Stamps.art("bg_" + zone)
	if art != null:
		var cloth := art.get_image()
		if cloth.is_compressed(): cloth.decompress()
		cloth.convert(Image.FORMAT_RGBA8)
		cloth.resize(TALL.x, TALL.y, Image.INTERPOLATE_LANCZOS)
		sheet = cloth
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_RGBA8)
	var wide := roundi(TALL.x * MOUNT) - RIM * 2
	small.resize(wide, roundi(float(wide) * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
	var at := Vector2i((TALL.x - wide) / 2, (TALL.y - small.get_height()) / 2)
	sheet.fill_rect(Rect2i(at, small.get_size()).grow(RIM), Color("#fffaf2"))
	sheet.blit_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), at)
	return sheet
