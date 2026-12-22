extends Control
## First screen of the game: one still, the name, four lines to choose from.
## The picture never moves; only the lamp, the red sign and the rain in front of
## it do, and with reduced motion not even those.

signal continue_requested
signal new_requested
signal settings_requested
signal quit_requested

const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const STILL := preload("res://assets/ui/title/title-dock.png")
## Where the red sign and the lamp pool sit in the still, in 0..1 of the picture.
const SIGN := Vector2(0.8184, 0.3)
const RAIN := 46

var _menu: VBoxContainer
var _ask: VBoxContainer
var _still: TextureRect
var _weather: Control
var _name: Label
var _line: Label
var _status: Label
var _has_shift := false
var _photos := 0


func _init() -> void:
	name = "TitleScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `has_shift`: there is a save to go back to. `photos`: how many it holds.
func setup(has_shift: bool, photos: int) -> void:
	_has_shift = has_shift
	_photos = photos
	_status.text = "名冊　%d 張相片" % photos if has_shift else "名冊　還沒到職"
	_layout()
	_show_menu()


func _ready() -> void:
	var black := ColorRect.new()
	black.color = Color("#010204")
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_still = TextureRect.new()
	_still.texture = STILL
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_still)
	_weather = Control.new()
	_weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weather.draw.connect(_draw_weather)
	add_child(_weather)
	_name = Paper.label("SNAPLAND", 104)
	_name.name = "TitleName"
	_name.theme_type_variation = &"TitleLabel"
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_name)
	_line = Paper.label("永晝育樂　園區值班終端", 20, Paper.GOLD)
	_line.theme_type_variation = &"TitleLabel"
	_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_line)
	_status = Paper.label("", 16, Paper.TEAL)
	_status.name = "TitleStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_status)
	_menu = _list("TitleMenu")
	_entry(_menu, "繼續值班", "回到上次離開的地方", continue_requested.emit, "TitleContinue")
	_entry(_menu, "重新到職", "把進度清掉，從頭開始", _new_shift, "TitleNew")
	_entry(_menu, "設定", "聲音、畫面和輔助", settings_requested.emit, "TitleSettings")
	_entry(_menu, "離開", "關閉遊戲", quit_requested.emit, "TitleQuit")
	_ask = _list("TitleAsk")
	var question := Paper.label("", 20, Paper.CORAL)
	question.name = "TitleQuestion"
	_ask.add_child(question)
	_entry(_ask, "清空並到職", "相片和進度會全部清掉", new_requested.emit, "TitleWipe").danger = true
	_entry(_ask, "保留進度", "取消，什麼都不會清掉", _show_menu, "TitleKeep")
	resized.connect(_layout)
	get_window().size_changed.connect(_layout)
	_layout()
	_show_menu()


func _list(node_name: String) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.name = node_name
	list.add_theme_constant_override("separation", 0)
	add_child(list)
	return list


func _entry(list: VBoxContainer, words: String, hint: String, action: Callable, node_name: String) -> Collage.Item:
	var button := Paper.button(words, action, list)
	button.name = node_name
	button.tooltip_text = hint
	button.theme_type_variation = &"TitleLabel"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.set_meta(&"title_entry", true)
	return Collage.dress(button, "entry", list.find_children("*", "Button", false, false).size() - 1)


func _new_shift() -> void:
	if not _has_shift:
		new_requested.emit()
		return
	(_ask.get_node("TitleQuestion") as Label).text = "這樣會清掉 %d 張相片和全部的進度。" % _photos
	_menu.hide()
	_ask.show()
	(_ask.get_node("TitleKeep") as Button).grab_focus()


func _show_menu() -> void:
	_ask.hide()
	_menu.show()
	var carry_on := _menu.get_node("TitleContinue") as Button
	carry_on.visible = _has_shift
	focus_first()


func focus_first() -> void:
	for button: Button in (_ask if _ask.visible else _menu).find_children("*", "Button", false, false):
		if button.visible:
			button.grab_focus()
			return


## Back key: leaves the question, otherwise does nothing.
func back() -> void:
	if _ask.visible: _show_menu()


func _layout() -> void:
	if not is_instance_valid(_menu): return
	var factor := Paper.physical_scale(self)
	var words := Paper.text_scale() / factor
	var margin := roundf(size.x * 0.06)
	var compact := size.y * factor < 620.0
	# The dot face is crisp on whole multiples of its 12 px grid.
	_name.add_theme_font_size_override("font_size", 96 if compact else 144)
	_name.position = Vector2(margin - 4.0, roundf(size.y * (0.0 if compact else 0.06)))
	_name.size = _name.get_combined_minimum_size()
	_line.add_theme_font_size_override("font_size", roundi(24.0 * words))
	_line.size = _line.get_combined_minimum_size()
	_line.position = Vector2(margin, roundf(_name.position.y + _name.get_theme_font("font").get_ascent(_name.get_theme_font_size("font_size")) + 22.0))
	_status.add_theme_font_size_override("font_size", ceili(16.0 * words))
	for list: VBoxContainer in [_menu, _ask]:
		for node: Control in list.get_children():
			if node is Button:
				node.add_theme_font_size_override("font_size", roundi(24.0 * words) if compact else roundi(36.0 * minf(Paper.text_scale(), 1.0 if factor >= 1.0 else 1.25) / factor))
				node.custom_minimum_size = Vector2(0, maxf(44.0 / factor, 48.0 if compact else 54.0))
			else:
				node.add_theme_font_size_override("font_size", roundi(20.0 * words))
		list.size = Vector2(maxf(380.0, 260.0 * words), 0.0)
		list.position = Vector2(margin, _line.position.y + _line.size.y + (14.0 if compact else 30.0))
	_status.size = _status.get_combined_minimum_size()
	_status.position = Vector2(size.x - margin - _status.size.x, roundf(size.y * 0.06))


func _process(_delta: float) -> void:
	if PaperMotion.enabled() and is_visible_in_tree(): _weather.queue_redraw()


## Rain, and the red sign's bad ballast. Positions come from the clock alone.
func _draw_weather() -> void:
	var now := Time.get_ticks_msec() * 0.001 if PaperMotion.enabled() else 0.0
	var picture := STILL.get_size()
	var fit := maxf(size.x / picture.x, size.y / picture.y)
	var origin := (size - picture * fit) * 0.5
	var lamp := origin + SIGN * picture * fit
	var flicker := 1.0 if now == 0.0 else (0.25 if fposmod(now, 6.1) < 0.09 or fposmod(now, 2.7) < 0.05 else 0.85 + 0.15 * sin(now * 13.0))
	if flicker < 0.5: _weather.draw_rect(Rect2(lamp - Vector2(16, 24) * fit, Vector2(32, 48) * fit), Color(0, 0, 0, 0.72))
	if now == 0.0: return
	for drop in RAIN:
		var speed := 900.0 + (drop * 53) % 420
		var x := fposmod(drop * 197.0 + now * -60.0, size.x)
		var y := fposmod(drop * 331.0 + now * speed, size.y + 80.0) - 40.0
		var near := (drop % 5) / 5.0
		_weather.draw_rect(Rect2(roundf(x), roundf(y), 1.0, 16.0 + near * 22.0), Color(0.62, 0.75, 0.78, 0.05 + near * 0.1))
