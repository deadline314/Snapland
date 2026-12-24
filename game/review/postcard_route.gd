extends Node
## Integration over the live island. Prior material is supplied by a fixture.
## Native runs develop real images. A headless run must expose a retry instead.
const Main = preload("res://game/main.tscn")
const Films = preload("res://game/story/cutscene_book.gd")
const Stops = preload("res://game/story/postcard_stops.gd")
const Guard = preload("res://game/core/test_save_guard.gd")
const Routes = preload("res://game/core/region_routes.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
var target := ""
var errors: Array[String] = []
var native := false
var main: Node
var small := false


func _ready() -> void:
	# Arrival films (MAIN-127) stay out: this walks on by itself.
	Films.use({"none": {}})
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		push_error("Isolated save required")
		get_tree().quit(2)
		return
	native = DisplayServer.get_name() != "headless"
	small = OS.get_environment("SNAPLAND_REVIEW_SMALL") == "1"
	target = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var extent := Vector2i(800, 600) if small else Vector2i(1280, 720)
	get_window().content_scale_size = extent
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	get_window().size = extent
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.fullscreen = false
	Progress.settings.reduced_motion = true
	Progress.settings.ui_scale = 1.25 if small else 1.0
	for region in Progress.ZONES:
		Progress.arrival_stamps[region] = true
		for game in Catalog.definitions(region):
			Progress.photos[Catalog.identity(game.id).photo_id] = {}
		for suffix in ["explore-1", "explore-2", "explore-3", "story-1", "quest-1", "quest-2"]:
			var id := "photo-%s-%s" % [region, suffix]
			if Stops.lookup(id).is_empty():
				Progress.photos[id] = {}
				if suffix == "story-1":
					Progress.visited[region] = true
	_check(Progress.normal_count() == 133, "133 pre-existing sources")
	Progress.save_progress()
	main = Main.instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _settle()
	for region in Progress.ZONES:
		if region == "welcome":
			continue
		if not await _travel(region):
			break
		for stop in Stops.for_region(region):
			if not await _at_landmark(stop):
				continue
			await _perform(stop)
		print("Review district ", region, " normal ", Progress.normal_count_for_zone(region), " total ", Progress.normal_count())
		if native:
			_check(Progress.normal_count_for_zone(region) == 18, "complete " + region)
		if small and region == "candy":
			break
	if native and not small:
		Progress.load_progress()
		_check(Progress.normal_count() == 180, "reload all 180 receipts")
		for region in Progress.ZONES:
			_check(Progress.visited.has(region), region + " kept its visit")
		if Progress.normal_count() == 180 and await _travel("theatre"):
			main.region_world().pass_through(true)
			await _settle()
			_check(main.premiere_stub.visible and Progress.normal_count() == 180, "theatre entrance leaves cards intact")
			await _snap("premiere")
	if not native:
		_check(Progress.normal_count() == 133 and not main._travel_to_region("theatre"), "no synthetic frame, no gate bypass")
	var streams := Release.capture(main.audio)
	main.queue_free()
	await _settle()
	_check(await Release.wait_for_release(get_tree(), streams), "free audio players")
	for issue in errors:
		push_error(issue)
	if errors.is_empty():
		print("PASS: postcard route at permanent landmarks, navigation and shutter lifecycle")
	get_tree().quit(int(not errors.is_empty()))


func _travel(region: String) -> bool:
	var ok: bool = main._travel_to_region(region)
	_check(ok, "admission " + region)
	if not ok:
		return false
	for i in 600:
		await get_tree().process_frame
		if not main.changing_region and not main._transition_busy():
			break
	await _settle()
	_check(main.world_region == region, "travel " + region)
	return main.world_region == region


func _at_landmark(stop: Dictionary) -> bool:
	var point: Dictionary = main.world._point_by_id(stop.anchor)
	if point.is_empty():
		_check(false, "missing anchor " + stop.anchor)
		return false
	if stop.id == "photo-harbor-explore-1":
		main._show_album()
		await _settle()
		var tile := await _find_card(stop.id)
		_check(tile != null, "entry for undiscovered harbor photo")
		if tile:
			tile.pressed.emit()
			await _settle()
			_check(main.modal_kind == "" and main.postcard_guide.tracker.visible, "missing entry pins local directions")
		else:
			main._close()
	main.world.place_player(point.position)
	main.world.settle_avatar()
	for i in 5:
		await get_tree().physics_frame
	await get_tree().process_frame
	if main.world.nearest.get("id") != stop.anchor or not main.postcard_guide.action.is_visible_in_tree():
		_check(false, "not reachable %s / %s at %s, nearest %s region %s" % [stop.id, stop.anchor, point.position, main.world.nearest.get("id"), main.world_region])
		return false
	_check(main.context_action.visible and not main.context_action.get_global_rect().intersects(main.postcard_guide.action.get_global_rect()), "primary and extra actions stay apart " + stop.id)
	if stop.id == "photo-harbor-explore-1":
		await _snap("landmark")
		_key(KEY_R)
		await _settle()
		_key(KEY_ESCAPE)
		await _settle()
		_check(main.modal_kind == "" and not Progress.photos.has(stop.id), "cancel is free")
	if stop.id == "photo-cinema-quest-2" and native:
		_check(Progress.normal_count() == 179 and not main._travel_to_region("theatre"), "179 cannot enter")
	if stop.kind == "quest":
		_pad(JOY_BUTTON_X)
	elif stop.kind == "story":
		main.postcard_guide.action.pressed.emit()
	else:
		_key(KEY_R)
	await _settle()
	_check(main.modal_kind == "postcard", "open from " + stop.anchor)
	return main.modal_kind == "postcard"


func _perform(stop: Dictionary) -> void:
	var before: int = Progress.normal_count()
	var owner = main.postcard_panel
	var take = owner.take
	var region: String = main.world_region
	_check(owner.stage.props != null and owner.stage.backdrop != null and owner.stage.visitor != null, "current art " + stop.id)
	if stop.kind == "story":
		_check(owner.stage.host != null and owner.stage.cameo != null, "live host and clue " + stop.id)
	if stop.id in ["photo-harbor-story-1", "photo-harbor-quest-2", "photo-hotel-explore-3", "photo-cinema-explore-3"]:
		await _snap(stop.id)
	for turn in 32:
		if take.done():
			break
		var beat: Dictionary = take.current()
		var choice := 0
		match take.mode():
			"pick": choice = maxi(0, beat.target)
			"sequence": choice = beat.order[take.count]
			"stack": choice = 1 if take.count < 2 else 2
			"trail":
				for direction in [KEY_RIGHT, KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_UP, KEY_RIGHT]:
					_key(direction)
				await _snap("drawing")
			"credit":
				owner._nick.text = "潮風"
			"align", "catch":
				if stop.id == "photo-harbor-quest-1" and take.mode() == "align":
					await _snap("gull")
				for i in absi(take.offset):
					_key(KEY_RIGHT if take.offset < 0 else KEY_LEFT)
		if not take.options().is_empty():
			for i in posmod(choice - take.selection, take.options().size()):
				_key(KEY_RIGHT)
		if stop.kind == "quest":
			_pad(JOY_BUTTON_A)
		else:
			_key(KEY_SPACE)
		await get_tree().process_frame
	_check(take.done(), "solved with actual input " + stop.id)
	await _settle()
	if native:
		_check(owner.developed and owner.stage.is_visible_in_tree(), "finished print visible " + stop.id)
		if stop.id in ["photo-harbor-story-1", "photo-candy-explore-1", "photo-circus-explore-1", "photo-hotel-explore-3", "photo-garden-explore-3", "photo-toy-explore-2", "photo-cinema-explore-3"]:
			await _snap(stop.id + "-print")
		if owner.developed:
			_key(KEY_SPACE)
			await _settle()
		_check(main.modal_kind == "" and Progress.photos.has(stop.id) and Progress.normal_count() == before + 1, "one frame and one receipt " + stop.id)
		if Progress.photos.has(stop.id):
			var photo: Dictionary = Progress.photos[stop.id]
			_check(photo.get("frames", []).size() == 1 and photo.get("original_frames", []).size() == 1, "bounded original and thumbnail " + stop.id)
			if stop.id == "photo-harbor-explore-1":
				main._show_album()
				await _settle()
				var tile := await _find_card(stop.id)
				_check(tile != null and tile.tooltip_text == "查看原圖", "new card in album")
				await _snap("album")
				if tile != null:
					tile.pressed.emit()
					await _snap("saved")
				main._close()
				await _settle()
				var original: Dictionary = photo.duplicate(true)
				_key(KEY_R)
				await _settle()
				if is_instance_valid(main.postcard_panel):
					for j in 4:
						main.postcard_panel.confirm()
					await _settle()
					_check(main.postcard_panel.developed, "repeat develops a new preview")
					_key(KEY_ESCAPE)
					await _settle()
				_check(Progress.photos[stop.id] == original and Progress.normal_count() == before + 1, "repeat preserves card and original")
	else:
		_check(main.modal_kind == "postcard" and not owner.busy and not take.tip.is_empty() and not Progress.photos.has(stop.id), "retry without renderer " + stop.id)
	if main.modal_kind == "postcard":
		main._close()
		await _settle()
	_check(main.world_region == region and not main.world.blocked, "give control back in " + region)


func _find_card(id: String) -> Button:
	var selector: OptionButton = main.overlay.find_child("AlbumRegionSelector", true, false)
	if selector == null:
		return null
	var book = selector.get_parent().get_parent()
	for i in 10:
		var button: Button = book.find_child("AlbumPhoto_" + id, true, false)
		if button != null and button.is_visible_in_tree():
			return button
		book._change_page(1)
		await _settle()
	return null


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event)


func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		get_viewport().push_input(event)


func _check(value: bool, message: String) -> void:
	if not value:
		errors.append(message)
		print("Review failure ", message)


func _settle() -> void:
	for i in 5:
		await get_tree().process_frame


func _snap(key: String) -> void:
	if not native or target.is_empty():
		return
	await _settle()
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	_check(picture.save_png(target.path_join(key + ".png")) == OK, key + " capture")
