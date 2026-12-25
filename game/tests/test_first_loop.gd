extends Node
## The first trip round what the game is about: before the first print the rides are
## dark and the note leads from a game to the sticker machine; the print brings the
## power back on screen; it can be skipped at any point without losing anything; and
## whoever has printed before never sees any of it. Runs without a display.
const MainScene := preload("res://game/main.tscn")
const TitleClock := preload("res://game/ui/title_clock.gd")
const FirstLoop := preload("res://game/story/first_loop.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const NextStop := preload("res://game/story/next_stop.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
## The longest the reveal may keep the player from walking on.
const LONGEST := 16.0

var _failures: Array[String] = []
var _main: Node


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Set SNAPLAND_SAVE_PATH to an isolated test profile before running first loop checks.")
		get_tree().quit(1)
		return
	# The park starts at the computer's hour; a check may not depend on it.
	TitleClock.pretend = 12.0
	_run.call_deferred()


func _run() -> void:
	await _open(func() -> void: pass)
	await _check_before()
	await _check_reveal(false)
	await _leave()
	await _open(func() -> void: pass)
	await _check_reveal(true)
	await _leave()
	await _open(func() -> void: pass)
	await _check_skip_guide()
	await _leave()
	await _open(func() -> void: Progress.add_print({"frame": "user://none.webp", "zone": "welcome", "title": "舊的", "source": "studio:welcome"}))
	_check(_main.world.ride_host.live and not FirstLoop.leading(_main.first_loop_state()), "a save with a print has its power and is not led")
	await _leave()
	if _failures.is_empty():
		print("PASS: first loop, dark park to lit park by one print, reveal, skipping and earlier saves")
		get_tree().quit(0)
		return
	for failure in _failures: push_error(failure)
	get_tree().quit(1)


## The real park right after the report.
func _open(prepare: Callable) -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for setting: String in ["roaming_thief", "island_events"]: Progress.settings[setting] = false
	Progress.grant_photo(FirstLoop.REPORT)
	prepare.call()
	_main = MainScene.instantiate()
	add_child(_main)
	await _frames(12)
	_main._leave_title()
	await _frames(4)


func _leave() -> void:
	_main.quitting = true
	var voices: Array[WeakRef] = Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await _frames(3)
	_check(await Release.wait_for_release(get_tree(), voices), "release first loop audio")


func _check_before() -> void:
	var host: Node3D = _main.world.ride_host
	_check(not host.live and not _main.world.board_ride(FirstLoop.RIDE), "before the first print the rides have no power")
	_check(FirstLoop.leading(_main.first_loop_state()) and _stop() == "play", "the note leads to a game first: %s" % _stop())
	var rides_before: int = Progress.rides.size()
	_main.photo_park.activate("ride:" + FirstLoop.RIDE)
	_check(not _main.world.is_riding() and Progress.rides.size() == rides_before, "a dark ride only says why")
	_win()
	await _frames(2)
	_check(_stop() == "print", "with a photograph in hand the note leads to the sticker machine: %s" % _stop())


func _check_reveal(reduced: bool) -> void:
	Progress.settings["reduced_motion"] = reduced
	if not FirstLoop.has_picture({"photos": Progress.photos}): _win()
	await _print_one()
	var world: Node3D = _main.world
	_check(_main.modal_kind == "first_light" and is_instance_valid(_main.first_light), "the first print is followed by what it does")
	if not is_instance_valid(_main.first_light): return
	var scene: Control = _main.first_light
	scene.set_process(false)
	_check(world.blocked and not _main.hud.visible, "the walk waits while the park lights up")
	_check(not world.ride_host.live, "the ride is still dark when the view starts")
	if reduced:
		_check(scene.handle(_key()), "any key ends it")
	else:
		var told := {}
		var seconds := 0.0
		while is_instance_valid(scene) and not scene._over and seconds < LONGEST + 5.0:
			scene.advance(0.1)
			seconds += 0.1
			if not scene.words.is_empty(): told[scene.step] = scene.words
		_check(told.size() == 3 and seconds <= LONGEST, "three pictures, a line each, inside %.0f seconds: %s in %.1f" % [LONGEST, told, seconds])
		_check(str(told.get(2, "")).contains("印成拍貼"), "the last line says what the game is about")
		_check(str(told.get(2, "")).contains("%s回來了" % Homecomers.person(Homecomers.of_photo("photo-welcome-game-3")).name), "and names who is back: %s" % told.get(2, ""))
		_check(world.homecomers.figures.any(func(figure: Node3D) -> bool: return figure.id == Homecomers.of_photo("photo-welcome-game-3") and figure.position.distance_to(world.player.global_position) < 5.0), "who stands beside the player")
	await _frames(4)
	_check(world.ride_host.live and Progress.has_seen_lesson(FirstLoop.DONE), "afterwards the rides run, and it is kept")
	_check(_main.modal_kind == "" and not world.blocked and _main.hud.visible and world.camera.current, "and the walk goes on from the same view")
	_check(not FirstLoop.leading(_main.first_loop_state()), "nobody is led after that")
	_check(Progress.prints.size() == 1, "one print, kept once")
	await _print_one()
	_check(_main.modal_kind != "first_light", "a second print does not play it again")


func _check_skip_guide() -> void:
	_main._show_pause()
	await _frames(3)
	var key: Button = _main.overlay.find_child("PauseSkipGuideButton", true, false)
	_check(key != null, "the menu offers to skip while the guide leads")
	if key == null: return
	key.pressed.emit()
	await _frames(3)
	_check(_main.modal_kind == "skip_guide", "it is asked once more")
	var photos: int = Progress.photos.size()
	(_main.modal_footer.find_child("SkipGuideConfirm", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(_main.world.ride_host.live and not FirstLoop.leading(_main.first_loop_state()), "skipping gives the park its power at once")
	_check(Progress.photos.size() == photos and _main.modal_kind == "", "nothing is lost by skipping")
	Progress.load_progress()
	_check(Progress.has_seen_lesson(FirstLoop.DONE), "and it stays skipped after a restart")
	_main._show_pause()
	await _frames(3)
	_check(_main.overlay.find_child("PauseSkipGuideButton", true, false) == null, "the offer is gone afterwards")
	_main._close()


func _win() -> void:
	Progress.complete_game(FirstLoop.GAME, false, false)
	_main._refresh_quest_line()


func _print_one() -> void:
	var shot := ImageTexture.create_from_image(Image.create(64, 36, false, Image.FORMAT_RGBA8))
	_main.photo_park.open_shots("welcome", "水柱跳拍", "game:" + FirstLoop.GAME, [shot, shot, shot, shot])
	var machine: Control = _main.photo_park.machine
	machine.press("shot0")
	machine.press("print")
	await _frames(3)
	machine.press("close")
	await _frames(1)


func _stop() -> String:
	return str(NextStop.pick(_main._stop_state()).get("id", ""))


func _key() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = true
	return event


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition: _failures.append(message)
