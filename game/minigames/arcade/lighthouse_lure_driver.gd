extends "res://game/minigames/harbor/harbor_driver.gd"
## 借燈塔的光: the stolen lamp is the only light in the bay. Smugglers steer for
## it, so lead them round the rocks to the jetty. Two boats landing together
## pay more than two alone.
##
## A boat without a light heaves to and waits. From half time a patrol boat
## follows the same lamp. It goes round any rock the lamp shows it, so keep the
## rock in the dark and the lamp behind it.

const View = preload("res://game/minigames/arcade/lighthouse_lure_view.gd")
const BAY := Rect2(60, 176, 1160, 456)
const JETTY := Rect2(60, 470, 190, 162)
const LAMP_SPEED := 430.0
const SPOT := 118.0
const HEED := 330.0
const BOAT := 104.0
const CUTTER := 92.0
const HULL := 24.0
const BOAT_PAY := 60
const TOGETHER := 3.0
const CUTTER_PAY := 120
const SINK := 1.5
const DARK_RUN := 14.0

var lamp := Vector2(430, 420)
var dark := false
## {"kind", "at", "aim", "sunk_at", "gone"}; kind is "boat" or "cutter".
var hulls: Array[Dictionary] = []
var rocks: Array[Dictionary] = []
var landed_at := -99.0
var pair := 0
var brought := 0
var sunk := 0
var wrecks := 0
var _next := 1.0
var _next_cutter := 0.0


func _init() -> void:
	verb = "拿燈引船進港"
	hint = [["方向鍵", "移燈"], ["按住空白鍵", "關燈"]]
	round_seconds = 55.0
	thresholds = [120, 340, 540]
	verdicts = ["外面有船撞到東西了。", "亮了，船進來了，有兩艘在罵。", "走私的想買你的燈。", "巡邏艇自己撞沉的，沒人推它。"]
	variants = [
		{"id": "reef", "label": "暗礁多", "rocks": 6, "gap": 5.4, "current": 6.0},
		{"id": "fog", "label": "起霧，燈照不遠", "rocks": 5, "gap": 5.0, "current": 10.0},
	]
	participation_buttons = [&"left", &"right", &"up", &"down"]
	score_label = "帶進港"
	view_script = View


func _start() -> void:
	lamp = Vector2(700, 330)
	dark = false
	hulls.clear()
	rocks.clear()
	landed_at = -99.0
	pair = 0
	brought = 0
	sunk = 0
	wrecks = 0
	_next = 0.0
	_next_cutter = 2.0
	# Loose rows of reef with a boat's width left between any two rocks.
	for tries in 200:
		if rocks.size() >= int(variant.rocks): break
		var at := Vector2(rng.randf_range(330, 1010), rng.randf_range(250, 590))
		var clear := true
		for rock in rocks:
			if at.distance_to(rock.at) < 190.0: clear = false
		if clear: rocks.append({"at": at, "size": rng.randf_range(38.0, 50.0), "turn": rng.randf() * TAU})
	_launch("boat")


func reach() -> float:
	return HEED * (0.86 if str(variant.id) == "fog" else 1.0)


func _launch(kind: String) -> void:
	var from := Vector2(BAY.end.x + 40.0, rng.randf_range(230, 560)) if rng.randf() < 0.65 or kind == "cutter" else Vector2(rng.randf_range(620, 1080), BAY.position.y - 40.0)
	hulls.append({"kind": kind, "at": from, "aim": from.direction_to(Vector2(640, 400)), "sunk_at": -99.0, "gone": false})
	sound(38 if kind == "cutter" else 57)


func _advance(delta: float) -> void:
	var way := Vector2(int(held(&"right")) - int(held(&"left")), int(held(&"down")) - int(held(&"up"))).limit_length()
	lamp = (lamp + way * LAMP_SPEED * delta).clamp(BAY.position, BAY.end)
	dark = held(&"action")
	_next -= delta
	var boats := 0
	var cutters := 0
	for hull in hulls:
		if hull.gone: continue
		if hull.kind == "boat": boats += 1
		else: cutters += 1
	if boats < 4 and (_next <= 0.0 or boats == 0):
		_launch("boat")
		_next = float(variant.gap) * lerpf(1.0, 0.62, heat())
	if heat() > 0.42:
		_next_cutter -= delta
		if _next_cutter <= 0.0 and cutters == 0:
			_launch("cutter")
			say("巡邏艇也看得到燈", false)
			_next_cutter = 8.0
	for index in range(hulls.size() - 1, -1, -1):
		_sail(hulls[index], delta)
		if hulls[index].gone and clock - hulls[index].sunk_at > SINK: hulls.remove_at(index)


