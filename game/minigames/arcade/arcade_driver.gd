extends RefCounted
## Shared flow for one-verb arcade minigames
## (principles: design/00-principles/simple-fun-minigames.md).
##
## A game extends this script as `game/minigames/arcade/<mode>_driver.gd`, fills
## in the declarations inside `_init()` and implements the hooks at the bottom.
## The base owns the ready-set-go, the round clock, the single score, the medal
## lines, the seeded variant, the closing beat and the result mapping:
## bronze or better succeeds and earns the ordinary sticker; gold without assist
## also earns the devil sticker. Assist only widens timing.
##
## Every round is a strip of FRAMES pictures (design/08-photo-park/one-strip.md).
## With `endless` the round has no end: each STRIP_SECONDS a picture is due and the
## score has to have grown enough for it, or a roll of film goes to waste. The last
## roll ends the run. Games need no code for either.

const READY_SECONDS := 2.4
const CLOSING_SECONDS := 1.6
const MAX_ROUND_SECONDS := 60.0
const FRAMES := 4
const STRIP_SECONDS := 12.0
const STRIP_FILMS := 3
## Pictures an open-ended run is rewarded for.
const STRIP_GOALS: Array[int] = [5, 9, 14]
## What a picture asks for, as a share of what a bronze round scores in that time:
## the first one, and how much more each next one wants.
const STRIP_FIRST := 0.45
const STRIP_MORE := 0.085
const ENDLESS_SECONDS := 36000.0
const STRIP_VERDICTS: Array[String] = ["底片都用完了，不過你還會再來吧。", "五格都有拍成，後面排隊的人開始鼓掌了。", "老闆說這條拍貼太長了，機器裝不下。", "你拍到連機器都累了，它想請你休息一下。"]
const ASSIST_WINDOW := 1.5
const AXIS_PRESS := 0.55
const AXIS_RELEASE := 0.35
const KEYS := {
	KEY_UP: &"up", KEY_W: &"up", KEY_DOWN: &"down", KEY_S: &"down",
	KEY_LEFT: &"left", KEY_A: &"left", KEY_RIGHT: &"right", KEY_D: &"right",
	KEY_SPACE: &"action", KEY_ENTER: &"action", KEY_KP_ENTER: &"action", KEY_E: &"action", KEY_Z: &"action",
	KEY_X: &"second", KEY_Q: &"second", KEY_SHIFT: &"second",
}
const PAD := {
	JOY_BUTTON_DPAD_UP: &"up", JOY_BUTTON_DPAD_DOWN: &"down", JOY_BUTTON_DPAD_LEFT: &"left", JOY_BUTTON_DPAD_RIGHT: &"right",
	JOY_BUTTON_A: &"action", JOY_BUTTON_X: &"second", JOY_BUTTON_Y: &"second",
}
const AXES := {JOY_AXIS_LEFT_X: [&"left", &"right"], JOY_AXIS_LEFT_Y: [&"up", &"down"]}

# --- Declared by each game in _init() ---------------------------------------
## One line telling the player what to do, shown with the countdown.
var verb := ""
## Control hint as [key label, meaning] pairs, e.g. [["空白鍵", "停輪"]].
var hint: Array = []
var round_seconds := 45.0
## Bronze, silver and gold score lines, visible from the first frame.
var thresholds: Array[int] = [1, 2, 3]
## One funny line per medal: none, bronze, silver, gold.
var verdicts: Array[String] = ["", "", "", ""]
## At least two parameter sets ({"id", "label", ...}); one is picked per round.
var variants: Array[Dictionary] = [{"id": "standard", "label": "標準"}]
var score_label := "得分"
## Control script extending arcade_view.gd (preload it as a constant so it
## stays loaded with the driver); null keeps the game headless.
var view_script: Script

