extends "res://game/minigames/candy/plant_driver.gd"
## 三層壓餅: the press goes wherever the worker stands. Stand among the biscuits,
## wait for the shadow to lock, get out from under it. The more biscuits lie in
## the square, the more the stamp is worth.
##
## Halfway through a second press starts up, out of step with the first.

const View = preload("res://game/minigames/arcade/filling_press_view.gd")
const FLOOR := Rect2(110, 186, 1060, 442)
const HALF := Vector2(104, 82)
const WALK := 330.0
const FLAT := 1.8
const ROBOT_PAY := 70

var at := Vector2(640, 420)
var walked := 0.0
var moving := false
var facing := "front"
## Each press: {"at", "act" ("follow", "lock", "down", "up"), "since", "count"}.
var presses: Array[Dictionary] = []
## Each biscuit: {"at", "fall_at", "kind"}.
var biscuits: Array[Dictionary] = []
var robots: Array[Dictionary] = []
var sealed: Array[Dictionary] = []
var next_biscuit := 0.0
var next_robot := 6.0
var stamps := 0
var second_said := false


func _init() -> void:
	verb = "引它壓下來"
	hint = [["方向鍵", "站進餅乾堆，再跑開"]]
	round_seconds = 50.0
	thresholds = [1500, 2400, 3200]
	verdicts = ["你現在跟夾心一樣厚。", "有封了幾片，上面有你的鞋印。", "機器以為你是領班。", "三層都封好了，沒有把你封進去。"]
	variants = [
		{"id": "spread", "label": "餅乾會掉得到處都是", "clump": 0.35, "gap": 0.62},
		{"id": "clump", "label": "餅乾會一把一把掉下來", "clump": 0.8, "gap": 0.7},
	]
	participation_buttons = STEER_INPUT
	score_label = "壓合"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	at = Vector2(640, 440)
	walked = 0.0
	biscuits.clear()
	robots.clear()
	sealed.clear()
	presses.clear()
	presses.append({"at": Vector2(640, 300), "act": "follow", "since": 0.0, "count": 0})
	next_biscuit = 0.0
	next_robot = 6.0
	stamps = 0
	second_said = false
	for index in 8: _drop_biscuit()


func _drop_biscuit() -> void:
	if biscuits.size() >= 26: return
	var spot := Vector2(rng.randf_range(FLOOR.position.x + 50, FLOOR.end.x - 50), rng.randf_range(FLOOR.position.y + 40, FLOOR.end.y - 30))
	if not biscuits.is_empty() and rng.randf() < float(variant.clump):
		var near: Vector2 = biscuits[rng.randi() % biscuits.size()].at
		spot = (near + Vector2(rng.randf_range(-80, 80), rng.randf_range(-62, 62))).clamp(FLOOR.position + Vector2(40, 34), FLOOR.end - Vector2(40, 24))
	biscuits.append({"at": spot, "fall_at": clock, "kind": rng.randi() % 3})


func follow_seconds() -> float:
	return window(lerpf(1.75, 1.05, heat()))


func lock_seconds() -> float:
	return window(lerpf(0.72, 0.46, heat()))


func _play(delta: float) -> void:
	_walk(delta)
	next_biscuit -= delta
	if next_biscuit <= 0.0:
		next_biscuit = float(variant.gap) * (1.0 - 0.35 * heat())
		_drop_biscuit()
	next_robot -= delta
	if next_robot <= 0.0:
		next_robot = rng.randf_range(5.0, 8.0)
		robots.append({"at": Vector2(FLOOR.position.x - 60, rng.randf_range(FLOOR.position.y + 60, FLOOR.end.y - 40)), "way": 1.0})
	for index in range(robots.size() - 1, -1, -1):
		robots[index].at.x += pace(118.0) * delta
		if robots[index].at.x > FLOOR.end.x + 80: robots.remove_at(index)
	for index in range(sealed.size() - 1, -1, -1):
		if clock - float(sealed[index].at_time) > 1.0: sealed.remove_at(index)
	if presses.size() < 2 and heat() >= 0.5:
		presses.append({"at": Vector2(640, 300), "act": "follow", "since": clock + 0.6, "count": 0})
		if not second_said:
			second_said = true
			say("第二台也開了", false)
			sound(0)
	for press in presses:
		_run(press, delta)
		if cut(): return


func _during(delta: float) -> void:
	for press in presses:
		if press.act == "down" and clock - press.since > 0.3:
			press.act = "up"
			press.since = clock


func _walk(delta: float) -> void:
	var push := stick()
	moving = push != Vector2.ZERO
	if not moving: return
	var start := at
	at = (at + push.normalized() * WALK * delta).clamp(FLOOR.position + Vector2(20, 26), FLOOR.end - Vector2(20, 6))
	walked += at.distance_to(start)
	facing = ("right" if push.x > 0 else "left") if push.x != 0 else ("front" if push.y > 0 else "back")


func _run(press: Dictionary, delta: float) -> void:
	var since: float = clock - press.since
	match str(press.act):
		"follow":
			# It drifts after him and settles just before it makes up its mind.
			press.at = Vector2(press.at).lerp(at, 1.0 - exp(-6.0 * delta)).clamp(FLOOR.position + HALF * 0.6, FLOOR.end - HALF * 0.5)
			if since > follow_seconds():
				press.act = "lock"
				press.since = clock
				sound(1)
		"lock":
			if since > lock_seconds():
				press.act = "down"
				press.since = clock
				_stamp(press)
		"down":
			if since > 0.3:
				press.act = "up"
				press.since = clock
		_:
			if since > 0.45:
				press.act = "follow"
				press.since = clock


func under(press: Dictionary, spot: Vector2, slack := 0.0) -> bool:
	var way := (spot - Vector2(press.at)).abs()
	return way.x < HALF.x + slack and way.y < HALF.y + slack


static func pay(count: int) -> int:
	return 12 * count + 9 * count * count


func _stamp(press: Dictionary) -> void:
	stamps += 1
	var count := 0
	for index in range(biscuits.size() - 1, -1, -1):
		if clock - float(biscuits[index].fall_at) > 0.35 and under(press, biscuits[index].at):
			biscuits.remove_at(index)
			count += 1
	var crushed := 0
	for index in range(robots.size() - 1, -1, -1):
		if under(press, robots[index].at, 10.0):
			robots.remove_at(index)
			crushed += 1
	press.count = count
	if under(press, at, -9.0 if assisted else -3.0):
		blunder("你被壓扁了", FLAT, at)
		return
	if under(press, at, 26.0): feel(&"near", 0.9, at)
	# Luck does not pay: he has to have lured it somewhere first.
	if count + crushed == 0 or walked <= 0.0:
		sound(0)
		return
	sealed.append({"at": press.at, "at_time": clock, "count": count})
	add_score(pay(count) + crushed * ROBOT_PAY, "壓到警衛" if crushed > 0 else ("封 %d 片" % count))
	if count >= 4 or crushed > 0: feel(&"big", 0.7 + 0.1 * count, press.at)
	sound(3)


func _back() -> void:
	for press in presses:
		press.act = "follow"
		press.since = clock
	at = Vector2(640, 440)


func _picture(into: Dictionary) -> void:
	into.at = at
	into.walked = walked
	into.moving = moving
	into.facing = facing
	into.presses = presses
	into.biscuits = biscuits
	into.robots = robots
	into.sealed = sealed
	into.half = HALF
	into.follow_seconds = follow_seconds()
	into.lock_seconds = lock_seconds()
