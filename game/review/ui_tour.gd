extends Node
## Photographs every menu and overlay of the real game for a design review
## (ART-117). It opens screens through the same functions the buttons call;
## it is a picture survey, not a claim that the screens were played through.
## Arguments after `--`: `screens=pause,album text=1.25 still=1 region=harbor`.
## Writes one PNG per screen to SNAPLAND_CAPTURE_DIR.

const MainScene := preload("res://game/main.tscn")

var options := {"screens": "", "text": "1.0", "still": "0", "region": "", "night": "0"}
var main: Node
var out := ""

const ALL := ["title", "hud", "hud_busy", "coach", "dialogue", "dialogue_cast", "dialogue_player", "pause", "map", "map_go", "map_region", "album", "album_page", "viewer", "settings", "settings_play", "settings_display", "settings_controls", "settings_combat", "defeat", "victory", "combat_pause", "wardrobe", "time", "time_booth", "time_taken", "ticket", "achievements", "tasks", "quest", "controls", "controls_pad", "game_info", "game_rules", "result", "result_arcade", "marathon", "rift", "region_games", "explore", "tutorial", "session", "session_plain", "arrival", "confirm", "explore_flower", "explore_shadow", "party", "party_invitation", "finale", "postcard", "postcard_visit", "visit_photo", "retake", "retake_set", "retake_practice", "job", "job_result", "marathon_result", "region_tutorials", "strip", "invite", "fail_replay", "camera"]


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("UI tour needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.split("=", true, 1)
		if pair.size() == 2 and options.has(pair[0]): options[pair[0]] = pair[1]
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings["ui_scale"] = float(options.text)
	Progress.settings["reduced_motion"] = options.still == "1"
	Progress.settings["roaming_thief"] = false
	Progress.settings["island_events"] = false
	Progress.settings["fullscreen"] = false
	if options.night == "1": Progress.settings["time_phase"] = "night"
	Progress.coins = 340
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _frames(20)
	await _seed_photos()
	var wanted: Array = ALL if options.screens.is_empty() else Array(options.screens.split(","))
	for screen: String in wanted:
		if not has_method("_open_" + screen):
			push_error("Unknown screen: " + screen)
			continue
		await call("_open_" + screen)
		await _shoot(screen)
		_reset()
		await _frames(4)
	print("CAPTURED: ui tour, %d screens; acceptance requires image inspection" % wanted.size())
	get_tree().quit(0)


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _shoot(screen: String) -> void:
	await _frames(6)
	await get_tree().create_timer(0.75).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(screen + ".png"))


func _reset() -> void:
	main._leave_title()
	if is_instance_valid(main.session): main._cancel_game(false)
	if is_instance_valid(main.tutorial_panel): main._tutorial_close()
	if main.modal_kind == "dialogue": main._finish_dialogue()
	for attempt in 3:
		if main.modal_kind != "": main._close()
	main.toast.visible = false
	for extra in get_tree().get_nodes_in_group("ui_tour_extra"): extra.queue_free()


## Real island views stand in for the walker's own photos.
func _seed_photos() -> void:
	main.hud.hide()
	var spots := [Vector3(0, 0.3, 2), Vector3(0, 0.3, 18), Vector3(-6, 0.3, -40), Vector3(14, 0.3, 6)]
	var number := 0
	for spot: Vector3 in spots:
		main.world.place_player(spot)
		await _frames(10)
		await RenderingServer.frame_post_draw
		var original: Image = main._prepare_photo_original(get_viewport().get_texture().get_image())
		var thumbnail: Image = main._prepare_photo_thumbnail(original)
		var directory: String = main._photo_directory()
		DirAccess.make_dir_recursive_absolute(directory)
		for repeat in 2:
			number += 1
			var id := "game-%03d" % number
			var base: String = directory + "/photo-welcome-game-%d-%s" % [number, Crypto.new().generate_random_bytes(16).hex_encode()]
			var small := base + ".png"
			var large := base + "-original.png"
			if not main._save_bounded_photo_image(thumbnail, small) or not main._save_bounded_photo_image(original, large): continue
			Progress.complete_game(id, number % 3 == 0)
			Progress.attach_game_photo_frames(id, [small], number % 3 == 0, [large])
	Progress.quests["quest-001"] = 1
	main.world.place_player(Vector3(0, 0.3, 4))
	main.hud.show()
	main._refresh()
	main._hud_seen = main._collection_totals()
	await _frames(12)
	if not options.region.is_empty():
		for photo in 170: Progress.photos["photo-%s-filler-%d" % [options.region, photo]] = {}
		main.world.set_sticker_count(180)
		Progress.current_region = options.region
		main._refresh()
		await _frames(60)


