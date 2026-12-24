extends "res://game/minigames/nightmarket/market_driver.gd"
## 高空掛燈: swing across the roofs from lamp hook to lamp hook. Hold to grab
## the next hook, let go to fly. Every new hook lights its lamp; skipping one
## in a long flight pays double. Hooks are old and none of them holds for long.

const FALL := 1150.0
const REACH := 205.0
const ROPE_MIN := 96.0
const ROPE_MAX := 178.0
const FLOOR := 700.0
const SPIN := 560.0
const TOP_SPIN := 760.0
const PAY := 34
const SKIP := 46
const FALL_FINE := 25
const PERCH_LEAP := Vector2(330, -330)

## Each: {"x", "y", "lit", "held", "gone", "swing", "seat"}.
var hooks: Array[Dictionary] = []
var spot := Vector2.ZERO
var speed := Vector2.ZERO
var rope := 0.0
var grabbed := -1
var last := -1
var perched := true
var perch := Vector2.ZERO
var grab_at := -99.0
var fly_at := -99.0
var lit := 0
var fell_at := Vector2.ZERO
var skipped_at := -99.0
var _next := Vector2.ZERO


func _init() -> void:
	verb = "按住抓鉤子，放開飛過屋頂"
	hint = [["按住", "抓鉤子"], ["放開", "飛出去"]]
	round_seconds = 50.0
	thresholds = [250, 800, 1500]
	verdicts = ["燈掉下去了，樓下有人在罵。", "亮了一整排，繩子也快斷了。", "整條屋頂的燈都是你點的。", "樓下以為有人在飛，沒有人想到要收錢。"]
	variants = [
		{"id": "uneven", "label": "鉤子有高有低", "gap": [235.0, 330.0], "drop": 105.0, "hold": 3.2},
		{"id": "rusty", "label": "鉤子生鏽了，抓不久", "gap": [225.0, 300.0], "drop": 60.0, "hold": 1.75},
	]
	participation_buttons = [&"action"]
	score_label = "點燈費"
	view_script = load("res://game/minigames/arcade/lantern_crossing_view.gd")


func _open() -> void:
	hooks.clear()
	lit = 0
	last = -1
	_next = Vector2(300, 250)
	perch = Vector2(90, 420)
	_sit(perch)
	grab_at = -99.0
	fly_at = -99.0
	skipped_at = -99.0
	_hang()


func _sit(place: Vector2) -> void:
	perched = true
	grabbed = -1
	spot = place
	speed = Vector2.ZERO


func _hang() -> void:
	while _next.x < spot.x + 1700.0:
		var count := hooks.size()
		# Later hooks hang from cranes and window poles that move.
		var swing := 0.0 if count < 6 or count % 4 != 2 or heat() < 0.3 else 52.0
		hooks.append({"x": _next.x, "y": _next.y, "base": _next.y, "lit": false, "held": 0.0, "gone": -99.0, "swing": swing, "seat": count})
		var gap: Array = variant.gap
		_next.x += rng.randf_range(gap[0], gap[1]) * (1.0 + 0.1 * heat())
		_next.y = clampf(250.0 + rng.randf_range(-1.0, 1.0) * float(variant.drop), 190.0, 350.0)


func alive(hook: Dictionary) -> bool:
	return float(hook.gone) < 0.0


func hook_spot(index: int, ahead := 0.0) -> Vector2:
	var hook := hooks[index]
	return Vector2(hook.x, float(hook.base) + float(hook.swing) * sin((clock + ahead) * 2.1 + index))


func reach() -> float:
	return REACH * (1.18 if assisted else 1.0)


## The hook a hand would close on from `from`: the nearest one it did not just leave.
func in_reach(from: Vector2, ahead := 0.0) -> int:
	var found := -1
	var best := reach()
	for index in hooks.size():
		if index == last or not alive(hooks[index]) or absf(float(hooks[index].x) - from.x) > REACH * 1.3: continue
		var place := hook_spot(index, ahead)
		var far := from.distance_to(place)
		if far < best and place.y < from.y + 10.0:
			best = far
			found = index
	return found


