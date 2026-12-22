extends "res://game/minigames/jobs/job_driver.gd"
## 躲探照燈: crates lie about the container yard, two searchlights sweep it and
## the steel boxes throw real shadows. Carry one crate out for little, or three
## at once for a lot. Halfway through a drone joins in and heads for the player.

const FIELD := Rect2(70, 176, 1140, 456)
const HOLE := Vector2(104, 404)
const SAFE := 62.0
const BODY := 13.0
const WALK := 275.0
const REACH := 34.0
const PAY: Array[int] = [0, 90, 240, 460]
const LIGHT_HALF := 0.19
const LIGHT_RANGE := 600.0
const NOTICE := 0.55
const CAUGHT := 1.5
const DRONE_SIGHT := 66.0
const DRONE_PACE := 60.0
const LAYOUTS: Array[Array] = [
	[Rect2(236, 244, 176, 76), Rect2(236, 470, 176, 76), Rect2(500, 340, 90, 176), Rect2(680, 226, 176, 76), Rect2(690, 460, 176, 76), Rect2(946, 330, 90, 176)],
	[Rect2(220, 330, 90, 176), Rect2(396, 226, 176, 76), Rect2(410, 500, 176, 76), Rect2(664, 340, 176, 76), Rect2(910, 220, 90, 176), Rect2(900, 484, 176, 76)],
]
const SPOTS: Array[Vector2] = [
	Vector2(456, 280), Vector2(456, 580), Vector2(640, 270), Vector2(640, 580), Vector2(880, 420), Vector2(620, 440),
	Vector2(1110, 230), Vector2(1110, 590), Vector2(1110, 410), Vector2(866, 200), Vector2(330, 420), Vector2(866, 590),
]

var player := HOLE
var facing := "right"
var walked := 0.0
var moving := false
var carried := 0
var crates: Array[Vector2] = []
## Each lamp: {"at", "aim", "swing", "rate", "phase", "angle"}.
var lamps: Array[Dictionary] = []
var drone := Vector2(1100, 200)
var drone_on := false
var exposure := 0.0
var caught_at := -99.0
var caught_spot := Vector2.ZERO
var pay_at := -99.0
var paid := 0
var haul := 0
var _push: Dictionary[StringName, bool] = {}


func _init() -> void:
	verb = "把箱子搬出去"
	hint = [["方向鍵", "走"], ["躲在鐵櫃後面", "就照不到"]]
	round_seconds = 55.0
	thresholds = [240, 600, 1000]
	verdicts = ["廣播說，祝你參觀愉快。", "有搬了一點，鞋底很響。", "保全室正在查今天是誰值班。", "整個場子都被你搬空了。"]
	variants = [
		{"id": "cross", "label": "燈會從兩邊掃過來", "layout": 0},
		{"id": "chase", "label": "兩盞燈會追著你跑", "layout": 1},
	]
	participation_buttons = STEER_INPUT
	score_label = "贓物"
	view_script = load("res://game/minigames/arcade/yard_sneak_view.gd")


func _begin_round(_variant: Dictionary) -> void:
	player = HOLE
	facing = "right"
	walked = 0.0
	carried = 0
	haul = 0
	exposure = 0.0
	caught_at = -99.0
	pay_at = -99.0
	drone_on = false
	drone = Vector2(1150, 200)
	_push.clear()
	crates.clear()
	for index in 4: _drop_crate()
	lamps = [
		{"at": Vector2(640, 172), "aim": PI * 0.5, "swing": 1.15, "rate": 0.62, "phase": rng.randf() * TAU, "angle": 0.0},
		{"at": Vector2(1216, 652), "aim": PI * 1.19, "swing": 0.62, "rate": 0.78, "phase": rng.randf() * TAU, "angle": 0.0},
	]
	if int(variant.layout) == 1: lamps[1].merge({"at": Vector2(1216, 182), "aim": PI * 0.82}, true)
	_turn_lamps()


func walls() -> Array:
	return LAYOUTS[int(variant.layout)]


func _drop_crate() -> void:
	var open := SPOTS.filter(func(spot: Vector2) -> bool:
		return not crates.has(spot) and spot.distance_to(player) > 160.0 and not walls().any(func(wall: Rect2) -> bool: return wall.grow(BODY + 6).has_point(spot)))
	if not open.is_empty(): crates.append(open[rng.randi() % open.size()])


func _turn_lamps() -> void:
	for lamp in lamps: lamp.angle = _aim(lamp, 0.0)


## Where a lamp points `ahead` seconds from now.
func _aim(lamp: Dictionary, ahead: float) -> float:
	return float(lamp.aim) + float(lamp.swing) * sin(float(lamp.phase) + _rate(lamp) * ahead)


func _rate(lamp: Dictionary) -> float:
	return pace(float(lamp.rate) * (1.0 + 0.55 * heat()))


func _warm_up(delta: float) -> void:
	_sweep(delta)


