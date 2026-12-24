extends SceneTree
## Breaks a save in every way a crash, a full disk or a stray edit can, and
## checks that the player's stickers and progress come back. The breaking logs
## engine errors, so it runs in a child process whose output is read here.

const ProgressScript := preload("res://game/core/progress.gd")
const SaveGuard := preload("res://game/core/test_save_guard.gd")
const PASS_LINE := "PASS: save recovery from interrupted, full-disk, damaged, old and repeated saves"
const CHILD_LINE := "PASS: save recovery child"
const EXPECTED_ERRORS := [
	"Corrupt progress file ", "Invalid progress data at ", "Cannot write progress temporary file ",
	"Progress temporary file ", "Invalid '", "Invalid setting ", "Invalid quest step ",
	"Unicode parsing error", "Unexpected NUL character",
]

## A disk that fills up halfway through and says nothing.
class FullDisk extends ProgressScript:
	var full := false
	func _put_text(file: FileAccess, text: String) -> bool:
		return file.store_string(text.left(text.length() / 2) if full else text)

var failures: Array[String] = []
var progress: Node
var root_dir := ""
var path := ""
var failed_saves := 0


func _initialize() -> void:
	path = OS.get_environment("SNAPLAND_SAVE_PATH")
	if not SaveGuard.validate_save_path(path, OS.get_user_data_dir()).is_empty():
		push_error("Save recovery tests require an absolute isolated SNAPLAND_SAVE_PATH.")
		quit(1)
		return
	root_dir = path.get_base_dir()
	call_deferred("_run")


func _run() -> void:
	if not OS.get_cmdline_user_args().has("--save-recovery-child"):
		_read_child()
		return
	progress = root.get_node("Progress")
	_interrupted()
	_broken_with_backup()
	_both_broken()
	_nothing_left()
	_full_disk()
	_read_only_backup()
	_two_quick_saves()
	_wrong_types()
	_odd_values()
	_missing_photos()
	_half_a_photo()
	_older_version()
	await _what_the_player_sees()


func _read_child() -> void:
	OS.set_environment("SNAPLAND_SAVE_PATH", root_dir.path_join("child/progress.json"))
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--audio-driver", "Dummy", "--rendering-method", "gl_compatibility", "--script", "res://game/tests/test_save_recovery.gd", "--", "--save-recovery-child"], output, true)
	var text := str(output[0] if not output.is_empty() else "")
	var passed := false
	for line: String in text.split("\n"):
		var clean := line.strip_edges()
		passed = passed or clean == CHILD_LINE
		if clean.contains("ERROR:"):
			var message := clean.get_slice("ERROR: ", 1)
			_check(not clean.contains("SCRIPT ERROR") and EXPECTED_ERRORS.any(func(start: String) -> bool: return message.begins_with(start)), "unexpected child error: " + clean)
	_check(code == 0 and passed, "the child finished (exit %d): %s" % [code, text.right(3000)])
	if failures.is_empty(): print(PASS_LINE)
	for failure: String in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


## Every case gets a folder of its own with two good saves in it: 500 coins now,
## 400 in the backup, one sticker, one printed sticker and one upgrade.
func _case(label: String) -> void:
	path = root_dir.path_join(label + "/progress.json")
	OS.set_environment("SNAPLAND_SAVE_PATH", path)
	progress._reset_memory()
	progress._bad_files.clear()
	progress.save_trouble = false
	progress.intro_seen = true
	progress.photos = {"photo-harbor-game-1": {"frames": ["C:/nowhere/a.png"], "game_id": "game-013"}}
	progress.prints = [_print()]
	progress.refit.owned = ["sweep"]
	progress.refit.film = 7
	progress.coins = 400
	_check(progress.save_progress(), label + ": first save")
	progress.coins = 500
	_check(progress.save_progress(), label + ": second save")


func _print() -> Dictionary:
	return {"frame": "C:/nowhere/print.png", "zone": "harbor", "title": "碼頭", "source": "walk:harbor"}


func _load() -> void:
	progress._reset_memory()
	progress.load_progress()


func _keeps_stickers(label: String) -> void:
	_check(progress.photos.has("photo-harbor-game-1") and progress.prints.size() == 1 and int(progress.refit.film) == 7, label + ": stickers, prints and upgrades are still there")


