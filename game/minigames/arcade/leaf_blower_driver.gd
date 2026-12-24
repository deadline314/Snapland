extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/leaf_blower_view.gd")
const CENTERS := [200.0, 420.0, 640.0, 860.0, 1080.0]
const LIMIT := 3
## Points for clearing two or three leaves at once: waiting for a full pile pays.
const WORTH := [0, 0, 5, 20]
## What blowing at a single leaf costs, so running the fan all along never pays. The first one in a round is free.
const MISS_COST := 8
var beds: Array[int] = []
var falling: Array[Vector2] = []
var nozzle := 640.0
var fan := false
var gust := 0.0
var breeze := -99.0
var _next := 0.0
var _blast := 0.0
var _cleared := 0
var _slips := 0


func _init() -> void:
	verb = "等一盆積滿三片葉子，再一次吹走"
	hint = [["← →", "推車"], ["空白鍵", "吹葉"]]
	round_seconds = 38.0
	thresholds = [80, 200, 320]
	verdicts = [
		"機器把你種進盆子裡了。",
		"幼苗終於看得到燈了。",
		"五盆都有露出來。",
		"地上連一片葉子都沒有。",
	]
	variants = [{"id":"maple", "label":"楓葉一直掉", "interval":8.0, "rain":1.0},
		{"id":"breeze", "label":"風會吹回來", "interval":5.6, "rain":1.15}]
	view_script = View


func _start() -> void:
	_slips = 0
	beds.resize(CENTERS.size())
	nozzle = 640.0
	_calm()
	beds[0] = 1
	beds[2] = 2
	beds[4] = 1


func _calm() -> void:
	beds.fill(0)
	falling.clear()
	fan = false
	_blast = 0.0
	_next = 0.2
	_cleared = 0
	gust = float(variant.interval)
	breeze = -99.0


func _warm_up(_delta: float) -> void:
	nozzle = lerpf(430.0, 640.0, smoothstep(0.0, 0.9, clock))
	fan = clock > 0.8 and clock < 1.75
	if clock > 1.05:
		beds[2] = 0
		breeze = 1.05


func _resume_play() -> void:
	_calm()


func _advance(delta: float) -> void:
	nozzle = clampf(nozzle + axis() * 540.0 * delta, 160.0, 1120.0)
	fan = held(&"action")
	_next -= delta
	gust -= delta
	_blast -= delta
	if _next <= 0.0:
		_drop()
		_next = lerpf(0.88, 0.33, heat()) * float(variant.rain) * (1.16 if assisted else 1.0)
	if gust <= 0.0:
		# A gust can return up to four of the leaves blown off since the last one.
		for index in mini(4, 1 + _cleared):
			_drop(-index * 0.15)
		_cleared = 0
		gust = float(variant.interval)
		breeze = clock
		sound(60)
	for index in range(falling.size() - 1, -1, -1):
		var leaf := falling[index]
		leaf.y += delta * lerpf(0.68, 1.12, heat())
		var slot := int(leaf.x)
		if leaf.y >= 1.0:
			beds[slot] = mini(LIMIT, beds[slot] + 1)
			falling.remove_at(index)
		else:
			falling[index] = leaf
	if fan and _blast <= 0.0:
		for slot in beds.size():
			if absf(nozzle - CENTERS[slot]) > (112.0 if assisted else 84.0) or beds[slot] == 0:
				continue
			var count := beds[slot]
			_cleared += count
			beds[slot] = 0
			_blast = 0.26
			if count == 1:
				_slips += 1
				say(_fine("太早吹了！", _slips > 1), false)
				sound(57)
			else:
				reward(WORTH[count], "整把吹走！" if count == LIMIT else "", 69 + count * 3)
			break
	if beds.min() == LIMIT:
		fan = false
		stumble("你變成盆栽了！", 1.75)


func _drop(offset := 0.0) -> void:
	# A leaf over a full bed is lost, so a fan that never moves runs out of leaves.
	falling.append(Vector2(rng.randi_range(0, 4), offset))


func _picture(into: Dictionary) -> void:
	into.nozzle = nozzle
	into.beds = beds
	into.centers = CENTERS
	into.fan = fan
	into.falling = falling
	into.breeze = breeze
	into.gust = gust


func _fine(word: String, charged: bool) -> String:
	if not charged:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