func _sweep(delta: float) -> void:
	for lamp in lamps: lamp.phase += _rate(lamp) * delta
	_turn_lamps()


func _press(button: StringName) -> void:
	_push[button] = true


func _release(button: StringName) -> void:
	_push.erase(button)


func frozen() -> bool:
	return clock - caught_at < CAUGHT


func _tick(delta: float) -> void:
	_sweep(delta)
	if frozen():
		moving = false
		return
	_walk(delta)
	if not drone_on and heat() >= 0.5:
		drone_on = true
		say("無人機飛起來了", false)
		sound(0)
	if drone_on:
		# It hunts for a few seconds, loses interest, and drifts back to its round.
		var hunting := fmod(clock, 6.5) < 3.2 and player.distance_to(HOLE) > SAFE
		drone = drone.move_toward(player if hunting else Vector2(990 if int(clock / 6.5) % 2 == 0 else 640, 300), pace(DRONE_PACE) * delta)
	var before := exposure
	exposure = clampf(exposure + (delta / window(NOTICE) if seen(player) else -delta * 1.6), 0.0, 1.0)
	if exposure >= 1.0: _catch()
	elif before > 0.6 and exposure <= 0.6 and exposure > 0.0 and not seen(player): feel(&"near", 0.8, player)
	for index in range(crates.size() - 1, -1, -1):
		if carried < 3 and crates[index].distance_to(player) < REACH:
			crates.remove_at(index)
			carried += 1
			sound(carried)
			say("%d 箱" % carried, true)
	if carried > 0 and player.distance_to(HOLE) < SAFE:
		paid = PAY[carried]
		add_score(paid, "運走了 %d 箱" % carried)
		if carried == 3: feel(&"big")
		haul += carried
		pay_at = clock
		sound(3)
		for index in carried: _drop_crate()
		carried = 0


func _walk(delta: float) -> void:
	var push := Vector2(float(_push.has(&"right")) - float(_push.has(&"left")), float(_push.has(&"down")) - float(_push.has(&"up")))
	moving = push != Vector2.ZERO
	if not moving: return
	# Three crates in the arms slow anybody down.
	var step := push.normalized() * WALK * (1.0 - 0.09 * carried) * delta
	var start := player
	# Short hops let him slide flush along a box at any frame rate.
	var hops := maxi(1, ceili(step.length() / 2.5))
	for hop in hops:
		for axis in [Vector2(step.x, 0), Vector2(0, step.y)]:
			var next: Vector2 = (player + axis / hops).clamp(FIELD.position, FIELD.end)
			if not walls().any(func(wall: Rect2) -> bool: return wall.grow(BODY).has_point(next)): player = next
	walked += player.distance_to(start)
	facing = ("right" if push.x > 0 else "left") if push.x != 0 else ("front" if push.y > 0 else "back")


func seen(spot: Vector2, ahead := 0.0) -> bool:
	if spot.distance_to(HOLE) < SAFE: return false
	if drone_on and spot.distance_to(drone) < DRONE_SIGHT: return true
	for lamp in lamps:
		var way: Vector2 = spot - lamp.at
		if way.length() > LIGHT_RANGE or absf(angle_difference(way.angle(), _aim(lamp, ahead))) > LIGHT_HALF: continue
		if not shaded(lamp.at, spot): return true
	return false


func shaded(from: Vector2, to: Vector2) -> bool:
	return walls().any(func(wall: Rect2) -> bool: return cut(from, to, wall) < 1.0)


## How far along from..to the segment meets the box; 1 when it does not.
static func cut(from: Vector2, to: Vector2, wall: Rect2) -> float:
	var way := to - from
	var enter := 0.0
	var leave := 1.0
	for axis in 2:
		if absf(way[axis]) < 0.0001:
			if from[axis] < wall.position[axis] or from[axis] > wall.end[axis]: return 1.0
			continue
		var a := (wall.position[axis] - from[axis]) / way[axis]
		var b := (wall.end[axis] - from[axis]) / way[axis]
		enter = maxf(enter, minf(a, b))
		leave = minf(leave, maxf(a, b))
	return enter if enter < leave else 1.0


func _catch() -> void:
	caught_at = clock
	caught_spot = player
	exposure = 0.0
	carried = 0
	while crates.size() < 4:
		var before := crates.size()
		_drop_crate()
		if crates.size() == before: break
	player = HOLE
	sound(0)
	funny_fail("看鏡頭喔")


func _snapshot(into: Dictionary) -> void:
	into.player = player
	into.facing = facing
	into.walked = walked
	into.moving = moving
	into.carried = carried
	into.crates = crates
	into.lamps = lamps
	into.walls = walls()
	into.drone = drone
	into.drone_on = drone_on
	into.exposure = exposure
	into.caught_at = caught_at
	into.caught_spot = caught_spot
	into.caught = CAUGHT
	into.pay_at = pay_at
	into.paid = paid
	into.haul = haul
