extends PanelContainer
## Left page of the open album (the pause menu): the newest sticker the player
## made, or their own doll in front of the district while there is none, and
## where they are. The doll always wears what the player wears now.

const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const Poses = preload("res://game/photo/pose_book.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")
const CUTOUT = preload("res://game/ui/cutout.gdshader")
const SHEET := Vector2(270, 330)

var portrait: TextureRect
var stats: Label
var _frame: Control
var _card: Control
var _doll: TextureRect


func _init() -> void:
	name = "PauseIslandStatus"
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	custom_minimum_size.x = 250


## `print_picture`: the newest sticker, or null. `counts` is the line under the place.
func fill(print_picture: Texture2D, caption: String, zone: String, place: String, clock: String, counts: String, news: String) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	add_child(column)
	_frame = Control.new()
	_frame.name = "PausePhotoSpace"
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.custom_minimum_size = Vector2(150, 190)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_frame)
	_card = Control.new()
	_card.size = SHEET
	_card.pivot_offset = SHEET * 0.5
	_card.rotation = -0.045
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card.bind(caption))
	_frame.add_child(_card)
	var inside := Rect2(12, 12, SHEET.x - 24, SHEET.y - 48)
	if print_picture == null:
		var cloth := _picture(_card, Stamps.art("bg_" + zone), inside)
		cloth.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait = _picture(_card, print_picture, inside)
	portrait.name = "PausePlayerPortrait"
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if print_picture == null:
		portrait.texture = waist_up(Poses.texture("wave", Progress.appearance, Progress.equipped))
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		_doll = _picture(_frame, Poses.texture("camera", Progress.appearance, Progress.equipped), Rect2(0, 0, 128, 150))
		_doll.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_doll.rotation = 0.1
		var edge := ShaderMaterial.new()
		edge.shader = CUTOUT
		_doll.material = edge
	var tapes := Control.new()
	tapes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tapes.size = SHEET
	tapes.draw.connect(func() -> void: Collage.tape(tapes, Vector2(SHEET.x * 0.5, 0), 110.0, 0.04, Paper.TAPES[0]))
	_card.add_child(tapes)
	_frame.resized.connect(_place)
	var here := _line(column, place, 24, Paper.INK)
	here.name = "PauseCurrentArea"
	here.theme_type_variation = &"TitleLabel"
	_line(column, clock, 16, Paper.TEAL).name = "PauseCurrentPhase"
	stats = _line(column, counts, 18, Paper.DEEP_TEAL)
	stats.name = "PauseCollectionStatus"
	if not news.is_empty(): _line(column, news, 16, Paper.CORAL)


func _place() -> void:
	var fit := minf(_frame.size.x / (SHEET.x + 26.0), _frame.size.y / (SHEET.y + 24.0))
	_card.scale = Vector2.ONE * maxf(fit, 0.1)
	_card.position = (_frame.size - SHEET) * 0.5 + Vector2(0, 4)
	if _doll == null: return
	_doll.scale = _card.scale
	_doll.position = Vector2(_frame.size.x * 0.5 + SHEET.x * 0.32 * fit, _frame.size.y - 152.0 * fit)


func _draw_card(caption: String) -> void:
	var body := Rect2(Vector2.ZERO, SHEET)
	Paper.Board.lift(_card.get_canvas_item(), body, 8.0)
	_card.draw_rect(body, Paper.TICKET)
	_card.draw_rect(Rect2(12, 12, SHEET.x - 24, SHEET.y - 48), Color("#5b6f74"))
	_card.draw_string(Paper.font(), Vector2(14, SHEET.y - 13), caption, HORIZONTAL_ALIGNMENT_CENTER, SHEET.x - 28, 17, Color("#5a2c3a"))


static func _picture(host: Control, picture: Texture2D, area: Rect2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = picture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.position = area.position
	rect.size = area.size
	rect.clip_contents = true
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(rect)
	return rect


static func _line(column: VBoxContainer, words: String, type: int, tone: Color) -> Label:
	var label := Paper.label(words, type, tone)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	return label


## The doll down to the camera strap, so the face is big enough to read.
static func waist_up(picture: Texture2D) -> Texture2D:
	if picture == null: return null
	var image := picture.get_image()
	if image == null or image.is_empty(): return picture
	var used := Rect2(image.get_used_rect())
	if used.size.x < 8.0: return picture
	var crop := AtlasTexture.new()
	crop.atlas = picture
	crop.region = Rect2(used.position, Vector2(used.size.x, used.size.y * 0.86))
	return crop
