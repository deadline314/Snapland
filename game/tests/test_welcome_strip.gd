extends SceneTree
## The medals of the twelve welcome games, and the open-ended run of the ones that can
## go on lap after lap until their film is gone, by the same rule as every arcade game (design/08-photo-park/one-strip.md).

const Session := preload("res://game/minigames/session.gd")
const Driver := preload("res://game/minigames/arcade/arcade_driver.gd")
const Medals := preload("res://game/minigames/welcome_medals.gd")
const Variety := preload("res://game/core/park_variety.gd")
const ProgressScript := preload("res://game/core/progress.gd")
## Puzzles with one answer each, and the two that wait for the player.
const ONCE := ["flower_pipes", "shadow_alignment", "bench_swap", "melody_memory"]
const STEP := 1.0 / 20.0

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Welcome strip tests need an isolated SNAPLAND_SAVE_PATH")
		quit(1)
		return
	var laps := 0
	for number in range(1, 13):
		var session := _open("game-%03d" % number, false)
		var mode := str(session.mode)
		_medals_are_announced(session)
		session.queue_free()
		_expect(Session.can_go_on(mode) != (mode in ONCE), mode + " is offered only where another lap means something")
		if not Session.can_go_on(mode): continue
		laps += 1
		_nobody_plays("game-%03d" % number)
		_keeps_going("game-%03d" % number)
	_expect(laps == 8, "eight of the twelve go on")
	_medals_follow_the_round()
	_help_earns_the_medal_only()
	_rewards_come_once()
	_passing_is_remembered()
	if _failures == 0: print("PASS: welcome strip")
	quit(1 if _failures > 0 else 0)


func _open(id: String, endless := true) -> Control:
	var session: Control = Session.new()
	session.size = Vector2(1280, 720)
	session.endless = endless
	root.add_child(session)
	session.set_process(false)
	session.reduced_motion = true
	session.start(id)
	if session.mode == "balloon_delivery": session._launch_balloon()
	return session


## Before the first move: what each medal asks for, and that gold is still open.
func _medals_are_announced(session: Control) -> void:
	var mode := str(session.mode)
	_expect(Medals.has(mode) and Medals.reach(session) == 3, mode + " starts with the gold still open")
	for word: String in ["銅牌", "銀牌", "金牌"]: _expect(str(session.score_summary().rule).contains(word), "%s says how to get the %s" % [mode, word])
	session._refresh_hud(true)
	_expect(session.minigame_hud._progress.text.ends_with("還能拿金牌"), mode + " shows the medal still open: " + session.minigame_hud._progress.text)
	_expect(int(session.score_summary().medal) == 0, mode + " has given nothing yet")


## One round of each kind, by the counts the games keep themselves: [game, counts, medal].
func _medals_follow_the_round() -> void:
	for row: Array in [
		["game-001", "", {"mistakes": 0}, 3], ["game-001", "", {"mistakes": 2}, 2], ["game-001", "", {"mistakes": 3}, 1],
		["game-002", "kite_model", {"center_hits": 5}, 3], ["game-002", "kite_model", {"center_hits": 5, "rescues_used": 1}, 2], ["game-002", "kite_model", {"center_hits": 3}, 2], ["game-002", "kite_model", {"center_hits": 2}, 1],
		["game-004", "crowd_model", {"score": 430}, 3], ["game-004", "crowd_model", {"score": 380}, 2], ["game-004", "crowd_model", {"score": 370}, 1],
		["game-005", "hat_model", {"center_catches": 6, "caught": 6}, 3], ["game-005", "hat_model", {"center_catches": 4, "caught": 4, "misses": 2}, 2], ["game-005", "hat_model", {"center_catches": 3, "caught": 6}, 1],
		["game-006", "ribbon_model", {"correct_count": 8, "precise_count": 8}, 3], ["game-006", "ribbon_model", {"correct_count": 7, "precise_count": 7, "error_count": 1}, 2], ["game-006", "ribbon_model", {"correct_count": 6}, 1],
		["game-007", "", {"move_count": 19}, 3],
		["game-008", "sign_model", {"safe_stages": 7, "precise_stages": 7}, 3], ["game-008", "sign_model", {"safe_stages": 6, "precise_stages": 6}, 2], ["game-008", "sign_model", {"safe_stages": 5}, 1],
		["game-009", "shadow_model", {"qualified_count": 3, "perfect_count": 3}, 3], ["game-009", "shadow_model", {"qualified_count": 3, "perfect_count": 1}, 2], ["game-009", "shadow_model", {"qualified_count": 2, "perfect_count": 2, "misses": 1}, 1],
		["game-012", "melody_model", {}, 3], ["game-012", "melody_model", {"close_notes": 1}, 2], ["game-012", "melody_model", {"error_count": 1}, 2], ["game-012", "melody_model", {"error_count": 2}, 1],
	]:
		var session := _open(row[0], false)
		var counts: Object = session if row[1] == "" else session.get(row[1])
		for key: String in row[2]: counts.set(key, row[2][key])
		var devil: bool = row[3] == 3
		_expect(Medals.earned(session, true, devil) == row[3], "%s %s comes to %d (%d)" % [row[0], row[2], row[3], Medals.earned(session, true, devil)])
		_expect(Medals.earned(session, false, false) == 0, str(row[0]) + " gives no medal for a lost round")
		session.queue_free()
	_expect(Variety.medal_of({"success": true, "score_summary": {"medal": 2}}) == 2, "the park counts a silver of the welcome games as silver")


