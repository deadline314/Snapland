extends SceneTree
## Every minigame is one strip of four pictures (design/08-photo-park/one-strip.md):
## the round speeds up inside a minute, losing slows the next one, and any arcade
## game can go on until its film is used up.
const Session := preload("res://game/minigames/session.gd")
const Catalog := preload("res://game/core/game_catalog.gd")
const Scripts := preload("res://game/core/arcade_scripts.gd")
const Base := preload("res://game/minigames/arcade/arcade_driver.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const STEP := 1.0 / 30.0
var failures: Array[String] = []


func _init() -> void: _run.call_deferred()


func _check(ok: bool, text: String) -> void:
	if not ok: failures.append(text)


func _run() -> void:
	_check(Session.PACE.size() == Base.FRAMES, "one speed for each picture")
	for index in 3: _check(Session.PACE[index + 1] > Session.PACE[index], "every picture is faster than the one before")
	var real := 0.0
	for pace: float in Session.PACE: real += 0.25 / pace
	_check(absf(real - 1.0) < 0.02, "the four speeds keep the round as long as it was (%.3f)" % real)
	var played := 0
	for definition: Dictionary in _games():
		if not bool(definition.get("arcade", false)): continue
		played += 1
		_endless(definition)
	_check(played >= 100, "the arcade games were tried (%d)" % played)
	await _rounds()
	if failures.is_empty(): print("PASS: one strip of four pictures holds every minigame together")
	else:
		for text in failures: push_error("Photo strip: " + text)
	quit(0 if failures.is_empty() else 1)


## Nobody plays: three rolls, three pictures, over. Then points keep coming in and
## it must still run long after an ordinary round would have ended.
func _endless(definition: Dictionary) -> void:
	var game: Base = Scripts.resolve(str(definition.mode)).new()
	game.endless = true
	game.round_seed = 7
	game.reset(false, "day")
	var id := str(definition.id)
	_check(game.round_seconds > 1000.0 and int(game.thresholds[0]) > 0, id + " has no end of its own")
	for number in 60 * 30:
		if game.stage == "done": break
		game.step(STEP)
		game.consume_notes()
	var state := game.snapshot()
	_check(bool(state.ended) and game.films == 0 and game.play_time < 40.0, "%s: an unplayed run uses up its film (%.1f s)" % [id, game.play_time])
	_check(not bool(state.ordinary_eligible) and not bool(state.devil), id + ": an open-ended run hands out no album sticker")
	game.reset(false, "day")
	_check(game.films == Base.STRIP_FILMS and game.strip_frame == 0, id + " starts again with new film")
	var price := game.frame_goal
	for number in 130 * 30:
		if game.stage == "done": break
		if game.stage == "play" and game.score < game.frame_goal: game.score = game.frame_goal
		game.step(STEP)
		game.consume_notes()
	_check(game.strip_kept >= 9 and game.films == Base.STRIP_FILMS and game.stage == "play", "%s goes on as long as the pictures come out (%d)" % [id, game.strip_kept])
	_check(game.frame_goal - game._frame_from > price, id + ": later pictures ask for more")
	_check(is_equal_approx(game.heat(), 1.0), id + " stays at its hottest")
	_check(int(game.score_summary(false).total) == game.strip_kept and game.medal() == 2, id + " counts pictures")


func _rounds() -> void:
	var id := ""
	for definition: Dictionary in _games():
		if bool(definition.get("arcade", false)):
			id = str(definition.id)
			break
	Session.losses.clear()
	var flashes: Array[int] = []
	var paces: Array[float] = []
	var session := _open(id, false)
	session.frame_taken.connect(func(index: int) -> void: flashes.append(index))
	session.pace_changed.connect(func(pace: float) -> void: paces.append(pace))
	_check(session.strip.visible and not session.strip._cells.is_empty(), "somebody is in the strip")
	await _play(session)
	_check(flashes == [0, 1, 2, 3], "four pictures a round: %s" % str(flashes))
	_check(paces.size() == 3 and paces[2] > paces[1] and paces[1] > paces[0], "the round gets faster: %s" % str(paces))
	_check(int(Session.losses.get(id, 0)) == 1, "the loss is remembered")
	var first := session._pace
	session.queue_free()
	session = _open(id, false)
	_check(session._pace < Session.PACE[0], "after a loss the next round is gentler")
	_check(first > session._pace, "and starts slowly again")
	session.score = 0
	session.queue_free()
	session = _open(id, true)
	_check(session.strip.films == Base.STRIP_FILMS, "the open-ended run shows its film")
	var ended := []
	session.finished.connect(func(result: Dictionary) -> void: ended.append(result))
	await _play(session)
	_check(ended.size() == 1 and ended[0].has("strip") and int(ended[0].strip.kept) == 0, "it ends by itself and says how many pictures came out")
	session.queue_free()
	Session.losses.clear()


func _open(id: String, endless: bool) -> Session:
	var session := Session.new()
	session.endless = endless
	session.strip_person = "harbor:2"
	root.add_child(session)
	session.start(id)
	session.set_process(false)
	return session


func _play(session: Session) -> void:
	for number in 90 * 30:
		if session.ended: break
		session._process(STEP)
	await process_frame


func _games() -> Array:
	var found := []
	for zone: String in ["welcome", "harbor", "candy", "nightmarket", "circus", "toy", "garden", "hotel", "sky", "cinema"]: found.append_array(Catalog.definitions(zone))
	return found
