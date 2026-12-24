extends Control
## First screen of the game: the park running in the background, the name as two
## strips of sticker pictures, and a few lines to choose from. It follows the
## computer's clock, and opens by running up to the present hour. With reduced
## motion everything stands still at that hour.

signal continue_requested
signal new_requested
## Two to four people on this computer.
signal party_requested
signal settings_requested
signal quit_requested

const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const Clock = preload("res://game/ui/title_clock.gd")
const Stage = preload("res://game/ui/title_stage.gd")
const TitleName = preload("res://game/ui/title_name.gd")
const Farewell = preload("res://game/ui/title_farewell.gd")
## The opening starts this many hours back and catches up in this many seconds.
const RUN_BACK := 9.0
const RUN_SECONDS := 3.4
## Height of the key hints at the foot of the screen.
const LEGEND := 34.0

var _menu: VBoxContainer
var _ask: VBoxContainer
var _stage: Stage
var _name: TitleName
var _veil: ColorRect
var _status: Label
var _has_shift := false
var _photos := 0
## Nobody started the story yet, but people have played together.
var _shared := false
var _opened := false
var _run := 0.0
var _tick := 0.0


func _init() -> void:
	name = "TitleScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `has_shift`: there is a save to go back to. `photos`: how many it holds.
## `prints`: the player's own stickers, newest first.
func setup(has_shift: bool, photos: int, prints: Array[Texture2D] = []) -> void:
	_has_shift = has_shift
	_photos = photos
	_shared = photos == 0 and not prints.is_empty()
	if PaperMotion.has_display(): _stage.build(prints)
	# The opening runs once; coming back from playing together finds the park as it is.
	if not _opened:
		_opened = true
		_run = RUN_SECONDS if PaperMotion.enabled() else 0.0
		_name.open(Clock.phase(Clock.hour()), RUN_SECONDS * 0.45)
	_follow_clock()
	_layout()
	_show_menu()


func _ready() -> void:
	var paper := ColorRect.new()
	paper.color = Color("#2c3563")
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	_stage = Stage.new()
	add_child(_stage)
	_veil = ColorRect.new()
	_veil.color = Color(1, 1, 1, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	_stage.flashed.connect(_blink)
	_name = TitleName.new()
	add_child(_name)
	_status = Paper.label("", 16, Paper.ON_ACCENT)
	_status.name = "TitleStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	_status.add_theme_constant_override("outline_size", 6)
	_status.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.17, 0.75))
	add_child(_status)
	_menu = _list("TitleMenu")
	_entry(_menu, "繼續玩", "回到上次離開的地方", continue_requested.emit, "TitleContinue")
	_entry(_menu, "從頭開始", "把進度清掉，重新來過", _new_shift, "TitleNew")
	_entry(_menu, "一起玩", "兩到四個人用同一台電腦玩", party_requested.emit, "TitleParty")
	_entry(_menu, "設定", "聲音、畫面和輔助", settings_requested.emit, "TitleSettings")
	_entry(_menu, "離開", "關閉遊戲", quit_requested.emit, "TitleQuit")
	_ask = _list("TitleAsk")
	var question := Paper.label("", 20, Paper.ON_ACCENT)
	question.name = "TitleQuestion"
	question.add_theme_constant_override("outline_size", 8)
	question.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.17, 0.85))
	_ask.add_child(question)
	_entry(_ask, "清掉，從頭開始", "照片和進度會全部清掉", new_requested.emit, "TitleWipe").danger = true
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
	(_ask.get_node("TitleQuestion") as Label).text = "這樣會清掉 %d 張照片和全部的進度。" % _photos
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
	var margin := roundf(size.x * 0.045)
	var compact := size.y * factor < 620.0 or words > 1.3
	_name.flat = compact
	var grown := (size.x - margin * 2.0) / _name.extent().x if compact else 0.9 * minf(1.0, size.y / 720.0)
	_name.scale = Vector2.ONE * minf(grown, 1.0)
	_name.position = Vector2(margin, roundf(size.y * (0.02 if compact else 0.035)))
	_name.size = _name.extent()
	_status.add_theme_font_size_override("font_size", ceili(16.0 * words))
	var top := _name.position.y + _name.extent().y * _name.scale.y + (10.0 if compact else 12.0)
	var gap := float(_menu.get_theme_constant("separation"))
	# Five lines share what is left above the key hints.
	var share := (size.y - LEGEND - top) / 5.0 - gap
	for list: VBoxContainer in [_menu, _ask]:
		for node: Control in list.get_children():
			if node is Button:
				node.add_theme_font_size_override("font_size", roundi(24.0 * words) if compact else roundi(minf(36.0 * minf(Paper.text_scale(), 1.0 if factor >= 1.0 else 1.25) / factor, share * 0.58)))
				node.custom_minimum_size = Vector2(0, maxf(44.0 / factor, 48.0 if compact else minf(54.0, share)))
			else:
				node.add_theme_font_size_override("font_size", roundi(20.0 * words))
		list.size = Vector2(maxf(340.0, 260.0 * words), 0.0)
		list.position = Vector2(margin + 8.0, top)
	_say()


## The line in the corner, under everything else.
func _say() -> void:
	var book := "拍貼本裡有 %d 張" % _photos if _has_shift else "拍貼本還是空的"
	# Only stickers from the machine so far: "0" would look as if they were gone.
	if _shared: book = "拍貼本裡有大家拍的拍貼"
	_status.text = Clock.greeting(Clock.hour()) + "，" + book
	_status.size = _status.get_combined_minimum_size()
	# Beside the name in a tall window, under everything when the name takes the whole width.
	var low := _name.flat
	_status.position = Vector2(size.x - roundf(size.x * 0.03) - _status.size.x, size.y * 0.97 - _status.size.y if low else roundf(size.y * 0.03))


# --- The clock ------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	if _run > 0.0:
		_run = maxf(0.0, _run - delta)
		_follow_clock()
		return
	_tick -= delta
	if _tick > 0.0: return
	_tick = 0.25
	_follow_clock()
	_name.turn_to(Clock.phase(Clock.hour()))


## The opening runs through the last hours and slows down into the present one.
func _follow_clock() -> void:
	var now := Clock.hour()
	var left := _run / RUN_SECONDS
	var shown := now - RUN_BACK * left * left * (3.0 - 2.0 * left)
	_stage.hour = shown
	var stamp := Clock.stamp(shown)
	if stamp == _name.date: return
	_name.date = stamp
	_say()


## The hero's flash reaches the whole picture, softly.
func _blink() -> void:
	_veil.color.a = 0.2
	create_tween().tween_property(_veil, "color:a", 0.0, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Leaves by photograph: the screen becomes a sticker that falls away in `home`.
func say_goodbye(home: Control) -> void:
	if PaperMotion.enabled(): Farewell.take(home, get_viewport())
