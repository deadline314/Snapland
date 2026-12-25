extends Control
## A reversible themed set. The owner alone persists and awards the selected card.
signal capture_requested(image: Image)
signal close_requested()

const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Lessons = preload("res://game/ui/tutorial_catalog.gd")
const AvatarRenderer = preload("res://game/world/avatar_renderer.gd")
const PrintPage = preload("res://game/ui/print_page.gd")
const HintLine = preload("res://game/ui/hint_line.gd")
const PHOTO_SIZE := Vector2i(1280,720)
const MAX_PIXELS := 4 * 1024 * 1024
const PROPS := [
	["balloon","mailbox","kite"], ["kite","balloon","lantern"],
	["flower_horn","lantern","camera"], ["sign","visitor","tourist_blue"],
	["hat","visitor","tourist_coral"], ["mascot","visitor","flower_horn"],
	["camera","lantern","sign"], ["flower_horn","lantern","mascot"],
	["bench","visitor","tourist_gold"], ["lantern","sign","camera"],
	["sign","mailbox","lantern"], ["flower_horn","lantern","camera"],
	["lantern","sign","bench"], ["sign","lantern","visitor"], ["lantern","camera","sign"], ["sign","mailbox","visitor"], ["mascot","flower_horn","visitor"], ["bench","sign","tourist_blue"], ["mailbox","lantern","tourist_coral"], ["kite","lantern","tourist_gold"], ["flower_horn","camera","tourist_coral"], ["sign","camera","tourist_blue"], ["kite","camera","tourist_gold"], ["mailbox","camera","bench"],
	["bench","sign","camera"], ["flower_horn","bench","camera"], ["lantern","sign","camera"], ["bench","lantern","camera"], ["sign","camera","lantern"],
	["flower_horn","lantern","camera"], ["bench","sign","camera"], ["lantern","camera","bench"], ["camera","bench","sign"], ["kite","sign","bench"], ["lantern","mailbox","bench"], ["camera","flower_horn","bench"], ["lantern","visitor","flower_horn"],
	["lantern","bench","sign"], ["lantern","kite","sign"], ["camera","lantern","sign"], ["lantern","bench","camera"], ["sign","bench","lantern"], ["bench","lantern","camera"], ["lantern","kite","bench"], ["bench","lantern","sign"], ["bench","kite","camera"], ["lantern","sign","camera"], ["bench","sign","lantern"],
]
const PROP_LABELS := {"balloon":"氣球", "mailbox":"郵箱", "kite":"風箏", "lantern":"燈籠", "flower_horn":"花喇叭", "camera":"相機", "sign":"指示牌", "visitor":"訪客", "tourist_blue":"藍衣訪客", "tourist_coral":"紅衣訪客", "hat":"帽子", "mascot":"吉祥物", "bench":"長椅", "tourist_gold":"金衣訪客"}

class CopyScroll extends ScrollContainer:
	func _get_minimum_size() -> Vector2:
		return custom_minimum_size

class SetPicture extends Control:
	var backdrop: Texture2D
	var hero: Texture2D
	var prop: Texture2D
	var title := ""
	var framing := 1
	var distance := 1
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,Vector2(1280,720)),Paper.FRAME)
		draw_rect(Rect2(32,100,1216,588),Paper.TICKET)
		draw_rect(Rect2(44,112,1192,480),Color("#26323a"))
		if backdrop != null:
			var extent := backdrop.get_size()*minf(1156.0/backdrop.get_width(),420.0/backdrop.get_height())
			draw_texture_rect(backdrop,Rect2(Vector2(640,340)-extent*0.5,extent),false,Color(0.65,0.72,0.72))
		draw_rect(Rect2(44,550,1192,126),Color("#10161a"))
		draw_line(Vector2(44,550),Vector2(1236,550),Color("#a9bda6"),4)
		var zoom: float = [1.18,1.0,0.8][distance]
		var center: float = [470.0,640.0,810.0][framing]
		if hero != null:
			var height := 410.0*zoom
			var width := height*hero.get_width()/hero.get_height()
			draw_texture_rect(hero,Rect2(center-220*zoom-width/2,620-height,width,height),false)
		if prop != null:
			var height := 270.0*zoom
			var width := height*prop.get_width()/prop.get_height()
			draw_texture_rect(prop,Rect2(center+170*zoom-width/2,620-height,width,height),false)
		draw_string(Paper.font(),Vector2(50,64),title+"｜這是補拍，不算過關",HORIZONTAL_ALIGNMENT_LEFT,1180,30,Paper.INK)
		draw_string(Paper.font(),Vector2(80,168),"示範背景",HORIZONTAL_ALIGNMENT_LEFT,400,22,Color("#e8dcc0"))

