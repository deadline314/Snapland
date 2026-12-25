extends Control
## The picture of a won boss fight as it lies on the result page: an instant
## photo with a line written under it, and the grade stamped over its corner.
## Drawn in units of a 720-line screen around its own middle.

const Paper = preload("res://game/ui/paper_ui.gd")
const PRINT := Vector2(452, 404)
const WINDOW := Rect2(18, 18, 416, 312)
const TILT := -0.065
const RED := Color("#c9302a")
const STAMP := 58.0
## Middle of the stamp, on the print.
const STAMP_AT := Vector2(384, 318)

var caption := ""
var grade := ""
## 0 still in the air, 1 pressed on.
var pressed := 1.0:
	set(value):
		if pressed == value: return
		pressed = value
		queue_redraw()
var _picture: Texture2D


func _init() -> void:
	name = "ResultShot"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rotation = TILT


## `focus` is the piece of the picture that is shown, in its own pixels.
func show_picture(image: Image, focus: Rect2, words: String, letter: String) -> void:
	var copy := image.get_region(Rect2i(focus))
	copy.generate_mipmaps()
	_picture = ImageTexture.create_from_image(copy)
	caption = words
	grade = letter
	queue_redraw()


func _draw() -> void:
	if _picture == null: return
	var item := get_canvas_item()
	var corner := -PRINT * 0.5
	draw_set_transform(corner)
	var body := Rect2(Vector2.ZERO, PRINT)
	Paper.Board.lift(item, body, 18.0)
	draw_rect(body, Paper.TICKET)
	Paper.Board.grain(item, body)
	draw_texture_rect(_picture, WINDOW, false)
	draw_rect(WINDOW, Color(Paper.TICKET_INK, 0.35), false, 1.5)
	draw_string(Paper.font(), Vector2(24, 374), caption, HORIZONTAL_ALIGNMENT_LEFT, 296, 23, Paper.TICKET_INK)
	if pressed > 0.0: _draw_stamp(corner + STAMP_AT)
	draw_set_transform(Vector2.ZERO)


## Red ink with bare paper around it, so it reads over a dark picture as well.
func _draw_stamp(at: Vector2) -> void:
	var ink := Color(RED, clampf(pressed * 1.6, 0.0, 1.0))
	draw_set_transform(at, 0.2, Vector2.ONE * lerpf(1.9, 1.0, ease(pressed, 0.4)))
	draw_circle(Vector2.ZERO, STAMP + 5.0, Color(Paper.TICKET, ink.a * 0.94))
	draw_arc(Vector2.ZERO, STAMP - 3.0, 0.0, TAU, 72, ink, 6.0, true)
	draw_arc(Vector2.ZERO, STAMP - 11.0, 0.0, TAU, 72, ink, 2.0, true)
	draw_string(Paper.font(), Vector2(-40, -20), "評價", HORIZONTAL_ALIGNMENT_CENTER, 80, 18, ink)
	draw_string(Paper.display_font(), Vector2(-50, 36), grade, HORIZONTAL_ALIGNMENT_CENTER, 100, 62, ink)
