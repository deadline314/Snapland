extends SceneTree
## The one extra offer (or turn for the worse) each welcome game carries, checked
## through real sessions and real key presses where the timing is what matters.

const Session := preload("res://game/minigames/session.gd")
const Twists := preload("res://game/minigames/welcome_twists.gd")
const PAID := "twist_"

var _failures := 0


func _initialize() -> void:
	# These check exact numbers; test_welcome_pace.gd covers the faster endings.
	Session.welcome_pace = false
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Welcome twist tests need an isolated SNAPLAND_SAVE_PATH")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	await process_frame
	_rules()
	_places()
	_balloon()
	_kite()
	_fountain()
	_crowd()
	_hat()
	_ribbon()
	_pipes()
	_sign()
	_shadow()
	_bubble()
	_bench()
	_melody()
	if _failures == 0: print("PASS: welcome twists")
	quit(1 if _failures > 0 else 0)


func _open(number: int, assisted := false) -> Control:
	var session: Control = Session.new()
	session.size = Vector2(1280, 720)
	root.add_child(session)
	session.set_process(false)
	session.reduced_motion = true
	session.start("game-%03d" % number, assisted)
	return session


func _rules() -> void:
	for definition: Dictionary in Session.definitions():
		var mode := str(definition.mode)
		_expect(Twists.RULES.has(mode), "%s explains its extra pay" % mode)
		_expect(str(Twists.RULES.get(mode, "")).length() <= 24, "%s explains it in one breath" % mode)


## An offer stands beside what it is about, never up by the score and the clock.
func _places() -> void:
	const Feel := preload("res://game/ui/minigame_feel.gd")
	for number in [2, 4, 6, 7, 11]:
		var session := _open(number)
		if number == 2: _key(session, KEY_SPACE)
		if number == 4: _key(session, KEY_Q)
		if number == 6: for beat in 3: session.twist.awarded("ribbon", 100)
		var guard := 0
		while session.twist.offer.is_empty() and guard < 200:
			session._process(0.05)
			guard += 1
		session._process(0.05)
		var spot: Vector2 = session.presentation.offer_spot()
		_expect(not session.twist.offer.is_empty() and session.feel._offer_goal.distance_to(spot) < 48.0, "%s puts its offer where the view says" % session.mode)
		_expect(spot != Feel.OFFER_SPOT and Feel.OFFER_AREA.encloses(Rect2(spot, Vector2.ZERO).grow(Feel.OFFER_TALL * 0.5)), "%s keeps it out of the row on top (%s)" % [session.mode, spot])
		session.queue_free()
	_expect(Feel.beside(Rect2(600, 300, 80, 80)).y < 300.0 and Feel.beside(Rect2(600, 140, 80, 80)).y > 220.0, "over a thing with room above it, under one without")


func _balloon() -> void:
	var session := _open(1)
	_key(session, KEY_ENTER)
	_steps(session, 4)
	_expect(session.twist.push == Vector2.ZERO, "the first two letters fly on a sound balloon")
	session.balloon_delivery_index = 2
	session._award_points("mailbag_2", "第二站", 150)
	var kicked := false
	for step in 80:
		session._process(0.05)
		kicked = kicked or absf(session.twist.push.x) > 100.0
	_expect(session.twist.push.y > 0.0 and kicked, "the third letter flies on a leaking one that kicks sideways")
	_expect(session.twist.offer.contains("漏氣"), "the leak is written on screen")
	var before: int = session.score
	session._award_points("mailbag_3", "第三站", 150)
	_expect(session.score - before > 150, "beating the leak pays for the seconds left")
	session.queue_free()


func _kite() -> void:
	var paid := [0, 0]
	for attempt in 2:
		var session := _open(2)
		if attempt == 1: _key(session, KEY_SPACE)
		for step in 40: session.twist.tick(0.02)
		session._award_points("kite_center_0", "第一環", 100)
		paid[attempt] = session.score
		session.queue_free()
	_expect(paid == [100, 200], "a ring taken at full boost counts twice %s" % str(paid))


func _fountain() -> void:
	var session := _open(3)
	session.fountain_attempts = 2
	session.devil_progress = 2
	session.twist.tick(0.01)
	_expect(session.twist.offer.contains("300"), "two perfect jumps put the third on the table")
	session._award_points("fountain_jump_3", "第三跳", 300)
	_expect(session.score == 600, "three perfect jumps in a row pay twice for the last")
	session.queue_free()


func _crowd() -> void:
	var session := _open(4)
	var model: RefCounted = session.crowd_model
	var guard := 0
	while model.phase != "walk" and guard < 400:
		if model.desired_lane < 0: _key(session, KEY_Q)
		session._process(0.05)
		guard += 1
	_expect(model.phase == "walk", "a direction gets its green light")
	var lane: int = model.signal_lane
	var other := KEY_E if lane == 0 else KEY_Q
	var before: int = session.score
	_key(session, other)
	_expect(session.score == before, "changing early earns nothing extra")
	_key(session, KEY_Q if lane == 0 else KEY_E)
	guard = 0
	while model.phase == "walk" and model.WALK_DURATION - model.phase_time > Twists.SWITCH_WINDOW - 0.05 and guard < 400:
		session._process(0.02)
		guard += 1
	_key(session, other)
	_expect(session.score >= before + 30, "changing on the last blink pays")
	guard = 0
	while model.phase == "walk" and guard < 60:
		session._process(0.02)
		guard += 1
	session._process(0.02)
	_expect(model.phase != "clearance", "and skips the wait between the lights (%s)" % model.phase)
	session.queue_free()


