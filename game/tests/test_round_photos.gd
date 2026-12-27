extends SceneTree
## Photos of a round show the game, not its interface: every readable thing a round
## puts on the screen is on the sheet photos leave out, funny words excepted. The
## pictures themselves are compared in native_round_photo_review.tscn (needs a GPU).
const Session := preload("res://game/minigames/session.gd")
const Catalog := preload("res://game/core/game_catalog.gd")
const RoundCamera := preload("res://game/photo/round_camera.gd")
const PhotoSheet := preload("res://game/ui/photo_sheet.gd")
const Framing := preload("res://game/photo/photo_framing.gd")
## Counts written straight into a scene would end up in photos.
const COUNT_IN_SCENE := "(?m)^(?!func ).*(?<![\\w.])(label|tag|marquee)\\(.*(×\\s?%d|\\+%d|連\\S*\\s?%d)"
var failures: Array[String] = []


func _init() -> void: _run.call_deferred()


func _check(ok: bool, text: String) -> void:
	if not ok: failures.append(text)


func _run() -> void:
	_camera()
	_framing()
	_trimming()
	var games := 0
	for zone: String in Catalog.DATA_PATHS:
		for definition: Dictionary in Catalog.definitions(zone):
			games += 1
			await _round(definition)
	_check(games >= 100, "all games were tried (%d)" % games)
	_scenes_hold_no_counts()
	_picked_lines()
	await _words()
	await _finish()
	if failures.is_empty(): print("PASS: round photos leave the interface out and keep the funny words (%d games)" % games)
	else:
		for text in failures: push_error("Round photos: " + text)
	quit(0 if failures.is_empty() else 1)


