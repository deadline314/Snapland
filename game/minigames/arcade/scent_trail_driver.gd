extends "res://game/minigames/nightmarket/market_driver.gd"
## 聞出暗攤: ten shuttered stalls in the dark and one of them is cooking. Its
## steam drifts with the wind, and a nose only reaches so far: walk up the
## smell and knock. The wind turns, other things stink too, and late in the
## round the stall itself gets up and runs.

const FIELD := Rect2(66, 176, 1148, 462)
const WALK := 300.0
const BODY := 15.0
const NOSE := 215.0
const PUFFS := 150
const PUFF_LIFE := 5.2
const PUFF_PACE := 92.0
const STALL := Vector2(126, 62)
const DOOR_REACH := 50.0
const FOUND := 70
const QUICK := 90
const PLACES: Array[Vector2] = [
	Vector2(210, 236), Vector2(470, 214), Vector2(742, 246), Vector2(1030, 226),
	Vector2(330, 404), Vector2(640, 412), Vector2(932, 398),
	Vector2(180, 548), Vector2(496, 556), Vector2(790, 546), Vector2(1092, 540),
]
const SMELLS := ["food", "perfume", "drain"]
const GAGS := ["towel", "bucket", "loan"]

var player := Vector2(640, 320)
var facing := "front"
var walked := 0.0
var moving := false
var wind := Vector2.RIGHT
var wind_goal := Vector2.RIGHT
var target := 0
## Stall index -> smell for the ones that only stink.
var stinkers: Dictionary[int, String] = {}
## Each: {"at", "born", "kind", "drift"}; a ring buffer.
var puffs: Array[Dictionary] = []
var found := 0
var found_at := -99.0
var found_spot := Vector2.ZERO
var gag := ""
var gag_at := -99.0
var gag_spot := Vector2.ZERO
var paid := 0
var run_at := -99.0
var run_from := Vector2.ZERO
var near_door := -1
var _since := 0.0
var _emit := 0.0
var _next_puff := 0
var _may_run := true
var _turn_in := 0.0


func _init() -> void:
	verb = "跟著香味走，找到攤子就敲門"
	hint = [["方向鍵", "走"], ["空白鍵", "敲門"]]
	round_seconds = 55.0
	thresholds = [400, 900, 1500]
	verdicts = ["你站在一間化工行的門口。", "有找到幾攤，鞋子沾到油了。", "老闆換了三個地方，你吃了三攤。", "攤子搬到哪裡，你就吃到哪裡。"]
	variants = [
		{"id": "gusty", "label": "風會一直變方向", "turn": 4.6, "stink": 1},
		{"id": "smelly", "label": "旁邊還有香水和水溝的味道", "turn": 8.5, "stink": 3},
	]
	participation_buttons = [&"left", &"right", &"up", &"down", &"action"]
	score_label = "嚮導費"
	view_script = load("res://game/minigames/arcade/scent_trail_view.gd")


func _open() -> void:
	player = Vector2(640, 322)
	facing = "front"
	walked = 0.0
	moving = false
	found = 0
	found_at = -99.0
	gag_at = -99.0
	run_at = -99.0
	puffs.clear()
	_next_puff = 0
	wind = Vector2.from_angle(rng.randf() * TAU)
	wind_goal = wind
	target = -1
	_hide_stall()
	# The street already smells when the round opens.
	for index in 60: _drift(0.07)


func _hide_stall() -> void:
	var far: Array[int] = []
	for index in PLACES.size():
		if index != target and PLACES[index].distance_to(player) > 330.0: far.append(index)
	target = far[rng.randi() % far.size()]
	stinkers.clear()
	var count := mini(3, int(variant.stink) + int(heat() > 0.45))
	while stinkers.size() < count:
		var index := rng.randi() % PLACES.size()
		if index != target and not stinkers.has(index): stinkers[index] = SMELLS[1 + stinkers.size() % 2]
	_since = 0.0
	_may_run = heat() > 0.4 and rng.randf() < 0.55
	wind_goal = Vector2.from_angle(rng.randf() * TAU)
	_turn_in = window(float(variant.turn))


func _drift(delta: float) -> void:
	_turn_in -= delta
	if _turn_in <= 0.0:
		_turn_in = window(float(variant.turn)) * rng.randf_range(0.8, 1.3)
		wind_goal = wind_goal.rotated(rng.randf_range(0.7, 1.7) * (1.0 if rng.randf() < 0.5 else -1.0))
	wind = Vector2.from_angle(rotate_toward(wind.angle(), wind_goal.angle(), 1.3 * delta))
	_emit += delta
	while _emit > 0.075:
		_emit -= 0.075
		_puff(target, "food")
		for index: int in stinkers:
			if rng.randf() < 0.55: _puff(index, stinkers[index])
	for puff in puffs:
		var old: float = clock - float(puff.born)
		puff.at += (wind * PUFF_PACE + Vector2.from_angle(float(puff.drift) + old * 2.2) * 26.0) * delta


