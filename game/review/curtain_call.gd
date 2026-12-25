extends "res://game/review/ending_check.gd"
const Finale = preload("res://game/story/theatre_finale.gd")
const Programme = preload("res://game/core/theatre_programme.gd")
const Pages = preload("res://game/story/script_pages.gd")
const ConfirmRun = preload("res://game/story/confirm_run.gd")
const Beat = Finale.Beat
var reel: FileAccess


func _ready() -> void:
	if not prepare(): return
	Progress._is_canonical_normal_photo(Party.WELCOME)
	for id in Progress._normal_sources: Progress.photos[id] = {}
	for zone in Progress.ZONES: Progress.visited[zone] = true
	Progress.current_region = Programme.REGION
	Progress.player_position = Vector3.INF
	for number in range(1, Programme.ACTS + 1):
		Progress.photos["photo-theatre-game-%d" % number] = {}
	_check(Progress.normal_count() == 180 and not Finale.ready(Progress), "180 plus premiere without the party")
	_check(Finale.hint(Progress).contains("月影劇台"), "party route")
	Progress.photos[Party.ID] = {}
	Progress.photos.erase("photo-theatre-game-8")
	Progress.photos["photo-theatre-devil-8"] = {}
	_check(not Finale.ready(Progress) and Finale.hint(Progress).contains("1 道"), "a demon card cannot replace an act")
	Progress.photos.erase("photo-theatre-devil-8")
	print_some()
	await launch()
	await run_finale()
	if reel != null: reel.close()
	await finish("PASS: curtain call eligibility, audience, autograph, rollback and immutable encore")