# --- Round state the hooks may read -----------------------------------------
var rng := RandomNumberGenerator.new()
## Tests and capture probes pin this before reset(); negative means random.
var round_seed := -1
## Set before reset() to shorten the round; the medal lines shrink with it.
## The arcade marathon plays every game at half length this way.
var round_scale := 1.0
var assisted := false
## Set before reset() for a run without an end.
var endless := false
var films := STRIP_FILMS
## Pictures of the open-ended run that came out.
var strip_kept := 0
## Which picture is being taken, from 0.
var strip_frame := 0
## Whether the last picture came out.
var frame_good := true
## The score the running picture needs.
var frame_goal := 0
var _frame_from := 0
var _bronze := 1
## Only a control that belongs to this game can arm passive scoring. Empty
## means every mapped input is valid (e.g. a game with multiple verbs).
## Apply the same filter during the demo so held keys cannot bypass it.
const HORIZONTAL_INPUT := [&"left", &"right"]
const STEER_INPUT := [&"left", &"right", &"up", &"down"]
var participation_buttons: Array = []
var touched := false
var variant: Dictionary = {}
var score := 0
var mistakes := 0
## Driver clock when this round's funny fail beat first played; negative until then.
var fail_at := -99.0
## "ready" (countdown) -> "play" -> "closing" (time is up) -> "done".
var stage := "ready"
## Seconds of actual play, 0..round_seconds.
var play_time := 0.0
## Seconds since reset, across every stage; the view animates from this alone.
## (The session's "elapsed" stops at time up, so result photos show play.)
var clock := 0.0

var _declared_seconds := -1.0
var _declared_lines: Array[int] = []
var _stage_time := 0.0
var _state: Dictionary = {}
var _held: Dictionary[String, StringName] = {}
var _notes: Array[int] = []
var _cues: Array[Array] = []
var _view: Control
var _word := ""
var _word_good := true
var _word_at := -99.0


func reset(assisted_mode: bool, _clock: String) -> void:
	clear_input()
	assisted = assisted_mode
	if round_seed >= 0:
		rng.seed = round_seed
	else:
		rng.randomize()
	if _declared_seconds < 0.0:
		_declared_seconds = round_seconds
		_declared_lines = thresholds.duplicate()
	var scale := clampf(round_scale, 0.1, 1.0)
	round_seconds = clampf(_declared_seconds * scale, 1.0, MAX_ROUND_SECONDS)
	for tier in _declared_lines.size():
		thresholds[tier] = maxi(1, ceili(_declared_lines[tier] * scale))
	if endless:
		round_seconds = ENDLESS_SECONDS
		thresholds.assign(_declared_lines)
	_bronze = thresholds[0]
	films = STRIP_FILMS
	strip_kept = 0
	strip_frame = 0
	frame_good = true
	_frame_from = 0
	frame_goal = _picture_price(0)
	variant = variants[rng.randi() % variants.size()]
	score = 0
	mistakes = 0
	fail_at = -99.0
	touched = false
	stage = "ready"
	play_time = 0.0
	clock = 0.0
	_stage_time = 0.0
	_word = ""
	_word_at = -99.0
	_notes.clear()
	_cues.clear()
	_begin_round(variant)
	_refresh()


func create_view() -> Control:
	if view_script == null or DisplayServer.get_name() == "headless":
		return null
	if not is_instance_valid(_view):
		_view = view_script.new()
		_view.present(_state, false)
	return _view


func handle_input(event: InputEvent, _point: Vector2) -> bool:
	if event is InputEventKey:
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if not KEYS.has(code):
			return false
		if not event.echo:
			_route(KEYS[code], event.pressed and not event.is_canceled(), "key:%d" % code)
	elif event is InputEventJoypadButton:
		if not PAD.has(event.button_index):
			return false
		_route(PAD[event.button_index], event.pressed, "pad:%d:%d" % [event.device, event.button_index])
	elif event is InputEventJoypadMotion:
		if not AXES.has(event.axis):
			return false
		for side in 2:
			var push: float = event.axis_value * (1.0 if side == 1 else -1.0)
			var source := "axis:%d:%d:%d" % [event.device, event.axis, side]
			if push >= AXIS_PRESS:
				_route(AXES[event.axis][side], true, source)
			elif push <= AXIS_RELEASE:
				_route(AXES[event.axis][side], false, source)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# A click or tap anywhere is the main button.
		_route(&"action", event.pressed, "pointer")
	else:
		return false
	_refresh()
	return true


func clear_input() -> void:
	var playing := stage == "play"
	for source: String in _held.keys():
		var button: StringName = _held[source]
		_held.erase(source)
		if playing:
			_release(button)


func step(delta: float) -> Dictionary:
	if stage == "done" or not is_finite(delta) or delta <= 0.0:
		return _state
	clock += delta
	match stage:
		"ready":
			_stage_time += delta
			_warm_up(delta)
			if _stage_time >= READY_SECONDS:
				_enter("play")
				_go()
		"play":
			var slice := minf(delta, round_seconds - play_time)
			play_time += slice
			_tick(slice)
			if endless: _turn_strip()
			elif stage == "play": strip_frame = clampi(int(play_time / round_seconds * FRAMES), 0, FRAMES - 1)
			if stage == "play" and (play_time >= round_seconds or endless and films <= 0):
				clear_input()
				_enter("closing")
				_round_over()
		"closing":
			_stage_time += delta
			if _stage_time >= CLOSING_SECONDS:
				_enter("done")
	_refresh()
	return _state