func _open_title() -> void:
	if main.has_method("show_title"): main.show_title()
	await _frames(30)

func _open_hud() -> void:
	main.world.place_player(Vector3(0, 0.3, 4))
	await _frames(20)

func _open_hud_busy() -> void:
	for record: Dictionary in main.world.points:
		if str(record.get("id", "")) == "guide":
			main.world.place_player(record.position + Vector3(0, 0, 1.2))
	await _frames(20)
	main._notice("收到一張拍貼。名冊多了一個人。")

func _open_coach() -> void:
	if "coach" in main and is_instance_valid(main.coach): main.coach.teach("move", true)
	await _frames(20)

func _open_dialogue() -> void:
	main._start_dialogue([{"speaker": "票票", "text": "員工證。……這張發證日期七年前，你走錯島還是走錯年？"}], Callable())
	await get_tree().create_timer(1.6).timeout

## One picture for each kind of speaker: the cast in their moods and a few residents.
func _open_dialogue_cast() -> void:
	for row: Array in [["票票", "sharp"], ["票票", "crack"], ["小角", "idle"], ["阿浪", "idle"], ["糖姨", "idle"], ["露露", "idle"], ["幕幕", "idle"], ["幕幕", "crack"], ["秀琴", "idle"], ["阿飄", "idle"], ["金伯", "idle"]]:
		main._start_dialogue([{"speaker": row[0], "mood": row[1], "text": "你來得正好，我剛好有事想找你。"}], Callable())
		await get_tree().create_timer(1.0).timeout
		await _shoot("dialogue_%s_%s" % row)
		_reset()
		await _frames(2)

func _open_dialogue_player() -> void:
	main._start_dialogue([{"speaker": "主角", "text": "船上那個人說，這裡還缺一個值夜班的。押金可以先欠著嗎？我身上只有兩千。"}], Callable())
	await get_tree().create_timer(2.2).timeout

func _open_pause() -> void:
	main._show_pause()

func _open_map() -> void:
	main._show_map()

## A zone the player has been to, chosen: one press from being there.
func _open_map_go() -> void:
	Progress.arrival_stamps["harbor"] = true
	main._show_island_map()
	(main.overlay.find_child("MapGate_harbor", true, false) as Button).pressed.emit()

func _open_map_region() -> void:
	main._show_map()

func _open_album() -> void:
	main._show_album()

func _open_album_page() -> void:
	main._show_album("welcome")
	await _frames(4)
	for button: Button in main.overlay.find_children("*", "Button", true, false):
		if button.text.contains("小惡魔") or button.text.contains("空位"):
			button.pressed.emit()
			break

func _open_viewer() -> void:
	main._show_album()
	await _frames(6)
	for button: Button in main.overlay.find_children("*", "Button", true, false):
		if button.has_node("SavedPhotoFrame") or button.find_child("SavedPhotoFrame", true, false) != null:
			button.pressed.emit()
			break

func _open_settings() -> void:
	main._show_settings()

func _settings_tab(tab: String) -> void:
	main._show_settings()
	await _frames(3)
	(main.overlay.find_child("SettingsTab_" + tab, true, false) as Button).pressed.emit()

