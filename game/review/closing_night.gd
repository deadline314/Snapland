extends "res://game/review/ending_check.gd"
const Beat = Party.Beat


func _ready() -> void:
	if not prepare(): return
	for region in Progress.ZONES:
		Progress.photos[Party.registration(region)] = {}
		if region != "welcome": Progress.visited[region] = true
	for i in range(1, 50):
		Progress.photos[Catalog.identity("game-%03d" % i).photo_id] = {}
	for fake in ["photo-harbor-devil-1", "photo-theatre-game-1", "photo-cinema-story-999"]:
		Progress.photos[fake] = {}
	await launch()
	await run_party()
	await finish("PASS: closing party eligibility, staging, controls, save, album and replay")


func run_party() -> void:
	_check(Progress.normal_count() == 59 and not Party.ready(Progress), "no incidental cards at 59")
	_check(Party.invitation(Progress).contains("1 張"), "missing card guidance")
	main._show_island_map()
	await _settle()
	var pin: Button = main.overlay.find_child("PinClosingParty", true, false)
	_check(is_instance_valid(pin) and pin.is_visible_in_tree(), "map pin")
	if pin == null: return
	await _snap("map")
	pin.pressed.emit()
	await _settle()
	_check(main.postcard_guide.tracker.visible, "follow the invitation")
	if not await approach(Party.POINT): return
	_check(main.postcard_guide.pinned.is_empty(), "arrived")
	await _snap("tripod")
	var sample := await picture()
	_key(KEY_E)
	await _settle()
	_check(main.modal_kind == "party_invitation", "59 cannot enter")
	await _snap("invitation")
	main._close()
	Progress.photos[Catalog.identity("game-050").photo_id] = {}
	Progress.visited.erase("sky")
	_check(not Party.ready(Progress) and Party.invitation(Progress).contains("雲端遊樂場"), "ten cards but one visit missing")
	_key(KEY_E)
	await _settle()
	_check(main.modal_kind == "party_invitation", "nine registered")
	await _snap("missing")
	main._close()
	Progress.visited.sky = true
	var source := Party.registration("harbor")
	var path := save_path.get_base_dir().path_join("cover.png")
	_check(main._prepare_photo_thumbnail(sample).save_png(path) == OK, "thumbnail fixture")
	Progress.photos[source] = {"frames":[path]}
	_check(Party.ready(Progress) and Progress.normal_count() == 60, "qualified")
	_check(not Party.validate(Progress, {"seat": -1, "print":source}) and not Party.validate(Progress, {"seat":0, "print":"photo-theatre-game-1"}), "malformed choices")
	Progress.save_progress()
	await _settle()
	_key(KEY_E)
	await _settle()
	_check(main.modal_kind == "party" and main.world.blocked, "start from actual camera")
	if main.modal_kind != "party": return
	check_layout(main.ensemble_panel)
	_key(KEY_X)
	_check(main.ensemble_panel.story.beat == Beat.PRINT, "skip to operation")
	_key(KEY_ESCAPE)
	await _settle()
	_check(main.modal_kind == "" and not main.world.blocked and not Progress.photos.has(Party.ID), "cancel cleanly")
	_key(KEY_E)
	await _settle()
	var owner = main.ensemble_panel
	if not is_instance_valid(owner):
		_check(false, "return after cancel")
		return
	var stage = owner.stage
	_check(stage.crew != null and stage.props != null and stage.art != null, "new art")
	for role: String in stage.visitors:
		_check(stage.visitors[role] != null, "live costume and pose " + role)
	_check(owner.story.prints.size() == 60 and owner.story.source_id() == source, "first developed photo")
	await _snap("invite")
	_pad(JOY_BUTTON_A)
	await _settle()
	_check(owner.story.beat == Beat.PRINT and stage.actual_photo, "pad and saved thumbnail")
	check_layout(owner)
	await _snap("print")
	_key(KEY_DOWN)
	_check(owner.story.region() == "candy" and not stage.actual_photo and stage.print_texture != null, "district jump and fallback")
	await _snap("legacy")
	_key(KEY_UP)
	_check(owner.story.source_id() == source and stage.actual_photo, "back to cover")
	_key(KEY_SPACE)
	_check(owner.story.beat == Beat.CAKE, "change cake seat")
	_key(KEY_LEFT)
	_check(owner.story.seat == 0, "left seat")
	_click(stage.get_global_rect().position + stage.size * Vector2(0.74,0.8))
	_check(owner.story.seat == 2, "point to right seat")
	check_layout(owner)
	await _snap("cake")
	_click(owner.accept.get_global_rect().get_center())
	_check(owner.story.beat == Beat.COUNT, "click confirm")
	check_layout(owner)
	await _snap("count")
	_key(KEY_SPACE)
	check_layout(owner)
	await _snap("call")
	_key(KEY_SPACE)
	_check(owner.story.beat == Beat.JOIN and (stage._arrival == 1.0) == small, "actor enters unless motion reduced")
	check_layout(owner)
	await _snap("join")
	for i in 120:
		if not stage.is_processing(): break
		await get_tree().process_frame
	_key(KEY_SPACE)
	_check(owner.story.beat == Beat.SHUTTER and not stage.is_processing(), "stage ready")
	check_layout(owner)
	await _snap("shutter")
	if owner.story.beat != Beat.SHUTTER: return
	_key(KEY_P)
	if native:
		_key(KEY_ESCAPE)
		_check(owner.busy and main.modal_kind == "party", "no racing cancel during exposure")
	else:
		_check(owner.retrying and not Progress.photos.has(Party.ID), "no renderer, no fake photo")
		confirm_rollback(Party.ID, sample)
		_check(main._save_region_story_photo("welcome", Party.ID, sample), "isolated test image after retry")
		_key(KEY_P)
	await _settle()
	_check(owner.story.beat == Beat.SIGNED and Progress.photos.has(Party.ID), "souvenir saved")
	if not Progress.photos.has(Party.ID): return
	check_layout(owner)
	await _snap("signed")
	_pad(JOY_BUTTON_X)
	_check(owner.story.beat == Beat.END, "skip to tomorrow")
	check_layout(owner)
	await _snap("end")
	_pad(JOY_BUTTON_A)
	await _settle()
	_check(main.modal_kind == "" and not main.world.blocked, "continue park")
	Progress.load_progress()
	var photo: Dictionary = Progress.photos.get(Party.ID, {}).duplicate(true)
	_check(photo.get("print") == source and photo.get("seat") == 2 and Progress.normal_count() == 60, "reload choice and count")
	if not photo.has("original_frames"): return
	var original := FileAccess.get_sha256(photo.original_frames[0])
	_check(not original.is_empty(), "original retained")
	main._show_album()
	await _settle()
	var tab: Button = main.overlay.find_child("AlbumTab_time", true, false)
	if tab: tab.pressed.emit()
	await _settle()
	var card: Button = main.overlay.find_child("AlbumPhoto_" + Party.ID, true, false)
	_check(card != null and card.tooltip_text == "查看原圖", "album entry")
	if card:
		card.pressed.emit()
		await _snap("album")
	main._close()
	await _settle()
	_key(KEY_E)
	await _settle()
	if is_instance_valid(main.ensemble_panel):
		var repeat = main.ensemble_panel
		_check(repeat.story.old_print and repeat.story.seat == 2 and repeat.story.source_id() == source, "hear the same story")
		for i in 7:
			if repeat.story.beat in [Beat.PRINT, Beat.CAKE]: _key(KEY_RIGHT)
			_key(KEY_SPACE)
		_check(repeat.story.beat == Beat.SIGNED and Progress.photos[Party.ID] == photo and FileAccess.get_sha256(photo.original_frames[0]) == original, "replay preserves first print")
		_key(KEY_ESCAPE)
	else: _check(false, "replay from camera")
	await _settle()
	_check(main.modal_kind == "" and Progress.normal_count() == 60 and not main._travel_to_region("theatre"), "gate still 180")
