extends SceneTree
## The first twelve games change from play to play (welcome_deals.gd): seed 0 is the
## authored round, the same seed is always the same round, and every round that is
## dealt can be won: the puzzles by their own answer, the rest by a steady player.

const Session := preload("res://game/minigames/session.gd")
const Deals := preload("res://game/minigames/welcome_deals.gd")
const Crossing := preload("res://game/minigames/crowd_traffic_model.gd")
const STEP := 1.0 / 30.0
const LOOKS := 24
const PLAYS := 5
## What tells two rounds of a game apart.
const LAYOUT := {
	"balloon_delivery": ["", ["balloon_route", "balloon_weather", "balloon_drift"], []],
	"kite_rings": ["kite_model", ["ring_height", "gust_shift"], ["RING_HEIGHT"]],
	"fountain_timing": ["FountainJumpModelScript", ["phrases"], ["PHRASES"]],
	"crowd_traffic": ["crowd_model", ["arrival_times", "arrival_lanes"], ["ARRIVAL_TIMES", "ARRIVAL_LANES"]],
	"hat_catching": ["hat_model", ["spawn_x", "initial_vx", "gust_directions", "wind_directions"], ["SPAWN_X", "INITIAL_VX", "GUST_DIRECTIONS", "WIND_DIRECTIONS"]],
	"ribbon_rhythm": ["RibbonRhythmModelScript", ["gestures"], ["GESTURES"]],
	"flower_pipes": ["pipe_model", ["orders"], ["DEFAULT_ORDERS"]],
	"sign_balance": ["sign_model", ["wind_directions", "wind_strengths", "target_angles"], ["WIND_DIRECTIONS", "WIND_STRENGTHS", "TARGET_ANGLES"]],
	"shadow_alignment": ["shadow_model", ["round_solutions", "round_start_offsets"], ["ROUND_SOLUTIONS", "ROUND_START_OFFSETS"]],
	"bubble_photo": ["bubble_model", ["best_pose_times", "wind_signs", "walks", "mirrored"], ["BEST_POSE_TIMES", "BUBBLE_WIND_SIGN"]],
	"bench_swap": ["bench_model", ["levels"], ["LEVELS"]],
	"melody_memory": ["melody_model", ["phrases", "rhythms"], ["PHRASES", "RHYTHMS"]],
}

var _failures := 0
var _held := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Welcome deal tests need an isolated SNAPLAND_SAVE_PATH")
		quit(1)
		return
	for number in range(1, 13):
		var id := "game-%03d" % number
		_first_time_is_the_authored_round(id)
		_every_seed_is_its_own_round(id)
		_retrying_deals_again(id)
		for seed_value in range(1, PLAYS + 1): _can_be_won(id, seed_value)
	_every_crossing_is_fair()
	_leave_the_dance_floor()
	if _failures == 0: print("PASS: welcome deals")
	quit(1 if _failures > 0 else 0)


func _open(id: String, seed_value: int, vary := false) -> Control:
	var session: Control = Session.new()
	session.size = Vector2(1280, 720)
	session.round_seed = seed_value
	session.vary = vary
	root.add_child(session)
	session.set_process(false)
	session.reduced_motion = true
	session.start(id)
	if session.mode == "balloon_delivery": session._launch_balloon()
	return session


func _layout(session: Control) -> String:
	var row: Array = LAYOUT[session.mode]
	var owner: Object = session if row[0] == "" else session.get(row[0])
	return str(row[1].map(func(key: String) -> Variant: return owner.get(key)))


func _first_time_is_the_authored_round(id: String) -> void:
	var session := _open(id, 0)
	var row: Array = LAYOUT[session.mode]
	if row[0] != "":
		var owner: Object = session.get(row[0])
		for index in row[2].size(): _expect(str(owner.get(row[1][index])) == str(owner.get(row[2][index])), "%s starts with the authored %s" % [id, row[2][index]])
	else: _expect(session.balloon_route == [0, 1, 2] and session.balloon_weather == 0.0 and session.balloon_drift == 0.0, id + " starts with the authored trip")
	session.reset_round()
	_expect(session.round_seed == 0, id + " keeps the first round while the player is still learning it")
	session.free()


func _every_seed_is_its_own_round(id: String) -> void:
	var seen := {}
	for seed_value in LOOKS:
		var session := _open(id, seed_value)
		var layout := _layout(session)
		seen[layout] = true
		session.reset_round()
		_expect(_layout(session) == layout, "%s deals seed %d the same way twice" % [id, seed_value])
		session.free()
	_expect(seen.size() >= LOOKS * 3 / 4, "%s: %d different rounds out of %d" % [id, seen.size(), LOOKS])


func _retrying_deals_again(id: String) -> void:
	seed(163)
	var session := _open(id, 0, true)
	var seen := {_layout(session): true}
	for again in 5:
		session.reset_round()
		seen[_layout(session)] = true
	_expect(session.round_seed != 0 and seen.size() >= 4, "%s is another round after a retry (%d of 6)" % [id, seen.size()])
	session.free()


