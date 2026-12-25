extends "res://game/minigames/party/party_round.gd"
## Hold to blow, let go to tie the knot. All balloons of one go burst at the same
## size, and nobody knows it until the first one does: the biggest nerve wins.

const GOES := 4
const COUNT := 0.9
const SHOW := 2.1
const START_BY := 2.6
const LIMITS := [Vector2(58, 78), Vector2(40, 92), Vector2(34, 100), Vector2(50, 110)]

var go := 0
## count, blow, show
var stage := "count"
var stage_time := 0.0
## Size at which this go's balloons burst, and whether somebody has found out.
var limit := 60.0
var known := false
## seat -> {state: wait, blow, tied, burst; size; at: clock of the last change; best}
var rows: Dictionary = {}
var _plans: Dictionary = {}


func _setup() -> void:
	title = "看誰吹得最大"
	hint = "按住自己的按鍵吹氣球，放開就會綁起來。吹破的人這次沒有分數。"
	unit = "公分"
	_next_go()


func _next_go() -> void:
	stage = "count"
	stage_time = 0.0
	known = false
	limit = rng.randf_range(LIMITS[go].x, LIMITS[go].y)
	for seat in seats:
		rows[seat] = {"state": "wait", "size": 0.0, "at": clock, "best": false}
		_plans[seat] = {"aim": rng.randf_range(38.0, 74.0), "start": rng.randf_range(0.15, 0.6), "calm": rng.randf_range(3.0, 11.0)}


func _press(seat: int, button: StringName) -> void:
	if button == &"act" and stage == "blow" and rows[seat].state == "wait": _become(seat, "blow")


func _release(seat: int, button: StringName) -> void:
	if button == &"act" and rows[seat].state == "blow":
		_become(seat, "tied")
		cues.append("ui_confirm")


func _become(seat: int, state: String) -> void:
	rows[seat].state = state
	rows[seat].at = clock


## Centimetres a second: the bigger it is, the faster it goes.
func pace(size: float) -> float: return 15.0 + go * 3.0 + size * 0.16


func _tick(delta: float) -> void:
	stage_time += delta
	match stage:
		"count":
			if stage_time < COUNT: return
			stage = "blow"
			stage_time = 0.0
			for seat in seats:
				if held(seat, &"act"): _become(seat, "blow")
		"blow":
			for seat in seats:
				var row: Dictionary = rows[seat]
				if row.state == "blow":
					row.size += pace(row.size) * delta
					if row.size >= limit: _burst(seat)
				elif row.state == "wait" and stage_time >= START_BY: _become(seat, "tied")
			if seats.all(func(seat: int) -> bool: return rows[seat].state in ["tied", "burst"]): _judge()
		"show":
			if stage_time >= SHOW and go < GOES - 1:
				go += 1
				_next_go()


func _burst(seat: int) -> void:
	rows[seat].size = limit
	_become(seat, "burst")
	known = true
	cues.append("slam")
	knocks.append([seat, &"hurt"])
	say(["碰！", "破掉了！", "太貪心了！"][rng.randi_range(0, 2)], false)


func _judge() -> void:
	stage = "show"
	stage_time = 0.0
	var top := 0.0
	for seat in seats:
		if rows[seat].state == "tied": top = maxf(top, rows[seat].size)
	for seat in seats:
		if rows[seat].state != "tied": continue
		scores[seat] += roundi(rows[seat].size)
		rows[seat].best = top > 0.0 and rows[seat].size >= top - 0.01
	if top > 0.0:
		cues.append("game_score")
	elif seats.all(func(seat: int) -> bool: return rows[seat].state == "burst"): say("大家的氣球都破了！", false)


func _finished() -> bool: return go == GOES - 1 and stage == "show" and stage_time >= SHOW


## Has a size in mind, and gets careful as soon as it has seen one burst.
func _bot(seat: int, _delta: float) -> Array[StringName]:
	var row: Dictionary = rows[seat]
	var plan: Dictionary = _plans[seat]
	if stage != "blow" or stage_time < plan.start: return NOTHING
	var aim: float = plan.aim
	if known: aim = limit - plan.calm
	return ACT if row.state in ["wait", "blow"] and row.size < aim else NOTHING
