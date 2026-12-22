extends "res://game/minigames/nightmarket/market_driver.gd"
## 傘下躲燈: cross the flooded square with no umbrella of your own. The drones
## log every face they can see, so walk under strangers' umbrellas. Strangers
## notice after a while, and close them.

const TOP := 156.0
const BOTTOM := 660.0
const LEFT_KERB := 148.0
const RIGHT_KERB := 1132.0
const WALK := 270.0
const COVER := 57.0
const NOTICE := 0.95
const PATIENCE := 2.3
const CROSS := 90
const QUICK := 60
const REEL := 40
const COLUMNS := 7

## Each: {"x", "y", "way", "pace", "look", "column", "borrowed", "shut"}.
var walkers: Array[Dictionary] = []
var player := Vector2(100, 410)
var facing := "right"
var walked := 0.0
var moving := false
var exposure := 0.0
var under := -1
var goal_right := true
var crossings := 0
var cross_at := -99.0
var reel := Vector2.INF
var reel_at := -99.0
var caught_spot := Vector2.ZERO
var shut_at := -99.0
var gust_at := -99.0
var _started := 0.0
var _next_gust := 0.0


func _init() -> void:
	verb = "躲在別人的傘下面過馬路"
	hint = [["方向鍵", "走"], ["躲在傘下", "就拍不到，不要跟太久"]]
	round_seconds = 55.0
	thresholds = [230, 600, 1000]
	verdicts = ["你的臉出現在三台螢幕上。", "有過幾趟，借你傘的人在找你。", "無人機只有拍到一排傘。", "整條街的人都願意借你傘。"]
	variants = [
		{"id": "crowd", "label": "下班時間，大家走很快", "pace": [105.0, 175.0], "gap": [165.0, 235.0]},
		{"id": "sparse", "label": "人很少，傘跟傘離很遠", "pace": [70.0, 125.0], "gap": [225.0, 300.0]},
	]
	participation_buttons = STEER_INPUT
	score_label = "跑腿費"
	view_script = load("res://game/minigames/arcade/umbrella_lights_view.gd")


func _open() -> void:
	walkers.clear()
	for column in COLUMNS:
		var speeds: Array = variant.pace
		var speed := rng.randf_range(speeds[0], speeds[1])
		var y := TOP - 60.0
		while y < BOTTOM + 60.0:
			var gap: Array = variant.gap
			walkers.append({"x": column_x(column), "y": y, "way": 1.0 if column % 2 == 0 else -1.0, "pace": speed, "look": rng.randi() % 6, "column": column, "borrowed": 0.0, "shut": -99.0, "loop": 0.0})
			y += rng.randf_range(gap[0], gap[1])
		# A column wraps by exactly its own length, so its gaps never change.
		for walker in walkers:
			if walker.column == column: walker.loop = maxf(BOTTOM - TOP + 140.0, y - TOP + 60.0)
	player = Vector2(LEFT_KERB - 46.0, 410)
	facing = "right"
	walked = 0.0
	exposure = 0.0
	goal_right = true
	crossings = 0
	cross_at = -99.0
	reel_at = -99.0
	shut_at = -99.0
	gust_at = -99.0
	_started = clock
	_next_gust = 24.0
	_drop_reel()


static func column_x(column: int) -> float:
	return lerpf(LEFT_KERB + 78.0, RIGHT_KERB - 78.0, float(column) / (COLUMNS - 1))


func _drop_reel() -> void:
	reel = Vector2(column_x(1 + rng.randi() % (COLUMNS - 2)) + rng.randf_range(-40, 40), rng.randf_range(TOP + 60, BOTTOM - 60))


func open(walker: Dictionary) -> bool:
	return clock - float(walker.shut) > 3.0


func safe(spot: Vector2) -> bool:
	return spot.x < LEFT_KERB or spot.x > RIGHT_KERB


## The open umbrella over `spot` `ahead` seconds from now, or -1.
func cover(spot: Vector2, ahead := 0.0) -> int:
	for index in walkers.size():
		var walker := walkers[index]
		if absf(float(walker.x) - spot.x) > COVER or not open(walker): continue
		if Vector2(walker.x, walker_y(walker, ahead)).distance_to(spot) < cover_size(): return index
	return -1