func run_finale() -> void:
	var place = main.region_world()
	if main.world_region != Programme.REGION:
		_check(false,"restore theatre")
		return
	place.pass_through(true)
	for i in 90:
		if not place._passing: break
		await get_tree().process_frame
	await _settle()
	if not await approach(Finale.POINT): return
	_key(KEY_E)
	await _settle()
	_check(main.modal_kind == "" and not Progress.photos.has(Finale.ID), "practice open at seven")
	_check(Progress.complete_game("game-128", false), "fill the eighth slot")
	_check(Finale.ready(Progress) and Programme.count(Progress.photos, true) == 0, "no extra difficulty or score required")
	_check(not Finale.validate(Progress, {"scenery": "theatre", "answer": "signed"}) and not Finale.validate(Progress, {"scenery": "toy"}) and not Finale.validate(Progress, {"scenery": 1, "answer": "blank"}), "reject invalid setups")
	_check(not Progress.record_finale_photo({"scenery": "toy", "answer": "blank"}, "", ""), "no empty file record")
	await _settle()
	if not await enter_bow("PractiseBow"): return
	_check(main.modal_kind == "" and not main.world.blocked, "keep rehearsal")
	if not await enter_bow(): return
	_pad(JOY_BUTTON_X)
	_pad(JOY_BUTTON_B)
	await _settle()
	_check(main.modal_kind == "" and not Progress.photos.has(Finale.ID), "cancel without writing")
	if native and not target.is_empty() and OS.get_environment("SNAPLAND_REEL") == "1":
		reel = FileAccess.open(target.path_join("stride.mjpeg"), FileAccess.WRITE)
		_check(reel != null, "can open review reel")
	spoil_some()
	if not await enter_bow(): return
	var owner = main.ensemble_panel
	if not is_instance_valid(owner):
		_check(false, "mounted the group photo")
		return
	var scene = owner.stage
	_check(scene.art != null and scene.audience != null and scene.flats != null and scene.loans != null, "all stage sets loaded")
	_check(scene.visitors.hero != null and scene.visitors.wave != null and scene.crew != null, "cast and dressed hero present")
	await linger("invite", 68)
	_key(KEY_SPACE)
	_check(owner.story.beat == Beat.SCENERY, "manual scenery selection")
	await linger("scenery", 47)
	_pad(JOY_BUTTON_DPAD_LEFT)
	_check(owner.story.index == 9, "wrap to cinema")
	await linger("", 26)
	_pad(JOY_BUTTON_DPAD_UP)
	_check(owner.story.index == 4, "jump to circus")
	await linger("", 25)
	_click(scene.get_global_rect().position + scene.size * Vector2(0.88,0.18))
	_key(KEY_RIGHT)
	_check(owner.story.details().scenery == "garden", "choose the garden")
	await linger("garden", 33)
	_pad(JOY_BUTTON_A)
	await linger("lens", 58)
	_key(KEY_SPACE)
	_check(owner.story.beat == Beat.CALL and scene.is_processing() != small, "reveal the audience")
	await linger("audience", 87)
	_click(scene.get_global_rect().position + scene.size * Vector2(0.02,0.59))
	_check(owner.story.beat == Beat.JOIN and scene.is_processing() != small, "call the director at the left edge")
	await linger("join", 81)
	for entry in Finale.LOG:
		if entry == Beat.SLIP: await press_all(owner)
		else: _key(KEY_SPACE)
		_check(owner.story.beat == entry, "read the log one entry at a time")
		await linger("log-%d" % entry, 60)
	_key(KEY_SPACE)
	_check(owner.story.beat == Beat.CHOICE and owner.story.signed(), "asked about the last frame")
	await linger("choice-signed", 60)
	_key(KEY_RIGHT)
	_check(not owner.story.signed() and owner.accept.text == Finale.CHOICES[1], "leave it open")
	await linger("choice-blank", 60)
	# The small run puts the picture in, so that both last pages are turned over.
	var answer := "signed" if small else "blank"
	if small: _key(KEY_LEFT)
	_key(KEY_SPACE)
	_check(owner.story.beat == Beat.SHUTTER and not scene.is_processing(), "all players settled")
	await linger("shutter", 61)
	if owner.story.beat != Beat.SHUTTER: return
	_key(KEY_P)
	if native:
		_key(KEY_ESCAPE)
		_check(owner.busy and main.modal_kind == "finale", "input locked during exposure")
	else:
		_check(owner.retrying and not Progress.photos.has(Finale.ID), "no invented headless photo")
		var sample := await picture()
		confirm_rollback(Finale.ID, sample)
		_check(main._save_region_story_photo(Programme.REGION, Finale.ID, sample), "retry with fixture")
		_key(KEY_P)
	await _settle()
	_check(owner.story.beat == Beat.SIGNED and Progress.photos.has(Finale.ID), "finale exposed")
	if not Progress.photos.has(Finale.ID): return
	await linger("signed", 70)
	_key(KEY_SPACE)
	await turn_over(owner)
	await linger("end", 60)
	_pad(JOY_BUTTON_A)
	await _settle()
	await watch_credits(Finale.ID)
	_check(main.world_region == Programme.REGION, "still below the park")
	Progress.load_progress()
	var photo: Dictionary = Progress.photos.get(Finale.ID, {}).duplicate(true)
	_check(photo.get("scenery") == "garden" and photo.get("answer") == answer and Progress.normal_count() == 180 and Programme.count(Progress.photos) == 8, "choices and counts survive reload")
	if not photo.has("original_frames"): return
	var original := FileAccess.get_sha256(photo.original_frames[0])
	_check(original.length() == 64, "original intact")
	await read_signature()
	if not await enter_bow(): return
	var repeat = main.ensemble_panel
	_check(repeat.story.old_print and repeat.story.index == 6 and repeat.story.signed() == small, "restore original scenery and answer")
	for i in Beat.SHUTTER + 1:
		if repeat.story.beat == Beat.SCENERY: _key(KEY_LEFT)
		if repeat.story.beat == Beat.PRESSED:
			_pad(JOY_BUTTON_X)
			_check(repeat.story.beat == Beat.SLIP and repeat.stage._out == ConfirmRun.TOTAL, "skipping puts all of them out and the ticket seller still speaks")
		else: _key(KEY_SPACE)
	_check(repeat.story.beat == Beat.SIGNED and Progress.photos[Finale.ID] == photo and FileAccess.get_sha256(photo.original_frames[0]) == original, "first negative survives replay")
	_pad(JOY_BUTTON_X)
	_check(repeat.story.beat == Beat.END and repeat.back != null and repeat.back.visible and not repeat.stage.visible and repeat.line.visible, "skipping still leaves the back of it up")
	check_layout(repeat)
	_key(KEY_ESCAPE)
	await _settle()
	_check(main.modal_kind == "" and not main.world.blocked and main.ensemble_panel == null, "leave freely")
	if not await enter_bow(): return
	for i in Beat.PRESSED: _key(KEY_SPACE)
	_check(main.ensemble_panel.story.beat == Beat.PRESSED and main.audio.is_music_suppressed(), "back at the log")
	_key(KEY_ESCAPE)
	await _settle()
	_check(main.modal_kind == "" and not main.world.blocked and not main.audio.is_music_suppressed(), "leaving in the middle gives the music back")


