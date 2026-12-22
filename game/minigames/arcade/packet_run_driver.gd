extends "res://game/minigames/jobs/job_driver.gd"
## 駭入接線: a packet never stops moving along the board; the player only picks
## the turning at the next node. Take the four files, leave by the port, and do
## not let the tracer catch up from behind.
##
## Halfway through the round the other side wakes up a second tracer. Anyone
## caught has his own staff photo entered as employee of the month.

const View = preload("res://game/minigames/arcade/packet_run_view.gd")
const COLUMNS := 9
const ROWS := 5
const FILES := 4
const FILE_POINTS := 60
const PORT_POINTS := 200
const FAST_POINTS := 10
const SPEED := 4.6
const SPEED_HOT := 1.8
const TRACE := 0.55
const TRACE_HOT := 0.2
const HEAD_START := 2.6
const CAUGHT_SECONDS := 1.5
const SWAP := 0.7
const STEPS := {&"up": Vector2i.UP, &"down": Vector2i.DOWN, &"left": Vector2i.LEFT, &"right": Vector2i.RIGHT}

## Every node keeps the set of directions that lead on.
var links: Dictionary[Vector2i, Array] = {}
var files: Array[Vector2i] = []
var port := Vector2i.ZERO
var at := Vector2i.ZERO
var heading := Vector2i.ZERO
var wanted := Vector2i.ZERO
var along := 0.0
var trail: Array[Vector2i] = []
## Tracers as {"at", "to", "along"}; they run along the wires, not over the gaps.
var tracers: Array[Dictionary] = []
var boards := 0
var started := false
var board_at := -99.0
var caught_at := -99.0
var file_at := -99.0
var board_time := 0.0
var second_at := -99.0


func _init() -> void:
	verb = "把資料接出去"
	hint = [["方向鍵", "選下一個路口"]]
	round_seconds = 50.0
	thresholds = [500, 1300, 2300]
	verdicts = ["你的員工照已經被貼出來了。", "有偷到一份，當作練習。", "機房的人以為是停電。", "整棟樓的燈現在都聽你的。"]
	variants = [
		{"id": "ring", "label": "舊的線路，岔路很多", "loops": 13},
		{"id": "maze", "label": "新的線路，死路很多", "loops": 7},
	]
	participation_buttons = STEER_INPUT
	score_label = "資料"
	view_script = View


func _begin_round(_variant: Dictionary) -> void:
	boards = 0
	caught_at = -99.0
	file_at = -99.0
	second_at = -99.0
	_new_board()


func _new_board() -> void:
	board_at = clock
	links.clear()
	files.clear()
	for y in ROWS:
		for x in COLUMNS: links[Vector2i(x, y)] = []
	# A random tree reaches every node; a few extra wires make the loops that
	# let a clever packet shake off the tracer.
	var seen: Array[Vector2i] = [Vector2i(0, rng.randi_range(0, ROWS - 1))]
	at = seen[0]
	while seen.size() < COLUMNS * ROWS:
		var from: Vector2i = seen[-1 - mini(seen.size() - 1, rng.randi_range(0, 3))] if rng.randf() < 0.7 else seen[rng.randi() % seen.size()]
		var open: Array[Vector2i] = []
		for step: Vector2i in STEPS.values():
			if links.has(from + step) and not seen.has(from + step): open.append(step)
		if open.is_empty(): continue
		var pick := open[rng.randi() % open.size()]
		_wire(from, pick)
		seen.append(from + pick)
	var extra := int(variant.loops)
	for attempt in 200:
		if extra <= 0: break
		var from := Vector2i(rng.randi_range(0, COLUMNS - 1), rng.randi_range(0, ROWS - 1))
		var step: Vector2i = STEPS.values()[rng.randi() % 4]
		if links.has(from + step) and not links[from].has(step):
			_wire(from, step)
			extra -= 1
	port = Vector2i(COLUMNS - 1, rng.randi_range(0, ROWS - 1))
	while files.size() < FILES:
		var spot := Vector2i(rng.randi_range(1, COLUMNS - 1), rng.randi_range(0, ROWS - 1))
		if spot != port and not files.has(spot): files.append(spot)
	heading = Vector2i.ZERO
	wanted = Vector2i.ZERO
	along = 0.0
	started = false
	board_time = 0.0
	trail = [at]
	tracers = []


func _wire(from: Vector2i, step: Vector2i) -> void:
	links[from].append(step)
	links[from + step].append(-step)