## With help the gold can be reached, the little devil's sticker cannot.
func _help_earns_the_medal_only() -> void:
	var session := _open("game-001", false)
	var results: Array = []
	session.finished.connect(func(result: Dictionary) -> void: results.append(result))
	session.assisted = true
	session._finish(true, false)
	session._process(5.0)
	_expect(results.size() == 1 and int(results[0].score_summary.medal) == 3 and not bool(results[0].devil), "a clean round with help is a gold without the devil's sticker")
	session.queue_free()


## A lost round gives the sticker too, so passing is noted on its own, and pays nothing.
func _passing_is_remembered() -> void:
	var progress := root.get_node("Progress")
	progress.reset_progress()
	_expect(not progress.has_passed("game-002"), "nobody has passed a game they never played")
	progress.complete_game("game-002", false)
	_expect(not progress.has_passed("game-002"), "a lost round does not open the run")
	var coins := int(progress.coins)
	progress.record_field_result(ProgressScript.pass_record("game-002"), 1, 0)
	_expect(progress.has_passed("game-002") and int(progress.coins) == coins, "a passed round opens it and pays nothing by itself")
	progress.load_progress()
	_expect(progress.has_passed("game-002") and not progress.has_passed("game-001"), "the note is still there after closing the game")
	progress.complete_game("game-003", true)
	_expect(progress.has_passed("game-003"), "whoever has the devil's sticker from before has passed")


## Three rolls, three pictures, over: once, and with nothing for the album.
func _nobody_plays(id: String) -> void:
	var session := _open(id)
	var results: Array = []
	session.finished.connect(func(result: Dictionary) -> void: results.append(result))
	var spent := 0.0
	while results.is_empty() and spent < 120.0:
		# Points a game hands out by itself must not carry the run.
		session._process(STEP)
		spent += STEP
	_expect(results.size() == 1, "%s ends when the film is gone (%.0f s)" % [id, spent])
	if results.is_empty(): return
	_expect(results[0].has("strip") and int(results[0].strip.medal) == Driver.strip_medal(int(results[0].strip.kept)), id + " says how many pictures came out")
	_expect(not bool(results[0].devil) and not bool(results[0].ordinary_eligible), id + " hands out no album sticker")
	_expect(bool(results[0].score_summary.strip) and int(results[0].score_summary.total) == int(results[0].strip.kept), id + " counts pictures on the result page")
	session._process(1.0)
	_expect(results.size() == 1, id + " reports once")
	session._retry_from_hud()
	_expect(int(session._film.films) == Driver.STRIP_FILMS and session.score == 0 and not session.ended, id + " starts again with new film")
	session.queue_free()


## Enough points every time: the run outlasts an ordinary round, faster and dearer.
func _keeps_going(id: String) -> void:
	var session := _open(id)
	var first_price := int(session._film.frame_goal)
	var first_pace: float = session._pace
	var top := 0
	var spent := 0.0
	while int(session._film.strip_kept) < 14 and not session.ended and spent < 400.0:
		if session.score < int(session._film.frame_goal): session.score = int(session._film.frame_goal)
		session._process(STEP)
		# Groups nobody lets across cost points, so here only the lap itself is watched.
		_expect(session.score >= top - (Session.DETOUR_COST * 6 if session.mode == "crowd_traffic" else 0), id + " keeps its points from lap to lap")
		top = session.score
		spent += STEP
	_expect(int(session._film.strip_kept) == 14 and int(session._film.films) == Driver.STRIP_FILMS, "%s goes on as long as the pictures come out (%d)" % [id, int(session._film.strip_kept)])
	_expect(session._lap >= 1, id + " began another lap")
	_expect(int(session._film.frame_goal) - int(session._film.from) > first_price, id + ": later pictures ask for more")
	_expect(session._pace > first_pace + 0.3, "%s gets faster (%.2f to %.2f)" % [id, first_pace, session._pace])
	session.queue_free()


func _rewards_come_once() -> void:
	var progress := root.get_node("Progress")
	progress.reset_progress()
	var record: String = ProgressScript.strip_record("game-001")
	_expect(progress.best_strip("game-001") == 0, "a save from before has no record and opens fine")
	var coins := int(progress.coins)
	var first: Dictionary = progress.record_field_result(record, 9, Driver.strip_medal(9))
	_expect(bool(first.saved) and int(first.coins) > 0 and int(progress.coins) == coins + int(first.coins), "nine pictures pay the first two rewards")
	_expect(int(progress.record_field_result(record, 9, 2).coins) == 0, "the same again pays nothing")
	_expect(int(progress.record_field_result(record, 14, 3).coins) > 0 and progress.best_strip("game-001") == 14, "the third reward comes at fourteen")


func _expect(condition: bool, label: String) -> void:
	if condition: return
	_failures += 1
	if _failures < 30:
		push_error("FAIL: " + label)
		print("FAIL: " + label)
