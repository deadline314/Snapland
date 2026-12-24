extends RefCounted
## What makes the twelve welcome games worth a second go (SG-153).
##
## Each game keeps its rules, its photo and its imp conditions. On top of them
## sits one offer or one turn for the worse: a balloon that starts leaking, a
## chain that snaps, a phrase you may cut short for double pay. The offer is
## always on screen while it stands, and extra pay is a separate line on the
## result page.
##
## The session calls `tick` every frame and `awarded` after each payment.
## `offer`, `dim`, `push` and `puffs` are read back by the session and view.

const Prompts := preload("res://game/ui/input_prompts.gd")
const AMBER := Color("#ffcf73")
const COLD := Color("#9fdfe6")
const ALARM := Color("#ff6a5c")

## One sentence per game for the rules page.
const RULES := {
	"balloon_delivery": "第三封會開始漏氣，急件越快送到，加的錢越多。",
	"kite_rings": "衝刺撐滿半秒再穿過環，那個環算兩倍。",
	"fountain_timing": "前兩跳都完美的話，第三跳也完美會再加 300。",
	"crowd_traffic": "綠燈剩 0.3 秒時換邊，不用等紅燈，加 30。",
	"hat_catching": "帽子快碰到手的時候才伸手，會加 40。",
	"ribbon_rhythm": "連續三拍精準就會關燈，之後精準的都算兩倍。",
	"flower_pipes": "水錶會越跳越快，接通的時候剩多少就拿多少。",
	"sign_balance": "第五段鏈子會斷一邊，之後每過一段多加五成。",
	"shadow_alignment": "燈泡快要燒掉了，越早定影加越多。",
	"bubble_photo": "照片合格的話，泡泡吹得越小加越多。",
	"bench_swap": "第三桌有人會反悔換條件，早一點坐好有小費。",
	"melody_memory": "聽到一半就搶拍，沒聽完的部分會加價。",
}
const LEAK_PERIOD := 2.6
const LEAK_WARNING := 0.45
const BOOST_HOLD := 0.5
const SWITCH_WINDOW := 0.3
const CLUTCH_WINDOW := 0.16
const LIGHTS_OUT_AFTER := 3
const CHAIN_STAGE := 4
const METER_START := 300.0
const METER_RATE := 10.0
const BULB_PAY := 150.0
const BULB_RATE := 12.0
const TIP_START := 100.0
const TIP_RATE := 5.0
const TIGHT_PAY := 40.0

var offer := ""
var offer_tone := AMBER
## 0..1, how far the lights are down.
var dim := 0.0
## Extra push on the balloon while it leaks.
var push := Vector2.ZERO
## Set for one frame when the leak spits; the feedback layer draws the puff.
var spit := Vector2.ZERO

## Extra pay so far; the pipe game derives its score from turns and adds this.
var paid := 0

var _session: Control
var _mode := ""
var _clock := 0.0
var _count := 0
var _armed := false


func reset(session: Control, mode: String) -> void:
	_session = session
	_mode = mode
	offer = ""
	offer_tone = AMBER
	dim = 0.0
	push = Vector2.ZERO
	spit = Vector2.ZERO
	paid = 0
	_clock = 0.0
	_count = 0
	_armed = false
	if mode == "bench_swap": session.bench_model.fickle = true


func tick(delta: float) -> void:
	if _session == null: return
	_clock += delta
	spit = Vector2.ZERO
	match _mode:
		"balloon_delivery": _leak(delta)
		"kite_rings":
			_clock = _clock if bool(_session.kite_model.boost) else 0.0
			_armed = _clock >= BOOST_HOLD
			offer = "衝過環算兩倍" if _armed else ("撐住再穿過環" if _clock > 0.0 else "")
			offer_tone = AMBER if _armed else COLD
		"fountain_timing":
			_armed = _session.fountain_attempts == 2 and _session.devil_progress == 2
			offer = "再一次完美 +300" if _armed else ""
		"crowd_traffic":
			var left := _green_left()
			offer = "" if left < 0.0 else ("現在換燈 +30" if left <= SWITCH_WINDOW else "最後一刻再換燈 +30")
			offer_tone = AMBER if left <= SWITCH_WINDOW else COLD
		"hat_catching":
			offer = "晚一點伸手 +40"
			offer_tone = COLD
		"ribbon_rhythm":
			dim = move_toward(dim, 1.0 if _count >= LIGHTS_OUT_AFTER else 0.0, delta * 3.0)
			offer = "關燈了 精準算兩倍" if _count >= LIGHTS_OUT_AFTER else ""
		"flower_pipes": _meter()
		"sign_balance": _chain()
		"shadow_alignment": _bulb()
		"bubble_photo":
			var bubble: Dictionary = _session.bubble_model.snapshot().bubble
			var live := str(bubble.phase) in ["charging", "launched"]
			offer = "小泡泡 +%d" % _tight_pay(float(bubble.charge)) if live else ""
		"bench_swap": offer = "小費 +%d" % _tip()
		"melody_memory":
			var state: Dictionary = _session.melody_model.snapshot()
			var pay := int(roundf(float(state.get("bold", 0.0)) * 100.0))
			offer = "搶拍中 +%d%%" % pay if pay > 0 else (Prompts.pick("按空白鍵搶拍 會加價", "按 A 搶拍 會加價") if str(state.phase) == "listen" else "")
			offer_tone = AMBER if pay > 0 else COLD


