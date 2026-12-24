extends SceneTree
## The twelve welcome games start slower than they were written and end faster,
## go easier on somebody who keeps losing, and never outlast a minute.

const Session := preload("res://game/minigames/session.gd")
const Ribbon := preload("res://game/minigames/ribbon_rhythm_model.gd")
const LONGEST := 60.0
## Nobody can lose these two: they wait for the player instead of a clock.
const PATIENT := ["game-011", "game-012"]

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Welcome pace tests need an isolated SNAPLAND_SAVE_PATH")
		quit(1)
		return
	Session.welcome_pace = true
	for number in range(1, 13):
		var id := "game-%03d" % number
		Session.losses.clear()
		_speeds_up(id)
		_eases(id)
		_ends(id)
	_ribbon_music()
	_easier_puzzles()
	Session.losses.clear()
	if _failures == 0: print("PASS: welcome pace")
	quit(1 if _failures > 0 else 0)


func _open(id: String) -> Control:
	var session: Control = Session.new()
	session.size = Vector2(1280, 720)
	root.add_child(session)
	session.set_process(false)
	session.reduced_motion = true
	session.start(id)
	if session.mode == "balloon_delivery": session._launch_balloon()
	return session


## How much of the game goes by in one real second.
func _speed(session: Control) -> float:
	# The picture that is taken on the way stops the world for a moment; not here.
	session._sync_strip()
	session.feel._stop = 0.0
	session.feel._slow = 0.0
	var before := _clock(session)
	var real: float = session.elapsed
	# One frame, and a short one: some models refuse more than a twentieth of a second.
	session._process(0.04)
	_expect(is_equal_approx(session.elapsed - real, 0.04), "%s keeps the round clock real" % session.mode)
	return (_clock(session) - before) / 0.04


func _clock(session: Control) -> float:
	match str(session.mode):
		"kite_rings": return session.kite_model.elapsed
		"crowd_traffic": return session.crowd_model.elapsed
		"hat_catching": return session.hat_model.elapsed
		"sign_balance": return session.sign_model.elapsed
		"melody_memory": return session.melody_model.elapsed
		"bubble_photo": return session.bubble_model.round_elapsed
		# The puzzles run on the real clock; what runs out faster is their extra pay.
		"flower_pipes", "shadow_alignment", "bench_swap": return session.twist._clock
	return session.phase


## Puts the round on its last step without playing it.
func _skip_to_last(session: Control) -> void:
	match str(session.mode):
		"balloon_delivery": session.balloon_delivery_index = 2
		"kite_rings":
			session.kite_model.ring_index = 4
			session.count = 4
		"fountain_timing":
			session.fountain_attempts = 2
			session.phase = session.FountainJumpModelScript.phrase_start(2)
		"crowd_traffic": session.count = 5
		"hat_catching": session.count = 5
		"flower_pipes": session.pipe_model.order_index = 2
		"sign_balance": session._sign_stage_cursor = 6
		"shadow_alignment": session.shadow_model.round = 2
		"bubble_photo": session._bubble_photo_cursor = 2
		"bench_swap": session.bench_model.level = 2
		"melody_memory": session.melody_model.completed_phrases = 2


func _speeds_up(id: String) -> void:
	if id == "game-006": return
	var session := _open(id)
	if session.mode == "flower_pipes": session._process(0.01)
	var first := _speed(session)
	_skip_to_last(session)
	if session.mode == "flower_pipes": session._process(0.01)
	var last := _speed(session)
	_expect(absf(first - Session.PACE[0]) < 0.001, "%s starts gently (%.3f)" % [id, first])
	_expect(absf(last - Session.PACE[3]) < 0.001, "%s ends fast (%.3f)" % [id, last])
	session.queue_free()


func _eases(id: String) -> void:
	var session := _open(id)
	var usual: float = session._pace
	session._finish(false)
	session.queue_free()
	_expect(int(Session.losses.get(id, 0)) == 1, id + " remembers the loss")
	Session.losses[id] = 9
	session = _open(id)
	_expect(absf(usual - session._pace - Session.EASE * Session.EASE_MOST) < 0.001, id + " goes easier after losses, up to a point")
	session._finish(true)
	_expect(int(Session.losses[id]) == 0, id + " is itself again after a win")
	session.queue_free()


## Left alone, and at its slowest, a round is over within the minute.
func _ends(id: String) -> void:
	if id in PATIENT: return
	Session.losses[id] = 3
	var session := _open(id)
	var spent := 0.0
	while not session.ended and spent < LONGEST + 1.0:
		session._process(0.1)
		spent += 0.1
	_expect(session.ended and spent <= LONGEST + 0.11, "%s ends within a minute (%.1f)" % [id, spent])
	session.queue_free()
	Session.losses.clear()


func _ribbon_music() -> void:
	var gaps := Ribbon.STEP_GAPS
	_expect(gaps.size() == Ribbon.GESTURES.size() - 1 and gaps[0] > Ribbon.BEAT_INTERVAL and gaps[-1] < Ribbon.BEAT_INTERVAL, "the dance starts slow and ends fast")
	for index in range(1, gaps.size()): _expect(gaps[index] <= gaps[index - 1], "the dance never slows down again")
	_expect(is_equal_approx(Ribbon.cue_time(7), Ribbon.FIRST_BEAT_TIME + 7.0 * Ribbon.BEAT_INTERVAL), "and takes as long as before")


## A slower clock would not help with a puzzle, so losing makes the puzzle smaller.
func _easier_puzzles() -> void:
	var pipes := _open("game-007")
	var par := int(pipes.pipe_model.orders[0].turn_par)
	pipes.queue_free()
	var lamp := _open("game-009")
	var limit := float(lamp.shadow_model.snapshot().normal_error_limit)
	var fine := float(lamp.shadow_model.snapshot().perfect_error_limit)
	lamp.queue_free()
	Session.losses["game-007"] = 3
	Session.losses["game-009"] = 3
	pipes = _open("game-007")
	_expect(int(pipes.pipe_model.orders[0].turn_par) == par - 2, "two of the four pipes already lie right, and the par knows")
	_expect(not bool(pipes.pipe_model.snapshot().connected), "the water still has to be connected")
	pipes.queue_free()
	lamp = _open("game-009")
	_expect(float(lamp.shadow_model.snapshot().normal_error_limit) > limit * 1.3, "the shadow may be further off")
	_expect(is_equal_approx(float(lamp.shadow_model.snapshot().perfect_error_limit), fine), "but perfect stays perfect")
	lamp.queue_free()


func _expect(condition: bool, label: String) -> void:
	if condition: return
	_failures += 1
	push_error("FAIL: " + label)
	print("FAIL: " + label)
