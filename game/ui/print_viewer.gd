extends Control
## One picture of the round, held up close over the result page: as large as the
## window allows, at the size it was taken. Left and right change the picture; the
## back key or another press puts it down again.
const Paper := preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const PaperMotion := preload("res://game/ui/paper_motion.gd")
const HintLine := preload("res://game/ui/hint_line.gd")

## White paper round the picture, and the air round the paper (window pixels).
const RIM := 8.0
const AIR := 6.0
const KEY := 44.0
## A double click on the small print must not put the large one straight down again.
const SETTLE := 400

## Told which picture was on show when it was put down.
signal put_down(index: int)

var index := 0
var _count := 0
## index -> Texture2D; the large pictures are only read when they are looked at.
var _read := Callable()
var _picture := TextureRect.new()
var _press := TextureButton.new()
var _caption: Label
var _turns: Array[Button] = []
var _paper := Rect2()
var _opened := 0
var _stick := false


func setup(first: int, count: int, read: Callable) -> void:
	index = first
	_count = count
	_read = read


func _ready() -> void:
	name = "ResultPhotoViewer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 1000
	mouse_filter = Control.MOUSE_FILTER_STOP
	_picture.name = "ResultPhotoLarge"
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_press.name = "ResultPhotoPutDown"
	_press.tooltip_text = "再按一次就會回到結算畫面"
	_press.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_press.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_press.pressed.connect(close)
	_picture.add_child(_press)
	if _count > 1:
		_caption = Paper.label("", 16, Paper.TICKET_INK)
		_caption.name = "ResultPhotoCaption"
		_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_caption)
		for way in [-1, 1]:
			var turn := Paper.button("‹" if way < 0 else "›", step.bind(way), self)
			turn.name = "ResultPhotoPrevious" if way < 0 else "ResultPhotoNext"
			turn.tooltip_text = "看上一張照片" if way < 0 else "看下一張照片"
			turn.focus_mode = Control.FOCUS_NONE
			turn.custom_minimum_size = Vector2(KEY, KEY)
			_turns.append(turn)
	_opened = Time.get_ticks_msec()
	resized.connect(_fit)
	# The window can shrink while the canvas keeps its size.
	get_viewport().size_changed.connect(_fit)
	_show()
	_press.grab_focus()
	PaperMotion.fade_in(self, 0.12)


func step(way: int) -> void:
	if _count < 2: return
	index = posmod(index + way, _count)
	_show()


func close() -> void:
	if is_queued_for_deletion(): return
	put_down.emit(index)
	queue_free()


func _show() -> void:
	_picture.texture = _read.call(index)
	if _caption != null: Prompts.tell(_caption, "這是第 %d 張照片，一共有 %d 張。按左右鍵可以換一張看。" % [index + 1, _count])
	_fit()


func _fit() -> void:
	var factor := Paper.physical_scale(self)
	Paper.adapt_menu(self, factor)
	var air := AIR / factor
	var rim := RIM / factor
	var side := air if _turns.is_empty() else KEY / factor + air * 2.0
	var foot := rim
	if _caption != null:
		_caption.reset_size()
		foot = _caption.size.y + rim * 0.5
	var room := Vector2(size.x - side * 2.0, size.y - HintLine.reserve() / factor - air * 2.0)
	var most := room - Vector2(rim * 2.0, rim + foot)
	var taken := _picture.texture.get_size() if _picture.texture != null else Vector2(16, 9)
	var extent := (taken * minf(most.x / taken.x, most.y / taken.y)).floor()
	_paper.size = extent + Vector2(rim * 2.0, rim + foot)
	_paper.position = (Vector2(side, air) + (room - _paper.size) * 0.5).round()
	_picture.position = _paper.position + Vector2(rim, rim)
	_picture.size = extent
	if _caption != null: _caption.position = Vector2(_paper.get_center().x - _caption.size.x * 0.5, _picture.position.y + extent.y + rim * 0.25).round()
	for turn in _turns:
		turn.reset_size()
		var left := _paper.position.x - air - turn.size.x if turn == _turns[0] else _paper.end.x + air
		turn.position = Vector2(left, _paper.get_center().y - turn.size.y * 0.5).round()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Paper.SHADE, 0.92))
	Paper.Board.lift(get_canvas_item(), _paper, 10.0)
	draw_rect(_paper, Paper.TICKET)


## Every key that would act on the page below stops here.
func _input(event: InputEvent) -> void:
	if is_queued_for_deletion() or not is_visible_in_tree(): return
	var pad_back: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	if pad_back or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"): close()
	elif event is InputEventMouseButton and event.double_click and Time.get_ticks_msec() - _opened < SETTLE: pass
	elif event.is_action("ui_left") or event.is_action("ui_right"):
		var way := int(event.is_action_pressed("ui_right")) - int(event.is_action_pressed("ui_left"))
		# A stick reports many times on its way out; that is still one push.
		var pushed := _stick
		if event is InputEventJoypadMotion: _stick = way != 0
		if way != 0 and not (event is InputEventJoypadMotion and pushed): step(way)
	elif event.is_action("ui_up") or event.is_action("ui_down") or event.is_action("ui_focus_next") or event.is_action("ui_focus_prev"): pass
	else: return
	get_viewport().set_input_as_handled()


## A click beside the picture puts it down as well.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: close()