var current_step := 0
var _configured := false
var _definition: Dictionary = {}
var _devil := false
var _lesson: Dictionary = {}
var _source: Texture2D
var _valid := false
var _closed := false
var _capturing := false
var _awaiting_result := false
var _saved := false
var _capture_generation := 0
var _framing := 1
var _decoration := 0
var _distance := 1
var _props: Array[Texture2D] = []
var _viewport: SubViewport
var _picture: SetPicture
var _preview: TextureRect
var _frame: MarginContainer
var _title: Label
var _step: Label
var _hint: Label
var _status: Label
var _choices: VBoxContainer
var _choice_buttons: Array[Button] = []
var _back: Button
var _next: Button
var _shutter: Button
var _close: Button
var _column: VBoxContainer
var _margin: MarginContainer
var _page: PrintPage
var _scroll: ScrollContainer
var _previous_focus: WeakRef

func setup(definition: Dictionary, devil: bool, lesson: Dictionary) -> void:
	if _configured: return
	_configured = true
	var id := str(definition.get("id",""))
	var canonical := Catalog.find(id)
	if canonical.is_empty() or canonical.id != id or definition != canonical: return
	var expected := Lessons.new().get_lesson(id)
	if expected.is_empty() or lesson != expected: return
	_definition = canonical.duplicate(true)
	_devil = devil
	_lesson = expected

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Paper.theme()
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null: _previous_focus = weakref(focus)
	_build_ui()
	_valid = _load_set()
	_refresh()
	get_viewport().size_changed.connect(_layout)
	_layout()
	(_next if _valid else _close).grab_focus()

static func _valid_texture(texture: Texture2D) -> bool:
	if texture == null: return false
	var width := texture.get_width()
	var height := texture.get_height()
	return width > 0 and height > 0 and width <= MAX_PIXELS and height <= MAX_PIXELS and width*height <= MAX_PIXELS

## Three prop keys for a game: its own "retake_props" data, else the numbered table row.
static func _prop_keys(definition: Dictionary) -> Array:
	var own: Variant = definition.get("retake_props")
	if own is Array: return own
	var index := int(str(definition.get("id","")).trim_prefix("game-"))-1
	return PROPS[index] if index >= 0 and index < PROPS.size() else []

func _load_set() -> bool:
	if _definition.is_empty():
		_status.text = "資料對不起來。先關掉，再重新選一次。"
		return false
	var path: String = _lesson.steps[0].image
	if not path.begins_with(Lessons.SCREENSHOT_ROOT) or path.contains("..") or not path.ends_with(".png") or not ResourceLoader.exists(path):
		return _source_error()
	_source = ResourceLoader.load(path) as Texture2D
	if not _valid_texture(_source): return _source_error()
	var image := _source.get_image()
	if image == null or image.is_empty() or image.get_size() != Vector2i(_source.get_size()): return _source_error()
	var atlas := load("res://assets/minigames/props/tidal-props-v2.png") as Texture2D
	var regions: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/minigames/props/regions.json"))
	if atlas == null or not regions is Dictionary: return _source_error()
	# A delivered game without themed props fails closed instead of indexing past the table.
	var prop_keys := _prop_keys(_definition)
	if prop_keys.size() != 3: return _source_error()
	for key in prop_keys:
		var region: Variant = regions.get(key)
		if not region is Array or region.size() != 4: return _source_error()
		var rect := Rect2(float(region[0]),float(region[1]),float(region[2]),float(region[3]))
		if rect.size.x <= 0 or rect.size.y <= 0 or not Rect2(Vector2.ZERO,atlas.get_size()).encloses(rect): return _source_error()
		var prop := AtlasTexture.new()
		prop.atlas = atlas
		prop.region = rect
		prop.filter_clip = true
		_props.append(prop)
	var renderer := AvatarRenderer.new()
	_picture.hero = renderer.texture(Progress.appearance,Progress.equipped,"front",0,"photograph")
	if not _valid_texture(_picture.hero): return _source_error()
	_picture.backdrop = _source
	_picture.title = _definition.name
	_update_picture()
	return true

