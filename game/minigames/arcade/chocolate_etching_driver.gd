extends "res://game/minigames/candy/plant_driver.gd"
## 刻一把齒輪: the hot needle never stops, the player only steers it round the
## outline. Holding the heat makes it faster and pays double, until the slab
## has had enough. Straying from the line cracks it.
##
## Halfway through the bench itself starts to turn.

const View = preload("res://game/minigames/arcade/chocolate_etching_view.gd")
const HUB := Vector2(640, 404)
const PACE := 112.0
const HOT_PACE := 1.75
const TURN := 7.5
const NODE := 13.0
const TOUCH := 21.0
const STRAY := 30.0
const CRACK_SECONDS := 0.75
const MELT_SECONDS := 2.6
const COOL := 0.55
const NODE_PAY := 4
const DONE_PAY := 160
const CLEAN_PAY := 90
const SNAP := 1.75
const SPIN := 0.11

## The outline in slab space, one point every NODE pixels.
var line: PackedVector2Array = []
var reached := 0
var needle := Vector2.ZERO
var heading := 0.0
var cut_line: PackedVector2Array = []
var stray := 0.0
var heat_up := 0.0
var clean := true
var turned := 0.0
var pieces := 0
var done_at := -99.0
var done_line: PackedVector2Array = []
var hot := false
## The needle waits at the start of every slab until somebody means it.
var rolling := false
var turn_said := false


func _init() -> void:
	verb = "沿著虛線刻"
	hint = [["方向鍵", "帶著針走"], ["按住空白鍵", "加熱，分數加倍"]]
	round_seconds = 55.0
	thresholds = [1200, 2400, 4000]
	verdicts = ["整塊被兔子端走了。", "有一片看起來像齒輪。", "倉庫的鎖認得你這一把。", "模具廠問你，他們缺人你要不要來。"]
	variants = [
		{"id": "hard", "label": "剛從冷凍庫拿出來，很脆", "strict": 0.85, "melt": 1.25},
		{"id": "soft", "label": "放了一個下午，很軟", "strict": 1.2, "melt": 0.8},
	]
	participation_buttons = []
	score_label = "刻工"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	pieces = 0
	done_at = -99.0
	turned = 0.0
	turn_said = false
	_new_piece()


func _new_piece() -> void:
	line = _spaced(outline(pieces % 4))
	reached = 1
	needle = line[0]
	heading = (line[1] - line[0]).angle()
	cut_line.clear()
	cut_line.append(needle)
	stray = 0.0
	heat_up = 0.0
	clean = true
	rolling = false


## Every shape is a gear or a key part; later ones have more corners.
static func outline(kind: int) -> PackedVector2Array:
	var made: PackedVector2Array = []
	match kind:
		0:
			for tooth in 6:
				var from := tooth * TAU / 6.0
				for corner in [[-0.36, 132.0], [-0.2, 186.0], [0.2, 186.0], [0.36, 132.0]]: made.append(Vector2.from_angle(from + corner[0]) * corner[1])
		1:
			for point in 5:
				made.append(Vector2.from_angle(-PI * 0.5 + point * TAU / 5.0) * 196.0)
				made.append(Vector2.from_angle(-PI * 0.5 + (point + 0.5) * TAU / 5.0) * 104.0)
		2:
			for step in 17: made.append(Vector2(-150, 0) + Vector2.from_angle(0.42 + step * (TAU - 0.84) / 16.0) * 92.0)
			for corner in [Vector2(60, -37), Vector2(230, -37), Vector2(230, 78), Vector2(186, 78), Vector2(186, 34), Vector2(146, 34), Vector2(146, 78), Vector2(102, 78), Vector2(102, 37)]: made.append(corner)
		_:
			for tooth in 9:
				var from := tooth * TAU / 9.0
				for corner in [[-0.26, 140.0], [-0.13, 192.0], [0.13, 192.0], [0.26, 140.0]]: made.append(Vector2.from_angle(from + corner[0]) * corner[1])
	return made


static func _spaced(corners: PackedVector2Array) -> PackedVector2Array:
	var made: PackedVector2Array = []
	for index in corners.size():
		var from := corners[index]
		var to := corners[(index + 1) % corners.size()]
		var steps := maxi(1, roundi(from.distance_to(to) / NODE))
		for step in steps: made.append(from.lerp(to, float(step) / steps))
	return made


func speed() -> float:
	return pace(PACE * (1.0 + 0.18 * heat())) * (HOT_PACE if hot else 1.0)


func _play(delta: float) -> void:
	if heat() >= 0.5:
		turned += pace(SPIN) * delta
		if not turn_said:
			turn_said = true
			say("桌子開始轉了", false)
			sound(0)
	hot = holding(&"action")
	heat_up = clampf(heat_up + (delta / (MELT_SECONDS * float(variant.melt)) if hot else -delta * COOL), 0.0, 1.0)
	if heat_up >= 1.0:
		_snap("融掉了")
		return
	var push := stick()
	rolling = rolling or hot or push != Vector2.ZERO
	if not rolling: return
	if push != Vector2.ZERO:
		# The stick is read on the screen, the needle lives on the turning slab.
		heading = rotate_toward(heading, push.angle() - turned, TURN * (1.35 if hot else 1.0) * delta)
	needle += Vector2.from_angle(heading) * speed() * delta
	if cut_line[cut_line.size() - 1].distance_to(needle) > 6.0: cut_line.append(needle)
	_follow(delta)


func _follow(delta: float) -> void:
	var reach := TOUCH * (1.35 if assisted else 1.0) * float(variant.strict)
	for step in 4:
		if reached >= line.size() or needle.distance_to(line[(reached + step) % line.size()]) > reach: continue
		if reached + step > line.size(): continue
		var gained := mini(step + 1, line.size() - reached)
		reached += gained
		add_score(NODE_PAY * gained * (2 if hot else 1))
		if reached % 8 == 0: sound(1)
		break
	var off := distance_to_line()
	if off > STRAY * (1.35 if assisted else 1.0) * float(variant.strict):
		stray += delta / window(CRACK_SECONDS)
		clean = false
		if stray >= 1.0:
			_snap("裂掉了")
			return
	else:
		if stray > 0.55: feel(&"near", 0.8, HUB + needle.rotated(turned))
		stray = 0.0
	if reached >= line.size() and needle.distance_to(line[0]) < reach + 8.0: _finish_piece()


## Only the stretch around the place he has reached counts, not the far side.
func distance_to_line() -> float:
	var best := INF
	for step in range(-5, 7):
		best = minf(best, needle.distance_to(line[posmod(reached + step, line.size())]))
	return best


func _finish_piece() -> void:
	pieces += 1
	done_at = clock
	done_line = line
	add_score(DONE_PAY + (CLEAN_PAY if clean else 0), "一次刻完" if clean else "刻好一片了")
	feel(&"big")
	sound(3)
	_new_piece()


func _snap(word: String) -> void:
	hot = false
	blunder(word, SNAP, HUB)


func _back() -> void:
	_new_piece()


func _picture(into: Dictionary) -> void:
	into.line = line
	into.reached = reached
	into.needle = needle
	into.heading = heading
	into.cut_line = cut_line
	into.stray = stray
	into.heat_up = heat_up
	into.hot = hot
	into.turned = turned
	into.pieces = pieces
	into.done_at = done_at
	into.done_line = done_line
	into.hub = HUB
