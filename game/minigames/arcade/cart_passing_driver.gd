extends "res://game/minigames/nightmarket/market_driver.gd"
## 窄巷會車: two carts, one alley, nobody has reversed in years. Hold to keep
## pushing; let go to tuck into the doorway. The other driver gives way or does
## not, and his face says which. Whoever waits longest is paid most.

const START := 960.0
const CRASH := 46.0
const MINE := 120.0
const TUCK := 0.85
const PASS := 0.95
## How near the other cart is when its driver makes up his mind to stop, and
## how he looks on the way in. "never" drivers hit you.
const DRIVERS := {
	"clerk": {"pace": 230.0, "yield": [300.0, 430.0], "face": 180.0, "never": 0.0},
	"gangster": {"pace": 275.0, "yield": [120.0, 230.0], "face": 110.0, "never": 0.35},
	"drunk": {"pace": 215.0, "yield": [130.0, 360.0], "face": 70.0, "never": 0.45},
	"granny": {"pace": 195.0, "yield": [0.0, 0.0], "face": 0.0, "never": 1.0},
	"sweeper": {"pace": 360.0, "yield": [0.0, 0.0], "face": 0.0, "never": 1.0},
	"empty": {"pace": 310.0, "yield": [0.0, 0.0], "face": 0.0, "never": 1.0},
}
const WIN := 20
const BRAVE := 60
const DODGE := 10
const REPAIR := 100
const CLOSE := 100

var kind := "clerk"
var gap := START
var nerve := 0.0
var stubborn := false
var phase := "come"
var phase_at := 0.0
var met := 0
var row := 0
var pushed := 0.0
var last_gap := 0.0
var won_at := -99.0
var dodge_at := -99.0
var crash_at := -99.0
var crash_kind := ""
var tail := 0
var _tried := false
var _queue: Array[String] = []


func _init() -> void:
	verb = "往前推，看誰先讓路"
	hint = [["按住空白鍵", "往前頂"], ["放開", "閃進門口"]]
	round_seconds = 50.0
	thresholds = [300, 700, 1100]
	verdicts = ["卡在巷子裡，後面塞了八台車。", "你有過去，後照鏡沒有過去。", "巷子裡的人開始叫你大哥。", "連清場機都會繞路走。"]
	variants = [
		{"id": "drunks", "label": "剛收攤，喝醉的人很多", "bag": ["clerk", "drunk", "gangster", "drunk", "granny", "granny"]},
		{"id": "gang", "label": "今天有人來收保護費", "bag": ["clerk", "gangster", "granny", "gangster", "gangster", "drunk"]},
	]
	participation_buttons = [&"action", &"right"]
	score_label = "面子"
	view_script = load("res://game/minigames/arcade/cart_passing_view.gd")


func _open() -> void:
	met = 0
	row = 0
	pushed = 0.0
	won_at = -99.0
	dodge_at = -99.0
	crash_at = -99.0
	_queue.clear()
	_meet()


func _meet() -> void:
	met += 1
	if _queue.is_empty():
		for name: String in variant.bag: _queue.append(name)
		if heat() > 0.3: _queue.append("empty")
		if heat() > 0.45: _queue.append("sweeper")
		for index in range(_queue.size() - 1, 0, -1):
			var other := rng.randi_range(0, index)
			var hold := _queue[index]
			_queue[index] = _queue[other]
			_queue[other] = hold
	# The first one is always the timid clerk, so the rule explains itself.
	kind = "clerk" if met == 1 else _queue.pop_back()
	var who: Dictionary = DRIVERS[kind]
	stubborn = rng.randf() < float(who.never)
	nerve = rng.randf_range(who.yield[0], who.yield[1])
	gap = START
	tail = rng.randi_range(2, 4) if kind == "granny" and heat() > 0.5 else 0
	_tried = false
	_enter_phase("come")


func _enter_phase(next: String) -> void:
	phase = next
	phase_at = clock


func pushing() -> bool:
	return holding(&"action") or holding(&"right")


func closing() -> float:
	return pace(float(DRIVERS[kind].pace) * (1.0 + 0.55 * heat())) + (MINE if pushing() else 0.0)


## -1 stares you down, 1 is about to give way, 0 shows nothing yet.
func tell() -> int:
	if phase != "come": return 0
	if stubborn: return -1 if gap < 420.0 else 0
	return 1 if gap < nerve + float(DRIVERS[kind].face) + 60.0 else 0


func _play(delta: float) -> void:
	match phase:
		"come":
			if pushing():
				pushed += MINE * delta
				_tried = true
			gap -= closing() * delta
			if stage != "play": return
			if not pushing() and touched and gap < START - 90.0 and clock - phase_at > 0.3:
				_dodge()
			elif not stubborn and gap <= nerve: _won()
			elif gap <= CRASH: _crash()
		"won", "tuck":
			if phase == "won": pushed += (MINE + 200.0) * delta
			if clock - phase_at > (TUCK if phase == "won" else PASS) * (1.0 - 0.25 * heat()) + tail * 0.22: _meet()


## Worth more the nearer it got, whoever gives way.
func nearness() -> float:
	return clampf(1.0 - (gap - CRASH) / 420.0, 0.0, 1.0)


func _won() -> void:
	last_gap = gap
	won_at = clock
	row += 1
	var close := nearness()
	if close > 0.6: feel(&"near", 1.0, Vector2(640, 380))
	pay(WIN + roundi(BRAVE * close) + mini(row, 6) * 6, "他讓你了", 74 + mini(row, 10))
	_enter_phase("won")


func _dodge() -> void:
	last_gap = gap
	dodge_at = clock
	var close := nearness()
	if stubborn:
		row += 1
		if close > 0.7: feel(&"near", 1.0, Vector2(560, 380))
		if not _tried: say("你根本沒有推", false)
		else: pay(DODGE + roundi(CLOSE * close * close), "差一點撞到" if close > 0.7 else "閃過去了", 68 + roundi(close * 10.0))
	else:
		# He was about to give way. He will tell everyone.
		row = 0
		say("你先讓他了", false)
		sound(57)
	_enter_phase("tuck")


func _crash() -> void:
	crash_kind = kind
	crash_at = clock
	row = 0
	if touched:
		fine(REPAIR)
		blunder("撞壞了", 1.9)
	_enter_phase("wreck")


func _recover() -> void:
	_meet()


func _demo(_delta: float) -> void:
	act(&"action", true)
	if gap < 380.0 and phase == "come":
		gap = maxf(gap, 330.0)


func _show(into: Dictionary) -> void:
	into.kind = kind
	into.gap = gap
	into.phase = phase
	into.phase_at = phase_at
	into.pushing = pushing() and phase == "come"
	into.pushed = pushed
	into.tell = tell()
	into.met = met
	into.row = row
	into.won_at = won_at
	into.dodge_at = dodge_at
	into.crash_at = crash_at
	into.crash_kind = crash_kind
	into.last_gap = last_gap
	into.tail = tail
	into.stubborn = stubborn
