extends "res://game/minigames/candy/plant_driver.gd"
## 捲工業棉糖: roll a ball of filter wool about the hall floor. It picks up
## whatever is smaller than itself and grows; whatever is bigger knocks a chunk
## off it. The heavy things pay, the small ones are how one gets there.
##
## Halfway through a bear walks in. Big enough, and the bear goes on the ball.

const View = preload("res://game/minigames/arcade/cotton_wind_view.gd")
const HALL := Vector2(2300, 1280)
const START := 25.0
const PUSH := 1150.0
const GRIP := 2.6
const TOP := 340.0
const FIT := 0.92
const GROW := 0.2
const BEAR_SIZE := 98.0
const BEAR_PAY := 420
const SQUASHED := 1.9
## [name, radius, how many lie about, pay]
const JUNK: Array[Array] = [
	["bolt", 9.0, 34, 4], ["mug", 14.0, 20, 7], ["helmet", 20.0, 14, 12], ["boot", 22.0, 10, 14], ["wrench", 26.0, 9, 18],
	["extinguisher", 34.0, 9, 28], ["robot", 38.0, 6, 40], ["crate", 48.0, 9, 45], ["drum", 56.0, 8, 60], ["vending", 74.0, 5, 100], ["forklift", 92.0, 3, 160],
]

var at := HALL * 0.5
var speed := Vector2.ZERO
var girth := START
var rolled := Vector2.ZERO
var walked := 0.0
var facing := "right"
## Each thing: {"kind", "at", "size", "pay", "turn", "way"}.
var things: Array[Dictionary] = []
## What is stuck to the ball, newest last: {"kind", "angle", "size"}.
var stuck: Array[Dictionary] = []
var picked := 0
var bump_at := -99.0
var bump_spot := Vector2.ZERO
var pick_at := -99.0
var bear := Vector2(-400, 640)
var bear_on := false
var bear_gone_at := -99.0


func _init() -> void:
	verb = "滾過去"
	hint = [["方向鍵", "滾"], ["比球小", "會黏上"], ["比球大", "會撞散"]]
	round_seconds = 55.0
	thresholds = [240, 850, 1650]
	verdicts = ["你被自己的棉球捲進去了。", "看起來像一顆會走路的灰塵。", "倉庫裡少了一台販賣機。", "整條產線都黏在你的球上。"]
	variants = [
		{"id": "clutter", "label": "滿地都是零件", "small": 1.35, "big": 0.9},
		{"id": "heavy", "label": "剛進了一批大的", "small": 1.0, "big": 1.4},
	]
	participation_buttons = STEER_INPUT
	score_label = "棉重"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	at = HALL * 0.5
	speed = Vector2.ZERO
	girth = START
	rolled = Vector2.ZERO
	picked = 0
	stuck.clear()
	things.clear()
	bump_at = -99.0
	pick_at = -99.0
	bear_on = false
	bear_gone_at = -99.0
	bear = Vector2(-160, HALL.y * 0.5)
	for row in JUNK:
		for index in roundi(int(row[2]) * float(variant.small if float(row[1]) < 30.0 else variant.big)): _drop(row)


func _drop(row: Array) -> void:
	for attempt in 16:
		var spot := Vector2(rng.randf_range(90.0, HALL.x - 90.0), rng.randf_range(90.0, HALL.y - 90.0))
		# The start is ringed by small stuff, the heavy goods stand off.
		if spot.distance_to(at) < float(row[1]) * 4.2 + 60.0: continue
		if things.any(func(thing: Dictionary) -> bool: return Vector2(thing.at).distance_to(spot) < float(thing.size) + float(row[1]) + 8.0): continue
		things.append({"kind": row[0], "at": spot, "size": row[1], "pay": row[3], "turn": rng.randf_range(-0.4, 0.4), "way": Vector2.from_angle(rng.randf() * TAU)})
		return


