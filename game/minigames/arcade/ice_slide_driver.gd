extends "res://game/minigames/candy/plant_driver.gd"
## 推冰開鎖: walk the freezer, shove a block and it slides until something stops
## it. A guard robot in its way is flattened, a padlock on the wall bursts. One
## block through two guards pays far more than two blocks through one each.

const View = preload("res://game/minigames/arcade/ice_slide_view.gd")
const COLUMNS := 13
const ROWS := 7
const CELL := 68.0
const ORIGIN := Vector2(198, 166)
const STEP_SECONDS := 0.135
const GUARD_SECONDS := 0.62
const SLIDE := 860.0
const FROZEN := 1.9
const LOCK_PAY := 130
const GUARD_PAY: Array[int] = [0, 60, 200, 420, 700]
const WAYS := {&"up": Vector2i(0, -1), &"down": Vector2i(0, 1), &"left": Vector2i(-1, 0), &"right": Vector2i(1, 0)}

var cell := Vector2i(6, 3)
var from_cell := Vector2i(6, 3)
var stepped := 1.0
var look := Vector2i(1, 0)
var blocks: Dictionary[Vector2i, bool] = {}
## Sliding blocks: {"at" (cell units), "way", "crushed", "goal"}.
var sliding: Array[Dictionary] = []
## Guards: {"cell", "from", "share", "wait", "alive_at"}.
var guards: Array[Dictionary] = []
var flats: Array[Dictionary] = []
var locks: Array[Dictionary] = []
var shards: Array[Dictionary] = []
var next_guard := 0.0
var push_at := -99.0
var opened := 0
var thaw_said := false
var frozen_way := Vector2i.RIGHT


func _init() -> void:
	verb = "把冰推過去"
	hint = [["方向鍵", "走"], ["空白鍵", "推冰塊"]]
	round_seconds = 55.0
	thresholds = [240, 900, 1800]
	verdicts = ["你現在是第三十六塊冰。", "有開了一個鎖，手指沒有感覺了。", "警衛都在排隊去回收場。", "冷凍庫的門現在只是裝飾。"]
	variants = [
		{"id": "full", "label": "冰塊很多", "blocks": 27, "guards": 3},
		{"id": "sparse", "label": "冰塊少，警衛多", "blocks": 19, "guards": 4},
	]
	participation_buttons = []
	score_label = "開鎖"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	cell = Vector2i(6, 3)
	from_cell = cell
	stepped = 1.0
	look = Vector2i(1, 0)
	opened = 0
	thaw_said = false
	push_at = -99.0
	next_guard = 0.0
	sliding.clear()
	guards.clear()
	flats.clear()
	locks.clear()
	shards.clear()
	blocks.clear()
	while blocks.size() < int(variant.blocks): _grow_block()
	for index in 2: _hang_lock()


func open(spot: Vector2i) -> bool:
	return spot.x >= 0 and spot.y >= 0 and spot.x < COLUMNS and spot.y < ROWS


func _grow_block() -> void:
	for attempt in 30:
		var spot := Vector2i(rng.randi() % COLUMNS, rng.randi() % ROWS)
		if blocks.has(spot) or (spot - cell).length() < 1.9 or guards.any(func(guard: Dictionary) -> bool: return guard.cell == spot): continue
		var beside := 0
		for way: Vector2i in WAYS.values(): beside += int(blocks.has(spot + way))
		if beside > 2 and attempt < 24: continue
		blocks[spot] = true
		return
	blocks[Vector2i(rng.randi() % COLUMNS, 0)] = true


## Locks hang on the four walls, in line with a row or a column.
func _hang_lock() -> void:
	for attempt in 30:
		var side: Vector2i = WAYS.values()[rng.randi() % 4]
		var along := 1 + rng.randi() % ((ROWS if side.x != 0 else COLUMNS) - 2)
		var spot := Vector2i(-1 if side.x < 0 else COLUMNS, along) if side.x != 0 else Vector2i(along, -1 if side.y < 0 else ROWS)
		if locks.any(func(lock: Dictionary) -> bool: return Vector2i(lock.cell).distance_to(spot) < 3.0): continue
		locks.append({"cell": spot, "way": side, "open_at": -99.0})
		return


func _play(delta: float) -> void:
	if heat() >= 0.5 and not thaw_said:
		thaw_said = true
		say("警衛換好電池了", false)
		sound(0)
	for list in [flats, shards]:
		for index in range(list.size() - 1, -1, -1):
			if clock - float(list[index].at_time) > 1.1: list.remove_at(index)
	for index in range(locks.size() - 1, -1, -1):
		if locks[index].open_at > 0.0 and clock - float(locks[index].open_at) > 0.8:
			locks.remove_at(index)
			_hang_lock()
	_walk(delta)
	_slide(delta)
	_patrol(delta)
	if blocks.size() + sliding.size() < int(variant.blocks) - 5: _grow_block()


func _during(delta: float) -> void:
	_slide(delta)


func _walk(delta: float) -> void:
	stepped = minf(1.0, stepped + delta / STEP_SECONDS)
	if stepped < 1.0: return
	from_cell = cell
	for button: StringName in WAYS:
		if not holding(button): continue
		look = WAYS[button]
		var next := cell + look
		if not open(next) or blocks.has(next): continue
		cell = next
		stepped = 0.0
		return


func _push(button: StringName) -> void:
	if WAYS.has(button):
		look = WAYS[button]
		return
	if button != &"action": return
	var spot := cell + look
	push_at = clock
	if not blocks.has(spot): return
	blocks.erase(spot)
	var beyond := spot + look
	if not open(beyond) or blocks.has(beyond):
		# Pushed hard against something: it shatters, unless a lock is what it hit.
		if _strike_lock(beyond): pass
		else: sound(0)
		shards.append({"cell": Vector2(spot), "at_time": clock})
		return
	sliding.append({"at": Vector2(spot), "way": look, "crushed": 0})
	sound(1)


