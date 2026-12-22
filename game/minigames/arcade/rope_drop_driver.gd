extends "res://game/minigames/jobs/job_driver.gd"
## 垂降: hold to let the rope run, let go to brake. Windows below flicker and
## then light up; nobody may hang in front of a lit one. Film cans sit on the
## ledges for anyone slow enough to take them, and the pavement wants a soft
## landing. Halfway through the rain soaks the rope and the brake slips.

const View = preload("res://game/minigames/arcade/rope_drop_view.gd")
const FLOOR := 3.0
const RUN := 9.5
const GRAVITY := 15.0
const BRAKE := 20.0
const WET_BRAKE := 10.0
const SEEN_HALF := 1.05
const GRAB_HALF := 0.75
const GRAB_SPEED := 4.2
const SOFT := 4.6
const FLOOR_POINTS := 5
const CAN_POINTS := 90
const LAND_POINTS := 220
const FLICKER := 0.7
const YELL := 1.3
const CRASH := 1.5
const REST := 0.8
const NOTICE := 0.16

var depth := 0.0
var speed := 0.0
var held := false
var floors := 11
## One per floor: {"period", "phase", "lit", "can"}.
var windows: Array[Dictionary] = []
var passed := 0
var towers := 0
var watched := 0.0
var yell_at := -99.0
var yell_floor := 0
var crash_at := -99.0
var land_at := -99.0
var can_at := -99.0
var wet_said := false


func _init() -> void:
	verb = "沿著繩子下去"
	hint = [["按住", "放繩"], ["放開", "停住"]]
	round_seconds = 45.0
	thresholds = [500, 1200, 1900]
	verdicts = ["住戶把你的照片貼在電梯口。", "有踩到地上，鞋子少了一隻。", "洗外牆的工人想找你去上班。", "整棟樓沒有一個人醒來。"]
	variants = [
		{"id": "sleepers", "label": "住戶都睡得很淺", "period": 3.4, "share": 0.34, "cans": 0.45},
		{"id": "party", "label": "有人在開派對", "period": 2.4, "share": 0.42, "cans": 0.6},
	]
	participation_buttons = [&"action"]
	score_label = "下樓"
	view_script = View


func _begin_round(_variant: Dictionary) -> void:
	towers = 0
	yell_at = -99.0
	crash_at = -99.0
	land_at = -99.0
	can_at = -99.0
	wet_said = false
	held = false
	_new_tower()


func _new_tower() -> void:
	floors = mini(14, 10 + towers)
	depth = 0.0
	speed = 0.0
	passed = 0
	watched = 0.0
	windows.clear()
	for index in floors:
		windows.append({
			"period": float(variant.period) * rng.randf_range(0.85, 1.25), "phase": rng.randf(),
			"lit": float(variant.share) if index > 0 and rng.randf() < 0.7 + 0.2 * heat() else 0.0,
			"can": index > 0 and rng.randf() < float(variant.cans),
		})


func middle(index: int) -> float:
	return (index + 1.0) * FLOOR


func ground() -> float:
	return (floors + 1.0) * FLOOR


## "dark", "flicker" or "lit" at a given driver clock.
func glow_at(index: int, when: float) -> String:
	var row := windows[index]
	if row.lit <= 0.0: return "dark"
	var part := fposmod(when / float(row.period) + float(row.phase), 1.0)
	if part < float(row.lit): return "lit"
	return "flicker" if (1.0 - part) * float(row.period) < FLICKER else "dark"


func busy() -> bool:
	return clock - yell_at < YELL or clock - crash_at < CRASH or clock - land_at < REST


func wet() -> bool:
	return stage != "ready" and heat() >= 0.5


func brake() -> float:
	return (WET_BRAKE if wet() else BRAKE) * (ASSIST_WINDOW if assisted else 1.0)


func _press(_button: StringName) -> void:
	held = true


func _release(_button: StringName) -> void:
	held = false


func _tick(delta: float) -> void:
	if wet() and not wet_said:
		wet_said = true
		say("繩子濕掉了", false)
		sound(0)
	if busy(): return
	if depth >= ground():
		towers += 1
		_new_tower()
		return
	speed = minf(RUN, speed + GRAVITY * delta) if held else maxf(0.0, speed - brake() * delta)
	depth += speed * delta
	_look_in(delta)
	if depth >= ground(): _touch_down()


func _look_in(delta: float) -> void:
	var exposed := false
	for index in floors:
		var gap := depth - middle(index)
		if gap > SEEN_HALF and index >= passed:
			passed = index + 1
			add_score(FLOOR_POINTS)
		if absf(gap) < GRAB_HALF and speed < GRAB_SPEED * (ASSIST_WINDOW if assisted else 1.0) and windows[index].can:
			windows[index].can = false
			can_at = clock
			add_score(CAN_POINTS, "底片")
			sound(3)
		if absf(gap) < SEEN_HALF and glow_at(index, clock) == "lit":
			exposed = true
			watched += delta
			if watched >= window(NOTICE): _yelled_at(index)
	if not exposed:
		if watched > 0.05: feel(&"near", 0.7)
		watched = 0.0


func _yelled_at(index: int) -> void:
	yell_at = clock
	yell_floor = index
	watched = 0.0
	speed = 0.0
	windows[index].lit = 0.0
	sound(0)
	add_mistake("有拖鞋飛過來")


func _touch_down() -> void:
	depth = ground()
	if speed <= SOFT * (ASSIST_WINDOW if assisted else 1.0):
		land_at = clock
		add_score(LAND_POINTS, "輕輕落地")
		feel(&"big")
		sound(3)
	else:
		crash_at = clock
		sound(0)
		funny_fail("腳被繩子纏住了")
	speed = 0.0


func _snapshot(into: Dictionary) -> void:
	into.depth = depth
	into.speed = speed
	into.held = held
	into.floors = floors
	into.windows = windows
	into.looks = range(floors).map(func(index: int) -> String: return glow_at(index, clock))
	into.floor_height = FLOOR
	into.ground = ground()
	into.towers = towers
	into.yell_at = yell_at
	into.yell_floor = yell_floor
	into.yell = YELL
	into.crash_at = crash_at
	into.crash = CRASH
	into.land_at = land_at
	into.can_at = can_at
	into.wet = wet()
	into.soft = SOFT
	into.grab_speed = GRAB_SPEED
	into.run = RUN
