extends RefCounted
## The 311 confirmations of the night of the outage, pressed by the player. The
## first few are one press for one name. After that a key that is held down goes on
## by itself, faster and faster, and stops the moment it is let go. There is nothing
## to win here and nothing that hurries anybody: it only counts how many are out.
const TOTAL := 311
const SINGLES := 6
## With reduced motion three presses put them all out.
const CALM_PRESSES := 3
## How long a key is held before it goes on by itself.
const LEAN := 0.35
## Names a second when it starts to run, and how much faster it gets every second:
## held from the sixth press on, all of them take about ten seconds.
const PACE := 5.0
const GAIN := 5.2
## What is left of that speed when the key is taken up again.
const MOMENTUM := 0.35
const LONGEST_STEP := 0.1

var out := 0
var presses := 0
var held := false
var calm := false
var _leaned := 0.0
var _run := 0.0
var _owed := 0.0


func done() -> bool:
	return out >= TOTAL


## Holding the key works by now.
func runs() -> bool:
	return not calm and presses >= SINGLES


## The key goes down. How many names went out with it: one, a third of them all with
## reduced motion, none once everybody is out.
func press() -> int:
	held = true
	_leaned = 0.0
	_owed = 0.0
	if done(): return 0
	presses += 1
	var before := out
	out = mini(TOTAL, ceili(float(TOTAL) * presses / CALM_PRESSES)) if calm else out + 1
	return out - before


func let_go() -> void:
	held = false
	_run *= MOMENTUM


## Time with the key held. How many names went out by themselves.
func advance(delta: float) -> int:
	if not held or not runs() or done() or not is_finite(delta) or delta <= 0.0: return 0
	var step := minf(delta, LONGEST_STEP)
	if _leaned < LEAN:
		_leaned += step
		return 0
	_run += step
	_owed += (PACE + GAIN * _run) * step
	var gone := mini(int(_owed), TOTAL - out)
	_owed -= gone
	out += gone
	return gone
