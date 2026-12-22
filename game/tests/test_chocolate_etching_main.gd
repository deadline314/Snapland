extends Node

const Route = preload("res://game/tests/test_chocolate_etching_session.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Keys = preload("res://game/tests/retake_native_route.gd")
const RulesLayout = preload("res://game/tests/native_game_rules_layout_review.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
var main: Node
var failures: Array[String] = []

func _ready() -> void:
	if not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("Chocolate Main requires an absolute isolated save")
		get_tree().quit(1)
		return
	get_tree().create_timer(85.0).timeout.connect(func(): push_error("Chocolate Main watchdog"); get_tree().quit(1))
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)

func _check_chocolate_invitation(entry: String) -> void:
	var title := main.overlay.find_child("InviteTitle", true, false) as Label
	check(main.modal_kind == "game_info" and is_instance_valid(title) and title.is_visible_in_tree()
		and title.text == "刻一把齒輪", entry + " opens the visible Chocolate Etching invitation")

func _run() -> void:
	check(Catalog.find("game-029").get("mode", "") == "chocolate_etching", "game-029 must be delivered before Chocolate Main integration can run")
	if not failures.is_empty():
		await _finish()
		return
	get_window().size = Vector2i(1280, 720)
	Progress.reset_progress()
	Progress.intro_seen = true
	preload("res://game/tests/calm_daily_picks.gd").settle(Progress)
	main = load("res://game/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames()
	check(main.definitions.size() == 12, "welcome keeps its twelve games")
	check(Catalog.identity("game-029") == {"id":"game-029", "mode":"chocolate_etching", "zone":"candy", "local_index":5, "photo_id":"photo-candy-game-5", "devil_photo_id":"photo-candy-devil-5", "achievement_id":"ACH_GAME_029"}, "fifth candy card has fixed local5 and global029 identities")
	main._practice_for_retake("game-029", true)
	check(main.session == null and not Progress.has_attempted_game("game-029"), "locked candy retake cannot bypass admission")
	if main.session != null: main._cancel_game(false)
	# Synthetic admission context only: six welcome cards and opening seen; no029 state/results/rewards seeded.
	print("SYNTHETIC ADMISSION: six welcome cards and opening seen")
	for i in range(1, 7): Progress.grant_photo("photo-welcome-game-%d" % i)
	check(main._travel_to_region("candy"), "six distinct global ordinary cards admit candy")
	await _frames()
	var admission_cards: Dictionary = Progress.photos.duplicate(true)
	Progress.photos.clear()
	check(main._can_access_game("game-029"), "saved current candy region retains legacy recovery without six cards")
	Progress.photos = admission_cards
	check(main.world._point_by_id("game-029").get("id", "") == "game-029" and main.world._point_by_id("game-028").get("id", "") == "game-028" and main.world._point_by_id("game-027").get("id", "") == "game-027" and main.world._point_by_id("game-026").get("id", "") == "game-026" and main.world._point_by_id("game-025").get("id", "") == "game-025", "factory preserves all four previous physical entrances and adds the fifth")
	var candy: Node3D = main.region_world("candy")
	candy.place_player(Vector3(10.5, candy.GROUND_Y, -0.8))
	for i in 3: await get_tree().physics_frame
	check(main.world.nearest.get("id", "") == "game-029", "actual factory footing selects the physical fifth entrance")
	await Keys.key(get_viewport(), KEY_E)
	_check_chocolate_invitation("actual E at the physical station")
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().content_scale_size = Vector2i(800, 600)
	get_window().size = Vector2i(800, 600)
	Progress.settings["ui_scale"] = 1.25
	Progress.settings["reduced_motion"] = true
	Paper.set_text_scale(1.25)
	var rules := main.overlay.find_child("InviteRules", true, false) as Button
	check(is_instance_valid(rules) and rules.is_visible_in_tree() and not rules.disabled, "physical invitation offers its visible rules button")
	if is_instance_valid(rules): await Keys.activate(rules)
	await _frames()
	check(get_viewport().get_visible_rect().size == Vector2(800, 600), "rules use the actual800x600 viewport")
	var pager: Control = main.overlay.find_child("GameRulesExtraDetails", true, false)
	check(pager != null and int(pager.get_meta("page_count")) == 5, "all five actual rules pages exist")
	if pager != null:
		for page in int(pager.get_meta("page_count")):
			await _frames()
			var overflow := RulesLayout.inspect_layout(main)
			print("CHOCOLATE rules viewport=800x600 scale=1.25 page=%d overflow=%s bounds=%s" % [page + 1, overflow, JSON.stringify(RulesLayout.metrics(main))])
			check(overflow.is_empty(), "complete rules text and actions fit actual800 large page%d: %s" % [page + 1, overflow])
			if page < int(pager.get_meta("page_count")) - 1:
				main.overlay.find_child("GameRulesExtraDetailsNext", true, false).pressed.emit()
	main._show_game_rules("game-029")
	check(_text(main.overlay).contains("糖果工廠"), "rules name the candy region")
	var rules_next: Button = main.overlay.find_child("GameRulesExtraDetailsNext", true, false)
	check(rules_next != null, "rules expose paging to the actual-participation rule")
	if rules_next != null:
		var rules_pager: Control=main.overlay.find_child("GameRulesExtraDetails",true,false)
		for page in int(rules_pager.get_meta("page_count")):
			if main.overlay.find_child("RulesNote1",true,false)!=null: break
			rules_next.pressed.emit()
	check(_text(main.overlay).contains("參與操作") and _text(main.overlay).contains("未操作"), "rules require actual participation and explain idle exclusion")
	main._close()
	get_window().size = Vector2i(1280, 720)
	Paper.set_text_scale(1.0)
	Progress.settings["ui_scale"] = 1.0
	main._show_map()
	var games_button = main.overlay.find_child("RegionGamesButton", true, false)
	check(games_button is Button, "factory map exposes regional game entry page")
	if games_button != null: games_button.pressed.emit()
	var action = main.overlay.find_child("HarborGamegame-029", true, false)
	check(action is Button, "factory map offers delivered Chocolate Etching")
	if action != null:
		action.grab_focus()
		check(action.has_focus(), "regional map action is keyboard focusable")
		await Keys.activate(action)
	_check_chocolate_invitation("focused map action")
	var start := main.overlay.find_child("InviteStart", true, false) as Button
	check(is_instance_valid(start) and start.is_visible_in_tree() and not start.disabled, "map invitation offers its visible start button")
	if is_instance_valid(start): await Keys.activate(start)
	await _frames()
	check(is_instance_valid(main.tutorial_panel) and main.tutorial_target == "game-029", "first entry opens Chocolate Etching lesson")
	main._tutorial_start("game-029")
	await _frames()
	check(Progress.has_seen_tutorial("game-029") and main.session != null, "lesson saves and launches029")
	if main.session == null:
		await _finish()
		return
	main.session.set_process(false)
	Route.advance(main.session, 241.0)
	check(main.session == null and not Progress.photos.has("photo-candy-game-5"), "idle timeout awards no card")
	var initial_coins: int = Progress.coins
	main._launch_game("game-029", false)
	main.session.set_process(false)
	Route.cut_line(main.session)
	Route.advance(main.session, 241.0)
	check(main.session == null and Progress.normal_count_for_zone("candy") == 1 and Progress.devil_count("candy") == 0, "participated timeout earns only candy ordinary")
	check(_text(main.overlay).contains("普通拍貼已收藏") and Progress.achievements.has("ACH_GAME_029") and Progress.coins == initial_coins + 40 and Progress.wardrobe_rewarded_games.count("game-029") == 1, "result, achievement and single40-coin receipt reflect ordinary")
	var coins: int = Progress.coins
	var ordinary: Dictionary = Progress.photos.get("photo-candy-game-5", {}).duplicate(true)
	main._launch_game("game-029", false, true)
	check(Route.solve(main.session, true), "real four-wheel practice route")
	check(main.session == null and Progress.coins == coins and not Progress.photos.has("photo-candy-devil-5"), "practice awards nothing")
	main._launch_game("game-029", false)
	check(Route.solve(main.session), "real three-wheel ordinary route")
	check(Progress.coins == coins and Progress.photos["photo-candy-game-5"] == ordinary, "repeat ordinary preserves first record and receipt")
	main._launch_game("game-029", true)
	check(Route.solve(main.session, true, "touch"), "real assisted leftover-idler route")
	check(main.session == null and Progress.devil_count("candy") == 1 and Progress.coins == coins and Progress.photos["photo-candy-devil-5"].challenge_earned and Progress.wardrobe_rewarded_games.count("game-029") == 1, "assisted devil awards once without duplicate coins")
	main._launch_game("game-029", false)
	Route.cut_line(main.session)
	main.session._leave_from_hud()
	check(main.session == null and Progress.coins == coins and Progress.normal_count_for_zone("candy") == 1 and Progress.devil_count("candy") == 1, "cancel cannot duplicate awards")
	check(not Progress.photos.has("photo-candy-game-1") and not Progress.photos.has("photo-candy-devil-1") and not Progress.photos.has("photo-harbor-game-12"), "029 never grants first candy or existing harbor cards")
	Progress._reset_memory()
	Progress.load_progress()
	check(Progress.current_region == "candy" and Progress.has_seen_tutorial("game-029") and Progress.achievements.has("ACH_GAME_029") and Progress.normal_count_for_zone("candy") == 1 and Progress.devil_count("candy") == 1 and Progress.coins == coins, "saved restart retains candy identity, tutorial, cards and receipt")
	main._show_achievements()
	await _frames()
	var stamps: GridContainer = main.overlay.find_child("MinigameStampGrid", true, false)
	check(stamps != null and stamps.get_child_count() == Catalog.definitions("candy").size() and _text(main.overlay).contains("刻一把齒輪"), "candy achievement book contains all real regional stamps")
	main._close()
	main._show_ticket()
	var available := Catalog.definitions("candy").size()
	check(_text(main.overlay).contains("%d / 12" % available) and _text(main.overlay).contains("其餘 %d 款準備中" % (12 - available)), "ticket truthfully reports current factory availability")
	var guide: Button = main.overlay.find_child("TicketAction7", true, false)
	check(guide != null, "ticket exposes factory lesson guide")
	if guide != null: guide.pressed.emit()
	await _frames()
	var lessons: GridContainer = main.overlay.find_child("CandyTutorialChoices", true, false)
	check(lessons != null and lessons.get_child_count() == Catalog.definitions("candy").size() and main.overlay.find_child("CandyTutorial_game-029", true, false) != null, "factory guide offers all delivered lessons")
	main._close()
	for devil in [false,true]: await _retake_after_reset(devil)
	await _finish()

func _retake_after_reset(devil: bool) -> void:
	var photo_id := "photo-candy-devil-5" if devil else "photo-candy-game-5"
	var other_id := "photo-candy-game-5" if devil else "photo-candy-devil-5"
	Progress.reset_progress()
	Progress.intro_seen = true
	preload("res://game/tests/calm_daily_picks.gd").settle(Progress)
	for i in range(1, 7): Progress.grant_photo("photo-welcome-game-%d" % i)
	main._close()
	await _frames()
	check(main._travel_to_region("candy"), "fresh retake fixture reenters candy after profile reset")
	await _frames()
	main._practice_for_retake("game-029", devil)
	check(main.session != null and main.session.practice_mode, "actual candy practice records a retake attempt")
	if main.session == null: return
	main.session._leave_from_hud()
	check(main.modal_kind == "retake" and main.retake_target == {"id":"game-029", "devil":devil}, "practice cancel restores selected candy retake")
	check(is_instance_valid(main.retake_panel), "selected %s retake mounts its capture panel" % photo_id)
	if not is_instance_valid(main.retake_panel): return
	var panel: Control = main.retake_panel
	check(panel._valid and panel._props.size() == 3 and not panel._next.disabled, "candy retake has a valid real set before image persistence")
	if not panel._valid: return
	panel._next.pressed.emit()
	panel._next.pressed.emit()
	check(panel.current_step == 2 and not panel._shutter.disabled, "candy retake reaches the enabled real shutter before fixture capture")
	if panel.current_step != 2 or panel._shutter.disabled: return
	# Synthetic image fixture verifies PNG I/O only; actual GPU capture/provenance belongs to Task4.
	print("CHOCOLATE SYNTHETIC PNG I/O after actual selected retake reaches shutter")
	var image := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	image.fill(Color.CORAL)
	image.set_pixel(10, 10, Color.BLUE)
	panel._awaiting_result = true
	var before: int = Progress.coins
	main._retake_capture(image, panel, main.retake_generation, "game-029", devil)
	var record: Dictionary = Progress.photos.get(photo_id, {}).duplicate(true)
	check(record.get("acquisition_method", "") == "retake" and not record.get("challenge_earned", true) and not Progress.photos.has(other_id), "selected retake grants only the requested card with honest provenance")
	check(record.get("frames", []).size() == 1 and record.get("original_frames", []).size() == 1 and Progress.coins == before + 40 and Progress.achievements.has("ACH_GAME_029"), "retake saves thumbnail/original and global029 first-card receipt")
	if record.get("original_frames", []).is_empty(): return
	var original_path := str(record.original_frames[0])
	var original := Image.load_from_file(original_path)
	check(original != null and original.get_size() == image.get_size() and original.get_data() == image.get_data(), "synthetic PNG I/O preserves full resolution and source pixels")
	var original_hash := FileAccess.get_sha256(original_path)
	main._close()
	main._show_album()
	await _frames()
	var book = _book(main.overlay)
	check(book != null and book._entries().size() == Catalog.definitions("candy").size() + 6, "candy album matches the current regional catalog")
	if book != null:
		for detail_devil in [false,true]:
			var entry: Dictionary = book._game_entry(Catalog.find("game-029"),Catalog.identity("game-029"),detail_devil)
			check(str(entry.instructions).contains("糖果工廠 · 固定遊戲亭：刻一把齒輪") and not str(entry.instructions).contains("迎賓大道"), "both candy card details name the real factory")
			if not detail_devil: check(str(entry.instructions).contains("參與操作"), "candy ordinary card details require actual participation")
		check(book._saved_texture(photo_id) != null and book._thumbnail_decode_count > 0, "candy saved card uses validated game-photo decoding")
	main._close()
	main._launch_game("game-029", devil)
	check(Route.solve(main.session, devil), "real challenge after retake earns proof")
	var earned: Dictionary = Progress.photos.get(photo_id, {})
	check((earned.get("challenge_earned", false) == devil) and earned.get("frames", []) == record.get("frames", []) and earned.get("original_frames", []) == record.get("original_frames", []) and earned.get("acquisition_method", "") == "retake" and Progress.coins == before + 40, "real challenge preserves retake originals and first provenance without new money")
	Progress._reset_memory()
	Progress.load_progress()
	check(Progress.photos.get(photo_id, {}) == earned and Progress.has_attempted_game("game-029") and Progress.wardrobe_rewarded_games.count("game-029") == 1 and FileAccess.get_sha256(original_path) == original_hash, "reload keeps retake photos byte-identical, actual proof and attempt")

func _frames() -> void:
	for i in 4: await get_tree().process_frame

func _text(node: Node) -> String:
	var result := str(node.text) if node is Label else ""
	for child in node.get_children(): result += "\n" + _text(child)
	return result

func _book(node: Node) -> Node:
	if node.get_script() == preload("res://game/ui/collection_book_panel.gd"): return node
	for child in node.get_children():
		var found := _book(child)
		if found != null: return found
	return null

func _finish() -> void:
	if is_instance_valid(main):
		main.quitting = true
		var playbacks: Array[WeakRef] = Release.capture(main.audio)
		main.audio.shutdown()
		main.queue_free()
		await _frames()
		check(await Release.wait_for_release(get_tree(), playbacks), "audio backend releases stopped playbacks before exit")
	for message in failures: push_error(message)
	print("PASS: chocolate Main factory entrance, three-wheel and leftover idler results, fixed rewards, selected PNG I/O and reload" if failures.is_empty() else "FAIL: chocolate Main")
	get_tree().quit(0 if failures.is_empty() else 1)
