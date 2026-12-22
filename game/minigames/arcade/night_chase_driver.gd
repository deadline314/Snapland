extends "res://game/minigames/jobs/job_driver.gd"
## 追車: a stolen film truck runs along the coast road with its back door open.
## Change lanes, take the cans that roll out, miss the rest of the traffic. A
## lane change at the very last moment pays, and so does an unbroken string of
## cans. Halfway through the road dives into an unlit tunnel with traffic
## coming the wrong way.

const View = preload("res://game/minigames/arcade/night_chase_view.gd")
const LANES := 4
const CAN_POINTS := 25
const GRAZE_POINTS := 45
const STRING_MAX := 5
const PACE_START := 27.0
const PACE_END := 44.0
const FAR := 130.0
const TRUCK := 46.0
const HOP := 0.15
const GRAZE := 0.4
const CRASH := 1.25
const BLOCKERS := {"barrier": 0.0, "car_back": 0.42, "car_front": -0.4}

var lane := 1
var lane_from := 1.0
var hop_at := -99.0
var travelled := 0.0
var truck_lane := 1.0
var truck_goal := 1
## {"kind", "lane", "z", "gone"}; z is metres ahead of the rider.
var things: Array[Dictionary] = []
var string := 0
var cans := 0
var crash_at := -99.0
var graze_at := -99.0
var can_at := -99.0
var _next_row := 0.0
var _next_can := 0.0
var _open := 1
var _tunnel_said := false


func _init() -> void:
	verb = "閃過去"
	hint = [["← →", "換車道"]]
	round_seconds = 45.0
	thresholds = [450, 1200, 2200]
	verdicts = ["你把包裹送到馬路正中間了。", "有撿到幾罐，車燈剩下一顆。", "卡車司機都不敢看後照鏡。", "整車的底片現在換你載。"]
	variants = [
		{"id": "roadworks", "label": "前面在施工", "mix": ["barrier", "barrier", "car_back"]},
		{"id": "rush", "label": "很多車要收班", "mix": ["car_back", "car_back", "barrier"]},
	]
	participation_buttons = HORIZONTAL_INPUT
	score_label = "追車"
	view_script = View


func _begin_round(_variant: Dictionary) -> void:
	lane = 1
	lane_from = 1.0
	hop_at = -99.0
	travelled = 0.0
	truck_lane = 1.0
	truck_goal = 1
	things.clear()
	string = 0
	cans = 0
	crash_at = -99.0
	graze_at = -99.0
	can_at = -99.0
	_open = 1
	_next_row = 70.0
	_next_can = 20.0
	_tunnel_said = false


func crashed() -> bool:
	return clock - crash_at < CRASH


func speed() -> float:
	var top := pace(lerpf(PACE_START, PACE_END, heat()))
	if crashed(): return top * 0.25
	return top


func tunnel() -> bool:
	return stage != "ready" and heat() >= 0.5


## Where the wheels are, in lanes.
func across() -> float:
	return lerpf(lane_from, lane, smoothstep(0.0, 1.0, clampf((clock - hop_at) / HOP, 0.0, 1.0)))


func _warm_up(delta: float) -> void:
	travelled += PACE_START * delta


func _press(button: StringName) -> void:
	if crashed(): return
	var next := clampi(lane + (1 if button == &"right" else -1), 0, LANES - 1)
	if next == lane: return
	for thing in things:
		if thing.kind == "can" or thing.gone or thing.lane != lane or thing.z < 0.0: continue
		if thing.z / closing(thing.kind) < window(GRAZE):
			graze_at = clock
			add_score(GRAZE_POINTS, "閃得很近")
			feel(&"near", 1.0, Vector2(640, 520))
			sound(3)
			break
	lane_from = across()
	lane = next
	hop_at = clock


func closing(kind: String) -> float:
	return speed() * (1.0 - float(BLOCKERS.get(kind, 0.0)))


func _tick(delta: float) -> void:
	travelled += speed() * delta
	truck_lane = move_toward(truck_lane, truck_goal, delta * 1.6)
	if tunnel() and not _tunnel_said:
		_tunnel_said = true
		say("隧道裡面沒有燈", false)
		sound(0)
	_next_row -= speed() * delta
	_next_can -= speed() * delta
	if _next_row <= 0.0: _spawn_row()
	if _next_can <= 0.0: _spawn_can()
	for index in range(things.size() - 1, -1, -1):
		var thing := things[index]
		thing.z -= closing(thing.kind) * delta
		if not thing.gone and thing.z <= 1.2 and thing.z > -2.5 and absf(across() - thing.lane) < 0.5: _touch(thing)
		if thing.z < -7.0: things.remove_at(index)


## Every row leaves a way through that one lane change from the last can reach.
func _spawn_row() -> void:
	_open = clampi(_open + rng.randi_range(-1, 1), 0, LANES - 1)
	var closed := rng.randi_range(1, 2 if heat() < 0.35 else 3)
	var spots: Array[int] = []
	for index in LANES:
		if index != _open: spots.append(index)
	while spots.size() > closed: spots.remove_at(rng.randi() % spots.size())
	var mix: Array = variant.mix
	for index in spots:
		var kind := str(mix[rng.randi() % mix.size()])
		if tunnel() and rng.randf() < 0.45: kind = "car_front"
		things.append({"kind": kind, "lane": index, "z": FAR, "gone": false})
	if _open != lane: truck_goal = _open
	_next_row = lerpf(46.0, 38.0, heat())


## The driver watches his mirror: with the rider right behind him he swerves
## and nothing rolls out, so sitting still never fills the box.
func _spawn_can() -> void:
	if roundi(truck_lane) == lane and clock - hop_at > 0.9:
		truck_goal = lane + (1 if lane == 0 or (lane < LANES - 1 and rng.randf() < 0.5) else -1)
		_next_can = 9.0
		return
	things.append({"kind": "can", "lane": roundi(truck_lane), "z": TRUCK, "gone": false})
	_next_can = rng.randf_range(11.0, 17.0)


func _touch(thing: Dictionary) -> void:
	thing.gone = true
	# Watching from the kerb earns nothing; the rider has to steer first.
	if not touched: return
	if thing.kind == "can":
		if crashed(): return
		cans += 1
		string += 1
		can_at = clock
		add_score(CAN_POINTS * mini(STRING_MAX, 1 + string / 4))
		sound(1 + string % 3)
		return
	if crashed(): return
	crash_at = clock
	string = 0
	sound(0)
	funny_fail("貨到付款")
	# The road opens up while he gets back on.
	for other in things:
		if other.kind != "can" and other.z < 55.0: other.gone = true


func _snapshot(into: Dictionary) -> void:
	into.across = across()
	into.lean = clampf((lane - lane_from) * (1.0 - clampf((clock - hop_at) / HOP / 1.6, 0.0, 1.0)), -1.0, 1.0)
	into.travelled = travelled
	into.truck = {"lane": truck_lane, "z": TRUCK}
	into.things = things
	into.string = string
	into.bonus = mini(STRING_MAX, 1 + string / 4)
	into.crash_at = crash_at
	into.crash = CRASH
	into.graze_at = graze_at
	into.can_at = can_at
	into.tunnel = tunnel()
