extends "res://game/minigames/nightmarket/market_driver.gd"
## 畫一隻糖獸: the syrup never stops running, so the ladle only turns. Follow
## the customer's picture in one stroke; whatever you drew is what they get.
## After the first beast the picture is taken away while you are still drawing.

const CENTRE := Vector2(640, 402)
const SIZE := 205.0
const FLOW := 150.0
const TURN := 5.6
const NEAT := 12.0
const ROUGH := 30.0
const LOST := 58.0
const SNAP := 0.75
const LIFT := 1.7
const LOOK := 1.5
const STEP := 7.0
const LIKENESS := 150
const SAME := 60
## One stroke each, in units of SIZE, closed back to the start.
const BEASTS := {
	"cat": [Vector2(0, 0.8), Vector2(-0.55, 0.7), Vector2(-0.8, 0.2), Vector2(-0.72, -0.3), Vector2(-0.78, -0.95), Vector2(-0.35, -0.55), Vector2(0.35, -0.55), Vector2(0.78, -0.95), Vector2(0.72, -0.3), Vector2(0.8, 0.2), Vector2(0.55, 0.7)],
	"fish": [Vector2(-1.0, 0.0), Vector2(-0.6, -0.5), Vector2(0.05, -0.55), Vector2(0.55, -0.12), Vector2(1.05, -0.6), Vector2(0.92, 0.0), Vector2(1.05, 0.6), Vector2(0.55, 0.12), Vector2(0.05, 0.55), Vector2(-0.6, 0.5)],
	"rabbit": [Vector2(0, 0.85), Vector2(-0.5, 0.62), Vector2(-0.52, 0.05), Vector2(-0.3, -0.25), Vector2(-0.5, -0.95), Vector2(-0.18, -0.95), Vector2(0.0, -0.32), Vector2(0.18, -0.95), Vector2(0.5, -0.95), Vector2(0.3, -0.25), Vector2(0.52, 0.05), Vector2(0.5, 0.62)],
	"whale": [Vector2(-1.0, 0.12), Vector2(-0.72, -0.42), Vector2(0.0, -0.55), Vector2(0.52, -0.1), Vector2(0.78, -0.72), Vector2(1.1, -0.6), Vector2(0.86, 0.15), Vector2(0.45, 0.55), Vector2(-0.4, 0.6), Vector2(-0.9, 0.46)],
	"bird": [Vector2(-1.05, -0.3), Vector2(-0.6, -0.55), Vector2(-0.25, -0.2), Vector2(0.2, -0.85), Vector2(0.55, -0.35), Vector2(1.05, -0.2), Vector2(0.55, 0.15), Vector2(0.2, 0.62), Vector2(-0.35, 0.5), Vector2(-0.62, -0.05)],
	"duck": [Vector2(-1.05, 0.35), Vector2(-0.75, -0.35), Vector2(-0.35, 0.0), Vector2(0.0, 0.45), Vector2(0.35, -0.15), Vector2(0.75, -0.6), Vector2(1.05, -0.2), Vector2(0.7, 0.35), Vector2(0.3, 0.85), Vector2(-0.35, 0.8)],
}
const NAMES := {"cat": "貓", "fish": "魚", "rabbit": "兔子", "whale": "鯨魚", "bird": "鳥", "duck": "鴨子"}

var beast := "cat"
var path: PackedVector2Array = []
var reached := 0
var ladle := Vector2.ZERO
var heading := Vector2.RIGHT
var line: PackedVector2Array = []
var close_sum := 0.0
var steps := 0
var stray := 0.0
var off := 0.0
var phase := "look"
var phase_at := 0.0
var drawn := 0
var likeness := 0.0
var sold: PackedVector2Array = []
var sold_kind := ""
var sold_at := -99.0
var snap_at := -99.0
var _bag: Array[String] = []


func _init() -> void:
	verb = "照著線，一筆畫完牠"
	hint = [["方向鍵", "轉糖勺"], ["糖不會停", "不要離開線"]]
	round_seconds = 55.0
	thresholds = [220, 560, 860]
	verdicts = ["客人只拿到一根棍子。", "有提得起來，腿有一點細。", "整隻都有拿起來，客人捨不得咬。", "客人問你牠要吃什麼。"]
	variants = [
		{"id": "fade", "label": "客人在趕，範本很快就會收走", "keep": 230.0, "flow": 1.0},
		{"id": "thin", "label": "糖比較稀，會流很快", "keep": 480.0, "flow": 1.22},
	]
	participation_buttons = STEER_INPUT
	score_label = "糖錢"
	view_script = load("res://game/minigames/arcade/sugar_lantern_view.gd")


func _open() -> void:
	drawn = 0
	sold_at = -99.0
	snap_at = -99.0
	_bag.clear()
	_order()


