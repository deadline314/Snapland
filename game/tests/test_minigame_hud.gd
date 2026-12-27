extends SceneTree

const HudScene: PackedScene = preload("res://game/tests/test_minigame_hud.tscn")
const Prompts := preload("res://game/ui/input_prompts.gd")

var _checks := 0
var _failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var host := HudScene.instantiate() as Control
	host.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	host.size = Vector2(1280, 720)
	root.add_child(host)
	var hud: Control = host.get_node("MinigameHUD")
	await process_frame
	if not hud.has_method("set_state"):
		push_error("FAIL: focused HUD scene did not load MinigameHUD")
		quit(1)
		return
	_test_live_content(hud)
	await _test_live_updates_preserve_text_theme(hud)
	_test_responsive_targets(hud, Vector2(1280, 720), true)
	await _test_signals_and_overlays(hud)
	root.size = Vector2i(800, 600)
	host.size = Vector2(800, 600)
	host.scale = Vector2.ONE
	await process_frame
	await process_frame
	_test_live_content(hud)
	_test_responsive_targets(hud, Vector2(800, 600), false)
	root.size = Vector2i(1280, 720)
	host.size = Vector2(1280, 720)
	var restored_layout := false
	for _frame in 10:
		await process_frame
		if not bool(hud.get("_layout_refresh_pending")) and is_equal_approx(float(hud.get("_effective_scale")), 1.0) and is_equal_approx((hud.get("_header") as Control).size.y, 84.0) and is_equal_approx((hud.get("_status_rail") as Control).size.y, 84.0):
			restored_layout = true
			break
	_check(restored_layout, "compact-to-standard resize restores both plates to the 84px standard layout without a manual layout call")
	hud.set_paused(true)
	await process_frame
	_check(is_equal_approx((hud.get("_header") as Control).size.y, 84.0) and is_equal_approx((hud.get("_status_rail") as Control).size.y, 84.0), "opening Pause after a compact-to-standard resize does not retain compact plate heights")
	hud.set_paused(false)
	host.scale = Vector2(0.625, 0.625)
	hud.call("_layout")
	var stretched_layout := false
	for _frame in 10:
		await process_frame
		if not bool(hud.get("_layout_refresh_pending")) and is_equal_approx(float(hud.get("_effective_scale")), 0.625):
			stretched_layout = true
			break
	_check(stretched_layout, "parent stretch is incorporated after deferred resize layout completes")
	_check(is_equal_approx(float(hud.get("_effective_scale")), 0.625), "effective scale combines a 1280-logical canvas with 0.625 parent display stretch")
	_test_live_content(hud)
	hud.set_paused(true)
	await process_frame
	_test_responsive_targets(hud, Vector2(800, 450), true)
	hud.set_paused(false)
	await _test_first_line_leaves_the_conditions(hud)
	host.free()
	await process_frame
	if _failures.is_empty() and _checks > 0:
		print("PASS: minigame HUD hierarchy checks (%d checks)" % _checks)
		quit(0)
	else:
		for failure in _failures:
			push_error("FAIL: " + failure)
		quit(1)

## 喬座位: with the largest words in an 800 wide window the note stands under the board
## of conditions and above the guests, and in a normal window where it always stood.
func _test_first_line_leaves_the_conditions(hud: Control) -> void:
	var Paper := load("res://game/ui/paper_ui.gd")
	var Lines := load("res://game/minigames/first_lines.gd")
	var before: float = Paper.text_scale()
	Paper.set_text_scale(1.25)
	var board := Rect2(172, 174, 936, 68)
	for line: Array in Lines.LINES.bench_swap:
		# The session says it again every frame.
		for _again in 3:
			hud.set_state({"title": "喬座位", "feedback_text": str(line[0]) + (Lines.WAIT_NOTE if line == Lines.LINES.bench_swap[0] else ""), "feedback_top": Lines.TOP, "feedback_enlarged": Lines.ENLARGED.bench_swap})
			await process_frame
		var note := hud.get("_feedback") as Control
		var room := Rect2(note.position, note.size)
		_check(not room.intersects(board), "the first line leaves the conditions free: %s" % room)
		_check(room.end.y <= 330.0, "and the guests as well: %s" % room)
	Paper.set_text_scale(before)
	hud.call("_layout")

