extends Node
## A sticker held up in the album can be saved as a picture: twice as large, its pixels
## untouched, a dated strip below, never over an older file (MAIN-145). With a renderer
## and SNAPLAND_CAPTURE_DIR it also leaves pictures.

const MainScene = preload("res://game/main.tscn")
const Release = preload("res://game/tests/audio_playback_release.gd")
const PrintCopy = preload("res://game/photo/print_copy.gd")

var _checks := 0
var _failures: Array[String] = []
var _main: Node


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before the print copy test.")
		get_tree().quit(1)
		return
	_run.call_deferred()


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings["unlock_all"] = true
	Progress.settings["reduced_motion"] = true
	get_window().size = Vector2i(1280, 720)
	var home := OS.get_environment("SNAPLAND_SAVE_PATH").get_base_dir()
	PrintCopy.folder = home.path_join("copies")
	var picture := (load("res://assets/ui/welcome-memory.webp") as Texture2D).get_image()
	picture.decompress()
	picture.resize(480, 600)
	picture.convert(Image.FORMAT_RGBA8)
	# Noon in UTC is the same day nearly everywhere; the test allows for the rest.
	var frame := home.path_join("print-1798200000-1.png")
	picture.save_png(frame)
	var before := FileAccess.get_md5(frame)
	Progress.add_print({"frame": frame, "title": "海灣飛車：第一次/全員", "zone": "welcome", "source": "ride:pier_coaster", "foil": false, "guest": false}, -1)
	_main = MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(6)
	var first := await _copy("viewer")
	var second := await _copy("")
	_check(first != second and FileAccess.file_exists(first) and FileAccess.file_exists(second), "a second copy leaves the first alone: %s, %s" % [first, second])
	_check(first.get_file().begins_with("Snapland 2026-12-2") and ":" not in first.get_file(), "the file is named after the day and the sticker: " + first.get_file())
	var copy := Image.load_from_file(first)
	_check(copy != null and copy.get_width() == 960 and copy.get_height() == 1200 + PrintCopy.STRIP, "it is twice as large, with a strip below")
	if copy != null:
		var same := true
		for at: Vector2i in [Vector2i(0, 0), Vector2i(100, 200), Vector2i(239, 301), Vector2i(479, 599)]:
			for near: Vector2i in [Vector2i.ZERO, Vector2i.ONE]: same = same and copy.get_pixelv(at * 2 + near).to_rgba32() == picture.get_pixelv(at).to_rgba32()
		_check(same, "every pixel is kept sharp")
	_check(FileAccess.get_md5(frame) == before, "the sticker in the album is only read")
	# The album still knows the picture, but its file went away behind the game's back.
	DirAccess.remove_absolute(frame)
	_check((await _copy("")).is_empty(), "a copy that could not be made is not promised")
	PrintCopy.folder = ""
	if DisplayServer.get_name() != "headless" and copy != null and not OS.get_environment("SNAPLAND_CAPTURE_DIR").is_empty(): copy.save_png(OS.get_environment("SNAPLAND_CAPTURE_DIR").path_join("copy.png"))
	var voices := Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release audio")
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: a printed sticker can be taken along as a picture (%d checks)" % _checks)
	get_tree().quit(0 if _failures.is_empty() else 1)


## Hold the sticker up and press the button, the way the player does.
func _copy(shot: String) -> String:
	_main._show_album()
	await _frames(4)
	(_main.overlay.find_child("AlbumTab_own", true, false) as Button).pressed.emit()
	await _frames(3)
	(_main.overlay.find_child("AlbumPhoto_print-0", true, false) as Button).pressed.emit()
	await _frames(3)
	var viewer := get_tree().root.find_child("PhotoViewer", true, false)
	var button := viewer.find_child("PhotoViewerCopy", true, false) as Button
	_check(button != null and button.text == "存成圖片", "the sticker held up offers a copy")
	button.pressed.emit()
	await _frames(6)
	var path: String = viewer._copied
	_check(viewer._told.text.begins_with("沒有存成功" if path.is_empty() else "存好了"), "and says how it went: " + viewer._told.text)
	_check(button.text == ("存成圖片" if path.is_empty() else "打開資料夾") and button.has_focus(), "then the button leads to the folder")
	if not shot.is_empty() and DisplayServer.get_name() != "headless" and not OS.get_environment("SNAPLAND_CAPTURE_DIR").is_empty():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SNAPLAND_CAPTURE_DIR").path_join(shot + ".png"))
	viewer._close()
	await _frames(2)
	_main._close()
	await _frames(2)
	return path


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
