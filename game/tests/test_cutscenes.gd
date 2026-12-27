extends Node
## The films as the game plays them: the data of all eleven, the opening of a new
## save, the first look at a district, and that the park is exactly as before
## afterwards, however a film ended.
const MainScene := preload("res://game/main.tscn")
const Book := preload("res://game/story/cutscene_book.gd")
const Lens := preload("res://game/story/cutscene_lens.gd")
const Routes := preload("res://game/core/region_routes.gd")
const RideCatalog := preload("res://game/rides/ride_catalog.gd")
const GameCatalog := preload("res://game/core/game_catalog.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Ambience := preload("res://game/world/world_ambience.gd")
const MusicBook := preload("res://game/audio/music_book.gd")
const SoundBank := preload("res://game/audio/sound_bank.gd")
const Party := preload("res://game/story/closing_party.gd")
const AudioDirector := preload("res://game/audio/audio_director.gd")
const OPENING_SECONDS := [60.0, 90.0]
const ARRIVAL_SECONDS := [8.0, 14.0]
const PIER_SECONDS := [12.0, 18.0]
## Nothing is said on the pier before this.
const SILENCE := 3.0
const STEP := 0.1
const HAND_OVER := 0.03
## Until the walker stands on the ground and the camera has followed.
const SETTLE := 40

var main: Node
var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("The film tests need an absolute isolated save path")
		get_tree().quit(1)
		return
	_test_data()
	await _test_opening()
	await _test_shutter_hands()
	await _test_clear_view()
	await _test_reduced()
	await _test_skipping()
	await _test_arrivals()
	await _test_one_at_a_time()
	await _test_interruptions()
	await _test_pier()
	for failure in failures: push_error("FAIL: " + failure)
	if failures.is_empty(): print("PASS: films play once, can be skipped, and give the park back")
	await _frames(3)
	get_tree().quit(0 if failures.is_empty() else 1)


# --- Data ---------------------------------------------------------------------------

func _test_data() -> void:
	var wanted: Array[String] = [Book.OPENING]
	for region: String in Routes.ORDER.slice(1): wanted.append(Book.arrival(region))
	_test_pier_data()
	_test_credits_data()
	for id in wanted:
		var film := Book.film(id)
		_check(not film.is_empty(), "%s can be shown: %s" % [id, "; ".join(Book.check(Book.films().get(id, {})))])
		if film.is_empty(): continue
		var bounds: Array = OPENING_SECONDS if id == Book.OPENING else ARRIVAL_SECONDS
		var seconds := Book.seconds(film)
		_check(seconds >= bounds[0] and seconds <= bounds[1], "%s takes %.1f s, wanted %s" % [id, seconds, bounds])
		_check(film.ends == ("walker" if id == Book.OPENING else "print"), id + " ends the way its kind does")
		if id != Book.OPENING: _check(str(film.region) == id.trim_prefix(Book.ARRIVAL), id + " is shot in its own district")
		_test_names(id, film)
	_check(Book.films().size() == wanted.size() + 2, "no film without a place in the game")
	var routes: Dictionary = {}
	for region: String in Routes.ORDER.slice(1):
		var pace: Array = Book.films().get(Book.arrival(region), {}).get("shots", []).map(func(shot: Dictionary) -> Array: return [shot.seconds, shot.yaw, shot.pitch])
		_check(not routes.has(str(pace)), region + " has a route and a pace of its own")
		routes[str(pace)] = region
	_check(not Book.check({"shots": [{"seconds": 2.0}]}).is_empty(), "a broken film is found out")
	Book.use({"opening": {"shots": []}})
	_check(Book.film(Book.OPENING).is_empty(), "a broken film is not shown")
	Book.use({})


func _test_names(id: String, film: Dictionary) -> void:
	for shot: Dictionary in film.shots:
		for cue: Dictionary in shot.cues:
			if cue.has("sfx"): _check(not SoundBank.rule(StringName(AudioDirector.SFX_ALIASES.get(str(cue.sfx), str(cue.sfx)))).is_empty(), "%s: there is a sound '%s'" % [id, cue.sfx])
			if cue.has("music"): _check(MusicBook.CUES.has(str(cue.music)), "%s: there is music '%s'" % [id, cue.music])
			for row: Dictionary in cue.get("cast", []):
				var who := str(row.who)
				if who == "hero": _check(Poses.POSES.has(str(row.get("pose", "plain"))), "%s: the hero can %s" % [id, row.get("pose")])
				elif who.begins_with("back:"): _check(not Homecomers.person(who.trim_prefix("back:")).is_empty(), "%s: %s is somebody" % [id, who])
	for ride: String in Book.rides(film):
		_check(str(RideCatalog.ROWS[ride].zone) == str(film.region), "%s shows a ride of its own district" % id)


## The staff photograph ends where the boat came in, seen from the same side.
func _test_pier_data() -> void:
	var film := Book.film(Book.PIER)
	_check(not film.is_empty(), "the pier can be shown: " + "; ".join(Book.check(Book.films().get(Book.PIER, {}))))
	if film.is_empty(): return
	var seconds := Book.seconds(film)
	_check(film.ends == "dark" and seconds >= PIER_SECONDS[0] and seconds <= PIER_SECONDS[1], "the pier takes %.1f s" % seconds)
	_test_names(Book.PIER, film)
	var landing: Array = Book.film(Book.OPENING).shots.filter(func(shot: Dictionary) -> bool: return str(shot.note).contains("靠岸"))
	_check(landing.size() == 1, "the opening has the boat coming in")
	if landing.size() != 1: return
	var first := Lens.view(landing[0], Vector3.ZERO, 1.0)
	var again := Lens.view(film.shots[1], Vector3.ZERO, 0.0)
	for key: String in first: _check(str(first[key]) == str(again[key]), "the pier is seen from where the opening left it: " + key)
	var opened: Dictionary = film.shots[0].cues[0]
	_check(opened.phase == "night" and opened.gone == ["WelcomeFerry"] and opened.hush, "at night, without the boat and without music")
	var words: Array = film.shots[1].cues.filter(func(cue: Dictionary) -> bool: return cue.has("say"))
	_check(words.size() == 1 and words[0].say.text == "船沒有來。" and float(words[0].at) >= SILENCE, "it is quiet before the one line")
	var said: String = str(opened.title.text) + str(words[0].say.text)
	_check(Party.new().line_at_end() == said, "and the words are the ones of the scene")


## The park at night behind the stickers; how long it takes is up to the roll.
func _test_credits_data() -> void:
	var film := Book.film(Book.CREDITS)
	_check(not film.is_empty(), "the credits can be shown: " + "; ".join(Book.check(Book.films().get(Book.CREDITS, {}))))
	if film.is_empty(): return
	var opened: Dictionary = film.shots[0].cues[0]
	_check(film.ends == "dark" and opened.phase == "night" and not opened.walker and opened.has("music"), "over the park at night, with music, and nobody is walked home")
	_check(film.shots.all(func(shot: Dictionary) -> bool: return shot.cues.all(func(cue: Dictionary) -> bool: return not cue.has("say") and not cue.has("title"))), "and nobody talks")
	_test_names(Book.CREDITS, film)


func _test_pier() -> void:
	_open_save()
	await _spawn()
	await _frames(SETTLE)
	var boat := main.world.find_child("WelcomeFerry", true, false) as Node3D
	_check(boat != null and boat.visible, "the boat lies at the pier")
	for reduced: bool in [false, true]:
		Progress.settings["reduced_motion"] = reduced
		for skip: bool in [false, true]:
			var before := _state()
			var told: Array[int] = [0]
			_check(main.films.ending(Book.PIER, func() -> void: told[0] += 1), "the pier is shown")
			var film: Node3D = main.films.player
			if film == null: continue
			film.manual = true
			_advance(film, 5.2)
			_check(not boat.visible and str(main.world.active_time_phase) == "night" and main.audio.is_music_suppressed(), "night, no boat, no music")
			_check(film.view.line.is_empty() and film.view.title.is_empty(), "nobody says a word yet")
			_advance(film, 3.6)
			_check(film.view.line == "船沒有來。", "and then the line")
			if skip: film.finish(true)
			else: _roll(film)
			await _frames(SETTLE)
			_check(told[0] == 1 and boat.visible and _walks() and not main.audio.is_music_suppressed(), "the park is back after the pier")
			var after := _state()
			for key: String in before: _check(str(after[key]) == str(before[key]), "the pier leaves %s alone: %s / %s" % [key, str(after[key]).left(160), str(before[key]).left(160)])
	await _dispose()


# --- The opening --------------------------------------------------------------------

func _test_opening() -> void:
	Progress.reset_progress()
	await _spawn()
	var film: Node3D = main.films.player
	_check(main.films.running() and main.modal_kind == "film", "a new save starts with the opening")
	if not main.films.running():
		await _dispose()
		return
	film.manual = true
	_check(main.world.blocked and not main.hud.visible and not main.hint_line.visible, "nobody walks and nothing lies over the film")
	_check(get_viewport().get_camera_3d() == film.lens and main.world.view_lens() == film.lens, "the film has a lens of its own")
	for action: String in ["pause", "interact", "ui_cancel"]:
		var pressed := InputEventAction.new()
		pressed.action = action
		pressed.pressed = true
		main._input(pressed)
		main._unhandled_input(pressed)
	main._close()
	_check(main.modal_kind == "film" and main.world.blocked and film.running(), "no menu opens over a film, and closing one does not end it")
	var spawn: Vector3 = main.world.player.global_position
	_test_photograph(film)
	var last := _roll(film)
	_check(main.world.player.global_position.is_equal_approx(spawn), "the walker was never carried along")
	_check(_close_to_walk(last), "the last picture is the walking picture, no cut: %s" % [last])
	await _frames(SETTLE)
	var watched := _state()
	_check(Progress.prologue_seen and Progress.intro_seen, "the opening is written down")
	_check(_walks(), "the player has the park after the opening")
	_check(not main.world.ride_host.live and _as_the_park_is(), "the rides are dark and still again until the first print")
	await _dispose()

	Progress.load_progress()
	await _spawn()
	_check(not main.films.running() and main.modal_kind == "", "an opening somebody has seen does not come back")
	Progress.settings["unlock_all"] = true
	main._show_pause()
	var again := main.overlay.find_child("PauseBoatPrologueButton", true, false) as Button
	_check(again != null, "the pause menu shows it again")
	if again != null:
		again.pressed.emit()
		_check(main.films.running(), "again from the pause menu")
		main.films.player.finish(true)
		_check(_walks() and _as_the_park_is(), "and back to the walk")
	await _dispose()

	for moment: float in [0.0, 9.0, 24.0, 47.0, 56.0, 70.0]:
		Progress.reset_progress()
		await _spawn()
		film = main.films.player
		film.manual = true
		_advance(film, moment)
		film.finish(true)
		await _frames(SETTLE)
		var skipped := _state()
		for key: String in watched: _check(str(skipped[key]) == str(watched[key]), "skipped at %.0f s, %s is as after the whole opening: %s / %s" % [moment, key, str(skipped[key]).left(160), str(watched[key]).left(160)])
		await _dispose()

	# Somebody who only saw the boat keeps the talk at the gate.
	Progress.reset_progress()
	Progress.prologue_seen = true
	await _spawn()
	_check(not main.films.running() and main.dialogue == main.story.intro_lines(), "an old save goes on where it was")
	main._cancel_dialogue()
	await _dispose()


## Nobody stands on the dark pier until the photograph of them has been taken.
func _test_photograph(film: Node3D) -> void:
	for number in film.film.shots.size():
		for cue: Dictionary in film.film.shots[number].cues:
			if not cue.has("snap"): continue
			while film.index < number or film._clock < float(cue.at) - STEP * 2.0: film.advance(STEP)
			for id: String in cue.snap.reveal: _check(film.stage._cast.has(id) and not film.stage._cast[id].figure.visible, id + " is not there before the photograph")
			if cue.snap.has("ask"): _test_shutter(film, cue)
			_advance(film, 2.0)
			for id: String in cue.snap.reveal: _check(film.stage._cast[id].figure.visible, id + " is there after it")
			return
	_check(false, "the opening takes a photograph")


## The film waits for the player's own press, and for nobody longer than it says.
func _test_shutter(film: Node3D, cue: Dictionary) -> void:
	while not film.view.aiming: film.advance(STEP)
	var held: float = film._clock
	_check(film.view.hint_text().is_empty() and film.view.finder.has_area() and Rect2(0, 0, 1, 1).encloses(film.view.finder), "the finder is on the screen and nothing speaks of skipping")
	_check(not film.view.line.is_empty(), "the question stays while the film waits")
	_advance(film, 1.0)
	_press(film, "move_left")
	_check(film._clock == held and film.view.aiming, "the film stands still, and walking keys take no picture")
	_press(film, "interact")
	_advance(film, STEP)
	_check(not film.view.aiming and film._snap >= 0.0, "one press takes the photograph")
	_press(film, "interact")
	_press(film, "interact")
	_check(film.running(), "and pressing on does not lose the film")
	for id: String in cue.snap.get("without", []):
		var parts: Array = film.stage._cast[id].figure.find_children("*", "VisualInstance3D", true, false)
		if film.stage._cast[id].figure is VisualInstance3D: parts.append(film.stage._cast[id].figure)
		_check(not parts.is_empty() and parts.all(func(part: VisualInstance3D) -> bool: return part.layers == 1 << (film.Stage.BEHIND_LENS - 1)), id + " holds the camera and is not in the print")


## Every key that could be under a thumb takes it; nobody pressing takes it as well.
func _test_shutter_hands() -> void:
	for hand: InputEvent in [_mouse(true), _pad(true), _key(true), null]:
		Progress.reset_progress()
		await _spawn()
		var film: Node3D = main.films.player
		film.manual = true
		while film.running() and not film.view.aiming: film.advance(STEP)
		_check(film.running(), "the opening comes to the shutter")
		if not film.running(): return
		_advance(film, 1.0)
		if hand != null: film.view._input(hand)
		else: _advance(film, 4.0 + STEP)
		_advance(film, 0.6)
		_check(film.running() and not film.view.aiming and film._snap > 0.0, "the photograph is taken by " + (hand.as_text() if hand != null else "itself after five seconds"))
		if hand == null:
			_check(Book.waits(film.film) == 5.0, "five seconds, no longer")
			film.finish(true)
		await _dispose()


## Somebody the film is about: no double of theirs on a ride behind them, and
## nothing in the air between them and the lens.
func _test_clear_view() -> void:
	Progress.reset_progress()
	await _spawn()
	var film: Node3D = main.films.player
	film.manual = true
	var air: Ambience = main.world.ambience
	# Without a display the air has no motes of its own.
	var mote := Ambience.make_emitter("ash", 1)
	var paint := (mote.mesh as QuadMesh).material as StandardMaterial3D
	_check(paint.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA and paint.distance_fade_min_distance >= Ambience.CLEAR, "a mote right before a lens is not drawn")
	air._emitter_specs.append({"material": paint, "tone": paint.albedo_color, "additive": false, "phases": [], "follows": false, "lift": 0.0})
	air.emitters.append(mote)
	add_child(mote)
	var doubles := {}
	var fullest := 0
	var closest := 0
	while film.running():
		film.advance(STEP)
		if not film.running(): break
		var named: Array = []
		for member: Dictionary in film.stage._cast.values():
			if str(member.who).begins_with("back:"): named.append(Homecomers.drawing(str(member.who).trim_prefix("back:")))
		if film.stage._cast.has("girl2"):
			closest += 1
			var gap: float = film.lens.global_position.distance_to(film.stage._cast["girl2"].figure.global_position + Vector3(0, 1, 0))
			if gap < film.stage.CLOSE_UP * 0.9: _check(paint.distance_fade_min_distance >= gap - 0.75, "nothing drifts over her face: clear for %.1f of %.1f m" % [paint.distance_fade_min_distance, gap])
		for id: String in main.world.ride_host.sites:
			var aboard: Array = main.world.ride_host.sites[id].aboard
			fullest = maxi(fullest, aboard.size())
			for who: String in aboard:
				if Homecomers.drawing(who) in named: doubles["%s on %s" % [who, id]] = true
	_check(closest > 0 and fullest >= 8, "she is in the picture and the rides are full: %d" % fullest)
	_check(doubles.is_empty(), "nobody aboard looks like somebody in the film: %s" % [doubles.keys()])
	_check(is_equal_approx(paint.distance_fade_min_distance, Ambience.CLEAR), "the air is the walker's again afterwards")
	air._emitter_specs.pop_back()
	air.emitters.pop_back()
	mote.queue_free()
	await _dispose()


func _test_reduced() -> void:
	Progress.reset_progress()
	Progress.settings["reduced_motion"] = true
	await _spawn()
	var film: Node3D = main.films.player
	film.manual = true
	var seen: Dictionary = {}
	var whitest := 0.0
	while film.running():
		film.advance(STEP)
		if not film.running(): break
		var place := "%d %s" % [film.index, film.lens.global_transform]
		seen[place] = true
		whitest = maxf(whitest, film.view.white)
	_check(seen.size() == film.film.shots.size(), "reduced motion holds one picture per shot: %d for %d" % [seen.size(), film.film.shots.size()])
	_check(whitest == 0.0, "and never flashes")
	await _frames(2)
	_check(_walks(), "the park is back after the still pictures")
	await _dispose()


# --- Skipping -----------------------------------------------------------------------

func _test_skipping() -> void:
	Progress.reset_progress()
	await _spawn()
	var film: Node3D = main.films.player
	film.manual = true
	_press(film, "interact")
	_check(film.running(), "the key that started the game does not end the film")
	_advance(film, 1.0)
	_press(film, "move_left")
	_press(film, "move_left")
	_check(film.running() and not film.view.hint_text().is_empty(), "walking keys only bring the hint up")
	_press(film, "interact")
	_check(film.running() and film.view.hint_text().contains("再按一次"), "one press asks again")
	_advance(film, 4.0)
	_press(film, "interact")
	_check(film.running(), "an old press does not count")
	_press(film, "interact")
	_check(not film.running() and _walks(), "two presses skip")
	await _dispose()

	for hand: InputEvent in [_mouse(true), _pad(true), _key(true)]:
		Progress.reset_progress()
		await _spawn()
		film = main.films.player
		film.manual = true
		_advance(film, 1.0)
		film.view._input(hand)
		_advance(film, 1.0)
		_check(not film.running(), "holding it down skips: " + hand.as_text())
		await _dispose()

	Progress.reset_progress()
	await _spawn()
	film = main.films.player
	film.manual = true
	_advance(film, 1.0)
	film.view._input(_key(true))
	film.view.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_advance(film, 1.5)
	_check(film.running(), "a key held while the window changes is let go")
	await _dispose()


# --- Arrivals -----------------------------------------------------------------------

func _test_arrivals() -> void:
	_open_save()
	await _spawn()
	for region: String in ["harbor", "nightmarket"]:
		_check(main._travel_to_region(region), "travel to " + region)
		await _frames(4)
		_check(main.films.running() and Progress.arrival_stamps.has(region), region + " is shown the first time")
		if not main.films.running(): continue
		_check(not main.arrival_stamp.showing(), "the name waits for the end")
		var film: Node3D = main.films.player
		film.manual = true
		if region == "nightmarket": _check_ride_after_cut(film)
		var here: Vector3 = main.world.player.global_position
		_check(main.world_region == region and Progress.current_region == region, "the save is in the district already")
		var last := _roll(film)
		_check(_close_to_walk(last), region + " hands over without a cut: %s" % [last])
		_check(_walks() and main.world.player.global_position.is_equal_approx(here), region + " leaves the walker where they arrived")
		_check(main.arrival_stamp.showing(), "without a picture the card still says where this is")
		main._tell("消息")
		main._tell_next()
		_check(main._news.has("消息") and not main.toast.visible, "a message waits until the name is gone")
		main._news.clear()
		main.arrival_stamp.dismiss()
		await _frames(SETTLE)
		var state := _state()
		main._show_map()
		var again := main.overlay.find_child("ReplayArrivalButton", true, false) as Button
		_check(again != null, "the map of %s shows it again" % region)
		if again != null:
			again.pressed.emit()
			_check(main.films.running(), region + " again from the map")
			main.films.player.manual = true
			var signs: Array = main.world.find_children("*", "Label3D", true, false).filter(func(label: Node) -> bool: return label.has_meta(&"stand_sign"))
			var titles: Array = GameCatalog.definitions(region).map(func(row: Dictionary) -> String: return GameCatalog.title_of(str(row.id), str(row.name)))
			var named := signs.filter(func(label: Label3D) -> bool: return label.text.replace("\n", "") in titles).size()
			_check(named >= 8, "%s: the names over its own stalls are known, %d" % [region, named])
			_advance(main.films.player, 5.0)
			_check(signs.all(func(label: Label3D) -> bool: return label.modulate.v < 0.3 and not label.text.is_empty()), region + ": the names over the stalls are turned down")
			main.films.player.finish(true)
			_check(signs.all(func(label: Label3D) -> bool: return label.modulate.v > 0.8), region + ": and up again, even when the film is skipped")
			await _frames(SETTLE)
			var after := _state()
			for key: String in state: _check(str(after[key]) == str(state[key]), "a second look at %s leaves %s alone: %s / %s" % [region, key, str(after[key]).left(160), str(state[key]).left(160)])
		main.arrival_stamp.dismiss()
		_check(main._travel_to_region("welcome"), "home from " + region)
		await _frames(4)
		_check(not main.films.running(), "no film of the plaza")
		_check(main._travel_to_region(region), "and to %s again" % region)
		await _frames(4)
		_check(not main.films.running() and not main.arrival_stamp.showing(), region + " is shown once")
		main._travel_to_region("welcome")
		await _frames(4)

	# On foot, with a menu in the way.
	main.world.place_player(main.world.arrival_point("candy"))
	main.world.settle_avatar()
	await _until(func() -> bool: return main.world_region == "candy", 240)
	_check(main.world_region == "candy", "walked into the factory")
	await _until(func() -> bool: return main.films.running(), 240)
	_check(main.films.running(), "walking in shows the district too")
	if main.films.running(): main.films.player.finish(true)
	await _dispose()

	# A film that waits is shown when the menu closes, or dropped when the player left.
	_open_save()
	await _spawn()
	Progress.settings["unlock_all"] = true
	main._show_pause()
	main.films.arrive("harbor")
	await _frames(3)
	_check(not main.films.running() and not Progress.arrival_stamps.has("harbor"), "a film waits for an open menu")
	main._close()
	await _frames(3)
	_check(not main.films.running() and main.films.waiting.is_empty() and not Progress.arrival_stamps.has("harbor"), "and is dropped in another district")
	await _dispose()

	# A save from before there were stamps.
	_open_save()
	Progress.visited = {"welcome": true, "harbor": true}
	Progress.save_progress()
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Progress._save_path()))
	old.erase("arrival_stamps")
	var file := FileAccess.open(Progress._save_path(), FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	Progress.load_progress()
	_check(Progress.arrival_stamps.has("harbor") and not Progress.arrival_stamps.has("candy"), "districts of an old save count as seen, the others do not")
	await _spawn()
	main._travel_to_region("harbor")
	await _frames(4)
	_check(not main.films.running(), "an old save gets no film of a place it knows")
	await _dispose()


# --- One thing at a time ------------------------------------------------------------

## The second district opens half a menu of things at once. Walk in and write down
## what lies over the park, frame by frame.
func _test_one_at_a_time() -> void:
	_open_save()
	Progress.open_features()
	await _spawn()
	main.world.place_player(main.world.arrival_point("harbor"))
	main.world.settle_avatar()
	var order: Array[String] = []
	var together: Array = []
	for frame in 1500:
		await get_tree().process_frame
		var up := _on_top()
		if main.films.naming() and main.place_row.visible: up.append("name again")
		if up.size() > 1 and up not in together: together.append(up)
		if not up.is_empty() and (order.is_empty() or order.back() != up[0]): order.append(up[0])
		if main.films.running():
			main.films.player.manual = true
			main.films.player.advance(STEP * 4.0)
		if order.has("message"): break
	_check(together.is_empty(), "nothing lies over anything else: %s" % [together])
	_check(order == (["film", "name", "message"] as Array[String]), "a new district is shown, named, and only then explained: %s" % [order])
	_check(main._news.size() > 1, "the rest of the news stands in line")
	await _dispose()

	# The scene after the first print, with a district still to be shown.
	_open_save()
	Progress.arrival_stamps["harbor"] = true
	await _spawn()
	main._travel_to_region("harbor")
	await _frames(4)
	Progress.arrival_stamps.erase("harbor")
	main.arrival_stamp.show_region("harbor")
	main.show_first_light()
	_check(main.modal_kind == "first_light" and not main.arrival_stamp.showing(), "the lights coming on have the screen to themselves")
	main.films.arrive("harbor")
	await _frames(4)
	_check(not main.films.running(), "the district waits for them")
	if is_instance_valid(main.first_light): main.first_light.skip()
	await _until(func() -> bool: return main.films.running(), 60)
	_check(main.films.running(), "and is shown afterwards")
	await _dispose()


func _on_top() -> Array[String]:
	var up: Array[String] = []
	if main.modal_kind == "first_light": up.append("light")
	if main.films.running(): up.append("film")
	if main.arrival_stamp.showing() or main.films.naming(): up.append("name")
	if main.toast.is_visible_in_tree() and not main.toast.text.is_empty(): up.append("message")
	return up


# --- Leaving in the middle ----------------------------------------------------------

func _test_interruptions() -> void:
	Progress.reset_progress()
	await _spawn()
	main.films.player.manual = true
	_advance(main.films.player, 30.0)
	Progress.save_progress()
	await _dispose()
	Progress.load_progress()
	_check(not Progress.prologue_seen and not Progress.intro_seen, "an opening cut off by closing the game starts over")
	_open_save()
	await _spawn()
	main._travel_to_region("harbor")
	await _frames(4)
	var world: Node3D = main.world
	main.films.player.manual = true
	_advance(main.films.player, 4.0)
	main._select_time_phase("dusk")
	main.films.drop()
	_check(not main.films.running() and _walks() and str(world.active_time_phase) == "noon", "dropping it gives the park back")
	Progress.save_progress()
	await _dispose()
	Progress.load_progress()
	_check(Progress.current_region == "harbor" and Progress.arrival_stamps.has("harbor"), "a district cut off by closing the game counts as seen")
	Progress.reset_progress()


# --- Helpers ------------------------------------------------------------------------

func _open_save() -> void:
	Progress.reset_progress()
	Progress.settings["unlock_all"] = false
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for index in range(1, 7): Progress.photos["photo-welcome-game-%d" % index] = {}


## Everything a film touches, and everything it must not.
func _state() -> Dictionary:
	var world: Node3D = main.world
	var rides: Dictionary = {}
	# Rides are built as somebody comes near, so only the ones with people on count.
	for id: String in world.ride_host.sites:
		if not world.ride_host.sites[id].aboard.is_empty(): rides[id] = world.ride_host.sites[id].aboard.size()
	return {
		"camera": (world.camera.global_position - world.player.global_position).snapped(Vector3.ONE * 0.1), "size": world.camera.size, "current": world.camera.current,
		"walker": [world.player.global_position.snapped(Vector3.ONE * 0.05), world.player.visible, world.blocked],
		"hour": world.active_time_phase, "lamps": world.lamp_share, "filming": world.is_filming(), "menu": main.modal_kind, "hud": main.hud.visible, "hint": main.hint_line.visible,
		"music": [main.audio._active_context, main.audio._music_suppressed, main.audio._dialogue_active, main.audio._paused],
		"actors": ["ticket", "imp", "announcer"].map(func(role: String) -> bool: return world.story_actor(role).is_visible_in_tree()),
		"cast": world.find_children("Cast_*", "Sprite3D", true, false).size(), "view": main.ui.find_children("CutsceneView*", "Control", true, false).size(),
		"save": [Progress.intro_seen, Progress.prologue_seen, Progress.current_region, Progress.photos.size(), Progress.coins, Progress.settings, Progress.arrival_stamps, Progress.achievements],
		"thief": Engine.time_scale, "aboard": rides,
	}


## No ride keeps what a film gave it: all of them run, or none does.
func _as_the_park_is() -> bool:
	var host: Node3D = main.world.ride_host
	for id: String in host.sites:
		var site: Node3D = host.sites[id]
		if site.runs() != host.live or (site.rig.power > 0.0) != host.live: return false
	return not host.sites.is_empty()


func _walks() -> bool:
	return main.modal_kind == "" and main.hud.visible and not main.world.blocked and get_viewport().get_camera_3d() == main.world.camera and main.world.player.visible and not main.world.is_filming()


## Plays the film out; the lens just before it ends.
func _roll(film: Node3D) -> Dictionary:
	var last: Dictionary = {}
	var pace := STEP
	while film.running():
		last = {"at": film.lens.global_position, "size": film.lens.size, "facing": -film.lens.global_basis.z}
		if film.index == film.film.shots.size() - 1 and film._clock > float(film.film.shots[-1].seconds) - 0.4: pace = 0.01
		film.advance(pace)
	return last


func _close_to_walk(last: Dictionary) -> bool:
	var camera: Camera3D = main.world.camera
	return not last.is_empty() and last.at.distance_to(camera.global_position) < HAND_OVER * 10.0 and absf(last.size - camera.size) < 0.1 and last.facing.angle_to(-camera.global_basis.z) < HAND_OVER


## The octopus is asleep while the film is at the other end of the market, and there in
## the very first picture of its own shot, not a third of a second later.
func _check_ride_after_cut(film: Node3D) -> void:
	var host: Node3D = main.world.ride_host
	var shots: Array = film.film.shots
	while film.running() and film.index < 1: film.advance(STEP)
	while host.raise_one(["market_octopus"]): pass
	host._stream(main.world.film_spot)
	_check(not host.sites.market_octopus.visible, "the octopus sleeps while the odds are shown")
	while film.running() and str(shots[film.index].get("around", "")) != "market_octopus": film.advance(STEP)
	_check(host.sites.market_octopus.visible and host.sites.market_octopus.awake, "the octopus is there from the first picture of its shot")


func _advance(film: Node3D, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and film.running():
		film.advance(minf(STEP, left))
		left -= STEP


func _press(film: Node3D, action: String) -> void:
	for down: bool in [true, false]:
		var event := InputMap.action_get_events(action)[0].duplicate() as InputEvent
		event.pressed = down
		film.view._input(event)


func _key(down: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ENTER
	event.keycode = KEY_ENTER
	event.pressed = down
	return event


func _pad(down: bool) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = down
	return event


func _mouse(down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	return event


func _spawn() -> void:
	main = MainScene.instantiate()
	get_tree().root.add_child(main)
	await _frames(4)


func _dispose() -> void:
	main.queue_free()
	await _frames(3)


func _until(ready: Callable, frames: int) -> void:
	for frame in frames:
		if ready.call(): return
		await get_tree().process_frame


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(passed: bool, what: String) -> void:
	if not passed: failures.append(what)
