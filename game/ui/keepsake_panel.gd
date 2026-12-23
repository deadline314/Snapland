extends Control
## A photograph, two lines and a row of actions. The frame is never
## covered by the captions, even at the smallest supported text profile.
signal cancelled
signal shutter
const Paper := preload("res://game/ui/paper_ui.gd")
const INK := Color("#0b0e11")
const EDGE := Color("#3a474f")
const WHITE := Color("#e8dcc0")
const GOLD := Color("#bf352f")
const JADE := Color("#a9bda6")
var stage: Control
var busy := false
var retrying := false
var audio: Node
var speaker: Label
var line: Label
var hint: Label
var accept: Button
var leave: Button
var skip: Button
var previous: Button
var next: Button
var _stick_held := false
var _floor := 0.0
var _speaker_rect := Rect2()


func mount(scene: Control, sound: Node) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	audio = sound
	stage = scene
	stage.name = "KeepsakeFrame"
	add_child(stage)
	speaker = _text("Speaker", Paper.ON_ACCENT)
	line = _text("Line", WHITE)
	hint = _text("Tip", JADE)
	accept = _button("Confirm", "", "空白鍵或手把 A", confirm)
	Paper.set_button_role(accept, "primary")
	leave = _button("Leave", "離開", "Esc 或手把 B", close)
	skip = _button("Skip", "略過對話", "直接跳到下一個操作", skip_lines)
	previous = _button("Previous", "◀", "左", move.bind(-1, false))
	next = _button("Next", "▶", "右", move.bind(1, false))
	resized.connect(_layout)


func _text(id: String, color: Color) -> Label:
	var view := Label.new()
	view.name = id
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	view.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	view.add_theme_color_override("font_color", color)
	view.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	add_child(view)
	return view


func _button(id: String, title: String, tip: String, cb: Callable) -> Button:
	var button := Paper.button(title, cb, self)
	button.name = id
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	return button


func say(words: Array, guidance: String, select := false, skippable := false) -> void:
	speaker.text = words[0]
	line.text = words[1]
	accept.text = words[2]
	hint.text = "剛剛沒有存到，再按一次快門。" if retrying else guidance
	hint.add_theme_color_override("font_color", Color("#ff6a4d") if retrying else JADE)
	previous.visible = select
	next.visible = select
	skip.visible = skippable
	for item: Button in [accept, previous, next, skip]:
		item.disabled = busy
	_layout()


func _layout() -> void:
	if not is_instance_valid(next) or size.x < 2 or size.y < 2: return
	var factor := maxf(0.5, Paper.physical_scale(self)) if is_inside_tree() else 1.0
	var compact := size.x * factor < 980 or size.y * factor < 620
	var font := roundi((17.0 if compact else 21.0) * Paper.text_scale() / factor)
	var small := roundi(16.0 * Paper.text_scale() / factor)
	var margin := roundf(14.0 / factor)
	var button_h := roundf((44.0 if compact else 51.0) / factor)
	for button: Button in [leave, accept, previous, next, skip]:
		button.add_theme_font_size_override("font_size", font if button == accept else small)
		button_h = maxf(button_h, button.get_combined_minimum_size().y)
	var center := size.x * 0.5
	var y := size.y - margin * 0.75 - button_h
	var row := Rect2(0, y, 0, button_h)
	var half := minf(center - margin, 506.0 / factor)
	var wide := minf(228.0 / factor, half * 0.58)
	var arrow := maxf(50.0 / factor, half * 0.14)
	_place(accept, row, center, wide)
	_place(previous, row, center - (wide + arrow) * 0.5 - margin, arrow)
	_place(next, row, center + (wide + arrow) * 0.5 + margin, arrow)
	_place(leave, row, center - half * 0.845, half * 0.31)
	_place(skip, row, center + half * 0.845, half * 0.31)
	var leading := ceilf(Paper.font().get_height(font))
	var minor := ceilf(Paper.font().get_height(small))
	_floor = floorf(y - leading - minor - margin * 1.8)
	var max_height := maxf(60.0, _floor - 6.0)
	var unit := maxf(1.0, floorf(minf(max_height / 9.0, size.x / 16.0)))
	stage.size = Vector2(16, 9) * unit
	stage.position = Vector2(center, max_height * 0.5).round() - stage.size * 0.5
	var name_w := maxf(float(font) * 4.5, 88.0 / factor)
	var avail := minf(size.x - 2.0 * margin, 1040.0 / factor)
	var span := avail - name_w - margin * 1.5
	var copy_size := _fit(line.text, font, span)
	var width := minf(span, Paper.font().get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, copy_size).x + 9.0)
	var start := center - (name_w + margin + width) * 0.5
	_speaker_rect = Rect2(start, _floor + margin * 0.48, name_w, leading + margin * 0.20)
	_label(speaker, _speaker_rect, mini(small, font))
	_label(line, Rect2(start + name_w + margin, _speaker_rect.position.y, width, _speaker_rect.size.y), copy_size)
	_label(hint, Rect2(center - avail * 0.5, _speaker_rect.end.y, avail, minor + 2.0), _fit(hint.text, small, avail))
	queue_redraw()


