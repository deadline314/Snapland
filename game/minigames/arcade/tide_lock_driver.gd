extends "res://game/minigames/harbor/harbor_driver.gd"
## 值夜開閘: hold to lift the sluice gate, let go and four tons come down.
## Smugglers pass under it, patrol boats must not, and the two arrive nose to
## tail. A gate dropped on a patrol boat pays twice what a closed one does.
##
## Keeping it shut is no answer: the tide stacks up behind the gate until it
## goes. Late in the night something enormous and yellow wants through, and the
## gate bounces off it.

const GATE := 640.0
const START := -140.0
const GONE := 1430.0
const RAISE := 0.34
const DROP := 0.13
const CLEAR := 0.62
const LENGTHS := {"smuggler": 176.0, "patrol": 190.0, "duck": 330.0}
const SPEED_START := 215.0
const SPEED_END := 330.0
const FILL := 0.072
const DRAIN := 0.3
const FLOOD := 1.9
const SPLIT := 1.3
const PASS_PAY := 20
const BUMP_PAY := 20
const SMASH_PAY := 50
const DUCK_PAY := 90
const FINE := 40
const PATIENCE := 1.4

var lift := 0.0
var level := 0.25
## {"kind", "x", "state", "at", "sly"}; state "run", "wait", "smashed",
## "bumped", "through".
var boats: Array[Dictionary] = []
var slam_at := -99.0
var slam_hard := false
var squeak_at := -99.0
var flood_at := -99.0
var row := 0
var passed := 0
var smashed := 0
var _next := 0.3
var _duck := false
var _last := ""


func _init() -> void:
	verb = "走私船放過去，警察來就砸下去"
	hint = [["按住空白鍵", "拉起閘門"], ["放開", "砸下去"]]
	round_seconds = 55.0
	thresholds = [640, 1000, 1400]
	verdicts = ["閘門砸到自己人，還砸了兩次。", "警察過去一半，走私船也過去一半。", "今天值夜的真的有在值夜。", "警察局打來問你缺不缺閘門油。"]
	variants = [
		{"id": "tail", "label": "警察會緊跟在船尾", "gap": 1.9, "tail": 0.6, "sly": 0.0},
		{"id": "sly", "label": "警察會把燈關掉", "gap": 1.75, "tail": 0.35, "sly": 0.45},
	]
	participation_buttons = [&"action"]
	score_label = "過閘費"
	view_script = load("res://game/minigames/arcade/tide_lock_view.gd")


func _start() -> void:
	lift = 0.0
	level = 0.25
	boats.clear()
	slam_at = -99.0
	squeak_at = -99.0
	flood_at = -99.0
	row = 0
	passed = 0
	smashed = 0
	_next = 0.0
	_duck = false
	_last = ""


func boat_speed() -> float:
	return pace(lerpf(SPEED_START, SPEED_END, heat()))


func open() -> bool:
	return lift >= CLEAR


func _launch() -> void:
	var kind := "patrol" if rng.randf() < 0.42 else "smuggler"
	if _last == kind and rng.randf() < 0.6: kind = "smuggler" if kind == "patrol" else "patrol"
	if _last.is_empty(): kind = "smuggler"
	if heat() > 0.52 and not _duck:
		_duck = true
		kind = "duck"
		say("那個是什麼", true)
	var from := START - (120.0 if kind == "duck" else 0.0)
	for boat in boats: from = minf(from, float(boat.x) - _half(boat.kind) - _half(kind) - 34.0)
	boats.append({"kind": kind, "x": from, "state": "run", "at": clock, "sly": kind == "patrol" and heat() > 0.3 and rng.randf() < float(variant.sly)})
	# A patrol boat likes to sit on somebody's stern.
	var close: bool = kind != "patrol" and rng.randf() < float(variant.tail)
	_next = (LENGTHS[kind] * 0.5 + 95.0 + 48.0) / boat_speed() if close else float(variant.gap) * lerpf(1.0, 0.66, heat()) * (1.3 if kind == "duck" else 1.0)
	_last = kind if not close else "smuggler"


func _half(kind: String) -> float:
	return LENGTHS[kind] * 0.5


func _advance(delta: float) -> void:
	_next -= delta
	if _next <= 0.0: _launch()
	if clock - flood_at < FLOOD:
		_wash(delta)
		return
	var was := lift
	var raise := held(&"action") and not down()
	lift = move_toward(lift, 1.0 if raise else 0.0, delta / (window(RAISE) if raise and not assisted else RAISE if raise else DROP))
	if not raise and was > 0.0 and lift <= 0.0: _landed(was)
	if not raise and was >= CLEAR * 0.72 and lift < was: _crush()
	level = clampf(level + (-DRAIN if open() else FILL * lerpf(1.0, 1.35, heat())) * delta, 0.0, 1.0)
	if level >= 1.0:
		_burst()
		return
	_sail(delta)


