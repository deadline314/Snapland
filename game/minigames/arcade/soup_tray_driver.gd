extends "res://game/minigames/nightmarket/market_driver.gd"
## 端三碗湯: carry three bowls across a noodle shop in the middle of a fight.
## The soup keeps going when the waiter stops, so every dodge costs a sip;
## stools come down on marked spots and people fly past at head height.

const LEFT := 150.0
const RIGHT := 1130.0
const TOP_SPEED := 330.0
const PUSH := 560.0
const STOP := 700.0
const SLOSH := 0.0015
const SPRING := 21.0
const DAMP := 2.3
const BRIM := 0.62
const LEAK := 0.55
const BODY := 40.0
const BOWL_PAY := 34
const ALL_PAY := 28
const FALL_SECONDS := 1.05
const FLY_PACE := 720.0

var at := LEFT
var speed := 0.0
var walked := 0.0
var facing := 1
var ducking := false
## How far the soup leans against the bowls; past BRIM it goes over the side.
var lean := 0.0
var lean_speed := 0.0
var bowls: Array[float] = [1.0, 1.0, 1.0]
var goal_right := true
## Falling stools {"x", "born", "kind"}, flying men {"x", "way", "born"}, punches {"x", "way", "born", "hit"}.
var falling: Array[Dictionary] = []
var fliers: Array[Dictionary] = []
var landed: Array[Dictionary] = []
var trips := 0
var serve_at := -99.0
var serve_right := true
var paid := 0
var spill_at := -99.0
var break_at := -99.0
var break_spot := Vector2.ZERO
var ducked_at := -99.0
var _next_fall := 0.0
var _next_fly := 0.0
var _hurt := 0.0


func _init() -> void:
	verb = "端著湯，從打架的人中間過去"
	hint = [["← →", "走，急停湯會灑"], ["↓", "蹲"]]
	round_seconds = 50.0
	thresholds = [230, 580, 940]
	verdicts = ["湯都在地上，老闆正在看你。", "三碗都有上桌，只是少了兩口。", "三碗都是滿的，老闆不敢相信。", "打架的人停下來幫你開門。"]
	variants = [
		{"id": "stools", "label": "今天會丟椅子", "fall": 1.0, "fly": 6.4},
		{"id": "people", "label": "今天會丟人過來", "fall": 1.75, "fly": 2.9},
	]
	participation_buttons = [&"left", &"right", &"down"]
	score_label = "小費"
	view_script = load("res://game/minigames/arcade/soup_tray_view.gd")


func _open() -> void:
	at = LEFT
	speed = 0.0
	walked = 0.0
	facing = 1
	ducking = false
	goal_right = true
	falling.clear()
	fliers.clear()
	landed.clear()
	trips = 0
	serve_at = -99.0
	spill_at = -99.0
	break_at = -99.0
	ducked_at = -99.0
	_hurt = 0.0
	_next_fall = 1.1
	_next_fly = 3.0
	_refill()


func _refill() -> void:
	bowls = [1.0, 1.0, 1.0]
	lean = 0.0
	lean_speed = 0.0


func _play(delta: float) -> void:
	_brawl(delta)
	_hurt = maxf(0.0, _hurt - delta)
	ducking = holding(&"down")
	var push := way().x if not ducking else 0.0
	var before := speed
	var goal := push * TOP_SPEED
	speed = move_toward(speed, goal, (PUSH if push != 0.0 and signf(push) == signf(speed + push) else STOP) * delta)
	if push != 0.0: facing = int(signf(push))
	var step := speed * delta
	at += step
	if at < LEFT or at > RIGHT:
		at = clampf(at, LEFT, RIGHT)
		speed = 0.0
		before = 0.0
	walked += absf(step)
	_slosh((speed - before) / delta, delta)
	_strike()
	if stunned <= 0.0 and ((goal_right and at >= RIGHT - 6.0) or (not goal_right and at <= LEFT + 6.0)): _serve()


func _slosh(push: float, delta: float) -> void:
	lean_speed += (-push * SLOSH * SPRING * 0.5 - lean * SPRING - lean_speed * DAMP) * delta
	lean += lean_speed * delta
	var over := absf(lean) - window(BRIM)
	if over <= 0.0 or not touched or stage != "play": return
	if clock - spill_at > 0.3: sound(129)
	spill_at = clock
	for index in 3: bowls[index] = maxf(0.0, bowls[index] - LEAK * (0.4 + over * 2.0) * delta * float(bowls[index] > 0.0))


