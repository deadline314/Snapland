extends Node
## Stickers on glossy paper catch the light where they are looked at, in the machine
## and in the album; the others and the saved files stay as they are (ART-165).
## With a renderer and SNAPLAND_CAPTURE_DIR it also leaves pictures.

const MainScene = preload("res://game/main.tscn")
const Release = preload("res://game/tests/audio_playback_release.gd")

var _checks := 0
var _failures: Array[String] = []
var _main: Node
var _shots := ""


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before the glossy print test.")
		get_tree().quit(1)
		return
	if DisplayServer.get_name() != "headless": _shots = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	_run.call_deferred()


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings["unlock_all"] = true
	get_window().size = Vector2i(1280, 720)
	var path := OS.get_environment("SNAPLAND_SAVE_PATH").get_base_dir().path_join("foil-print.png")
	var picture := (load("res://assets/ui/welcome-memory.webp") as Texture2D).get_image()
	picture.decompress()
	picture.resize(480, 600)
	picture.save_png(path)
	var before := FileAccess.get_md5(path)
	for foil: bool in [true, false]:
		# The way a print from an older version is stored: nothing but these facts.
		Progress.add_print({"frame": path, "title": "閃亮的一張" if foil else "一般的一張", "zone": "welcome", "source": "studio:welcome", "foil": foil, "guest": false}, -1)
	_main = MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(6)
	for still: bool in [false, true]:
		Progress.settings["reduced_motion"] = still
		await _album(still)
		await _machine(still, picture)
	_check(FileAccess.get_md5(path) == before, "the saved picture is left alone")
	var voices := Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release audio")
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: glossy stickers catch the light and the rest do not (%d checks)" % _checks)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _album(still: bool) -> void:
	_main._show_album()
	await _frames(4)
	(_main.overlay.find_child("AlbumTab_own", true, false) as Button).pressed.emit()
	await _frames(4)
	var shiny: Button
	for tile: Button in _main.overlay.find_children("AlbumPhoto_print-*", "Button", true, false):
		var sheen := tile.find_child("FoilSheen", true, false)
		var foil := (tile.find_child("AlbumPhotoTitle", true, false) as Label).text == "閃亮的一張"
		_check((sheen != null) == foil, "only glossy paper has the light")
		if foil: shiny = tile
	if shiny == null:
		_check(false, "the glossy sticker is in the album")
		return
	get_viewport().gui_release_focus()
	await _frames(2)
	shiny.grab_focus()
	await _watch(shiny.find_child("FoilSheen", true, false), still, "album")
	shiny.pressed.emit()
	await _frames(3)
	var viewer := get_tree().root.find_child("PhotoViewer", true, false)
	_check(viewer != null and viewer.find_child("FoilSheen", true, false) != null, "and it is there when the sticker is held up")
	if viewer != null:
		await _watch(viewer.find_child("FoilSheen", true, false), still, "viewer")
		viewer._close()
	await _frames(3)
	_main._close()
	await _frames(2)


func _machine(still: bool, picture: Image) -> void:
	_main.photo_park._open({"zone": "welcome", "title": "測試", "source": "studio:welcome"})
	await _frames(3)
	var machine: Control = _main.photo_park.machine
	for foil: bool in [false, true]:
		machine._slip = ImageTexture.create_from_image(picture)
		machine.record = {"foil": foil}
		machine._enter("done")
		machine._clock = machine.HELD_UP
		await _frames(2)
		_check(is_instance_valid(machine._sheen) == foil, "the machine lights glossy paper only")
	await _watch(machine._sheen, still, "machine")
	machine._enter("set")
	await _frames(3)
	_check(not is_instance_valid(machine._sheen), "the light goes with the print")
	machine.press("close")
	await _frames(3)


## The band crosses the print, or stands on it.
func _watch(sheen: ColorRect, still: bool, place: String) -> void:
	_check(sheen.size.x > 40.0 and absf(sheen.size.x / sheen.size.y - 0.8) < 0.02, place + ": it covers the print and nothing else " + str(sheen.size))
	var seen: Array[float] = []
	var until := Time.get_ticks_msec() + 700
	var taken := false
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		seen.append(sheen.glide())
		if not _shots.is_empty() and not taken and sheen.glide() >= 0.4:
			taken = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_shots.path_join("%s-%s.png" % [place, "still" if still else "moving"]))
	if still: _check(seen.min() == seen.max() and seen[0] > 0.3 and seen[0] < 0.7, place + ": it stands across the middle")
	else: _check(seen.max() - seen.min() > 0.2, place + ": it slides over the print")


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