func _put(place: String, text: String) -> void:
	var file := FileAccess.open(place, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _json(place: String) -> Dictionary:
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(place)) if FileAccess.file_exists(place) else null
	return found if found is Dictionary else {}


## The contents of every file that was moved aside.
func _aside() -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(path.get_base_dir()):
		if file.contains(".broken-"): found.append(FileAccess.get_file_as_string(path.get_base_dir().path_join(file)))
	return found


func _interrupted() -> void:
	_case("interrupted")
	_put(path + ".tmp", FileAccess.get_file_as_string(path).left(200))
	_load()
	_check(progress.coins == 500 and progress.load_news.is_empty(), "half a temporary file changes nothing")
	_check(progress.save_progress() and _json(path).coins == 500, "the next save writes over the half file")
	# Stopped between moving the old save away and putting the new one in place.
	progress.coins = 600
	_check(progress.save_progress(), "one more save")
	DirAccess.rename_absolute(path, path + ".tmp")
	_load()
	_check(progress.coins == 500 and not progress.load_news.is_empty(), "a save stopped between two files opens the one before it and says so")
	_keeps_stickers("interrupted")
	_check(progress.save_progress() and _json(path).coins == 500, "and saving works again")


func _broken_with_backup() -> void:
	for text: String in ["", "[]", "{}", "null", "{\"photos\": {\"photo-harb"]:
		_case("broken-%d" % text.hash())
		_put(path, text)
		_load()
		_check(progress.coins == 400 and progress.load_news == progress.NEWS_RECOVERED, "a broken save (%s) opens the backup and says so" % text)
		_keeps_stickers("broken")
		progress.coins = 410
		_check(progress.save_progress(), "saving after a rescue")
		_check(_json(path).coins == 410 and _json(path + ".bak").coins == 400, "the broken file never replaces the good backup")
		_check(_aside() == [text], "the broken file is kept aside")
		_load()
		_check(progress.coins == 410 and progress.load_news.is_empty(), "the next start is ordinary again")
	# Power lost before the disk caught up leaves a file of the right size full of zeros.
	_case("zeros")
	var zeros := PackedByteArray()
	zeros.resize(900)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(zeros)
	file.close()
	_load()
	_check(progress.coins == 400, "a file of zeros opens the backup")


func _both_broken() -> void:
	_case("both-broken")
	_load()
	progress.coins = 510
	progress.save_progress()
	progress.coins = 520
	progress.save_progress()
	_put(path, "{")
	_put(path + ".bak", "{\"coins\":")
	_load()
	_check(progress.coins == 500 and progress.load_news == progress.NEWS_RECOVERED, "two broken files open the copy from the last start")
	_keeps_stickers("both broken")
	_check(progress.save_progress() and progress.save_progress() and _aside().size() == 2, "both broken files are kept aside")
	# The rescue itself may be stopped after the damaged files moved.
	DirAccess.rename_absolute(path, path + ".tmp")
	DirAccess.remove_absolute(path + ".bak")
	_load()
	_check(progress.coins == 500, "a rescue stopped halfway still finds the older copy")


func _nothing_left() -> void:
	_case("nothing-left")
	_put(path, "{\"coins\": 77, ")
	_put(path + ".bak", "{\"coins\": 66, ")
	_load()
	_check(progress.photos.is_empty() and progress.load_news == progress.NEWS_LOST, "with no copy left the game starts over and says so")
	for _round in 3: _check(progress.save_progress(), "a new save works")
	var kept := _aside()
	_check(kept.has("{\"coins\": 77, ") and kept.has("{\"coins\": 66, "), "the damaged files survive every later save")


func _full_disk() -> void:
	_case("full-disk")
	var before := FileAccess.get_file_as_string(path)
	var backup := FileAccess.get_file_as_string(path + ".bak")
	var disk := FullDisk.new()
	root.add_child(disk)
	_check(disk.coins == 500, "the second reader opens the same save")
	failed_saves = 0
	disk.save_failed.connect(func() -> void: failed_saves += 1)
	disk.full = true
	disk.coins = 900
	_check(not disk.save_progress() and not disk.save_progress(), "a file cut short is a failed save")
	_check(failed_saves == 1 and disk.save_trouble, "the failure is announced once")
	_check(FileAccess.get_file_as_string(path) == before and FileAccess.get_file_as_string(path + ".bak") == backup, "the good save and its backup are untouched")
	disk.full = false
	_check(disk.save_progress() and not disk.save_trouble and _json(path).coins == 900, "trying again saves everything")
	disk.free()


