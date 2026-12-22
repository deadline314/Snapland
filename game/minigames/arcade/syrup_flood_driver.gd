extends "res://game/minigames/candy/plant_driver.gd"
## 分流毒糖漿: pipes burst on a three-storey gantry. Run there, hold to weld. A
## leak left to grow pays much more and floods much faster; when the syrup
## reaches the top the floor goes, and so does the welder.
##
## Halfway through a broken bear starts hammering the pipes of one storey.

const View = preload("res://game/minigames/arcade/syrup_flood_view.gd")
const FLOORS: Array[float] = [288.0, 440.0, 592.0]
const LADDERS: Array[float] = [388.0, 892.0]
const SPOTS: Array[float] = [170.0, 290.0, 520.0, 640.0, 760.0, 1000.0, 1120.0]
const WEST := 96.0
const EAST := 1184.0
const RUN := 350.0
const CLIMB := 300.0
const REACH := 58.0
const LADDER_REACH := 30.0
const WELD: Array[float] = [0.42, 0.75, 1.15]
const GROW: Array[float] = [3.2, 7.0]
const LEAK: Array[float] = [0.8, 2.1, 4.4]
const PAY: Array[int] = [20, 55, 125]
const RELIEF: Array[float] = [1.0, 3.0, 7.0]
const DRAIN := 1.5
const FALL := 2.0
const BEAR_WARNING := 1.7
const BEAR_EVERY := 8.5

var feet := Vector2(640, 592)
var storey := 2
## Ladder he hangs on, -1 on a floor.
var ladder := -1
var facing := 1.0
var walked := 0.0
var moving := false
## Each leak: {"storey", "spot", "age", "work", "seal_at"}.
var leaks: Array[Dictionary] = []
var next_leak := 0.0
var flood := 0.0
var welding := -1
var sealed_at := -99.0
var bear_at := -99.0
var bear_storey := 0
var bear_hit := false
var bear_next := 0.0
var warned := false


func _init() -> void:
	verb = "把管子焊好"
	hint = [["方向鍵", "跑、爬梯"], ["按住空白鍵", "焊"]]
	round_seconds = 55.0
	thresholds = [220, 600, 1000]
	verdicts = ["地板不見了，你也不見了。", "有漏得比較慢了。", "廠長問你，要不要當正式員工。", "這些管子現在比新的還厚。"]
	variants = [
		{"id": "drip", "label": "到處都在滴", "gap": 1.0, "age": 0.0},
		{"id": "old", "label": "管子很舊，一破就是大洞", "gap": 1.12, "age": 2.4},
	]
	participation_buttons = []
	score_label = "焊補"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	leaks.clear()
	sealed_at = -99.0
	bear_at = -99.0
	bear_next = 0.0
	warned = false
	flood = 14.0
	next_leak = 0.4
	_stand()
	for index in 2: _spring_leak()


func _stand() -> void:
	storey = 2
	ladder = -1
	feet = Vector2(640, FLOORS[storey])
	welding = -1
	moving = false


func _spring_leak(on := -1) -> void:
	for attempt in 12:
		var floor_index := on if on >= 0 else rng.randi() % FLOORS.size()
		var spot := SPOTS[rng.randi() % SPOTS.size()]
		if leaks.any(func(leak: Dictionary) -> bool: return leak.storey == floor_index and leak.spot == spot): continue
		leaks.append({"storey": floor_index, "spot": spot, "age": float(variant.age), "work": 0.0, "seal_at": -99.0})
		return


static func grade(leak: Dictionary) -> int:
	return 0 if leak.age < GROW[0] else (1 if leak.age < GROW[1] else 2)


## Height of the syrup on the canvas.
func surface() -> float:
	return 700.0 - flood * 4.4


func wading() -> bool:
	return feet.y > surface() + 14.0


func _during(delta: float) -> void:
	for leak in leaks: leak.age += delta * 0.2


