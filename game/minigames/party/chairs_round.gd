extends "res://game/minigames/party/party_round.gd"
## Musical chairs. Everybody walks round the stools; once the music stops, the first
## to press sits down. A press too early, or with no stool left, ends on the floor.

const GOES := 5
const SHOW := 1.9
## So long somebody without a stool may still try to sit down.
const WAIT := 2.4
const LATE := 0.9
const WALK := Vector2(1.9, 4.6)
const PACE := 235.0
const RUN_SECONDS := 0.2
const FALL_SECONDS := 0.34
const MIDDLE := Vector2(640, 566)
const REACH := Vector2(390, 82)
const GAP := 158.0
const TEASERS := ["還沒停喔！", "再走一下！", "先不要坐！"]

var go := 0
## walk, stop, show
var stage := "walk"
var stage_time := 0.0
var stop_at := 0.0
## Which way round, 1 or -1.
var way := 1.0
## Each stool: the seat that sits on it, or -1.
var stools: Array[int] = []
## seat -> {state: walk, run, sit, floor; angle; walked; at: clock of the last change; from; land; stool}
var rows: Dictionary = {}
var _tease_at := 0.0
var _full_at := -1.0
var _plans: Dictionary = {}


func _setup() -> void:
	title = "搶椅子"
	hint = "音樂停下來的時候趕快按，先按的人有椅子坐。太早按會跌坐在地上。"
	unit = "分"
	ending = "音樂播完了！"
	_next_go()


func _next_go() -> void:
	stage = "walk"
	stage_time = 0.0
	quiet = false
	way = 1.0 if go % 2 == 0 else -1.0
	stop_at = rng.randf_range(WALK.x, WALK.y)
	# Some goes somebody shouts in between, only to make people jump.
	_tease_at = rng.randf_range(0.9, stop_at - 0.5) if go > 0 and rng.randf() < 0.65 else -1.0
	stools.clear()
	for index in (1 if go == GOES - 1 else seats.size() - 1): stools.append(-1)
	var turn := rng.randf() * TAU
	for index in seats.size():
		var seat := seats[index]
		rows[seat] = {"state": "walk", "angle": turn + index * TAU / seats.size(), "walked": 0.0, "at": clock, "from": Vector2.ZERO, "land": Vector2.ZERO, "stool": -1}
		_plans[seat] = {"late": rng.randf_range(0.24, 0.62), "fooled": rng.randf() < 0.14}


func stool_at(index: int) -> Vector2: return MIDDLE + Vector2((index - (stools.size() - 1) * 0.5) * GAP, 0)


## Where somebody is on the floor, on the way to a stool, or beside the ring.
func spot(seat: int) -> Vector2:
	var row: Dictionary = rows[seat]
	match row.state:
		"run", "sit": return row.from.lerp(stool_at(row.stool), clampf((clock - row.at) / RUN_SECONDS, 0.0, 1.0) if row.state == "run" else 1.0)
		"floor": return row.from.lerp(row.land, clampf((clock - row.at) / FALL_SECONDS, 0.0, 1.0))
	return MIDDLE + REACH * Vector2(cos(row.angle), sin(row.angle))


func _press(seat: int, button: StringName) -> void:
	var row: Dictionary = rows[seat]
	if button != &"act" or stage == "show" or row.state != "walk": return
	row.from = spot(seat)
	row.at = clock
	var free := stools.find(-1)
	if stage == "walk" or free < 0:
		row.state = "floor"
		row.land = _bare_floor(row.from)
		cues.append("player_hurt")
		knocks.append([seat, &"hurt"])
		say(["音樂還沒停！", "太早坐了！"][rng.randi_range(0, 1)] if stage == "walk" else "沒有椅子了！", false)
		return
	for index in stools.size():
		if stools[index] < 0 and absf(stool_at(index).x - row.from.x) < absf(stool_at(free).x - row.from.x): free = index
	# The first one down gets the most; the only stool of the last go is worth it.
	scores[seat] += 3 if stools.size() == 1 else stools.count(-1)
	stools[free] = seat
	row.stool = free
	row.state = "run"
	cues.append("game_touch")


## In front of the ring, where nobody hides behind a stool or gets walked over.
func _bare_floor(from: Vector2) -> Vector2:
	var land := Vector2(from.x, MIDDLE.y + REACH.y + 32.0)
	for step in seats.size():
		for seat in seats:
			if rows[seat].state == "floor" and rows[seat].land != Vector2.ZERO and absf(rows[seat].land.x - land.x) < 120.0: land.x = rows[seat].land.x + (125.0 if land.x < MIDDLE.x else -125.0)
	return land


func _tick(delta: float) -> void:
	stage_time += delta
	match stage:
		"walk":
			for seat in seats:
				if rows[seat].state != "walk": continue
				var angle: float = rows[seat].angle
				var slope := (REACH * Vector2(-sin(angle), cos(angle))).length()
				# At the far ends of the ring a step covers less of the angle.
				rows[seat].angle = angle + way * PACE * delta / maxf(slope, 150.0)
				rows[seat].walked += PACE * delta
			if _tease_at > 0.0 and stage_time >= _tease_at:
				_tease_at = -1.0
				say(TEASERS[rng.randi_range(0, TEASERS.size() - 1)])
			if stage_time < stop_at: return
			stage = "stop"
			stage_time = 0.0
			quiet = true
			say("停！")
		"stop":
			_arrive()
			var waiting := seats.any(func(seat: int) -> bool: return rows[seat].state in ["walk", "run"])
			var full := not stools.has(-1)
			if full and _full_at < 0.0: _full_at = stage_time
			if waiting and stage_time < WAIT and not (full and stage_time > _full_at + LATE): return
			_full_at = -1.0
			for seat in seats:
				if rows[seat].state == "run": rows[seat].state = "sit"
			stage = "show"
			stage_time = 0.0
			if stools.any(func(seat: int) -> bool: return seat >= 0): cues.append("game_score")
		"show":
			if stage_time >= SHOW and go < GOES - 1:
				go += 1
				_next_go()


func _arrive() -> void:
	for seat in seats:
		if rows[seat].state != "run" or clock - rows[seat].at < RUN_SECONDS: continue
		rows[seat].state = "sit"
		cues.append("step_wood")


func _finished() -> bool: return go == GOES - 1 and stage == "show" and stage_time >= SHOW


## Presses a human moment after the stop, and now and then jumps at a shout.
func _bot(seat: int, _delta: float) -> Array[StringName]:
	if rows[seat].state != "walk": return NOTHING
	if stage == "walk": return ACT if _plans[seat].fooled and clock - float(word.at) > 0.3 and clock - float(word.at) < 0.5 and word.text in TEASERS else NOTHING
	return ACT if stage == "stop" and stage_time >= _plans[seat].late else NOTHING