## The print turns over where it lies, and the page is read before anybody talks.
func turn_over(owner: Control) -> void:
	_check(owner.story.beat == Beat.SIGNED and owner.back != null and not owner.accept.visible and owner.line.text.is_empty(), "the print turns, and nobody talks over it")
	await _until(func() -> bool: return owner._turn >= 0.3, 200)
	await _snap("flip-half")
	await _until(func() -> bool: return owner._turn >= 1.0, 900)
	for i in 4: await get_tree().process_frame
	var page: Label = owner.back.find_child("PhotoViewerBackText", true, false)
	_check(owner.back.visible and not owner.stage.visible and page.text == Finale.PAGE_BY_ANSWER[owner.story.details().answer], "the last page of the log is on its back")
	_check(owner.story.beat == Beat.SIGNED and owner.line.text.is_empty(), "it is read in silence")
	_check(owner.back.size.is_equal_approx(owner.back.get_combined_minimum_size()), "and the page is no longer than what is written on it")
	var paper := Rect2(owner._page.photo)
	var card := Rect2(owner.back.position + owner.back.size * 0.5 * (Vector2.ONE - owner.back.scale), owner.back.size * owner.back.scale)
	_check(paper.encloses(card), "the page lies on the print: %s in %s" % [card, paper])
	await _snap("flip-page")
	await _until(func() -> bool: return owner.story.beat == Beat.END, 9000)
	_check(owner.story.beat == Beat.END and owner.speaker.text == "幕幕" and owner.accept.visible and owner.back.visible, "then the register says goodbye")


## The player presses the 311 names out: one by one, then with the key held.
func press_all(owner: Control) -> void:
	_test_pace()
	var saved := FileAccess.get_sha256(save_path)
	_check(not owner.accept.visible and not owner.leave.visible and main.audio.is_music_suppressed(), "the line first, and no music")
	_key(KEY_SPACE)
	_check(owner.run.out == 0, "nothing to press while it is read")
	await _until(func() -> bool: return owner.accept.visible, 4000)
	_check(owner.accept.visible and owner.accept.text == "確認" and owner.skip.visible, "one key, and the way past it")
	for other: Button in [owner.leave, owner.previous, owner.next]: _check(not other.visible, "nothing else to press · " + other.name)
	check_layout(owner)
	await linger("press-ready", 20)
	if small:
		for press in ConfirmRun.CALM_PRESSES:
			_check(owner.run.out == ceili(ConfirmRun.TOTAL * press / 3.0), "a third of them for one press · %d" % owner.run.out)
			_key(KEY_SPACE)
			check_layout(owner)
		_check(owner.run.done() and not owner.stage.is_processing(), "three presses, and nothing fades")
	else:
		_key(KEY_SPACE)
		_check(owner.run.out == 1, "the keyboard puts one out")
		_pad(JOY_BUTTON_A)
		_check(owner.run.out == 2, "the pad puts one out")
		_click(owner.accept.get_global_rect().get_center())
		_check(owner.run.out == 3 and owner.story.beat == Beat.PRESSED, "the mouse puts one out")
		_key(KEY_ENTER)
		await linger("press-first", 10)
		_hold(KEY_SPACE, true)
		await _until(func() -> bool: return owner.run.out > 5, 90)
		_check(owner.run.out == 5, "holding does nothing yet: %d" % owner.run.out)
		_hold(KEY_SPACE, false)
		_hold(KEY_SPACE, true)
		_check(owner.run.out == 6 and owner.hint.text.contains("放開"), "after a few presses holding is offered")
		await _until(func() -> bool: return owner.run.out >= 90, 9000)
		_hold(KEY_SPACE, false)
		var stopped: int = owner.run.out
		_check(stopped >= 90 and stopped < ConfirmRun.TOTAL, "a held key goes on by itself: %d" % stopped)
		await linger("press-run", 90)
		await _until(func() -> bool: return owner.run.out != stopped, 200)
		_check(owner.run.out == stopped and owner.story.beat == Beat.PRESSED, "let go, and it stands still for as long as the player wants")
		var button := owner.accept.get_global_rect().get_center() as Vector2
		_mouse(button, true)
		await _until(func() -> bool: return owner.run.done(), 20000)
		_check(owner.run.done() and owner.run.out == ConfirmRun.TOTAL and owner.story.beat == Beat.PRESSED, "all but the last one: %d" % owner.run.out)
		_mouse(button, false)
	check_layout(owner)
	await linger("press-done", 30)
	if owner.run == null: return
	_key(KEY_SPACE)
	_check(owner.run.out == ConfirmRun.TOTAL and owner.story.beat == Beat.PRESSED and owner.stage._out == ConfirmRun.TOTAL, "the last one does not answer")
	await _until(func() -> bool: return owner.story.beat != Beat.PRESSED, 4000)
	_check(owner.story.beat == Beat.SLIP and owner.speaker.text == "票票" and owner.leave.visible and main.audio.is_music_suppressed(), "then the ticket seller speaks, still without music")
	_check(FileAccess.get_sha256(save_path) == saved, "nothing of this is written down")