func _open_settings_combat() -> void:
	await _settings_tab("combat")
	(main.overlay.find_child("Key_heavy", true, false) as Button).pressed.emit()

## The card after a lost fight, on its own.
func _open_defeat() -> void:
	var card := preload("res://game/combat/combat_results.gd").new()
	card.add_to_group("ui_tour_extra")
	card.calm = true
	card.theme = preload("res://game/ui/paper_ui.gd").theme()
	main.ui.add_child(card)
	card.build({"cleared": false, "seconds": 41.6, "max_combo": 17, "hits_taken": 9, "dropped_parts": 4, "names": []}, {"parts": 0, "film": 1}, Progress.refit, "倒影大道．第三班", true, true)

## The card after a fight that was won, for the first time.
func _open_victory() -> void:
	var card := preload("res://game/combat/combat_results.gd").new()
	card.add_to_group("ui_tour_extra")
	card.calm = true
	card.theme = preload("res://game/ui/paper_ui.gd").theme()
	main.ui.add_child(card)
	card.build({"cleared": true, "rank": "A", "seconds": 38.2, "max_combo": 26, "hits_taken": 1, "names": []}, {"parts": 6, "film": 2, "first": true}, Progress.refit, "倒影大道．第三班", false, false)

func _open_combat_pause() -> void:
	var card := preload("res://game/combat/combat_pause.gd").new()
	card.add_to_group("ui_tour_extra")
	card.theme = preload("res://game/ui/paper_ui.gd").theme()
	main.ui.add_child(card)
	card.build({"name": "倒影大道．第三班"}, {"modules": []})

func _open_settings_play() -> void:
	await _settings_tab("play")

func _open_settings_display() -> void:
	await _settings_tab("display")

func _open_settings_controls() -> void:
	await _settings_tab("controls")

func _open_wardrobe() -> void:
	main._show_wardrobe()
	await get_tree().create_timer(1.5).timeout

func _open_time() -> void:
	main._show_time_panel()

## At the guide's booth the page also offers to take the picture.
func _open_time_booth() -> void:
	for point: Dictionary in main.world.points:
		if point.id == "guide": main.world.player.position = point.position + Vector3(0, 0.3, 0.3)
	await get_tree().create_timer(0.5).timeout
	main._show_time_panel()
	await get_tree().create_timer(0.5).timeout

func _open_time_taken() -> void:
	await _open_time_booth()
	main.time_panel.collect_button.pressed.emit()
	await get_tree().create_timer(3.0).timeout

func _open_ticket() -> void:
	main._show_ticket()

func _open_achievements() -> void:
	main._show_achievements()

func _open_tasks() -> void:
	main._show_tasks()

func _open_quest() -> void:
	main._show_quest("quest-001")

func _open_controls() -> void:
	main._show_controls(false)

func _open_controls_pad() -> void:
	main._show_controls(true)

func _open_game_info() -> void:
	main._show_game_info("game-001")

func _open_game_rules() -> void:
	main._show_game_rules("game-001")

func _open_result() -> void:
	main._game_finished({"game_id": "game-001", "success": true, "score": 820, "ordinary_eligible": true, "practice": false, "devil": true, "score_summary": {"rows": [{"label": "接住", "amount": 520}, {"label": "連續", "amount": 300}]}})

func _open_result_arcade() -> void:
	main._game_finished({"game_id": "game-009", "success": true, "score": 1240, "ordinary_eligible": true, "practice": false, "devil": false, "score_summary": {"arcade": true, "medal": 2, "total": 1240, "verdict": "再快兩秒就是金牌。", "rows": []}})

func _open_marathon() -> void:
	var games: Array = []
	for definition: Dictionary in main.definitions:
		if bool(definition.get("arcade", false)) and games.size() < 5: games.append(str(definition.id))
	main.marathon = {"games": games, "index": 0, "total": 0, "scores": [], "medals": [], "lines": [900, 1800, 2700]}
	main._marathon_round_finished({"success": true, "score": 640, "score_summary": {"arcade": true, "medal": 2, "total": 640}})

