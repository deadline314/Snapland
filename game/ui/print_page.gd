extends "res://game/ui/collage_kit.gd".Desk
## A page with one big print mounted on it, for the scenes that end in a group
## photograph. The owner sets both rects; the print itself is the owner's stage,
## which lies on top, so nothing drawn here can reach the saved picture.
const Paper = preload("res://game/ui/paper_ui.gd")
const Kit = preload("res://game/ui/collage_kit.gd")
## White edge of the print, and how far its tape sticks out above that.
const EDGE := 10.0
const TAB := 14.0
var sheet := Rect2()
var photo := Rect2()
## Where a red label strip goes, for a speaker's name; empty for none.
var tag := Rect2()


func _init() -> void:
	super()
	name = "PrintPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func arrange(page_area: Rect2, photo_area: Rect2, tag_area := Rect2()) -> void:
	sheet = page_area.abs()
	photo = photo_area
	tag = tag_area
	queue_redraw()


func _draw() -> void:
	super()
	if photo.size.x < 8.0: return
	Kit.page(self, sheet)
	var border := photo.grow(EDGE)
	Paper.Board.lift(get_canvas_item(), border, 7.0)
	draw_rect(border, Paper.TICKET)
	Kit.tape(self, Vector2(photo.get_center().x, border.position.y), minf(150.0, photo.size.x * 0.2), -0.02, Paper.TAPES[0])
	if tag.size.x > 8.0: Kit.tape_bar(self, tag, Paper.GOLD)
