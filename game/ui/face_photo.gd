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


static var _heads: Dictionary = {}

## Head and shoulders of a standing doll; empty when there is no picture.
static func head_of(doll: Texture2D) -> Rect2:
	if doll == null: return Rect2()
	# Keyed by id, so the list never keeps a picture alive.
	var id := doll.get_instance_id()
	if not _heads.has(id):
		if _heads.size() > 12: _heads.clear()
		var image := doll.get_image()
		var used := Rect2(image.get_used_rect()) if image != null and not image.is_empty() else Rect2()
		_heads[id] = Rect2(used.position, Vector2(used.size.x, used.size.y * 0.52))
	return _heads[id]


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
