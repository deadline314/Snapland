extends RefCounted
## A fresh layout for each round of the first twelve games. Seed 0 is the authored
## one, which everybody meets first; any other seed always deals the same layout.
##
## Every layout stays inside what the authored one asks: positions are mirrored or
## moved a little, orders are shuffled, puzzles are built backwards from a solution.
## Where that proves nothing (the crossing), the layouts were tried out beforehand.

const TRIES := 24
## When the six groups arrive and from which street; each may also be seen from the
## other street. Picked by trial: following the signal hint 0.35 s late gets everybody
## across just short of the gold, quicker gets the gold, and pressing slowly without
## looking got through at most 18 times in 400, half as often as at the authored one.
const CROSSINGS := [
	[[0.75, 1.4, 2.05, 3.1, 5.2, 7.1], [0, 1, 0, 1, 0, 1]],
	[[0.75, 1.35, 3.25, 3.95, 4.85, 6.95], [0, 0, 1, 1, 1, 0]],
	[[0.75, 1.4, 2.1, 2.9, 4.8, 6.95], [0, 1, 0, 1, 1, 0]],
	[[0.75, 1.45, 2.25, 3.25, 5.1, 7.05], [0, 1, 0, 1, 0, 1]],
	[[0.75, 1.6, 2.4, 3.0, 5.1, 7.0], [0, 1, 0, 1, 0, 1]],
	[[0.75, 1.45, 3.35, 4.2, 4.8, 6.7], [0, 1, 1, 1, 0, 0]],
	[[0.75, 1.4, 2.1, 3.1, 4.95, 7.0], [0, 1, 0, 1, 0, 1]],
	[[0.75, 1.6, 2.4, 3.05, 4.95, 6.95], [0, 1, 0, 1, 0, 1]],
	[[0.75, 1.6, 3.55, 4.1, 5.05, 7.1], [0, 0, 1, 1, 1, 0]],
	[[0.75, 1.4, 3.4, 4.0, 4.85, 6.7], [0, 0, 1, 1, 1, 0]],
	[[0.75, 1.35, 2.1, 2.85, 4.9, 7.0], [0, 0, 1, 0, 1, 1]],
	[[0.75, 1.7, 2.4, 3.15, 5.05, 6.95], [0, 0, 1, 0, 1, 1]],
	[[0.75, 1.5, 3.5, 4.1, 4.95, 6.9], [0, 0, 1, 1, 1, 0]],
	[[0.75, 1.4, 2.1, 2.95, 5.05, 7.05], [0, 0, 1, 0, 1, 1]],
	[[0.75, 1.3, 2.0, 3.95, 4.95, 6.95], [0, 1, 1, 1, 0, 0]],
	[[0.75, 1.55, 2.15, 4.1, 4.9, 7.0], [0, 1, 1, 1, 0, 0]],
	[[0.75, 1.55, 2.1, 4.2, 4.95, 7.0], [0, 1, 1, 1, 0, 0]],
	[[0.75, 2.6, 3.25, 4.05, 4.95, 6.9], [0, 1, 1, 1, 0, 0]],
	[[0.75, 1.45, 3.4, 4.0, 4.8, 6.85], [0, 0, 1, 1, 1, 0]],
	[[0.75, 1.6, 2.45, 3.05, 4.95, 7.0], [0, 0, 1, 0, 1, 1]],
]


