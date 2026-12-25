extends Node
## Takes one photo of a round per game and holds it against the screen: nothing of
## the interface is in it, the rest is the same picture, and the screen itself does
## not change while the photo is taken. Everything stands still meanwhile, so the
## frames can be compared pixel by pixel. Arguments after `--`:
##   games=game-001,rift-harbor   seconds=5   (default: some of both families)
##   whole=game-052   lets one round run out by itself and keeps its photos too

const MAIN_SCENE := preload("res://game/main.tscn")
const Catalog = preload("res://game/core/game_catalog.gd")
const PhotoSheet = preload("res://game/ui/photo_sheet.gd")
const GAMES := "game-001,game-002,game-003,game-009,game-026,game-040,game-052,game-070"

## What each of the first twelve would say itself, to look at the words in their place.
const SAID := {"game-001": "被海膽刺到了！", "game-002": "線拉太緊了！", "game-003": "滑了一下！", "game-004": "全部卡住了！", "game-005": "帽子飛走了！", "game-006": "踩錯了！", "game-007": "水來了！", "game-008": "撞到了！", "game-009": "這是什麼影子？", "game-010": "沒拍到啦！", "game-011": "反悔了！", "game-012": "敲錯了！"}

var folder := ""
var options := {"games": GAMES, "seconds": "5"}
var failures: Array[String] = []
var costs: Array[String] = []


func _ready() -> void:
	folder = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	for word: String in OS.get_cmdline_user_args():
		var pair := word.split("=")
		if pair.size() == 2: options[pair[0]] = pair[1]
	_run.call_deferred()


func _screen() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


## Share of differing pixels inside `area` (design coordinates).
func _difference(one: Image, other: Image, area: Rect2) -> float:
	var factor := one.get_width() / 1280.0
	var box := Rect2i(Rect2(area.position * factor, area.size * factor)).intersection(Rect2i(Vector2i.ZERO, one.get_size()))
	var changed := 0
	var seen := 0
	for y in range(box.position.y, box.end.y, 2):
		for x in range(box.position.x, box.end.x, 2):
			var a := one.get_pixel(x, y)
			var b := other.get_pixel(x, y)
			seen += 1
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06: changed += 1
	return float(changed) / maxf(1.0, seen)


func _run() -> void:
	var progress: Node = get_tree().root.get_node("Progress")
	progress.reset_progress()
	progress.intro_seen = true
	progress.prologue_seen = true
	progress.save_progress()
	var main: Node = MAIN_SCENE.instantiate()
	add_child(main)
	for index in 30: await get_tree().process_frame
	for id: String in str(options.games).split(","): await _photograph(main, id)
	if str(options.get("whole", "")) != "": await _whole_round(main, str(options.whole))
	print("COST of a photo against reading the screen, ms: %s" % ", ".join(costs))
	if failures.is_empty(): print("PASS: round photos show the game without its interface (%d games)" % str(options.games).split(",").size())
	for text in failures: push_error("Round photo: " + text)
	main.audio.shutdown()
	for index in 4: await get_tree().process_frame
	get_tree().quit(0 if failures.is_empty() else 1)


