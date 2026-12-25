extends "res://game/minigames/party/party_round.gd"
## Statues, with a film director. Hold to run while he hides behind the clapper;
## anybody still moving when he looks gets a pie in the face and slides back.

const GOAL := 100.0
const TOP_SPEED := 12.0
const PICK_UP := 26.0
const SLOW_DOWN := 34.0
const MOVING := 1.2
const GRACE := 0.1
const THROWN_BACK := 38.0
const PIE_SECONDS := 0.32
const DOWN_SECONDS := 1.5

## hide, warn, look
var stage := "hide"
var stage_time := 0.0
var _until := 2.0
var _fake := false
var looks := 0
## seat -> {x, speed, state: run, pie, down, home; at; from; order; caught}
var rows: Dictionary = {}
## Pictures of everybody who was caught: {seat, at}.
var bloopers: Array[Dictionary] = []
var home := 0
var _nerves: Dictionary = {}


func _setup() -> void:
	title = "導演喊卡"
	hint = "按住按鍵往前跑，導演要看過來的時候就放開。被看到還在動，就會被砸派。"
	unit = "公尺"
	max_seconds = 44.0
	for seat in seats:
		rows[seat] = {"x": 0.0, "speed": 0.0, "state": "run", "at": 0.0, "from": 0.0, "order": -1, "caught": 0}
		_nerves[seat] = {"wait": 0.3, "slow": 0.2}


func _go() -> void: _turn("hide")


func running(seat: int) -> bool:
	return held(seat, &"act") or held(seat, &"right")


func _turn(next: String) -> void:
	stage = next
	stage_time = 0.0
	match next:
		"hide":
			_until = rng.randf_range(1.1, 2.9) if looks > 0 else 2.0
			for seat in seats: _nerves[seat].wait = rng.randf_range(0.12, 0.5)
		"warn":
			_fake = looks > 0 and rng.randf() < 0.28
			_until = maxf(0.5, 0.78 - looks * 0.03)
			cues.append("ui_open")
			for seat in seats: _nerves[seat].slow = rng.randf_range(0.05, 0.3) if rng.randf() > 0.2 else rng.randf_range(0.4, 0.75)
		"look":
			looks += 1
			_until = rng.randf_range(0.9, 1.6)
			cues.append("enemy_telegraph")


func _tick(delta: float) -> void:
	stage_time += delta
	for seat in seats: _move(seat, delta)
	if stage == "look" and stage_time >= GRACE:
		for seat in seats:
			if rows[seat].state == "run" and rows[seat].speed > MOVING: _catch(seat)
	if stage_time < _until: return
	match stage:
		"hide": _turn("warn")
		"warn": _turn("hide" if _fake else "look")
		"look": _turn("hide")


func _move(seat: int, delta: float) -> void:
	var row: Dictionary = rows[seat]
	match row.state:
		"run":
			var push := running(seat)
			row.speed = move_toward(row.speed, TOP_SPEED if push else 0.0, (PICK_UP if push else SLOW_DOWN) * delta)
			row.x += row.speed * delta
			if row.x >= GOAL: _arrive(seat)
			else: scores[seat] = roundi(row.x)
		"pie":
			if clock - row.at >= PIE_SECONDS:
				row.state = "down"
				row.at = clock
				row.from = row.x
				cues.append("hit_heavy")
		"down":
			var part := clampf((clock - row.at) / 0.6, 0.0, 1.0)
			row.x = lerpf(row.from, maxf(0.0, row.from - THROWN_BACK), 1.0 - (1.0 - part) * (1.0 - part))
			scores[seat] = roundi(row.x)
			if clock - row.at >= DOWN_SECONDS: row.state = "run"


func _catch(seat: int) -> void:
	var row: Dictionary = rows[seat]
	row.state = "pie"
	row.speed = 0.0
	row.at = clock
	row.caught += 1
	bloopers.append({"seat": seat, "at": clock})
	cues.append("photo_snap")
	knocks.append([seat, &"hurt"])
	say(["卡！你在動！", "卡！抓到了！", "卡！重來！"][rng.randi_range(0, 2)], false)


func _arrive(seat: int) -> void:
	var row: Dictionary = rows[seat]
	row.x = GOAL
	row.speed = 0.0
	row.state = "home"
	row.at = clock
	row.order = home
	# Everybody who got there beats everybody who did not, the earlier the better.
	scores[seat] = 200 - home
	home += 1
	cues.append("quest_complete" if home == 1 else "game_score")
	say("第 %d 個跑到！" % home)


## One left on the road does not have to walk home alone.
func _finished() -> bool: return home >= maxi(1, seats.size() - 1)


func score_text(seat: int) -> String:
	return "第 %d 個到" % (rows[seat].order + 1) if rows[seat].order >= 0 else "%d 公尺" % scores[seat]


func _bot(seat: int, _delta: float) -> Array[StringName]:
	if rows[seat].state != "run": return NOTHING
	match stage:
		"hide": return ACT if stage_time > _nerves[seat].wait else NOTHING
		"warn": return ACT if stage_time < _nerves[seat].slow else NOTHING
	return NOTHING
