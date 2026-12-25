extends Control
## A clear sheet over a game picture for what the player has to read: points, the
## clock, keys and hints. It is on the screen like everything else, but a round's
## photo (game/photo/round_camera.gd) does not look at this layer.
##
## The sheet draws again whenever its view does. `paint` is called with it, so a view
## keeps its own drawing code and only draws on another canvas item. The sheet lies
## straight on top of the view's own drawing and under the view's other children.

const LAYER := 1 << 10

var paint := Callable()


## Leave a whole branch of the interface out of photos.
static func keep_out(item: CanvasItem) -> void:
	item.visibility_layer = LAYER


static func over(view: Control, painter: Callable) -> Control:
	var sheet: Control = new()
	sheet.paint = painter
	# As big as the view: one without a size counts as off the screen, and is not
	# drawn, as soon as a hit shoves the picture a little up and to the left.
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.add_child(sheet, false, Node.INTERNAL_MODE_FRONT)
	view.draw.connect(sheet.queue_redraw)
	return sheet


func _init() -> void:
	name = "PhotoSheet"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	keep_out(self)


func _draw() -> void:
	if paint.is_valid(): paint.call(self)