func _fit(value: String, font: int, width: float) -> int:
	var face := Paper.font()
	var smallest := maxi(14, ceili(14.0 / Paper.physical_scale(self))) if is_inside_tree() else 14
	while font > smallest and face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font).x > width - 2:
		font -= 1
	return font


func _label(view: Label, bounds: Rect2, font_size: int) -> void:
	view.add_theme_font_size_override("font_size", font_size)
	view.position = bounds.position.round()
	view.size = bounds.size.ceil()


func _place(button: Button, row: Rect2, x: float, width: float) -> void:
	button.position = Vector2(x - 0.5 * width, row.position.y).round()
	button.size = Vector2(width, row.size.y).round()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	if stage == null: return
	var frame := stage.get_rect()
	draw_rect(frame.grow(8), EDGE)
	draw_rect(frame.grow(5), Paper.TICKET)
	# The two strips of film belong to the viewer, never the stored print.
	if frame.position.x > 34:
		for side in [frame.position.x * 0.5, size.x - frame.position.x * 0.5]:
			for index in 14:
				var pos := Vector2(side, (index + 0.5) * _floor / 14)
				draw_rect(Rect2(pos - Vector2(10,6),Vector2(20,12)), Color("#1a2228"))
	draw_line(Vector2(0, _floor), Vector2(size.x, _floor), Color("#3a474f"), 3)
	draw_rect(_speaker_rect, GOLD)
	draw_circle(_speaker_rect.position + Vector2(0, _speaker_rect.size.y * 0.5), 3.5, INK)
	draw_circle(_speaker_rect.end - Vector2(0, _speaker_rect.size.y * 0.5), 3.5, INK)


func close() -> void:
	if not busy: cancelled.emit()


func move(_direction: int, _jump: bool) -> void:
	pass


func confirm() -> void:
	pass


func skip_lines() -> void:
	pass


func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree() or event.is_echo(): return
	if event is InputEventKey or event is InputEventJoypadButton:
		if not event.is_pressed(): return
		if busy:
			get_viewport().set_input_as_handled()
			return
		var pad_back: bool = event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B
		if pad_back or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			close()
		elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or (event is InputEventKey and event.keycode == KEY_P):
			confirm()
		elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
			move(-1, false)
		elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
			move(1, false)
		elif event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
			move(-1, true)
		elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
			move(1, true)
		elif (event is InputEventKey and event.keycode == KEY_X) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X):
			skip_lines()
		else:
			return
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] and not busy:
		if absf(event.axis_value) < 0.35:
			_stick_held = false
		elif absf(event.axis_value) >= 0.7 and not _stick_held:
			_stick_held = true
			move(int(signf(event.axis_value)), event.axis == JOY_AXIS_LEFT_Y)
	else: return
	get_viewport().set_input_as_handled()