## Called after the game paid `amount` for `key`; may pay a second, separate line.
func awarded(key: String, amount: int) -> void:
	if _session == null or key.begins_with("twist_"): return
	match _mode:
		"balloon_delivery":
			if key == "mailbag_2":
				_clock = 0.0
				_session.feel.cue(&"near")
			elif key == "mailbag_3": _pay("急件加價", _express())
		"kite_rings":
			if amount > 0 and _armed:
				_pay("衝刺過環", amount)
				_session.feel.cue(&"big")
		"fountain_timing":
			if key == "fountain_jump_3" and _armed and amount == 300: _pay("三次都完美", 300)
		"hat_catching":
			if amount > 0 and _armed and _clock <= CLUTCH_WINDOW + (0.08 if _session.assisted else 0.0):
				_pay("快碰到才接", 40)
				_session.feel.cue(&"near")
			_armed = false
		"ribbon_rhythm":
			var precise := amount >= 100
			if precise and _count >= LIGHTS_OUT_AFTER: _pay("關燈精準", amount)
			_count = _count + 1 if precise else 0
		"sign_balance":
			if amount > 0 and _session.sign_model.pull != 0.0: _pay("斷鏈子的補貼", int(amount * 0.5))
		"shadow_alignment":
			if amount > 0: _pay("燈泡還沒燒完", _bulb_pay())
			_clock = 0.0
			dim = 0.0
		"bubble_photo":
			var photos: Array = _session.bubble_model.snapshot().photos
			if not photos.is_empty() and bool(photos[-1].get("qualified", false)):
				_pay("小泡泡加價", _tight_pay(float(photos[-1].get("bubble_charge", 1.0))))
		"bench_swap":
			_pay("排得快小費", _tip())
			_clock = 0.0


## A key press the twist cares about.
func pressed(kind: StringName) -> void:
	match kind:
		&"catch":
			_clock = 0.0
			_armed = true
		&"ribbon_miss": _count = 0
		&"cut_in":
			if _session.melody_model.cut_in(): _session.feel.cue(&"near")


## The player asked for the other direction. True when it beat the light.
func switched_lane(lane: int) -> void:
	if _mode != "crowd_traffic": return
	var left := _green_left()
	if left < 0.0 or left > SWITCH_WINDOW + (0.15 if _session.assisted else 0.0) or lane == _session.crowd_model.signal_lane: return
	if _session.crowd_model.quick_change: return
	_session.crowd_model.quick_change = true
	_pay("最後一刻換燈", 30)
	_session.feel.cue(&"near")


func _pay(label: String, amount: int) -> void:
	if amount <= 0: return
	paid += amount
	_session._award_points("twist_" + _mode, label, amount)


func _express() -> int:
	return maxi(0, roundi((_session.round_seconds - _session.elapsed) * 4.0))


func _leak(_delta: float) -> void:
	push = Vector2.ZERO
	if not _session.balloon_started or _session.balloon_delivery_index != 2:
		offer = ""
		return
	offer = "漏氣了 急件 +%d" % _express()
	offer_tone = ALARM
	var weight := 0.55 if _session.assisted else 1.0
	push = Vector2(0, 26.0 * weight)
	# Every few seconds the tear spits: first a hiss, then a kick sideways.
	var beat := fmod(_clock, LEAK_PERIOD)
	if int(_clock / LEAK_PERIOD) == 0: return
	var side := 1.0 if int(_clock / LEAK_PERIOD) % 2 == 0 else -1.0
	if beat < LEAK_WARNING: spit = Vector2(-side, 0.5) * 0.35
	elif beat < LEAK_WARNING + 0.4:
		spit = Vector2(-side, 0.5)
		push += Vector2(side * 210.0, -60.0) * weight


func _green_left() -> float:
	var model: RefCounted = _session.crowd_model
	return maxf(0.0, model.WALK_DURATION - model.phase_time) if model.phase == "walk" else -1.0


func _meter() -> void:
	var model: RefCounted = _session.pipe_model
	if model.order_index != _count:
		_count = model.order_index
		_clock = 0.0
		_armed = false
	var left := maxi(0, roundi((METER_START - METER_RATE * _clock) / 10.0) * 10)
	if model.connected and not _armed:
		_armed = true
		_pay("水錶剩下的", left)
	if not _armed:
		offer = "水錶 +%d" % left
		offer_tone = AMBER if left > 100 else ALARM


func _chain() -> void:
	var model: RefCounted = _session.sign_model
	if model.stage < CHAIN_STAGE or model.ended:
		offer = ""
		return
	if model.pull == 0.0:
		model.pull = 0.055 if _session.assisted else 0.11
		_session.feel.cue(&"miss", 0.8)
		_session._feedback("右邊鏈子斷了，配重往左推", ALARM)
	offer = "鏈子斷了 過段 +50%"
	offer_tone = ALARM


func _bulb_pay() -> int:
	return maxi(0, roundi((BULB_PAY - BULB_RATE * _clock) / 10.0) * 10)


func _bulb() -> void:
	var left := _bulb_pay()
	offer = "燈泡還在撐 +%d" % left if left > 0 else "燈泡快斷了"
	offer_tone = AMBER if left > 0 else ALARM
	# On the last wall the filament drops out for a blink at a time.
	var blink: bool = _session.shadow_model.round == 2 and not _session.reduced_motion and fmod(_clock, 1.9) > 1.62
	dim = 1.0 if blink else 0.0


func _tight_pay(charge: float) -> int:
	return roundi(TIGHT_PAY * (1.0 - clampf(charge, 0.0, 1.0)))


func _tip() -> int:
	return maxi(0, roundi((TIP_START - TIP_RATE * _clock) / 5.0) * 5)
