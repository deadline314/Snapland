extends "res://game/minigames/candy/plant_driver.gd"
## 抽一條糖絲: run, and the spool on his back leaves a thread of sugar. Cross the
## thread and the loop pulls tight round everything inside it. Sweepers shy from
## the thread, so a wide curve herds them. The red saws cut it, unless the loop
## closes round them first.

const View = preload("res://game/minigames/arcade/sugar_draw_view.gd")
const FLOOR := Rect2(80, 176, 1120, 460)
const RUN := 345.0
const LONGEST := 1500.0
const GAP := 11.0
const HIT := 30.0
const WOUND := 1.9
const TIGHT := 0.45
const SMALLEST := 2600.0
const PAY := 24
const BONUS := {"sweeper": 0, "gold": 90, "saw": 50}

var at := Vector2(640, 420)
var facing := "right"
var walked := 0.0
var moving := false
var thread: PackedVector2Array = []
## Each robot: {"at", "way", "speed", "kind" ("sweeper", "gold", "saw"), "turn_at"}.
var robots: Array[Dictionary] = []
var loop_line: PackedVector2Array = []
var loop_at := -99.0
var loop_count := 0
var bundled: Array[Vector2] = []
var snap_at := -99.0
var snap_line: PackedVector2Array = []
var saw_said := false


func _init() -> void:
	verb = "把它們圈起來"
	hint = [["方向鍵", "跑一圈，碰到自己的絲"]]
	round_seconds = 50.0
	thresholds = [220, 700, 1300]
	verdicts = ["你把自己包成一顆糖了。", "有捆到幾台，絲拉得很細。", "領班用手量過，沒有話說。", "整個車庫都在你的絲裡面。"]
	variants = [
		{"id": "crowd", "label": "機器人很多", "count": 12, "speed": 74.0},
		{"id": "quick", "label": "機器人跑得很快", "count": 10, "speed": 92.0},
	]
	participation_buttons = STEER_INPUT
	score_label = "捆貨"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	at = Vector2(640, 420)
	thread.clear()
	robots.clear()
	loop_at = -99.0
	snap_at = -99.0
	walked = 0.0
	saw_said = false
	while robots.size() < int(variant.count): _roll_in()


func _roll_in() -> void:
	var kind := "sweeper"
	var saws := robots.filter(func(robot: Dictionary) -> bool: return robot.kind == "saw").size()
	if heat() >= 0.4 and rng.randf() < 0.4 and saws < (1 if heat() < 0.7 else 2): kind = "saw"
	elif rng.randf() < 0.13: kind = "gold"
	var spot := Vector2(FLOOR.position.x + 20 if rng.randf() < 0.5 else FLOOR.end.x - 20, rng.randf_range(FLOOR.position.y + 30, FLOOR.end.y - 30))
	if stage == "ready" or play_time <= 0.0:
		for attempt in 12:
			spot = Vector2(rng.randf_range(FLOOR.position.x + 40, FLOOR.end.x - 40), rng.randf_range(FLOOR.position.y + 30, FLOOR.end.y - 30))
			if spot.distance_to(at) > 210.0: break
	robots.append({"at": spot, "way": Vector2.from_angle(rng.randf() * TAU), "speed": float(variant.speed) * (1.7 if kind == "gold" else rng.randf_range(0.8, 1.2)), "kind": kind, "turn_at": 0.0})


func _warm_up(delta: float) -> void:
	_drive(delta)


func _play(delta: float) -> void:
	if heat() >= 0.4 and not saw_said:
		saw_said = true
		say("紅色的會剪斷絲", false)
		sound(0)
	_run(delta)
	_drive(delta)
	_meet()
	var most := int(variant.count) + int(heat() * 3.0)
	if robots.size() < most and rng.randf() < delta * 2.2: _roll_in()


func _run(delta: float) -> void:
	var push := stick()
	moving = push != Vector2.ZERO
	if not moving: return
	var start := at
	at = (at + push.normalized() * RUN * delta).clamp(FLOOR.position, FLOOR.end)
	walked += at.distance_to(start)
	facing = ("right" if push.x > 0 else "left") if push.x != 0 else ("front" if push.y > 0 else "back")
	if thread.is_empty() or thread[thread.size() - 1].distance_to(at) >= GAP:
		var from := thread[thread.size() - 1] if not thread.is_empty() else start
		thread.append(at)
		_close(from, at)
	while thread.size() * GAP > LONGEST: thread.remove_at(0)


