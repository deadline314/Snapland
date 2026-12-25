extends Control
## The little identity photo in the corner of the screen: the player's own doll,
## dressed as it is right now, on a slip of photo paper.
const Paper := preload("res://game/ui/paper_ui.gd")
const Poses := preload("res://game/photo/pose_book.gd")

var _face: Texture2D
var _source := Rect2()
var _worn := ""


func _init() -> void:
	name = "HudFacePhoto"
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(56, 60)
	visibility_changed.connect(refresh)


func _ready() -> void:
	refresh()


## Cheap to call: it only redraws when the outfit changed.
func refresh() -> void:
	if not is_visible_in_tree(): return
	var worn := str([Progress.appearance, Progress.equipped])
	if worn == _worn: return
	_worn = worn
	_face = Poses.texture("plain", Progress.appearance, Progress.equipped)
	_source = head_of(_face)
	if _source.size.x < 1.0: _face = null
	queue_redraw()


static var _figures: Dictionary = {}

## Head and shoulders of a standing doll; empty when there is no picture.
static func head_of(doll: Texture2D) -> Rect2:
	var figure := figure_of(doll)
	return Rect2(figure.position, Vector2(figure.size.x, figure.size.y * 0.52))


## Where the figure itself is. Faint specks around a drawing would count for the
## engine's own used rect and leave the face tiny in its frame.
static func figure_of(doll: Texture2D) -> Rect2:
	if doll == null: return Rect2()
	# Keyed by id, so the list never keeps a picture alive.
	var id := doll.get_instance_id()
	if not _figures.has(id):
		if _figures.size() > 12: _figures.clear()
		var image := doll.get_image()
		_figures[id] = _solid_part(image) if image != null and not image.is_empty() else Rect2()
	return _figures[id]


static func _solid_part(image: Image) -> Rect2:
	const COARSE := 4
	var small := image.duplicate() as Image
	if small.is_compressed(): small.decompress()
	small.resize(maxi(1, image.get_width() / COARSE), maxi(1, image.get_height() / COARSE), Image.INTERPOLATE_NEAREST)
	var from := Vector2i(small.get_size())
	var to := Vector2i(-1, -1)
	for y in small.get_height():
		for x in small.get_width():
			if small.get_pixel(x, y).a < 0.4: continue
			from = from.min(Vector2i(x, y))
			to = to.max(Vector2i(x, y))
	if to.x < 0: return Rect2()
	return Rect2(Vector2(from * COARSE), Vector2((to - from + Vector2i.ONE) * COARSE)).intersection(Rect2(Vector2.ZERO, image.get_size()))


func _draw() -> void:
	draw_set_transform(size * 0.5, -0.05, Vector2.ONE)
	var body := Rect2(-size * 0.5, size)
	Paper.Board.lift(get_canvas_item(), body, 4.0)
	draw_rect(body, Paper.TICKET)
	var inside := Rect2(body.position + Vector2(4, 4), size - Vector2(8, 13))
	draw_rect(inside, Color("#7c2d38"))
	if _face == null: return
	var fit := minf(inside.size.x / _source.size.x, inside.size.y / _source.size.y)
	var extent := _source.size * fit
	draw_texture_rect_region(_face, Rect2(inside.get_center().x - extent.x * 0.5, inside.end.y - extent.y, extent.x, extent.y), _source)
