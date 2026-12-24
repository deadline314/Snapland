extends Node
## The page after a minigame (ART-140): the pictures lead it, nothing covers anything
## or leaves the window at any size and text scale, and the keys keep their order.
const MainScene := preload("res://game/main.tscn")
const Checks := preload("res://game/tests/result_page_checks.gd")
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
