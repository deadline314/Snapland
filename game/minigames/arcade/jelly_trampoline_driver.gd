extends "res://game/minigames/candy/plant_driver.gd"
## 果凍彈料: aim the chute, drop a jelly, watch it knock the bolts out of the old
## sorting tower. Each jelly has one more jump in it, spent whenever the player
## likes; the longer it stays up, the more every bolt is worth.

const View = preload("res://game/minigames/arcade/jelly_trampoline_view.gd")
const CHUTE := Vector2(640, 198)
const AIM_RATE := 1.5
const AIM_LIMIT := 1.18
const SHOT := 470.0
const GRAVITY := 640.0
const BALL := 19.0
const PEG := 15.0
const BOUNCE := 0.74
## Leaning on the stick nudges the jelly in the air.
const AIR_PUSH := 620.0
const JUMP := 470.0
const LEFT_WALL := 236.0
const RIGHT_WALL := 1044.0
const SYRUP := 640.0
const CATCHER := 74.0
const PEG_PAY := 2
const CAN_PAY := 10
## What the bolts of one ball are worth once the hopper has them.
const CATCH_TIMES := 3
## Every catch in a row after the first adds this share again, up to ROW_MOST times.
const ROW_ADD := 2.0
const ROW_MOST := 4
const CATCH_PAY := 70
## A new jelly needs a moment to set.
const SET := 0.7
const CLEAR_PAY := 300
const BLAST := 132.0
const SPLAT := 1.35

## Each peg: {"home", "at", "kind" ("bolt", "can", "bomb"), "hit_at", "spin"}.
var pegs: Array[Dictionary] = []
var aim := 0.0
var ball := CHUTE
var speed := Vector2.ZERO
var flying := false
var jumps := 1
var jumped_at := -99.0
var chain := 0
## What the jelly in the air has earned; the hopper pays it once more.
var earned := 0
## Jellies caught one after the other.
var in_row := 0
var gone_at := -99.0
var shot_at := -99.0
var last_hit_at := -99.0
var catcher := 640.0
var catcher_way := 1.0
var caught_at := -99.0
var boom_at := -99.0
var boom := Vector2.ZERO
var racks := 0
var rack_at := -99.0
var spin := 0.0
var spin_said := false


func _init() -> void:
	verb = "把果凍彈出去"
	hint = [["← →", "瞄準，飛的時候也能推"], ["空白鍵", "射出去"], ["再按一次", "在空中多彈一下"]]
	round_seconds = 50.0
	thresholds = [1430, 2800, 4500]
	verdicts = ["果凍黏在你的臉上。", "螺絲掉得滿地都是。", "分料塔矮了一截。", "整座塔都被你拆成零件了。"]
	variants = [
		{"id": "rows", "label": "排得很整齊", "layout": 0},
		{"id": "rings", "label": "有兩圈齒輪", "layout": 1},
	]
	participation_buttons = [&"action", &"left", &"right"]
	score_label = "落料"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	aim = 0.0
	flying = false
	gone_at = -99.0
	in_row = 0
	racks = 0
	spin = 0.0
	spin_said = false
	catcher = 640.0
	catcher_way = 1.0
	caught_at = -99.0
	boom_at = -99.0
	_fill_rack()


func _fill_rack() -> void:
	pegs.clear()
	rack_at = clock
	racks += 1
	var spots: Array[Vector2] = []
	if int(variant.layout) == 0:
		for row in 5:
			for column in (8 if row % 2 == 0 else 7):
				spots.append(Vector2(318 + column * 92 + (46 if row % 2 == 1 else 0), 300 + row * 62))
	else:
		for ring in 2:
			for index in 13:
				spots.append(Vector2(442 + ring * 396, 424) + Vector2.from_angle(index * TAU / 13.0) * 142.0)
		for index in 5: spots.append(Vector2(640, 300 + index * 64))
	var order := range(spots.size())
	for index in range(order.size() - 1, 0, -1):
		var other := rng.randi() % (index + 1)
		var kept: int = order[index]
		order[index] = order[other]
		order[other] = kept
	for rank in order.size():
		var spot: Vector2 = spots[order[rank]]
		pegs.append({"home": spot, "at": spot, "kind": "can" if rank < 9 else ("bomb" if rank < 11 else "bolt"), "hit_at": -99.0})


func _warm_up(delta: float) -> void:
	_drift(delta)


func _push(button: StringName) -> void:
	if button != &"action": return
	if not flying:
		if clock - gone_at < SET: return
		flying = true
		earned = 0
		jumps = 1
		chain = 0
		ball = CHUTE + Vector2.from_angle(PI * 0.5 - aim) * 46.0
		speed = Vector2.from_angle(PI * 0.5 - aim) * SHOT
		shot_at = clock
		last_hit_at = clock
		sound(1)
	elif jumps > 0:
		jumps -= 1
		jumped_at = clock
		speed = Vector2(speed.x * 0.7 + stick().x * 210.0, -JUMP)
		sound(2)
		feel(&"hit", 0.5)