func _puff(index: int, kind: String) -> void:
	var puff := {"at": PLACES[index] + Vector2(rng.randf_range(-34, 34), rng.randf_range(-14, 22)), "born": clock, "kind": kind, "drift": rng.randf() * TAU}
	if puffs.size() < PUFFS: puffs.append(puff)
	else:
		puffs[_next_puff] = puff
		_next_puff = (_next_puff + 1) % PUFFS


func _play(delta: float) -> void:
	_drift(delta)
	_since += delta
	_walk(delta)
	near_door = -1
	for index in PLACES.size():
		if _to_stall(player, index) < DOOR_REACH: near_door = index
	if _may_run and stage == "play" and near_door != target and player.distance_to(PLACES[target]) < 170.0: _run_off()


func _dazed(delta: float) -> void:
	moving = false
	_drift(delta)


static func _to_stall(from: Vector2, index: int) -> float:
	var box := Rect2(PLACES[index] - STALL * 0.5, STALL)
	return from.distance_to(from.clamp(box.position, box.end))


func _walk(delta: float) -> void:
	var push := way()
	moving = push != Vector2.ZERO
	if not moving: return
	var step := push.normalized() * WALK * delta
	var start := player
	var hops := maxi(1, ceili(step.length() / 3.0))
	for hop in hops:
		var from := player
		for part: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
			var next: Vector2 = (player + part / hops).clamp(FIELD.position, FIELD.end)
			var clear := true
			for index in PLACES.size():
				if _to_stall(next, index) < BODY: clear = false
			if clear: player = next
		if player == from: _round_corner(push, step.length() / hops)
	walked += player.distance_to(start)
	facing = ("right" if push.x > 0 else "left") if push.x != 0 else ("front" if push.y > 0 else "back")


## Walking straight into a stall slides him round its nearer corner.
func _round_corner(push: Vector2, step: float) -> void:
	for index in PLACES.size():
		if _to_stall(player + push.normalized() * 4.0, index) >= BODY: continue
		var off := player - PLACES[index]
		var side := Vector2(0, 1 if off.y >= 0 else -1) if absf(push.x) > absf(push.y) else Vector2(1 if off.x >= 0 else -1, 0)
		var next := (player + side * step).clamp(FIELD.position, FIELD.end)
		if range(PLACES.size()).all(func(other: int) -> bool: return _to_stall(next, other) >= BODY): player = next
		return


## The stall saw him coming.
func _run_off() -> void:
	_may_run = false
	run_from = PLACES[target]
	var best := -1
	for index in PLACES.size():
		var far := PLACES[index].distance_to(player)
		if index != target and not stinkers.has(index) and far > 260.0 and (best < 0 or far < PLACES[best].distance_to(player)): best = index
	if best < 0: return
	target = best
	run_at = clock
	say("攤子跑掉了", false)
	sound(131)


func _push(button: StringName) -> void:
	if button != &"action" or near_door < 0: return
	if near_door == target:
		paid = FOUND + roundi(QUICK * clampf(1.0 - _since / window(11.0), 0.0, 1.0))
		found += 1
		found_at = clock
		found_spot = PLACES[target]
		if paid > 130: feel(&"big")
		pay(paid, "這家還在煮", 76 + mini(found, 8))
		for puff in puffs:
			if puff.kind == "food": puff.born = float(puff.born) - 2.6
		_hide_stall()
		return
	gag = GAGS[(mistakes + near_door) % GAGS.size()]
	gag_at = clock
	gag_spot = PLACES[near_door]
	blunder({"towel": "他正在洗澡", "bucket": "被潑水了", "loan": "是地下錢莊"}[gag], 1.35, 128)
	if stage != "play": gag_at = -99.0


func _demo(_delta: float) -> void:
	var to := PLACES[target] - player
	act(&"left", to.x < -30.0)
	act(&"right", to.x > 30.0)
	act(&"up", to.y < -40.0)
	act(&"down", to.y > 40.0)


func _show(into: Dictionary) -> void:
	into.player = player
	into.facing = facing
	into.walked = walked
	into.moving = moving
	into.wind = wind
	into.puffs = puffs
	into.near_door = near_door
	into.found = found
	into.found_at = found_at
	into.found_spot = found_spot
	into.gag = gag
	into.gag_at = gag_at
	into.gag_spot = gag_spot
	into.run_at = run_at
	into.run_from = run_from
	into.run_to = PLACES[target]
	into.paid = paid