func _landed(_was: float) -> void:
	slam_at = clock
	slam_hard = false
	sound(38)


## The gate is on its way down: whoever is under it finds out.
func _crush() -> void:
	for boat in boats:
		if boat.state != "run" or absf(float(boat.x) - GATE) > _half(boat.kind) - 10.0: continue
		if boat.kind == "duck":
			if clock - squeak_at > 0.5: sound(GULL)
			squeak_at = clock
			lift = maxf(lift, CLEAR + 0.02)
			return
		boat.state = "smashed"
		boat.at = clock
		slam_at = clock
		slam_hard = true
		lift = 0.0
		sound(THUNDER)
		if boat.kind == "patrol":
			smashed += 1
			row += 1
			if earns(): add_score(SMASH_PAY + 5 * mini(6, row), "砸扁了")
			feel(&"big", 1.2, Vector2(GATE, 470))
		else:
			row = 0
			fall("砸到自己人了", SPLIT)
		return


func _sail(delta: float) -> void:
	var speed := boat_speed()
	var ahead := GONE + 400.0
	for index in range(boats.size()):
		var boat := boats[index]
		if boat.state in ["smashed", "bumped"]: continue
		var half := _half(boat.kind)
		var limit := ahead - half
		var barred: bool = lift < CLEAR and float(boat.x) + half <= GATE + 14.0 and boat.kind != "duck"
		if boat.kind == "duck": barred = lift < CLEAR and float(boat.x) + half <= GATE + 14.0
		if barred: limit = minf(limit, GATE - half - 6.0)
		var to := minf(float(boat.x) + speed * delta, limit)
		var stopped: bool = to < float(boat.x) + speed * delta - 0.01
		boat.x = maxf(float(boat.x), to)
		ahead = float(boat.x) - half - 22.0
		if stopped and barred and absf(float(boat.x) - (GATE - half - 6.0)) < 2.0: _knock(boat, index)
		elif stopped and boat.kind == "patrol" and boat.state == "run" and index > 0 and boats[index - 1].kind == "smuggler" and boats[index - 1].state == "wait":
			if clock - float(boats[index - 1].at) > PATIENCE * 0.8: _arrest(boats[index - 1])
		elif boat.state == "wait": boat.state = "run"
		if boat.state == "run" and float(boat.x) - half > GATE + 8.0: _through(boat)
	for index in range(boats.size() - 1, -1, -1):
		var boat := boats[index]
		if float(boat.x) > GONE + 160.0 or (boat.state in ["smashed", "bumped"] and clock - float(boat.at) > SPLIT): boats.remove_at(index)


func _knock(boat: Dictionary, _index: int) -> void:
	if boat.kind == "patrol":
		boat.state = "bumped"
		boat.at = clock
		sound(40)
		if earns(): add_score(BUMP_PAY, "撞到門了")
		return
	if boat.state != "wait":
		boat.state = "wait"
		boat.at = clock


func _arrest(boat: Dictionary) -> void:
	boat.state = "bumped"
	boat.at = clock
	row = 0
	sound(CROWD)
	if touched: add_mistake("在門口被抓了")


func _through(boat: Dictionary) -> void:
	boat.state = "through"
	if boat.kind == "patrol":
		row = 0
		sound(CROWD)
		if touched:
			add_score(-FINE)
			funny_fail("你把警察放進去了")
		return
	passed += 1
	row += 1
	if not earns(): return
	if boat.kind == "duck":
		add_score(DUCK_PAY, "牠付現金")
		feel(&"big", 1.2, Vector2(900, 440))
	else: add_score(PASS_PAY + 3 * mini(6, row))
	sound(64 + mini(16, row * 2))


func _burst() -> void:
	flood_at = clock
	level = 0.95
	row = 0
	sound(THUNDER)
	if touched: fall("閘門被水沖走了", FLOOD)


func _wash(delta: float) -> void:
	lift = move_toward(lift, 1.0, delta * 5.0)
	level = move_toward(level, 0.1, delta * 0.55)
	for boat in boats: boat.x = float(boat.x) + 760.0 * delta
	for index in range(boats.size() - 1, -1, -1):
		if float(boats[index].x) > GONE + 160.0: boats.remove_at(index)
	_next = maxf(_next, 0.5)


func _picture(into: Dictionary) -> void:
	into.lift = lift
	into.level = level
	into.boats = boats
	into.slam_at = slam_at
	into.slam_hard = slam_hard
	into.squeak_at = squeak_at
	into.flood_at = flood_at
	into.flood = FLOOD
	into.row = row
	into.split = SPLIT
	into.gate = GATE
	into.raising = held(&"action")
