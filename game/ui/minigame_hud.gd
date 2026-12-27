extends Control
class_name MinigameHUD

signal pause_requested
signal resume_requested
signal help_requested
signal details_requested
signal practice_requested
signal retry_requested
signal leave_requested

const DESIGN_SIZE := Vector2(1280, 720)
const INK := Paper.PAPER
const PAPER := Paper.PAPER
const MINT := Paper.TEAL
const GOLD := Paper.GOLD
const TICKET_LABEL := Paper.TEAL
const TICKET_GAP := 22
const SCORE_GAP := 6
const PLATE_PADDING := 8.0
## Text is enlarged by text scale / display scale; past these factors the title
## plate gives up its edge, then the digits their small captions.
const GLYPH_MAGNIFICATION := 1.3
const CAPTION_MAGNIFICATION := 2.2
const FontProfiles = preload("res://game/ui/font_profiles.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const PaperMotion := preload("res://game/ui/paper_motion.gd")
const Collage := preload("res://game/ui/collage_kit.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const PhotoSheet := preload("res://game/ui/photo_sheet.gd")
const HudArt := preload("res://game/ui/hud_collage.gd")
## Icon column of the pause key.
const STUB_BAND := 34.0
const TAG_BAND_COMPACT := 4.0

## The strip of four pictures between the title and the ticket; the session feeds it.
var strip: Control
var _details: Dictionary = {}
var _header: PanelContainer
var _status_rail: HBoxContainer
var _title: Label
var _objective: Label
var _progress: Label
var _score_label: Label
var _score: Label
var _time_label: Label
var _time: Label
var _badge: Label
var _ticket: PanelContainer
var _header_face: StyleBoxEmpty
var _title_art: Control
var _ticket_art: Control
var _shown_score := 0
## The score the ticket is counting toward; -1 until the first state arrives.
var _target_score := -1
var _shown_second := -1
var _time_readout: HBoxContainer
var _feedback: PanelContainer
var _feedback_label: Label
var _feedback_anchor_override: Variant = null
## Exact place of a banner that must stand clear of the game: its middle and top edge.
var _feedback_top: Variant = null
## Where the game last placed the feedback banner; layout keeps it there
## instead of snapping it back under the header.
var _feedback_anchor: Variant = null
var _feedback_on_state_anchor := false
var _pause_layer: ColorRect
var _pause_panel: PanelContainer
var _pause_title: Label
var _pause_status: Label
var _paused := false
## The line of the pause menu the player comes back to from a page behind it.
var _pause_line := "ResumeButton"
var _score_layer: ColorRect
var _score_panel: PanelContainer
var _score_scroll: ScrollContainer
var _score_rows: VBoxContainer
var _confirm_layer: ColorRect
var _confirm_panel: PanelContainer
var _confirm_label: Label
var _confirm_kind := ""
var _result_layer: ColorRect
var _result_panel: PanelContainer
var _result_title: Label
var _result_status: Label
var _layout_scale := 1.0
var _effective_scale := 1.0
var _layout_refresh_pending := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Photos of the round show none of this, except funny words on the slip.
	child_entered_tree.connect(func(part: Node) -> void: PhotoSheet.keep_out(part))
	_build_header()
	_build_feedback()
	_build_pause_layer()
	_build_score_layer()
	_build_confirm_layer()
	_build_result_layer()
	resized.connect(_queue_layout_refresh)
	get_viewport().size_changed.connect(_queue_layout_refresh)
	var window := get_window()
	if window != null and not window.size_changed.is_connected(_queue_layout_refresh):
		window.size_changed.connect(_queue_layout_refresh)
	var parent_control := get_parent_control()
	if parent_control != null:
		parent_control.resized.connect(_queue_layout_refresh)
	_layout()
	set_state({})

func set_state(state: Dictionary) -> void:
	_feedback_anchor_override = state.get("feedback_anchor") if state.get("feedback_anchor") is Vector2 else null
	_feedback_top = state.get("feedback_top")
	var roomy: Array = state.get("feedback_enlarged") if state.get("feedback_enlarged") is Array and words_enlarged() else []
	if not roomy.is_empty(): _feedback_top = roomy[0]
	if _title == null:
		return
	var title_before := _title.text + _progress.text
	var ticket_before := _score.text + _time.text + _badge.text
	_title.text = str(state.get("title", "小遊戲"))
	_objective.text = str(state.get("objective", "完成挑戰"))
	_objective.tooltip_text = _objective.text
	_title.tooltip_text = _objective.text
	_progress.text = str(state.get("progress_text", "準備中"))
	_progress.tooltip_text = _progress.text
	_show_score(int(state.get("score", 0)))
	_time.text = str(state.get("time_text", "01:00"))
	var badge_text := ""
	if bool(state.get("assisted", false)):
		badge_text = "輔助"
	if bool(state.get("practice", false)):
		badge_text += "　" if not badge_text.is_empty() else ""
		badge_text += "練習・不會記分"
	_badge.text = badge_text
	_badge.visible = not badge_text.is_empty()
	_sync_art(state, title_before, ticket_before)
	var message := str(state.get("feedback_text", ""))
	_feedback.visible = not message.is_empty()
	_feedback_label.text = message
	var feedback_width := clampf(float(state.get("feedback_width", 540.0)), 230.0, 540.0) if roomy.is_empty() else float(roomy[1])
	_feedback_label.custom_minimum_size.x = feedback_width - 30.0
	_feedback.size.x = feedback_width
	# One wide line must not keep the height of a longer note before it.
	if not roomy.is_empty(): _feedback.size.y = 0.0
	var feedback_color: Color = state.get("feedback_color", PAPER)
	var ink := ink_on_paper(feedback_color)
	if _feedback_label.get_theme_color("font_color") != ink:
		_feedback_label.add_theme_color_override("font_color", ink)
	_pause_status.text = "練習中" if bool(state.get("practice", false)) else "正式挑戰"
	# The game name is already visible in the corner header. Keeping this title
	# short prevents long localized names from forcing the centered dialog wider.
	_pause_title.text = "暫停"
	var ended := bool(state.get("ended", false))
	_result_layer.visible = ended
	if ended:
		var won := bool(state.get("won", false))
		var devil := bool(state.get("devil", false))
		_result_title.text = "過關了" if won else "沒過關"
		if bool(state.get("practice", false)):
			_result_status.text = "這次是練習，不會記分\n" + str(_details.get("label", "得分")) + "　" + str(state.get("score", 0))
		else:
			# An arcade round below bronze earns no sticker at all.
			var empty := bool(_details.get("arcade", false)) and int(_details.get("medal", 0)) < 1
			_result_status.text = ("普通和小惡魔都拿到了" if devil else ("還沒拿到拍貼" if empty else "普通拍貼拿到了")) + "\n" + str(_details.get("label", "得分")) + "　" + str(state.get("score", 0))
		_result_status.add_theme_color_override("font_color", MINT if won else PAPER)
	if bool(state.get("reduced_motion", false)):
		_feedback.modulate.a = 1.0
	else:
		_feedback.modulate.a = 1.0
	_layout()

## A new score rolls up digit by digit on the ticket (PaperMotion.count_up);
## without motion, a drop, or the first state, it is shown at once.
func _show_score(score: int) -> void:
	if score == _target_score:
		return
	var from := _target_score
	_target_score = score
	if from >= 0 and score > from and is_instance_valid(_ticket_art):
		PaperMotion.count_up(_score, score, "%04d", 0.36, from, _ticket_art.queue_redraw)
	else:
		_score.text = "%04d" % score

## Redraw the collage only when its print changed, and play the short beats:
## score bump, red clock in the last five seconds, medal stamp.
func _sync_art(state: Dictionary, title_before: String, ticket_before: String) -> void:
	var medal := int(state.get("medal", -1))
	if (medal >= 0) != (_title_art.medal >= 0):
		_header_face.content_margin_right = 16.0 + (HudArt.MEDAL_ROOM if medal >= 0 else 0.0)
	_title_art.set_medal(medal)
	if title_before != _title.text + _progress.text:
		_title_art.queue_redraw()
	if ticket_before != _score.text + _time.text + _badge.text:
		_ticket_art.queue_redraw()
	var score := int(state.get("score", 0))
	if score > _shown_score:
		_ticket_art.bump_score()
	_shown_score = score
	var left := float(state.get("time_left", -1.0))
	var second := ceili(left) if left > 0.0 else -1
	_ticket_art.set_alarm(left > 0.0 and left <= 5.0, second != _shown_second)
	_shown_second = second

func set_score_details(details: Dictionary) -> void:
	_details = details.duplicate(true)
	if _score_layer != null and _score_layer.visible:
		_render_score_rows()

func set_paused(value: bool) -> void:
	_paused = value
	if not value:
		_pause_line = "ResumeButton"
		for layer: Control in [_pause_layer, _score_layer, _confirm_layer]: layer.hide()
	elif not (_score_layer.visible or _confirm_layer.visible):
		var entering := not _pause_layer.visible
		_pause_layer.show()
		_pause_layer.move_to_front()
		_focus_pause_menu.call_deferred(entering)

## Leave the page opened from the pause menu. True when there was one: the round
## stays paused and only 繼續遊玩 goes on.
func close_page() -> bool:
	if not _paused: return false
	if _score_layer.visible: close_score_details()
	elif _confirm_layer.visible: _close_confirm()
	else: return false
	return true

## Up and down walk the buttons of this menu and nothing else; the round behind it
## is one large control the focus would otherwise land on.
func _keep_focus_in(layer: Control) -> void:
	var buttons := layer.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.visible)
	for index in buttons.size():
		var button: Button = buttons[index]
		button.focus_neighbor_top = button.get_path_to(buttons[index - 1])
		button.focus_neighbor_bottom = button.get_path_to(buttons[(index + 1) % buttons.size()])
		button.focus_previous = button.focus_neighbor_top
		button.focus_next = button.focus_neighbor_bottom
		button.focus_neighbor_left = NodePath(".")
		button.focus_neighbor_right = NodePath(".")

## A lesson lying over a menu that was already open keeps its own focus.
func _focus_pause_menu(take := true) -> void:
	if not is_inside_tree() or not _pause_layer.visible: return
	if not take and get_viewport().gui_get_focus_owner() != null: return
	_keep_focus_in(_pause_layer)
	(find_child(_pause_line, true, false) as Button).grab_focus()

func _back_to_pause_menu() -> void:
	_pause_layer.show()
	_focus_pause_menu()

func open_score_details() -> void:
	_pause_layer.hide()
	_score_layer.show()
	_render_score_rows()
	_score_scroll.scroll_vertical = 0
	_score_layer.move_to_front()
	_layout()
	_keep_focus_in(_score_layer)
	(_score_layer.find_child("ScoreDetailsBackButton", true, false) as Button).grab_focus()

func close_score_details() -> void:
	_score_layer.hide()
	if _paused: _back_to_pause_menu()

func _build_header() -> void:
	_header = PanelContainer.new()
	_header.name = "MinigameHeader"
	_header.position = Vector2(24, 18)
	_header.size = Vector2(392, 84)
	_header.mouse_filter = Control.MOUSE_FILTER_STOP
	# The art draws the plate; the face only keeps the text clear of its lit
	# edge and the medal.
	_header_face = _face(HudArt.TAG_BAND + 10.0, 16.0, 10.0, 13.0)
	_header.add_theme_stylebox_override("panel", _header_face)
	add_child(_header)
	var title_col := VBoxContainer.new()
	title_col.name = "TitleAndProgress"
	title_col.add_theme_constant_override("separation", 2)
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_header.add_child(title_col)
	_title = _label("小遊戲", 24, INK)
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_child(_title)
	# Preserve the full goal for assistive discovery without keeping its full
	# sentence over the active play space.
	_objective = _label("完成挑戰", 18, MINT)
	_objective.visible = false
	_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_col.add_child(_objective)
	var status_row := HBoxContainer.new()
	status_row.name = "ProgressAndBadges"
	status_row.add_theme_constant_override("separation", 7)
	title_col.add_child(status_row)
	_progress = _label("準備中", 16, GOLD)
	_progress.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_row.add_child(_progress)
	_title_art = HudArt.attach(_header, "title", -3.0, {"title": _title, "progress": _progress})

	# The rail itself is invisible: score, time and one small pause key sit side by
	# side, so the play area keeps as much sky as possible.
	_status_rail = HBoxContainer.new()
	_status_rail.name = "MinigameStatusRail"
	_status_rail.position = Vector2(640, 18)
	_status_rail.size = Vector2(616, 84)
	_status_rail.mouse_filter = Control.MOUSE_FILTER_STOP
	_status_rail.add_theme_constant_override("separation", 8)
	_status_rail.alignment = BoxContainer.ALIGNMENT_END
	add_child(_status_rail)
	_ticket = PanelContainer.new()
	_ticket.name = "ScoreAndTime"
	_ticket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ticket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticket.add_theme_stylebox_override("panel", _face(12.0, 12.0, 8.0, 11.0))
	_status_rail.add_child(_ticket)
	var ticket_lines := VBoxContainer.new()
	ticket_lines.add_theme_constant_override("separation", 0)
	_ticket.add_child(ticket_lines)
	var status_line := HBoxContainer.new()
	status_line.add_theme_constant_override("separation", TICKET_GAP)
	ticket_lines.add_child(status_line)
	var score_col := HBoxContainer.new()
	score_col.name = "ScoreReadout"
	score_col.add_theme_constant_override("separation", SCORE_GAP)
	status_line.add_child(score_col)
	_score_label = _label("得分", 14, TICKET_LABEL)
	_score_label.name = "ScoreLabel"
	score_col.add_child(_score_label)
	_score = _label("0000", 19, Paper.PAPER)
	# Score and clock print in the chunky numeral role (font_profiles.gd).
	_score.add_theme_font_override("font", FontProfiles.role_font("numeral"))
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_col.add_child(_score)
	_time_readout = HBoxContainer.new()
	_time_readout.name = "TimeReadout"
	_time_readout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_readout.alignment = BoxContainer.ALIGNMENT_END
	_time_readout.add_theme_constant_override("separation", 10)
	status_line.add_child(_time_readout)
	_time_label = _label("時間", 14, TICKET_LABEL)
	_time_readout.add_child(_time_label)
	_time = _label("01:00", 19, Paper.TICKET_INK)
	_time.add_theme_font_override("font", FontProfiles.role_font("numeral"))
	_time_readout.add_child(_time)
	# The practice/assist record is stamped on the ticket instead of competing
	# with progress for left-header width.
	_badge = _label("", 14, Paper.PRICE_INK)
	_badge.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ticket_lines.add_child(_badge)
	_ticket_art = HudArt.attach(_ticket, "ticket", -4.0, {"score_caption": _score_label, "score": _score, "time_caption": _time_label, "time": _time, "badge": _badge}, 0.05)
	var pause_button := _button("", 15)
	pause_button.name = "PauseButton"
	pause_button.custom_minimum_size = Vector2(44, 44)
	pause_button.tooltip_text = "暫停這一局"
	pause_button.pressed.connect(func(): pause_requested.emit())
	_status_rail.add_child(pause_button)
	var art := Collage.dress(pause_button, "stub", 4, "pause")
	art.key_cap = true
	art.set_band(STUB_BAND)
	# The key to press, for whichever device is in the player's hands.
	Prompts.follow(pause_button, func() -> void:
		pause_button.text = Prompts.cap("menu")
		if _result_layer != null: _layout())

func _build_feedback() -> void:
	_feedback = PanelContainer.new()
	_feedback.name = "ContextFeedback"
	_feedback.size = Vector2(540, 48)
	_feedback.position = Vector2(34, 130)
	_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# One line of 18 px text on the note keeps the banner 48 px tall.
	_feedback.add_theme_stylebox_override("panel", _face(14.0, 14.0, 9.0, 13.0))
	_feedback_label = _label("", 18, PAPER)
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.custom_minimum_size.x = 510
	_feedback.add_child(_feedback_label)
	_feedback.hide()
	add_child(_feedback)
	HudArt.attach(_feedback, "note", -1.2)

## Games name their feedback colours for dark scenes; on the cream slip the same
## hue is printed as ink, dark enough to read.
static func ink_on_paper(color: Color) -> Color:
	if color.s < 0.12: return PAPER
	return Color.from_hsv(color.h, maxf(color.s, 0.72), minf(color.v, 0.46))


func set_feedback_at(message: String, anchor: Vector2) -> void:
	_feedback_anchor = anchor
	_feedback_on_state_anchor = false
	_feedback_label.text = message
	_feedback.visible = not message.is_empty()
	_place_feedback(anchor)

func _place_feedback(anchor: Vector2) -> void:
	_feedback.position = Vector2(clampf(anchor.x - _feedback.size.x * 0.5, 30, DESIGN_SIZE.x - _feedback.size.x - 30), clampf(anchor.y - 78, gameplay_top(), DESIGN_SIZE.y - _feedback.size.y - 82))

func _build_pause_layer() -> void:
	_pause_layer = _overlay("PauseOverlay")
	_pause_panel = _dialog_panel(_pause_layer, Vector2(420, 165), Vector2(440, 390))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	_pause_panel.add_child(body)
	_pause_title = _label("暫停", 27, PAPER)
	body.add_child(_pause_title)
	_pause_status = _label("正式挑戰", 14, MINT)
	body.add_child(_pause_status)
	_add_action_button(body, "繼續遊玩", func(): resume_requested.emit(), "primary").name = "ResumeButton"
	_add_action_button(body, "分數明細", _open_from_pause.bind("DetailsFromPauseButton", func(): details_requested.emit(); open_score_details())).name = "DetailsFromPauseButton"
	_add_action_button(body, "查看教學", _open_from_pause.bind("HelpFromPauseButton", func(): help_requested.emit())).name = "HelpFromPauseButton"
	_add_action_button(body, "改成練習（不會記分）", func(): practice_requested.emit()).name = "PracticeButton"
	_add_action_button(body, "重新開始本局", _ask_retry).name = "RetryButton"
	_add_action_button(body, "離開小遊戲", _ask_leave).name = "LeaveButton"
	_pause_layer.hide()
	add_child(_pause_layer)

func _open_from_pause(line: String, open: Callable) -> void:
	_pause_line = line
	open.call()

## Rounds outside the catalogue have no written lesson, so no button for one.
func hide_help() -> void:
	(find_child("HelpFromPauseButton", true, false) as Button).hide()

func _build_score_layer() -> void:
	_score_layer = _overlay("ScoreDetailsOverlay")
	_score_panel = _dialog_panel(_score_layer, Vector2(320, 230), Vector2(640, 260))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	_score_panel.add_child(body)
	body.add_child(_label("分數怎麼來的", 24, PAPER))
	_score_scroll = ScrollContainer.new()
	_score_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_score_scroll)
	_score_rows = VBoxContainer.new()
	_score_rows.add_theme_constant_override("separation", 7)
	_score_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_score_rows.minimum_size_changed.connect(_fit_score_page, CONNECT_DEFERRED)
	_score_scroll.add_child(_score_rows)
	var back := _add_action_button(body, "返回暫停選單", close_score_details)
	back.name = "ScoreDetailsBackButton"
	back.gui_input.connect(_scroll_score_page.bind(back))
	_score_layer.hide()
	add_child(_score_layer)

