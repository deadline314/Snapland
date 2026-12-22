extends "res://game/minigames/jobs/job_driver.gd"
## 撬鎖: hold to lift the pin, let go while it trembles. Nothing on the lock
## says where a pin sits; the pick shakes in the hand as it gets close.
##
## Set one low and it drops back. Push one past the top and the last good pin
## falls out too. Now and then a guard's torch crosses the gap: whoever keeps
## scratching while it is there loses everything on the current lock.

const View = preload("res://game/minigames/arcade/pin_pick_view.gd")
const PIN_POINTS := 100
const SHARP_POINTS := 60
const LOCK_POINTS := 150
const LIFT := 0.52
const LIFT_HOT := 0.34
const DROP := 3.2
const ZONE := 0.085
const SHARP := 0.032
const FEEL := 0.2
const SWAP := 0.75
const GUARD_WARNING := 1.3
const GUARD_STAY := 1.5

var pins: Array[float] = []
var decoys: Array[float] = []
var seated := 0
var lift := 0.0
var held := false
var spent := false
var locks := 0
var swap_at := -99.0
var set_at := -99.0
var slip_at := -99.0
var sharp := false
## Driver clock when the next torch arrives.
var guard_at := 0.0
var spotted_at := -99.0
var _felt := false


func _init() -> void:
	verb = "把鎖撬開"
	hint = [["按住", "把彈子頂上去"], ["開始抖就放開", "會卡住"]]
	round_seconds = 45.0
	thresholds = [600, 1300, 2100]
	verdicts = ["門本來就沒有鎖。", "有開了一扇，手還在抖。", "鎖匠說，你應該要繳學費。", "他們就算換新的鎖也沒有用。"]
	variants = [
		{"id": "rusted", "label": "生鏽的舊鎖，彈子很重", "pins": 4, "lift": 0.86, "decoy": false},
		{"id": "guarded", "label": "保全的鎖，會先假裝抖一次", "pins": 4, "lift": 1.0, "decoy": true},
	]
	participation_buttons = [&"action"]
	score_label = "開鎖"
	view_script = View


func _begin_round(_variant: Dictionary) -> void:
	locks = 0
	held = false
	spent = false
	swap_at = -99.0
	set_at = -99.0
	slip_at = -99.0
	spotted_at = -99.0
	guard_at = READY_SECONDS + rng.randf_range(11.0, 14.0)
	_new_lock()


func _new_lock() -> void:
	pins.clear()
	decoys.clear()
	seated = 0
	lift = 0.0
	for index in mini(6, int(variant.pins) + locks / 2):
		var height := rng.randf_range(0.38, 0.86)
		# Neighbours never share a height, or the hand learns one length of hold.
		if index > 0 and absf(height - pins[-1]) < 0.14: height = 0.4 if pins[-1] > 0.62 else 0.84
		pins.append(height)
		decoys.append(height - 0.22 if bool(variant.decoy) and rng.randf() < 0.5 else -1.0)


func zone() -> float:
	return ZONE * (ASSIST_WINDOW if assisted else 1.0)


## 0..1: how hard the pick shakes at this height.
func tremble() -> float:
	if seated >= pins.size(): return 0.0
	var target := pins[seated]
	var strength := clampf(1.0 - (absf(lift - target) - zone()) / FEEL, 0.0, 1.0)
	strength = 1.0 if absf(lift - target) <= zone() else strength * 0.45
	if decoys[seated] > 0.0 and absf(lift - decoys[seated]) < 0.045: strength = maxf(strength, 0.55)
	return strength if held else 0.0


func guarded() -> bool:
	return clock >= guard_at and clock < guard_at + GUARD_STAY


func _press(_button: StringName) -> void:
	if clock - swap_at < SWAP: return
	held = true
	spent = false
	_felt = false


func _release(_button: StringName) -> void:
	if held and not spent: _let_go()
	held = false


func _tick(delta: float) -> void:
	if clock - swap_at < SWAP: return
	if held and not spent:
		lift += pace(LIFT + LIFT_HOT * heat()) * float(variant.lift) * delta
		if not _felt and absf(lift - pins[seated]) <= zone():
			_felt = true
			sound(1)
		if lift > pins[seated] + zone() + 0.1 or lift >= 1.04: _slip()
		elif guarded() and clock > guard_at + 0.3: _spotted()
	elif lift > 0.0:
		lift = maxf(0.0, lift - DROP * delta)
	if clock >= guard_at + GUARD_STAY:
		if spotted_at < guard_at: feel(&"near", 0.7)
		guard_at = clock + rng.randf_range(8.0, 12.0) * (1.0 - 0.3 * heat())


func _let_go() -> void:
	var miss := absf(lift - pins[seated])
	if miss > zone():
		if lift > 0.12: say("還沒到", false)
		return
	sharp = miss <= SHARP * (ASSIST_WINDOW if assisted else 1.0)
	add_score(PIN_POINTS + (SHARP_POINTS if sharp else 0), "正中間" if sharp else "卡住了")
	set_at = clock
	seated += 1
	lift = 0.0
	sound(3 if sharp else 2)
	if seated < pins.size(): return
	locks += 1
	add_score(LOCK_POINTS, "打開了")
	feel(&"big")
	swap_at = clock
	_new_lock()


func _slip() -> void:
	spent = true
	slip_at = clock
	lift = 0.0
	seated = maxi(0, seated - 1)
	sound(0)
	funny_fail("頂過頭了")


func _spotted() -> void:
	spent = true
	spotted_at = clock
	slip_at = clock
	lift = 0.0
	seated = 0
	sound(0)
	funny_fail("門從裡面打開了")


func _snapshot(into: Dictionary) -> void:
	into.pins = pins
	into.seated = seated
	into.lift = lift
	into.held = held and not spent
	into.tremble = tremble()
	into.locks = locks
	into.swap_at = swap_at
	into.set_at = set_at
	into.slip_at = slip_at
	into.sharp = sharp
	into.guard_at = guard_at
	into.guard_warning = GUARD_WARNING
	into.guard_stay = GUARD_STAY
	into.spotted_at = spotted_at
