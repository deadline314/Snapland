extends "res://game/minigames/party/party_round.gd"
## A race of rubber ducks. Every press is a stroke, and every stroke rocks the boat:
## as fast as it goes, but not so fast that the duck turns over.

const GOAL := 74.0
const STROKE := 1.2
const DRAG := 1.55
const TOP_SPEED := 6.0
const ROCK := 0.155
const CALM := 0.8
const OVER_SECONDS := 1.9
## Everybody who is still out there gets this long once the first one is home.
const AFTER_FIRST := 6.0
const WAVE_SPEED := 30.0
const WAVE_ROCK := 0.3

## seat -> {x: metres, speed, rock: 0..1, state: row, over, home; at: clock of the last
## change; place; strokes; spills}
var rows: Dictionary = {}
var home: Array[int] = []
## The swell that runs against the race, in metres; below zero there is none.
var wave := -1.0
var _wave_at := 0.0
var _first_home := -1.0
var _plans: Dictionary = {}


func _setup() -> void:
	title = "划鴨鴨船"
	hint = "一直按就會往前划，按太快鴨子會翻船。第一個划到終點的人贏。"
	unit = "公尺"
	max_seconds = 50.0
	_wave_at = rng.randf_range(5.0, 7.0)
	for seat in seats:
		rows[seat] = {"x": 0.0, "speed": 0.0, "rock": 0.0, "state": "row", "at": 0.0, "place": 0, "strokes": 0, "spills": 0}
		_plans[seat] = {"dare": rng.randf_range(0.5, 0.9), "next": rng.randf_range(0.0, 0.3)}


func score_text(seat: int) -> String:
	return "第 %d 個到" % rows[seat].place if rows[seat].state == "home" else super(seat)


func _press(seat: int, button: StringName) -> void:
	var row: Dictionary = rows[seat]
	if button != &"act" or row.state != "row": return
	row.speed = minf(row.speed + STROKE, TOP_SPEED)
	row.rock += ROCK
	row.strokes += 1
	cues.append("step_wet")
	if row.rock >= 1.0: _turn_over(seat)


func _turn_over(seat: int) -> void:
	var row: Dictionary = rows[seat]
	row.state = "over"
	row.at = clock
	row.rock = 0.0
	row.speed = 0.0
	row.spills += 1
	cues.append("slam")
	knocks.append([seat, &"hurt"])
	say(["翻船了！", "划太快了！", "掉到水裡了！"][rng.randi_range(0, 2)], false)


func _tick(delta: float) -> void:
	_roll(delta)
	for seat in seats:
		var row: Dictionary = rows[seat]
		if row.state == "over" and clock - row.at >= OVER_SECONDS:
			row.state = "row"
			row.at = clock
		row.speed *= exp(-DRAG * delta)
		row.rock = maxf(0.0, row.rock - CALM * delta)
		if row.state != "row": continue
		row.x += row.speed * delta
		scores[seat] = floori(row.x)
		if row.x >= GOAL: _arrive(seat)


func _arrive(seat: int) -> void:
	var row: Dictionary = rows[seat]
	row.x = GOAL
	row.state = "home"
	row.at = clock
	home.append(seat)
	row.place = home.size()
	scores[seat] = roundi(GOAL) + 10 * (seats.size() - home.size() + 1)
	if _first_home < 0.0: _first_home = play_time
	cues.append("game_score")
	if home.size() == seats.size(): ending = "大家都到了！"
	else: say("第 %d 個到！" % row.place)


## A swell comes in from the finish. It rocks everybody it passes.
func _roll(delta: float) -> void:
	if wave < 0.0:
		if play_time < _wave_at: return
		wave = GOAL + 14.0
		return
	var before := wave
	wave -= WAVE_SPEED * delta
	for seat in seats:
		var row: Dictionary = rows[seat]
		if row.state != "row" or row.x > before or row.x <= wave: continue
		row.rock += WAVE_ROCK
		if row.rock >= 1.0: _turn_over(seat)
	if wave < 0.0: _wave_at = play_time + rng.randf_range(3.5, 5.5)


func _finished() -> bool:
	return home.size() == seats.size() or _first_home >= 0.0 and play_time - _first_home >= AFTER_FIRST


## Strokes in a rhythm of its own, slower once the duck leans as far as it dares.
func _bot(seat: int, delta: float) -> Array[StringName]:
	var row: Dictionary = rows[seat]
	var plan: Dictionary = _plans[seat]
	plan.next -= delta
	if row.state != "row" or held(seat, &"act") or plan.next > 0.0 or row.rock > plan.dare: return NOTHING
	plan.next = rng.randf_range(0.09, 0.2)
	if rng.randf() < 0.06: plan.dare = rng.randf_range(0.5, 0.93)
	return ACT
