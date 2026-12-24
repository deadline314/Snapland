extends RefCounted
## The group photograph after the three games: four pictures in which everybody
## picks a pose and fights for the front, then the winner puts one stamp on
## somebody else's face, on all four of them. Rules only; people and the computer
## press the same buttons here as in the games.

const Fun = preload("res://game/photo/booth_fun.gd")

const SHOTS := 4
const SHOT_SECONDS := 3.0
## A picture stays up this long before the next count.
const LOOK_SECONDS := 0.8
const CHOOSE_SECONDS := 14.0
const SLAM_SECONDS := 0.34
const AFTER_SLAMS := 1.3
## [name, arms, face]
const POSES := [["站好", &"idle", "plain"], ["舉手", &"up", "plain"], ["吐舌頭", &"idle", "tongue"], ["嚇一跳", &"up", "shocked"], ["指左邊", &"left", "plain"], ["指右邊", &"right", "tongue"], ["捏鼻子", &"nose", "plain"], ["大哭", &"idle", "sorry"]]
const CLOTHS := ["welcome", "candy", "circus", "harbor", "toy", "sky", "garden", "nightmarket"]
## Stamps that look good on somebody's face: clown, devil, cat, lips, doughnut, bones, mask, sunglasses.
const PRANKS := [39, 63, 5, 14, 30, 21, 41, 4]

var seats: Array[int] = []
## Stamps are given out in this order; more than one after a tie.
var winners: Array[int] = []
## shoot, choose, slam, done
var phase := "shoot"
var time := 0.0
var poses: Dictionary = {}
## Who stands where, front first.
var front: Array[int] = []
## {backdrop, people: [{seat, pose}] front first, extra}
var shots: Array[Dictionary] = []
var cloths: Array[String] = []
var stamper := 0
var victim := -1
var prank := 0
## {by, on, stamp}
var pranks: Array[Dictionary] = []
var cues: Array[String] = []

var _bots: Dictionary = {}
var _next: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _extra := ""


func begin(players: Array[int], best: Array[int], seed_value: int) -> void:
	seats = players.duplicate()
	winners = best.duplicate()
	_rng.seed = seed_value
	front = seats.duplicate()
	front.reverse()
	for seat in seats:
		poses[seat] = _rng.randi_range(0, POSES.size() - 1)
		_next[seat] = _rng.randf_range(0.4, 1.2)
	var bag := CLOTHS.duplicate()
	for index in SHOTS: cloths.append(bag.pop_at(_rng.randi_range(0, bag.size() - 1)))
	var guests: Array = Fun.table().get("extras", {}).keys()
	if not guests.is_empty(): _extra = str(guests[_rng.randi_range(0, guests.size() - 1)])


func set_bot(seat: int, on: bool) -> void:
	if on: _bots[seat] = true
	else: _bots.erase(seat)


func looking() -> bool: return phase == "shoot" and not shots.is_empty() and time < LOOK_SECONDS


## Seconds until the flash, or 0 while the last picture is still up.
func left() -> float: return 0.0 if looking() or finished_shooting() else SHOT_SECONDS + (LOOK_SECONDS if not shots.is_empty() else 0.0) - time


func preview() -> Dictionary:
	if looking(): return shots[-1]
	return {"backdrop": cloths[mini(shots.size(), SHOTS - 1)], "people": _people(), "extra": ""}


func _people() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for seat in front: out.append({"seat": seat, "pose": poses[seat]})
	return out


func command(seat: int, button: StringName, pressed: bool) -> void:
	if not pressed or not seats.has(seat): return
	var turn := int(button == &"right") - int(button == &"left")
	match phase:
		"shoot":
			if finished_shooting(): return
			if turn != 0:
				poses[seat] = posmod(poses[seat] + turn, POSES.size())
				cues.append("ui_move")
			elif button == &"act" and front[0] != seat:
				front.erase(seat)
				front.push_front(seat)
				cues.append("dodge")
		"choose":
			if seat != boss(): return
			if turn != 0: _aim(turn)
			elif button in [&"up", &"down"]:
				prank = posmod(prank + (1 if button == &"down" else -1), PRANKS.size())
				cues.append("ui_move")
			elif button == &"act" and time > 0.3: _slam()


## Whose turn it is with the stamp; the last one's once everybody had theirs.
func boss() -> int: return winners[mini(stamper, winners.size() - 1)]


func others() -> Array[int]:
	var holder := boss()
	return seats.filter(func(seat: int) -> bool: return seat != holder)


func _aim(by: int) -> void:
	var here := others()
	victim = here[posmod(here.find(victim) + by, here.size())]
	cues.append("ui_move")


func step(delta: float) -> void:
	time += delta
	match phase:
		"shoot":
			if finished_shooting():
				if not looking(): _to_stamps()
				return
			for seat: int in _bots: _fidget(seat, delta)
			if left() <= 0.0 and not looking(): _snap()
		"choose":
			var bot := _bots.has(boss())
			if bot and time > 1.2 and fposmod(time, 0.5) < delta: _aim(1)
			if time > (3.2 if bot else CHOOSE_SECONDS): _slam()
		"slam":
			var hits := mini(SHOTS, int(time / SLAM_SECONDS) + 1)
			if hits > int(maxf(0.0, time - delta) / SLAM_SECONDS) + 1 and time - delta < SLAM_SECONDS * (SHOTS - 1): cues.append("slam")
			if time < SLAM_SECONDS * SHOTS + AFTER_SLAMS: return
			stamper += 1
			if stamper < winners.size(): _choose()
			else: _enter("done")


## How many of the four faces the last stamp has already hit, and how far down the
## next one is, 0 to 1.
func slams() -> Array:
	if phase != "slam": return [SHOTS, 1.0]
	return [mini(SHOTS, int(time / SLAM_SECONDS)), fposmod(time, SLAM_SECONDS) / SLAM_SECONDS]


func _fidget(seat: int, delta: float) -> void:
	_next[seat] -= delta
	if _next[seat] > 0.0: return
	_next[seat] = _rng.randf_range(0.5, 1.5)
	command(seat, &"act" if _rng.randf() < 0.4 else &"right", true)


func _snap() -> void:
	shots.append({"backdrop": cloths[shots.size()], "people": _people(), "extra": _extra if shots.size() == SHOTS - 1 else ""})
	time = 0.0
	cues.append("photo_snap")


func finished_shooting() -> bool: return shots.size() == SHOTS


func _enter(next: String) -> void:
	phase = next
	time = 0.0


## After the last picture had its moment.
func _to_stamps() -> void:
	if winners.is_empty() or seats.size() < 2: _enter("done")
	else: _choose()


func _choose() -> void:
	_enter("choose")
	victim = others()[0]
	prank = _rng.randi_range(0, PRANKS.size() - 1)
	cues.append("ui_unlock")


func _slam() -> void:
	pranks.append({"by": boss(), "on": victim, "stamp": PRANKS[prank]})
	_enter("slam")
	cues.append("slam")


func take_cues() -> Array[String]:
	var out := cues.duplicate()
	cues.clear()
	return out
