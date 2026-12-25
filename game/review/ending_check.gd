extends Node
## Shared, isolated walk-ups for the two ending sequences. Never create
## souvenirs in a live save, and never count a headless retry as a photograph.
const Main = preload("res://game/main.tscn")
const Guard = preload("res://game/core/test_save_guard.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Party = preload("res://game/story/closing_party.gd")
const CreditsView = preload("res://game/ui/credits_view.gd")
const Roll = preload("res://game/story/credits_roll.gd")
const STEP := 0.1
var target := ""
var errors: Array[String] = []
var native := false
var main: Node
var small := false
var save_path := ""


func prepare() -> bool:
	save_path = OS.get_environment("SNAPLAND_SAVE_PATH")
	if not Guard.validate_save_path(save_path, OS.get_user_data_dir()).is_empty():
		push_error("Isolated save required")
		get_tree().quit(2)
		return false
	native = DisplayServer.get_name() != "headless"
	small = OS.get_environment("SNAPLAND_REVIEW_SMALL") == "1"
	target = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var extent := Vector2i(800, 600) if small else Vector2i(1280, 720)
	get_window().content_scale_size = extent
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	get_window().size = extent
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.fullscreen = false
	Progress.settings.island_events = false
	Progress.settings.roaming_thief = false
	Progress.settings.reduced_motion = small
	Progress.settings.ui_scale = 1.25 if small else 1.0
	Progress.owned_clothes.append("hat-flower")
	Progress.equipped.hat = "hat-flower"
	Progress.equipped.outfit = "outfit-rainvest"
	return true


func launch() -> void:
	_check(Progress.save_progress(), "seed isolated save")
	main = Main.instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _settle()


func finish(marker: String) -> void:
	var streams := Release.capture(main.audio)
	main.queue_free()
	await _settle()
	_check(await Release.wait_for_release(get_tree(), streams), "free audio players")
	for issue in errors: push_error(issue)
	if errors.is_empty(): print(marker)
	get_tree().quit(int(not errors.is_empty()))


## A few stickers of the player's own.
func print_some() -> void:
	for index in 5:
		var file := save_path.get_base_dir().path_join("sticker-%d.webp" % index)
		var image := Image.create(480, 600, false, Image.FORMAT_RGB8)
		image.fill(Color.from_hsv(index * 0.2, 0.4, 0.9))
		_check(image.save_webp(file) == OK, "sticker fixture")
		_check(Progress.add_print({"frame": file, "zone": Progress.ZONES[index], "title": "", "source": "walk:" + Progress.ZONES[index]}), "keep a sticker")


## The file of one is gone, another one is broken. Not before the ending: the title
## screen and the map complain about such files on their own.
func spoil_some() -> void:
	DirAccess.remove_absolute(save_path.get_base_dir().path_join("sticker-1.webp"))
	var broken := FileAccess.open(save_path.get_base_dir().path_join("sticker-3.webp"), FileAccess.WRITE)
	broken.store_string("this is not a picture, it only says that it is one")
	broken.close()


## The stickers, the names, and the photograph `ending` at the end of it.
func watch_credits(ending: String) -> void:
	_check(main.films.running() and main.modal_kind == "film" and main.films.player.view is CreditsView, "the credits follow the ending")
	if not main.films.running(): return
	var film: Node3D = main.films.player
	var view: CreditsView = film.view
	film.manual = true
	var roll: Roll = view.roll
	_check(roll.photo == str(Progress.photos[ending].original_frames[0]), "the photograph that was just taken")
	_check(roll.names.size() == mini(Progress.normal_count(), roll.names.size()) and roll.names.size() > 0, "somebody has come back: %d" % roll.names.size())
	for i in 12: film.advance(STEP)
	for press in 3: _key(KEY_ESCAPE)
	_check(film.running() and view.hint_text().contains("第一次"), "the first time it is seen to the end")
	hold_key(KEY_SPACE, true)
	film.advance(STEP)
	_check(view.pace > 1.0, "a held key hurries it along")
	hold_key(KEY_SPACE, false)
	film.advance(STEP)
	_check(view.pace == 1.0, "and lets it go at its own pace again")
	var most := 0
	var shot := 0
	var shown := {}
	while film.running() and not view.waiting() and view._age < roll.seconds + 30.0:
		film.advance(STEP)
		for index in roll.cards.size():
			if view._strength(index) > 0.99:
				shown[index] = true
				_check(view._shelf.has(roll.cards[index].frame), "its picture is read before it comes out: %d" % index)
		most = maxi(most, view._shelf.held())
		await get_tree().process_frame
		if view._age > roll.seconds * (0.05 + shot * 0.18) and shot < 6:
			await _snap("credits-%d" % shot)
			shot += 1
	# The broken one has done its duty; the album would read it again and complain.
	if FileAccess.file_exists(save_path.get_base_dir().path_join("sticker-3.webp")): DirAccess.remove_absolute(save_path.get_base_dir().path_join("sticker-3.webp"))
	_check(shown.size() == roll.cards.size() and most <= 8, "every sticker was there, a few in memory at a time: %d of %d, %d" % [shown.size(), roll.cards.size(), most])
	for i in 60: film.advance(STEP)
	_check(film.running() and view.waiting() and view.dark == 0.0 and view._shelf.picture(roll.photo) != null, "it stays on the photograph for as long as the player likes")
	await _snap("credits-last")
	_check(not Progress.has_seen_lesson(main.films.SEEN + ending), "not seen yet")
	_key(KEY_SPACE)
	for i in 30:
		if film.running(): film.advance(STEP)
	await _settle()
	_check(not main.films.running() and main.modal_kind == "" and not main.world.blocked and main.world.player.visible, "and then the park is back")
	_check(Progress.has_seen_lesson(main.films.SEEN + ending), "it is written down as seen")


## The photograph is open in the album: from there it goes to the sticker machine.
func decorate(ending: String) -> void:
	var button: Button = main.overlay.find_child("PhotoViewerDecorate", true, false)
	_check(button != null and button.text == "拿去拍貼機裝飾", "it can be decorated")
	if button == null: return
	var kept: int = Progress.prints.size()
	button.pressed.emit()
	await _settle()
	var machine: Control = main.photo_park.machine
	_check(is_instance_valid(machine) and machine.phase == "pick" and machine.shots.size() == 4, "the whole picture and three pieces of it to choose from")
	if not is_instance_valid(machine): return
	for shot: Dictionary in machine.shots: _check(shot.picture.get_size() == Vector2(576, 720), "each of them has the shape of a sticker")
	_check(machine.shots.map(func(shot: Dictionary) -> String: return shot.name) == ["整張", "中間", "左邊", "右邊"], "and it says which is which")
	await _snap("decorate-pick")
	machine._enter("deco")
	_check(machine.work.picture != null, "on the glass")
	await _snap("decorate")
	machine._step_back()
	machine._step_back()
	await _settle()
	_check(main.modal_kind.is_empty() and main.photo_park.machine == null and Progress.prints.size() == kept, "and away again without a print")
	_check(Progress.photos.has(ending), "the photograph itself stays")


## The photograph is open in the album: from there it can be seen again, and left.
func replay_credits(ending: String) -> void:
	var again: Button = main.overlay.find_child("PhotoViewerReplayStory", true, false)
	_check(again != null and again.text == "重看片尾", "the album has them too")
	if again == null: return
	again.pressed.emit()
	_check(main.films.running() and main.modal_kind == "film" and not main.overlay.visible, "again from the album")
	if not main.films.running(): return
	var film: Node3D = main.films.player
	film.manual = true
	for i in 8: film.advance(STEP)
	_check(film.view.hint_text().contains("跳過"), "it can be left now")
	_pad(JOY_BUTTON_B)
	_check(film.running(), "but not by accident")
	_pad(JOY_BUTTON_B)
	await _settle()
	_check(not main.films.running() and main.modal_kind == "album" and main.overlay.visible and main.world.blocked, "back to the same page")
	_check(main.overlay.find_child("PhotoViewer", true, false) != null, "with the photograph still open: " + ending)


func hold_key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	get_viewport().push_input(event)


func approach(id: String) -> bool:
	var point: Dictionary = main.world._point_by_id(id)
	_check(not point.is_empty(), "presence of " + id)
	if point.is_empty(): return false
	main.world.place_player(point.position)
	main.world.settle_avatar()
	for i in 6: await get_tree().physics_frame
	await get_tree().process_frame
	var found: String = main.world.nearest.get("id", "")
	_check(found == id, "reachable %s nearest %s" % [id, found])
	return found == id


func check_layout(panel: Control) -> void:
	var bounds := Rect2(Vector2.ZERO, panel.size)
	var seen: Array[Rect2] = []
	for view: Control in [panel.stage, panel.line, panel.hint, panel.speaker, panel.accept, panel.previous, panel.next, panel.leave, panel.skip]:
		if not view.visible: continue
		var rect := view.get_rect()
		var key: String = "%s · %s" % [panel.line.text, view.name]
		_check(bounds.encloses(rect), "in bounds " + key + " " + str(rect))
		for other in seen: _check(not rect.grow(-2).intersects(other), "no overlap " + key + " " + str(rect) + " over " + str(other))
		seen.append(rect)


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


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		get_viewport().push_input(event, true)


func _check(value: bool, message: String) -> void:
	if not value:
		errors.append(message)
		print("Review failure ", message)


func _settle() -> void:
	for i in 6: await get_tree().process_frame


func _snap(key: String) -> void:
	if not native or target.is_empty(): return
	await _settle()
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	_check(picture.save_png(target.path_join(key + ".png")) == OK, key + " capture")


func picture() -> Image:
	if native:
		await RenderingServer.frame_post_draw
		return get_viewport().get_texture().get_image()
	var frame := Image.create(640,360,false,Image.FORMAT_RGB8)
	frame.fill(Color("#28bda2"))
	return frame


func confirm_rollback(id: String, image: Image) -> void:
	# Only invoked by the headless runner, which checks the one expected
	# write failure against its own exact path. All other errors still fail.
	var blocker := save_path + ".tmp"
	var created := DirAccess.make_dir_absolute(blocker) == OK
	_check(created, "install isolated failure fixture")
	if not created: return
	var previous := FileAccess.get_sha256(save_path)
	var saved: bool = main._save_region_story_photo(main.world_region, id, image)
	_check(DirAccess.remove_absolute(blocker) == OK, "remove isolated failure fixture")
	_check(not saved and not Progress.photos.has(id) and FileAccess.get_sha256(save_path) == previous, "real failed write retains prior save")
