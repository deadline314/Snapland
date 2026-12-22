extends "res://game/minigames/nightmarket/market_driver.gd"
## 餅皮包貨: smuggled goods roll about on a hot plate. Draw a ring of batter
## around them; when it closes, the pancake folds up with the goods inside. More
## in one wrap pays far more, but batter burns away behind the ladle and the
## roach must stay outside.

const CENTRE := Vector2(640, 396)
const PLATE := 250.0
const LADLE := 330.0
const LIFE := 2.7
const DOT := 9.0
const WRAP: Array[int] = [0, 25, 75, 150, 250, 380, 540, 720]
const SMALL := 900.0
const FOLD := 0.75

var ladle := CENTRE
var heading := Vector2.ZERO
## Each: {"at", "born"}; oldest first.
var trail: Array[Dictionary] = []
## Each: {"at", "drift", "kind", "born"}.
var goods: Array[Dictionary] = []
var roaches: Array[Dictionary] = []
var wrap_at := -99.0
var wrap_shape: PackedVector2Array = []
var wrap_goods: Array = []
var wrap_count := 0
var wraps := 0
var walk_at := -99.0
var walk_from := Vector2.ZERO
var empty_at := -99.0


func _init() -> void:
	verb = "用麵糊畫一圈，把貨包起來"
	hint = [["方向鍵", "倒麵糊"], ["圍成一圈", "包越多越貴"]]
	round_seconds = 50.0
	thresholds = [250, 650, 1100]
	verdicts = ["餅破掉了，整條街都有看到。", "有包起來，只是形狀很可疑。", "一個洞都沒有，客人還外帶。", "海關買了兩份，還說很好吃。"]
	variants = [
		{"id": "oily", "label": "鐵板很油，貨會滑", "slip": 1.35, "roach": 1, "count": 6},
		{"id": "roach", "label": "多了一隻蟑螂", "slip": 1.0, "roach": 2, "count": 7},
	]
	participation_buttons = STEER_INPUT
	score_label = "貨款"
	view_script = load("res://game/minigames/arcade/pancake_fold_view.gd")


func _open() -> void:
	ladle = CENTRE + Vector2(0, 150)
	heading = Vector2.ZERO
	trail.clear()
	goods.clear()
	roaches.clear()
	wrap_at = -99.0
	walk_at = -99.0
	empty_at = -99.0
	wraps = 0
	for index in int(variant.count): _drop_goods()
	for index in int(variant.roach): _drop_roach()


func _on_plate(room: float) -> Vector2:
	return CENTRE + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (PLATE - room)


func _drop_goods() -> void:
	goods.append({"at": _on_plate(50.0), "drift": Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(16.0, 38.0) * float(variant.slip), "kind": rng.randi() % 7, "born": clock})


func _drop_roach() -> void:
	roaches.append({"at": CENTRE + Vector2.from_angle(rng.randf() * TAU) * (PLATE - 40.0), "drift": Vector2.from_angle(rng.randf() * TAU) * 60.0, "turn": 0.5, "born": clock})


func life() -> float:
	return window(LIFE) * (1.0 - 0.18 * heat())


func _play(delta: float) -> void:
	_roll(delta)
	while not trail.is_empty() and clock - float(trail[0].born) > life(): trail.pop_front()
	var push := way()
	if push == Vector2.ZERO:
		heading = Vector2.ZERO
		return
	heading = push.normalized()
	var step := LADLE * delta
	var hops := maxi(1, ceili(step / 4.0))
	for hop in hops:
		var next := ladle + heading * step / hops
		if next.distance_to(CENTRE) > PLATE - 12.0: next = CENTRE + (next - CENTRE).normalized() * (PLATE - 12.0)
		if next.is_equal_approx(ladle): return
		var from := ladle
		ladle = next
		if trail.is_empty() or Vector2(trail[-1].at).distance_to(ladle) >= DOT:
			var closed := _crossing(Vector2(trail[-1].at) if not trail.is_empty() else from, ladle)
			trail.append({"at": ladle, "born": clock})
			if closed >= 0:
				_close(closed)
				return


