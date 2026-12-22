extends "res://game/minigames/harbor/harbor_driver.gd"
## 拔船: a wreck stuck in the mud, a capstan, and the arrows pressed round and
## round. Chain only comes in clockwise. Between swells the mud holds, so turns
## only load the chain; when a swell lifts the hull, the same turns pull it.
##
## Loading helps the next pull and is what breaks the chain. Something under the
## ship wants it as well, and from half way it pulls back.

const View = preload("res://game/minigames/arcade/anchor_chain_view.gd")
const ORDER: Array[StringName] = [&"up", &"right", &"down", &"left"]
const TURN := PI / 2.0
const LOAD := 7.5
const LOAD_LIFTED := 2.4
const EASE := 5.0
const EASE_LIFTED := 26.0
const LIMIT := 100.0
const PULL := 0.32
const BONUS := 0.0085
const LIFT := 2.0
const CALM := 3.0
const SHIP := 100.0
const METRE := 2
const PRIZE := 90
const WRAPPED := 1.8
const TUG_BACK := 5.0

## Where the last arrow was, 0 up, then clockwise.
var hand := -1
var turned := 0.0
var drawn := 0.0
var strain := 0.0
var phase := "calm"
var phase_at := 0.0
var span := CALM
var inch := 0.0
var ship := 0.0
var ships := 0
var freed_at := -99.0
var step_at := -99.0
var wrong_at := -99.0
var snapped_at := -99.0
var arm_at := -99.0
var arm_until := -99.0
var best := 0.0
var _paid := 0


func _init() -> void:
	verb = "照順序轉方向鍵，把船絞上來"
	hint = [["↑ → ↓ ←", "順著轉圈"]]
	round_seconds = 55.0
	thresholds = [130, 330, 540]
	verdicts = ["鐵鍊現在綁著你。", "船動了，你的手也不行了。", "船上岸，泥巴還在抓它。", "海底那隻放棄了，還跟你揮手。"]
	variants = [
		{"id": "long", "label": "浪來得慢", "calm": 1.15, "lift": 1.2, "mud": 1.0},
		{"id": "short", "label": "浪來得急", "calm": 0.8, "lift": 0.82, "mud": 0.86},
	]
	participation_buttons = STEER_INPUT
	score_label = "拖上來"
	view_script = View


func _start() -> void:
	hand = -1
	turned = 0.0
	drawn = 0.0
	strain = 0.0
	inch = 0.0
	ship = 0.0
	ships = 0
	freed_at = -99.0
	step_at = -99.0
	wrong_at = -99.0
	snapped_at = -99.0
	arm_at = -99.0
	arm_until = -99.0
	best = 0.0
	_paid = 0
	_sea("calm")


func _sea(next: String) -> void:
	phase = next
	phase_at = clock
	if next == "calm": span = CALM * float(variant.calm) * lerpf(1.0, 0.72, heat() if stage == "play" else 0.0) * rng.randf_range(0.8, 1.25)
	else: span = window(LIFT) * float(variant.lift)


func lifted() -> bool:
	return phase == "lift"


## 0 flat, 1 at the top of the swell; it rises a beat before the mud lets go.
func swell() -> float:
	var gone := clock - phase_at
	if lifted(): return 1.0 - 0.25 * smoothstep(0.7, 1.0, gone / span)
	return maxf(smoothstep(span - 0.8, span, gone), 0.75 * (1.0 - smoothstep(0.0, 0.5, gone)))


func gripped() -> bool:
	return clock < arm_until


func _warm_up(_delta: float) -> void:
	_tide()


func _tide() -> void:
	if clock - phase_at >= span:
		_sea("calm" if lifted() else "lift")
		if lifted() and stage == "play": sound(SPLASH)


func _advance(delta: float) -> void:
	_tide()
	drawn = move_toward(drawn, turned, absf(turned - drawn) * minf(1.0, delta * 16.0))
	if down(): return
	strain = maxf(0.0, strain - (EASE_LIFTED if lifted() else EASE) * delta)
	if gripped():
		ship = maxf(0.0, ship - TUG_BACK * delta)
		strain += 10.0 * delta
		if arm_until - clock < 0.05: say("牠鬆手了", true)
	if heat() > 0.45 and ship > 25.0 and clock - arm_until > 9.0 and phase == "calm" and clock - phase_at < 0.1:
		arm_at = clock
		arm_until = clock + 2.6
		sound(CROWD)
		say("下面有東西也要這艘船", false)
	if strain >= LIMIT: _snap()


func _push(button: StringName) -> void:
	if down() or button not in ORDER: return
	var next := ORDER.find(button)
	if hand < 0:
		hand = next
		step_at = clock
		return
	var way := posmod(next - hand, 4)
	hand = next
	if way == 0: return
	if way != 1:
		wrong_at = clock
		turned -= TURN if way == 3 else 0.0
		strain = maxf(0.0, strain - 9.0)
		sound(1)
		return
	turned += TURN
	step_at = clock
	sound(50 + int(strain * 0.18))
	if lifted():
		_haul(PULL * (1.0 + strain * BONUS * 2.2) * float(variant.mud))
		strain += LOAD_LIFTED
	else:
		_haul(0.05)
		strain += LOAD * (1.25 if gripped() else 1.0) * (0.72 if assisted else 1.0)


func _haul(metres: float) -> void:
	ship += metres * 2.2
	var due := int(ship) * METRE
	if due > _paid:
		add_score(due - _paid)
		_paid = due
	if ship >= SHIP: _free()


func _free() -> void:
	ships += 1
	freed_at = clock
	ship = 0.0
	_paid = 0
	strain = 0.0
	hand = -1
	add_score(PRIZE * ships, "船上來了")
	feel(&"big", 1.3, Vector2(820, 420))
	sound(CROWD)


func _snap() -> void:
	snapped_at = clock
	sound(THUNDER)
	strain = 0.0
	hand = -1
	ship = maxf(0.0, ship - 14.0)
	fall("鐵鍊反咬一口", WRAPPED)


func _picture(into: Dictionary) -> void:
	into.hand = hand
	into.next = ORDER[(hand + 1) % 4] if hand >= 0 else &"up"
	into.drawn = drawn
	into.strain = strain / LIMIT
	into.lifted = lifted()
	into.swell = swell()
	into.phase_left = clampf(1.0 - (clock - phase_at) / span, 0.0, 1.0)
	into.ship = ship / SHIP
	into.ships = ships
	into.freed_at = freed_at
	into.step_at = step_at
	into.wrong_at = wrong_at
	into.snapped_at = snapped_at
	into.gripped = gripped()
	into.arm_at = arm_at
	into.arm_until = arm_until