## Has the newest stretch crossed an old one?
func _close(from: Vector2, to: Vector2) -> void:
	for index in range(0, thread.size() - 6):
		var hit: Variant = Geometry2D.segment_intersects_segment(from, to, thread[index], thread[index + 1])
		var near := thread[index].distance_to(to) < (26.0 if assisted else 17.0) and index < thread.size() - 12
		if hit == null and not near: continue
		var line := thread.slice(index + 1)
		if hit != null: line.append(hit)
		if area(line) < SMALLEST: continue
		_pull(line)
		return


static func area(line: PackedVector2Array) -> float:
	var total := 0.0
	for index in line.size(): total += line[index].cross(line[(index + 1) % line.size()])
	return absf(total) * 0.5


static func pay(count: int) -> int:
	return PAY * count + 18 * count * count


func _pull(line: PackedVector2Array) -> void:
	thread.clear()
	loop_line = line
	loop_at = clock
	loop_count = 0
	bundled.clear()
	var extra := 0
	for index in range(robots.size() - 1, -1, -1):
		if not Geometry2D.is_point_in_polygon(robots[index].at, line): continue
		extra += int(BONUS[robots[index].kind])
		bundled.append(robots[index].at)
		robots.remove_at(index)
		loop_count += 1
	if loop_count == 0: return
	add_score(pay(loop_count) + extra, "捆 %d 台" % loop_count)
	if loop_count >= 3: feel(&"big", 0.6 + 0.2 * loop_count)
	sound(mini(4, 1 + loop_count))


func _drive(delta: float) -> void:
	for robot in robots:
		if clock > float(robot.turn_at):
			robot.turn_at = clock + rng.randf_range(0.9, 2.4)
			var way := Vector2(robot.way).rotated(rng.randf_range(-1.1, 1.1))
			# Saws have a nose for sugar.
			if robot.kind == "saw" and thread.size() > 8 and rng.randf() < 0.3 + 0.4 * heat(): way = (thread[rng.randi() % thread.size()] - Vector2(robot.at)).normalized()
			robot.way = way
		robot.at += Vector2(robot.way) * pace(float(robot.speed) * (1.0 + 0.35 * heat())) * delta
		for axis in 2:
			if robot.at[axis] < FLOOR.position[axis]: robot.way[axis] = absf(robot.way[axis])
			if robot.at[axis] > FLOOR.end[axis]: robot.way[axis] = -absf(robot.way[axis])


func _meet() -> void:
	for robot in robots:
		if Vector2(robot.at).distance_to(at) < HIT * (0.8 if assisted else 1.0):
			robot.way = (Vector2(robot.at) - at).normalized()
			thread.clear()
			blunder("捆到自己了", WOUND, at)
			return
		# A saw cuts the thread; everything else shies away from it.
		for index in range(0, thread.size() - 3, 2):
			var way := Vector2(robot.at) - thread[index]
			if way.length() > 15.0: continue
			if robot.kind == "saw":
				_snap(index)
				return
			robot.at = thread[index] + way.normalized() * 15.0
			robot.way = Vector2(robot.way).slide(way.normalized()) * 0.4 + way.normalized()
			robot.way = Vector2(robot.way).normalized()
			break


## The old end drops off; what he pulled since the cut is still good.
func _snap(index: int) -> void:
	snap_line = thread.slice(0, index + 1)
	thread = thread.slice(index + 3)
	if snap_line.size() < 6: return
	snap_at = clock
	say("絲斷掉了", false)
	sound(0)


func _back() -> void:
	for robot in robots:
		if Vector2(robot.at).distance_to(at) < 150.0: robot.at = at + (Vector2(robot.at) - at).normalized() * 190.0
		robot.at = Vector2(robot.at).clamp(FLOOR.position, FLOOR.end)


func _picture(into: Dictionary) -> void:
	into.at = at
	into.facing = facing
	into.walked = walked
	into.moving = moving
	into.thread = thread
	into.robots = robots
	into.loop_line = loop_line
	into.loop_at = loop_at
	into.loop_count = loop_count
	into.bundled = bundled
	into.snap_at = snap_at
	into.snap_line = snap_line
	into.tight = TIGHT
