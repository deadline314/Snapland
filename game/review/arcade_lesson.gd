extends Node
## Run with tools/run_native_capture.py and SNAPLAND_LESSON_MODE set to a
## delivered arcade mode. Reuse the rule test controls for repeatable frames.
const Catalog = preload("res://game/core/game_catalog.gd")


func _ready() -> void:
	var mode := OS.get_environment("SNAPLAND_LESSON_MODE")
	var dest := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var row := Catalog.find(mode)
	if dest.is_empty() or row.get("mode") != mode or not row.get("arcade", false):
		push_error("Expected an arcade mode and a capture directory.")
		get_tree().quit(1)
		return
	var script := load("res://game/tests/test_%s.gd" % mode) as Script
	var game = load("res://game/minigames/arcade/%s_driver.gd" % mode).new()
	game.round_seed = int(OS.get_environment("SNAPLAND_LESSON_SEED"))
	game.reset(false, "day")
	var view: Control = game.create_view()
	add_child(view)
	for step in [1, 2, 3]:
		game.reset(false, "day")
		var pilot = script.Pilot.new()
		var ready := false
		for frame in 4500:
			if game.stage == "play":
				if step == 2:
					pilot.miss(game)
				else:
					pilot.play(game)
			game.step(1.0 / 60)
			game.consume_notes()
			if game.stage == "play" and pilot.capture(game, step):
				ready = true
				break
			if game.stage == "done":
				break
		if not ready:
			push_error("No lesson frame for %s step %d" % [mode, step])
			get_tree().quit(1)
			return
		game.present("play", step == 3)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		var path := dest.path_join("%s-step-%02d.png" % [row.id, step])
		if image.get_size() != Vector2i(1280, 720) or image.save_png(path) != OK:
			push_error("Invalid native frame " + path)
			get_tree().quit(1)
			return
		print("Saved ", path, " at ", game.play_time)
	get_tree().quit()