func _play(delta: float) -> void:
	_hang()
	var hops := maxi(1, ceili(delta / 0.008))
	for hop in hops: _move(delta / hops)
	if grabbed >= 0:
		hooks[grabbed].held = float(hooks[grabbed].held) + delta
		if float(hooks[grabbed].held) > window(float(variant.hold)):
			hooks[grabbed].gone = clock
			sound(51)
			say("鉤子斷掉了", false)
			_let_go()
	if not perched and grabbed < 0 and holding(&"action"): _grab()
	if spot.y > FLOOR: _fall()


func _move(delta: float) -> void:
	if perched: return
	if grabbed < 0:
		speed.y += FALL * delta
		spot += speed * delta
		return
	var hook := hook_spot(grabbed)
	var arm := spot - hook
	var along := arm.normalized()
	var across := Vector2(-along.y, along.x)
	var turn := speed.dot(across)
	turn += FALL * across.y * delta
	# He pumps with his legs, so a swing never dies under him.
	if along.y > 0.6 and absf(turn) < SPIN: turn = move_toward(turn, signf(turn if turn != 0.0 else -1.0) * SPIN, 900.0 * delta)
	turn = clampf(turn, -TOP_SPIN, TOP_SPIN)
	rope = move_toward(rope, clampf(rope, ROPE_MIN, ROPE_MAX), 240.0 * delta)
	speed = across * turn
	spot = hook + (spot + speed * delta - hook).normalized() * rope


func _grab() -> void:
	var index := in_reach(spot)
	if index < 0: return
	grabbed = index
	grab_at = clock
	rope = maxf(40.0, spot.distance_to(hook_spot(index)))
	var jumped := index - last if last >= 0 else 1
	last = index
	var hook := hooks[index]
	hook.held = 0.0
	if bool(hook.lit):
		sound(62)
		return
	hook.lit = true
	lit += 1
	if jumped > 1:
		skipped_at = clock
		feel(&"big")
		pay(PAY + SKIP * (jumped - 1), "跳過 %d 盞" % (jumped - 1), 88)
	else: pay(PAY, "", 70 + lit % 10)


func _let_go() -> void:
	grabbed = -1
	fly_at = clock


func _push(_button: StringName) -> void:
	if perched:
		perched = false
		speed = PERCH_LEAP
		fly_at = clock


func _lift(_button: StringName) -> void:
	if grabbed >= 0: _let_go()


func _fall() -> void:
	fell_at = Vector2(spot.x, FLOOR)
	if stage != "play" or not touched:
		_sit(perch)
		last = -1
		return
	fine(FALL_FINE)
	blunder("掛在晾衣繩上了，扣 %d 分" % FALL_FINE, 1.5)
	# Someone fishes him out onto the roof behind the hook he left.
	var from := maxi(0, last)
	perch = Vector2(float(hooks[from].x) - 40.0, 420.0)
	last = from if not alive(hooks[from]) else from - 1
	spot = perch


func _recover() -> void:
	_sit(perch)
	if holding(&"action"): _push(&"action")


## The rope and the reach do the talking; the round after it starts fresh.
func _demo(_delta: float) -> void:
	if perched: act(&"action", clock > 0.35)
	elif grabbed >= 0: act(&"action", not (spot.x > hook_spot(grabbed).x + 60.0 and speed.y < -120.0))
	else: act(&"action", clock - fly_at > 0.22)


func _show(into: Dictionary) -> void:
	into.hooks = hooks
	into.spot = spot
	into.speed = speed
	into.grabbed = grabbed
	into.perched = perched
	into.perch = perch
	into.grab_at = grab_at
	into.fly_at = fly_at
	into.fell_at = fell_at
	into.skipped_at = skipped_at
	into.lit = lit
	into.hold = window(float(variant.hold))
	into.ready_hook = in_reach(spot) if grabbed < 0 else -1
