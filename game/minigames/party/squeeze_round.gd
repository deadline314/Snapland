extends "res://game/minigames/party/party_round.gd"
## Everybody wants to be in the picture and the viewfinder is too narrow. Run
## into the others to push them out; the button is a shove. Five pictures.

const SHOTS := 5
const COUNT := 4.4
const SHOW := 1.9
## The boards everybody stands on.
const EDGE := Vector2(190, 1090)
const BODY := 66.0
const RUN := 270.0
const SHOVE := 780.0
const SHOVE_SECONDS := 0.2
const SHOVE_AGAIN := 0.75
const KNOCK := 640.0
const STUN := 0.38
const FALL_SECONDS := 1.25
## A person counts as in the picture when this much either side of them is.
const FACE := 26.0

var shot := 0
## count, show
var stage := "count"
var stage_time := 0.0
var view_x := 640.0
var view_half := 150.0
var _from_x := 640.0
var _to_x := 640.0
## seat -> {x, v, face, shove, again, stun, fall, spin, inside, middle}
var rows: Dictionary = {}
## Each picture: {x, half, people: [{seat, x, face, stun}], inside: [seats], middle: seat}.
var pictures: Array[Dictionary] = []
var _whims: Dictionary = {}
## Who moves first; drawn again for every picture so that no seat has the edge.
var _order: Array[int] = []


func _setup() -> void:
	title = "擠進鏡頭"
	hint = "左右跑進框框裡，按自己的按鍵可以把別人撞出去。站最中間的人分數最多。"
	unit = "分"
	var gap := minf(200.0, 600.0 / maxi(1, seats.size() - 1))
	# Nobody always starts in the good spot.
	_order = seats.duplicate()
	_shuffle()
	for index in seats.size():
		rows[_order[index]] = {"x": 640.0 + (index - (seats.size() - 1) * 0.5) * gap, "v": 0.0, "face": 1 if index * 2 < seats.size() else -1, "shove": 0.0, "again": 0.0, "stun": 0.0, "fall": 0.0, "side": 1, "inside": false, "middle": false}
		_whims[_order[index]] = {"off": 0.0, "late": 0.2, "next": 0.0}
	_aim(true)


## Where the camera points next, and how much it sees: less every time.
func _aim(first := false) -> void:
	stage = "count"
	stage_time = 0.0
	_from_x = view_x
	_to_x = 640.0 + rng.randf_range(-90.0, 90.0) if first else clampf(view_x + rng.randf_range(210.0, 430.0) * (1.0 if view_x < 640.0 else -1.0), EDGE.x + 130.0, EDGE.y - 130.0)
	view_half = 56.0 + 31.0 * (seats.size() - 2) - shot * (2.0 + seats.size())
	_shuffle()
	for seat in seats:
		rows[seat].inside = false
		rows[seat].middle = false
		_whims[seat] = {"off": rng.randf_range(-0.55, 0.55), "late": rng.randf_range(0.1, 0.7), "next": 0.0}


