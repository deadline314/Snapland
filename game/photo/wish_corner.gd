extends Node3D
## Beside a resident who would like a photo: the bubble over their head while they
## have something to ask or the player has what they want, the spot to talk to
## them, and, once they got it, the photo on its little stand.
const Wishes := preload("res://game/photo/photo_wishes.gd")
const Machine := preload("res://game/photo/sticker_machine.gd")
const ART := "res://assets/world/photo/%s.webp"
const HEAD := 2.12
const BUBBLE_TALL := 0.62
const STAND_TALL := 1.28
## Where the painted frame is empty, as shares of the picture.
const HOLE := Rect2(0.11, 0.151, 0.78, 0.58)

var person := ""
var place: Node3D
var _bubble: Sprite3D
var _stand: Sprite3D
var _side := 1.0
var _clock := 0.0


static func attach(figure: Node3D, who: String, number: int) -> void:
	if not Wishes.table().has(who): return
	var made: Node3D = (load("res://game/photo/wish_corner.gd") as GDScript).new()
	made.name = "WishCorner_%s_%d" % [who, number]
	made.person = who
	made.place = figure._group.world
	made.position = figure.position
	made._clock = number * 1.7
	figure.get_parent().add_child(made)
	var region := str(made.place.district) if made.place.embedded_in != null else "coast"
	var spot: Vector3 = figure.position + Vector3(0, 0.02, 0.3)
	var marker: Label3D = made.place._label("◇", spot + Vector3(0, HEAD + 0.75, 0), 38, made.place.GOLD)
	made.place._register_interaction_point("wish:%s:%s:%d" % [who, region, number], figure.shown_name, spot, marker)
	made._build(-0.98 if not figure._works_left else 0.98)


func _build(side: float) -> void:
	add_to_group("wish_corners")
	_bubble = _sprite("bubble_camera", BUBBLE_TALL)
	_bubble.position.y = HEAD
	add_child(_bubble)
	_side = side
	refresh()


func _sprite(file: String, tall: float) -> Sprite3D:
	var made := Sprite3D.new()
	made.texture = load(ART % file)
	made.pixel_size = tall / made.texture.get_height()
	made.offset = Vector2(0, made.texture.get_height() * 0.5)
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place._set_living_sprite_material(made, 1, 0.0, 0.0, 0, false)
	return made


func _save() -> Node:
	return get_node("/root/Progress")


## Asked for by the group whenever a print is made or a wish moves on.
func refresh() -> void:
	var row: Dictionary = _save().wishes.get(person, {})
	var stage := int(row.get("stage", 0))
	var ready := stage == Wishes.ASKED and not Wishes.match_in(person, _save().prints).is_empty()
	_bubble.visible = stage == 0 or ready
	if _bubble.visible: _paint(_bubble, load(ART % ("bubble_heart" if ready else "bubble_camera")))
	set_process(_bubble.visible)
	if stage == Wishes.DONE and _stand == null: _mount(str(row.get("frame", "")))


## Nobody's wish belongs in a photo: no bubbles while the camera is up.
func hush(quiet: bool) -> void:
	if quiet: _bubble.hide()
	else: refresh()


func _paint(sprite: Sprite3D, picture: Texture2D) -> void:
	sprite.texture = picture
	(sprite.material_override as ShaderMaterial).set_shader_parameter("texture_albedo", picture)


## The little stand, and the print in front of its empty frame.
func _mount(path: String) -> void:
	_stand = _sprite("stand", STAND_TALL)
	_stand.position = Vector3(_side, 0, -0.12)
	add_child(_stand)
	var picture := Machine.thumbnail(path) if FileAccess.file_exists(path) else null
	if picture == null: return
	var small := picture.get_image()
	small.resize(96, 120, Image.INTERPOLATE_LANCZOS)
	var slip := Sprite3D.new()
	slip.texture = ImageTexture.create_from_image(small)
	slip.pixel_size = STAND_TALL * HOLE.size.y / 120.0
	slip.offset = Vector2(0, 120.0 * ((1.0 - HOLE.end.y) / HOLE.size.y + 0.5))
	slip.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	slip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place._set_living_sprite_material(slip, 1, 0.0, 0.0, 0, false)
	# The same billboard, a hair nearer the lens.
	slip.position = Vector3(0, 0, 0.02)
	_stand.add_child(slip)


func _process(delta: float) -> void:
	_clock += delta
	_bubble.position.y = HEAD if place.reduced_motion else HEAD + 0.05 * sin(_clock * 2.4)