## A picture of the open-ended run is due.
func _turn_strip() -> void:
	if play_time < (strip_frame + 1) * STRIP_SECONDS: return
	frame_good = score >= frame_goal
	if frame_good: strip_kept += 1
	else: films -= 1
	# Points beyond the goal count for the next picture; a miss starts afresh.
	_frame_from = mini(frame_goal, score)
	strip_frame += 1
	frame_goal = _frame_from + _picture_price(strip_frame)
	say("第 %d 格拍成了" % strip_frame if frame_good else "這一格沒拍成", frame_good)


func _picture_price(index: int) -> int:
	return price_of(index, _bronze, _declared_seconds)


## What picture `index` costs in a game that asks `line` points of `seconds` seconds.
static func price_of(index: int, line: float, seconds: float) -> int:
	return maxi(1, ceili(line * STRIP_SECONDS / maxf(1.0, seconds) * (STRIP_FIRST + STRIP_MORE * index)))


static func strip_medal(kept: int) -> int:
	return STRIP_GOALS.filter(func(goal: int) -> bool: return kept >= goal).size()


func snapshot() -> Dictionary:
	return _state


func present(_phase: String, reduced_motion: bool) -> void:
	if is_instance_valid(_view):
		_view.present(_state, reduced_motion)


func consume_notes() -> Array[int]:
	var notes := _notes
	_notes = []
	return notes


static func strip_summary(kept: int, points: int, points_label: String, practice: bool, helped: bool) -> Dictionary:
	var earned := strip_medal(kept)
	return {
		"total": kept, "label": "拍成的格數", "strip": true, "points": points,
		"rule": "一格 12 秒，分數有到就拍得成，沒有到就浪費一張底片。三張底片用完就結束。",
		"rows": [{"key": "score", "label": points_label, "amount": points, "count": 0}],
		"qualification_text": "練習的時候不會留紀錄。" if practice else ("有開輔助的話，不會留紀錄。" if helped else ""),
		"arcade": true, "medal": earned, "verdict": STRIP_VERDICTS[earned], "thresholds": STRIP_GOALS.duplicate(),
	}


func score_summary(practice: bool) -> Dictionary:
	if endless: return strip_summary(strip_kept, score, score_label, practice, assisted)
	var earned := medal()
	var note := ""
	if practice:
		note = "練習的時候不會送拍貼。"
	elif assisted and earned == 3:
		note = "有開輔助的話，拿到金牌也不會送小惡魔拍貼。"
	return {
		"total": score, "label": score_label,
		"rule": "銅牌 %d 分、銀牌 %d 分、金牌 %d 分。拿到銅牌就會送你普通拍貼，沒開輔助又拿到金牌，再送小惡魔拍貼。" % thresholds,
		"rows": [{"key": "score", "label": score_label, "amount": score, "count": 0}],
		"qualification_text": note,
		"arcade": true, "medal": earned, "verdict": verdicts[earned], "thresholds": thresholds.duplicate(),
	}


## 0 none, 1 bronze, 2 silver, 3 gold.
func medal() -> int:
	var earned := 0
	for line in (STRIP_GOALS if endless else thresholds):
		if (strip_kept if endless else score) >= line:
			earned += 1
	return earned


## 0 at the first second of play, 1 at the last: drive escalation from this.
func heat() -> float:
	return heat_at(play_time)


## The same for a moment `seconds` into play. An open-ended run warms up as an
## ordinary round does and then stays hot.
func heat_at(seconds: float) -> float:
	return clampf(seconds / (_declared_seconds if endless else round_seconds), 0.0, 1.0)


## A timing window in seconds, wider with assist.
func window(seconds: float) -> float:
	return seconds * ASSIST_WINDOW if assisted else seconds


## A speed, gentler with assist.
func pace(speed: float) -> float:
	return speed / ASSIST_WINDOW if assisted else speed


func add_score(points: int, word := "") -> void:
	score = maxi(0, score + points)
	if not word.is_empty():
		say(word, true)


## Money taken back, but never a medal already earned.
func fine(points: int) -> void:
	var keep := 0
	for line: int in thresholds:
		if score >= line: keep = line
	score = maxi(keep, score - points)


func add_mistake(word := "") -> void:
	if fail_at < 0.0 and stage == "play":
		fail_at = clock
	mistakes += 1
	if not word.is_empty():
		say(word, false)


