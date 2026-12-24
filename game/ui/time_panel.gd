extends RefCounted
## Phase picker and optional, location-gated time-postcard collection panel.

const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const TimeOfDay = preload("res://game/core/time_of_day.gd")
const TAPE_ROOM := 14.0

var host: Node
var body: VBoxContainer
var current_phase := TimeOfDay.DEFAULT_PHASE
var collected: Array[String] = []
var frame_paths: Dictionary = {}
var can_collect_here := false
var collecting := false
var on_select_phase: Callable
var on_collect_postcard: Callable
var phase_summary: Label
var collection_summary: Label
var status: Label
var postcard_scroll: ScrollContainer
var postcard_content: VBoxContainer
var postcard_grid: GridContainer
var phase_buttons: Dictionary = {}
var collect_button: Button


func open(
	main: Node,
	modal_body: VBoxContainer,
	phase_id: Variant,
	postcards: Dictionary,
	allow_collection: bool,
	select_callback: Callable,
	collect_callback: Callable
) -> void:
	host = main
	body = modal_body
	current_phase = TimeOfDay.normalize(phase_id)
	collected.clear()
	frame_paths.clear()
	collecting = false
	for phase: Dictionary in TimeOfDay.PHASES:
		var phase_key := str(phase.id)
		var card_id := TimeOfDay.postcard_id(phase_key)
		if not postcards.has(card_id):
			continue
		var record: Variant = postcards.get(card_id, {})
		if typeof(record) != TYPE_DICTIONARY:
			continue
		collected.append(card_id)
		var frames: Variant = record.get("frames", [])
		if frames is Array and not frames.is_empty() and typeof(frames[0]) == TYPE_STRING:
			frame_paths[phase_key] = str(frames[0])
	can_collect_here = allow_collection
	on_select_phase = select_callback
	on_collect_postcard = collect_callback
	_build()
	_refresh()


func _build() -> void:
	# One fixed, non-scrolling page: the taped photo of the chosen phase on the
	# left, the four phases as a list on the right.
	phase_summary = Paper.label("", 25)
	phase_summary.tooltip_text = "只會換光線，不影響進度。"
	# The lit line in the list says the same; a very low window needs the room.
	phase_summary.visible = body.get_viewport_rect().size.y * Paper.physical_scale(body) >= 520.0
	body.add_child(phase_summary)
	var spread := HBoxContainer.new()
	spread.name = "TimeSpread"
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 26)
	body.add_child(spread)
	var choices := VBoxContainer.new()
	choices.name = "TimePhaseList"
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	choices.add_theme_constant_override("separation", 6)
	phase_buttons.clear()
	for phase: Dictionary in TimeOfDay.PHASES:
		var phase_id := str(phase.id)
		var button := Paper.button("%s  ·  %s" % [str(phase.label), str(phase.clock)], func(): _choose_phase(phase_id), choices)
		button.name = "TimePhase_%s" % phase_id
		button.toggle_mode = true
		button.custom_minimum_size.y = 52
		phase_buttons[phase_id] = button
	postcard_scroll = ScrollContainer.new()
	postcard_scroll.name = "TimePostcardScroll"
	postcard_scroll.custom_minimum_size = Vector2.ZERO
	postcard_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	postcard_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	postcard_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	postcard_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	postcard_scroll.size_flags_stretch_ratio = 1.25
	spread.add_child(postcard_scroll)
	spread.add_child(choices)
	postcard_content = VBoxContainer.new()
	postcard_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	postcard_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	postcard_content.add_theme_constant_override("separation", 6)
	postcard_scroll.add_child(postcard_content)
	collection_summary = Paper.label("", 18, Paper.TEAL)
	collection_summary.tooltip_text = "去廣場的導覽亭，拍這個時段的明信片。"
	postcard_content.add_child(collection_summary)
	postcard_grid = GridContainer.new()
	postcard_grid.name = "SelectedTimePostcard"
	postcard_grid.columns = 1
	postcard_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	postcard_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	postcard_grid.add_theme_constant_override("h_separation", 8)
	postcard_grid.add_theme_constant_override("v_separation", 8)
	postcard_content.add_child(postcard_grid)
	_refresh_postcard_cards()
	if can_collect_here:
		collect_button = Paper.button("", _collect_current, body)
		collect_button.name = "CollectTimePostcard"
	else:
		collect_button = null
	status = Paper.label("", 16, Paper.TEAL)
	status.name = "TimePanelStatus"
	status.visible = false
	postcard_content.add_child(status)