func _shuffle() -> void:
	for index in range(_order.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var kept := _order[index]
		_order[index] = _order[other]
		_order[other] = kept


func _press(seat: int, button: StringName) -> void:
	var row: Dictionary = rows[seat]
	if button in [&"left", &"right"]: row.face = -1 if button == &"left" else 1
	if button != &"act" or stage != "count" or row.stun > 0.0 or row.fall > 0.0 or row.again > 0.0: return
	row.shove = SHOVE_SECONDS
	row.again = SHOVE_AGAIN
	cues.append("dodge")


func _tick(delta: float) -> void:
	stage_time += delta
	if stage == "show":
		if stage_time >= SHOW and shot < SHOTS - 1:
			shot += 1
			_aim()
		return
	view_x = lerpf(_from_x, _to_x, smoothstep(0.0, 1.0, stage_time / 0.8))
	# From the third picture on the camera will not hold still.
	if shot >= 2: view_x += sin(stage_time * 2.1) * 26.0 * (shot - 1) * minf(1.0, stage_time)
	for seat in _order: _move(seat, delta)
	for first in _order.size():
		for second in range(first + 1, _order.size()): _meet(_order[first], _order[second])
	for seat in seats: _edge(seat)
	if stage_time >= COUNT: _take()


func _move(seat: int, delta: float) -> void:
	var row: Dictionary = rows[seat]
	row.again = maxf(0.0, row.again - delta)
	row.stun = maxf(0.0, row.stun - delta)
	if row.fall > 0.0:
		row.fall = maxf(0.0, row.fall - delta)
		if row.fall == 0.0:
			row.x = EDGE.x + 46.0 if row.side < 0 else EDGE.y - 46.0
			row.v = -row.side * 160.0
			row.face = -row.side
		return
	if row.shove > 0.0:
		row.shove = maxf(0.0, row.shove - delta)
		row.v = row.face * SHOVE
	elif row.stun > 0.0: row.v = move_toward(row.v, 0.0, 1300.0 * delta)
	else:
		var way := int(held(seat, &"right")) - int(held(seat, &"left"))
		if way != 0: row.face = way
		row.v = move_toward(row.v, way * RUN, 2200.0 * delta)
	row.x += row.v * delta


func _meet(a: int, b: int) -> void:
	var one: Dictionary = rows[a]
	var two: Dictionary = rows[b]
	if one.fall > 0.0 or two.fall > 0.0: return
	var gap: float = two.x - one.x
	if absf(gap) >= BODY: return
	var way := 1.0 if gap > 0.0 or gap == 0.0 and a < b else -1.0
	var hit := false
	for pair: Array in [[one, two, way], [two, one, -way]]:
		if pair[0].shove <= 0.0 or signf(pair[0].v) != pair[2] or pair[1].stun > 0.0: continue
		hit = true
		pair[1].v = pair[2] * KNOCK
		pair[1].stun = STUN
		pair[1].shove = 0.0
		pair[0].shove = 0.0
		pair[0].v = pair[2] * 90.0
	if hit: cues.append("hit_light")
	elif signf(one.v) == way or signf(two.v) == -way:
		# Leaning on each other: the stronger push moves both, slowly.
		var both: float = (one.v + two.v) * 0.5
		one.v = both
		two.v = both
	var overlap := (BODY - absf(gap)) * 0.5
	one.x -= way * overlap
	two.x += way * overlap


func _edge(seat: int) -> void:
	var row: Dictionary = rows[seat]
	if row.fall > 0.0 or row.x > EDGE.x and row.x < EDGE.y: return
	row.side = -1 if row.x <= EDGE.x else 1
	row.fall = FALL_SECONDS
	row.v = 0.0
	row.stun = 0.0
	row.shove = 0.0
	cues.append("player_hurt")
	knocks.append([seat, &"hurt"])
	say("掉下去了！", false)


func _take() -> void:
	stage = "show"
	stage_time = 0.0
	cues.append("photo_snap")
	for seat in seats: knocks.append([seat, &"shutter"])
	var picture := {"x": view_x, "half": view_half, "people": [], "inside": [], "middle": -1}
	var closest := INF
	for seat in seats:
		var row: Dictionary = rows[seat]
		if row.fall > 0.0: continue
		picture.people.append({"seat": seat, "x": row.x, "face": row.face, "stun": row.stun > 0.0 or row.shove > 0.0})
		var off := absf(row.x - view_x)
		if off > view_half - FACE: continue
		row.inside = true
		picture.inside.append(seat)
		if off < closest:
			closest = off
			picture.middle = seat
	# Somebody who has not touched a thing is only standing in the way.
	for seat: int in picture.inside: scores[seat] += int(touched.has(seat))
	if picture.middle >= 0:
		scores[picture.middle] += int(touched.has(picture.middle))
		rows[picture.middle].middle = true
		cues.append("game_score")
	else: say("照片裡一個人都沒有！", false)
	pictures.append(picture)


func _finished() -> bool: return shot == SHOTS - 1 and stage == "show" and stage_time >= SHOW


## Runs to its own spot in the frame, and shoves whoever stands between.
func _bot(seat: int, delta: float) -> Array[StringName]:
	var row: Dictionary = rows[seat]
	var whim: Dictionary = _whims[seat]
	if stage != "count" or row.fall > 0.0 or stage_time < whim.late: return NOTHING
	var want: Array[StringName] = []
	var goal: float = view_x + whim.off * maxf(0.0, view_half - FACE)
	if absf(goal - row.x) > 16.0: want.append(&"right" if goal > row.x else &"left")
	whim.next -= delta
	if whim.next > 0.0 or row.again > 0.0: return want
	for other in seats:
		if other == seat or rows[other].fall > 0.0: continue
		var gap: float = rows[other].x - row.x
		if absf(gap) > 130.0 or signf(gap) != row.face or absf(rows[other].x - view_x) > view_half: continue
		# Pushing towards an edge of the frame helps; past it you fly out yourself.
		if signf(gap) != signf(rows[other].x - view_x) and rng.randf() < 0.35: continue
		whim.next = rng.randf_range(0.5, 1.3)
		want.append(&"act")
		break
	return want
