extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/shadow_cross_view.gd")
const START := 348.0
## What being squashed after switching costs, so switching at random never pays. The first one in a round is free.
const MISS_COST := 20
## Switches since the last gate: one is enough, more only pays for the way through.
var _presses := 0
var shade := false
var distance := 0.0
var gates: Array[Dictionary] = []
var _index := 0
var _last := false
var _switched := -5.0


func _init() -> void:
	verb = "變成影子穿欄杆，變成實體踩踏板"
	hint = [["空白鍵", "切換"]]
	round_seconds = 38.0
	thresholds = [132, 198, 264]
	verdicts = [
		"你的影子被當成地毯捲走了。",
		"第一道有過，警衛翻了個身。",
		"踏板都有踩到，沒有發出聲音。",
		"影子先到你才到，沒有人發現。",
	]
	variants = [{"id":"fence", "label":"欄杆會連著來", "bars":true}, {"id":"step", "label":"踏板會連著來", "bars":false}]
	view_script = View


func _start() -> void:
	distance = 0
	_index = 0
	_last = false
	_resume_play()


func _resume_play() -> void:
	_presses = 0
	_switched = -5
	gates.clear()
	_queue(536)
	# Preserve the opening demonstration. After a fall, stage the new
	# approach in the opposite form, with the full cue distance. A released
	# button must never score a chain of free platforms on later restarts.
	shade = false if misses == 0 else not gates[0].bars
	_fill()


func _queue(gap: float) -> void:
	_index += 1
	if _index <= 2:
		_last = variant.bars
	elif heat() > 0.56 or _index % 3 == 0 or rng.randf() < 0.58:
		_last = not _last
	gates.append({"gap":gap, "bars":_last, "zone":(_index - 1) % 10})


func _fill() -> void:
	while float(gates.back().gap) < 1070.0:
		var space := rng.randf_range(427, 513) - heat() * 158
		_queue(float(gates.back().gap) + window(space))


func _warm_up(delta: float) -> void:
	distance += delta * 194
	gates[0].gap = 536 - distance
	shade = clock >= 1.0 and gates[0].bars


func _push(button: StringName) -> void:
	if button == &"action":
		shade = not shade
		_presses += 1
		_switched = clock
		sound(60 if shade else 72)


func _advance(delta: float) -> void:
	var travel := delta * pace(275 + 221 * heat())
	distance += travel
	for gate in gates:
		gate.gap -= travel
	if gates[0].gap <= 0.0:
		if gates[0].bars != shade:
			stumble(_fine("被壓扁了！") if _presses > 0 else "被壓扁了！", 1.92)
			return
		gates.pop_front()
		if _presses > 1:
			say("按太多下了，沒有分數。", false)
			sound(63)
		else:
			reward(11, "", 75 if shade else 71)
		_presses = 0
	_fill()


func _picture(into: Dictionary) -> void:
	into.gates = gates
	into.shade = shade
	into.travel = distance
	into.switched = _switched
	into.start = START


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
