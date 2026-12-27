extends "res://game/minigames/party/party_round.gd"
## Sweets fall from the ceiling. Run under them and carry them all on your head; the
## one wrapped like a big sweet is a lump of iron and takes half the tower with it.

const SECONDS := 31.0
## The last part, with twice as much falling.
const RUSH := 9.0
const EDGE := Vector2(110, 1170)
const FLOOR := 648.0
const RUN := 350.0
## Where the first piece lies, above the floor, and how thick a piece is.
const HEAD := 186.0
const PIECE := 14.0
const REACH := 58.0
const STUN := 0.95
const SWEETS := 4
const LEFT: Array[StringName] = [&"left"]
const RIGHT: Array[StringName] = [&"right"]

var rows: Dictionary = {}
## Each: {kind: 0.. sweets, -1 iron; x, y, v, out: clock when it landed or -1, caught}.
var falling: Array[Dictionary] = []
## What a hit has knocked off somebody's head: {seat, x, y, kinds, at}.
var spills: Array[Dictionary] = []
var _next := 0.4
var _iron := 3.0
var _rushed := false
var _plans: Dictionary = {}


func _setup() -> void:
	title = "頭頂疊甜點"
	hint = "左右跑，用頭接住掉下來的甜點，疊越高分數越高。被鐵塊砸到會掉一半。"
	unit = "個"
	max_seconds = SECONDS
	var order := seats.duplicate()
	for index in range(order.size() - 1, -1, -1):
		var seat: int = order.pop_at(rng.randi_range(0, index))
		var share := (index + 0.5) / seats.size()
		rows[seat] = {"x": lerpf(EDGE.x, EDGE.y, share), "v": 0.0, "face": 1 if share < 0.5 else -1, "stack": [] as Array[int], "stun": 0.0, "got": -9.0, "hit": -9.0}
		_plans[seat] = {"goal": -1.0, "next": 0.0, "wary": rng.randf_range(0.7, 0.97), "run": false}


func top(seat: int) -> float: return FLOOR - HEAD - rows[seat].stack.size() * PIECE


func _tick(delta: float) -> void:
	_drop(delta)
	for seat in seats:
		var row: Dictionary = rows[seat]
		row.stun = maxf(0.0, row.stun - delta)
		var way := 0 if row.stun > 0.0 else int(held(seat, &"right")) - int(held(seat, &"left"))
		if way != 0: row.face = way
		row.v = move_toward(row.v, way * RUN, 2600.0 * delta)
		row.x = clampf(row.x + row.v * delta, EDGE.x, EDGE.y)
	for piece in falling:
		if piece.out >= 0.0: continue
		var before: float = piece.y
		piece.v += 130.0 * delta
		piece.y += piece.v * delta
		if not _meet(piece, before) and piece.y >= FLOOR:
			piece.y = FLOOR
			piece.out = clock
			cues.append("hit_heavy" if piece.kind < 0 else "step_dirt")
	falling = falling.filter(func(piece: Dictionary) -> bool: return piece.out < 0.0 or not piece.caught and clock - piece.out < 0.7)
	spills = spills.filter(func(spill: Dictionary) -> bool: return clock - spill.at < 1.4)


func _drop(delta: float) -> void:
	var rush := play_time > SECONDS - RUSH
	if rush and not _rushed:
		_rushed = true
		say("最後衝刺！")
	_next -= delta * (2.0 if rush else 1.0) * (0.45 + 0.2 * seats.size())
	_iron -= delta * (1.4 if rush else 1.0)
	# Nothing new that could not come down any more.
	if play_time > SECONDS - 1.6: return
	if _next <= 0.0:
		_next = rng.randf_range(0.42, 0.72)
		_let_go(rng.randi_range(0, SWEETS - 1), rng.randf_range(EDGE.x + 20, EDGE.y - 20))
	if _iron <= 0.0:
		_iron = rng.randf_range(1.5, 2.8)
		# It likes the highest tower, but it is slow enough to walk away from.
		var tall := seats[0]
		for seat in seats:
			if rows[seat].stack.size() > rows[tall].stack.size(): tall = seat
		_let_go(-1, clampf(rows[tall].x + rng.randf_range(-70, 70), EDGE.x, EDGE.y) if rng.randf() < 0.6 else rng.randf_range(EDGE.x, EDGE.y))


func _let_go(kind: int, x: float) -> void:
	falling.append({"kind": kind, "x": x, "y": -40.0, "v": rng.randf_range(190.0, 260.0) if kind >= 0 else 215.0, "out": -1.0, "caught": false})


## Lands on the head right under it; of several, on the nearest.
func _meet(piece: Dictionary, before: float) -> bool:
	var under := -1
	for seat in seats:
		if rows[seat].stun > 0.0 or not touched.has(seat) or absf(rows[seat].x - piece.x) > REACH: continue
		if before > top(seat) + 6.0 or piece.y < top(seat): continue
		if under < 0 or absf(rows[seat].x - piece.x) < absf(rows[under].x - piece.x): under = seat
	if under < 0: return false
	var row: Dictionary = rows[under]
	piece.out = clock
	piece.caught = true
	if piece.kind >= 0:
		row.stack.append(piece.kind)
		row.got = clock
		cues.append("pickup_part")
	else:
		var keep := floori(row.stack.size() * 0.5)
		spills.append({"seat": under, "x": row.x, "y": top(under), "kinds": row.stack.slice(keep), "at": clock})
		row.stack.resize(keep)
		row.stun = STUN
		row.hit = clock
		cues.append("slam")
		knocks.append([under, &"hurt"])
		say(["那個是鐵塊！", "砸到頭了！", "甜點都掉了！"][rng.randi_range(0, 2)], false)
	scores[under] = row.stack.size()
	return true


func _finished() -> bool: return false


## Runs to the sweet it can still reach, and mostly keeps away from the iron.
func _bot(seat: int, delta: float) -> Array[StringName]:
	var row: Dictionary = rows[seat]
	var plan: Dictionary = _plans[seat]
	plan.next -= delta
	if plan.next <= 0.0:
		plan.next = rng.randf_range(0.16, 0.34)
		var best := INF
		for piece in falling:
			if piece.out >= 0.0 or piece.kind < 0 or piece.y > top(seat): continue
			var time: float = (top(seat) - piece.y) / piece.v
			var far := absf(piece.x - row.x)
			if far > RUN * time + REACH * 0.5: continue
			var worth: float = far / RUN + time * 0.5
			for other in seats:
				if other != seat and absf(rows[other].x - piece.x) < far: worth += 0.5
			if worth < best:
				best = worth
				plan.goal = piece.x + rng.randf_range(-26.0, 26.0)
		for piece in falling:
			if piece.kind < 0 and piece.out < 0.0 and piece.y < top(seat) and piece.y > 120.0 and absf(piece.x - plan.goal) < 90.0 and rng.randf() < plan.wary:
				plan.goal = piece.x + (130.0 if row.x >= piece.x and piece.x < EDGE.y - 130.0 or piece.x < EDGE.x + 130.0 else -130.0)
	if plan.goal < 0.0 or absf(plan.goal - row.x) < 14.0: return NOTHING
	return RIGHT if plan.goal > row.x else LEFT
