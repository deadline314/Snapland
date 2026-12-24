extends Node
## The opening as a player sees it: the first trip round (a photograph, a print, the
## park lighting up). `stills=1` photographs the moments, otherwise they are filmed.
## Progress is handed in and the walker is steered; nobody is playing.
## Arguments after `--`: `show=light stills=1 motion=reduced`.
## Prints FILM_CUT {"first", "last"} around what is worth keeping.
const MainScene := preload("res://game/main.tscn")
const FirstLoop := preload("res://game/story/first_loop.gd")
const Layout := preload("res://game/world/island_layout.gd")
const SETTLE := 16

var options := {"show": "light", "stills": "0", "motion": "full"}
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
	main.photo_park.open_shots("welcome", str(main._definition(FirstLoop.GAME).name), "game:" + FirstLoop.GAME, _shots())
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
		if options.stills == "1" and not steps.has(half) and scene._clock > (2.4 if scene._switched else 0.5):
			steps[half] = true
			await _picture("03-light-" + half)
		await get_tree().process_frame
	await _seconds(1.5)
	await _picture("04-after")
	_cut(first)


func _shots() -> Array:
	var pictures := []
	var frame := get_viewport().get_texture().get_image()
	for shot in 4: pictures.append(ImageTexture.create_from_image(frame))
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