func _read_only_backup() -> void:
	_case("read-only")
	FileAccess.set_read_only_attribute(path + ".bak", true)
	progress.coins = 700
	_check(progress.save_progress() and _json(path).coins == 700 and _json(path + ".bak").coins == 500, "a read-only backup does not stop saving")


func _two_quick_saves() -> void:
	_case("quick")
	for amount in [1, 2, 3]:
		progress.coins = amount
		_check(progress.save_progress(), "quick save %d" % amount)
	_check(_json(path).coins == 3 and _json(path + ".bak").coins == 2, "quick saves leave the last two, both whole")


func _wrong_types() -> void:
	for key: String in progress.KEPT_TYPES:
		_case("type-" + key)
		# As the game itself writes it, with every detail of a print filled in.
		_load()
		progress.coins = 400
		progress.save_progress()
		progress.coins = 500
		progress.save_progress()
		var good: Variant = _json(path + ".bak").get(key)
		var save := _json(path)
		save[key] = "oops"
		_put(path, JSON.stringify(save))
		_load()
		_check(progress.coins == 500, key + ": the rest of the newer save is used")
		_check(progress.load_news == progress.NEWS_REPAIRED, key + ": the player is told")
		_keeps_stickers(key)
		progress.save_progress()
		_check(_json(path).get(key) == good, key + ": the damaged part comes from the backup")
		_check(_aside().size() == 1, key + ": the damaged save is kept aside")
	_case("type-alone")
	var alone := _json(path)
	alone.prints = 4
	_put(path, JSON.stringify(alone))
	DirAccess.remove_absolute(path + ".bak")
	DirAccess.remove_absolute(path + ".old")
	_load()
	_check(progress.photos.size() == 1 and progress.prints.is_empty() and progress.load_news == progress.NEWS_PARTLY, "a damaged part without a backup is told, the rest stays")


## Whatever sits in a field, the load has to reach its end.
func _odd_values() -> void:
	_case("odd")
	var good := _json(path)
	for key: String in good:
		for odd: Variant in [null, true, 12, -1.5, "x", [], {}, [null, 3, "x", {}], {"a": null, "b": 1, "c": "x", "d": [], "e": {"frames": 3}}]:
			var save := good.duplicate(true)
			save[key] = odd
			_put(path, JSON.stringify(save))
			_load()
			_check(not progress._loading, "%s = %s stops the load halfway" % [key, odd])
			if key != "photos": _check(progress.photos.has("photo-harbor-game-1"), "%s = %s loses a sticker" % [key, odd])
			if key != "prints": _check(progress.prints.size() == 1, "%s = %s loses a print" % [key, odd])
	var mixed := good.duplicate(true)
	mixed.photos = {"photo-harbor-game-1": null, "photo-harbor-game-2": {"frames": 3, "acquisition_method": 4}, "photo-welcome-devil-1": {"acquisition_method": 4}}
	mixed.achievements = {"ACH_A": "yes", "ACH_B": 1, "ACH_C": true}
	_put(path, JSON.stringify(mixed))
	_load()
	_check(progress.photos.size() == 3 and not progress.photos["photo-harbor-game-2"].has("frames"), "a sticker with damaged details is still collected")
	_check(progress.achievements == {"ACH_C": true}, "only a real yes counts")


func _missing_photos() -> void:
	_case("missing-photos")
	_load()
	progress.save_progress()
	_load()
	_check(progress.photos["photo-harbor-game-1"].frames == ["C:/nowhere/a.png"] and progress.prints[0].frame == "C:/nowhere/print.png", "stickers whose picture file is gone stay, and remember where it was")


