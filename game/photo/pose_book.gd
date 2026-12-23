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
	"cheer": ["歡呼", "celebrate", "front", 3],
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

static var _renderer: RefCounted


static func texture(pose: String, appearance: Dictionary, equipped: Dictionary) -> Texture2D:
	var row: Array = POSES.get(pose, POSES.plain)
	if _renderer == null: _renderer = AvatarRenderer.new()
	return _renderer.texture(appearance, equipped, row[2], row[3], row[1])


static func dress(figure: Sprite3D, pose: String, appearance: Dictionary, equipped: Dictionary) -> void:
	figure.texture = texture(pose, appearance, equipped)
	figure.pixel_size = METRES / BODY_PIXELS
	figure.offset = Vector2(0, figure.texture.get_height() * 0.5 - 24.0)


## The person who has been sitting there for seven years.
static func dress_guest(figure: Sprite3D, ride: String) -> void:
	var person := str(Catalog.ROWS[ride].get("person", ""))
	var entry: Dictionary = Residents.table().people.get(person, {})
	if entry.is_empty(): return
	var cell: Array = entry.cells[Residents.LOOK]
	figure.texture = Residents.art(person)
	figure.region_enabled = true
	figure.region_rect = Rect2(cell[0], cell[1], cell[2], cell[3])
	figure.pixel_size = 1.0 / float(Residents.table().pixels_per_metre)
	figure.offset = Vector2(0, float(cell[3]) * 0.5)
	figure.modulate = Color("#b9cbd6")