func _camera() -> void:
	var camera := RoundCamera.new()
	_check(camera.canvas_cull_mask & PhotoSheet.LAYER == 0 and root.canvas_cull_mask & PhotoSheet.LAYER != 0, "the screen shows the sheet, a photo does not")
	_check(camera.disable_3d and camera.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the camera costs nothing until it is used")
	camera.free()


## Whoever plays is in a close picture from head to toe, wherever they stand, and
## words are in it whole or not at all.
func _framing() -> void:
	var words: Array[Rect2] = [Rect2(), Rect2(500, 190, 280, 90), Rect2(360, 150, 560, 100), Rect2(20, 600, 600, 90)]
	for x in range(40, 1241, 80):
		for y in range(100, 681, 58):
			for tall: float in [70.0, 130.0, 230.0]:
				for word in words:
					var hero := Rect2(x - tall * 0.4, y - tall, tall * 0.8, tall)
					var seen := Framing.close_up(hero, Vector2(640, 366), word)
					var where := "%s with words %s shows %s" % [hero, word, seen]
					if not Framing.FIELD.encloses(seen) or absf(seen.size.x / seen.size.y - Framing.RATIO) > 0.01: return _check(false, "a picture is part of the field: " + where)
					if not seen.grow(0.1).encloses(hero.intersection(Framing.FIELD)): return _check(false, "the player is whole: " + where)
					if word.has_area() and seen.intersects(word) and not seen.grow(0.1).encloses(word): return _check(false, "words are whole or not there: " + where)
					if not word.has_area() and seen.size.y > Framing.WIDEST + 0.1: return _check(false, "a close picture is close: " + where)
	var nobody := Framing.close_up(Rect2(), Vector2(900, 400))
	_check(nobody.has_point(Vector2(900, 400)) and nobody.size.y < 500.0, "without a player the place where it happens is in the middle")
	var guessed := Framing.close_up(Rect2(), Vector2(900, 400), Rect2(), true)
	_check(Framing.FIELD.encloses(guessed) and guessed.size.y > nobody.size.y and guessed.size.y <= Framing.LIMIT, "and when that is only a guess more of the field stays in")
	var marks := PackedByteArray()
	marks.resize(160 * 90)
	for spot: Vector2i in [Vector2i(3, 3), Vector2i(4, 3)]: marks[spot.y * 160 + spot.x] = 1
	for y in range(40, 60):
		for x in range(80, 92): marks[y * 160 + x] = 1
	_check(Framing.patch(marks, 160).is_equal_approx(Rect2(80.0 / 160.0, 40.0 / 90.0, 12.0 / 160.0, 20.0 / 90.0)), "the largest patch is the player")


## A sticker keeps the player whole and clear of the edge, never leaves the photo, and
## shows the words whenever they fit beside the player.
func _trimming() -> void:
	var sheet := Vector2(480, 600)
	for area: Vector2 in [Vector2(1280, 720), Vector2(1920, 1200), Vector2(1080, 1080), Vector2(400, 900)]:
		var middle := Framing.trim(area, sheet)
		var part := sheet / maxf(sheet.x / area.x, sheet.y / area.y)
		_check(middle.is_equal_approx(Rect2((area - part) * 0.5, part)), "without a player a sticker shows the middle of %s" % area)
		_check(Framing.trim(area, sheet, Rect2(), Rect2(0, 0, 0.3, 0.1)).is_equal_approx(middle), "words alone move nothing")
		for step in 41:
			for wide: float in [0.04, 0.1, 0.2]:
				var hero := Rect2(step / 40.0 * (1.0 - wide), 0.4, wide, 0.4)
				var box := Rect2(hero.position * area, hero.size * area)
				for words: Rect2 in [Rect2(), Rect2(0.3, 0.1, 0.25, 0.1), Rect2(0.55, 0.1, 0.42, 0.1)]:
					var seen := Framing.trim(area, sheet, hero, words)
					var where := "%s, player %s, words %s: %s" % [area, hero, words, seen]
					if not Rect2(Vector2.ZERO, area).grow(0.01).encloses(seen) or not seen.size.is_equal_approx(part): return _check(false, "a sticker stays inside the photo: " + where)
					if not seen.grow(0.01).encloses(box): return _check(false, "the player is whole on a sticker: " + where)
					var line := Rect2(words.position * area, words.size * area)
					var both := box.merge(line)
					if words.has_area() and both.size.x < part.x * 0.88 and both.position.x > part.x * 0.06 and both.end.x < area.x - part.x * 0.06 and (line.position.x < seen.position.x or line.end.x > seen.end.x): return _check(false, "words that fit are read: " + where)
					if words.has_area() or box.position.x < part.x * 0.17 or box.end.x > area.x - part.x * 0.17 or box.size.x > part.x * 0.66: continue
					if box.position.x - seen.position.x < part.x * 0.169 or seen.end.x - box.end.x < part.x * 0.169: return _check(false, "the player is clear of the edge: " + where)
	var close := Rect2(224, 180, 818, 460)
	var jumper := Rect2(430, 440, 90, 160)
	var missed := Rect2(556, 220, 246, 80)
	var wider := Framing.for_sticker(close, RoundCamera.STICKER, jumper, missed)
	var shown := func(box: Rect2) -> Rect2: return Rect2((box.position - wider.position) / wider.size, box.size / wider.size)
	var kept := Framing.trim(wider.size, sheet, shown.call(jumper), shown.call(missed))
	_check(Framing.FIELD.encloses(wider) and wider.size.y <= Framing.LIMIT and kept.position.x + wider.position.x < 430.0 and kept.end.x + wider.position.x > 802.0, "a close picture leaves room for the player and the words on one sticker")
	for far: Rect2 in [Rect2(), Rect2(930, 220, 110, 80)]: _check(Framing.for_sticker(close, RoundCamera.STICKER, jumper, far) == close, "and stays as it is when they are too far apart")
	var photo := Image.create(64, 36, false, Image.FORMAT_RGBA8)
	RoundCamera._note(photo, Rect2(320, 180, 640, 360), Rect2(300, 360, 84, 90), Rect2(300, 200, 300, 40))
	_check((photo.get_meta("hero") as Rect2).is_equal_approx(Rect2(0, 0.5, 0.1, 0.25)) and not photo.has_meta("words"), "a photo remembers what of the player is on it, and only whole words")
	_check((RoundCamera.texture(Image.create(64, 36, false, Image.FORMAT_RGBA8), photo) as Texture2D).get_meta("hero") == photo.get_meta("hero"), "and so does the picture in the machine")


func _open(id: String) -> Control:
	var session := Session.new()
	root.add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session.start(id)
	return session


## Words and buttons that a photo of this round would show.
func _readable(item: Node, found: Array[String]) -> void:
	if item is CanvasItem and (not item.visible or item.visibility_layer & ~PhotoSheet.LAYER == 0): return
	if (item is Label or item is Button) and not str(item.text).is_empty(): found.append("%s \"%s\"" % [item.name, item.text])
	for child in item.get_children(true): _readable(child, found)


## The engine drops a sheet smaller than its view as soon as the picture shakes.
func _covers(item: Node, id: String) -> void:
	if item.get_script() == PhotoSheet:
		var view: Control = item.get_parent()
		_check(view.size != Vector2.ZERO and item.size.is_equal_approx(view.size), "%s: the sheet over %s covers it (%s of %s)" % [id, view.name, item.size, view.size])
	for child in item.get_children(true): _covers(child, id)


func _round(definition: Dictionary) -> void:
	var session := _open(str(definition.id))
	session._feedback("", session.PINK)
	await process_frame
	var found: Array[String] = []
	_readable(session, found)
	_check(found.is_empty(), "%s: a photo shows %s" % [definition.id, ", ".join(found)])
	_covers(session, str(definition.id))
	# Rounds without a screen have no arcade view; put the same one up by hand.
	if session.active_driver != null and session.active_driver.view_script != null:
		var view: Control = session.active_driver.view_script.new()
		view.present(session.active_driver._state, false)
		view.size = Vector2(1280, 720)
		root.add_child(view)
		await process_frame
		_readable(view, found)
		_check(found.is_empty(), "%s: a photo shows %s" % [definition.id, ", ".join(found)])
		var sheets: Array = view.get_children(true).filter(func(child: Node) -> bool: return child.get_script() == PhotoSheet)
		_check(sheets.size() == 1, "%s keeps its hints and points on a sheet of their own" % definition.id)
		_covers(view, str(definition.id))
		view.queue_free()
	session.queue_free()
	await process_frame


func _scenes_hold_no_counts() -> void:
	var pattern := RegEx.create_from_string(COUNT_IN_SCENE)
	var folder := "res://game/minigames/arcade"
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".gd") or file.ends_with("_driver.gd"): continue
		for hit in pattern.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
			failures.append("%s writes a count into the scene: %s" % [file, hit.get_string().strip_edges()])


