extends Control
## Short shape, rhythm and alignment activities mounted on one postcard stage.
signal shutter
signal cancelled
const Take = preload("res://game/story/postcard_take.gd")
const Stage = preload("res://game/ui/postcard_stage.gd")
const Stops = preload("res://game/story/postcard_stops.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const MIDNIGHT := Color("#201934")
const CREAM := Color("#ffedd1")
const MINT := Color("#9ae9d5")
const HONEY := Color("#ffce70")
var take: Take
var stage: Stage
var replay := false
var busy := false
var developed := false
var _audio: Node
var _title: Label
var _place: Label
var _counter: Label
var _prompt: Label
var _hint: Label
var _confirm: Button
var _left: Button
var _right: Button
var _cancel: Button
var _again: Button
var _nick: LineEdit
var _stick_held := false
var _drag := false


func setup(stop: Dictionary, world: Node3D, audio: Node, roles: Dictionary, viewing := false) -> void:
	var quiet := bool(Progress.settings.reduced_motion)
	take = Take.new(stop, quiet or bool(Progress.settings.assist))
	replay = viewing
	_audio = audio
	name = "PostcardPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	stage = Stage.new()
	stage.name = "PostcardStage"
	stage.setup(take, world, roles, quiet)
	add_child(stage)
	_title = _label(stop.title, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_place = _label(Stops.TYPES[stop.kind] + "  /  " + str(stop.spot), MINT, HORIZONTAL_ALIGNMENT_LEFT)
	_counter = _label("", HONEY, HORIZONTAL_ALIGNMENT_RIGHT)
	_prompt = _label("", CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_hint = _label("", MINT, HORIZONTAL_ALIGNMENT_CENTER)
	_cancel = _button("返回", "Esc · 收起相機", _leave)
	_again = _button("重來", "免費重置這一幕", _reset)
	_left = _button("◀", "向左", _move.bind(Vector2i.LEFT))
	_right = _button("▶", "向右", _move.bind(Vector2i.RIGHT))
	_confirm = _button("", "空白鍵或手把 A", confirm)
	_confirm.name = "PostcardConfirm"
	_nick = LineEdit.new()
	_nick.name = "GuestCredit"
	_nick.max_length = 10
	_nick.placeholder_text = Take.DEFAULT_CREDIT
	_nick.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nick.caret_blink = true
	_nick.tooltip_text = "最多 10 字，留白用預設名"
	_nick.text_submitted.connect(_submit_credit)
	add_child(_nick)
	resized.connect(_layout)
	_refresh()


func _label(value: String, tone: Color, alignment: HorizontalAlignment) -> Label:
	var result := Paper.label(value, 20, tone)
	result.horizontal_alignment = alignment
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(result)
	return result


func _button(title: String, hint: String, action: Callable) -> Button:
	var result := Paper.button(title, action, self)
	result.tooltip_text = hint
	result.focus_mode = Control.FOCUS_NONE
	return result


func _layout() -> void:
	if not is_instance_valid(stage) or not is_instance_valid(_confirm) or size.x < 2 or size.y < 2:
		return
	var s := clampf(float(Progress.settings.ui_scale), 0.8, 1.25)
	var font := clampi(roundi(21 * s), 17, 25 if size.x >= 960 else 20)
	var header := 64.0 if size.y >= 650 else 53.0
	var footer := 166.0 if size.y >= 650 else 153.0
	if _nick.visible:
		footer += 49
	var extent := minf(1040, minf(size.x - 64, maxf(150, size.y - header - footer) * 16 / 9))
	var width := maxf(160, floorf(extent / 16) * 16)
	var mid := size.x * 0.5
	var top := header + floorf((size.y - header - footer - width * 9 / 16) * 0.5)
	stage.position = Vector2(mid - width * 0.5, top).round()
	stage.size = Vector2(width, width * 9 / 16)
	var text_width := minf(size.x - 48, 1100)
	var side := text_width * 0.28
	var left := mid - text_width * 0.5
	_set_box(_place, Rect2(left, 0, side, top), font - 3)
	_set_box(_title, Rect2(left + side, 0, text_width - 2 * side, top), font + 3)
	_set_box(_counter, Rect2(size.x - left - side, 0, side, top), font - 1)
	var y := top + stage.size.y + 6
	_set_box(_prompt, Rect2(left, y, text_width, 47), font)
	_set_box(_hint, Rect2(left, y + 45, text_width, 30), font - 3)
	_set_box(_nick, Rect2(mid - 151, y + 78, 302, 44), font - 2)
	var row_y := size.y - (70 if size.y >= 650 else 63)
	var half := minf(size.x * 0.5 - 20, 482)
	var confirm_w := minf(310, 0.62 * half)
	var tab := minf(131, half * 0.30)
	_set_box(_cancel, Rect2(mid - half, row_y, tab, 48), font - 2)
	_set_box(_again, Rect2(mid + half - tab, row_y, tab, 48), font - 2)
	_set_box(_confirm, Rect2(mid - confirm_w / 2, row_y, confirm_w, 48), font)
	_set_box(_left, Rect2(mid - confirm_w / 2 - 84, row_y, 74, 48), font)
	_set_box(_right, Rect2(mid + confirm_w / 2 + 10, row_y, 74, 48), font)
	queue_redraw()


func _set_box(control: Control, rect: Rect2, font_size: int) -> void:
	control.add_theme_font_size_override("font_size", font_size)
	control.position = rect.position.round()
	control.size = rect.size.floor()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), MIDNIGHT)
	if stage == null:
		return
	var card := stage.get_rect()
	for x in [card.position.x, card.end.x]:
		var side := -1 if x < size.x * 0.5 else 1
		for i in range(0, int(card.size.y) - 20, 28):
			draw_rect(Rect2(x + side * 28 - 6, card.position.y + i + 5, 12, 17), Color("#4c3a5c"))
	draw_rect(card.grow(8), Color("#100d23"))
	draw_rect(card.grow(5), CREAM)
	draw_rect(card.grow(2), Color("#674058"))


func _refresh() -> void:
	var beat := take.current()
	var mode := take.mode()
	_counter.text = "%02d  /  %02d" % [mini(take.step + 1, take.stop.steps.size()), take.stop.steps.size()]
	_prompt.text = str(beat.get("prompt", "相機準備好了"))
	if mode == "talk":
		_prompt.text = str(beat.speaker) + "　" + _prompt.text
	_again.text = "略過" if mode == "talk" else "重來"
	_again.tooltip_text = "直接到合照" if mode == "talk" else "免費重置這一幕"
	_again.visible = not replay or mode == "talk"
	_confirm.text = str(beat.get("action", "重新保存"))
	_nick.visible = mode == "credit"
	if not _nick.visible and _nick.is_inside_tree() and _nick.has_focus():
		_nick.release_focus()
	_left.visible = take.aiming() or not take.options().is_empty() or mode == "trail"
	_right.visible = _left.visible
	var help := "空白鍵 / A　確認"
	if not take.options().is_empty():
		_confirm.text = str(take.options()[take.selection])
		help = "左右選擇　·　空白鍵 / A " + str(beat.action)
		if mode == "sequence":
			help = "%s　　%d / %d" % [help, take.count, beat.order.size()]
	elif take.aiming():
		help = "已對準，按下確認" if take.aligned() else "拖動圖案或按左右鍵，對準黃框"
	elif mode == "pump":
		help = "%s　　%d / %d" % [beat.action, take.count, beat.presses]
	elif mode == "trail":
		help = "按住滑鼠拖曳，或用方向鍵移動筆尖"
	elif mode == "credit":
		help = "最多 10 字　·　留白用預設名"
	elif mode == "talk":
		help = "空白鍵 / A　下一句"
	if not take.tip.is_empty():
		help = take.tip
	_hint.text = help
	_hint.add_theme_color_override("font_color", MINT if take.tip.is_empty() else HONEY)
	stage.refresh()
	_layout()


func _reset() -> void:
	if busy:
		return
	if take.mode() == "talk":
		take.skip_dialogue()
	else:
		take = Take.new(take.stop, take.manual)
		stage.take = take
		_nick.clear()
	_drag = false
	_refresh()


func _leave() -> void:
	if not busy:
		cancelled.emit()


func _submit_credit(_text: String) -> void:
	confirm()


func _move(direction: Vector2i) -> void:
	if busy or take.done():
		return
	var previous := take.selection
	take.move(direction)
	if take.mode() == "pick" and take.selection != previous:
		take.swatch = take.selection
	if take.stop.art in [1, 23] or take.mode() == "sequence":
		_audio.play_note([55, 62, 67][take.selection])
	_refresh()


func confirm() -> void:
	if busy or not is_inside_tree():
		return
	if developed:
		_leave()
		return
	if not take.done():
		var note: bool = take.mode() == "sequence" or take.stop.art == 23 and take.mode() == "pick"
		var choice := take.selection
		take.press(_nick.text)
		if not take.tip.is_empty():
			_audio.play_sfx("soft_error")
		elif note:
			_audio.play_note([55, 62, 67][choice])
		else:
			_audio.play_sfx("interact")
		_drag = false
		_refresh()
	if take.done():
		busy = true
		_confirm.disabled = true
		shutter.emit()


func show_print(message: String) -> void:
	developed = true
	busy = false
	_confirm.disabled = false
	_confirm.text = "收好照片"
	_prompt.text = message
	_hint.text = "空白鍵 / A　回到原地"
	_cancel.hide()
	_again.hide()
	_layout()


func retry() -> void:
	busy = false
	_confirm.disabled = false
	take.tip = "照片沒有存好，請再試一次。"
	_refresh()


func _pointer(at: Vector2) -> void:
	var local := (at - stage.position) / stage.size
	if take.mode() == "trail":
		take.draw_to(local)
	elif take.aiming():
		take.offset = clampi(roundi((local.x * 960 - 603) / 68), -3, 3)
		take.tip = ""
	_refresh()


func _gui_input(event: InputEvent) -> void:
	if busy or not (take.aiming() or take.mode() == "trail"):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed and stage.get_rect().has_point(event.position)
		if _drag:
			_pointer(event.position)
			accept_event()
	elif event is InputEventMouseMotion and _drag:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_pointer(event.position)
			accept_event()
		else:
			_drag = false


func _input(event: InputEvent) -> void:
	if not visible or busy or not is_inside_tree():
		return
	if event.is_action_pressed("pause") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		_leave()
	elif _nick.has_focus() and event is InputEventKey:
		return
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		confirm()
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		if absf(event.axis_value) < 0.35:
			_stick_held = false
		elif absf(event.axis_value) >= 0.70 and not _stick_held:
			_stick_held = true
			var axis := Vector2i.RIGHT if event.axis == JOY_AXIS_LEFT_X else Vector2i.DOWN
			_move(axis * int(signf(event.axis_value)))
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("move_left", true):
		_move(Vector2i.LEFT)
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("move_right", true):
		_move(Vector2i.RIGHT)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("move_up", true):
		_move(Vector2i.UP)
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("move_down", true):
		_move(Vector2i.DOWN)
	else:
		return
	get_viewport().set_input_as_handled()