## As tall as its lines, until the screen ends; the rest scrolls.
func _fit_score_page() -> void:
	var around := _score_panel.get_combined_minimum_size().y - _score_scroll.get_combined_minimum_size().y
	_score_scroll.custom_minimum_size.y = minf(_score_rows.get_combined_minimum_size().y, DESIGN_SIZE.y - 40.0 - around)

## The page has one button, so up and down are free to move its lines.
func _scroll_score_page(event: InputEvent, back: Button) -> void:
	var way := int(event.is_action_pressed("ui_down", true)) - int(event.is_action_pressed("ui_up", true))
	if way == 0: return
	_score_scroll.scroll_vertical += way * 90
	back.accept_event()

func _build_confirm_layer() -> void:
	_confirm_layer = _overlay("ConfirmOverlay")
	_confirm_panel = _dialog_panel(_confirm_layer, Vector2(430, 250), Vector2(420, 210))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	_confirm_panel.add_child(body)
	_confirm_label = _label("", 19, PAPER)
	_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_confirm_label)
	var confirm_button := _add_action_button(body, "確定", _confirm_action, "primary")
	confirm_button.name = "ConfirmAction"
	_add_action_button(body, "返回暫停選單", _close_confirm)
	_confirm_layer.hide()
	add_child(_confirm_layer)

