extends Control
## First screen of the game: one still, the name, four lines to choose from.
## The picture never moves; only its bulbs, the sticker machine and the rain in
## front of it do, and with reduced motion not even those.

signal continue_requested
signal new_requested
signal settings_requested
signal quit_requested

const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const STILL := preload("res://assets/ui/title/title-pier.png")
## The lights in the still, in 0..1 of the picture: its bulbs, the wheel and the
## pink tube over the sticker machine. The last two bulbs have a bad contact.
const BULBS: Array[Vector2] = [Vector2(0.9871, 0.2199), Vector2(0.9586, 0.2482), Vector2(0.9072, 0.2818), Vector2(0.8523, 0.3166), Vector2(0.8068, 0.3403), Vector2(0.7146, 0.2847), Vector2(0.8782, 0.297), Vector2(0.832, 0.3268)]
const WHEEL := Vector2(0.612, 0.325)
const TUBE := Vector2(0.896, 0.491)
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
## The player's newest stickers, taped to the right edge of the screen.
var _prints: Array[Texture2D] = []
var _glow: GradientTexture2D


func _init() -> void:
	name = "TitleScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `has_shift`: there is a save to go back to. `photos`: how many it holds.
func setup(has_shift: bool, photos: int, prints: Array[Texture2D] = []) -> void:
	_has_shift = has_shift
	_prints = prints
	_weather.queue_redraw()
	_photos = photos
	_status.text = "拍貼本裡有 %d 張" % photos if has_shift else "拍貼本還是空的"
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
	_glow = GradientTexture2D.new()
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.gradient = Gradient.new()
	_glow.gradient.set_color(0, Color.WHITE)
	_glow.gradient.set_color(1, Color(1, 1, 1, 0))
	_weather = Control.new()
	_weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_weather.draw.connect(_draw_weather)
	add_child(_weather)
	_name = Paper.label("SNAPLAND", 104, Paper.ON_ACCENT)
	_name.name = "TitleName"
	_name.theme_type_variation = &"TitleLabel"
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_name)
	_line = Paper.label("把不見的人，一張一張拍回來。", 20, Paper.ON_ACCENT)
	_line.theme_type_variation = &"TitleLabel"
	_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_line)
	_status = Paper.label("", 16, Paper.ON_ACCENT)
	_status.name = "TitleStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_status)
	_menu = _list("TitleMenu")
	_entry(_menu, "繼續玩", "回到上次離開的地方", continue_requested.emit, "TitleContinue")
	_entry(_menu, "從頭開始", "把進度清掉，重新來過", _new_shift, "TitleNew")
	_entry(_menu, "設定", "聲音、畫面和輔助", settings_requested.emit, "TitleSettings")
	_entry(_menu, "離開", "關閉遊戲", quit_requested.emit, "TitleQuit")
	_ask = _list("TitleAsk")
	var question := Paper.label("", 20, Paper.ON_ACCENT)
	question.name = "TitleQuestion"
	_ask.add_child(question)
	_entry(_ask, "清掉，從頭開始", "相片和進度會全部清掉", new_requested.emit, "TitleWipe").danger = true
	_entry(_ask, "不要清", "什麼都不會動到", _show_menu, "TitleKeep")
	resized.connect(_layout)
	get_window().size_changed.connect(_layout)
	_layout()
	_show_menu()


func _list(node_name: String) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.name = node_name
	list.add_theme_constant_override("separation", 8)
	add_child(list)
	return list


func _entry(list: VBoxContainer, words: String, hint: String, action: Callable, node_name: String) -> Collage.Item:
	var button := Paper.button(words, action, list)
	button.name = node_name
	button.tooltip_text = hint
	button.theme_type_variation = &"TitleLabel"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.set_meta(&"title_entry", true)
	var line := Collage.dress(button, "entry", list.find_children("*", "Button", false, false).size() - 1)
	line.strip = true
	return line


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


func _draw_prints(now: float) -> void:
	var tall := minf(size.y * 0.22, size.x * 0.14)
	var sheet := Vector2(tall * 0.8, tall)
	for index in mini(3, _prints.size()):
		var picture := _prints[index]
		if picture == null: continue
		var at := Vector2(size.x - sheet.x * (0.72 + 0.98 * index), size.y - tall * (0.66 + 0.09 * (index % 2)))
		var lean: float = [0.09, -0.06, 0.05][index] + 0.008 * sin(now * 1.3 + index * 2.1)
		_weather.draw_set_transform(at, lean)
		var card := Rect2(-sheet * 0.5, sheet)
		_weather.draw_rect(Rect2(card.position + Vector2(4, 6), card.size), Color(0, 0, 0, 0.4))
		_weather.draw_rect(card.grow(5.0), Paper.TICKET)
		_weather.draw_texture_rect(picture, card, false)
		_weather.draw_rect(Rect2(-sheet.x * 0.22, card.position.y - 14.0, sheet.x * 0.44, 18.0), Color(Paper.TAPES[index], 0.88))
	_weather.draw_set_transform(Vector2.ZERO)


func _light(at: Vector2, extent: Vector2, tone: Color) -> void:
	_weather.draw_texture_rect(_glow, Rect2(at - extent * 0.5, extent), false, tone)


## Rain, and lights that breathe. Positions come from the clock alone.
func _draw_weather() -> void:
	var now := Time.get_ticks_msec() * 0.001 if PaperMotion.enabled() else 0.0
	var picture := STILL.get_size()
	var fit := maxf(size.x / picture.x, size.y / picture.y)
	var origin := (size - picture * fit) * 0.5
	for index in BULBS.size():
		var at := origin + BULBS[index] * picture * fit
		var out := now > 0.0 and index >= BULBS.size() - 2 and (fposmod(now + index * 1.7, 6.1) < 0.12 or fposmod(now, 3.7) < 0.06)
		if out: _light(at, Vector2(46, 58) * fit, Color(0, 0, 0, 0.95))
		else: _light(at, Vector2.ONE * 110.0 * fit, Color(1.0, 0.72, 0.36, 0.17 + 0.06 * sin(now * 1.9 + index * 1.3)))
	_light(origin + WHEEL * picture * fit, Vector2.ONE * 380.0 * fit, Color(1.0, 0.7, 0.4, 0.07 + 0.035 * sin(now * 0.8)))
	_light(origin + TUBE * picture * fit, Vector2(420, 190) * fit, Color(1.0, 0.36, 0.7, 0.17 + 0.05 * sin(now * 2.3)))
	_draw_prints(now)
	if now == 0.0: return
	for drop in RAIN:
		var speed := 900.0 + (drop * 53) % 420
		var x := fposmod(drop * 197.0 + now * -60.0, size.x)
		var y := fposmod(drop * 331.0 + now * speed, size.y + 80.0) - 40.0
		var near := (drop % 5) / 5.0
		_weather.draw_rect(Rect2(roundf(x), roundf(y), 1.0, 16.0 + near * 22.0), Color(0.62, 0.75, 0.78, 0.05 + near * 0.1))
