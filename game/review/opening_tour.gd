extends Node
## The opening as a player sees it: the first trip round (a photograph, a print, the
## park lighting up) and the features that open after it one by one. `stills=1`
## photographs the moments, otherwise they are filmed. Progress is handed in, the
## walker is steered; nobody is playing.
## Arguments after `--`: `show=game,light,news,menus stills=1 motion=reduced text=1.25`.
## Prints FILM_CUT {"first", "last"} around what is worth keeping.
const MainScene := preload("res://game/main.tscn")
const FirstLoop := preload("res://game/story/first_loop.gd")
const Unlocks := preload("res://game/core/feature_unlocks.gd")
const Layout := preload("res://game/world/island_layout.gd")
const SETTLE := 16

var options := {"show": "light", "stills": "0", "motion": "full", "text": "1.0"}
var main: Node
var world: Node3D
var out := ""
var count := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		_fail("The opening tour needs a display, an isolated save and SNAPLAND_CAPTURE_DIR")
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() != 2 or not options.has(pair[0]):
			_fail("Unknown argument '%s'; the opening tour knows %s" % [argument, ", ".join(options.keys())])
			return
		options[pair[0]] = pair[1]
	for part: String in str(options.show).split(",", false):
		if not has_method("_show_" + part):
			_fail("There is no part called '%s'" % part)
			return
		await call("_show_" + part)
		main.queue_free()
		await _frames(2)
	print("CAPTURED: opening tour, %d pictures; acceptance requires image inspection" % count)
	get_tree().quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	get_tree().quit(1)


## The real park, right after the report.
func _open_park() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for setting: String in ["roaming_thief", "island_events", "fullscreen"]: Progress.settings[setting] = false
	Progress.settings["reduced_motion"] = options.motion == "reduced"
	Progress.settings["ui_scale"] = float(options.text)
	Progress.grant_photo("photo-welcome-story-1")
	for lesson: String in ["move", "interact", "skip", "map"]: Progress.mark_lesson_seen(lesson)
	main = MainScene.instantiate()
	add_child(main)
	await _frames(4)
	main._leave_title()
	world = main.world


func _stand(at: Vector3) -> void:
	world.place_player(at)
	world.ride_host.ensure(at)
	world.settle_avatar()
	world.district_host.track(at, 1.0)
	await _frames(SETTLE)


## Playing, winning, printing, and what it does to the park.
func _show_light() -> void:
	await _open_park()
	var stall: Vector3 = Layout.GAME_ENTRIES[2].position
	await _stand(Vector3(-8.0, 0.3, 1.5))
	await _picture("01-before")
	await _stand(stall + Vector3(1.0, 0.3, 2.0))
	Progress.complete_game(FirstLoop.GAME, false, false)
	main.photo_park.open_shots("welcome", str(main._definition(FirstLoop.GAME).name), "game:" + FirstLoop.GAME, await _shots())
	await _frames(SETTLE)
	var first := Engine.get_process_frames()
	main.photo_park.machine.press("shot1")
	await _seconds(0.8)
	await _picture("02-machine")
	main.photo_park.machine.press("stamp:0")
	await _seconds(0.8)
	main.photo_park.machine.press("print")
	await _seconds(2.6)
	main.photo_park.machine.press("close")
	var steps := {}
	while main.modal_kind == "first_light":
		var scene: Control = main.first_light
		var half := "%d-%s" % [scene.step, "on" if scene._switched else "off"]
		# The wall: close to the print, stepping back with half the lamps on, all of it.
		if scene.step == 0 and not scene._switched: half = "0-back" if scene._camera.size > 4.0 else "0-close"
		if options.stills == "1" and not steps.has(half) and scene._clock > (2.4 if scene._switched else 1.0 if scene.step == 0 else 0.5):
			steps[half] = true
			await _picture("03-light-" + half)
		await get_tree().process_frame
	await _seconds(1.5)
	await _picture("04-after")
	_cut(first)


## The note leads to the nearest game, and winning it gives the first photograph.
func _show_game() -> void:
	await _open_park()
	var stall: Vector3 = Layout.GAME_ENTRIES[2].position
	await _stand(stall + Vector3(3.6, 0.3, 6.0))
	var first := Engine.get_process_frames()
	Input.action_press("move_up")
	await _seconds(1.3)
	Input.action_release("move_up")
	await _seconds(0.7)
	await _picture("00-note")
	_cut(first)
	main._launch_game(FirstLoop.GAME, false)
	await _frames(SETTLE)
	# Past the countdown, where the water shows the beat.
	await _seconds(3.6)
	first = Engine.get_process_frames()
	await _seconds(4.0)
	await _picture("00-game")
	_cut(first)


