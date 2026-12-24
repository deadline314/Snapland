extends Node
## Photographs the title at chosen hours of the player's day.
## Arguments after `--`: `hours=6,12,18.2,21 at=7 still=0 text=1 prints=0 shift=1`.
## `at` are seconds after the title opened; `film=12` leaves after that long
## instead, for a movie, with the clock running `pace` hours a second. `real=1`
## films it in the whole game, so 繼續玩 leads into the park.
const TitleScreen := preload("res://game/ui/title_screen.gd")
const Clock := preload("res://game/ui/title_clock.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const Sheet := preload("res://game/photo/print_sheet.gd")
const PaperMotion := preload("res://game/ui/paper_motion.gd")

var options := {"hours": "6,12,18.2,21", "at": "7", "still": "0", "text": "1", "prints": "0", "shift": "1", "film": "0", "pace": "0", "real": "0"}
var _home: Control


func _ready() -> void: _run.call_deferred()


func _run() -> void:
	var out := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty():
		push_error("The title tour needs a display and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	Paper.set_text_scale(float(options.text))
	PaperMotion.set_reduced(options.still == "1")
	if options.still != "1": PaperMotion.force_motion(true)
	if options.real == "1":
		await _film_the_game()
		get_tree().quit(0)
		return
	get_viewport().disable_3d = true
	_home = Control.new()
	_home.theme = Paper.theme()
	_home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_home)
	var prints := await _prints(int(options.prints))
	for hour: String in options.hours.split(","):
		Clock.pretend = hour.to_float()
		var began := Time.get_ticks_msec()
		var title: Control = TitleScreen.new()
		_home.add_child(title)
		title.setup(options.shift == "1", 8 if options.shift == "1" else 0, prints)
		print("TITLE %s built in %d ms" % [hour, Time.get_ticks_msec() - began])
		if float(options.film) > 0.0:
			var spent := 0.0
			while spent < float(options.film):
				await get_tree().process_frame
				spent += get_process_delta_time()
				if spent > 6.0: Clock.pretend += get_process_delta_time() * float(options.pace)
			title.say_goodbye(_home)
			title.queue_free()
			await get_tree().create_timer(1.7).timeout
			continue
		var waited := 0.0
		for mark: String in options.at.split(","):
			while waited < mark.to_float():
				await get_tree().process_frame
				waited += get_process_delta_time()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("title-%s-%s.png" % [hour, mark]))
		print("FPS ", Engine.get_frames_per_second(), ", menu ends at ", title.find_child("TitleQuit", true, false).get_global_rect().end.y, " of ", title.size.y)
		title.queue_free()
		await get_tree().process_frame
	print("CAPTURED: title tour; acceptance requires image inspection")
	get_tree().quit(0)


func _film_the_game() -> void:
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for index in 8: Progress.complete_game("game-%03d" % (index + 1), false)
	var main: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	add_child(main)
	for frame in 20: await get_tree().process_frame
	for hour: String in options.hours.split(","):
		Clock.pretend = hour.to_float()
		main.show_title()
		print("FILMED from frame ", Engine.get_process_frames())
		var spent := 0.0
		while spent < float(options.film):
			await get_tree().process_frame
			spent += get_process_delta_time()
			if spent > 6.5: Clock.pretend += get_process_delta_time() * float(options.pace)
		(main.title_screen.find_child("TitleContinue", true, false) as Button).pressed.emit()
		await get_tree().create_timer(3.5).timeout
		print("FILMED to frame ", Engine.get_process_frames())


## Stickers as a player would have printed them.
func _prints(count: int) -> Array[Texture2D]:
	var made: Array[Texture2D] = []
	for index in count:
		var sheet: Control = Sheet.new()
		sheet.border = ["candy", "sky", "circus", "harbor"][index % 4]
		sheet.use({"backdrop": ["circus", "candy", "sky", "toy"][index % 4], "pose": ["cheer", "camera", "wave", "duck"][index % 4]})
		for stamp in 5: sheet.add_stamp(stamp * 3 + index, Vector2(70 + stamp * 84, 90 if stamp % 2 else 480), 110.0, 0.2)
		made.append(ImageTexture.create_from_image(await sheet.develop(self)))
	return made