func _drift(delta: float) -> void:
	catcher += catcher_way * pace(150.0 + 130.0 * heat()) * delta
	if catcher > RIGHT_WALL - CATCHER: catcher_way = -1.0
	if catcher < LEFT_WALL + CATCHER: catcher_way = 1.0
	# Halfway through somebody starts the tower: the bolts sway on their plates.
	if stage == "play" and heat() >= 0.5:
		spin += delta
		if not spin_said:
			spin_said = true
			say("塔開始轉了", false)
			sound(0)
		for peg in pegs: peg.at = place(peg, spin)


func place(peg: Dictionary, turned: float) -> Vector2:
	var home: Vector2 = peg.home
	if int(variant.layout) == 0: return home + Vector2(26.0 * sin(turned * 1.3 + floorf(home.y / 62.0) * PI), 0)
	if absf(home.x - 640.0) < 8.0: return home
	var hub := Vector2(442.0 if home.x < 640.0 else 838.0, 424)
	return hub + (home - hub).rotated(turned * (0.55 if home.x < 640.0 else -0.55))


func _play(delta: float) -> void:
	_drift(delta)
	for index in range(pegs.size() - 1, -1, -1):
		if pegs[index].hit_at > 0.0 and clock - pegs[index].hit_at > 0.6: pegs.remove_at(index)
	if not flying:
		# Smooth first tap, quicker once the button is held.
		aim = clampf(aim + stick().x * AIM_RATE * delta, -AIM_LIMIT, AIM_LIMIT)
		return
	var hops := maxi(1, ceili(delta / 0.004))
	for hop in hops:
		_fly(delta / hops)
		if not flying: return


func _during(delta: float) -> void:
	_drift(delta)


func _fly(bit: float) -> void:
	speed.y += GRAVITY * bit
	speed.x += stick().x * AIR_PUSH * bit
	ball += speed * bit
	if ball.x < LEFT_WALL + BALL or ball.x > RIGHT_WALL - BALL:
		ball.x = clampf(ball.x, LEFT_WALL + BALL, RIGHT_WALL - BALL)
		speed.x *= -0.86
	if ball.y < 150.0 and speed.y < 0.0: speed.y *= -0.6
	for peg in pegs:
		var way: Vector2 = ball - peg.at
		var reach := BALL + PEG * (1.3 if assisted else 1.0)
		if way.length_squared() > reach * reach: continue
		if peg.hit_at > 0.0 and clock - peg.hit_at > 0.6: continue
		var face := way.normalized() if way.length() > 0.01 else Vector2.UP
		ball = peg.at + face * reach
		var into := speed.dot(face)
		if into < 0.0: speed -= face * into * (1.0 + BOUNCE)
		if speed.length() < 120.0: speed += face * 90.0 + Vector2(rng.randf_range(-40.0, 40.0), 0)
		if peg.hit_at < 0.0: _strike(peg)
	if ball.y > SYRUP - 28.0 and absf(ball.x - catcher) < CATCHER * (1.3 if assisted else 1.0) and ball.y < SYRUP + 8.0:
		caught_at = clock
		flying = false
		in_row += 1
		add_score(roundi((CATCH_PAY + earned * CATCH_TIMES) * (1.0 + ROW_ADD * mini(in_row - 1, ROW_MOST))), "接住了" if in_row < 2 else "連續接住 %d 球" % in_row)
		sound(3)
		_after_ball()
	elif ball.y > SYRUP + 40.0:
		flying = false
		in_row = 0
		if chain <= 1: blunder("都沒撞到", SPLAT, Vector2(ball.x, SYRUP))
		else:
			sound(0)
			say("掉進糖漿了，沒有接到", false)
		_after_ball()


## Later bolts of one jelly are worth more: that is the reason to keep it up.
func worth(kind: String) -> int:
	return (CAN_PAY if kind == "can" else PEG_PAY) * (1 + int(chain / 5.0))


func _strike(peg: Dictionary) -> void:
	peg.hit_at = clock
	last_hit_at = clock
	chain += 1
	add_score(worth(str(peg.kind)))
	earned += worth(str(peg.kind))
	sound(mini(4, 1 + int(chain / 4.0)))
	if peg.kind == "bomb":
		boom_at = clock
		boom = peg.at
		speed += (ball - Vector2(peg.at)).normalized() * 260.0
		feel(&"big", 1.0, boom)
		for other in pegs:
			if other.hit_at < 0.0 and Vector2(other.at).distance_to(boom) < BLAST: _strike(other)


func _after_ball() -> void:
	gone_at = clock
	if not pegs.any(func(peg: Dictionary) -> bool: return peg.kind == "can" and peg.hit_at < 0.0):
		add_score(CLEAR_PAY, "清掉一層")
		feel(&"big")
		_fill_rack()


func _picture(into: Dictionary) -> void:
	into.pegs = pegs
	into.aim = aim
	into.ball = ball
	into.speed = speed
	into.flying = flying
	into.jumps = jumps
	into.jumped_at = jumped_at
	into.chain = chain
	into.shot_at = shot_at
	into.catcher = catcher
	into.caught_at = caught_at
	into.boom_at = boom_at
	into.boom = boom
	into.rack_at = rack_at