func cover_size() -> float:
	return COVER * (1.2 if assisted else 1.0)


func walker_y(walker: Dictionary, ahead: float) -> float:
	return float(walker.y) + float(walker.way) * speed_of(walker) * ahead


func speed_of(walker: Dictionary) -> float:
	return pace(float(walker.pace) * (1.0 + 0.4 * heat()))


func _play(delta: float) -> void:
	_stroll(delta)
	var push := way()
	moving = push != Vector2.ZERO
	var start := player
	if moving:
		player = (player + push.normalized() * WALK * delta).clamp(Vector2(60, TOP + 14), Vector2(1220, BOTTOM - 8))
		facing = ("right" if push.x > 0 else "left") if push.x != 0 else ("front" if push.y > 0 else "back")
	walked += player.distance_to(start)
	under = cover(player)
	if under >= 0 and not safe(player):
		var host := walkers[under]
		host.borrowed = float(host.borrowed) + delta
		if float(host.borrowed) > window(PATIENCE): _shut(host)
	var before := exposure
	exposure = clampf(exposure + (-delta * 2.4 if under >= 0 or safe(player) else delta / window(NOTICE)), 0.0, 1.0)
	if exposure >= 1.0:
		_catch()
		return
	if before > 0.7 and under >= 0: feel(&"near", 0.9, player)
	if player.distance_to(reel) < 34.0:
		reel = Vector2.INF
		reel_at = clock
		pay(REEL, "底片", 84)
	if (goal_right and player.x > RIGHT_KERB) or (not goal_right and player.x < LEFT_KERB): _arrive()


func _stroll(delta: float) -> void:
	for walker in walkers:
		walker.y = walker_y(walker, delta)
		walker.borrowed = maxf(0.0, float(walker.borrowed) - delta * 0.35)
		if float(walker.way) > 0.0 and float(walker.y) > BOTTOM + 70.0: walker.y = float(walker.y) - float(walker.loop)
		elif float(walker.way) < 0.0 and float(walker.y) < TOP - 70.0: walker.y = float(walker.y) + float(walker.loop)
	if stage == "play" and play_time > _next_gust:
		_next_gust += 13.0
		gust_at = clock
		say("風變大了", false)
		# The gust turns every fifth umbrella inside out.
		for index in walkers.size():
			if index % 5 == 2: walkers[index].shut = clock


func _shut(host: Dictionary) -> void:
	host.shut = clock
	host.borrowed = 0.0
	shut_at = clock
	say("你去買一把啦", false)
	sound(128)


func _arrive() -> void:
	crossings += 1
	cross_at = clock
	var quick := roundi(QUICK * clampf(1.0 - (clock - _started - 4.5) / window(8.0), 0.0, 1.0))
	goal_right = not goal_right
	_started = clock
	if quick > 40: feel(&"big")
	pay(CROSS + quick, "過了 %d 趟" % crossings, 74 + mini(crossings, 10))
	if not reel.is_finite(): _drop_reel()


func _catch() -> void:
	caught_spot = player
	exposure = 0.0
	player = Vector2(LEFT_KERB - 46.0 if goal_right else RIGHT_KERB + 46.0, 410)
	_started = clock + 1.6
	if stage == "play": blunder("臉被拍到了", 1.6)


func _dazed(delta: float) -> void:
	moving = false
	_stroll(delta)


func _demo(_delta: float) -> void:
	# Step off the kerb when an umbrella is about to pass, and walk with it.
	var ahead := Vector2(column_x(0), player.y)
	var host := cover(ahead, 0.25)
	if under >= 0 and not safe(player):
		var along := float(walkers[under].y) - player.y
		act(&"right", player.x < column_x(0))
		act(&"down", along > 4.0)
		act(&"up", along < -4.0)
	else: act(&"right", host >= 0)


func _show(into: Dictionary) -> void:
	into.walkers = walkers
	into.player = player
	into.facing = facing
	into.walked = walked
	into.moving = moving
	into.exposure = exposure
	into.under = under
	into.goal_right = goal_right
	into.crossings = crossings
	into.cross_at = cross_at
	into.reel = reel
	into.reel_at = reel_at
	into.caught_spot = caught_spot
	into.shut_at = shut_at
	into.gust_at = gust_at
	into.patience = window(PATIENCE)
