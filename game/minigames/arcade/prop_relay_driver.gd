extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/prop_relay_view.gd")
const HAND := 474.0
const GAP := 174.0
## What a wrong press costs, so pressing at random never pays. The first one in a round is free.
const MISS_COST := 12
var sequence := [0, 1, 2, 0, 1, 2]
var belt := 0.0
var wanted := 0
var flying := 0.0
var thrown := -1
var from_x := 0.0
var revised_at := -99.0
var _change := 0.0
var _requests := 0


func _init() -> void:
	verb = "對的道具到手邊了，就丟給演員"
	hint = [["空白鍵", "丟道具"]]
	round_seconds = 40.0
	thresholds = [40, 120, 205]
	verdicts = [
		"她手上拿著一條魚，還是繼續演。",
		"有遞到，她等了兩次。",
		"她每次伸手，都有拿到東西。",
		"她開始看著你，沒有在看鏡頭。",
	]
	variants = [{"id":"encore", "label":"臨時加戲", "period":3}, {"id":"reverse", "label":"輸送帶會倒轉", "period":4}]
	view_script = View


func _start() -> void:
	_requests = 0
	revised_at = -99
	belt = -34
	sequence = [0, 1, 2, 0, 1, 2]
	if rng.randi_range(0,1):
		sequence = [2, 0, 1, 2, 0, 1]
	wanted = -1
	_resume_play()


func _resume_play() -> void:
	_requests += 1
	flying = 0
	thrown = -1
	wanted = (wanted + rng.randi_range(1, 2)) % 3
	_change = rng.randf_range(0.55, 0.85) if _requests % int(variant.period) == 0 else 0.0


func closest() -> int:
	return posmod(roundi((HAND - belt) / GAP), sequence.size())


func position_of(index: int) -> float:
	return fposmod(belt + index * GAP + 95, GAP * sequence.size()) - 95


func margin() -> float:
	return minf(0.48 * GAP, window(72.0 - 22.0 * heat()))


func _warm_up(_delta: float) -> void:
	wanted = sequence[1]
	belt = lerpf(-34, HAND - GAP, smoothstep(0.0, 1.54, clock))
	if clock > 1.54:
		from_x = HAND
		thrown = 1
		flying = minf(0.6, clock - 1.54)


func _advance(delta: float) -> void:
	var direction := -1 if variant.id == "reverse" else 1
	belt = fposmod(belt + delta * direction * pace(254 + 173 * heat()), sequence.size() * GAP)
	if flying > 0:
		flying += delta
		if flying >= 0.61:
			_resume_play()
	elif _change > 0:
		_change -= delta
		if _change <= 0:
			wanted = (wanted + rng.randi_range(1, 2)) % 3
			revised_at = clock
			sound(67)


func _push(button: StringName) -> void:
	if button != &"action" or flying > 0:
		return
	var i := closest()
	from_x = position_of(i)
	if absf(from_x - HAND) <= margin() and sequence[i] == wanted:
		thrown = i
		flying = 0.001
		reward(12, "接住！", 73 + wanted * 4)
	else:
		stumble(_fine("怎麼會有魚！"), 1.45)


func _picture(into: Dictionary) -> void:
	into.items = sequence
	into.belt = belt
	into.wanted = wanted
	into.from_x = from_x
	into.flying = flying
	into.thrown = thrown
	into.hand = HAND
	into.margin = margin()
	into.revised_at = revised_at
	into.choice = closest()
	into.positions = PackedFloat32Array()
	for i in sequence.size():
		into.positions.append(position_of(i))


func _fine(word: String) -> String:
	if misses == 0:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