func _build_result_layer() -> void:
	_result_layer = _overlay("MinigameResultOverlay")
	_result_panel = _dialog_panel(_result_layer, Vector2(390, 235), Vector2(500, 250))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	_result_panel.add_child(body)
	_result_title = _label("過關了", 29, Paper.GOLD)
	body.add_child(_result_title)
	_result_status = _label("", 17, PAPER)
	body.add_child(_result_status)
	_add_action_button(body, "重新開始", _ask_retry)
	_add_action_button(body, "離開小遊戲", _ask_leave)
	_result_layer.hide()
	add_child(_result_layer)

func _render_score_rows() -> void:
	if _score_rows == null:
		return
	for child in _score_rows.get_children():
		_score_rows.remove_child(child)
		child.queue_free()
	var rule_label := _label("計分：" + str(_details.get("rule", "有做到就會給分")), 15, MINT)
	rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_score_rows.add_child(rule_label)
	var rows: Array = _details.get("rows", [])
	for entry in rows:
		if not entry is Dictionary:
			continue
		var amount := int(entry.get("amount", 0))
		var count := int(entry.get("count", 0))
		var count_text := "　×%d" % count if count > 0 else ""
		var value := "　" + (("%+d" % amount) if amount < 0 else str(amount)) if not bool(entry.get("progress_only", false)) else "　不會算分"
		_score_rows.add_child(_label(str(entry.get("label", "分數")) + count_text + value, 16, PAPER))
	if rows.is_empty():
		_score_rows.add_child(_label("還沒得分", 16, PAPER))
	_score_rows.add_child(_label("目前總分　%d" % int(_details.get("total", 0)), 20, GOLD))

