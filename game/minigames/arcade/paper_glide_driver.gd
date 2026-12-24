extends "res://game/minigames/candy/plant_driver.gd"
## 紙機偷渡: a recipe folded into a paper plane goes from desk to desk and out of
## the window. The foreman walks the aisles; nobody may be seen holding it or
## throwing it. Holding the button throws over the neighbour's head, for double.
##
## Nobody can keep it for long either: a worker who panics eats the evidence.

const COLUMNS := 6
const ROWS := 3
const LEFT := 216.0
const PITCH := 170.0
const LINES: Array[float] = [270.0, 424.0, 578.0]
const AISLES: Array[float] = [330.0, 484.0]
const FLY := 0.3
const NERVE := 3.1
const SIGHT := 330.0
const SIGHT_HALF := 0.5
const NOTICE := 0.2
const CAUGHT := 1.9
const PASS_PAY := 14
const LONG_PAY := 42
const OUT_PAY := 130
const WAYS := {&"up": Vector2i(0, -1), &"down": Vector2i(0, 1), &"left": Vector2i(-1, 0), &"right": Vector2i(1, 0)}

## Mood of every desk: "calm", "sleep" (cannot throw at once), "snitch" (never).
var crew: Dictionary[Vector2i, String] = {}
var holder := Vector2i(0, 1)
var goal := Vector2i(0, 1)
var flight := 1.0
var held_for := 0.0
var leaving := false
var long_throw := false
var seen := 0.0
## Foremen: {"at", "way", "turn_at", "aisle"}.
var bosses: Array[Dictionary] = []
var out_at := -99.0
## Desks this plane has been on; only a new one pays.
var been: Dictionary[Vector2i, bool] = {}
var delivered := 0
var caught_by := ""
var second_said := false


func _init() -> void:
	verb = "把紙飛機傳出去"
	hint = [["方向鍵", "傳給隔壁"], ["按住空白鍵", "跳過一桌，分數加倍"]]
	round_seconds = 55.0
	thresholds = [800, 1200, 1500]
	verdicts = ["配方吃起來很有嚼勁。", "有傳出去一張，字都糊掉了。", "領班只有聞到紙的味道。", "明天對面的工廠會賣一樣的糖。"]
	variants = [
		{"id": "sleepy", "label": "有人在睡覺", "sleep": 4, "snitch": 1},
		{"id": "snitch", "label": "有人會告狀", "sleep": 1, "snitch": 3},
	]
	participation_buttons = []
	score_label = "偷渡"
	view_script = load("res://game/minigames/arcade/paper_glide_view.gd")


func _set_up(_choice: Dictionary) -> void:
	bosses.clear()
	bosses.append({"at": Vector2(980, AISLES[0]), "way": -1.0, "aisle": 0, "look_at": 0.0})
	out_at = -99.0
	delivered = 0
	second_said = false
	_new_plane()


func _new_plane() -> void:
	crew.clear()
	for y in ROWS:
		for x in COLUMNS: crew[Vector2i(x, y)] = "calm"
	holder = Vector2i(0, rng.randi() % ROWS)
	for kind in ["sleep", "snitch"]:
		for index in int(variant[kind]):
			for attempt in 20:
				var spot := Vector2i(1 + rng.randi() % (COLUMNS - 1), rng.randi() % ROWS)
				if crew[spot] != "calm": continue
				crew[spot] = kind
				if _way_out(holder): break
				crew[spot] = "calm"
	goal = holder
	been = {holder: true}
	flight = 1.0
	held_for = 0.0
	seen = 0.0
	leaving = false


## There is always a chain of honest neighbours to the window.
func _way_out(from: Vector2i) -> bool:
	var line: Array[Vector2i] = [from]
	var known := {from: true}
	while not line.is_empty():
		var spot: Vector2i = line.pop_front()
		if spot.x == COLUMNS - 1: return true
		for way: Vector2i in WAYS.values():
			var next := spot + way
			if crew.has(next) and not known.has(next) and crew[next] != "snitch":
				known[next] = true
				line.append(next)
	return false


static func desk(spot: Vector2i) -> Vector2:
	return Vector2(LEFT + spot.x * PITCH, LINES[clampi(spot.y, 0, ROWS - 1)])