## Six presses and a held key: about ten seconds, whatever the frame rate.
func _test_pace() -> void:
	for rate: float in [30.0, 60.0, 144.0]:
		var run := ConfirmRun.new()
		for press in ConfirmRun.SINGLES: run.press()
		var seconds := 0.0
		var early := 0
		while not run.done() and seconds < 60.0:
			run.advance(1.0 / rate)
			seconds += 1.0 / rate
			if seconds < 5.0: early = run.out
		_check(seconds > 8.0 and seconds < 12.5 and early < ConfirmRun.TOTAL / 2, "held at %d a second it takes %.1f s and gets faster (%d in five)" % [rate, seconds, early])
	var tapped := ConfirmRun.new()
	for press in ConfirmRun.TOTAL + 5:
		tapped.press()
		tapped.let_go()
	_check(tapped.out == ConfirmRun.TOTAL and tapped.presses == ConfirmRun.TOTAL, "one press for one name works all the way")


func _until(done: Callable, frames: int) -> void:
	for i in frames:
		if done.call(): return
		await get_tree().process_frame


func _hold(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	get_viewport().push_input(event)


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = down
	get_viewport().push_input(event, true)


func enter_bow(button := "StartCurtainCall") -> bool:
	_key(KEY_E)
	await _settle()
	var start: Button = main.overlay.find_child(button, true, false)
	if main.modal_kind != "bow" or start == null:
		_check(false, "interaction opens bow choices at eight acts · " + main.modal_kind)
		return false
	if reel != null: await linger("entrance", 38)
	start.pressed.emit()
	await _settle()
	return true


func read_signature() -> void:
	_check(Pages.page(Party.registration("harbor")).page == 6, "keep the harbor page")
	_check(Pages.clue_for(Finale.ID).is_empty() and Pages.page(Finale.ID, {"answer":"blank"}).text.contains("票票"), "no edge clue on the last page")
	main._show_album()
	await _settle()
	var next: Button = main.overlay.find_child("AlbumNextPage",true,false)
	for i in Programme.ACTS:
		if next == null or next.disabled: break
		next.pressed.emit()
		await _settle()
	var card: Button = main.overlay.find_child("AlbumPhoto_" + Finale.ID,true,false)
	_check(card != null and card.is_visible_in_tree() and card.tooltip_text == "查看原圖", "last page beside premiere acts")
	if card:
		card.pressed.emit()
		await _settle()
		await linger("print", 45)
		var flip: Button = main.overlay.find_child("PhotoViewerFlip", true, false)
		_check(flip != null, "flip control")
		if flip:
			flip.pressed.emit()
			_check(flip.text == "翻回正面", "show the signed page")
			await linger("signature", 78)
		await replay_credits(Finale.ID)
		await decorate(Finale.ID)
	if reel != null:
		_check(reel.get_error() == OK, "reel written")
		reel.close()
		reel = null
	main._close()
	await _settle()


func linger(key: String, count: int) -> void:
	if main.ensemble_panel != null: check_layout(main.ensemble_panel)
	if reel != null:
		for i in count:
			await RenderingServer.frame_post_draw
			var image := get_viewport().get_texture().get_image()
			if not reel.store_buffer(image.save_jpg_to_buffer(0.93)):
				_check(false, "reel frame")
				return
	elif native and main.ensemble_panel != null:
		for i in 80:
			if not main.ensemble_panel.stage.is_processing(): break
			await get_tree().process_frame
	if not key.is_empty(): await _snap(key)
