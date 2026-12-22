extends "res://game/minigames/harbor/harbor_driver.gd"
## 拖走浮台: a tug that cannot stop steals other people's floats. Each one hangs
## on behind the last, the string pays by its length, and it only pays at the
## pier. A longer string is worth far more and is far harder to turn.
##
## The owner of the floats swims after the last one, climbs on and cuts it
## loose for himself. From half time he brings his brother.

const BASIN := Rect2(70, 180, 1140, 446)
const PIER := Rect2(70, 330, 74, 150)
const SPEED_START := 172.0
const SPEED_END := 236.0
const TURN := 3.0
const SPACING := 58.0
const HULL := 24.0
const FLOAT := 25.0
const TRAIL := 6.0
const LOOSE := 5
const OWNER_START := 96.0
const OWNER_END := 150.0
const PER := 12
const CRASH := 1.35
const HAUL := 0.55

var tug := Vector2(300, 400)
var aim := Vector2.RIGHT
## Points the tug has passed, newest first, TRAIL pixels apart.
var wake: PackedVector2Array = []
## Kinds of the floats in tow, first behind the tug first.
var string: Array[String] = []
## {"at", "drift", "kind"}
var loose: Array[Dictionary] = []
var buoys: Array[Vector2] = []
## {"at", "aim", "busy_at"}
var owners: Array[Dictionary] = []
var banked_at := -99.0
var banked := 0
var best := 0
var hooked_at := -99.0
var cut_at := -99.0
var cut_spot := Vector2.ZERO
var stolen := 0
var _brother := false


func _init() -> void:
	verb = "把浮台拖走，拖得越長越值錢"
	hint = [["← →", "轉舵"]]
	round_seconds = 55.0
	thresholds = [180, 460, 780]
	verdicts = ["浮台的主人游得比你快。", "有拖回來，只是少了一塊木板。", "主人還在水裡找他的浮台。", "今天碼頭多了一條街出來。"]
	variants = [
		{"id": "buoys", "label": "水面上有刺球", "buoys": 5, "owner": 1.0},
		{"id": "fit", "label": "主人很會游泳", "buoys": 3, "owner": 1.18},
	]
	participation_buttons = HORIZONTAL_INPUT
	score_label = "贓物"
	view_script = load("res://game/minigames/arcade/rope_tug_view.gd")


func _start() -> void:
	tug = Vector2(420, 400)
	aim = Vector2.RIGHT
	wake.clear()
	string.clear()
	loose.clear()
	owners.clear()
	buoys.clear()
	banked_at = -99.0
	hooked_at = -99.0
	cut_at = -99.0
	best = 0
	stolen = 0
	_brother = false
	for tries in 100:
		if buoys.size() >= int(variant.buoys): break
		var at := _clear_spot(150.0)
		if at.x > 300.0 and at.distance_to(Vector2(520, 400)) > 130.0: buoys.append(at)
	for index in LOOSE: _float()


func _clear_spot(room: float) -> Vector2:
	var at := Vector2.ZERO
	for tries in 40:
		at = Vector2(rng.randf_range(BASIN.position.x + 150.0, BASIN.end.x - 60.0), rng.randf_range(BASIN.position.y + 50.0, BASIN.end.y - 50.0))
		var clear := at.distance_to(tug) > 150.0
		for buoy in buoys:
			if buoy.distance_to(at) < room: clear = false
		for raft in loose:
			if raft.at.distance_to(at) < 90.0: clear = false
		if clear: break
	return at


func _float() -> void:
	loose.append({"at": _clear_spot(80.0), "drift": Vector2.from_angle(rng.randf() * TAU) * 7.0, "kind": "sofa" if rng.randf() < 0.14 else "raft"})


func speed() -> float:
	return pace(lerpf(SPEED_START, SPEED_END, heat()))


## Where float number `index` of the string is.
func towed(index: int) -> Vector2:
	var step := int((index + 1) * SPACING / TRAIL)
	if wake.is_empty(): return tug
	return wake[mini(step, wake.size() - 1)]


## What the string would bring right now; a sofa counts as three floats.
func worth() -> int:
	var units := 0
	for kind in string: units += 3 if kind == "sofa" else 1
	return PER * units * (units + 1) / 2


