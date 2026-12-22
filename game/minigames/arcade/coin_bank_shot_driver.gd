extends "res://game/minigames/nightmarket/market_driver.gd"
## 三枚買路錢: push coins down a wet steel table towards the gutter. The nearer
## the edge they stop, the more they are worth; over it they are gone. The man
## at the far end pushes his own coins, and when he is losing he hits the table.

const EDGE := 1000.0
const HALF := 170.0
const COIN := 27.0
const FULL := 1.05
const HOLD_LIMIT := 1.7
const WEAK := 530.0
const STRONG := 1660.0
## Distance from the edge and what a coin there is worth.
const ZONES: Array[Array] = [[90.0, 100], [210.0, 60], [360.0, 30], [540.0, 10]]
const KNOCK := 25
const TURNS := 6
const SETTLE := 1.0
const SLAM := 0.85

## Each: {"x", "z", "vx", "vz", "mine", "gone", "hop"}.
var coins: Array[Dictionary] = []
var aim := 0.0
var turn := 0
var phase := "aim"
var phase_at := 0.0
var power := 0.0
var hands := 0
var knocked := 0
var slam_at := -99.0
var angry := 0
var settle_sum := 0
var last_drop := -99.0
var last_drop_mine := false
var _his_wait := 0.0
var _his_power := 0.0
var _hit_by_me := false
var _pushed_off := 0
var _slipped := false


func _init() -> void:
	verb = "把銅板推到桌邊，不要掉下去"
	hint = [["← →", "換位置"], ["按住空白鍵", "按越久推越大力"]]
	round_seconds = 55.0
	thresholds = [200, 340, 460]
	verdicts = ["錢掉進排水溝了，門也沒有開。", "剛好夠他開門，不夠他關門。", "看門的把椅子讓給你坐。", "他把桌子送你，叫你不要再來了。"]
	variants = [
		{"id": "wet", "label": "桌上有水，會很滑", "drag": 1020.0, "lean": 0.0},
		{"id": "tilt", "label": "桌腳短一截，會往右歪", "drag": 1150.0, "lean": 74.0},
	]
	participation_buttons = [&"left", &"right", &"action"]
	score_label = "買路錢"
	view_script = load("res://game/minigames/arcade/coin_bank_shot_view.gd")


func _open() -> void:
	hands = 0
	knocked = 0
	angry = 0
	slam_at = -99.0
	last_drop = -99.0
	settle_sum = 0
	aim = 0.0
	_deal()


func _deal() -> void:
	coins.clear()
	turn = 0
	power = 0.0
	_enter_phase("his")


func _enter_phase(next: String) -> void:
	phase = next
	phase_at = clock
	if next == "his":
		_his_wait = 0.75 - 0.3 * heat()
		_his_power = -1.0


func zone(coin: Dictionary) -> int:
	if bool(coin.gone): return 0
	for row: Array in ZONES:
		if EDGE - float(coin.z) < row[0]: return row[1]
	return 0


func push_speed(held: float) -> float:
	return lerpf(WEAK, STRONG, clampf(held / FULL, 0.0, 1.0))


func _play(delta: float) -> void:
	_slide(delta)
	match phase:
		"aim":
			aim = clampf(aim + way().x * 330.0 * delta, -HALF + COIN, HALF - COIN)
			if holding(&"action"): _enter_phase("load")
		"load":
			aim = clampf(aim + way().x * 190.0 * delta, -HALF + COIN, HALF - COIN)
			power = clock - phase_at
			if power > HOLD_LIMIT:
				# Pressed too long: the thumb slips and the coin shoots off sideways.
				_shoot(aim, STRONG * 0.6, true)
				coins[-1].vx = 760.0 if aim >= 0.0 else -760.0
				_slipped = true
		"his":
			if clock - phase_at > _his_wait: _his_shot()
		"slide":
			if not rolling() and clock - phase_at > 0.35: _after_shot()
		"settle":
			if clock - phase_at > SETTLE: _deal()


func rolling() -> bool:
	return coins.any(func(coin: Dictionary) -> bool: return not bool(coin.gone) and Vector2(coin.vx, coin.vz).length() > 4.0)


func _lift(button: StringName) -> void:
	if button == &"action" and phase == "load": _shoot(aim, push_speed(power), true)


func _shoot(x: float, force: float, mine: bool) -> void:
	coins.append({"x": x, "z": 0.0, "vx": 0.0, "vz": force, "mine": mine, "gone": false, "hop": -99.0, "fell": -99.0})
	_hit_by_me = mine
	_pushed_off = 0
	_slipped = false
	power = 0.0
	sound(58 if mine else 55)
	_enter_phase("slide")


## He plays for the edge, or for the player's best coin when there is one worth hitting.
func _his_shot() -> void:
	var drag := float(variant.drag)
	var x := rng.randf_range(-HALF + 40.0, HALF - 40.0)
	var goal := EDGE - rng.randf_range(20.0, 330.0)
	var target := {}
	for coin in coins:
		if bool(coin.mine) and zone(coin) >= 60: target = coin
	if not target.is_empty() and rng.randf() < (0.4 + 0.35 * heat()) * (0.5 if assisted else 1.0):
		x = float(target.x) + rng.randf_range(-24.0, 24.0) - float(variant.lean) * 0.5
		goal = float(target.z) + 90.0
	_shoot(x, sqrt(2.0 * drag * goal), false)


