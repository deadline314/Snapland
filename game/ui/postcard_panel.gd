extends Control
## Short shape, rhythm and alignment activities mounted on one postcard stage.
signal shutter
signal cancelled
const Take = preload("res://game/story/postcard_take.gd")
const Stage = preload("res://game/ui/postcard_stage.gd")
const Stops = preload("res://game/story/postcard_stops.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const PrintPage = preload("res://game/ui/print_page.gd")
const HintLine = preload("res://game/ui/hint_line.gd")
var _page: PrintPage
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
	_page = PrintPage.new()
	add_child(_page)
	stage = Stage.new()
	stage.name = "PostcardStage"
	stage.setup(take, world, roles, quiet)
	add_child(stage)
	_title = _label(stop.title, Paper.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_place = _label(Stops.TYPES[stop.kind] + "  /  " + str(stop.spot), Paper.TEAL, HORIZONTAL_ALIGNMENT_LEFT)
	_counter = _label("", Paper.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_prompt = _label("", Paper.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_hint = _label("", Paper.TEAL, HORIZONTAL_ALIGNMENT_CENTER)
	_cancel = _button("返回", "Esc · 我不拍了", _leave)
	_again = _button("重來", "從頭再來一次", _reset)
	_left = _button("◀", "往左邊", _move.bind(Vector2i.LEFT))
	_right = _button("▶", "往右邊", _move.bind(Vector2i.RIGHT))
	_confirm = _button("", "空白鍵", confirm)
	_confirm.name = "PostcardConfirm"
	Paper.set_button_role(_confirm, "primary")
	_nick = LineEdit.new()
	_nick.name = "GuestCredit"
	_nick.max_length = 10
	_nick.placeholder_text = Take.DEFAULT_CREDIT
	_nick.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nick.caret_blink = true
	_nick.tooltip_text = "最多 10 個字，空白就印臨時工"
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
	# The menu's hint line has the bottom of the screen.
	var foot := size.y - HintLine.reserve() / (Paper.physical_scale(self) if is_inside_tree() else 1.0)
	var header := 72.0 if foot >= 620 else 58.0
	var footer := 172.0 if foot >= 620 else 159.0
	if _nick.visible:
		footer += 49
	var extent := minf(1040, minf(size.x - 64, maxf(150, foot - header - footer) * 16 / 9))
	var width := maxf(160, floorf(extent / 16) * 16)
	var mid := size.x * 0.5
	var top := header + floorf((foot - header - footer - width * 9 / 16) * 0.5)
	stage.position = Vector2(mid - width * 0.5, top).round()
	stage.size = Vector2(width, width * 9 / 16)
	var text_width := minf(size.x - 48, 1100)
	var side := text_width * 0.28
	var left := mid - text_width * 0.5
	# The heading stops where the tape on the print begins.
	var heading := top - PrintPage.EDGE - PrintPage.TAB - 8.0
	# The corner tapes come down to the heading; its ends step inside them.
	var tuck := 112.0
	_set_box(_place, Rect2(left + tuck, 8, side - tuck, heading), font - 3)
	_set_box(_title, Rect2(left + side, 8, text_width - 2 * side, heading), font + 3)
	_set_box(_counter, Rect2(size.x - left - side, 8, side - tuck, heading), font - 1)
	var y := top + stage.size.y + 12
	_set_box(_prompt, Rect2(left, y, text_width, 47), font)
	_set_box(_hint, Rect2(left, y + 45, text_width, 30), font - 3)
	_set_box(_nick, Rect2(mid - 151, y + 78, 302, 44), font - 2)
	var row_y := foot - (62 if foot >= 620 else 58)
	var half := minf(size.x * 0.5 - 20, 482)
	var confirm_w := minf(310, 0.62 * half)
	var tab := minf(131, half * 0.30)
	_set_box(_cancel, Rect2(mid - half, row_y, tab, 48), font - 2)
	_set_box(_again, Rect2(mid + half - tab, row_y, tab, 48), font - 2)
	_set_box(_confirm, Rect2(mid - confirm_w / 2, row_y, confirm_w, 48), font)
	_set_box(_left, Rect2(mid - confirm_w / 2 - 84, row_y, 74, 48), font)
	_set_box(_right, Rect2(mid + confirm_w / 2 + 10, row_y, 74, 48), font)
	var reach := minf(mid - 8, text_width * 0.5 + 28)
	_page.arrange(Rect2(mid - reach, 8, reach * 2, foot - 10), stage.get_rect())


func _set_box(control: Control, rect: Rect2, font_size: int) -> void:
	control.add_theme_font_size_override("font_size", font_size)
	control.position = rect.position.round()
	control.size = rect.size.floor()


func _refresh() -> void:
	var beat := take.current()
	var mode := take.mode()
	_counter.text = "%02d  /  %02d" % [mini(take.step + 1, take.stop.steps.size()), take.stop.steps.size()]
	Prompts.tell(_prompt, (str(beat.speaker) + "　" if mode == "talk" else "") + str(beat.get("prompt", "好了，可以拍了。")))
	_again.text = "略過" if mode == "talk" else "重來"
	_again.tooltip_text = "直接到合照" if mode == "talk" else "從頭再來一次"
	_again.visible = not replay or mode == "talk"
	_confirm.text = str(beat.get("action", "重新保存"))
	_nick.visible = mode == "credit"
	if not _nick.visible and _nick.is_inside_tree() and _nick.has_focus():
		_nick.release_focus()
	_left.visible = take.aiming() or not take.options().is_empty() or mode == "trail"
	_right.visible = _left.visible
	var help := "空白鍵　確認"
	if not take.options().is_empty():
		_confirm.text = str(take.options()[take.selection])
		help = "按左右選擇　·　空白鍵 " + str(beat.action)
		if mode == "sequence":
			help = "%s　　%d / %d" % [help, take.count, beat.order.size()]
	elif take.aiming():
		help = "對到了，現在按" if take.aligned() else "用拖的或按左右，對準黃框"
	elif mode == "pump":
		help = "%s　　%d / %d" % [beat.action, take.count, beat.presses]
	elif mode == "trail":
		help = "按住拖著畫，或用方向鍵畫"
	elif mode == "credit":
		help = "最多 10 個字　·　空白就印臨時工"
	elif mode == "talk":
		help = "空白鍵　下一句"
	if not take.tip.is_empty():
		help = take.tip
	Prompts.tell(_hint, help)
	_hint.add_theme_color_override("font_color", Paper.TEAL if take.tip.is_empty() else Paper.GOLD)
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
	Prompts.tell(_prompt, message)
	Prompts.tell(_hint, "空白鍵　回到原地")
	_cancel.hide()
	_again.hide()
	_layout()


func retry() -> void:
	busy = false
	_confirm.disabled = false
	take.tip = "剛剛沒有存到，再拍一次。"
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
