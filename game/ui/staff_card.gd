extends PanelContainer
## The staff card the player arrived with: their own face against the height
## lines, a number, and an issue date seven years old. The only light surface on
## the pause screen.

const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const ISSUED := "七年前"

var portrait: TextureRect
var stats: VBoxContainer
var _ink := Paper.TICKET_INK


func _init() -> void:
	name = "PauseIslandStatus"
	var face := Paper.ticket()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]: face.set_content_margin(side, 16)
	add_theme_stylebox_override("panel", face)
	custom_minimum_size.x = 250


## `place`, `clock`: where and when the holder is. `counts`: [caption, value] pairs.
func fill(picture: Texture2D, place: String, clock: String, counts: Array) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var issuer := _line("永晝育樂 員工證", 16, true)
	issuer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(issuer)
	portrait = TextureRect.new()
	portrait.name = "PausePlayerPortrait"
	portrait.custom_minimum_size = Vector2(150, 190)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.texture = head_and_shoulders(picture)
	column.add_child(portrait)
	Collage.backing(portrait, "window", 1)
	var area := _line(place, 20, true)
	area.name = "PauseCurrentArea"
	column.add_child(area)
	var phase := _line(clock, 16)
	phase.name = "PauseCurrentPhase"
	column.add_child(phase)
	stats = VBoxContainer.new()
	stats.name = "PauseCollectionStatus"
	stats.add_theme_constant_override("separation", 1)
	column.add_child(stats)
	for pair: Array in [["發證", ISSUED]] + counts:
		var row := HBoxContainer.new()
		stats.add_child(row)
		var caption := _line(str(pair[0]), 16)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		var value := _line(str(pair[1]), 16, true)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)


func _line(words: String, type: int, strong := false) -> Label:
	var label := Paper.label(words, type)
	label.add_theme_color_override("font_color", _ink if strong else Color("#4a4636"))
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	if strong: label.theme_type_variation = &"TitleLabel"
	return label


## An identity photo shows a face, so the standing sprite is cut at the chest.
static func head_and_shoulders(picture: Texture2D) -> Texture2D:
	if picture == null: return null
	var image := picture.get_image()
	if image == null or image.is_empty(): return picture
	var used := Rect2(image.get_used_rect())
	if used.size.x < 8.0: return picture
	var crop := AtlasTexture.new()
	crop.atlas = picture
	crop.region = Rect2(used.position, Vector2(used.size.x, used.size.y * 0.66))
	return crop