func _test_live_content(hud: Control) -> void:
	var full_goal := "依照風向和六頂帽子的落點移動，並在帽簷經過手線時接住；連續中心接取可獲得更高成果。"
	var long_title := "沿著海港木棧道追接被海風吹走的六頂旅人帽子"
	hud.set_state({
		"title": long_title,
		"objective": full_goal,
		"progress_text": "已接住 3/6　漏接 0",
		"score": 0,
		"time_text": "00:42",
		"assisted": true,
		"practice": true,
	})
	var title: Label = hud.get("_title")
	var objective: Label = hud.get("_objective")
	var progress: Label = hud.get("_progress")
	var badge: Label = hud.get("_badge")
	var score: Label = hud.get("_score")
	var time: Label = hud.get("_time")
	_check(not objective.visible and objective.text == full_goal, "full goal stays available as exact HUD state without occupying the play area")
	_check(title.tooltip_text == full_goal and title.text == long_title and title.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "title tooltip preserves the complete goal while long titles are safely trimmed")
	_check(progress.text == "已接住 3/6　漏接 0" and progress.tooltip_text == progress.text, "live round progress remains visible and complete on hover")
	_check(badge.visible and badge.text.contains("輔助") and badge.text.contains("練習"), "assist and no-collection practice remain visibly labeled")
	_check(score.text == "0000" and time.text == "00:42", "zero score and changing round time remain readable")
	_check(hud.find_child("ScoreLabel", true, false) != null, "score has an explicit semantic label")

