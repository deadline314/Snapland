extends "res://game/minigames/jobs/job_driver.gd"
## 押注翻牌: turn over found passport photos one by one. Every guest raises the
## pot; a ticket inspector takes it all, and a shoe with it. Take the money or
## turn one more. The dealer has seen the next card and is bad at hiding it.
##
## In the second half the stakes double, a fourth inspector is shuffled in and
## the dealer shows his face only for a moment.

const View = preload("res://game/minigames/arcade/shoe_bet_view.gd")
const POT: Array[int] = [0, 20, 45, 80, 125, 180, 245, 320, 400]
const GUESTS := 9
const FLIP := 0.34
const TAKE := 0.6
const BUST := 1.45
const FLASH := 0.75
const LOSSES := ["鞋子", "襪子", "外套", "皮帶", "帽子", "尊嚴"]

## true marks an inspector.
var deck: Array[bool] = []
var shown: Array[bool] = []
var faces: Array[int] = []
var pot := 0
var hands := 0
var lost := 0
var tell := ""
var tell_at := -99.0
var flip_at := -99.0
var take_at := -99.0
var taken := 0
var bust_at := -99.0
var best := 0
var doubled := false


func _init() -> void:
	verb = "見好就收"
	hint = [["空白鍵", "再翻一張"], ["X／↓", "收錢"]]
	round_seconds = 50.0
	thresholds = [300, 800, 1500]
	verdicts = ["你光著腳走回去吧。", "贏回來一雙襪子。", "莊家開始流汗了。", "莊家把自己的椅子讓給你。"]
	variants = [
		{"id": "honest", "label": "莊家的臉藏不住", "smirk": 0.86, "sweat": 0.6, "bluff": 0.08},
		{"id": "tired", "label": "莊家熬夜，有時候會騙你", "smirk": 0.78, "sweat": 0.5, "bluff": 0.15},
	]
	participation_buttons = [&"action", &"second", &"down"]
	score_label = "贏到的"
	view_script = View


func _begin_round(_variant: Dictionary) -> void:
	hands = 0
	lost = 0
	best = 0
	doubled = false
	flip_at = -99.0
	take_at = -99.0
	bust_at = -99.0
	_deal()


func _deal() -> void:
	deck.clear()
	shown.clear()
	faces.clear()
	pot = 0
	for index in GUESTS: deck.append(false)
	for index in 4 if doubled else 3: deck.append(true)
	for index in range(deck.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var hold := deck[index]
		deck[index] = deck[other]
		deck[other] = hold
	# The first photo is always a guest, so every hand starts with a choice.
	if deck[-1]:
		var guest := deck.find(false)
		deck[guest] = true
		deck[-1] = false
	_show_face()


func stake() -> int:
	return 2 if doubled else 1


func _show_face() -> void:
	tell_at = clock
	var roll := rng.randf()
	if deck.is_empty(): tell = ""
	elif deck[-1]: tell = "smirk" if roll < float(variant.smirk) else ("sweat" if roll > 0.97 else "")
	else: tell = "smirk" if roll < float(variant.bluff) else ("sweat" if roll < float(variant.bluff) + float(variant.sweat) else "")


## What can be read off him right now.
func face() -> String:
	if doubled and clock - tell_at > window(FLASH) + FLIP: return ""
	return tell if clock - flip_at >= FLIP else ""


func busy() -> bool:
	return clock - flip_at < FLIP or clock - take_at < TAKE or clock - bust_at < BUST


func _tick(_delta: float) -> void:
	if not doubled and heat() >= 0.5 and shown.is_empty() and not busy():
		doubled = true
		say("賭注變兩倍", true)
		sound(3)
		_deal()


func _press(button: StringName) -> void:
	if busy(): return
	if button == &"action": _flip()
	elif not shown.is_empty(): _take()


func _flip() -> void:
	var inspector: bool = deck.pop_back()
	shown.append(inspector)
	faces.append(rng.randi() % 8)
	flip_at = clock
	if inspector:
		_bust()
		return
	pot = POT[mini(shown.size(), POT.size() - 1)] * stake()
	sound(mini(3, shown.size() / 2))
	if shown.size() >= POT.size() - 1: _take()
	else: _show_face()


func _take() -> void:
	taken = pot
	take_at = clock
	best = maxi(best, pot)
	hands += 1
	# The card he did not turn over tells him how close it was.
	if not deck.is_empty() and deck[-1]: feel(&"near", 1.0, Vector2(880, 300))
	add_score(pot, "收下 %d" % pot)
	if pot >= 200: feel(&"big")
	sound(3)
	_deal()


func _bust() -> void:
	bust_at = clock
	hands += 1
	sound(0)
	funny_fail("輸掉%s" % LOSSES[mini(lost, LOSSES.size() - 1)])
	lost += 1
	var kept := shown.duplicate()
	var seen := faces.duplicate()
	_deal()
	# The losing row lies on the table until the dealer has laughed enough.
	_last_shown = kept
	_last_faces = seen


var _last_shown: Array = []
var _last_faces: Array = []


func _snapshot(into: Dictionary) -> void:
	var losing := clock - bust_at < BUST
	into.shown = _last_shown if losing else shown
	into.faces = _last_faces if losing else faces
	into.left = deck.size()
	into.inspectors = deck.count(true)
	into.pot = pot
	into.next_pot = POT[mini(shown.size() + 1, POT.size() - 1)] * stake()
	into.face = face()
	into.flip_at = flip_at
	into.flip = FLIP
	into.take_at = take_at
	into.taken = taken
	into.take = TAKE
	into.bust_at = bust_at
	into.bust = BUST
	into.lost = lost
	into.doubled = doubled
	into.losses = LOSSES