func _hat() -> void:
	var totals := [0, 0]
	for attempt in 2:
		var session := _open(5)
		var guard := 0
		while session.hat_model.snapshot().ledger[0].status == "waiting" and guard < 900:
			var state: Dictionary = session.hat_model.snapshot()
			for hat: Dictionary in state.hats:
				if not hat.active or hat.resolved: continue
				session.hat_model.set_target_x(float(hat.landing_x))
				if float(state.catch_window) <= 0.0 and float(hat.eta) <= (0.29 if attempt == 0 else 0.1):
					_key(session, KEY_SPACE)
				break
			session._process(0.01)
			guard += 1
		for event: Dictionary in session.score_events:
			if str(event.key).begins_with(PAID): totals[attempt] += int(event.amount)
		session.queue_free()
	_expect(totals == [0, 40], "only a hand put out at the last moment is paid extra %s" % str(totals))


func _ribbon() -> void:
	var session := _open(6)
	for beat in 3: session._award_points("ribbon_gesture_%d" % beat, "拍", 100)
	_expect(session.score == 300, "the first three beats pay as printed")
	for step in 30: session.twist.tick(0.02)
	_expect(session.twist.dim > 0.9, "then the lights go down")
	session._award_points("ribbon_gesture_3", "拍", 100)
	_expect(session.score == 500, "a precise beat in the dark counts twice")
	session.twist.pressed(&"ribbon_miss")
	for step in 60: session.twist.tick(0.02)
	_expect(session.twist.dim < 0.1, "one slip brings the lights back")
	session.queue_free()


func _pipes() -> void:
	var session := _open(7)
	_steps(session, 40)
	for cell in [0, 4, 6, 15]: session._rotate_pipe_index(cell)
	session._process(0.05)
	var left: int = session.twist.paid
	_expect(left > 200 and left < 300, "the water meter ran while the pipes were turned (%d)" % left)
	_steps(session, 60)
	_expect(session.score == int(session.pipe_model.snapshot().score) + left, "what was left on it is paid")
	session.queue_free()


func _sign() -> void:
	var session := _open(8)
	_expect(session.sign_model.pull == 0.0, "both chains hold at first")
	session._award_points("sign_stage_1", "第一段", 100)
	_expect(session.score == 100, "and pay as printed")
	session.sign_model.stage = Twists.CHAIN_STAGE
	session.twist.tick(0.02)
	_expect(session.sign_model.pull > 0.0, "one snaps for the last stretch")
	session._award_points("sign_stage_5", "第五段", 100)
	_expect(session.score == 250, "which pays half as much again")
	session.queue_free()


func _shadow() -> void:
	var paid := [0, 0]
	for attempt in 2:
		var session := _open(9)
		for step in (10 if attempt == 0 else 400): session.twist.tick(0.02)
		session._award_points("shadow_round_1", "第一輪", 500)
		paid[attempt] = session.score - 500
		session.queue_free()
	_expect(paid[0] > paid[1] and paid[1] > 0, "a bulb caught early pays more %s" % str(paid))


func _bubble() -> void:
	var session := _open(10)
	_expect(session.twist._tight_pay(0.25) == 30 and session.twist._tight_pay(1.0) == 0, "a smaller bubble is worth more")
	session.queue_free()


func _bench() -> void:
	var session := _open(11)
	var model: RefCounted = session.bench_model
	_expect(model.fickle, "the last table has a guest who changes his mind")
	model.level = 2
	model._start_level()
	var asked: String = model._rule_text(model.active_rules)
	model.select_seat(0)
	model.select_seat(1)
	for step in 8: model.step(0.1)
	_expect(model._rule_text(model.active_rules) != asked, "he does so after the first swap")
	_expect(model.optimal_moves < 8, "and the table can still be solved (%d)" % model.optimal_moves)
	session.queue_free()


func _melody() -> void:
	var session := _open(12)
	var model: RefCounted = session.melody_model
	var guard := 0
	while model._listen_index < 2 and guard < 600:
		session._process(0.02)
		guard += 1
	_key(session, KEY_SPACE)
	_expect(model.phase == "ready" and model.bold > 0.2, "the demonstration can be cut short (%.2f)" % model.bold)
	while model.phase != "active" or model._input_clock < model._expected_input_time:
		session._process(0.01)
	var note := int(model.PHRASES[0][0])
	_key(session, KEY_1 + note)
	_expect(model.score > model.PRECISE_SCORE, "and what was not heard pays extra (%d)" % model.score)
	_steps(session, 6)
	var wrong := (int(model.PHRASES[0][1]) + 1) % 4
	_key(session, KEY_1 + wrong)
	_expect(model.bold == 0.0, "until the first wrong note")
	session.queue_free()


func _steps(session: Control, count: int) -> void:
	for step in count: session._process(0.05)


func _key(session: Control, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	session._unhandled_input(event)


func _expect(condition: bool, message: String) -> void:
	if condition: return
	_failures += 1
	push_error("FAIL: " + message)
