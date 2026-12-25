extends RefCounted
## Somebody who plays the timing games of the first district: watches the screen,
## a little ahead of time and without a slip. The puzzles have their own answers.

var _held := {}


func play(session: Control) -> void:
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
			hold(session, {KEY_LEFT: way.x < -16.0, KEY_RIGHT: way.x > 16.0, KEY_UP: way.y < -16.0, KEY_DOWN: way.y > 16.0, KEY_SPACE: near < 34.0 or (near < 100.0 and session.velocity.length() > 110.0)})
		"kite_rings":
			var kite: RefCounted = session.kite_model
			var goal: float = kite.ring_height[kite.ring_index] if kite.ring_index < 5 else 390.0
			var climb: float = (kite.height - goal) * 0.024 - kite.vy * 0.014
			hold(session, {KEY_UP: climb > 0.3, KEY_DOWN: climb < -0.3})
		"fountain_timing":
			hold(session, {KEY_SPACE: session.fountain_attempts < 3 and absf(session.phase - session._fountain_beat_time(session.fountain_attempts)) < 0.03})
		"crowd_traffic":
			var pick := int(session.crowd_model.snapshot().recommended_lane)
			hold(session, {KEY_Q: pick == 0 and session.crowd_model.desired_lane != 0, KEY_E: pick == 1 and session.crowd_model.desired_lane != 1})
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
			hold(session, {KEY_LEFT: gap < -12.0, KEY_RIGHT: gap > 12.0, KEY_SPACE: grab and float(state.catch_window) <= 0.0})
		"ribbon_rhythm":
			var dance: RefCounted = session.ribbon_model
			if dance.gesture_index >= 8: return
			var step: Dictionary = dance.gestures[dance.gesture_index]
			var from: float = dance._cue_times[dance.gesture_index]
			var now: bool = dance.elapsed >= from - 0.02 and dance.elapsed < from + maxf(0.08, float(step.hold) + 0.04)
			hold(session, {KEY_LEFT: now and step.action == "left", KEY_RIGHT: now and step.action == "right", KEY_SPACE: now and step.action == "jump"})
		"sign_balance":
			var state: Dictionary = session.sign_model.snapshot()
			var lean: float = state.angle - state.target_angle + state.angular_velocity * 0.8
			var wind: float = state.forecast_torque if state.forecast_visible else state.wind_torque
			var weight := clampf(-lean * 3.0 - wind * 0.8 - session.sign_model.pull * 0.8, -1.0, 1.0)
			hold(session, {KEY_LEFT: weight < session.sign_model.balance - 0.06, KEY_RIGHT: weight > session.sign_model.balance + 0.06})
		"bubble_photo":
			var model: RefCounted = session.bubble_model
			if str(model.phase) != "aim":
				hold(session, {KEY_LEFT: false, KEY_RIGHT: false, KEY_UP: false, KEY_DOWN: false, KEY_SPACE: false, KEY_E: false})
				return
			var off: Vector2 = model._target_box().get_center() - model.frame_center
			var left: float = model.best_pose_times[model.round] + 0.05 - model.round_elapsed
			hold(session, {KEY_LEFT: off.x < -14.0, KEY_RIGHT: off.x > 14.0, KEY_UP: off.y < -14.0, KEY_DOWN: off.y > 14.0, KEY_E: left < 0.95 and left > 0.12, KEY_SPACE: left <= 0.0 and left > -0.2})


func hold(session: Control, wants: Dictionary) -> void:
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


func let_go(session: Control) -> void:
	for code: int in _held.keys(): _key(session, code, false)