func nerve() -> float:
	return window(NERVE * (1.0 - 0.3 * heat()))


func plane() -> Vector2:
	var from := desk(holder) + Vector2(0, -74)
	if flight >= 1.0: return from
	var to := desk(goal) + Vector2(0, -74) if not leaving else Vector2(1330, 250)
	return from.lerp(to, flight) - Vector2(0, (86.0 if long_throw else 44.0) * sin(flight * PI))


func _warm_up(delta: float) -> void:
	_patrol(delta)


func _push(button: StringName) -> void:
	if WAYS.has(button): _throw(WAYS[button])


func _throw(way: Vector2i) -> void:
	if flight < 1.0: return
	if crew[holder] == "sleep" and held_for < window(0.9) * 0.9:
		say("他還沒有醒", false)
		return
	long_throw = holding(&"action")
	var next := holder + way * (2 if long_throw else 1)
	if way == Vector2i.RIGHT and holder.x == COLUMNS - 1:
		leaving = true
		long_throw = false
	elif not crew.has(next): return
	else:
		leaving = false
		goal = next
	flight = 0.0
	sound(1)


func _play(delta: float) -> void:
	if heat() >= 0.5 and bosses.size() < 2:
		bosses.append({"at": Vector2(1180, AISLES[1]), "way": -1.0, "aisle": 1, "look_at": clock})
		if not second_said:
			second_said = true
			say("副領班也來了", false)
			sound(0)
	_patrol(delta)
	if flight < 1.0:
		flight = minf(1.0, flight + delta / FLY)
		if flight >= 1.0: _land()
	else:
		held_for += delta
		if held_for > nerve() and touched:
			_lose("吃掉了")
			return
		if held_for > nerve(): held_for = 0.0
	var watched := false
	for boss in bosses: watched = watched or sees(boss, plane())
	if watched and touched:
		seen += delta / window(NOTICE)
		if seen >= 1.0: _lose("領班看到了")
	else:
		if seen > 0.35: feel(&"near", 0.9, plane())
		seen = 0.0


func _land() -> void:
	if leaving:
		out_at = clock
		delivered += 1
		add_score(OUT_PAY, "飛出去了")
		feel(&"big")
		sound(3)
		_new_plane()
		return
	holder = goal
	held_for = 0.0
	if crew[holder] == "snitch":
		_lose("他舉手了")
		return
	if not been.has(holder): add_score(LONG_PAY if long_throw else PASS_PAY)
	been[holder] = true
	sound(2)


func _patrol(delta: float) -> void:
	for boss in bosses:
		boss.at.x += float(boss.way) * pace(96.0 + 70.0 * heat()) * delta
		if boss.at.x < 170.0: boss.way = 1.0
		elif boss.at.x > 1130.0: boss.way = -1.0
		elif clock - float(boss.look_at) > 3.4:
			# He likes to turn round for no reason at all.
			boss.look_at = clock + rng.randf_range(-0.8, 0.8)
			if rng.randf() < 0.3 + 0.25 * heat(): boss.way *= -1.0


## His lamp lights the row above and the row below, only in front of him.
func sees(boss: Dictionary, spot: Vector2) -> bool:
	var way := spot + Vector2(0, 40) - Vector2(boss.at)
	if way.x * float(boss.way) < 24.0 or way.length() > SIGHT: return false
	return absf(angle_difference(0.0 if float(boss.way) > 0.0 else PI, way.angle())) < SIGHT_HALF


func _lose(word: String) -> void:
	caught_by = word
	blunder(word, CAUGHT, desk(holder if flight >= 1.0 else goal))


func _back() -> void:
	_new_plane()


func _picture(into: Dictionary) -> void:
	into.crew = crew
	into.holder = holder
	into.goal = goal
	into.flight = flight
	into.plane = plane()
	into.nerve = clampf(held_for / nerve(), 0.0, 1.0)
	into.bosses = bosses
	into.seen = clampf(seen, 0.0, 1.0)
	into.out_at = out_at
	into.delivered = delivered
	into.caught_by = caught_by
	into.leaving = leaving
	into.reach = holding(&"action")
	into.sight = SIGHT
	into.sight_half = SIGHT_HALF