func _photograph(main: Node, id: String) -> void:
	# Being there is enough to be let in.
	main.world.blocked = true
	var progress: Node = get_tree().root.get_node("Progress")
	if id.begins_with("rift-"):
		var zone := id.trim_prefix("rift-")
		for definition: Dictionary in Catalog.definitions(zone): progress.photos[str(Catalog.identity(str(definition.id)).devil_photo_id)] = {}
		main._launch_rift(zone)
	else:
		progress.current_region = Catalog.identity(id).zone
		main._launch_game(id, false)
	var session: Control = main.session
	if session == null:
		failures.append(id + " did not start")
		return
	await get_tree().create_timer(float(options.seconds)).timeout
	if main.session != session:
		failures.append(id + " ended before its photo")
		return
	session._feedback("招牌撞到外面的安全線了", session.PINK, str(SAID.get(id, "撞到了！")))
	await get_tree().process_frame
	# Hold the whole game still.
	Engine.time_scale = 0.0
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await _screen()
	var before: Image = await _screen()
	main.photo_original_frames.clear()
	main.photo_frames.clear()
	main.sampled_frame = -1
	main._sample_photo()
	var during: Image = await _screen()
	var after: Image = await _screen()
	await _cost(main, session)
	var hud: Control = session.minigame_hud
	var areas: Array[Rect2] = [hud._header.get_global_rect(), hud._status_rail.get_global_rect()]
	var hidden: Array[CanvasItem] = []
	_interface(session, hidden)
	# The words beside the player are in the photo only; for once the screen sees them too.
	for item in hidden: item.hide()
	get_viewport().canvas_cull_mask |= PhotoSheet.PHOTO_ONLY
	var bare: Image = await _screen()
	get_viewport().canvas_cull_mask &= ~PhotoSheet.PHOTO_ONLY
	for item in hidden: item.show()
	var everywhere := Rect2(0, 0, 1280, 720)
	if main.photo_original_frames.is_empty(): failures.append(id + " took no photo")
	else:
		var photo: Image = main.photo_original_frames.back()
		if photo.get_size() != before.get_size(): failures.append("%s: the photo changed size (%s)" % [id, photo.get_size()])
		if _difference(before, during, everywhere) > 0.0 or _difference(before, after, everywhere) > 0.0: failures.append(id + ": the screen changed around the photo")
		for area in areas:
			if _difference(photo, before, area) < 0.02: failures.append("%s: the interface is in the photo at %s" % [id, area])
		if _difference(photo, bare, everywhere) > 0.001: failures.append("%s: the photo is not the game without its interface (%.4f)" % [id, _difference(photo, bare, everywhere)])
		print("PHOTO %s size %s, %.1f%% of it differs from the screen" % [id, photo.get_size(), 100.0 * _difference(photo, before, everywhere)])
		if not folder.is_empty():
			photo.save_png("%s/%s-photo.png" % [folder, id])
			before.save_png("%s/%s-screen.png" % [folder, id])
	main.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 1.0
	main._cancel_game(false)
	for index in 6: await get_tree().process_frame


## A round nobody plays, with one mistake, up to its result: the four photos and the
## one of the failure, as they would be kept.
func _whole_round(main: Node, id: String) -> void:
	get_tree().root.get_node("Progress").current_region = Catalog.identity(id).zone
	main.world.blocked = true
	main._launch_game(id, false)
	var session: Control = main.session
	var spent := 0.0
	Engine.time_scale = 3.0
	while is_instance_valid(session) and main.session == session and spent < 200.0:
		await get_tree().process_frame
		spent += get_process_delta_time()
		if spent > 12.0 and is_instance_valid(session) and session.active_driver.fail_at < 0.0: session.active_driver.funny_fail("被纏住了！", false)
	Engine.time_scale = 1.0
	print("ROUND %s: %d photos, over after %.0f s" % [id, main.photo_original_frames.size(), spent])
	if main.photo_original_frames.size() != 4: failures.append("%s kept %d photos" % [id, main.photo_original_frames.size()])
	for index in main.photo_original_frames.size(): main.photo_original_frames[index].save_png("%s/%s-kept-%d.png" % [folder, id, index + 1])
	var gag := "%s/fail-%s.png" % [main._photo_directory(), id]
	if FileAccess.file_exists(gag): Image.load_from_file(gag).save_png("%s/%s-fail.png" % [folder, id])
	else: failures.append(id + " left no photo of the failure")
	await _screen()
	(await _screen()).save_png("%s/%s-result.png" % [folder, id])


## Everything that is drawn on the sheet over the picture.
func _interface(item: Node, found: Array[CanvasItem]) -> void:
	if item is CanvasItem and item.visible and item.visibility_layer == PhotoSheet.LAYER:
		found.append(item)
		return
	for child in item.get_children(true): _interface(child, found)


## Whole frames, best of five: one that reads the screen, one that takes a photo.
func _cost(main: Node, session: Control) -> void:
	var plain := INF
	var photo := INF
	for index in 5:
		await get_tree().process_frame
		var start := Time.get_ticks_usec()
		await _screen()
		plain = minf(plain, (Time.get_ticks_usec() - start) / 1000.0)
		await get_tree().process_frame
		start = Time.get_ticks_usec()
		await main.round_camera.shoot(session)
		photo = minf(photo, (Time.get_ticks_usec() - start) / 1000.0)
	costs.append("%s %.1f/%.1f" % [session.game_id, photo, plain])
