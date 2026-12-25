extends Control
## One flash, and what was on the screen a moment ago is a sticker print that
## drops out of the picture. Whatever comes next is already there behind it.

const CameraFlash = preload("res://game/ui/camera_flash.gd")
const FRAME := 26.0
var _print: Control
var _white := 1.0


static func take(home: Control, view: Viewport) -> void:
	var image := view.get_texture().get_image()
	if image == null or image.is_empty(): return
	var made: Control = new()
	made.name = "TitleFarewell"
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	home.add_child(made)
	made._play(ImageTexture.create_from_image(image))


func _play(picture: Texture2D) -> void:
	_print = Control.new()
	_print.mouse_filter = MOUSE_FILTER_IGNORE
	_print.size = size
	_print.pivot_offset = size * 0.5
	_print.draw.connect(func() -> void:
		var whole := Rect2(Vector2.ZERO, _print.size)
		_print.draw_rect(Rect2(whole.position - Vector2(FRAME, FRAME) + Vector2(14, 20), whole.size + Vector2(FRAME * 2, FRAME * 5)), Color(0, 0, 0, 0.32))
		_print.draw_rect(Rect2(whole.position - Vector2(FRAME, FRAME), whole.size + Vector2(FRAME * 2, FRAME * 5)), Color("#fffaf2"))
		_print.draw_texture_rect(picture, whole, false))
	_print.show_behind_parent = true
	add_child(_print)
	var play := create_tween()
	play.tween_method(func(share: float) -> void:
		_white = 1.0 - share
		queue_redraw(), 0.0, 1.0, 0.38)
	play.parallel().tween_property(_print, "scale", Vector2.ONE * 0.46, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	play.parallel().tween_property(_print, "rotation", -0.09, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	play.tween_interval(0.35)
	play.tween_property(_print, "position:y", size.y * 1.25, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	play.parallel().tween_property(_print, "rotation", 0.22, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	play.tween_callback(queue_free)


func _draw() -> void:
	CameraFlash.draw(self, Rect2(Vector2.ZERO, size), _white)