func _test_signals_and_overlays(hud: Control) -> void:
	var events: Array[String] = []
	hud.pause_requested.connect(func(): events.append("pause"))
	hud.help_requested.connect(func(): events.append("help"))
	hud.details_requested.connect(func(): events.append("details"))
	var rail := hud.find_child("MinigameStatusRail", true, false) as Control
	var rail_buttons := rail.find_children("*", "Button", true, false)
	_check(rail_buttons.size() == 1 and rail_buttons[0].name == "PauseButton", "the pause key is the only button beside the score")
	var pause := rail_buttons[0] as Button
	Prompts.pad = false
	_check(pause.text == "Esc", "the pause key names its key on the keyboard (%s)" % pause.text)
	Prompts.pad = true
	_check(pause.text == "Menu", "and the pad's own button once a pad is used (%s)" % pause.text)
	Prompts.pad = false
	await _click_button(pause)
	hud.set_paused(true)
	await process_frame
	await _click_button(hud.find_child("HelpFromPauseButton", true, false) as Button)
	hud.set_score_details({"rule":"依實際接住帽子計分", "rows":[{"label":"中心接住", "amount":120, "count":3}], "total":360})
	await _click_button(hud.find_child("DetailsFromPauseButton", true, false) as Button)
	var details: Control = hud.get("_score_layer")
	var score_rows: VBoxContainer = hud.get("_score_rows")
	_check(events == ["pause", "help", "details"], "pause, tutorial, and details controls emit their existing public signals")
	_check(details.visible and score_rows.get_child_count() == 3, "details opens with the real rule, event row, and total")
	var many := range(30).map(func(index: int) -> Dictionary: return {"label":"第 %d 頂" % index, "amount":10, "count":1})
	hud.set_score_details({"rule":"依實際接住帽子計分", "rows":many, "total":300})
	for frame in 3: await process_frame
	var long_page: Control = hud.get("_score_panel")
	_check(long_page.position.y >= 0.0 and long_page.size.y <= 720.0, "a long score page still ends on the screen (%s %s)" % [long_page.position, long_page.size])
	var scroll: ScrollContainer = hud.get("_score_scroll")
	for down in [true, false]:
		var press := InputEventKey.new()
		press.keycode = KEY_DOWN
		press.pressed = down
		root.push_input(press)
	await process_frame
	_check(scroll.scroll_vertical > 0, "and down moves its lines")
	hud.set_score_details({"rule":"依實際接住帽子計分", "rows":[{"label":"中心接住", "amount":120, "count":3}], "total":360})
	var pause_layer: Control = hud.get("_pause_layer")
	var back := hud.find_child("ScoreDetailsBackButton", true, false) as Button
	await process_frame
	var page: Control = hud.get("_score_panel")
	_check(page.size.y <= 720.0 and page.position.y >= 0.0, "the whole score page is on the screen (%s %s)" % [page.position, page.size])
	_check(not pause_layer.visible and back.has_focus(), "the score page stands alone, with its way back in focus")
	hud.set_paused(true)
	await process_frame
	_check(details.visible and not pause_layer.visible, "pausing again (a lost window) keeps the page that is being read")
	await _click_button(back)
	_check(not details.visible and pause_layer.visible and (hud.find_child("DetailsFromPauseButton", true, false) as Button).has_focus(), "closing it goes back to the same line of the pause menu")
	_check(not hud.close_page(), "with no page open there is nothing to go back from")
	(hud.find_child("RetryButton", true, false) as Button).pressed.emit()
	_check(hud.close_page() and not (hud.get("_confirm_layer") as Control).visible and pause_layer.visible, "the back key leaves the question for the pause menu")
	await _walk_the_menu(hud)
	hud.open_score_details()
	hud.set_paused(false)
	_check(not details.visible and not pause_layer.visible, "going on with the round leaves no page behind")
	hud.set_paused(true)
	await process_frame
	var resume := hud.find_child("ResumeButton", true, false) as Button
	_check((hud.get("_pause_layer") as Control).visible and resume != null and resume.has_focus(), "pause overlay exposes a focused 44px resume action")
	if resume != null:
		# The focus ring is drawn over the resting face, so the resting face is what the ink sits on.
		for pair: Array in [["font_focus_color", "normal"], ["font_hover_color", "hover"]]:
			var face := resume.get_theme_stylebox(pair[1])
			_check(face != null and _contrast_ratio(resume.get_theme_color(pair[0]), Color(face.get("bg_color"))) >= 4.5, "the primary action's %s reads on its %s face" % pair)
	_check((hud.get("_pause_title") as Label).text == "暫停", "pause dialog does not duplicate a long game title into the overlay layout")
	hud.set_paused(false)
	hud.set_state({"title":"撿帽領賞", "objective":"完整目標文字", "progress_text":"6/6 接住", "score":816, "time_text":"00:00", "ended":true, "won":true, "devil":true})
	var result_layer: Control = hud.get("_result_layer")
	var result_status: Label = hud.get("_result_status")
	_check(result_layer.visible and result_status.text.contains("普通和小惡魔都拿到了") and result_status.text.ends_with("　816"), "formal result shows qualification before persistence and actual total")
	hud.set_state({"title":"練習", "objective":"完整目標文字", "progress_text":"6/6 接住", "score":816, "time_text":"00:00", "ended":true, "won":true, "devil":false, "practice":true})
	_check(result_status.text.contains("練習，不會記分") and result_status.text.ends_with("　816") and not result_status.text.contains("拍貼拿到了"), "practice result keeps its actual total without claiming collection qualification")

## Down on the keyboard or the cross of a pad reaches every line, and comes round again.
func _walk_the_menu(hud: Control) -> void:
	(hud.find_child("ResumeButton", true, false) as Button).grab_focus()
	var wanted: Array[String] = ["ResumeButton", "DetailsFromPauseButton", "HelpFromPauseButton", "PracticeButton", "RetryButton", "LeaveButton"]
	var met: Array[String] = []
	for step in wanted.size():
		met.append(str(root.gui_get_focus_owner().name))
		for down in [true, false]:
			var press: InputEvent = InputEventJoypadButton.new() if step % 2 == 0 else InputEventKey.new()
			if press is InputEventJoypadButton: press.button_index = JOY_BUTTON_DPAD_DOWN
			else: press.keycode = KEY_DOWN
			press.pressed = down
			root.push_input(press)
		await process_frame
	_check(met == wanted, "keyboard and pad reach every line of the pause menu %s" % str(met))
	_check(root.gui_get_focus_owner().name == "ResumeButton", "and come round to the first")