func _refresh_postcard_cards() -> void:
	for child in postcard_grid.get_children():
		postcard_grid.remove_child(child)
		child.queue_free()
	var phase: Dictionary = TimeOfDay.phase_for_id(current_phase)
	var earned := collected.has(TimeOfDay.postcard_id(current_phase))
	var card := PanelContainer.new()
	card.name = "TimePostcardDetail"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The tape sticks out above the print, so the print starts a little lower.
	var room := StyleBoxEmpty.new()
	room.content_margin_left = 14
	room.content_margin_right = 14
	room.content_margin_top = TAPE_ROOM + 14
	room.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", room)
	card.draw.connect(_draw_print.bind(card, earned))
	var card_body := VBoxContainer.new()
	card_body.add_theme_constant_override("separation", 6)
	card.add_child(card_body)
	var image := _load_frame(str(frame_paths.get(current_phase, "")))
	if image != null:
		var thumbnail := TextureRect.new()
		thumbnail.texture = image
		thumbnail.custom_minimum_size = Vector2(0, 40)
		thumbnail.size_flags_vertical = Control.SIZE_EXPAND_FILL
		thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_body.add_child(thumbnail)
	else:
		var mark := Paper.icon("album" if earned else "ticket", 40, Paper.TEAL if earned else Paper.WOOD)
		mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mark.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
		card_body.add_child(mark)
	var copy := HBoxContainer.new()
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 14)
	card_body.add_child(copy)
	for line: Label in [Paper.label("%s · %s" % [str(phase.label), str(phase.clock)], 20, Paper.INK), Paper.label("拍到了" if earned else "還沒拍", 16, Paper.TEAL if earned else Paper.DEAD_INK)]:
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		copy.add_child(line)
	postcard_grid.add_child(card)

## A white print held by one strip of tape, or the pencilled place it will go.
func _draw_print(card: Control, earned: bool) -> void:
	var sheet := Rect2(6, TAPE_ROOM, card.size.x - 12, card.size.y - TAPE_ROOM - 6)
	if not earned:
		Collage.dashes(card, sheet, Paper.WOOD)
		return
	Paper.Board.lift(card.get_canvas_item(), sheet, 6.0)
	card.draw_rect(sheet, Paper.TICKET)
	Collage.tape(card, Vector2(sheet.get_center().x, sheet.position.y), 110.0, 0.03, Paper.TAPES[0])


func _choose_phase(phase_id: String) -> void:
	if phase_id == current_phase:
		return
	if not on_select_phase.is_valid() or on_select_phase.call(phase_id) != true:
		_set_status("剛剛沒有換成功，再試一次。")
		return
	current_phase = phase_id
	_set_status("已經換成%s了。" % TimeOfDay.phase_for_id(current_phase).label)
	_refresh()


func _collect_current() -> void:
	var phase_id := current_phase
	var card_id := TimeOfDay.postcard_id(phase_id)
	if collecting or not can_collect_here or collected.has(card_id):
		return
	if not on_collect_postcard.is_valid():
		_set_status("剛剛沒有拍到。你要站到導覽亭再拍。")
		return
	collecting = true
	_refresh()
	var frame_path: Variant = await on_collect_postcard.call(phase_id)
	if not is_instance_valid(status):
		return
	collecting = false
	if typeof(frame_path) != TYPE_STRING or str(frame_path).is_empty():
		_set_status("剛剛沒有存到，再試一次。沒有扣你錢。")
		_refresh()
		return
	collected.append(card_id)
	frame_paths[phase_id] = str(frame_path)
	_set_status("%s的那張收進拍貼本了，代幣 +20。" % TimeOfDay.phase_for_id(phase_id).label)
	_refresh()


func _refresh() -> void:
	var phase: Dictionary = TimeOfDay.phase_for_id(current_phase)
	phase_summary.text = "目前時段：%s　%s" % [str(phase.label), str(phase.clock)]
	var current_collected := collected.has(TimeOfDay.postcard_id(current_phase))
	collection_summary.text = "四時拍貼：%d / %d　·　%s：%s" % [collected.size(), TimeOfDay.PHASES.size(), str(phase.label), "拍到了" if current_collected else "還沒拍"]
	for phase_id in phase_buttons:
		var button: Button = phase_buttons[phase_id]
		button.button_pressed = phase_id == current_phase
		button.disabled = phase_id == current_phase
		Paper.set_button_role(button, "tab_selected" if phase_id == current_phase else "tab_idle")
	_refresh_postcard_cards()
	if collect_button == null:
		return
	var card_id := TimeOfDay.postcard_id(current_phase)
	var already_collected := collected.has(card_id)
	collect_button.text = "這個時段拍過了" if already_collected else "拍這個時段　+20 幣"
	collect_button.disabled = already_collected or collecting

func _set_status(message: String) -> void:
	status.text = message
	status.visible = not message.is_empty()

func _load_frame(path: String) -> Texture2D:
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	if image == null or image.get_width() != 320 or image.get_height() != 180:
		return null
	return ImageTexture.create_from_image(image)
