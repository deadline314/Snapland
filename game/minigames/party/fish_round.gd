extends "res://game/minigames/party/party_round.gd"
## A goldfish in a bag that is about to burst. Holding it pays by the second, one
## press throws it to the next person, and whoever has it at the end gets the water.

const GOES := 4
const COUNT := 1.0
const SHOW := 2.3
const FLY := 0.46
## So long a bag stays in the hands before it can be thrown on.
const GRIP := 0.28
const PAY := 10.0
const LIVES := [Vector2(5.5, 8.0), Vector2(4.0, 8.5), Vector2(5.5, 9.0), Vector2(4.5, 9.0)]

var go := 0
## count, pass, show
var stage := "count"
var stage_time := 0.0
## Each: {holder, from: who threw it, fly: seconds left in the air, held: seconds in these
## hands, age, life, burst: clock when it burst or -1}
var bags: Array[Dictionary] = []
## seat -> {wet: clock or -1, pot: earned this go, not safe yet}
var rows: Dictionary = {}
var _nerve: Dictionary = {}
var _first: Array[int] = []


func _setup() -> void:
	title = "傳水袋"
	hint = "水袋抱得越久，分數越多，按一下就丟給下一個人。破在誰手上，誰就全身濕掉。"
	unit = "分"
	ending = "水袋都破光了！"
	_first = seats.duplicate()
	for index in range(_first.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var kept := _first[index]
		_first[index] = _first[other]
		_first[other] = kept
	_next_go()


## Two bags at once in the second half, when there are enough hands.
func _next_go() -> void:
	stage = "count"
	stage_time = 0.0
	bags.clear()
	for seat in seats:
		rows[seat] = {"wet": -1.0, "pot": 0.0}
		_nerve[seat] = rng.randf_range(0.7, 2.3)
	for index in (2 if go >= 2 and seats.size() > 2 else 1):
		var holder := _first[(go + index * 2) % _first.size()]
		if index > 0 and holder == bags[0].holder: holder = _next_to(holder)
		bags.append({"holder": holder, "from": holder, "fly": 0.0, "held": 0.0, "age": 0.0, "life": rng.randf_range(LIVES[go].x, LIVES[go].y) + index * 1.6, "burst": -1.0})


func bag_of(seat: int) -> Dictionary:
	for bag in bags:
		if bag.holder == seat and bag.burst < 0.0: return bag
	return {}


## 0 when it is new, 1 when it bursts. Everybody can see and hear it coming.
func strain(bag: Dictionary) -> float: return clampf(bag.age / bag.life, 0.0, 1.0)


## The next dry person without a bag, round the circle; the thrower when there is none.
func _next_to(seat: int) -> int:
	var at := seats.find(seat)
	for step in range(1, seats.size()):
		var other := seats[(at + step) % seats.size()]
		if rows[other].wet < 0.0 and bag_of(other).is_empty(): return other
	return seat


func _press(seat: int, button: StringName) -> void:
	if button != &"act" or stage != "pass": return
	var bag := bag_of(seat)
	if bag.is_empty() or bag.fly > 0.0 or bag.held < GRIP: return
	var to := _next_to(seat)
	if to == seat: return
	bag.from = seat
	bag.holder = to
	bag.fly = FLY
	bag.held = 0.0
	_nerve[to] = rng.randf_range(0.45, 2.3) * (1.0 - 0.55 * strain(bag))
	cues.append("dodge")


func _tick(delta: float) -> void:
	stage_time += delta
	match stage:
		"count":
			if stage_time < COUNT: return
			stage = "pass"
			stage_time = 0.0
		"pass":
			for bag in bags:
				if bag.burst < 0.0: _carry(bag, delta)
			if bags.all(func(bag: Dictionary) -> bool: return bag.burst >= 0.0): _pay()
		"show":
			if stage_time >= SHOW and go < GOES - 1:
				go += 1
				_next_go()


func _carry(bag: Dictionary, delta: float) -> void:
	bag.age += delta
	if bag.fly > 0.0:
		bag.fly = maxf(0.0, bag.fly - delta)
		if bag.fly == 0.0: cues.append("game_touch")
		return
	bag.held += delta
	if touched.has(bag.holder): rows[bag.holder].pot += PAY * delta
	# It never bursts in the very moment somebody catches it.
	if bag.age < bag.life or bag.held < GRIP * 2.0: return
	bag.burst = clock
	rows[bag.holder].wet = clock
	rows[bag.holder].pot = 0.0
	cues.append("slam")
	cues.append("step_wet")
	knocks.append([bag.holder, &"hurt"])
	say(["水袋破掉了！", "全身都濕了！", "哇，好冰！"][rng.randi_range(0, 2)], false)


func _pay() -> void:
	stage = "show"
	stage_time = 0.0
	for seat in seats: scores[seat] += roundi(rows[seat].pot)
	if seats.any(func(seat: int) -> bool: return rows[seat].pot >= 1.0): cues.append("game_score")


func _finished() -> bool: return go == GOES - 1 and stage == "show" and stage_time >= SHOW


## Holds on for as long as its nerve lasts; a bag that drips makes it nervous.
func _bot(seat: int, _delta: float) -> Array[StringName]:
	if stage != "pass": return NOTHING
	var bag := bag_of(seat)
	if bag.is_empty() or bag.fly > 0.0 or bag.held < maxf(GRIP, _nerve[seat]): return NOTHING
	return NOTHING if held(seat, &"act") else ACT