func _overlay(node_name: String) -> ColorRect:
	var layer := ColorRect.new()
	layer.name = node_name
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.color = Color(Paper.SHADE, 0.72)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	return layer

func _dialog_panel(parent: Control, at: Vector2, dimensions: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.size = dimensions
	panel.set_meta("hud_design_size", dimensions)
	# Enlarged words make a panel taller; it grows from its middle.
	panel.resized.connect(func() -> void: panel.position = ((DESIGN_SIZE - panel.size) * 0.5).round())
	# A wrapping line measures itself one word wide before it is laid out, which
	# would leave the panel taller than the screen: take that height back.
	panel.minimum_size_changed.connect(func() -> void: panel.set_deferred("size", dimensions))
	panel.add_theme_stylebox_override("panel", Paper.signboard())
	parent.add_child(panel)
	return panel

func _add_action_button(parent: Control, text: String, action: Callable, role := "secondary") -> Button:
	var button := _button(text, 18, role)
	button.custom_minimum_size.y = 44
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _button(text: String, font_size: int, role := "secondary") -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size.y = 44
	button.add_theme_font_override("font", FontProfiles.current_font())
	button.add_theme_font_size_override("font_size", font_size)
	button.set_meta("hud_base_font_size", font_size)
	Paper.set_button_role(button, role)
	return button

## An invisible panel face that only keeps the content margins.
func _face(left: float, right: float, top: float, bottom: float) -> StyleBoxEmpty:
	var face := StyleBoxEmpty.new()
	face.content_margin_left = left
	face.content_margin_right = right
	face.content_margin_top = top
	face.content_margin_bottom = bottom
	return face

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FontProfiles.current_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.set_meta("hud_base_font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _ask_retry() -> void:
	_confirm_kind = "retry"
	_confirm_label.text = "這一局會不見，要重來嗎？"
	_open_confirm()

func _ask_leave() -> void:
	_confirm_kind = "leave"
	_confirm_label.text = "這一局不會算，要離開嗎？"
	_open_confirm()

## The question takes the focus, or a gamepad would still be walking the menu behind it.
func _open_confirm() -> void:
	_pause_line = "RetryButton" if _confirm_kind == "retry" else "LeaveButton"
	_confirm_layer.show()
	_confirm_layer.move_to_front()
	_keep_focus_in(_confirm_layer)
	(_confirm_layer.find_child("ConfirmAction", true, false) as Button).grab_focus()

func _close_confirm() -> void:
	_confirm_layer.hide()
	if _paused: _back_to_pause_menu()

func _confirm_action() -> void:
	_confirm_layer.hide()
	if _confirm_kind == "retry":
		retry_requested.emit()
	elif _confirm_kind == "leave":
		leave_requested.emit()
	_confirm_kind = ""

func _layout() -> void:
	# Session completion can detach this HUD before its final state update.
	# Keep the text/result state, but defer all viewport layout until mounted.
	if not is_inside_tree(): return
	var canvas_size := size
	var parent_control := get_parent_control()
	if parent_control != null:
		canvas_size = parent_control.size
	var fitted := minf(canvas_size.x / DESIGN_SIZE.x, canvas_size.y / DESIGN_SIZE.y)
	if fitted <= 0.0:
		return
	_layout_scale = fitted
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	scale = Vector2.ONE * fitted
	position = (canvas_size - DESIGN_SIZE * fitted) * 0.5
	size = DESIGN_SIZE
	_effective_scale = _effective_layout_scale(fitted)
	_fit_semantic_text_and_targets(_effective_scale)
	# In a very small window the enlarged digits need the ticket to themselves.
	var captions := Paper.text_scale() / _effective_scale <= CAPTION_MAGNIFICATION
	if _score_label.visible != captions:
		_score_label.visible = captions
		_time_label.visible = captions
	# Measure the font's actual shaped line after applying physical text scaling.
	# The compact two-line plates must remain shorter than a three-row catalogue.
	for label in [_title,_progress,_badge,_score_label,_score,_time_label,_time]:
		label.custom_minimum_size.y=ceilf(label.get_line_height(-1))
	for label in [_progress,_badge]:
		var font: Font = label.get_theme_font("font")
		label.custom_minimum_size.x=ceilf(font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x)
	# Fixed-width digits keep the ticket from twitching while the clock runs.
	for readout in [[_score,"0000",PLATE_PADDING*2.0],[_time,"00:00",0.0]]:
		var digits: Label = readout[0]
		digits.custom_minimum_size.x=ceilf(digits.get_theme_font("font").get_string_size(str(readout[1]),HORIZONTAL_ALIGNMENT_LEFT,-1,digits.get_theme_font_size("font_size")).x)+float(readout[2])
	var header_minimum := _header.get_combined_minimum_size()
	var rail_minimum := _status_rail.get_combined_minimum_size()
	var panel_height := maxf(84.0,ceilf(maxf(header_minimum.y,rail_minimum.y)))
	_header.size=Vector2(maxf(392.0,ceilf(header_minimum.x)),panel_height)
	_status_rail.size=Vector2(ceilf(rail_minimum.x),panel_height)
	_status_rail.position.x=DESIGN_SIZE.x-24.0-_status_rail.size.x
	if is_instance_valid(strip):
		# Enlarged text takes the room first; the strip gives way.
		var left := _header.position.x+_header.size.x+8.0
		var room := _status_rail.position.x+_status_rail.size.x-rail_minimum.x-8.0-left
		var fit := minf(1.0,room/strip.size.x)
		strip.scale=Vector2.ONE*maxf(fit,0.01)
		strip.modulate.a=1.0 if fit>=0.6 else 0.0
		var spare := maxf(0.0,room-strip.size.x*fit)
		strip.position=Vector2(left+clampf((DESIGN_SIZE.x-strip.size.x*fit)*0.5-left,0.0,spare),_header.position.y+(panel_height-strip.size.y*fit)*0.5)
	_fit_score_page()
	for panel: PanelContainer in [_pause_panel,_score_panel,_confirm_panel,_result_panel]:
		panel.size=panel.get_meta("hud_design_size")
	# A state anchor (launch notice, sign balance) wins while it lasts; a banner
	# the game placed stays put; only an unplaced banner sits under the header.
	if _feedback_top is Vector2:
		_feedback.position = _feedback_top - Vector2(_feedback.size.x * 0.5, 0.0)
		# Enlarged plates need that strip of the screen themselves.
		if words_enlarged():
			_feedback.position = Vector2(maxf(24.0, _feedback.position.x), maxf(gameplay_top(), _feedback.position.y))
		_feedback_on_state_anchor = true
	elif _feedback_anchor_override is Vector2:
		_place_feedback(_feedback_anchor_override)
		_feedback_on_state_anchor = true
	elif _feedback_anchor is Vector2:
		if _feedback_on_state_anchor:
			_place_feedback(_feedback_anchor)
			_feedback_on_state_anchor = false
	else:
		_feedback.position.y=gameplay_top()

## A small window or a large text setting makes the plates outgrow the drawn scene.
func words_enlarged() -> bool:
	return Paper.text_scale() / _effective_scale > 1.1

func gameplay_top() -> float:
	return maxf(130.0, _header.position.y + _header.size.y + 18.0)

func _queue_layout_refresh() -> void:
	if not is_inside_tree(): return
	if _layout_refresh_pending:
		return
	_layout_refresh_pending = true
	_refresh_layout_after_resize()

func _refresh_layout_after_resize() -> void:
	# A window resize signal can arrive before the viewport's final transform is
	# updated. Re-read it after two process-frame boundaries so a restored window
	# does not retain compact-scale text and plate heights.
	var tree := get_tree()
	if tree==null:
		_layout_refresh_pending=false
		return
	await tree.process_frame
	await tree.process_frame
	if is_inside_tree():
		_layout()
		# Cache the tree across awaits: detaching clears Node.get_tree().
		await tree.process_frame
		if is_inside_tree():
			_layout()
			await tree.process_frame
			if is_inside_tree():
				_layout()
	_layout_refresh_pending = false

func _effective_layout_scale(fitted: float) -> float:
	var layout_scale := maxf(fitted, 0.01)
	var parent_control := get_parent_control()
	if parent_control != null:
		var parent_scale := parent_control.get_global_transform().get_scale()
		layout_scale *= minf(absf(parent_scale.x), absf(parent_scale.y))
	var viewport := get_viewport()
	if viewport==null: return maxf(layout_scale,0.01)
	var viewport_scale := viewport.get_final_transform().get_scale()
	# Headless SceneTree tests may use Godot's 64×64 default root even when the
	# HUD's logical canvas is 1280×720. That tiny synthetic transform is not a
	# display scale; treating it as one makes every semantic font enormous.
	if minf(absf(viewport_scale.x), absf(viewport_scale.y)) < 0.1:
		viewport_scale = Vector2.ONE
	layout_scale *= minf(absf(viewport_scale.x), absf(viewport_scale.y))
	return maxf(layout_scale, 0.01)

func _fit_semantic_text_and_targets(fitted: float) -> void:
	var compact := Paper.text_scale() / fitted > GLYPH_MAGNIFICATION
	var band_room := (TAG_BAND_COMPACT if compact else HudArt.TAG_BAND) + 10.0
	if not is_equal_approx(_header_face.content_margin_left, band_room):
		_header_face.content_margin_left = band_room
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
			if child is Button:
				var button := child as Button
				if not button.has_meta("hud_design_minimum_size"):
					button.set_meta("hud_design_minimum_size", button.custom_minimum_size)
				var base_size: Vector2 = button.get_meta("hud_design_minimum_size")
				button.custom_minimum_size = Vector2(maxf(base_size.x, 44.0 / fitted), maxf(base_size.y, 44.0 / fitted))
				var desired_size := maxi(int(button.get_meta("hud_base_font_size", 18)), ceili(float(button.get_meta("hud_base_font_size", 18)) * Paper.text_scale() / fitted))
				if button.get_theme_font_size("font_size") != desired_size:
					button.add_theme_font_size_override("font_size", desired_size)
			elif child is Label and child.has_meta("hud_base_font_size"):
				var base_font_size := int(child.get_meta("hud_base_font_size"))
				var desired_size := maxi(base_font_size, ceili(float(base_font_size) * Paper.text_scale() / fitted))
				if (child as Label).get_theme_font_size("font_size") != desired_size:
					(child as Label).add_theme_font_size_override("font_size", desired_size)
