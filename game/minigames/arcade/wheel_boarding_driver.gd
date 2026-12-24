extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/wheel_boarding_view.gd")
const SEATS := 8
const SPACING := TAU / SEATS
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 10
var phase := 0.0
var queue: Array[int] = []
var party := 1
var broken := -1
var rider := -1
var open_seat := -1
var _lock := 0.0


func _init() -> void:
	verb = "車廂的圖案跟乘客一樣，就開門"
	hint = [["空白鍵", "開門"]]
	round_seconds = 44.0
	thresholds = [40, 105, 175]
	verdicts = [
		"你掛在門外面，跟著轉了一圈。",
		"都有坐上去，有人的臉色不太對。",
		"八節都坐滿了，準時關門。",
		"沒有一個人上錯，調度室不相信。",
	]
	variants = [{"id":"sun", "label":"傍晚的散客", "speed":1.0, "pair":0.31},
		{"id":"duo", "label":"有人兩個一起坐", "speed":1.13, "pair":0.72}]
	view_script = View


func _start() -> void:
	phase = -0.83
	_lock = 0.0
	rider = -1
	open_seat = -1
	broken = -1
	party = 1
	queue = [0, 2, 1]
	_enqueue()


func _enqueue() -> void:
	queue.append((queue.back() + rng.randi_range(1, 3)) % 4)


func nearest() -> int:
	return posmod(roundi(phase / SPACING), SEATS)


func aligned() -> bool:
	return absf(wrapf(phase - nearest() * SPACING, -PI, PI)) <= minf(0.37, window(0.266))


func _warm_up(_delta: float) -> void:
	phase = minf(0.0, clock * 0.95 - 1.0)
	open_seat = 0 if clock > 1.05 else -1


func _advance(delta: float) -> void:
	_lock = maxf(0.0, _lock - delta)
	if _lock == 0.0:
		open_seat = -1
	var rate := (1.22 + 0.97 * heat() + sin(play_time * 1.7) * 0.33) * float(variant.speed)
	var move := delta * pace(rate)
	phase = fposmod(phase + move, TAU)
	if heat() >= 0.45 and broken < 0:
		broken = (nearest() + 2) % SEATS


func _push(button: StringName) -> void:
	if button != &"action" or _lock > 0.0:
		return
	var seat := nearest()
	if aligned() and seat != broken and queue.front() == seat % 4:
		open_seat = seat
		_lock = 0.32
		reward(party * 10, "兩位請！" if party > 1 else "上車！", 75)
		queue.pop_front()
		_enqueue()
		party = 2 if heat() > 0.35 and rng.randf() < float(variant.pair) else 1
	else:
		rider = seat
		stumble(_fine("開錯車廂了！"), 1.87)


func _resume_play() -> void:
	rider = -1


func _picture(into: Dictionary) -> void:
	into.phase = phase
	into.queue = queue
	into.party = party
	into.rider = rider
	into.open_seat = open_seat
	into.broken = broken
	into.nearest = nearest()
	into.aligned = aligned()


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