func _click_button(button: Button) -> void:
	var click := InputEventMouseButton.new()
	click.position = button.get_global_rect().get_center()
	click.global_position = click.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click)
	await process_frame
	click.pressed = false
	root.push_input(click)
	await process_frame

func _test_responsive_targets(hud: Control, viewport_size: Vector2, check_panel_density: bool) -> void:
	var left := hud.find_child("MinigameHeader", true, false) as Control
	var right := hud.find_child("MinigameStatusRail", true, false) as Control
	var left_rect := _physical_rect(left)
	var right_rect := _physical_rect(right)
	_check(left_rect.position.x >= 0.0 and left_rect.end.x < right_rect.position.x and right_rect.end.x <= viewport_size.x, "split corner plates leave the center open in physical pixels (left=%s right=%s at %s)" % [left_rect, right_rect, viewport_size])
	_check(left_rect.position.y >= 0.0 and right_rect.end.y <= viewport_size.y, "HUD corner plates stay within the physical viewport height")
	if check_panel_density and viewport_size.x >= 1000.0:
		_check(left_rect.size.y < 104.0 and right_rect.size.y < 104.0, "standard HUD plates stay below the previous 104px banner height")
	elif check_panel_density:
		var hud_transform_scale := hud.get_global_transform().get_scale()
		var viewport_transform_scale := hud.get_viewport().get_final_transform().get_scale()
		var previous_card_height := 124.0 * absf(hud_transform_scale.y) * absf(viewport_transform_scale.y)
		_check(left_rect.size.y < previous_card_height and right_rect.size.y < previous_card_height, "compact stretched plates stay shorter than their previous 124px-card equivalents")
	for name in ["PauseButton", "ResumeButton", "DetailsFromPauseButton", "HelpFromPauseButton", "LeaveButton"]:
		var button := hud.find_child(name, true, false) as Button
		if button == null or not button.is_visible_in_tree():
			continue
		var rect := _physical_rect(button)
		_check(rect.size.x >= 44.0 and rect.size.y >= 44.0, "%s keeps a physical 44px target at %s (actual=%s)" % [name, viewport_size, rect.size])
		_check(rect.size.y <= 52.0, "%s does not stretch into an oversized full-height action" % name)
		_check(Rect2(Vector2.ZERO, viewport_size).encloses(rect), "%s remains inside the physical viewport" % name)

func _contrast_ratio(first: Color, second: Color) -> float:
	var first_luminance := _relative_luminance(first)
	var second_luminance := _relative_luminance(second)
	return (maxf(first_luminance, second_luminance) + 0.05) / (minf(first_luminance, second_luminance) + 0.05)

func _relative_luminance(color: Color) -> float:
	var channels: Array[float] = [color.r, color.g, color.b]
	for index in channels.size():
		var channel := channels[index]
		channels[index] = channel / 12.92 if channel <= 0.04045 else pow((channel + 0.055) / 1.055, 2.4)
	return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722

func _physical_rect(control: Control) -> Rect2:
	return control.get_viewport().get_final_transform() * control.get_global_rect()

func _test_live_updates_preserve_text_theme(hud: Control) -> void:
	# Scores and clocks change during play; identical text styling must not force
	# another font/theme notification and invalidate shaped text every frame.
	hud.set_state({"title":"節拍舞台", "progress_text":"命中 0 / 8", "feedback_text":"跟上節拍"})
	await process_frame
	var title := hud.get("_title") as Label
	var notifications := [0]
	var on_theme := func(): notifications[0] += 1
	title.theme_changed.connect(on_theme)
	for index in 20:
		hud.set_state({"title":"節拍舞台", "progress_text":"命中 0 / 8", "feedback_text":"跟上節拍", "score":index, "time_text":"00:%02d" % (59-index)})
	await process_frame
	_check(notifications[0] == 0, "live score/clock updates preserve the title theme and shaped-text cache")
	_check((hud.get("_score") as Label).text == "0019" and (hud.get("_time") as Label).text == "00:40", "style reuse still publishes every final score and clock value")
	title.theme_changed.disconnect(on_theme)