func _source_error() -> bool:
	_source = null
	_status.text = "布景沒有載好。關掉再試一次，沒有扣你東西。"
	return false

func _build_ui() -> void:
	_page = PrintPage.new()
	add_child(_page)
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation",8)
	_margin.add_child(_column)
	_title = Paper.label("免費補拍",24)
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_column.add_child(_title)
	_step = Paper.label("",20)
	_column.add_child(_step)
	_hint = Paper.label("",18)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(_hint)
	_viewport = SubViewport.new()
	_viewport.name = "RetakePhotoViewport"
	_viewport.size = PHOTO_SIZE
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	_picture = SetPicture.new()
	_picture.size = Vector2(PHOTO_SIZE)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_viewport.add_child(_picture)
	_preview = TextureRect.new()
	_preview.name = "PhotographPreview"
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The white edge and the tape of the print need air above and below it.
	_frame = MarginContainer.new()
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.add_theme_constant_override("margin_top",ceili(PrintPage.EDGE+PrintPage.TAB))
	_frame.add_theme_constant_override("margin_bottom",ceili(PrintPage.EDGE))
	_frame.add_child(_preview)
	_column.add_child(_frame)
	# Any of the three can move without the others changing size.
	for part: Control in [_column,_frame,_preview]: part.item_rect_changed.connect(_arrange_page)
	_scroll = CopyScroll.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_stretch_ratio = 0.45
	_column.add_child(_scroll)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(copy)
	_status = Paper.label("",18)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(_status)
	_choices = VBoxContainer.new()
	copy.add_child(_choices)
	for index in range(3):
		var button := Paper.button("",_cycle_choice.bind(index),_choices)
		button.name = ["FramingChoice","DecorationChoice","DistanceChoice"][index]
		button.focus_entered.connect(func(): _scroll.ensure_control_visible(button))
		_choice_buttons.append(button)
	var navigation := HBoxContainer.new()
	_column.add_child(navigation)
	_back = Paper.button("上一步",_previous_step,navigation)
	_back.name = "RetakeBack"
	_next = Paper.button("下一步",_next_step,navigation)
	_next.name = "RetakeNext"
	_shutter = Paper.button("拍攝",_request_capture,navigation)
	_shutter.name = "RetakeShutter"
	_close = Paper.button("關閉",_request_close,navigation)
	_close.name = "RetakeClose"
	for button in [_back,_next,_shutter,_close]: button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _layout() -> void:
	if _preview == null: return
	var factor := 1.0 if DisplayServer.get_name() == "headless" else Paper.physical_scale(self)
	# Room around the sheet, then the sheet's own margin; the menu's hint line
	# keeps the bottom of the screen.
	for edge in ["left","right"]: _margin.add_theme_constant_override("margin_"+edge,ceili(38.0/factor))
	_margin.add_theme_constant_override("margin_top",ceili(24.0/factor))
	_margin.add_theme_constant_override("margin_bottom",ceili((HintLine.reserve()+18.0)/factor))
	Paper.adapt_menu(_column,factor)
	_preview.custom_minimum_size.y = 100.0/factor
	_scroll.custom_minimum_size.y = 64.0/factor

## Fit the page and the white edge to the print the preview really shows.
func _arrange_page() -> void:
	if _page == null or _preview == null or _preview.texture == null or not is_inside_tree(): return
	var factor := 1.0 if DisplayServer.get_name() == "headless" else Paper.physical_scale(self)
	var picture := _preview.texture.get_size()
	var fit := minf(_preview.size.x/picture.x,_preview.size.y/picture.y)
	# Global positions still hold the old place while the containers are sorting.
	var at := _margin.position+_column.position+_frame.position+_preview.position
	var area := Rect2(at+(_preview.size-picture*fit)*0.5,picture*fit)
	var inset := 12.0/factor
	_page.arrange(Rect2(inset,inset,size.x-inset*2.0,size.y-inset*2.0-HintLine.reserve()/factor),area)