func _play(delta: float) -> void:
	_roll(delta)
	for thing in things:
		if thing.kind == "robot":
			# Sweepers mind their own business until the wool is nearly on them.
			var gap: Vector2 = Vector2(thing.at) - at
			if gap.length() < girth + 190.0 and girth * FIT > float(thing.size): thing.way = gap.normalized()
			thing.at += Vector2(thing.way) * pace(105.0) * delta
			for axis in 2:
				if thing.at[axis] < 70.0 or thing.at[axis] > HALL[axis] - 70.0: thing.way[axis] *= -1.0
			thing.at = Vector2(thing.at).clamp(Vector2(70, 70), HALL - Vector2(70, 70))
	_touch()
	_bear(delta)


func _roll(delta: float) -> void:
	var push := stick()
	speed += push.normalized() * PUSH * delta
	speed -= speed * GRIP * delta
	speed = speed.limit_length(TOP * (1.0 + girth / 260.0))
	var start := at
	at = (at + speed * delta).clamp(Vector2.ONE * girth, HALL - Vector2.ONE * girth)
	for axis in 2:
		if at[axis] <= girth or at[axis] >= HALL[axis] - girth: speed[axis] *= -0.35
	rolled += (at - start) / girth
	walked += at.distance_to(start)
	if push.x != 0.0: facing = "right" if push.x > 0.0 else "left"
	elif push.y != 0.0: facing = "front" if push.y > 0.0 else "back"


func fits(size_now: float) -> bool:
	return size_now < girth * FIT * (1.15 if assisted else 1.0)


func _touch() -> void:
	for index in range(things.size() - 1, -1, -1):
		var thing := things[index]
		var gap: Vector2 = Vector2(thing.at) - at
		if not touched or gap.length() > girth + float(thing.size) * 0.8: continue
		if fits(thing.size):
			things.remove_at(index)
			_stick(str(thing.kind), gap.angle(), thing.size)
			add_score(int(thing.pay), "黏走了" if float(thing.size) >= 70.0 else "")
			sound(mini(4, 1 + int(float(thing.size) / 22.0)))
			if float(thing.size) >= 70.0: feel(&"big")
			continue
		_bump(gap, float(thing.size))


func _stick(kind: String, angle: float, size_now: float) -> void:
	girth = sqrt(girth * girth + GROW * size_now * size_now)
	pick_at = clock
	picked += 1
	stuck.append({"kind": kind, "angle": angle - rolled.x, "size": size_now})
	if stuck.size() > 16: stuck.pop_front()


func _bump(gap: Vector2, size_now: float) -> void:
	at -= gap.normalized() * maxf(0.0, girth + size_now * 0.8 - gap.length() + 1.0)
	if clock - bump_at < 0.5: return
	var hard := speed.length() > 120.0
	speed = -gap.normalized() * 210.0
	bump_at = clock
	bump_spot = at + gap.normalized() * girth
	sound(0)
	if hard:
		girth = maxf(START * 0.8, girth * 0.95)
		if not stuck.is_empty(): stuck.pop_back()
		add_mistake("這個太大了")


func _bear(delta: float) -> void:
	if not bear_on:
		if heat() < 0.5 or bear_gone_at > 0.0: return
		bear_on = true
		say("熊來上班了", false)
		sound(0)
	var gap := at - bear
	bear += gap.normalized() * pace(128.0) * delta
	if gap.length() > girth + BEAR_SIZE * 0.75: return
	if fits(BEAR_SIZE):
		bear_on = false
		bear_gone_at = clock
		_stick("bear", (-gap).angle(), BEAR_SIZE)
		add_score(BEAR_PAY, "連熊都黏上去了")
		feel(&"big", 1.5)
		sound(4)
		return
	girth = maxf(START, girth * 0.72)
	while stuck.size() > 3: stuck.pop_back()
	blunder("你被踩過去了", SQUASHED, at)


func _back() -> void:
	bear = Vector2(-160 if at.x > HALL.x * 0.5 else HALL.x + 160, rng.randf_range(200.0, HALL.y - 200.0))
	speed = Vector2.ZERO


func _picture(into: Dictionary) -> void:
	into.at = at
	into.speed = speed
	into.girth = girth
	into.rolled = rolled
	into.walked = walked
	into.facing = facing
	into.things = things
	into.stuck = stuck
	into.bump_at = bump_at
	into.bump_spot = bump_spot
	into.pick_at = pick_at
	into.bear = bear
	into.bear_on = bear_on
	into.hall = HALL
	into.fit = girth * FIT * (1.15 if assisted else 1.0)