func speed() -> float:
	return pace(SPEED + SPEED_HOT * heat())


func _press(button: StringName) -> void:
	if not STEPS.has(button) or busy(): return
	wanted = STEPS[button]
	# Turning back is always allowed, even in the middle of a wire.
	if heading != Vector2i.ZERO and wanted == -heading:
		at += heading
		heading = wanted
		along = 1.0 - along
	if not started and links[at].has(wanted):
		started = true
		heading = wanted


func busy() -> bool:
	return clock - caught_at < CAUGHT_SECONDS or clock - board_at < SWAP


func _tick(delta: float) -> void:
	if busy() or not started: return
	board_time += delta
	along += speed() * delta
	while along >= 1.0 and heading != Vector2i.ZERO:
		along -= 1.0
		at += heading
		_arrive()
		if not started: return
	if board_time >= HEAD_START and tracers.is_empty(): _wake_tracer()
	if boards > 0 and heat() > 0.5 and tracers.size() == 1 and board_time >= HEAD_START * 2.0:
		_wake_tracer()
		second_at = clock
		say("又有一條在追你", false)
	for tracer in tracers: _chase(tracer, delta)


func _arrive() -> void:
	trail.append(at)
	if trail.size() > 14: trail.pop_front()
	if files.has(at):
		files.erase(at)
		file_at = clock
		add_score(FILE_POINTS, "拿到了")
		sound(1 + (FILES - files.size()) % 4)
		if files.is_empty(): say("出口打開了", true)
	if at == port and files.is_empty():
		boards += 1
		var spare := maxi(0, 14 - int(board_time))
		add_score(PORT_POINTS + spare * FAST_POINTS, "脫線")
		feel(&"big")
		sound(3)
		_new_board()
		return
	if links[at].has(wanted): heading = wanted
	elif not links[at].has(heading):
		# A blind end sends the packet back the way it came, unless one turning is left.
		var others: Array = links[at].filter(func(step: Vector2i) -> bool: return step != -heading)
		heading = others[0] if others.size() == 1 else -heading
	wanted = heading


func _wake_tracer() -> void:
	var nest := Vector2i(0, 0)
	for corner in [Vector2i(0, 0), Vector2i(0, ROWS - 1), Vector2i(COLUMNS - 1, 0), Vector2i(COLUMNS - 1, ROWS - 1)]:
		if (corner - at).length_squared() > (nest - at).length_squared(): nest = corner
	tracers.append({"at": nest, "to": nest, "along": 1.0})
	sound(0)


func _chase(tracer: Dictionary, delta: float) -> void:
	tracer.along += speed() * (TRACE + TRACE_HOT * heat()) * delta
	if tracer.along >= 1.0:
		tracer.along -= 1.0
		tracer.at = tracer.to
		tracer.to = tracer.at + _toward(tracer.at)
	var gap := (place(tracer.at, tracer.to, tracer.along) - packet()).length()
	if gap < 0.42: _caught()


## The first step of the shortest way to the packet.
func _toward(from: Vector2i) -> Vector2i:
	if from == at: return heading if links[from].has(heading) else Vector2i.ZERO
	var came: Dictionary[Vector2i, Vector2i] = {at: Vector2i.ZERO}
	var queue: Array[Vector2i] = [at]
	var cursor := 0
	while cursor < queue.size():
		var node := queue[cursor]
		cursor += 1
		for step: Vector2i in links[node]:
			if came.has(node + step): continue
			came[node + step] = -step
			if node + step == from: return -step
			queue.append(node + step)
	return Vector2i.ZERO


func place(from: Vector2i, to: Vector2i, part: float) -> Vector2:
	return Vector2(from).lerp(Vector2(to), clampf(part, 0.0, 1.0))


func packet() -> Vector2:
	return place(at, at + heading, along)


func _caught() -> void:
	caught_at = clock
	sound(0)
	funny_fail("本月模範員工")
	tracers = []
	started = false
	heading = Vector2i.ZERO
	wanted = Vector2i.ZERO
	along = 0.0
	board_time = 0.0
	trail = [at]


func _snapshot(into: Dictionary) -> void:
	into.links = links
	into.files = files
	into.port = port
	into.packet = packet()
	into.heading = heading
	into.wanted = wanted
	into.node = at
	into.trail = trail
	into.tracers = tracers
	into.boards = boards
	into.started = started
	into.board_at = board_at
	into.caught_at = caught_at
	into.caught_seconds = CAUGHT_SECONDS
	into.file_at = file_at
	into.second_at = second_at
