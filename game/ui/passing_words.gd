extends Control
## What somebody says as the player walks past: a slip of paper over their head,
## their name on red tape. It needs no key, takes no focus and goes by itself.
const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const TYPE := 18.0
const NAME := 16.0
const WIDEST := 300.0
const HEAD := 2.0

## Boxes of the park screen the slip stays out of; asked every frame.
var keep_clear: Array[Control] = []

var _figure: Node3D
var _lens: Camera3D
var _name := ""
var _words := TextParagraph.new()
var _line := ""
var _shown := 0.0
var _size := Vector2.ZERO
var _unit := 0.0


func _init() -> void:
	name = "PassingWords"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func say(figure: Node3D, lens: Camera3D, who: String, line: String) -> void:
	_figure = figure
	if figure == null: return
	_lens = lens
	_name = who
	_line = line
	_unit = 0.0
	if not visible: _shown = 0.0
	show()


## The words on the slip, for people who read the screen another way and for checks.
func words() -> String:
	return "%s：%s" % [_name, _line] if visible else ""


func _process(delta: float) -> void:
	if not visible: return
	var here := is_instance_valid(_figure) and is_instance_valid(_lens)
	_shown = move_toward(_shown, 1.0 if here else 0.0, delta * (1000.0 if Paper.reduced_motion() else 6.0))
	if not here and _shown <= 0.0:
		_figure = null
		hide()
		return
	queue_redraw()


func _measure() -> void:
	var unit := Paper.text_scale() / Paper.physical_scale(self)
	if is_equal_approx(unit, _unit): return
	_unit = unit
	_words.clear()
	_words.width = WIDEST * unit
	_words.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	_words.add_string(_line, Paper.font(), roundi(TYPE * unit))
	var text := _words.get_size()
	var tag := Paper.font().get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(NAME * unit)).x
	_size = Vector2(maxf(text.x, tag + 24.0 * unit), text.y) + Vector2(28, 30) * unit


func _draw() -> void:
	if not is_instance_valid(_figure) or not is_instance_valid(_lens): return
	_measure()
	var head := _figure.global_position + _lens.global_basis.y * HEAD
	if _lens.is_position_behind(head): return
	var at := _lens.unproject_position(head) * size / get_viewport().get_visible_rect().size
	var ease := 1.0 - pow(1.0 - _shown, 3.0)
	var box := Rect2(at - Vector2(_size.x * 0.5, _size.y + 14.0 * _unit), _size)
	var room := Rect2(Vector2.ZERO, size).grow(-12.0 * _unit)
	box.position = box.position.clamp(room.position, (room.end - _size).max(room.position))
	for other in keep_clear:
		if not is_instance_valid(other) or not other.is_visible_in_tree(): continue
		var taken := get_global_transform().affine_inverse() * other.get_global_rect()
		if taken.intersects(box): box.position.y = minf(taken.end.y + 8.0 * _unit, room.end.y - _size.y)
	draw_set_transform(Vector2(0, (1.0 - ease) * 8.0 * _unit))
	var tail := PackedVector2Array([
		Vector2(clampf(at.x, box.position.x + 20.0 * _unit, box.end.x - 20.0 * _unit) - 9.0 * _unit, box.end.y - 2.0),
		Vector2(clampf(at.x, box.position.x + 20.0 * _unit, box.end.x - 20.0 * _unit) + 9.0 * _unit, box.end.y - 2.0),
		Vector2(clampf(at.x, box.position.x + 20.0 * _unit, box.end.x - 20.0 * _unit), box.end.y + 11.0 * _unit)])
	draw_rect(Rect2(box.position + Vector2(3, 4) * _unit, box.size), Color(0.05, 0.03, 0.05, 0.4 * ease))
	var paper := Color("#fffaf0", ease)
	draw_rect(box, paper)
	draw_colored_polygon(tail, paper)
	Collage.outline(self, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, tail[1], tail[2], tail[0], Vector2(box.position.x, box.end.y)]), Color("#2b2125", ease), 2.0 * _unit)
	var font := Paper.font()
	var type := roundi(NAME * _unit)
	var tag := font.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
	var tape := Rect2(box.position + Vector2(10, -10) * _unit, Vector2(tag + 20.0 * _unit, 24.0 * _unit))
	draw_rect(tape, Color("#bf352f", ease))
	draw_string(font, tape.position + Vector2(10.0 * _unit, 12.0 * _unit + type * 0.36), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Color("#fffdf8", ease))
	_words.draw(get_canvas_item(), box.position + Vector2(14, 20) * _unit, Color("#2b2125", ease))