func _words() -> void:
	var session := _open("game-001")
	await process_frame
	var slip: Control = session.minigame_hud.find_child("ContextFeedback", true, false)
	var words: Control = session.photo_words
	session.balloon_started = true
	session._feedback("海膽擦到氣球了！看風往哪邊吹，繞過去", session.PINK, "被海膽刺到了！")
	_check(slip.visible and not _in_photo(slip), "the slip is on the screen and never in the photo")
	_check(words.showing() and words.words == "被海膽刺到了！" and _in_photo(words), "the chosen words are in the photo")
	_check(root.canvas_cull_mask & words.visibility_layer == 0, "and not on the screen")
	for line: String in ["安全通過 +50", "先讓橫向的人過", "隨便一句新的提示！", session._control_line("launch")]:
		session._feedback(line, session.PINK)
		_check(slip.visible and not words.showing(), "a line nobody picked stays out of the photo: " + line)
	session._feedback("撞到了", session.PINK, "撞到了！")
	words._process(2.0)
	_check(not words.showing(), "the words go when their moment is over")
	session.show_launch_notice("紀錄沒有存到。")
	_check(slip.visible and not words.showing(), "a notice of the game stays out")
	session.queue_free()
	await process_frame


## As the camera sees it: an item and all it hangs on share a layer with it.
func _in_photo(item: CanvasItem) -> bool:
	var at: Node = item
	while at is CanvasItem:
		if at.visibility_layer & 0xffffffff & ~PhotoSheet.LAYER == 0: return false
		at = at.get_parent()
	return true


## Every sentence picked for a photo is short, tells nobody what to do and fits beside the player.
func _picked_lines() -> void:
	var pattern := RegEx.create_from_string("_feedback\\(.*, (?:PINK|MINT|YELLOW|BLUE)[^,\n]*, \"([^\"]+)\"")
	var lines: Array[String] = []
	for hit in pattern.search_all(FileAccess.get_file_as_string("res://game/minigames/session.gd")): lines.append(hit.get_string(1))
	_check(lines.size() >= 12, "the picked lines were found: %d" % lines.size())
	for line in lines:
		_check(line.length() <= 8 and not line.contains("按") and not RegEx.create_from_string("[0-9A-Za-z]").search(line), "a photo says something short and funny: " + line)


## Whoever keeps the photos gets one frame to take the finishing picture.
func _finish() -> void:
	for keeps in [true, false]:
		var session := _open("game-001")
		await process_frame
		var order: Array[String] = []
		session.round_closed.connect(func() -> void: order.append("picture"))
		session.finished.connect(func(_result: Dictionary) -> void: order.append("result"))
		session.keeps_photos = keeps
		session._finish(true)
		_check(order == (["picture"] if keeps else ["result"]), "the end of a round comes in order: %s" % str(order))
		for index in 3: await process_frame
		_check(order.back() == "result" and order.count("result") == 1, "the result still comes, once: %s" % str(order))
		session.queue_free()
		await process_frame
