extends RefCounted
## How the player's own paper doll poses for a picture. Every photo in the park,
## on a ride or in a sticker machine, dresses the same doll through here, so a
## new coat shows up in all of them.
const Catalog := preload("res://game/rides/ride_catalog.gd")
const Residents := preload("res://game/world/residents.gd")
const AvatarRenderer := preload("res://game/world/avatar_renderer.gd")

## id: [button name, action, direction, frame]. "caught" is what the camera gets
## when nobody was ready.
const POSES := {
	"cheer": ["歡呼", "celebrate", "front_left", 0],
	"wave": ["揮手", "wave", "front_left", 3],
	"camera": ["也拍你", "photograph", "front", 3],
	"duck": ["躲起來", "jump", "front", 6],
	"shy": ["閉眼笑", "wave", "front", 3],
	"plain": ["站好", "idle", "front", 0],
	"caught": ["沒準備好", "idle", "left", 3],
	"sit": ["", "sit", "front", 0],
}
const STUDIO := ["plain", "shy", "wave", "camera", "duck", "cheer"]
const METRES := 1.75
## The doll's canvas is 360 px tall and the body fills about this much of it.
const BODY_PIXELS := 300.0
## A pose in a seat keeps the sitting picture's lap and legs, and takes the standing
## one down to its belt (first number) with the coat beside it down to the second.
## A rider caught unaware just sits.
const BELTS := {"cheer": [249, 272], "plain": [249, 272], "wave": [249, 272], "camera": [262, 285], "shy": [262, 285], "duck": [292, 310]}
## In the sitting picture: the belt, the lap between the hands, the knees without
## the hands on them, and the row where the boots start.
const BELT := 246
const LAP := Rect2i(114, 243, 50, 19)
const KNEES := Rect2i(88, 262, 103, 28)
## Where the coat hangs open over the shorts of the standing picture.
const COAT := Vector2i(122, 160)
## The people of the rides in their seats; whoever stands on a ride has no such picture.
const SEATED := "res://assets/characters/riders/%s.webp"

static var _renderer: RefCounted


## `renderer` is whoever has already dressed this doll; the fitting room brings its own.
static func texture(pose: String, appearance: Dictionary, equipped: Dictionary, renderer: RefCounted = null) -> Texture2D:
	var row: Array = POSES.get(pose, POSES.plain)
	if renderer == null:
		if _renderer == null: _renderer = AvatarRenderer.new()
		renderer = _renderer
	var worn := equipped.duplicate()
	worn["photo"] = pose if POSES.has(pose) else "plain"
	return renderer.texture(appearance, worn, row[2], row[3], row[1])


static func dress(figure: Sprite3D, pose: String, appearance: Dictionary, equipped: Dictionary) -> void:
	# A ride may have cut the last pose off at the bar.
	figure.region_enabled = false
	figure.texture = texture(pose, appearance, equipped)
	figure.pixel_size = METRES / BODY_PIXELS
	figure.offset = Vector2(0, figure.texture.get_height() * 0.5 - 24.0)


## The same pose for somebody who stays in their seat, legs and all.
static func dress_seated(figure: Sprite3D, pose: String, appearance: Dictionary, equipped: Dictionary) -> void:
	dress(figure, "sit", appearance, equipped)
	if not BELTS.has(pose): return
	var legs := figure.texture.get_image()
	var top := texture(pose, appearance, equipped).get_image()
	if legs.is_empty() or top.is_empty(): return
	for part: Image in [legs, top]:
		if part.is_compressed(): part.decompress()
		part.convert(Image.FORMAT_RGBA8)
	var whole := Image.create(legs.get_width(), legs.get_height(), false, Image.FORMAT_RGBA8)
	for part: Rect2i in [LAP, KNEES, Rect2i(0, KNEES.end.y, legs.get_width(), legs.get_height() - KNEES.end.y)]:
		whole.blit_rect(legs, part, part.position)
	var belt: int = BELTS[pose][0]
	var tail: int = BELTS[pose][1]
	# Fine dust at the edges of some frames would show as a line.
	for part: Rect2i in [Rect2i(2, 8, 268, belt - 8), Rect2i(2, belt, COAT.x - 2, tail - belt), Rect2i(COAT.y, belt, 270 - COAT.y, tail - belt)]:
		whole.blend_rect(top, part, part.position + Vector2i(-2, BELT - belt))
	figure.texture = ImageTexture.create_from_image(whole)


## The person who has been sitting there for seven years.
static func dress_guest(figure: Sprite3D, ride: String) -> void:
	var person := str(Catalog.ROWS[ride].get("person", ""))
	var entry: Dictionary = Residents.table().people.get(person, {})
	if entry.is_empty(): return
	figure.pixel_size = 1.0 / float(Residents.table().pixels_per_metre)
	figure.region_enabled = true
	var seated := SEATED % person
	if ResourceLoader.exists(seated):
		figure.texture = load(seated)
		figure.region_rect = Rect2(Vector2.ZERO, figure.texture.get_size())
	else:
		var cell: Array = entry.cells[Residents.LOOK]
		figure.texture = Residents.art(person)
		figure.region_rect = Rect2(cell[0], cell[1], cell[2], cell[3])
	figure.offset = Vector2(0, figure.region_rect.size.y * 0.5)
	figure.modulate = Color("#b9cbd6")
