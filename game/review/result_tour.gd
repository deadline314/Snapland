extends Node
## The page after a minigame, with pictures of a round that the rule test's pilot
## really plays (ART-140). Arguments after `--`:
##   cases=four,one  sizes=1280x720,800x450  text=1.0,1.25  game=game-009
##   closeup=1  also reaches the second picture (or the only one) and holds it up
## Prints every control that leaves the window or covers another one. The pages are
## opened through the same function a finished round calls; nobody played them.
const MainScene := preload("res://game/main.tscn")
const Session := preload("res://game/minigames/session.gd")
const Fit := preload("res://game/tests/result_page_checks.gd")

var options := {"cases": "four,one,two,full,rows,miss,practice", "sizes": "1280x720,800x450", "text": "1.0,1.25", "game": "game-009", "closeup": "0"}
var main: Node
var thumbs: Array[Image] = []
var originals: Array[Image] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("Result tour needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings["roaming_thief"] = false
	Progress.settings["island_events"] = false
	Progress.settings["fullscreen"] = false
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	if main.has_method("_leave_title"): main._leave_title()
	for filler in 170: Progress.photos["photo-harbor-filler-%d" % filler] = {}
	Fit.booth = options.game
	await _take_pictures()
	var pages := 0
	for size: String in options.sizes.split(","):
		var sides := size.split("x")
		get_window().size = Vector2i(int(sides[0]), int(sides[1]))
		for text: String in options.text.split(","):
			Progress.settings["ui_scale"] = float(text)
			main._refresh()
			await _frames(4)
			for case: String in options.cases.split(","):
				Fit.open(main, case, thumbs, originals)
				await _frames(8)
				await get_tree().create_timer(0.9).timeout
				await RenderingServer.frame_post_draw
				var label := "%s-%s-%s" % [case, size, text]
				get_viewport().get_texture().get_image().save_png(out.path_join(label + ".png"))
				for problem: String in Fit.problems(main): print("PROBLEM %s: %s" % [label, problem])
				print("PHOTO %s: %s" % [label, Fit.photo_size(main)])
				pages += 1
				if options.closeup == "1": await _hold_up(out, label)
				main._close()
				await _frames(3)
	print("CAPTURED: result tour, %d pages; acceptance requires image inspection" % pages)
	get_tree().quit(0)


## The page with a picture reached by the keys, then that picture held up.
func _hold_up(out: String, label: String) -> void:
	var presses: Array = main.overlay.find_children("ResultPhotoOpen?", "TextureButton", true, false)
	if presses.is_empty(): return
	var press: BaseButton = presses[mini(1, presses.size() - 1)]
	press.grab_focus()
	await _shoot(out, label + "-reached")
	press.pressed.emit()
	await _frames(4)
	var viewer := Fit.close_up(main)
	await _shoot(out, label + "-closeup")
	for problem: String in Fit.problems(main, viewer): print("PROBLEM %s close-up: %s" % [label, problem])
	print("PHOTO %s close-up: %s" % [label, Fit.drawn(main, viewer.find_child("ResultPhotoLarge", true, false))])


func _shoot(out: String, title: String) -> void:
	await _frames(4)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(title + ".png"))


## Four moments of one round, taken the way the game takes them.
func _take_pictures() -> void:
	# The booth may stand in a zone this save has not opened, so it runs by itself.
	var session := Session.new()
	main.ui.add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session.start(options.game)
	var pilot: RefCounted
	var path := "res://game/tests/test_%s.gd" % session.mode
	if ResourceLoader.exists(path):
		var constants: Dictionary = (load(path) as Script).get_script_constant_map()
		if constants.has("Pilot"):
			pilot = constants.Pilot.new()
			if "input_sink" in pilot: pilot.input_sink = session._unhandled_input
	var spent := 0.0
	var marks := [5.0, 7.5, 10.0, 12.5]
	while not marks.is_empty() and is_instance_valid(session) and not session.ended:
		await get_tree().process_frame
		spent += get_process_delta_time()
		if pilot != null and session.active_driver != null and str(session.active_driver.get("stage")) == "play":
			pilot.call("play", session.active_driver)
		if spent < float(marks[0]): continue
		marks.pop_front()
		await RenderingServer.frame_post_draw
		var original: Image = main._prepare_photo_original(get_viewport().get_texture().get_image())
		originals.append(original)
		thumbs.append(main._prepare_photo_thumbnail(original))
	session.queue_free()
	await _frames(4)


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame
