extends "res://game/minigames/harbor/harbor_driver.gd"
## 蟹洞賭珠: pinball in a wrecked cabin. Two paddles, one pearl, three crabs
## that walk about with a lamp each. Light all three and the hole at the top
## opens; every further crab hit raises what the hole pays, and it does not
## stay open. The big crab under the paddles eats whatever gets past.
##
## Nothing pays until a paddle has touched the pearl since the last serving.

const LEFT := 372.0
const RIGHT := 908.0
const TOP := 168.0
const MOUTH := 668.0
const BALL := 14.0
const FALL := 720.0
const TOP_SPEED := 1050.0
const PIVOTS: Array[Vector2] = [Vector2(500, 578), Vector2(780, 578)]
const PADDLE := 114.0
const REST := 0.42
const RAISED := -0.52
const FLIP_SPEED := 17.0
## Two swings closer together than this are hammering, and hammering wins nothing.
const REST_BETWEEN := 0.45
## One swing keeps the pearl worth something for this long.
const LIVE_FOR := 2.0
const CRAB := 45.0
const CRAB_PAY := 20
const HOLE := Vector2(640, 206)
const HOLE_SIZE := 46.0
const HOLE_PAY := 150
const HOLE_STEP := 30
const HOLE_OPEN := 11.0
const EATEN := 1.35
const STEPS := 6

var ball := Vector2(640, 300)
var pace_of := Vector2.ZERO
var turns: Array[float] = [REST, REST]
var up: Array[bool] = [false, false]
var aimed: Array[bool] = [true, true]
var swung_at := -99.0
## {"at", "way", "lit", "hit_at", "range"}
var crabs: Array[Dictionary] = []
var open_at := -99.0
var pot := HOLE_PAY
var rally := 0
var live := false
var flick_at := -99.0
var win_at := -99.0
var won := 0
var wins := 0
var eaten := 0
var trail: PackedVector2Array = []
var _walls: Array[PackedVector2Array] = []
var _spat := true


func _init() -> void:
	verb = "用拍子接住珠子，不要讓牠吃掉"
	hint = [["←", "左拍"], ["→", "右拍"]]
	round_seconds = 60.0
	thresholds = [320, 600, 900]
	verdicts = ["珠子跑進螃蟹的肚子裡了。", "賠得不多，手倒是很痠。", "螃蟹把帽子也拿出來賭了。", "螃蟹收攤了，連洞都給你。"]
	variants = [
		{"id": "slow", "label": "螃蟹才剛睡醒", "walk": 46.0},
		{"id": "drunk", "label": "螃蟹有喝酒", "walk": 96.0},
	]
	participation_buttons = [&"left", &"right", &"action"]
	score_label = "贏來的"
	view_script = load("res://game/minigames/arcade/crab_marbles_view.gd")


func _start() -> void:
	_walls = [
		PackedVector2Array([Vector2(LEFT, 500), Vector2(LEFT, 250), Vector2(LEFT + 82, TOP), Vector2(RIGHT - 82, TOP), Vector2(RIGHT, 250), Vector2(RIGHT, 500)]),
		PackedVector2Array([Vector2(LEFT, 500), PIVOTS[0]]),
		PackedVector2Array([PIVOTS[1], Vector2(RIGHT, 500)]),
	]
	crabs.clear()
	for row in [[470.0, 330.0], [810.0, 330.0], [640.0, 420.0]]:
		crabs.append({"at": Vector2(row[0], row[1]), "home": row[0], "way": -1.0 if rng.randf() < 0.5 else 1.0, "lit": false, "hit_at": -99.0})
	turns = [REST, REST]
	up = [false, false]
	aimed = [true, true]
	swung_at = -99.0
	open_at = -99.0
	pot = HOLE_PAY
	rally = 0
	win_at = -99.0
	wins = 0
	eaten = 0
	_serve()


func paddle() -> float:
	return PADDLE + (12.0 if assisted else 0.0)


func tip(side: int) -> Vector2:
	var angle: float = turns[side]
	return PIVOTS[side] + Vector2(cos(angle) * (1.0 if side == 0 else -1.0), sin(angle)) * paddle()


func hole_open() -> bool:
	return clock - open_at < window(HOLE_OPEN)


## The big crab spits the pearl back up; it never likes the taste.
func _serve() -> void:
	ball = Vector2(640, MOUTH - 26.0)
	pace_of = Vector2(rng.randf_range(90, 170) * (1.0 if rng.randf() < 0.5 else -1.0), -rng.randf_range(820, 900))
	live = false
	_spat = true
	rally = 0
	trail.clear()


func _warm_up(delta: float) -> void:
	_walk(delta)
	_fly(delta)
	if ball.y > MOUTH: _serve()


func _advance(delta: float) -> void:
	_walk(delta)
	var before := up
	up = [held(&"left") or held(&"action"), held(&"right") or held(&"action")]
	for side in 2:
		if not up[side] or before[side]: continue
		# Both at once is one swing.
		if clock - swung_at > 0.08: aimed[side] = clock - swung_at >= REST_BETWEEN
		else: aimed[side] = aimed[1 - side]
		swung_at = clock
	if down():
		_turn(delta)
		if clock - down_at + delta >= EATEN: _serve()
		return
	if clock - open_at >= window(HOLE_OPEN) and open_at > 0.0: _shut()
	if live and clock - swung_at > LIVE_FOR: live = false
	_fly(delta)


func _shut() -> void:
	open_at = -99.0
	pot = HOLE_PAY
	for crab in crabs: crab.lit = false


