extends Node
## The page after a minigame (ART-140): the pictures lead it, nothing covers anything
## or leaves the window at any size and text scale, and the keys keep their order.
const MainScene := preload("res://game/main.tscn")
const Checks := preload("res://game/tests/result_page_checks.gd")
const Hints := preload("res://game/ui/ui_hints.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(800, 450), Vector2i(1920, 1080)]
const TEXTS := [1.0, 1.25]
const CASES := ["four", "one", "two", "three", "full", "rows", "miss", "practice"]
## Least width of one of four pictures in window pixels, at ordinary text. The page
## before this one showed them 172 wide at 1280 and 157 in the small window.
const LEAST := {1280: 330.0, 800: 200.0, 1920: 495.0}

var failures: Array[String] = []
var checks := 0
var main: Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("Set an isolated SNAPLAND_SAVE_PATH")
		get_tree().quit(1)
		return
	Progress.reset_progress()
	Progress.intro_seen = true
	# Past the first trip, where printing comes first (test_first_loop.gd).
	Progress.mark_lesson_seen("first-loop")
	Progress.prologue_seen = true
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _frames(5)
	var thumbs: Array[Image] = []
	var originals: Array[Image] = []
	for shade in 4:
		var original := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
		original.fill(Color.from_hsv(shade * 0.25, 0.5, 0.8))
		originals.append(original)
		thumbs.append(main._prepare_photo_thumbnail(original))
	var window := get_window()
	window.content_scale_size = Vector2i(1280, 720)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for size in SIZES:
		window.size = size
		for text: float in TEXTS:
			Progress.settings["ui_scale"] = text
			main._refresh()
			await _frames(3)
			for case: String in CASES:
				Checks.open(main, case, thumbs, originals)
				await _frames(8)
				var label := "%s at %s, text %s" % [case, size, text]
				for problem in Checks.problems(main): _check(false, "%s: %s" % [label, problem])
				_pictures(case, size, text, label)
				_keys(case, label)
				await _close_ups(case, size, label)
				if case == "rows": await _turn_pages(label)
				main._close()
				await _frames(2)
	await _finish()


func _pictures(case: String, size: Vector2i, text: float, label: String) -> void:
	var shown: Array = main.overlay.find_children("ResultPhoto?", "TextureRect", true, false)
	_check(shown.size() == int({"one": 1, "two": 2, "three": 3, "practice": 0}.get(case, 4)), "%s shows its own pictures, not copies (%d)" % [label, shown.size()])
	if case in ["miss", "practice"]: return
	for photo: TextureRect in shown: _check(photo.texture != null and photo.texture.get_width() == 1280, label + " shows the picture as it was taken")
	var score := main.overlay.find_child("ArcadeResultScore", true, false) as Label
	if score != null: _check(score.get_line_count() == 1, label + " keeps the score on one line")
	var wide := Checks.photo_size(main).x
	if case in ["two", "three", "four"] and text == 1.0: _check(wide >= float(LEAST[size.x]), "%s keeps the pictures large (%d)" % [label, wide])
	# With every note there is, and with large text, still larger than they ever were.
	if case in ["full", "rows"]: _check(wide >= 172.0, "%s keeps the pictures above their old size (%d)" % [label, wide])
	if case == "one": _check(wide >= float(LEAST[size.x]) * 1.25, "%s makes a single picture larger still (%d)" % [label, wide])


## The page opens on "again"; the keys below follow in the order they always had.
func _keys(case: String, label: String) -> void:
	var expected := ["再練一次", "回園區"] if case == "practice" else ["再玩一次", "練習操作", "輔助重試"]
	var words: Array[String] = []
	for child in main.modal_footer.get_children():
		if child is Button: words.append(child.text)
	_check(words.slice(0, 3) == expected or (case == "practice" and words[0] == expected[0]), "%s keeps its keys in order: %s" % [label, words])
	_check(main.modal_footer.get_child(-1).name == &"MenuBackButton", label + " ends on the way back")
	var held := get_viewport().gui_get_focus_owner()
	_check(held != null and held.name == &"MenuBackButton", "%s opens on the key it always opened on (%s)" % [label, held])
	for step in range(main.modal_footer.get_child_count() - 1, 0, -1):
		_press(&"ui_left")
		held = get_viewport().gui_get_focus_owner()
		_check(held == main.modal_footer.get_child(step - 1), "%s: left walks the keys one by one (%s)" % [label, held])


## Every picture can be reached without a mouse, pressed, looked at up close and put
## down again; the page below stays open and the keys are on the picture just seen.
func _close_ups(case: String, size: Vector2i, label: String) -> void:
	var presses: Array = main.overlay.find_children("ResultPhotoOpen?", "TextureButton", true, false)
	var count: int = {"one": 1, "two": 2, "three": 3, "miss": 0, "practice": 0}.get(case, 4)
	_check(presses.size() == count, "%s: only places with a picture can be pressed (%d)" % [label, presses.size()])
	_press(&"ui_left")
	_check(get_viewport().gui_get_focus_owner() == main.modal_footer.get_child(0), label + ": left of the first key there is nothing, as before")
	if count == 0: return
	for index in count:
		var hint := str(presses[index].tooltip_text)
		_check(Hints.short(hint) and Hints.of(presses[index]) == hint, "%s: the bottom line says what a press does (%s)" % [label, hint])
	# Follow the arrows from the key the page opens on to everything they lead to,
	# and from every picture back to the keys.
	var reached := _led_to(main.modal_footer.get_child(-1))
	for press: Control in presses:
		_check(reached.has(press), "%s: the arrows lead to %s" % [label, press.name])
		_check(_led_to(press).has(main.modal_footer.get_child(-1)), "%s: the arrows lead back from %s" % [label, press.name])
	(main.modal_footer.get_child(0) as Control).grab_focus()
	_press(&"ui_up")
	_check(presses.has(get_viewport().gui_get_focus_owner()), "%s: up from the keys goes to a picture (%s)" % [label, get_viewport().gui_get_focus_owner()])
	presses[0].grab_focus()
	_press(&"ui_accept")
	await _frames(3)
	var viewer := Checks.close_up(main)
	_check(viewer != null, label + ": a press on a picture holds it up")
	if viewer == null: return
	var large := viewer.find_child("ResultPhotoLarge", true, false) as TextureRect
	var originals: int = main.photo_original_frames[0].get_width()
	_check(large.texture.get_width() == originals, "%s: the close-up is the picture as it was taken (%d)" % [label, large.texture.get_width()])
	var wide := Checks.drawn(main, large).x
	_check(wide >= size.x * 0.8, "%s: the close-up nearly fills the window (%d)" % [label, wide])
	for problem in Checks.problems(main, viewer): _check(false, "%s, close-up: %s" % [label, problem])
	_check((viewer.find_child("ResultPhotoCaption", true, false) != null) == (count > 1), label + ": changing pictures is only offered when there are more")
	_check(viewer.find_children("ResultPhoto*", "Button", true, false).size() == (2 if count > 1 else 0), label + ": the turning keys only stand there when there are more")
	var seen := 0
	for way in [1, 1, -1, 1, 1, 1, -1]:
		_press(&"ui_right" if way > 0 else &"ui_left")
		seen = posmod(seen + way, count)
		_check(viewer.index == seen and _shade(large.texture) == _shade(presses[seen].get_parent().texture), "%s: left and right change the picture (%d)" % [label, viewer.index])
	for way: StringName in [&"ui_up", &"ui_down", &"ui_focus_next"]: _press(way)
	_check(viewer.is_ancestor_of(get_viewport().gui_get_focus_owner()), label + ": the keys stay on the close-up")
	_press(&"ui_cancel")
	await _put_down(presses[seen], label + ", back key")
	# The other ways out; each one only puts the picture down.
	for way in ["again", "pause", "pad", "click"]:
		await _click(presses[count - 1])
		viewer = Checks.close_up(main)
		_check(viewer != null and viewer.index == count - 1, "%s: a click holds up the picture under it (%s)" % [label, way])
		if viewer == null: return
		if way == "again": _press(&"ui_accept")
		elif way == "pause": _press(&"pause")
		elif way == "pad":
			for pressed in [true, false]:
				var event := InputEventJoypadButton.new()
				event.button_index = JOY_BUTTON_B
				event.pressed = pressed
				get_viewport().push_input(event)
		else: await _click(viewer.find_child("ResultPhotoPutDown", true, false))
		await _put_down(presses[count - 1], "%s, %s" % [label, way])
	if count > 1:
		await _click(presses[0])
		await _click(main.overlay.find_child("ResultPhotoNext", true, false))
		viewer = Checks.close_up(main)
		_check(viewer != null and viewer.index == 1, label + ": the key beside the picture turns to the next one")
		_press(&"ui_cancel")
		await _put_down(presses[1], label + ", after a turn")


func _led_to(from: Control) -> Dictionary:
	var found := {from: true}
	var open: Array[Control] = [from]
	while not open.is_empty():
		var control: Control = open.pop_back()
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var next := control.find_valid_focus_neighbor(side)
			if next == null or found.has(next): continue
			found[next] = true
			open.append(next)
	return found


func _put_down(press: Control, label: String) -> void:
	await _frames(3)
	_check(Checks.close_up(main) == null, label + ": the picture is put down")
	_check(main.modal_kind == "result" and main.overlay.visible and is_instance_valid(press), label + ": the result page is still open")
	_check(get_viewport().gui_get_focus_owner() == press, "%s: the keys are back on the picture (%s)" % [label, get_viewport().gui_get_focus_owner()])


func _shade(texture: Texture2D) -> Color:
	var picture := texture.get_image()
	return picture.get_pixel(picture.get_width() / 2, picture.get_height() / 2)


func _click(control: Control) -> void:
	var at := control.get_global_transform_with_canvas() * (control.size * 0.5)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	get_viewport().push_input(move, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = pressed
		get_viewport().push_input(event, true)
	await _frames(3)


func _turn_pages(label: String) -> void:
	var pager := main.overlay.find_child("ResultScorePages", true, false) as Control
	var before := _places()
	for page in range(1, int(pager.get_meta("page_count"))):
		main._step_content_page(pager, 1)
		await _frames(4)
		_check(_places() == before, "%s: page %d leaves the pictures where they were" % [label, page + 1])
		for problem in Checks.problems(main): _check(false, "%s page %d: %s" % [label, page + 1, problem])


func _places() -> Array[Rect2]:
	var places: Array[Rect2] = []
	for photo: Control in main.overlay.find_children("ResultPhoto?", "TextureRect", true, false): places.append(photo.get_global_rect())
	return places


func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event)


func _finish() -> void:
	main.quitting = true
	var playbacks: Array[WeakRef] = Release.capture(main.audio)
	main.audio.shutdown()
	main.queue_free()
	await _frames(2)
	_check(await Release.wait_for_release(get_tree(), playbacks), "audio is released")
	for failure in failures: push_error("FAIL: " + failure)
	if failures.is_empty(): print("PASS: result page keeps its pictures large and everything apart (%d checks)" % checks)
	get_tree().quit(0 if failures.is_empty() else 1)


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