func _order() -> void:
	if _bag.is_empty():
		for name: String in BEASTS: _bag.append(name)
		for index in range(_bag.size() - 1, 0, -1):
			var other := rng.randi_range(0, index)
			var hold := _bag[index]
			_bag[index] = _bag[other]
			_bag[other] = hold
	beast = _bag.pop_back()
	path = _smooth(BEASTS[beast])
	reached = 0
	ladle = path[0]
	heading = (path[4] - path[0]).normalized()
	line = PackedVector2Array([ladle])
	close_sum = 0.0
	steps = 0
	stray = 0.0
	off = 0.0
	_enter_phase("look")


func _enter_phase(next: String) -> void:
	phase = next
	phase_at = clock


static func _smooth(corners: Array) -> PackedVector2Array:
	var rough := PackedVector2Array()
	var count := corners.size()
	for index in count:
		var a: Vector2 = corners[(index + count - 1) % count]
		var b: Vector2 = corners[index]
		var c: Vector2 = corners[(index + 1) % count]
		var d: Vector2 = corners[(index + 2) % count]
		for part in 14: rough.append(CENTRE + b.cubic_interpolate(c, a, d, part / 14.0) * SIZE)
	rough.append(rough[0])
	# Even steps, so progress along the picture is a plain count.
	var even := PackedVector2Array([rough[0]])
	var carry := 0.0
	for index in range(1, rough.size()):
		var from := rough[index - 1]
		var length := from.distance_to(rough[index])
		var along := STEP - carry
		while along <= length:
			even.append(from.lerp(rough[index], along / length))
			along += STEP
		carry = length - (along - STEP)
	return even


func flow() -> float:
	return pace(FLOW * float(variant.flow) * (1.0 + 0.35 * heat()))


## How many steps of the picture still show ahead of the ladle.
func guide() -> int:
	if drawn == 0: return path.size()
	return int(window(float(variant.keep)) * (1.0 - 0.45 * heat()) / STEP)


func _play(delta: float) -> void:
	match phase:
		"look":
			# He waits for the first turn of the ladle, but not for long.
			if clock - phase_at > (LOOK if drawn == 0 else LOOK * 0.62) or (way() != Vector2.ZERO and clock - phase_at > 0.3): _enter_phase("pour")
		"pour": _pour(delta)
		"lift":
			if clock - phase_at > LIFT * (1.0 - 0.3 * heat()): _order()


func _pour(delta: float) -> void:
	var push := way()
	if push != Vector2.ZERO: heading = Vector2.from_angle(rotate_toward(heading.angle(), push.angle(), TURN * delta))
	ladle += heading * flow() * delta
	if line[-1].distance_to(ladle) > 4.0: line.append(ladle)
	# Look a little ahead on the picture, never back.
	var best := reached
	off = 1e9
	for index in range(reached, mini(path.size(), reached + 12)):
		var far := path[index].distance_to(ladle)
		if far < off:
			off = far
			best = index
	if best > reached:
		for index in best - reached:
			steps += 1
			close_sum += 1.0 - 0.75 * smoothstep(window(NEAT), window(ROUGH), off)
		reached = best
	stray = stray + delta if off > window(LOST) * 0.62 else maxf(0.0, stray - delta * 2.0)
	if off > window(LOST) * 1.8 or stray > SNAP: _snap()
	elif reached >= path.size() - 4: _finish()


func _finish() -> void:
	likeness = close_sum / maxf(1.0, steps)
	sold = line
	sold_kind = beast
	sold_at = clock
	drawn += 1
	var same := likeness > 0.9
	if same: feel(&"big")
	var word := "很像" if same else ("有點像%s" % NAMES[beast] if likeness > 0.68 else "這是什麼東西")
	pay(roundi(LIKENESS * likeness * likeness) + (SAME if same else 0), word, 72 + roundi(likeness * 12.0))
	_enter_phase("lift")


func _snap() -> void:
	snap_at = clock
	if stage == "play" and touched: blunder("糖斷掉了", 1.5)
	else: _order()


func _recover() -> void:
	_order()


func _demo(_delta: float) -> void:
	if phase != "pour": return
	var to := path[mini(path.size() - 1, reached + 5)] - ladle
	act(&"right", to.x > 7.0)
	act(&"left", to.x < -7.0)
	act(&"down", to.y > 7.0)
	act(&"up", to.y < -7.0)


func _show(into: Dictionary) -> void:
	into.path = path
	into.reached = reached
	into.guide = guide()
	into.ladle = ladle
	into.heading = heading
	into.line = line
	into.off = off
	into.stray = stray / SNAP
	into.phase = phase
	into.phase_at = phase_at
	into.beast = beast
	into.beast_name = NAMES[beast]
	into.drawn = drawn
	into.likeness = likeness
	into.sold = sold
	into.sold_kind = sold_kind
	into.sold_at = sold_at
	into.snap_at = snap_at