## Crabs pace about their own patch. The last one without a lamp gets jealous
## and comes out to meet the pearl.
func _walk(delta: float) -> void:
	var dark := 0
	for crab in crabs: dark += int(not crab.lit)
	for crab in crabs:
		var speed := float(variant.walk) * lerpf(1.0, 1.7, heat() if stage == "play" else 0.0)
		var patch := 62.0
		if dark == 1 and not crab.lit:
			patch = 120.0
			speed += 60.0
			if absf(ball.x - crab.at.x) > 12.0: crab.way = signf(ball.x - crab.at.x)
		crab.at.x += crab.way * speed * delta
		if absf(crab.at.x - float(crab.home)) > patch: crab.way = signf(float(crab.home) - crab.at.x)
		crab.at.x = clampf(crab.at.x, float(crab.home) - patch - 2.0, float(crab.home) + patch + 2.0)


func _turn(delta: float) -> void:
	for side in 2: turns[side] = move_toward(turns[side], RAISED if up[side] else REST, FLIP_SPEED * delta)


func _fly(delta: float) -> void:
	var slice := delta / STEPS
	for step in STEPS:
		_turn(slice)
		pace_of.y += FALL * slice
		pace_of = pace_of.limit_length(TOP_SPEED)
		ball += pace_of * slice
		_hit_walls()
		_hit_paddles()
		if _hit_crabs() or _in_hole(): break
	trail.append(ball)
	if trail.size() > 14: trail.remove_at(0)
	if _spat and pace_of.y > 0.0: _spat = false
	if stage == "play" and ball.y > MOUTH and not _spat: _eat()


func _bounce(normal: Vector2, spring: float) -> void:
	var into := pace_of.dot(normal)
	if into < 0.0: pace_of -= normal * into * (1.0 + spring)


func _hit_walls() -> void:
	for wall in _walls:
		for index in wall.size() - 1:
			var near := Geometry2D.get_closest_point_to_segment(ball, wall[index], wall[index + 1])
			var gap := ball - near
			if gap.length() < BALL and gap.length() > 0.001:
				ball = near + gap.normalized() * BALL
				_bounce(gap.normalized(), 0.5)


func _hit_paddles() -> void:
	# On the way up from its mouth the pearl passes between the paddles.
	if _spat: return
	for side in 2:
		var near := Geometry2D.get_closest_point_to_segment(ball, PIVOTS[side], tip(side))
		var gap := ball - near
		if gap.length() >= BALL + 7.0 or gap.length() < 0.001: continue
		var normal := gap.normalized()
		if normal.y > 0.2: continue
		ball = near + normal * (BALL + 7.0)
		var rising: bool = up[side] and turns[side] > RAISED + 0.01
		var reach := near.distance_to(PIVOTS[side])
		_bounce(normal, 0.28)
		# Nothing may come to rest in the notch where a paddle meets its rail.
		if pace_of.length() < 60.0: pace_of.x += 80.0 if side == 0 else -80.0
		if rising:
			var kick := FLIP_SPEED * reach * 0.62
			pace_of = pace_of.slide(normal) * 0.55 + normal * maxf(pace_of.dot(normal), kick)
			if clock - flick_at > 0.12:
				flick_at = clock
				sound(LATCH)
		# A pearl that only rolls off a paddle has not been played.
		if touched and (rising or live):
			live = rising and aimed[side]
			if rising: rally = 0


func _hit_crabs() -> bool:
	for crab in crabs:
		var gap: Vector2 = ball - crab.at
		if gap.length() >= CRAB + BALL or gap.length() < 0.001: continue
		var normal := gap.normalized()
		ball = crab.at + normal * (CRAB + BALL)
		_bounce(normal, 0.9)
		if pace_of.length() < 460.0: pace_of = pace_of.normalized().lerp(normal, 0.5).normalized() * 460.0
		crab.hit_at = clock
		crab.way = -signf(normal.x) if absf(normal.x) > 0.2 else -crab.way
		if stage != "play" or not live: return true
		rally += 1
		sound(62 + mini(24, rally * 3))
		add_score(CRAB_PAY * mini(5, rally))
		if hole_open(): pot += HOLE_STEP
		elif not crab.lit:
			crab.lit = true
			if crabs.all(func(row: Dictionary) -> bool: return row.lit): _open()
		return true
	return false


func _open() -> void:
	open_at = clock
	pot = HOLE_PAY
	sound(84)
	say("洞打開了", true)


func _in_hole() -> bool:
	if stage != "play" or not hole_open() or ball.distance_to(HOLE) > HOLE_SIZE: return false
	won = pot
	win_at = clock
	wins += 1
	add_score(pot, "賭中 %d" % pot)
	feel(&"big", 1.3, HOLE)
	sound(CROWD)
	_shut()
	ball = HOLE + Vector2(0, HOLE_SIZE + BALL)
	pace_of = Vector2(rng.randf_range(-160, 160), 120)
	return true


func _eat() -> void:
	eaten += 1
	sound(LATCH)
	if touched: fall("被牠吃掉了", EATEN)
	else: _serve()


func _picture(into: Dictionary) -> void:
	into.ball = ball
	into.trail = trail
	into.turns = turns
	into.up = up
	into.crabs = crabs
	into.tips = [tip(0), tip(1)]
	into.pivots = PIVOTS
	into.walls = _walls
	into.hole = HOLE
	into.hole_size = HOLE_SIZE
	into.hole_open = hole_open()
	into.hole_left = clampf(1.0 - (clock - open_at) / window(HOLE_OPEN), 0.0, 1.0)
	into.pot = pot
	into.rally = rally
	into.live = live
	into.win_at = win_at
	into.won = won
	into.flick_at = flick_at