## Written at run time: the game's main script needs the autoloads to be there first.
func _half_a_photo() -> void:
	var script := GDScript.new()
	script.source_code = "extends \"res://game/main.gd\"\nvar half := false\nfunc _put_photo(file: FileAccess, bytes: PackedByteArray) -> void:\n\tfile.store_buffer(bytes.slice(0, bytes.size() / 2) if half else bytes)\n"
	_check(script.reload() == OK, "the half-full disk stands in for the photo writer")
	var writer: Node = script.new()
	var folder := root_dir.path_join("half-photo")
	DirAccess.make_dir_recursive_absolute(folder)
	var place := folder.path_join("photo.png")
	var image := Image.create(320, 180, false, Image.FORMAT_RGBA8)
	image.fill(Color("#365776"))
	_check(writer._save_bounded_photo_image(image, place), "a photo is written")
	var before := FileAccess.get_file_as_bytes(place)
	image.fill(Color("#e07a5f"))
	for y in 180: image.set_pixel((y * 37) % 320, y, Color.WHITE)
	writer.half = true
	_check(not writer._save_bounded_photo_image(image, place), "half a photo is a failed photo")
	_check(FileAccess.get_file_as_bytes(place) == before and DirAccess.get_files_at(folder).size() == 1, "the old photo is untouched and nothing is left beside it")
	writer.half = false
	_check(writer._save_bounded_photo_image(image, place) and FileAccess.get_file_as_bytes(place) != before, "trying again keeps the new photo")
	writer.free()


## The first saves knew only these fields, and day or night as a yes or no.
func _older_version() -> void:
	path = root_dir.path_join("older/progress.json")
	OS.set_environment("SNAPLAND_SAVE_PATH", path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_put(path, JSON.stringify({"version": 1, "photos": {"photo-welcome-game-1": {"devil": false}, "photo-welcome-explore-1": {"pose": 0}}, "achievements": {"ACH_GAME_001": true}, "quests": {"quest-001": 2}, "settings": {"master_volume": 0.4, "day_time": true}, "visited": {"lighthouse": true}, "intro_seen": true}))
	_load()
	_check(progress.photos.size() == 2 and progress.achievements.has("ACH_GAME_001") and progress.quests["quest-001"] == 2 and progress.intro_seen, "an early save keeps its stickers and progress")
	_check(progress.load_news.is_empty() and progress.settings.time_phase == "night" and progress.coins == 120, "and opens without a warning")
	_put(path, JSON.stringify({"version": 1, "photos": {"photo-welcome-game-1": {}}, "coins": 345, "refit": {"parts": 30, "film": 4, "owned": ["sweep"]}}))
	_load()
	_check(progress.save_progress(), "an older upgrade record saves")
	_load()
	_check(progress.coins == 345 and int(progress.refit.parts) == 30 and int(progress.refit.film) == 4 and progress.refit.owned == ["sweep"], "older upgrades survive a new save")


func _what_the_player_sees() -> void:
	_case("screen")
	_put(path, "{")
	_load()
	progress.settings.master_volume = 0.0
	var main: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for _index in 5: await process_frame
	main.show_title()
	var line := main.title_screen.get_node_or_null("SaveNews") as Label
	_check(line != null and line.text == progress.NEWS_RECOVERED and progress.load_news.is_empty(), "the title says the backup was opened")
	main._leave_title()
	_check(DirAccess.make_dir_absolute(path + ".tmp") == OK, "block the disk")
	progress.advance_quest("quest-001", 1)
	_check(main.toast.visible and main.toast.text.contains("沒有存到"), "a failed save shows at once: " + main.toast.text)
	main._show_pause()
	var again := main.overlay.find_child("PauseSaveAgainButton", true, false) as Button
	var status := main.overlay.find_child("PauseSavedStatus", true, false) as Label
	_check(again != null and status.text == "上次沒有存到", "the menu offers another try")
	if again != null:
		again.pressed.emit()
		_check(again.visible and status.text == "還是沒有存到", "a try that fails says so")
		DirAccess.remove_absolute(path + ".tmp")
		again.pressed.emit()
		_check(not again.visible and status.text == "存好了" and int(_json(path).quests["quest-001"]) == 1, "a try that works saves everything")
	DirAccess.make_dir_absolute(path + ".tmp")
	main._quit_game()
	var strip := main.ui.get_node_or_null("SaveNews") as Label
	_check(not main.quitting and strip != null and strip.is_visible_in_tree() and strip.text.contains("先不關遊戲"), "leaving waits when the save failed, and says so over the open menu")
	if failures.is_empty(): print(CHILD_LINE)
	for failure: String in failures: push_error("CASE FAILED: " + failure)
	if not failures.is_empty():
		quit(1)
		return
	main._quit_game()
	if not main.quitting:
		push_error("CASE FAILED: the second try always leaves")
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