func _can_be_won(id: String, seed_value: int) -> void:
	var session := _open(id, seed_value)
	var label := "%s seed %d" % [id, seed_value]
	match str(session.mode):
		"flower_pipes": _pipes(session.pipe_model, label)
		"bench_swap": _bench(session.bench_model, label)
		"shadow_alignment": _shadow(session.shadow_model, label)
		"melody_memory": _melody(session.melody_model, label)
		_:
			var spent := 0.0
			while not session.ended and spent < 90.0:
				_steady(session)
				session._process(STEP)
				spent += STEP
			for code: int in _held.keys(): _key(session, code, false)
			_expect(session.won, "%s: a steady player gets through (score %d, mistakes %d)" % [label, session.score, session.mistakes])
	session.free()


## Slow eyes get everybody across, quick ones get the gold, on both streets.
func _every_crossing_is_fair() -> void:
	for row: Array in Deals.CROSSINGS:
		for street in 2:
			var late := _cross(row, street, 0.35)
			var quick := _cross(row, street, 0.0)
			_expect(late > 0 and late < Crossing.DEVIL_SCORE and quick >= Crossing.DEVIL_SCORE, "crossing %s from street %d: %d late, %d quick" % [row, street, late, quick])


## The score of somebody who follows the hint `lag` seconds later, or 0.
func _cross(row: Array, street: int, lag: float) -> int:
	var model: RefCounted = Crossing.new()
	var times: Array[float] = []
	var lanes: Array[int] = []
	times.assign(row[0])
	lanes.assign(row[1].map(func(lane: int) -> int: return lane ^ street))
	model.arrival_times = times
	model.arrival_lanes = lanes
	model.reset(false)
	var asked := -1
	var due := 0.0
	var spent := 0.0
	while not model.finished and spent < 40.0:
		var wanted := int(model.snapshot().recommended_lane)
		if wanted != asked: due = spent + lag
		asked = wanted
		if wanted >= 0 and wanted != model.desired_lane and spent >= due: model.request_lane(wanted)
		model.step(0.05)
		spent += 0.05
	return model.score if model.finished and model.safe_count == 6 else 0


## Turning every pipe to its place takes exactly the turns the order asks for.
func _pipes(model: RefCounted, label: String) -> void:
	while not model.ended:
		var order: Dictionary = model.orders[model.order_index]
		var turns := 0
		_expect(not model.connected and not model._all_targets_reached(), "%s: %s starts broken" % [label, order.id])
		for cell in 16:
			while not model.connected and model.cells[cell] != int(order.solution_cells[cell]) and turns < 48:
				model.rotate(cell)
				turns += 1
		_expect(model.connected and turns <= int(order.turn_par), "%s: %s is watered in %d turns of %d" % [label, order.id, turns, int(order.turn_par)])
		if not model.connected: return
		while model.connected and not model.ended: model.step(0.2)


func _bench(model: RefCounted, label: String) -> void:
	var swaps := 0
	for table in 3:
		model.active_rules = model.levels[table].rules
		_expect(model._shortest_solution(model.levels[table].initial) == table + 1, "%s: table %d is %d swaps from done" % [label, table + 1, table + 1])
	model.active_rules = model.levels[0].rules
	while not model.finished and swaps < 30:
		var pair: Array[int] = model._next_optimal_swap()
		if pair.is_empty(): break
		model.select_seat(pair[0])
		model.select_seat(pair[1])
		swaps += 1
		for beat in 3: model.step(0.2)
	_expect(model.finished and model.devil, "%s: every table is seated within its swaps (%d)" % [label, swaps])
	for rule: Dictionary in model.levels[2].rules: _expect(model._rule_text([rule]).contains(model.GUESTS[int(rule.get("guest", rule.get("a", 0)))]), label + ": the note names the right guest")


func _shadow(model: RefCounted, label: String) -> void:
	for wall in 3:
		var limit: float = model.snapshot().normal_error_limit
		_expect(float(model.snapshot().shape_error) > limit, "%s: wall %d still needs moving" % [label, wall + 1])
		var place: Vector2 = model.round_solution(wall)
		model._set_lamp_position(place)
		_expect(model.lamp_position.is_equal_approx(place), "%s: the lamp reaches wall %d" % [label, wall + 1])
		model.capture()
	_expect(model.success and model.devil, label + ": all three shadows fit")


func _melody(model: RefCounted, label: String) -> void:
	var spent := 0.0
	while not model.ended and spent < 120.0:
		model.step(0.02)
		spent += 0.02
		if model.phase == "active" and (not model._has_input_anchor or model._input_clock >= model._expected_input_time - 0.011): model.play_note(model.phrases[model.phrase_index][model.input_index])
	_expect(model.success and model.error_count == 0, "%s: the tune can be played back (%d wrong)" % [label, model.error_count])


