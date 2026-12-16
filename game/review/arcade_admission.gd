extends Node
## Seeds where a single unrelated action or a single tap across multiple
## respawns used to pay a medal. Exercise the real input router and clock.
const Guard = preload("res://game/core/test_save_guard.gd")
const Base = preload("res://game/minigames/arcade/arcade_driver.gd")
const CASES := {
	"tightrope":35, "top_sumo":5, "dice_tower":23, "box_kart":44, "leaf_boat":81, "mini_chase":270,
}
var out := ""
var failures: Array[String] = []


func _ready() -> void:
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	if DisplayServer.get_name() != "headless":
		out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
		if not out.is_absolute_path():
			get_tree().quit(2)
			return
	for mode in CASES:
		var behavior := load("res://game/minigames/arcade/%s_driver.gd" % mode) as Script
		var game: Base = behavior.new()
		game.round_seed = CASES[mode]
		for pad in [false, true]:
			game.round_scale = 0.5 if pad else 1.0
			game.reset(pad, "noon")
			var horizontal: bool = mode != "mini_chase"
			if pad and horizontal: _press(game, true, false, true)
			for tick in 40: game.step(0.1)
			if pad and horizontal: _press(game, true, false, false)
			_press(game, pad, false, true)
			_press(game, pad, false, false)
			if horizontal and game.touched: failures.append(mode + " unrelated key registered")
			for tick in 650:
				if game.stage == "done": break
				game.step(0.1)
				if mode == "top_sumo" and not pad and not out.is_empty() and tick in [0, 190, 410]:
					await _capture(game, "rim-%d" % tick)
			var state := game.snapshot()
			if not state.ended or state.success or state.ordinary_eligible or state.devil or game.medal() > 0 or (horizontal and game.score != 0):
				failures.append("%s inactive play paid %d" % [mode, game.score])
			print("Review ", mode, " seed=", game.round_seed, " pad=", pad, " score=", game.score, " bronze=", game.thresholds[0])
			if not out.is_empty() and not pad and mode in ["top_sumo","leaf_boat","tightrope","box_kart"]:
				await _capture(game, mode)
			game.reset(pad, "noon")
			for tick in 30: game.step(0.1)
			if game.touched: failures.append(mode + " old inputs survived a reset")
			_press(game, pad, horizontal, true)
			game.step(0.1)
			if not game.touched: failures.append(mode + " ignored the real control")
			game.clear_input()
			if not game._held.is_empty(): failures.append(mode + " retained a paused input")
	for reason in failures: push_error(reason)
	if failures.is_empty(): print("PASS: six passive arcade seeds, keyboard, held pad, assist, half rounds and reset")
	get_tree().quit(0 if failures.is_empty() else 1)


func _press(game: Base, pad: bool, horizontal: bool, down: bool) -> void:
	if pad:
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_DPAD_LEFT if horizontal else JOY_BUTTON_A
		button.pressed = down
		game.handle_input(button, Vector2.ZERO)
	else:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_LEFT if horizontal else KEY_SPACE
		key.pressed = down
		game.handle_input(key, Vector2.ZERO)


func _capture(game: Base, mode: String) -> void:
	var view := game.create_view()
	add_child(view)
	game.present(game.stage, false)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.save_png(out.path_join(mode + ".png")) != OK: failures.append("capture " + mode)
	view.queue_free()
	await get_tree().process_frame