## The game's funny fail beat (wonky print, bird bonk, burst spring...).
## The first one of a round is kept as a fail sticker; `counts` false makes it
## a free look that costs no mistake.
func funny_fail(word := "", counts := true) -> void:
	if fail_at < 0.0 and stage == "play":
		fail_at = clock
	if counts:
		add_mistake(word)
	elif not word.is_empty():
		say(word, false)


## A short, large feedback word.
func say(word: String, good: bool) -> void:
	_word = word
	_word_good = good
	_word_at = clock


## Tell the shared feedback layer about a moment it cannot see in the score:
## &"near" for a narrow escape, &"big" for a heavy blow, &"hit" for a light one.
## `at` is on the 1280 x 720 canvas. See game/data/minigame_feel.json.
func feel(kind: StringName, strength := 1.0, at := Vector2.INF) -> void:
	if stage == "play": _cues.append([kind, strength, at])


func consume_cues() -> Array[Array]:
	var cues := _cues
	_cues = []
	return cues


func sound(note: int) -> void:
	_notes.append(note)


func _route(button: StringName, pressed: bool, source: String) -> void:
	if pressed:
		if _held.has(source) or (not participation_buttons.is_empty() and button not in participation_buttons):
			return
		_held[source] = button
		if stage == "play":
			touched = true
			_press(button)
	elif _held.erase(source) and stage == "play":
		_release(button)


func _enter(next_stage: String) -> void:
	stage = next_stage
	_stage_time = 0.0


func _refresh() -> void:
	var earned := medal()
	var remaining := maxf(0.0, round_seconds - play_time)
	_state.elapsed = clock if stage == "ready" or stage == "play" else READY_SECONDS + round_seconds
	_state.clock = clock
	_state.score = score
	_state.mistakes = mistakes
	_state.ended = stage == "done"
	_state.success = earned >= 1
	_state.devil = earned >= 3 and not assisted and not endless
	_state.ordinary_eligible = earned >= 1 and not endless
	_state.progress_text = "銅 %d　銀 %d　金 %d" % thresholds if not endless else "拍成 %d 格　最好的獎勵在第 %d 格" % [strip_kept, STRIP_GOALS[mini(earned, 2)]]
	_state.time_text = "預備" if stage == "ready" else "%d 秒" % ceili(remaining)
	_state.feedback_text = ""
	_state.stage = stage
	_state.stage_time = _stage_time
	_state.ready_seconds = READY_SECONDS
	_state.remaining = remaining
	_state.round_seconds = round_seconds
	_state.endless = endless
	_state.strip_frame = strip_frame
	if endless:
		_state.remaining = maxf(0.0, (strip_frame + 1) * STRIP_SECONDS - play_time) if stage == "play" else 0.0
		_state.round_seconds = STRIP_SECONDS
		if stage == "play": _state.time_text = "%d 秒" % ceili(_state.remaining)
		_state.films = films
		_state.strip_kept = strip_kept
		_state.frame_from = _frame_from
		_state.frame_goal = frame_goal
		_state.frame_good = frame_good
	_state.heat = heat()
	_state.medal = earned
	_state.thresholds = thresholds
	_state.verdict = STRIP_VERDICTS[earned] if endless else verdicts[earned]
	_state.verb = verb
	_state.hint = hint
	_state.variant_id = str(variant.get("id", ""))
	_state.variant_label = str(variant.get("label", ""))
	_state.assisted = assisted
	_state.word = _word
	_state.word_good = _word_good
	_state.word_at = _word_at
	_state.fail_at = fail_at
	_state.cues = _cues.size()
	_snapshot(_state)


# --- Hooks ------------------------------------------------------------------

## Start a fresh round with the chosen variant; `rng` is already seeded.
func _begin_round(_variant: Dictionary) -> void:
	pass


## Advance the scene during the countdown (inputs are not delivered yet).
func _warm_up(_delta: float) -> void:
	pass


## The countdown just ended; play starts now.
func _go() -> void:
	pass


## Advance one slice of actual play.
func _tick(_delta: float) -> void:
	pass


## Buttons: &"up", &"down", &"left", &"right", &"action", &"second".
func _press(_button: StringName) -> void:
	pass


func _release(_button: StringName) -> void:
	pass


## The clock just ran out; settle anything still in flight.
func _round_over() -> void:
	pass


## Add the game's own fields to the state the view draws from.
func _snapshot(_into: Dictionary) -> void:
	pass