## Index of the first trail point of the segment the new stroke runs across.
func _crossing(from: Vector2, to: Vector2) -> int:
	for index in range(0, trail.size() - 5):
		if Geometry2D.segment_intersects_segment(trail[index].at, trail[index + 1].at, from, to) != null: return index
		if index < trail.size() - 14 and Vector2(trail[index].at).distance_to(to) < 11.0: return index
	return -1


func _close(from: int) -> void:
	var ring := PackedVector2Array()
	for index in range(from, trail.size()): ring.append(trail[index].at)
	if ring.size() < 5 or area(ring) < SMALL:
		# A wobble only loses the wobble, never the ring being drawn.
		trail.resize(from + 1)
		return
	trail.clear()
	for roach in roaches:
		if Geometry2D.is_point_in_polygon(roach.at, ring):
			walk_from = _middle(ring)
			wrap_shape = ring
			roach.at = CENTRE + Vector2.from_angle(rng.randf() * TAU) * (PLATE - 40.0)
			if stage != "play": return
			walk_at = clock
			blunder("餅自己走掉了", 1.5)
			return
	var caught: Array = []
	for index in range(goods.size() - 1, -1, -1):
		if Geometry2D.is_point_in_polygon(goods[index].at, ring):
			caught.append(goods[index].kind)
			goods.remove_at(index)
	if caught.is_empty():
		empty_at = clock
		say("裡面是空的", false)
		return
	wrap_at = clock
	wrap_shape = ring
	wrap_goods = caught
	wrap_count = caught.size()
	wraps += 1
	if wrap_count >= 3: feel(&"big")
	pay(WRAP[mini(wrap_count, WRAP.size() - 1)], "一次 %d 件" % wrap_count if wrap_count > 1 else "", 70 + wrap_count * 4)
	for index in wrap_count: _drop_goods()


static func area(ring: PackedVector2Array) -> float:
	var twice := 0.0
	for index in ring.size(): twice += ring[index].cross(ring[(index + 1) % ring.size()])
	return absf(twice) * 0.5


static func _middle(ring: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for point in ring: sum += point
	return sum / maxi(1, ring.size())


func _dazed(delta: float) -> void:
	_roll(delta)


func _roll(delta: float) -> void:
	var speed := pace(1.0 + 0.7 * heat())
	for item in goods: _slide(item, speed, delta, 26.0)
	for roach in roaches:
		roach.turn = float(roach.turn) - delta
		if float(roach.turn) <= 0.0:
			roach.turn = rng.randf_range(0.5, 1.3)
			roach.drift = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 105.0)
		_slide(roach, speed, delta, 26.0)


func _slide(item: Dictionary, speed: float, delta: float, room: float) -> void:
	item.at += item.drift * speed * delta
	var out: Vector2 = item.at - CENTRE
	if out.length() > PLATE - room:
		var wall := out.normalized()
		item.at = CENTRE + wall * (PLATE - room)
		if item.drift.dot(wall) > 0.0: item.drift = item.drift.bounce(wall)


func _demo(_delta: float) -> void:
	var beat := int(clock / 0.42) if clock > 0.2 else -1
	for index in 4: act(STEER_INPUT[[3, 0, 2, 1][index]], beat == index or (beat == 4 and index == 0))


func _show(into: Dictionary) -> void:
	into.ladle = ladle
	into.heading = heading
	into.trail = trail
	into.life = life()
	into.goods = goods
	into.roaches = roaches
	into.wrap_at = wrap_at
	into.wrap_shape = wrap_shape
	into.wrap_goods = wrap_goods
	into.wrap_count = wrap_count
	into.walk_at = walk_at
	into.walk_from = walk_from
	into.empty_at = empty_at
