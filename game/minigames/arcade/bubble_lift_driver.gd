extends "res://game/minigames/candy/plant_driver.gd"
## 泵氣升降梯: barrels arrive one by one, three lifts wait. Fill a lift to exactly
## its limit and it leaves, and only then pays; one kilo over and the cable goes. A barrel nobody
## wants can be tipped into the acid, three times at most.
##
## Now and then the next in line is not a barrel but a bear, who pays double.

const View = preload("res://game/minigames/arcade/bubble_lift_view.gd")
const LIFTS: Array[float] = [330.0, 640.0, 950.0]
const FULL_PAY := 60
const STREAK_PAY := 15
const BEAR_WEIGHT := 7
const MOVE := 0.24
const LEAVE := 0.85
const PLUNGE := 1.9
const TIPS := 3
const HEAVY_FINE := 60

## Each lift: {"limit", "load" (Array of weights), "act", "since"}.
var lifts: Array[Dictionary] = []
var weight := 3
var is_bear := false
var following := 2
var next_bear := false
var given_at := 0.0
## Lift the current barrel is dropping into, -1 while it hangs, 3 for the acid.
var target := -1
var sent_at := -99.0
var tips := TIPS
var streak := 0
var fell := 0
var hurry_said := false


func _init() -> void:
	verb = "剛剛好裝滿"
	hint = [["← ↑ →", "選一台放進去"], ["↓", "倒掉"]]
	round_seconds = 60.0
	thresholds = [2000, 3500, 5000]
	verdicts = ["三台都掉到酸槽底下了。", "有送走幾台，鋼索一直在叫。", "磅秤可以下班了。", "你抓得比磅秤還要準。"]
	variants = [
		{"id": "ten", "label": "每一台都是載十公斤", "limits": [10, 10, 10]},
		{"id": "mixed", "label": "三台載的重量不一樣", "limits": [7, 10, 13]},
	]
	participation_buttons = STEER_INPUT
	score_label = "載重"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	lifts.clear()
	for index in 3: lifts.append({"limit": int(variant.limits[index]), "load": [], "act": "wait", "since": -99.0})
	tips = TIPS
	streak = 0
	target = -1
	sent_at = -99.0
	hurry_said = false
	following = 1 + rng.randi() % 5
	next_bear = false
	_next()


func _next() -> void:
	weight = following
	is_bear = next_bear
	next_bear = stage == "play" and rng.randf() < 0.05 + 0.09 * heat()
	following = BEAR_WEIGHT if next_bear else _pick()
	target = -1
	given_at = clock


## Mostly something a lift can use, so waiting for luck is rarely the answer.
func _pick() -> int:
	if rng.randf() < 0.55:
		var room := left(rng.randi() % 3)
		if room >= 1 and room <= 6: return room
	return 1 + rng.randi() % 6


func left(index: int) -> int:
	var total := 0
	for item: int in lifts[index].load: total += item
	return int(lifts[index].limit) - total


func patience() -> float:
	return window(lerpf(4.6, 2.1, heat()))


func _push(button: StringName) -> void:
	if target >= 0: return
	var choice: int = {&"left": 0, &"up": 1, &"right": 2, &"down": 3}.get(button, -1)
	if choice < 0: return
	if choice == 3:
		if tips <= 0:
			say("酸槽滿了", false)
			sound(0)
			return
		tips -= 1
	elif lifts[choice].act != "wait": return
	target = choice
	sent_at = clock
	sound(1)


func _play(delta: float) -> void:
	if heat() >= 0.5 and not hurry_said:
		hurry_said = true
		say("輸送帶變快了", false)
		sound(0)
	for lift in lifts:
		if lift.act != "wait" and clock - float(lift.since) > (LEAVE if lift.act == "leave" else PLUNGE):
			lift.act = "wait"
			lift.load = []
	if target >= 0:
		if clock - sent_at >= MOVE: _arrive()
		return
	if clock - given_at > patience():
		# Nobody decided, so the hook opens by itself over the fullest lift.
		if not touched:
			given_at = clock
			return
		var worst := 0
		for index in 3:
			if lifts[index].act == "wait" and (lifts[worst].act != "wait" or left(index) < left(worst)): worst = index
		if lifts[worst].act != "wait": return
		target = worst
		sent_at = clock


func _arrive() -> void:
	if target == 3:
		sound(0)
		_next()
		return
	var lift := lifts[target]
	lift.load.append(weight)
	var room := left(target)
	if room < 0:
		lift.act = "fall"
		lift.since = clock
		fell = target
		streak = 0
		_next()
		fine(HEAVY_FINE)
		blunder("超重了，扣 %d 分" % HEAVY_FINE, PLUNGE, Vector2(LIFTS[fell], 420))
		return
	sound(2)
	if room == 0:
		lift.act = "leave"
		lift.since = clock
		streak += 1
		tips = mini(TIPS, tips + 1)
		var bonus: int = FULL_PAY + STREAK_PAY * mini(streak - 1, 8) + 12 * lift.load.size()
		add_score(bonus * (2 if lift.load.has(BEAR_WEIGHT) else 1), "剛剛好")
		feel(&"big", 0.8 + 0.08 * streak)
		sound(3)
	elif room == 1: feel(&"near", 0.5)
	_next()


func _back() -> void:
	lifts[fell].act = "wait"
	lifts[fell].load = []
	given_at = clock


func _picture(into: Dictionary) -> void:
	into.lifts = lifts
	into.left = [left(0), left(1), left(2)]
	into.weight = weight
	into.is_bear = is_bear
	into.following = following
	into.next_bear = next_bear
	into.target = target
	into.sent_at = sent_at
	into.move = MOVE
	into.leave_seconds = LEAVE
	into.patience = clampf((clock - given_at) / patience(), 0.0, 1.0) if target < 0 else 0.0
	into.tips = tips
	into.streak = streak
	into.fell = fell
	into.given_at = given_at