func soup() -> float:
	return bowls[0] + bowls[1] + bowls[2]


func _brawl(delta: float) -> void:
	_next_fall -= delta
	if _next_fall <= 0.0:
		_next_fall = float(variant.fall) * rng.randf_range(0.75, 1.25) * lerpf(1.25, 0.7, heat())
		# Half of them are thrown at where the waiter is about to be.
		var x := at + speed * FALL_SECONDS + rng.randf_range(-50, 50) if rng.randf() < 0.55 else rng.randf_range(LEFT + 60, RIGHT - 60)
		falling.append({"x": clampf(x, LEFT + 70.0, RIGHT - 70.0), "born": clock, "kind": rng.randi() % 3})
	_next_fly -= delta
	if _next_fly <= 0.0:
		_next_fly = float(variant.fly) * rng.randf_range(0.8, 1.25) * lerpf(1.1, 0.72, heat())
		var way_in := -1.0 if rng.randf() < 0.5 else 1.0
		fliers.append({"x": 640.0 - way_in * 1180.0, "way": way_in, "born": clock, "past": false})
	for flier in fliers: flier.x = float(flier.x) + float(flier.way) * pace(FLY_PACE) * delta
	for index in range(fliers.size() - 1, -1, -1):
		if (float(fliers[index].x) - 640.0) * float(fliers[index].way) > 900.0: fliers.remove_at(index)
	for index in range(landed.size() - 1, -1, -1):
		if clock - float(landed[index].at) > 0.8: landed.remove_at(index)


func fall_seconds() -> float:
	return window(FALL_SECONDS)


func _strike() -> void:
	for index in range(falling.size() - 1, -1, -1):
		var thing := falling[index]
		if clock - float(thing.born) < fall_seconds(): continue
		falling.remove_at(index)
		landed.append({"x": thing.x, "at": clock, "kind": thing.kind})
		sound(52)
		var off := absf(float(thing.x) - at)
		if off < BODY + 12.0: _break("被砸中了")
		elif off < BODY + 48.0: feel(&"near", 0.7, Vector2(at, 420))
	for flier in fliers:
		if bool(flier.past) or absf(float(flier.x) - at) > 34.0: continue
		flier.past = true
		if ducking:
			ducked_at = clock
			feel(&"near", 0.8, Vector2(at, 420))
		else: _break("被人撞到了")


func _break(word: String) -> void:
	if _hurt > 0.0 or stage != "play" or not touched: return
	_hurt = 0.9
	var last := -1
	for index in 3:
		if bowls[index] > 0.0: last = index
	if last >= 0: bowls[last] = 0.0
	break_at = clock
	break_spot = Vector2(at, 560)
	speed *= 0.3
	add_mistake(word)
	sound(50)
	if soup() <= 0.02: blunder("三碗都灑光了", 1.5)


func _serve() -> void:
	var full := soup()
	paid = 0
	for bowl in bowls: paid += roundi(BOWL_PAY * bowl)
	var whole := bowls.all(func(bowl: float) -> bool: return bowl > 0.72)
	if whole: paid += ALL_PAY
	trips += 1
	serve_at = clock
	serve_right = goal_right
	goal_right = not goal_right
	if whole and full > 2.75: feel(&"big")
	if paid > 0: pay(paid, "一滴都沒有灑" if full > 2.9 else ("三碗都到了" if whole else "送到了"), 74 + mini(trips, 9))
	_refill()


func _dazed(delta: float) -> void:
	speed = 0.0
	_brawl(delta)
	for index in range(falling.size() - 1, -1, -1):
		if clock - float(falling[index].born) > fall_seconds():
			landed.append({"x": falling[index].x, "at": clock, "kind": falling[index].kind})
			falling.remove_at(index)


func _recover() -> void:
	at = LEFT if goal_right else RIGHT
	_refill()


func _demo(_delta: float) -> void:
	act(&"right", clock > 0.3 and clock < 1.7)
	act(&"down", clock > 1.75)


func _show(into: Dictionary) -> void:
	into.at = at
	into.speed = speed
	into.walked = walked
	into.facing = facing
	into.ducking = ducking
	into.lean = lean
	into.brim = window(BRIM)
	into.bowls = bowls
	into.goal_right = goal_right
	into.falling = falling
	into.fall = fall_seconds()
	into.fliers = fliers
	into.landed = landed
	into.serve_at = serve_at
	into.serve_right = serve_right
	into.paid = paid
	into.spill_at = spill_at
	into.break_at = break_at
	into.break_spot = break_spot
	into.ducked_at = ducked_at
