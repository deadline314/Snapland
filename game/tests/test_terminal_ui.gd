extends Node
## The staff terminal's own parts: the title screen, the one-time coach lines and
## the hint every pressable thing owes the player (ART-117).

const MainScene = preload("res://game/main.tscn")
const TitleClock := preload("res://game/ui/title_clock.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Hints = preload("res://game/ui/ui_hints.gd")
const Lessons = preload("res://game/ui/coach_lessons.gd")
const HintLine = preload("res://game/ui/hint_line.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Coach = preload("res://game/ui/coach.gd")
## Every full-screen panel a player can reach from the walk, by the call that opens it.
const PANELS := {
	"pause": ["_show_pause"], "ticket": ["_show_ticket"], "album": ["_show_album"], "map": ["_show_map"],
	"settings": ["_show_settings"], "wardrobe": ["_show_wardrobe"], "time": ["_show_time_panel"],
	"achievements": ["_show_achievements"], "tasks": ["_show_tasks"], "controls": ["_show_controls", false], "controls pad": ["_show_controls", true],
	"quest": ["_show_quest", "quest-001"], "invite": ["_show_game_info", "game-001"],
	"rules": ["_show_game_rules", "game-001"], "region games": ["_show_region_games"],
	"exploration": ["_show_exploration", "explore-3"], "rift": ["_open_rift", "welcome", "底片層"],
}

var _checks := 0
var _failures: Array[String] = []
var _main: Node


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before the terminal UI test.")
		get_tree().quit(1)
		return
	TitleClock.pretend = 12.0
	call_deferred("_run")


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings["reduced_motion"] = true
	get_window().size = Vector2i(1280, 720)
	_main = MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(6)
	_check_tables()
	await _check_coach()
	await _check_photo_prompts()
	await _check_hints()
	await _check_fit()
	await _check_title()
	await _check_pad()
	var voices := Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release terminal audio")
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: staff terminal coach, hints, large-text fit and title screen (%d checks)" % _checks)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check_tables() -> void:
	for id: String in Lessons.TABLE:
		var words := str(Lessons.get_lesson(id).text)
		_check(not words.is_empty() and words.length() <= Lessons.LONGEST, "lesson %s is one line of at most 16 characters" % id)
	for table: Dictionary in [Hints.BY_NAME, Hints.BY_PREFIX, Hints.BY_TEXT]:
		for key: String in table: _check(Hints.short(str(table[key])), "hint for %s is at most 16 characters: %s" % [key, table[key]])


func _check_coach() -> void:
	var coach: Control = _main.coach
	coach.hush()
	Progress._extra_fields.erase("lessons_seen")
	coach._seen.clear()
	_check(Coach.live() == coach, "any code can reach the coach on screen")
	_check(Coach.say("fight") and coach.words() == Lessons.TABLE.fight.text, "a new lesson comes up at once")
	_check(not Coach.say("fight"), "asking again while it shows changes nothing")
	_check(Coach.say("dodge") and coach.current == "fight", "a second lesson waits its turn")
	Coach.learned("fight")
	coach._process(coach.LEAST_SECONDS + 0.1)
	_check(Progress.has_seen_lesson("fight") and coach.current == "dodge", "doing it files the lesson and calls the next one")
	coach._process(60.0)
	_check(Progress.has_seen_lesson("dodge") and coach.current.is_empty(), "a line left alone goes away by itself")
	_check(not Coach.say("fight"), "a seen lesson never returns")
	Coach.learned("upgrade")
	_check(not Coach.say("upgrade"), "doing something before the lesson spares the player the line")
	Progress.save_progress()
	Progress.save_progress()
	Progress.load_progress()
	_check(Progress.has_seen_lesson("fight") and Progress.has_seen_lesson("upgrade"), "seen lessons survive a reload")
	coach.hush()


## The first time a picture can be taken, the lesson and the name of the picture
## are on screen together, over the key for whatever stands there. All readable.
func _check_photo_prompts() -> void:
	var coach: Control = _main.coach
	var picture: Button = _main.postcard_guide.action
	var hud_was: bool = _main.hud.visible
	_main.set_process(false)
	_main.hud.show()
	_main.context_action.text = "E   免費渡船 · 前往燈塔"
	_main.context_action.show()
	_main.context_bar.show()
	picture.text = "R   合照 · 第二聲汽笛"
	coach.teach("photo", true)
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(800, 600)]:
		for text_size: float in [1.0, 1.25]:
			var place := "%s at %.2f" % [window, text_size]
			get_window().size = window
			Progress.set_setting("ui_scale", text_size)
			picture.hide()
			await _frames(4)
			_main._adapt_hud()
			await _frames(2)
			var alone: Rect2 = coach.plate
			_check(alone.has_area() and is_equal_approx(alone.end.y, roundf(coach.size.y - coach.lift / Paper.physical_scale(coach) - alone.size.y) + alone.size.y), "%s: with no picture near, the lesson keeps its place" % place)
			picture.show()
			await _frames(3)
			var named := picture.get_global_rect()
			_check(not coach.plate.intersects(named), "%s: the lesson does not cover the picture's name" % place)
			_check(not named.intersects(_main.context_bar.get_global_rect()), "%s: the picture's name does not cover the key below" % place)
			_check(get_viewport().get_visible_rect().encloses(coach.plate), "%s: the lesson stays on screen" % place)
			picture.hide()
			await _frames(3)
			_check(coach.plate == alone, "%s: the lesson goes back when the picture is behind the player" % place)
	get_window().size = Vector2i(1280, 720)
	Progress.set_setting("ui_scale", 1.0)
	coach.hush()
	_main.context_bar.hide()
	_main.hud.visible = hud_was
	_main.set_process(true)
	await _frames(4)


func _check_hints() -> void:
	for panel: String in PANELS:
		var opening: Array = PANELS[panel]
		_main.callv(opening[0], opening.slice(1))
		await _frames(5)
		var pressable := 0
		var mute: Array[String] = []
		for button: BaseButton in _main.ui.find_children("*", "BaseButton", true, false):
			if not button.is_visible_in_tree() or button.disabled or _main.hud.is_ancestor_of(button): continue
			pressable += 1
			var hint := Hints.of(button)
			if not Hints.short(hint): mute.append("%s 「%s」" % [button.name, button.get("text")])
		_check(pressable > 0, "%s has something to press" % panel)
		_check(mute.is_empty(), "%s: every control says what it does; silent: %s" % [panel, ", ".join(mute)])
		var focused := get_viewport().gui_get_focus_owner()
		_check(focused is BaseButton and focused.is_visible_in_tree(), "%s opens with a focused control" % panel)
		_check(_main.hint_line.menu, "%s shows the hint line" % panel)
		for attempt in 4:
			if _main.modal_kind != "": _main._close()
		await _frames(3)
		_check(_main.modal_kind == "", "%s closes with the back key's action" % panel)


## Large text, both supported window sizes: every panel and all its keys stay on
## screen and above the hint line.
func _check_fit() -> void:
	Progress.set_setting("ui_scale", 1.25)
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(800, 600)]:
		get_window().size = window
		await _frames(4)
		for panel: String in PANELS:
			var opening: Array = PANELS[panel]
			_main.callv(opening[0], opening.slice(1))
			await _frames(8)
			_check_on_screen(panel, window)
			if panel == "settings":
				for tab: String in ["play", "combat", "display", "controls", "text"]:
					(_main.overlay.find_child("SettingsTab_" + tab, true, false) as Button).pressed.emit()
					await _frames(6)
					_check_on_screen("settings " + tab, window)
			for attempt in 4:
				if _main.modal_kind != "": _main._close()
			await _frames(3)
	get_window().size = Vector2i(1280, 720)
	Progress.set_setting("ui_scale", 1.0)
	await _frames(4)


