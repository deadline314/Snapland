extends Node
## Native pictures of the way into a fight and back. Arguments after `--`:
##   encounter=road_2  region=welcome  opening=sneak  every=4  frames=110  quality=high  bench=1

const MAIN_SCENE := preload("res://game/main.tscn")
const Bot = preload("res://game/combat/combat_bot.gd")
var options: Dictionary = {}
var folder := ""


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		var pair := word.split("=")
		if pair.size() == 2: options[pair[0]] = pair[1]
	folder = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	_run.call_deferred()


func _frames(count: int) -> void:
	for index in range(count): await get_tree().process_frame


func _save(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, label])


func _run() -> void:
	var progress: Node = get_tree().root.get_node("Progress")
	progress.reset_progress()
	progress.intro_seen = true
	progress.prologue_seen = true
	progress.settings.graphics_quality = str(options.get("quality", "high"))
	if options.has("parts"):
		progress.refit.parts = int(options.parts)
		progress.refit.film = int(options.parts)
	progress.save_progress()
	var main: Node = MAIN_SCENE.instantiate()
	add_child(main)
	await _frames(40)
	var world: Node3D = main.world
	world.place_player(Vector3(float(options.get("x", "3")), 0.2, float(options.get("z", "-54"))))
	await _frames(50)
	var made: bool = false
	var spot: Vector3 = world.player.global_position + Vector3(3.2, 0, 0.4)
	main.patrols.add_patrol(str(options.get("encounter", "road_2")), spot, Vector2.LEFT)
	made = true
	await _frames(20)
	await _save("a_patrol")
	print("PATROL ", made)
	var bots := {}
	main.encounters.autopilot = func(model: Object) -> void:
		if not bots.has(model): bots[model] = Bot.new(model, 0.9, 1)
		bots[model].act()
	main.encounters.begin(str(options.get("encounter", "road_2")), str(options.get("opening", "")), spot)
	var every := int(options.get("every", "4"))
	for index in range(int(options.get("frames", "110"))):
		await get_tree().process_frame
		if index % every == 0: await _save("b_%04d" % index)
	for index in range(5000):
		if is_instance_valid(main.encounters.results): break
		await get_tree().process_frame
	await _frames(75)
	await _save("c_result")
	if is_instance_valid(main.encounters.results): main.encounters.results.leave.emit()
	for index in range(5):
		await _frames(6)
		await _save("d_%d" % index)
	main.audio.shutdown()
	await _frames(4)
	get_tree().quit()