func _refresh() -> void:
	_title.text = "免費補拍｜%s · %s卡" % [_definition.get("name","未命名"),"小惡魔" if _devil else "普通"]
	_step.text = ["1／3 先看示範","2／3 調整布景","3／3 拍攝布景"][current_step]
	var lines := ["這張是示範。下一步換你自己擺，不會計時。", "這是補拍，不算過關。按 Tab 換選項、Enter 換下一個，隨時都可以返回。", "預覽是什麼樣子，拍出來就是什麼樣子。補拍只會拿到你選的這張卡，不算完成挑戰。"]
	Prompts.tell(_hint, lines[current_step], "這是補拍，不算過關。往左右選要換的東西，按 A 換下一個，隨時都可以返回。" if current_step == 1 else "")
	_choices.visible = current_step == 1 and _valid
	_preview.texture = _source if current_step == 0 else _viewport.get_texture()
	_arrange_page()
	if _valid:
		if current_step == 0: _status.text = "看這裡："+str(_lesson.steps[0].goal)
		_choice_buttons[0].text = "取景："+["左側","置中","右側"][_framing]
		_choice_buttons[1].text = "道具："+str(PROP_LABELS.get(_prop_keys(_definition)[_decoration],"道具"))
		_choice_buttons[2].text = "景別："+["近景","標準","廣角"][_distance]
	var locked := _capturing or _awaiting_result or _saved or _closed
	_back.disabled = not _valid or current_step == 0 or locked
	_next.disabled = not _valid or current_step == 2 or locked
	_shutter.disabled = not _valid or current_step != 2 or locked
	for button in _choice_buttons: button.disabled = locked

func _cycle_choice(index: int) -> void:
	if not _valid or current_step != 1 or _capturing or _awaiting_result or _saved or _closed: return
	match index:
		0: _framing = (_framing+1)%3
		1: _decoration = (_decoration+1)%3
		2: _distance = (_distance+1)%3
	_update_picture()
	_refresh()

func _update_picture() -> void:
	_picture.framing = _framing
	_picture.distance = _distance
	_picture.prop = _props[_decoration]
	_picture.queue_redraw()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _next_step() -> void:
	if _next.disabled: return
	current_step += 1
	_status.text = ""
	_refresh()
	(_shutter if current_step == 2 else _choice_buttons[0]).grab_focus()

func _previous_step() -> void:
	if _back.disabled: return
	current_step -= 1
	_status.text = ""
	_refresh()
	_next.grab_focus()

func _request_capture() -> void:
	if _shutter.disabled: return
	if DisplayServer.get_name() == "headless":
		_status.text = "相機沒有畫面。先回到遊戲視窗，再試一次。"
		return
	_capturing = true
	_capture_generation += 1
	var generation := _capture_generation
	_status.text = "正在拍攝…"
	_refresh()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or _closed or generation != _capture_generation: return
	var image := _viewport.get_texture().get_image()
	_capturing = false
	if image == null or image.is_empty() or image.get_size() != PHOTO_SIZE:
		_status.text = "剛剛沒有拍到，再按一次。"
		_refresh()
		return
	_awaiting_result = true
	_status.text = "正在保存…"
	_refresh()
	capture_requested.emit(image)

func set_capture_result(saved: bool, message: String) -> void:
	if not _awaiting_result or _closed: return
	_awaiting_result = false
	_saved = saved
	_status.text = message if not message.is_empty() else ("收進拍貼本了。" if saved else "剛剛沒有存到，再試一次。")
	_refresh()
	(_close if saved else _shutter).grab_focus()

func _request_close() -> void:
	if _closed: return
	_closed = true
	_capture_generation += 1
	_refresh()
	close_requested.emit()

func _exit_tree() -> void:
	_closed = true
	_capture_generation += 1
	if _previous_focus != null:
		var focus = _previous_focus.get_ref()
		if is_instance_valid(focus) and focus.is_inside_tree() and focus.is_visible_in_tree(): focus.grab_focus()

func _input(event: InputEvent) -> void:
	if not visible or _closed or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_ESCAPE:
		_request_close()
		get_viewport().set_input_as_handled()