func _advance(delta: float) -> void:
	for raft in loose:
		raft.at += raft.drift * delta
		if not BASIN.grow(-30).has_point(raft.at): raft.drift = (raft.at as Vector2).direction_to(BASIN.get_center()) * 7.0
	_owners(delta)
	if down():
		if clock - down_at > CRASH * 0.75 and not wake.is_empty(): _relaunch()
		return
	if not touched: return
	aim = aim.rotated(axis() * TURN * delta)
	tug += aim * speed() * delta
	if wake.is_empty() or wake[0].distance_to(tug) >= TRAIL:
		wake.insert(0, tug)
		if wake.size() > 400: wake.resize(400)
	_hook()
	if PIER.has_point(tug) or (tug.x < BASIN.position.x + 60.0 and PIER.grow(26).has_point(tug)):
		_bank()
		return
	if not BASIN.has_point(tug):
		_crash("撞到牆")
		return
	for buoy in buoys:
		if buoy.distance_to(tug) < HULL + 20.0:
			_crash("被刺球扎到")
			return
	if clock - cut_at < 0.6: return
	for index in range(2, string.size()):
		if towed(index).distance_to(tug) < HULL + 12.0:
			_cut(index)
			return


func _hook() -> void:
	if not touched: return
	for index in range(loose.size() - 1, -1, -1):
		var raft := loose[index]
		if raft.at.distance_to(tug) < HULL + FLOAT:
			string.append(raft.kind)
			loose.remove_at(index)
			hooked_at = clock
			sound(56 + mini(20, string.size() * 2))
			if string.size() == 2 and owners.is_empty(): _swim_out()
			_float()


func _bank() -> void:
	banked = string.size()
	if banked > 0:
		best = maxi(best, banked)
		add_score(worth(), "%d 座全部收下" % banked)
		sound(79)
		if banked >= 4: feel(&"big", 1.0, Vector2(150, 400))
	banked_at = clock
	string.clear()
	wake.clear()
	# Out again the way it came, bow to the open water.
	aim = Vector2.RIGHT
	tug = Vector2(BASIN.position.x + 92.0, clampf(tug.y, PIER.position.y + 20.0, PIER.end.y - 20.0))


func _crash(word: String) -> void:
	for index in string.size():
		loose.append({"at": towed(index).clamp(BASIN.position + Vector2(40, 40), BASIN.end - Vector2(40, 40)), "drift": Vector2.from_angle(rng.randf() * TAU) * 14.0, "kind": string[index]})
	while loose.size() > LOOSE + 3: loose.pop_front()
	string.clear()
	sound(THUNDER)
	fall(word, CRASH)


func _relaunch() -> void:
	wake.clear()
	tug = Vector2(BASIN.position.x + 92.0, PIER.get_center().y)
	aim = Vector2.RIGHT


## Crossing the own line sets everything behind the crossing adrift.
func _cut(index: int) -> void:
	cut_at = clock
	cut_spot = towed(index)
	for rest in range(index, string.size()):
		loose.append({"at": towed(rest), "drift": Vector2.from_angle(rng.randf() * TAU) * 16.0, "kind": string[rest]})
	string.resize(index)
	while loose.size() > LOOSE + 4: loose.pop_front()
	sound(LATCH)
	add_mistake("壓斷自己的繩子")


func _swim_out() -> void:
	var from := Vector2(BASIN.end.x + 40.0, rng.randf_range(240, 570))
	owners.append({"at": from, "aim": Vector2.LEFT, "busy_at": -99.0})
	say("主人下水了", false)
	sound(CROWD)


func _owners(delta: float) -> void:
	if heat() > 0.5 and not _brother and not owners.is_empty():
		_brother = true
		_swim_out()
		say("他弟弟也來了", false)
	for man in owners:
		if clock - man.busy_at < 2.2:
			man.at += man.aim * 26.0 * delta
			continue
		var goal: Vector2 = towed(string.size() - 1) if not string.is_empty() and not down() else BASIN.get_center() + Vector2(200, 0)
		man.aim = (man.aim as Vector2).lerp(man.at.direction_to(goal), minf(1.0, delta * 4.0)).normalized()
		man.at += man.aim * pace(lerpf(OWNER_START, OWNER_END, heat())) * float(variant.owner) * delta
		if not string.is_empty() and man.at.distance_to(goal) < 30.0:
			string.pop_back()
			stolen += 1
			man.busy_at = clock
			sound(LATCH)
			add_mistake("被他搶回去了")


func _picture(into: Dictionary) -> void:
	into.tug = tug
	into.aim = aim
	into.string = string
	into.towed = range(string.size()).map(towed)
	into.loose = loose
	into.buoys = buoys
	into.owners = owners
	into.worth = worth() if not string.is_empty() else 0
	into.banked_at = banked_at
	into.banked = banked
	into.hooked_at = hooked_at
	into.cut_at = cut_at
	into.cut_spot = cut_spot
	into.pier = PIER
	into.basin = BASIN
	into.wake = wake
	into.haul = HAUL
	into.turn = axis()
