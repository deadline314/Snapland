extends RefCounted
## One tab of the workbench: a set of cells to walk through and what the side
## card says about the chosen one. Pages hold no nodes; the bench draws them.

const Paper = preload("res://game/ui/paper_ui.gd")
const Ledger = preload("res://game/combat/refit_ledger.gd")
const INK := Color("#ece4cf")
const DIM := Color("#7f8d8e")
const PARTS := Color("#ffb45a")
const FILM := Color("#6fdcff")
const GOLD := Color("#ffd35a")
const RED := Color("#ff4a36")
const PLATE := Color("#0b1216", 0.9)

## {"id", "rect"} in 1280x720 units.
var cells: Array[Dictionary] = []
var chosen := 0
var ledger: Dictionary = {}


func id() -> String:
	return str(cells[chosen].id) if chosen < cells.size() else ""


func title() -> String:
	return ""


## {"name", "chip", "lines": [[text, colour]], "say", "act", "try"}. An empty
## "act" or "try" hides that button.
func detail() -> Dictionary:
	return {}


func paint(_canvas: CanvasItem) -> void:
	pass


## Walks to the nearest cell in that direction. False at the edge.
func walk(way: Vector2) -> bool:
	if cells.is_empty(): return false
	var from: Vector2 = (cells[chosen].rect as Rect2).get_center()
	var best := -1
	var cost := INF
	for index in range(cells.size()):
		var to: Vector2 = (cells[index].rect as Rect2).get_center() - from
		var ahead := to.dot(way)
		if ahead < 4.0: continue
		var off := absf(to.dot(way.orthogonal()))
		if ahead + off * 2.4 < cost:
			cost = ahead + off * 2.4
			best = index
	if best < 0: return false
	chosen = best
	return true


func at(point: Vector2) -> int:
	for index in range(cells.size()):
		if (cells[index].rect as Rect2).has_point(point): return index
	return -1


static func words(canvas: CanvasItem, at_point: Vector2, text: String, extent: int, tone: Color, heavy := false) -> void:
	canvas.draw_string(Paper.display_font() if heavy else Paper.font(), at_point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, extent, tone)


static func words_right(canvas: CanvasItem, at_point: Vector2, text: String, extent: int, tone: Color, heavy := false) -> void:
	var font := Paper.display_font() if heavy else Paper.font()
	canvas.draw_string(font, at_point - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, extent).x, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, extent, tone)


static func frame(canvas: CanvasItem, rect: Rect2, tone: Color, width := 2.0) -> void:
	canvas.draw_rect(rect.grow(width * 0.5), tone, false, width)