func _sail(hull: Dictionary, delta: float) -> void:
	if hull.gone: return
	var cutter: bool = hull.kind == "cutter"
	var sees: bool = touched and not dark and lamp.distance_to(hull.at) < (reach() * 1.5 if cutter else reach())
	var goal: Vector2 = lamp
	var speed := pace(DARK_RUN)
	if sees:
		speed = CUTTER * lerpf(1.0, 1.35, heat()) if cutter else BOAT
		if goal.distance_to(hull.at) < 14.0: speed *= 0.15
	else: goal = hull.at + hull.aim * 60.0
	var wish: Vector2 = hull.at.direction_to(goal) if goal != hull.at else hull.aim
	hull.aim = (hull.aim as Vector2).slerp(wish, minf(1.0, delta * (2.2 if cutter else 3.6))).normalized() if hull.aim.dot(wish) > -0.98 else (hull.aim as Vector2).rotated(delta * 3.0)
	# Boats keep a little room between each other instead of stacking up.
	var shove := Vector2.ZERO
	for other in hulls:
		if other == hull or other.gone or other.kind != hull.kind: continue
		var apart: Vector2 = hull.at - other.at
		if apart.length() < 58.0 and apart.length() > 0.1: shove += apart.normalized() * 34.0
	for rock in rocks:
		var berth: Vector2 = hull.at - rock.at
		var room: float = rock.size + HULL * 0.55 + 30.0
		if berth.length() > room: continue
		var shown: bool = not dark and lamp.distance_to(rock.at) < SPOT
		if not sees or (cutter and shown): shove += berth.normalized() * (speed + 60.0) * (1.0 - (berth.length() - room + 30.0) / 30.0) * 1.4
	hull.at += (hull.aim * speed + shove + Vector2(0, float(variant.current))) * delta
	hull.at.y = clampf(hull.at.y, BAY.position.y - 60.0, BAY.end.y - 6.0)
	hull.at.x = clampf(hull.at.x, BAY.position.x + 16.0, BAY.end.x + 60.0)
	for rock in rocks:
		if rock.at.distance_to(hull.at) < rock.size + HULL * 0.55:
			_wreck(hull, cutter)
			return
	if cutter:
		for other in hulls:
			if other.kind == "boat" and not other.gone and other.at.distance_to(hull.at) < 44.0: _arrest(other)
	elif JETTY.has_point(hull.at): _land(hull)


func _land(hull: Dictionary) -> void:
	hull.gone = true
	hull.sunk_at = -99.0
	if not earns(): return
	pair = pair + 1 if clock - landed_at < TOGETHER else 1
	landed_at = clock
	brought += 1
	add_score(BOAT_PAY + 40 * (pair - 1), "進港" if pair == 1 else "%d 艘一起" % pair)
	sound(64 + pair * 5)
	if pair >= 2: feel(&"big", 1.0, Vector2(250, 520))


func _wreck(hull: Dictionary, cutter: bool) -> void:
	hull.gone = true
	hull.sunk_at = clock
	sound(THUNDER if cutter else SPLASH)
	if cutter:
		wrecks += 1
		if earns(): add_score(CUTTER_PAY, "巡邏艇觸礁")
		feel(&"big", 1.4, hull.at)
		return
	sunk += 1
	funny_fail("撞上去了")


func _arrest(boat: Dictionary) -> void:
	boat.gone = true
	boat.sunk_at = clock
	sunk += 1
	sound(CROWD)
	add_mistake("被臨檢")


func _picture(into: Dictionary) -> void:
	into.lamp = lamp
	into.dark = dark
	into.hulls = hulls
	into.rocks = rocks
	into.landed_at = landed_at
	into.pair = pair
	into.jetty = JETTY
	into.spot = SPOT * (0.78 if str(variant.id) == "fog" else 1.0)
	into.sink = SINK
	into.fog = str(variant.id) == "fog"