## Somebody who watches the screen, a little ahead of time and without a slip.
func _steady(session: Control) -> void:
	match str(session.mode):
		"balloon_delivery":
			var goal: Vector2 = session.target
			var thorn: Vector2 = session._balloon_hazard_at(session.phase + 0.5)
			var way: Vector2 = goal - session.p
			var toward := signf(way.x)
			# Round the urchin on the side the balloon is already on.
			if absf(session.p.y - thorn.y) < 125.0 and (thorn.x - session.p.x) * toward > -70.0 and (thorn.x - session.p.x) * toward < 230.0 and (goal.x - thorn.x) * toward > 0.0 and way.length() > 90.0:
				way = Vector2(60.0 * toward, 200.0 if session.p.y > thorn.y else -200.0)
			var near: float = session.p.distance_to(goal)
			_keys(session, {KEY_LEFT: way.x < -16.0, KEY_RIGHT: way.x > 16.0, KEY_UP: way.y < -16.0, KEY_DOWN: way.y > 16.0, KEY_SPACE: near < 34.0 or (near < 100.0 and session.velocity.length() > 110.0)})
		"kite_rings":
			var kite: RefCounted = session.kite_model
			var goal: float = kite.ring_height[kite.ring_index] if kite.ring_index < 5 else 390.0
			var climb: float = (kite.height - goal) * 0.024 - kite.vy * 0.014
			_keys(session, {KEY_UP: climb > 0.3, KEY_DOWN: climb < -0.3})
		"fountain_timing":
			_keys(session, {KEY_SPACE: session.fountain_attempts < 3 and absf(session.phase - session._fountain_beat_time(session.fountain_attempts)) < 0.03})
		"crowd_traffic":
			var pick := int(session.crowd_model.snapshot().recommended_lane)
			_keys(session, {KEY_Q: pick == 0 and session.crowd_model.desired_lane != 0, KEY_E: pick == 1 and session.crowd_model.desired_lane != 1})
		"hat_catching":
			var state: Dictionary = session.hat_model.snapshot()
			var goal := float(state.next_spawn_x)
			var grab := false
			for hat: Dictionary in state.hats:
				if hat.active and not hat.resolved:
					goal = hat.landing_x
					grab = float(hat.eta) <= 0.2
					break
			var gap: float = goal - session.hat_model.player_x - session.hat_model.player_velocity * 0.2
			_keys(session, {KEY_LEFT: gap < -12.0, KEY_RIGHT: gap > 12.0, KEY_SPACE: grab and float(state.catch_window) <= 0.0})
		"ribbon_rhythm":
			var dance: RefCounted = session.ribbon_model
			if dance.gesture_index >= 8: return
			var step: Dictionary = dance.gestures[dance.gesture_index]
			var from: float = dance._cue_times[dance.gesture_index]
			var now: bool = dance.elapsed >= from - 0.02 and dance.elapsed < from + maxf(0.08, float(step.hold) + 0.04)
			_keys(session, {KEY_LEFT: now and step.action == "left", KEY_RIGHT: now and step.action == "right", KEY_SPACE: now and step.action == "jump"})
		"sign_balance":
			var state: Dictionary = session.sign_model.snapshot()
			var lean: float = state.angle - state.target_angle + state.angular_velocity * 0.8
			var wind: float = state.forecast_torque if state.forecast_visible else state.wind_torque
			var weight := clampf(-lean * 3.0 - wind * 0.8 - session.sign_model.pull * 0.8, -1.0, 1.0)
			_keys(session, {KEY_LEFT: weight < session.sign_model.balance - 0.06, KEY_RIGHT: weight > session.sign_model.balance + 0.06})
		"bubble_photo":
			var model: RefCounted = session.bubble_model
			if str(model.phase) != "aim":
				_keys(session, {KEY_LEFT: false, KEY_RIGHT: false, KEY_UP: false, KEY_DOWN: false, KEY_SPACE: false, KEY_E: false})
				return
			var off: Vector2 = model._target_box().get_center() - model.frame_center
			var left: float = model.best_pose_times[model.round] + 0.05 - model.round_elapsed
			_keys(session, {KEY_LEFT: off.x < -14.0, KEY_RIGHT: off.x > 14.0, KEY_UP: off.y < -14.0, KEY_DOWN: off.y > 14.0, KEY_E: left < 0.95 and left > 0.12, KEY_SPACE: left <= 0.0 and left > -0.2})


func _keys(session: Control, wants: Dictionary) -> void:
	for code: int in wants: _key(session, code, wants[code])


func _key(session: Control, code: int, down: bool) -> void:
	if _held.has(code) == down: return
	if down: _held[code] = true
	else: _held.erase(code)
	var axis: StringName = {KEY_LEFT: &"ui_left", KEY_RIGHT: &"ui_right", KEY_UP: &"ui_up", KEY_DOWN: &"ui_down"}.get(code, &"")
	if axis != &"":
		if down: Input.action_press(axis)
		else: Input.action_release(axis)
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	session._unhandled_input(event)


## The dance and the fountain are shared with other views, so a new visit puts them back.
func _leave_the_dance_floor() -> void:
	for id: String in ["game-003", "game-006"]:
		_open(id, 7).free()
		_first_time_is_the_authored_round(id)


func _expect(condition: bool, label: String) -> void:
	if condition: return
	_failures += 1
	if _failures < 30:
		push_error("FAIL: " + label)
		print("FAIL: " + label)