func _open_rift() -> void:
	main._open_rift("welcome", "迎賓大道底片層")

func _open_region_games() -> void:
	main._show_region_games()

func _open_explore() -> void:
	main._show_exploration("explore-3")

func _open_explore_flower() -> void:
	main._show_exploration("explore-1")

func _open_explore_shadow() -> void:
	main._show_exploration("explore-2")

func _open_tutorial() -> void:
	main._open_tutorial("game-001", "ticket")
	await get_tree().create_timer(1.0).timeout

func _open_session_plain() -> void:
	main._launch_game("game-003", false)
	await get_tree().create_timer(3.4).timeout

func _open_session() -> void:
	Progress.current_region = "circus"
	main._launch_game("game-049", false)
	await get_tree().create_timer(3.4).timeout

func _open_arrival() -> void:
	main.arrival_stamp.show_region("harbor")
	await get_tree().create_timer(0.3).timeout

func _open_confirm() -> void:
	main.show_title()
	await _frames(4)
	(main.title_screen.find_child("TitleNew", true, false) as Button).pressed.emit()

func _open_party() -> void:
	main._start_ensemble(main.ClosingPartyPanel.new(), "party")

func _open_party_invitation() -> void:
	main._start_party()

func _open_finale() -> void:
	main._start_ensemble(main.FinalePanel.new(), "finale")

func _open_postcard() -> void:
	main._open_postcard(main.PostcardStops.for_region("harbor")[1])

## The other kind of stop: a talk that ends in a group picture.
func _open_postcard_visit() -> void:
	for stop: Dictionary in main.PostcardStops.for_region("harbor"):
		if stop.kind == "story":
			main._open_postcard(stop)
			return

## Only the bar and the finder marks; the greeting itself needs its district.
func _open_visit_photo() -> void:
	main.hud.hide()
	main.modal_kind = "visit_photo"
	main.visit_photo_panel = main.RegionalVisitPhotoPanel.new()
	main.visit_photo_panel.photo_title = "跟阿浪合照"
	main.ui.add_child(main.visit_photo_panel)

func _open_retake() -> void:
	Progress.mark_game_attempted("game-001")
	main._request_retake("game-001", true)

func _open_retake_set() -> void:
	Progress.mark_game_attempted("game-001")
	main._request_retake("game-001", true)
	await _frames(2)
	main.retake_panel._next_step()

func _open_retake_practice() -> void:
	main._request_retake("game-011", false)

func _open_job() -> void:
	main._open_job(str(main.SideJobs.all()[0].id))

func _open_job_result() -> void:
	main._job_finished({"game_id": str(main.SideJobs.all()[0].id), "score": 860, "success": true, "score_summary": {"arcade": true, "medal": 2, "total": 860, "verdict": "老闆說你明天可以再來。", "rows": []}})

func _open_marathon_result() -> void:
	main.marathon = {"games": [], "index": 5, "total": 3100, "scores": [], "medals": [], "lines": [900, 1800, 2700]}
	main._finish_marathon()

func _open_region_tutorials() -> void:
	main._show_region_tutorial()

func _open_strip() -> void:
	main._strip_finished({"game_id": "game-009", "strip": {"kept": 14, "medal": 1}, "score_summary": {"arcade": true, "medal": 1, "total": 14, "verdict": "你一共拍成了 14 格。", "rows": []}})

func _open_invite() -> void:
	main._show_game_info("game-002")

func _open_fail_replay() -> void:
	var viewer := preload("res://game/ui/fail_replay_viewer.gd").new()
	viewer.setup("接飛盤", ImageTexture.create_from_image(get_viewport().get_texture().get_image()), {}, null, null)
	main.overlay.show()
	main._show_album()
	main.overlay.add_child(viewer)

func _open_camera() -> void:
	main._raise_camera()
	await _frames(20)