func _slide(delta: float) -> void:
	for index in range(sliding.size() - 1, -1, -1):
		var block := sliding[index]
		var way: Vector2i = block.way
		var left := SLIDE / CELL * delta
		while left > 0.0:
			var here := Vector2(block.at)
			var base := Vector2i(roundi(here.x), roundi(here.y))
			var along := (here - Vector2(base)).dot(Vector2(way))
			var room := (0.0 if along <= 0.0001 else 1.0) - along
			if along <= 0.0001 and room <= 0.0:
				var next := base + way
				if not open(next) or blocks.has(next):
					_stop(index, base, next)
					break
				room = 1.0
			var hop := minf(left, maxf(0.0001, room))
			block.at = here + Vector2(way) * hop
			left -= hop
			if hop >= room - 0.0002:
				block.at = Vector2(roundi(block.at.x), roundi(block.at.y))
			_crush(block)


func _stop(index: int, base: Vector2i, wall: Vector2i) -> void:
	var block := sliding[index]
	sliding.remove_at(index)
	if _strike_lock(wall): shards.append({"cell": Vector2(base), "at_time": clock})
	else:
		blocks[base] = true
		sound(0)
	if int(block.crushed) >= 2: feel(&"big", 1.0 + 0.3 * int(block.crushed))


func _strike_lock(wall: Vector2i) -> bool:
	for lock in locks:
		if lock.cell != wall or lock.open_at > 0.0: continue
		lock.open_at = clock
		opened += 1
		add_score(LOCK_PAY, "鎖打開了")
		feel(&"big")
		sound(3)
		return true
	return false


func _crush(block: Dictionary) -> void:
	for index in range(guards.size() - 1, -1, -1):
		var spot := place(guards[index])
		if spot.distance_to(block.at) > 0.62: continue
		guards.remove_at(index)
		block.crushed += 1
		flats.append({"cell": spot, "at_time": clock})
		var count := mini(int(block.crushed), GUARD_PAY.size() - 1)
		add_score(GUARD_PAY[count] - GUARD_PAY[count - 1], "壓扁了" if count == 1 else "一次 %d 台" % count)
		sound(1 + count)


func place(guard: Dictionary) -> Vector2:
	return Vector2(guard.from).lerp(Vector2(guard.cell), clampf(float(guard.share), 0.0, 1.0))


func at() -> Vector2:
	return Vector2(from_cell).lerp(Vector2(cell), stepped)


func _patrol(delta: float) -> void:
	next_guard -= delta
	var most := int(variant.guards) + int(heat() * 2.2)
	if guards.size() < most and next_guard <= 0.0:
		next_guard = window(1.5)
		_send_guard()
	for guard in guards:
		if guard.share < 1.0:
			guard.share += delta / window(GUARD_SECONDS * (1.0 - 0.32 * heat()))
		elif clock - guard.alive_at > 0.9:
			_steer(guard)
		if place(guard).distance_to(at()) < 0.55:
			frozen_way = -look
			guards.erase(guard)
			blunder("你結冰了", FROZEN, ORIGIN + (at() + Vector2(0.5, 0.5)) * CELL)
			return


func _send_guard() -> void:
	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(COLUMNS - 1, 0), Vector2i(0, ROWS - 1), Vector2i(COLUMNS - 1, ROWS - 1)]
	corners = corners.filter(func(spot: Vector2i) -> bool: return (spot - cell).length() > 4.0 and not guards.any(func(guard: Dictionary) -> bool: return guard.cell == spot))
	if corners.is_empty(): return
	var spot := corners[rng.randi() % corners.size()]
	blocks.erase(spot)
	guards.append({"cell": spot, "from": spot, "share": 1.0, "alive_at": clock, "came": Vector2i.ZERO})


## Mostly towards the thief, sometimes not, never straight back unless stuck.
func _steer(guard: Dictionary) -> void:
	var best := Vector2i.ZERO
	var cost := INF
	for way: Vector2i in WAYS.values():
		var next: Vector2i = guard.cell + way
		if not open(next) or blocks.has(next): continue
		if guards.any(func(other: Dictionary) -> bool: return other.cell == next): continue
		var price := Vector2(next - cell).length() + rng.randf() * 2.6 + (3.0 if way == -Vector2i(guard.came) else 0.0)
		if price < cost:
			cost = price
			best = way
	if best == Vector2i.ZERO:
		# Walled in: it grinds through the nearest block.
		for way: Vector2i in WAYS.values():
			if blocks.has(guard.cell + way):
				blocks.erase(guard.cell + way)
				shards.append({"cell": Vector2(guard.cell + way), "at_time": clock})
				break
		guard.alive_at = clock
		return
	guard.from = guard.cell
	guard.cell += best
	guard.came = best
	guard.share = 0.0


func _back() -> void:
	guards.clear()
	next_guard = 0.8
	cell = Vector2i(6, 3)
	blocks.erase(cell)
	from_cell = cell
	stepped = 1.0


func _picture(into: Dictionary) -> void:
	into.at = at()
	into.look = look
	into.walking = stepped < 1.0
	into.blocks = blocks
	into.sliding = sliding
	into.guards = guards.map(func(guard: Dictionary) -> Dictionary: return {"at": place(guard), "way": guard.came, "alive_at": guard.alive_at})
	into.flats = flats
	into.locks = locks
	into.shards = shards
	into.push_at = push_at
	into.opened = opened
	into.frozen_way = frozen_way