static func lay(session: Control, mode: String, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s-%d" % [mode, seed_value])
	var fresh := seed_value != 0
	match mode:
		"balloon_delivery": _harbor(session, rng, fresh)
		"kite_rings": _kite(session.kite_model, rng, fresh)
		"fountain_timing": _fountain(session.FountainJumpModelScript, rng, fresh)
		"crowd_traffic": _crossing(session.crowd_model, rng, fresh)
		"hat_catching": _hats(session.hat_model, rng, fresh)
		"ribbon_rhythm": _dance(session.RibbonRhythmModelScript, rng, fresh)
		"flower_pipes": session.pipe_orders = _pipes(rng) if fresh else []
		"sign_balance": _sign(session.sign_model, rng, fresh)
		"shadow_alignment": _shadow(session.shadow_model, rng, fresh)
		"bubble_photo": _bubble(session.bubble_model, rng, fresh)
		"bench_swap": _bench(session.bench_model, rng, fresh)
		"melody_memory": _melody(session.melody_model, rng, fresh)


## The three letterboxes stay where they are built; the round trip, the wind and the
## urchin's place in its circle change.
static func _harbor(session: Control, rng: RandomNumberGenerator, fresh: bool) -> void:
	var route: Array[int] = [0, 1, 2]
	if fresh: _shuffle(route, rng)
	session.balloon_route = route
	session.balloon_weather = float(rng.randi_range(0, 5)) * 12.0 if fresh else 0.0
	session.balloon_drift = rng.randf_range(0.0, 40.0) if fresh else 0.0


static func _kite(model: RefCounted, rng: RandomNumberGenerator, fresh: bool) -> void:
	var heights: Array = model.RING_HEIGHT.duplicate()
	if fresh:
		heights[0] = snappedf(rng.randf_range(345.0, 425.0), 5.0)
		for index in range(1, heights.size()):
			var step := rng.randf_range(70.0, 140.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			if heights[index - 1] + step < 285.0 or heights[index - 1] + step > 430.0: step = -step
			heights[index] = snappedf(clampf(heights[index - 1] + step, 285.0, 430.0), 5.0)
	model.ring_height = heights
	model.gust_shift = rng.randf_range(model.GUST_DURATION, model.GUST_PERIOD - 1.0) if fresh else 0.0


## The same three phrases in another order, each a little slower or faster.
static func _fountain(model: Script, rng: RandomNumberGenerator, fresh: bool) -> void:
	var phrases: Array[Dictionary] = []
	for row: Dictionary in model.PHRASES: phrases.append(row.duplicate(true))
	if fresh:
		_shuffle(phrases, rng)
		for row in phrases:
			row.interval = snappedf(rng.randf_range(0.56, 0.68) if row.id == "slow" else rng.randf_range(0.43, 0.5), 0.01)
	model.phrases = phrases


static func _crossing(model: RefCounted, rng: RandomNumberGenerator, fresh: bool) -> void:
	model.arrival_times = model.ARRIVAL_TIMES
	model.arrival_lanes = model.ARRIVAL_LANES
	if not fresh: return
	var row: Array = CROSSINGS[rng.randi() % CROSSINGS.size()]
	var other_street := rng.randi() % 2
	var times: Array[float] = []
	var lanes: Array[int] = []
	times.assign(row[0])
	lanes.assign(row[1].map(func(lane: int) -> int: return lane ^ other_street))
	model.arrival_times = times
	model.arrival_lanes = lanes


## The first two gusts and the last two can each blow the other way, with their
## passengers on the other side of the ship; the distances to run stay the same.
static func _hats(model: RefCounted, rng: RandomNumberGenerator, fresh: bool) -> void:
	model.spawn_x = model.SPAWN_X
	model.initial_vx = model.INITIAL_VX
	model.gust_directions = model.GUST_DIRECTIONS
	model.wind_directions = model.WIND_DIRECTIONS
	if not fresh: return
	var flip_gust: Array[bool] = [false, false, false, false]
	while not flip_gust.has(true):
		var first := rng.randf() < 0.5
		flip_gust = [first, first, rng.randf() < 0.5, rng.randf() < 0.5]
	var gusts: Array[int] = []
	for gust in 4: gusts.append(-model.GUST_DIRECTIONS[gust] if flip_gust[gust] else model.GUST_DIRECTIONS[gust])
	var xs: Array[float] = []
	var speeds: Array[float] = []
	var winds: Array[int] = []
	for hat in model.HAT_COUNT:
		var flip: bool = flip_gust[model.HAT_GUST[hat]]
		var x: float = 1280.0 - model.SPAWN_X[hat] if flip else model.SPAWN_X[hat]
		# Passengers never stand on each other's feet, and nobody leaves the rail.
		for attempt in TRIES:
			var moved := roundf(x + rng.randf_range(-24.0, 24.0))
			if moved < 280.0 or moved > 985.0 or xs.any(func(other: float) -> bool: return absf(other - moved) < 44.0): continue
			x = moved
			break
		xs.append(x)
		speeds.append(-model.INITIAL_VX[hat] if flip else model.INITIAL_VX[hat])
		winds.append(gusts[model.HAT_GUST[hat]])
	model.spawn_x = xs
	model.initial_vx = speeds
	model.gust_directions = gusts
	model.wind_directions = winds


## Eight beats on the same clock: two of them held, never two holds in a row and
## never the same step three times.
static func _dance(model: Script, rng: RandomNumberGenerator, fresh: bool) -> void:
	if not fresh:
		model.gestures = model.GESTURES
		return
	var holds: Array = [[2, 5], [2, 6], [3, 5], [3, 6], [4, 6]][rng.randi() % 5]
	var dance: Array[Dictionary] = []
	for index in model.GESTURES.size():
		var strong: bool = model.GESTURES[index].strong
		var pool: Array[String] = ["left", "right"]
		if index not in holds: pool.append("jump")
		if index >= 2 and dance[-1].action == dance[-2].action: pool.erase(dance[-1].action)
		var action := pool[rng.randi() % pool.size()]
		var side := "左" if action == "left" else "右"
		if index in holds:
			dance.append({"action": action, "pose": "wave_front", "hold": 0.34 if index == holds[0] else 0.4, "strong": strong, "ribbon": "high_%s_sweep" % action, "label": "按住往" + side})
		elif action == "jump":
			dance.append({"action": action, "pose": "jump_front", "hold": 0.0, "strong": strong, "ribbon": "jump_loop", "label": "重拍跳起" if strong else "跳起"})
		else:
			dance.append({"action": action, "pose": "walk_" + action, "hold": 0.0, "strong": strong, "ribbon": "low_" + action, "label": side + "步"})
	model.gestures = dance


## Three orders laid out finished and then turned back, so the way there is known.
static func _pipes(rng: RandomNumberGenerator) -> Array:
	var south := [[12, 2], [13, 2], [14, 2], [15, 2]]
	var east := [[7, 1], [11, 1], [15, 1]]
	var single: Array = (south.slice(1) + east)[rng.randi() % 6]
	var low: Array = south[rng.randi() % 2]
	var far: Array = south[2 + rng.randi() % 2]
	return [
		_pipe_order("single", [single], 4, rng),
		_pipe_order("corner", [[3, 0], low], 7, rng),
		_pipe_order("split", [[3 + 4 * (rng.randi() % 2), 1], far], 8, rng),
	]


static func _pipe_order(id: String, targets: Array, par: int, rng: RandomNumberGenerator) -> Dictionary:
	var solved: Array[int] = []
	solved.resize(16)
	solved.fill(0)
	solved[0] = 1
	var routes: Array = []
	for target: Array in targets:
		var cell := 0
		var route: Array[int] = [0]
		while cell != int(target[0]):
			var right := int(target[0]) % 4 - cell % 4
			var down := int(target[0]) / 4 - cell / 4
			var go_right := right > 0 and (down == 0 or rng.randf() < float(right) / (right + down))
			var next := cell + (1 if go_right else 4)
			solved[cell] |= 2 if go_right else 4
			solved[next] |= 8 if go_right else 1
			cell = next
			route.append(cell)
		solved[cell] |= 1 << int(target[1])
		routes.append(route)
	# Turned back click by click until exactly `par` clicks lead home again.
	var start := solved.duplicate()
	var turned: Array[int] = []
	turned.resize(16)
	turned.fill(0)
	var left := par
	while left > 0:
		var cell := rng.randi() % 16
		var most := 0 if solved[cell] in [0, 15] else (1 if solved[cell] in [5, 10] else 3)
		if turned[cell] >= most: continue
		turned[cell] += 1
		start[cell] = (start[cell] >> 1) | ((start[cell] & 1) << 3)
		left -= 1
	var names: Array[String] = []
	for target: Array in targets:
		names.append("東北" if int(target[1]) == 0 else ("東側" if int(target[1]) == 1 else ("西南" if int(target[0]) == 12 else "南側")))
	return {"id": id, "brief": "＋".join(names) + ("單花床" if targets.size() == 1 else "雙花床"), "start_cells": start, "source": [0, 0], "targets": targets, "turn_par": par, "witness_routes": routes, "solution_cells": solved}


static func _sign(model: RefCounted, rng: RandomNumberGenerator, fresh: bool) -> void:
	var directions: Array[int] = model.WIND_DIRECTIONS.duplicate()
	var strengths: Array[float] = model.WIND_STRENGTHS.duplicate()
	var targets: Array[float] = model.TARGET_ANGLES.duplicate()
	if fresh:
		_shuffle(strengths, rng)
		for index in directions.size():
			directions[index] = 1 if rng.randf() < 0.5 else -1
			if index >= 2 and directions[index - 1] == directions[index - 2]: directions[index] = -directions[index - 1]
		for attempt in TRIES:
			var order := targets.slice(1)
			_shuffle(order, rng)
			order.push_front(0.0)
			var steady := true
			for index in range(1, order.size()): steady = steady and absf(order[index] - order[index - 1]) <= 0.0601
			if not steady: continue
			targets.assign(order)
			break
	model.wind_directions = directions
	model.wind_strengths = strengths
	model.target_angles = targets


## Any lamp place inside the rail casts a shadow the lamp can cast again.
static func _shadow(model: RefCounted, rng: RandomNumberGenerator, fresh: bool) -> void:
	var places: Array[Vector2] = model.ROUND_SOLUTIONS.duplicate()
	var offsets: Array[Vector2] = model.ROUND_START_OFFSETS.duplicate()
	if fresh:
		_shuffle(offsets, rng)
		for index in places.size():
			places[index] = Vector2(snappedf(rng.randf_range(-0.42, 0.42), 0.02), snappedf([-2.72, -2.3, -1.78][index] + rng.randf_range(-0.06, 0.12), 0.02))
			# Start on the side with room, so the lamp always has a way to go.
			var room := Vector2(-1.0 if places[index].x > 0.0 else 1.0, 1.0 if places[index].y < -2.2 else -1.0)
			offsets[index] = offsets[index].abs() * room
	model.round_solutions = places
	model.round_start_offsets = offsets


## The guest's three walks in any order, or all seen in a mirror. Each keeps its own
## moment and wind, which belong together: a bubble must not leave as the guest arrives.
static func _bubble(model: RefCounted, rng: RandomNumberGenerator, fresh: bool) -> void:
	var walks: Array[int] = [0, 1, 2]
	var times: Array[float] = []
	var winds: Array[float] = []
	if fresh: _shuffle(walks, rng)
	model.mirrored = fresh and rng.randf() < 0.5
	for walk in walks:
		times.append(model.BEST_POSE_TIMES[walk] + (snappedf(rng.randf_range(-0.15, 0.15), 0.01) if fresh else 0.0))
		winds.append(-model.BUBBLE_WIND_SIGN[walk] if model.mirrored else model.BUBBLE_WIND_SIGN[walk])
	model.walks = walks
	model.best_pose_times = times
	model.wind_signs = winds


## Other guests with the same wishes, seated exactly as many swaps away from a good
## table as the authored ones: 1, 2 and 3.
static func _bench(model: RefCounted, rng: RandomNumberGenerator, fresh: bool) -> void:
	model.levels = model.LEVELS
	if not fresh: return
	var tables: Array = []
	for index in model.LEVELS.size():
		var table: Dictionary = model.LEVELS[index].duplicate(true)
		var good := _good_tables(model, table.rules)
		var seated: Array = []
		while _swaps_to(good, seated) != index + 1:
			seated = good[rng.randi() % good.size()].duplicate()
			for swap in index + 1:
				var a := rng.randi() % 6
				var b := (a + 1 + rng.randi() % 5) % 6
				var hold: int = seated[a]
				seated[a] = seated[b]
				seated[b] = hold
		var who: Array[int] = [0, 1, 2, 3, 4, 5]
		_shuffle(who, rng)
		for rule: Dictionary in table.rules:
			for role: String in ["a", "b", "guest"]:
				if rule.has(role): rule[role] = who[int(rule[role])]
		table.initial = seated.map(func(guest: int) -> int: return who[guest])
		tables.append(table)
	model.levels = tables


static func _good_tables(model: RefCounted, rules: Array, start: Array = []) -> Array:
	if start.size() == 6: return [start] if model._rules_satisfied(start, rules) else []
	var found: Array = []
	for guest in 6:
		if guest not in start: found.append_array(_good_tables(model, rules, start + [guest]))
	return found


## Fewest swaps to the nearest good table: six guests less one for every closed ring.
static func _swaps_to(good: Array, seated: Array) -> int:
	if seated.is_empty(): return -1
	var fewest := 6
	for table: Array in good:
		var rings := 0
		var seen: Array[int] = []
		for seat in 6:
			if seat in seen: continue
			rings += 1
			var at: int = seat
			while at not in seen:
				seen.append(at)
				at = table.find(seated[at])
		fewest = mini(fewest, 6 - rings)
	return fewest


## New tunes for the same four instruments: as long as before, the same note lengths
## in another order, never three of one note in a row.
static func _melody(model: RefCounted, rng: RandomNumberGenerator, fresh: bool) -> void:
	var phrases: Array[Array] = []
	var rhythms: Array[Array] = []
	for index in model.PHRASES.size():
		var notes: Array = model.PHRASES[index].duplicate()
		var lengths: Array = model.RHYTHMS[index].slice(1)
		if fresh:
			_shuffle(lengths, rng)
			for slot in notes.size():
				var pool: Array[int] = [0, 1, 2, 3]
				if slot >= 1 and (index == 0 or (slot >= 2 and notes[slot - 1] == notes[slot - 2])): pool.erase(notes[slot - 1])
				notes[slot] = pool[rng.randi() % pool.size()]
		lengths.push_front(0.0)
		phrases.append(notes)
		rhythms.append(lengths)
	model.phrases = phrases
	model.rhythms = rhythms


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for index in range(list.size() - 1, 0, -1):
		var other := rng.randi() % (index + 1)
		var hold: Variant = list[index]
		list[index] = list[other]
		list[other] = hold
