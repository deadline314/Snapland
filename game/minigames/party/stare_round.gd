extends "res://game/minigames/party/party_round.gd"
## The photographer takes his time. Hold to keep your eyes wide open, let go to rest
## them: eyes that stay open too long run over, and only open eyes count at the flash.

const SHOTS := 7
const SHOW := 1.7
const DRY_SECONDS := 1.9
const REST_SECONDS := 0.75
const CRY_SECONDS := 1.5
## From "ready?" to the flash. Longer than anybody can stare.
const TEASE := Vector2(0.45, 3.4)
const CALLS := ["要拍囉……", "看這邊……", "不要動喔……", "準備好……", "再等一下……"]

var shot := 0
## wait, tease, show
var stage := "wait"
var stage_time := 0.0
var call_out := ""
var _until := 0.0
## seat -> {open, dry: 0..1, open_for: seconds, cry: seconds left}
var rows: Dictionary = {}
## Each picture: {faces: seat -> open, rest, cry; best: seat or -1}.
var pictures: Array[Dictionary] = []
var _plans: Dictionary = {}


func _setup() -> void:
	title = "瞪大眼睛"
	hint = "按住就會瞪大眼睛，放開可以休息一下。閃光燈亮的時候，眼睛要張開才有分數。"
	unit = "分"
	ending = "全部拍完了！"
	for seat in seats: rows[seat] = {"open": false, "dry": 0.0, "open_for": 0.0, "cry": 0.0}
	_aim()


func _aim() -> void:
	stage = "wait"
	stage_time = 0.0
	_until = rng.randf_range(0.5, 1.1)
	for seat in seats: _plans[seat] = {"late": rng.randf_range(0.12, 0.45), "most": rng.randf_range(0.6, 1.02), "rest": 0.0}


func face(seat: int) -> String: return "cry" if rows[seat].cry > 0.0 else "open" if rows[seat].open else "rest"


func _tick(delta: float) -> void:
	stage_time += delta
	if stage == "show":
		if stage_time >= SHOW and shot < SHOTS - 1:
			shot += 1
			_aim()
		return
	for seat in seats: _eyes(seat, delta)
	if stage_time < _until: return
	if stage == "wait":
		stage = "tease"
		stage_time = 0.0
		_until = rng.randf_range(TEASE.x, TEASE.y)
		call_out = CALLS[rng.randi_range(0, CALLS.size() - 1)]
		cues.append("charge_ready")
	else: _take()


func _eyes(seat: int, delta: float) -> void:
	var row: Dictionary = rows[seat]
	if row.cry > 0.0:
		row.cry = maxf(0.0, row.cry - delta)
		row.dry = row.cry / CRY_SECONDS
		return
	row.open = held(seat, &"act")
	row.open_for = row.open_for + delta if row.open else 0.0
	row.dry = clampf(row.dry + (delta / DRY_SECONDS if row.open else -delta / REST_SECONDS), 0.0, 1.0)
	if row.dry < 1.0: return
	row.cry = CRY_SECONDS
	row.open = false
	row.open_for = 0.0
	cues.append("player_hurt")
	knocks.append([seat, &"hurt"])
	say(["眼睛好酸！", "忍不住了！", "眼淚流出來了！"][rng.randi_range(0, 2)], false)


## One point for open eyes, and one more for whoever has kept them open the longest.
func _take() -> void:
	stage = "show"
	stage_time = 0.0
	cues.append("photo_snap")
	var picture := {"faces": {}, "best": -1}
	var longest := 0.0
	for seat in seats:
		knocks.append([seat, &"shutter"])
		picture.faces[seat] = face(seat)
		if not rows[seat].open: continue
		scores[seat] += 1
		if rows[seat].open_for > longest:
			longest = rows[seat].open_for
			picture.best = seat
	if picture.best >= 0:
		scores[picture.best] += 1
		cues.append("game_score")
	else: say("大家都閉眼睛了！", false)
	pictures.append(picture)


func _finished() -> bool: return shot == SHOTS - 1 and stage == "show" and stage_time >= SHOW


## Opens up when the photographer calls, and rests for a moment before it hurts.
func _bot(seat: int, delta: float) -> Array[StringName]:
	var plan: Dictionary = _plans[seat]
	if stage != "tease" or stage_time < plan.late or rows[seat].cry > 0.0: return NOTHING
	plan.rest -= delta
	if plan.rest > 0.0: return NOTHING
	if rows[seat].dry >= plan.most:
		plan.rest = rng.randf_range(0.2, 0.5)
		plan.most = rng.randf_range(0.6, 1.02)
		return NOTHING
	return ACT