func _check_on_screen(panel: String, window: Vector2i) -> void:
	var screen := get_viewport().get_visible_rect()
	screen.size.y -= HintLine.reserve() / Paper.physical_scale(_main.overlay)
	var out: Array[String] = []
	for button: BaseButton in _main.ui.find_children("*", "BaseButton", true, false):
		if not button.is_visible_in_tree() or _main.hud.is_ancestor_of(button) or _scrolled(button): continue
		if not screen.grow(1.0).encloses(button.get_global_rect()): out.append("%s %s" % [button.name, button.get_global_rect()])
	_check(out.is_empty(), "%s at %s with large text keeps every key inside %s: %s" % [panel, window, screen, ", ".join(out)])


func _scrolled(node: Node) -> bool:
	var parent := node.get_parent()
	while parent != null:
		if parent is ScrollContainer and (parent as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED: return true
		parent = parent.get_parent()
	return false


func _check_title() -> void:
	Progress.complete_game("game-001", false)
	var walking := str(_main.audio._active_context)
	_main.show_title()
	await _frames(4)
	var title: Control = _main.title_screen
	var carry_on := title.find_child("TitleContinue", true, false) as Button
	_check(carry_on.visible and carry_on.has_focus() and not _main.hud.visible, "a saved shift opens on 繼續玩 with the park put away")
	_check(_main.audio._active_context == "menu", "the title plays the menu music")
	_main._show_settings()
	await _frames(3)
	_main._close()
	await _frames(3)
	_check(is_instance_valid(_main.title_screen) and not _main.hud.visible and _main.audio._active_context == "menu", "settings return to the title")
	(title.find_child("TitleNew", true, false) as Button).pressed.emit()
	await _frames(2)
	_check((title.find_child("TitleKeep", true, false) as Button).has_focus() and Progress.normal_count() > 0, "starting over asks first, with the safe answer in focus")
	title.back()
	await _frames(2)
	_check(carry_on.is_visible_in_tree() and Progress.normal_count() > 0, "the back key leaves the question without wiping anything")
	TitleClock.pretend = 18.5
	carry_on.pressed.emit()
	await _frames(4)
	_check(Progress.settings.time_phase == "dusk" and _main.world.active_time_phase == "dusk", "the park starts at the hour the title showed")
	_main._select_time_phase("night")
	TitleClock.pretend = 9.0
	await _frames(20)
	_check(_main.world.active_time_phase == "night", "an hour picked in the park stays")
	TitleClock.pretend = 12.0
	_check(not is_instance_valid(_main.title_screen) and _main.hud.visible and not _main.world.blocked, "continuing returns to the walk")
	_check(_main.audio._active_context == walking and walking != "menu", "the district music returns after the title")


## The whole menu from a pad alone: Start opens it, the D-pad moves, A enters, B leaves.
func _check_pad() -> void:
	await _tap_pad(JOY_BUTTON_START)
	_check(_main.modal_kind == "pause", "Start opens the terminal")
	var first := get_viewport().gui_get_focus_owner()
	_check(first != null and first.name == "PauseResumeButton", "the terminal opens with a focused key")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	var second := get_viewport().gui_get_focus_owner()
	_check(second != null and second != first, "the D-pad moves the focus")
	if second is Button and second.name != "PauseMapButton": (_main.overlay.find_child("PauseMapButton", true, false) as Button).grab_focus()
	await _tap_pad(JOY_BUTTON_A)
	_check(_main.modal_kind == "map", "A enters the focused line")
	await _tap_pad(JOY_BUTTON_B)
	_check(_main.modal_kind != "map", "B leaves the page")
	if _main.modal_kind != "": await _tap_pad(JOY_BUTTON_B)
	_check(_main.modal_kind == "" and not _main.world.blocked, "B leads back to the walk")
	_main.show_title()
	await _frames(4)
	(_main.title_screen.find_child("TitleNew", true, false) as Button).pressed.emit()
	await _frames(2)
	await _tap_pad(JOY_BUTTON_B)
	_check((_main.title_screen.find_child("TitleContinue", true, false) as Button).is_visible_in_tree(), "B leaves the title's question")
	(_main.title_screen.find_child("TitleContinue", true, false) as Button).pressed.emit()
	await _frames(4)


func _tap_pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		get_viewport().push_input(event)
		await _frames(3)


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