func _play(delta: float) -> void:
	_burst_pipes(delta)
	_walk(delta)
	_weld(delta)
	var gain := -DRAIN
	for leak in leaks: gain += LEAK[grade(leak)]
	flood = clampf(flood + pace(maxf(0.0, gain)) * delta + minf(0.0, gain) * delta, 0.0, 100.0)
	if flood >= 100.0:
		flood = 40.0
		while leaks.size() > 1: leaks.pop_back()
		blunder("地板塌掉了", FALL, feet)
	elif flood > 78.0 and not warned:
		warned = true
		feel(&"near", 1.0)
	elif flood < 60.0:
		warned = false


func _burst_pipes(delta: float) -> void:
	for index in range(leaks.size() - 1, -1, -1):
		if leaks[index].seal_at > 0.0:
			if clock - leaks[index].seal_at > 0.35: leaks.remove_at(index)
			continue
		var before := grade(leaks[index])
		leaks[index].age += pace(delta)
		if grade(leaks[index]) > before: sound(0)
	next_leak -= delta
	if next_leak <= 0.0 and leaks.size() < 9:
		next_leak = window(lerpf(2.5, 1.25, heat())) * float(variant.gap)
		_spring_leak()
	if heat() < 0.5: return
	bear_next -= delta
	if bear_next <= 0.0:
		bear_next = BEAR_EVERY
		bear_at = clock
		bear_hit = false
		bear_storey = rng.randi() % FLOORS.size()
		say("熊在敲管子", false)
		sound(0)
	if not bear_hit and clock - bear_at > BEAR_WARNING:
		bear_hit = true
		for index in 3: _spring_leak(bear_storey)
		feel(&"big", 1.2)


func _walk(delta: float) -> void:
	var push := stick()
	var start := feet
	var drag := 0.55 if wading() else 1.0
	if ladder < 0 and push.y != 0.0 and push.x == 0.0:
		for index in LADDERS.size():
			if absf(feet.x - LADDERS[index]) < LADDER_REACH and (storey > 0 if push.y < 0.0 else storey < FLOORS.size() - 1):
				ladder = index
				feet.x = LADDERS[index]
	if ladder >= 0:
		feet.y = clampf(feet.y + push.y * CLIMB * drag * delta, FLOORS[0], FLOORS[2])
		for index in FLOORS.size():
			var arrived := (index == 0 or index == FLOORS.size() - 1) and feet.y == FLOORS[index] and start.y != feet.y
			# In between he steps off as soon as he leans sideways or stops climbing.
			if arrived or (absf(feet.y - FLOORS[index]) < 16.0 and (push.x != 0.0 or push.y == 0.0)):
				storey = index
				feet.y = FLOORS[index]
				ladder = -1
				break
	else:
		feet.x = clampf(feet.x + push.x * RUN * drag * delta, WEST, EAST)
	if push.x != 0.0: facing = signf(push.x)
	moving = feet != start
	walked += feet.distance_to(start)


func nearest() -> int:
	var found := -1
	if ladder >= 0: return -1
	for index in leaks.size():
		if leaks[index].storey != storey or leaks[index].seal_at > 0.0: continue
		var far := absf(float(leaks[index].spot) - feet.x)
		if far < REACH and (found < 0 or far < absf(float(leaks[found].spot) - feet.x)): found = index
	return found


func _weld(delta: float) -> void:
	welding = nearest() if holding(&"action") else -1
	if welding < 0: return
	var leak := leaks[welding]
	var size_now := grade(leak)
	leak.work += delta / (WELD[size_now] / (ASSIST_WINDOW if assisted else 1.0))
	if leak.work < 1.0: return
	leak.seal_at = clock
	sealed_at = clock
	welding = -1
	flood = maxf(0.0, flood - RELIEF[size_now])
	add_score(PAY[size_now], ["補好了", "補好了", "大洞堵住了"][size_now] if size_now == 2 else "")
	if size_now == 2: feel(&"big")
	sound(1 + size_now)


func _back() -> void:
	flood = 40.0
	_stand()


func _picture(into: Dictionary) -> void:
	into.feet = feet
	into.storey = storey
	into.ladder = ladder
	into.facing = facing
	into.walked = walked
	into.moving = moving
	into.leaks = leaks
	into.flood = flood
	into.surface = surface()
	into.welding = welding
	into.wading = wading()
	into.bear_at = bear_at
	into.bear_storey = bear_storey
	into.bear_warning = BEAR_WARNING