func _slide(delta: float) -> void:
	var hops := maxi(1, ceili(delta / 0.006))
	var step := delta / hops
	for hop in hops:
		for coin in coins:
			if bool(coin.gone): continue
			var speed := Vector2(coin.vx, coin.vz)
			var fast := speed.length()
			if fast > 0.0:
				var slower := maxf(0.0, fast - float(variant.drag) * step)
				speed *= slower / fast
				if slower > 60.0: speed.x += float(variant.lean) * step
			coin.vx = speed.x
			coin.vz = speed.y
			coin.x = float(coin.x) + speed.x * step
			coin.z = float(coin.z) + speed.y * step
			if absf(float(coin.x)) > HALF + 4.0 or float(coin.z) > EDGE: _drop(coin)
		for a in coins.size():
			for b in range(a + 1, coins.size()): _knock(coins[a], coins[b])


func _knock(one: Dictionary, two: Dictionary) -> void:
	if bool(one.gone) or bool(two.gone): return
	var gap := Vector2(float(two.x) - float(one.x), float(two.z) - float(one.z))
	var far := gap.length()
	if far >= COIN * 2.0 or far < 0.001: return
	var face := gap / far
	var push := (COIN * 2.0 - far) * 0.5
	one.x = float(one.x) - face.x * push
	one.z = float(one.z) - face.y * push
	two.x = float(two.x) + face.x * push
	two.z = float(two.z) + face.y * push
	var closing := (Vector2(one.vx, one.vz) - Vector2(two.vx, two.vz)).dot(face)
	if closing <= 0.0: return
	one.vx = float(one.vx) - face.x * closing * 0.94
	one.vz = float(one.vz) - face.y * closing * 0.94
	two.vx = float(two.vx) + face.x * closing * 0.94
	two.vz = float(two.vz) + face.y * closing * 0.94
	if closing > 60.0:
		sound(80)
		feel(&"hit", clampf(closing / 700.0, 0.3, 1.2))


func _drop(coin: Dictionary) -> void:
	coin.gone = true
	coin.fell = clock
	last_drop = clock
	last_drop_mine = coin.mine
	if bool(coin.mine):
		sound(48)
		if _hit_by_me: funny_fail("掉進水溝了")
		else: say("被他撞掉了", false)
	elif _hit_by_me:
		_pushed_off += 1
	else: say("他自己掉下去了", true)


func _after_shot() -> void:
	# Knocking his coin off only counts when the one that did it stays on the table.
	if _hit_by_me and _pushed_off > 0 and not _slipped:
		if coins[-1].gone: say("兩個都掉下去了", false)
		else:
			knocked += _pushed_off
			angry += _pushed_off
			pay(KNOCK * _pushed_off, "把他的撞掉了", 86)
		_pushed_off = 0
	turn += 1
	if angry > 0 and turn % 2 == 0 and turn < TURNS and clock - slam_at > 6.0 and heat() > 0.2:
		_slam()
		return
	if turn >= TURNS:
		_settle()
		return
	_enter_phase("aim" if turn % 2 == 1 else "his")
	power = 0.0


## A bad loser: every coin jumps, and the ones on the brink may go over.
func _slam() -> void:
	angry = 0
	slam_at = clock
	_hit_by_me = false
	sound(130)
	feel(&"big", 1.4)
	say("他拍桌子了", false)
	for coin in coins:
		if bool(coin.gone): continue
		coin.hop = clock
		coin.vx = rng.randf_range(-70.0, 70.0)
		coin.vz = rng.randf_range(60.0, 260.0) * (0.75 if assisted else 1.0)
	turn -= 1
	_enter_phase("slide")


func _settle() -> void:
	settle_sum = 0
	for coin in coins:
		if bool(coin.mine): settle_sum += zone(coin)
	hands += 1
	if settle_sum > 0:
		if settle_sum >= 160: feel(&"big")
		pay(settle_sum, "收 %d" % settle_sum, 82)
	_enter_phase("settle")


func _round_over() -> void:
	# Coins already lying there still count when the count runs out.
	if touched and phase != "settle":
		var sum := 0
		for coin in coins:
			if bool(coin.mine): sum += zone(coin)
		add_score(sum)


func _demo(_delta: float) -> void:
	act(&"action", phase == "aim" or (phase == "load" and power < 0.72))


func _show(into: Dictionary) -> void:
	into.coins = coins
	into.aim = aim
	into.phase = phase
	into.phase_at = phase_at
	into.power = clampf(power / FULL, 0.0, 1.3)
	into.turn = turn
	into.slam_at = slam_at
	into.settle_sum = settle_sum
	into.hands = hands
	into.last_drop = last_drop
	into.last_drop_mine = last_drop_mine
	into.knocked = knocked
