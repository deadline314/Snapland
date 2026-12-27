extends RefCounted
## One party game without its picture. People and the computer both only press
## buttons: `command` is the single way in, and the computer's own hands go through
## it too, so it can never give itself points. A game fills in the hooks at the end.

const READY := 3.0
const CLOSING := 1.6
const MAX_STEP := 1.0 / 30.0
const ACT: Array[StringName] = [&"act"]
const NOTHING: Array[StringName] = []

var title := ""
## One line: what to do, then what happens.
var hint := ""
var unit := ""
var max_seconds := 60.0

var seats: Array[int] = []
## ready, play, closing, over
var phase := "ready"
## Since the round was opened, in its phase, and since "go".
var clock := 0.0
var phase_time := 0.0
var play_time := 0.0
var scores: Dictionary = {}
## Seats that pressed anything since "go"; a game that could reward standing still asks.
var touched: Dictionary = {}
## Sounds to play and words to show, taken by the host.
var cues: Array[String] = []
## What a seat should feel in its own pad: [seat, kind of shake].
var knocks: Array[Array] = []
## The music holds its breath while this is on.
var quiet := false
## What stands across the picture once it is over.
var ending := "時間到！"
var word := {"text": "", "good": true, "at": -9.0}
var rng := RandomNumberGenerator.new()

var _held: Dictionary = {}
var _bots: Dictionary = {}


func begin(players: Array[int], seed_value: int) -> void:
	seats = players.duplicate()
	rng.seed = seed_value
	for seat in seats:
		scores[seat] = 0
		_held[seat] = {}
	_setup()


## The computer takes this seat, or gives it back; either way the hands start empty.
func set_bot(seat: int, on: bool) -> void:
	if not _held.has(seat) or _bots.has(seat) == on: return
	release_all(seat)
	if on: _bots[seat] = true
	else: _bots.erase(seat)


func is_bot(seat: int) -> bool: return _bots.has(seat)


func held(seat: int, button: StringName) -> bool: return _held.get(seat, {}).has(button)


func release_all(seat: int) -> void:
	for button: StringName in _held.get(seat, {}).keys(): command(seat, button, false)


func command(seat: int, button: StringName, pressed: bool) -> void:
	if not _held.has(seat) or _held[seat].has(button) == pressed: return
	if pressed: _held[seat][button] = true
	else: _held[seat].erase(button)
	if phase != "play": return
	touched[seat] = true
	if pressed: _press(seat, button)
	else: _release(seat, button)


func step(delta: float) -> void:
	var left := minf(delta, 0.5)
	while left > 0.0 and phase != "over":
		_advance(minf(left, MAX_STEP))
		left -= MAX_STEP


func _advance(delta: float) -> void:
	clock += delta
	phase_time += delta
	match phase:
		"ready":
			if phase_time >= READY: _enter("play")
		"play":
			play_time += delta
			for seat: int in _bots.keys(): _move_bot(seat, delta)
			_tick(delta)
			if phase == "play" and (play_time >= max_seconds or _finished()):
				for seat in seats: _held[seat].clear()
				_enter("closing")
		"closing":
			_settle(delta)
			if phase_time >= CLOSING: _enter("over")


func _enter(next: String) -> void:
	phase = next
	phase_time = 0.0
	if next == "play":
		cues.append("wave_start")
		_go()


func _move_bot(seat: int, delta: float) -> void:
	var want := _bot(seat, delta)
	for button: StringName in _held[seat].keys():
		if button not in want: command(seat, button, false)
	for button: StringName in want: command(seat, button, true)


func say(text: String, good := true) -> void:
	word = {"text": text, "good": good, "at": clock}


func take_knocks() -> Array[Array]:
	var out := knocks.duplicate()
	knocks.clear()
	return out


func take_cues() -> Array[String]:
	var out := cues.duplicate()
	cues.clear()
	return out


func score_text(seat: int) -> String:
	return "%d %s" % [scores.get(seat, 0), unit]


# --- What a game fills in ----------------------------------------------------------

func _setup() -> void: pass
func _go() -> void: pass
func _tick(_delta: float) -> void: pass
func _settle(_delta: float) -> void: pass
func _finished() -> bool: return false
func _press(_seat: int, _button: StringName) -> void: pass
func _release(_seat: int, _button: StringName) -> void: pass
## The buttons the computer wants to hold right now. It may only look at what the
## players can see on the screen.
func _bot(_seat: int, _delta: float) -> Array[StringName]: return NOTHING
