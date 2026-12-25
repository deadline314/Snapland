extends Control
## One of the player's own stickers on its page of the album: pasted straight onto
## the paper, a little askew, with nothing around it but its own white rim. Its
## place on the page comes from the sticker itself, so it lies there the same way
## every time the album is opened. The button it sits in is still the whole slot.

const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const FoilSheen = preload("res://game/photo/foil_sheen.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")

const SHAPE := Vector2(480, 600)
## The furthest a sticker leans, in radians.
const TILT := 0.07
## The share of its slot an ordinary sticker fills. A story has words to read, so
## it is the largest on the page and lies over the edge of its neighbour.
const SIZES := [0.92, 0.98, 1.04]
const STORY := 1.16
## How far it comes up from the page when it is chosen.
const RISE := 0.05
const FALL := 0.18
## Glossy paper has these stars at its corner.
const STARS := 6

var path := ""
var foil := false
var still := false
## Four pictures and their words on one sheet.
var story := false
## Reads the picture from the disk the first time its page is open.
var fetch := Callable()
var _picture := TextureRect.new()
var _shine: ColorRect
var _tried := false
var _lean := 0.0
var _share := 1.0
var _aside := Vector2.ZERO
var _taped := false
var _tone := Color.WHITE
## 0 = lying on the page, 1 = chosen.
var lift := 0.0:
	set(value):
		lift = value
		_lay()
## 0 = still in the hand, 1 = stuck down.
var enter := 1.0:
	set(value):
		enter = value
		modulate.a = clampf(value * 2.0, 0.0, 1.0)
		_lay()


func setup(button: Button, entry: Dictionary, order: int, calm: bool, reader: Callable) -> void:
	name = "StuckPrint"
	path = str(entry.print_frame)
	foil = bool(entry.get("foil", false))
	story = bool(entry.get("strip", false))
	still = calm
	fetch = reader
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(path.get_file())
	# Neighbours lean away from each other and sit at different heights.
	var way := -1.0 if order % 2 == 0 else 1.0
	_lean = way * TILT * dice.randf_range(0.35, 1.0)
	_share = STORY if story else float(SIZES[dice.randi_range(0, SIZES.size() - 1)])
	_aside = Vector2(dice.randf_range(-0.5, 0.5), way * dice.randf_range(0.4, 1.0))
	_taped = dice.randf() < 0.5 and not story
	_tone = Paper.TAPES[dice.randi_range(0, Paper.TAPES.size() - 1)]
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bare := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: button.add_theme_stylebox_override(state, bare)
	button.accessibility_name = str(entry.title)
	button.focus_entered.connect(_choose.bind(button))
	button.focus_exited.connect(_choose.bind(button))
	button.mouse_entered.connect(_choose.bind(button))
	button.mouse_exited.connect(_choose.bind(button))
	PaperMotion.ease_property(self, &"enter", 1.0, FALL, PaperMotion.stagger(order), Tween.TRANS_QUAD, 0.0)


func _ready() -> void:
	_picture.name = "SavedPhotoFrame"
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	if foil: _shine = FoilSheen.over(_picture, still)
	var over := Control.new()
	over.name = "OnTop"
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.draw.connect(_draw_over.bind(over))
	_picture.add_child(over)
	resized.connect(_lay)
	visibility_changed.connect(_look)
	_lay()
	_look()


## Only the open page is read from the disk.
func _look() -> void:
	if _tried or not is_visible_in_tree() or not fetch.is_valid(): return
	_tried = true
	_picture.texture = fetch.call(path)
	if _picture.texture == null:
		var gone := Paper.label("照片糊了", 16, Paper.TICKET_INK)
		gone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		gone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_picture.add_child(gone)
		gone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lay()


## The picture's own size on the page, before it is turned.
func sheet() -> Vector2:
	var shape := _picture.texture.get_size() if _picture.texture != null else SHAPE
	# What it needs once it leans, with some air for the paper's edge.
	var turned := Vector2(shape.x * cos(_lean) + shape.y * absf(sin(_lean)), shape.y * cos(_lean) + shape.x * absf(sin(_lean)))
	# Sideways it may lie over its neighbour, but never over the words above and below.
	return shape * maxf(0.0, minf((size.x - 6.0) / turned.x * _share, (size.y - 10.0) / turned.y))


func _lay() -> void:
	if not _picture.is_inside_tree(): return
	var extent := sheet()
	var room := (size - extent) * 0.5
	_picture.size = extent
	_picture.pivot_offset = extent * 0.5
	_picture.position = room + _aside * room.max(Vector2.ZERO) * Vector2(0.5, 0.55)
	_picture.rotation = _lean * (1.0 - lift * 0.7)
	_picture.scale = Vector2.ONE * (1.0 + lift * RISE + (1.0 - enter) * 0.14)
	z_index = 1 if lift > 0.0 else 0
	queue_redraw()
	var over := _picture.get_node_or_null("OnTop") as Control
	if over != null: over.queue_redraw()


func _choose(button: Button) -> void:
	var lit := button.has_focus() or button.is_hovered()
	PaperMotion.ease_property(self, &"lift", 1.0 if lit else 0.0, 0.12, 0.0, Tween.TRANS_QUAD)
	if lit and _shine != null: _shine.play()
	var over := _picture.get_node_or_null("OnTop") as Control
	if over != null: over.queue_redraw()


## What lies under it: its shadow, and blank paper while there is no picture.
func _draw() -> void:
	draw_set_transform_matrix(_picture.get_transform())
	var area := Rect2(Vector2.ZERO, _picture.size)
	Paper.Board.lift(get_canvas_item(), area, 5.0 + 7.0 * lift + 10.0 * (1.0 - enter))
	if _picture.texture == null: draw_rect(area, Paper.TICKET)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## What lies on it: the tape, the stars of glossy paper, the line round the chosen one.
func _draw_over(over: Control) -> void:
	var unit := over.size.x / 210.0
	if _taped:
		Collage.tape(over, Vector2(over.size.x * 0.5, 1.0), 62.0 * unit, -_lean * 0.6, _tone)
	if foil: Stamps.draw_stamp(over, STARS, Vector2(over.size.x - 10.0 * unit, 12.0 * unit), 46.0 * unit, 0.2)
	over.draw_set_transform_matrix(Transform2D.IDENTITY)
	var button := get_parent() as Button
	if button != null and button.has_focus(): Paper.Board.ring(over.get_canvas_item(), Rect2(Vector2.ZERO, over.size).grow(5.0), Paper.GOLD)