## What opens after the first trip, each at the moment it is of use.
func _show_news() -> void:
	await _open_park()
	Progress.complete_game(FirstLoop.GAME, false, false)
	Progress.add_print(await _record())
	Progress.mark_lesson_seen(FirstLoop.DONE)
	Progress.advance_quest("quest-002", 1)
	main.photo_park.set_live(true)
	main._refresh_quest_line()
	for id: String in ["album", "tasks"]: Progress.mark_feature_seen(id)
	_hush()
	await _stand(Vector3(-21.0, 0.3, 3.4))
	await _moment("10-dorm", func() -> void:
		Progress.mark_lesson_seen(main.MET_PATROL)
		Progress.update_refit(func(ledger: Dictionary) -> bool:
			ledger.fights = 1
			ledger.film = 2
			ledger.parts = 3
			return true))
	await _stand(Vector3(3.0, 0.3, 2.0))
	Progress.grant_photo("photo-welcome-explore-1")
	main._refresh_quest_line()
	_hush()
	await _moment("11-wardrobe", func() -> void: Progress.grant_photo("photo-welcome-explore-2"))
	var pictures := await _shots()
	var first := Engine.get_process_frames()
	main._show_pause()
	await _seconds(2.6)
	await _picture("12-menu")
	_cut(first)
	main._close()
	Progress.add_print(await _record())
	main._refresh_quest_line()
	main.photo_park.open_shots("welcome", "水柱跳拍", "game:" + FirstLoop.GAME, pictures)
	await _frames(SETTLE)
	main.photo_park.machine.press("shot1")
	first = Engine.get_process_frames()
	await _seconds(2.8)
	await _picture("13-machine")
	_cut(first)
	main.photo_park.machine.press("close")
	await _frames(4)
	_hush()
	await _moment("14-time", func() -> void: Progress.note_ride("pier_coaster", {"pasted": true, "guest": true}))
	main._select_time_phase("night")
	first = Engine.get_process_frames()
	await _seconds(2.2)
	await _picture("15-night")
	_cut(first)
	main._select_time_phase("noon")
	_hush()
	await _moment("16-ticket", func() -> void: Progress.mark_lesson_seen("ticket-six"))
	first = Engine.get_process_frames()
	main._show_ticket()
	await _seconds(2.4)
	await _picture("17-ticket")
	_cut(first)


## Something is done, and its news comes up over the walk.
func _moment(title: String, act: Callable) -> void:
	var first := Engine.get_process_frames()
	await _seconds(0.5)
	act.call()
	main._refresh_quest_line()
	await _seconds(3.4)
	await _picture(title)
	_cut(first)


## The same menu right after the report, about ten minutes in, and later on.
func _show_menus() -> void:
	await _open_park()
	await _stand(Vector3(3.0, 0.3, 2.0))
	main._refresh_quest_line()
	await _menu("20-menu-start")
	Progress.complete_game(FirstLoop.GAME, false, false)
	Progress.add_print(await _record())
	Progress.mark_lesson_seen(FirstLoop.DONE)
	Progress.advance_quest("quest-002", 1)
	for number: int in [1, 2]: Progress.grant_photo("photo-welcome-explore-%d" % number)
	main._refresh_quest_line()
	for id: String in ["album", "tasks"]: Progress.mark_feature_seen(id)
	await _menu("21-menu-middle")
	for number: int in [5, 6, 7, 8, 9, 10, 11, 12]: Progress.complete_game("game-%03d" % number, false, false)
	for id: String in ["pier_coaster", "pier_swing"]: Progress.note_ride(id, {"pasted": true, "guest": true})
	Progress.mark_lesson_seen("ticket-six")
	main._refresh_quest_line()
	for row: Dictionary in Unlocks.rows(): Progress.mark_feature_seen(str(row.id))
	await _menu("22-menu-later")


func _menu(title: String) -> void:
	main._show_pause()
	await _seconds(0.9)
	await _picture(title)
	main._close()
	await _frames(3)


func _record() -> Dictionary:
	var path := OS.get_environment("SNAPLAND_SAVE_PATH").get_base_dir().path_join("print.webp")
	main.hud.hide()
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(path)
	main.hud.show()
	return {"frame": path, "zone": "welcome", "title": "水柱跳拍", "source": "game:" + FirstLoop.GAME}


## What earlier steps had to say is not part of this picture.
func _hush() -> void:
	main.toast.visible = false
	main._news.clear()


## Four pictures of the walk itself, without what is written over it.
func _shots() -> Array:
	var pictures := []
	main.hud.hide()
	await _frames(2)
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	for shot in 4: pictures.append(ImageTexture.create_from_image(frame))
	main.hud.show()
	return pictures


func _picture(title: String) -> void:
	print("AT %s %.0f s, frame %d" % [title, Time.get_ticks_msec() / 1000.0, Engine.get_process_frames()])
	if options.stills != "1": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(title + ".png"))
	count += 1


func _seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(many: int) -> void:
	for frame in many: await get_tree().process_frame


func _cut(first: int) -> void:
	print("FILM_CUT ", JSON.stringify({"first": first, "last": Engine.get_process_frames() - 1}))
