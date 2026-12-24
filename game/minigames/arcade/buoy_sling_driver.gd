extends "res://game/minigames/harbor/harbor_driver.gd"
## 截燈船: a boat with no rudder in a canal full of corners, and a grapple.
## Hold to throw it at the bollard on the next corner and swing, let go when
## the bow points down the next reach. Early goes into the bank, so does late.
##
## The lantern boat runs ahead. A clean corner closes the gap, a bank costs it.
## Catching it pays, and then the next one, faster, is already leaving.

const ARM := 100.0
const REACH := 300.0
const SPEED_START := 318.0
const SPEED_END := 430.0
const HULL := 17.0
const CRASH := 1.15
const CLEAN := 0.28
const GAP := 760.0
const CATCH := 70.0
const CORNER_PAY := 10
const CLEAN_PAY := 20
const PRIZE := 120
const AHEAD := 9
const GRIP := 0.55
const SWUNG := 0.6

var boat := Vector2.ZERO
var aim := Vector2.UP
## Corner points of the canal's middle line.
var points: PackedVector2Array = []
## {"at", "turn"} bollard at the inside of corner i+1.
var posts: Array[Dictionary] = []
var leg := 0
var roped := false
var gap := GAP
var caught := 0
var caught_at := -99.0
var clean_at := -99.0
var streak := 0
var wake: PackedVector2Array = []
var _bend := 0.0
## Bow angle when the rope caught: a swing is what earns the straightening and the pay.
var _caught_bow := 0.0
var _put_back := Vector2.ZERO


func _init() -> void:
	verb = "按住拋繩子，盪過彎再放開"
	hint = [["按住空白鍵", "拋繩甩尾"], ["放開", "直衝"]]
	round_seconds = 50.0
	thresholds = [180, 620, 1400]
	verdicts = ["兩岸的牆都已經認識你了。", "燈船開得很悠哉。", "它聽到你的引擎，開始跑了。", "那艘燈船現在是你的了。"]
	variants = [
		{"id": "wide", "label": "運河比較寬", "half": 128.0, "long": [470.0, 640.0]},
		{"id": "tight", "label": "運河比較窄", "half": 112.0, "long": [520.0, 720.0]},
	]
	participation_buttons = [&"action"]
	score_label = "追燈"
	view_script = load("res://game/minigames/arcade/buoy_sling_view.gd")


func half() -> float:
	return float(variant.half) + (14.0 if assisted else 0.0)


func speed() -> float:
	return pace(lerpf(SPEED_START, SPEED_END, heat() if stage == "play" else 0.0))


func _start() -> void:
	boat = Vector2.ZERO
	aim = Vector2.UP
	points = PackedVector2Array([Vector2(0, 260), Vector2(0, -430)])
	posts.clear()
	leg = 0
	roped = false
	gap = GAP
	caught = 0
	caught_at = -99.0
	clean_at = -99.0
	streak = 0
	wake.clear()
	_bend = 0.0
	while points.size() < AHEAD: _dig()


## The canal never turns back on itself: after a left it goes straight or right
## until it points north again.
func _dig() -> void:
	var last := points[-1]
	var way := points[-2].direction_to(last)
	var turn := 0.0
	if absf(_bend) > 0.1: turn = -signf(_bend) * (PI / 2.0)
	else: turn = (PI / 2.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	_bend += turn
	var next := way.rotated(turn)
	posts.append({"at": last + (next - way) * ARM, "turn": signf(turn)})
	points.append(last + next * rng.randf_range(float(variant.long[0]), float(variant.long[1])))


func leg_way(index: int) -> Vector2:
	return points[index].direction_to(points[index + 1])


## How far outside the water a spot is; negative while afloat.
func ashore(spot: Vector2) -> float:
	var near := 1e9
	for index in range(maxi(0, leg - 1), mini(points.size() - 1, leg + 3)):
		near = minf(near, spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, points[index], points[index + 1])))
	return near - (half() - HULL)


func _advance(delta: float) -> void:
	if down():
		gap += 90.0 * delta
		return
	var run := speed()
	var pull := held(&"action")
	if pull and not roped:
		var post := posts[leg]
		if boat.distance_to(post.at) < REACH and touched:
			roped = true
			_caught_bow = aim.angle()
			sound(LATCH)
	elif not pull and roped: _release_rope()
	if roped:
		var post := posts[leg]
		var arm: Vector2 = boat - post.at
		# The rope only pulls once the boat is past square with the post.
		if arm.dot(aim) > 0.0:
			arm = arm.rotated(run / maxf(40.0, arm.length()) * float(post.turn) * delta)
			boat = post.at + arm
			aim = arm.normalized().rotated(float(post.turn) * PI / 2.0)
		else: boat += aim * run * delta
	else: boat += aim * run * delta
	wake.insert(0, boat)
	if wake.size() > 40: wake.resize(40)
	gap -= (run * 0.06 if not roped else run * 0.02) * delta
	_follow()
	if ashore(boat) > 0.0:
		_beach()
		return
	if gap <= CATCH: _catch()


func _release_rope() -> void:
	roped = false
	if absf(angle_difference(_caught_bow, aim.angle())) < SWUNG: return
	var off := absf(aim.angle_to(leg_way(leg + 1)))
	# The current helps a bow that is nearly right.
	if off < 0.75: aim = aim.slerp(leg_way(leg + 1), GRIP).normalized()
	if off < window(CLEAN):
		streak += 1
		clean_at = clock
		gap -= 72.0 + 9.0 * mini(5, streak)
		if earns(): add_score(CLEAN_PAY + 5 * mini(4, streak - 1), "漂亮")
		sound(66 + mini(16, streak * 2))
	else: streak = 0


func _follow() -> void:
	var next := leg + 1
	if next >= points.size() - 1: return
	var ahead := (boat - points[next]).dot(leg_way(next))
	if ahead > half() * 0.95 and not roped:
		leg = next
		if earns(): add_score(CORNER_PAY)
		while points.size() < leg + AHEAD: _dig()


func _beach() -> void:
	roped = false
	streak = 0
	sound(THUNDER)
	gap = minf(GAP * 1.25, gap + 120.0)
	if touched: fall("撞到岸了", CRASH)
	# Put back in the middle of the reach it left, bow the right way.
	var from := points[leg]
	var to := points[leg + 1]
	if (boat - to).dot(leg_way(leg + 1)) > half() * 0.4:
		leg += 1
		from = points[leg]
		to = points[leg + 1]
		while points.size() < leg + AHEAD: _dig()
	var along := clampf((boat - from).dot(from.direction_to(to)), 0.0, maxf(0.0, from.distance_to(to) - 300.0))
	_put_back = from + from.direction_to(to) * along
	if not touched: _refloat()


func _refloat() -> void:
	boat = _put_back
	aim = leg_way(leg)
	wake.clear()


func _catch() -> void:
	caught += 1
	caught_at = clock
	gap = GAP * lerpf(0.8, 1.05, minf(1.0, caught / 4.0))
	if earns(): add_score(PRIZE + 30 * (caught - 1), "攔到了")
	feel(&"big", 1.2, Vector2(640, 380))
	sound(CROWD)


func _tick(delta: float) -> void:
	var was := down()
	super(delta)
	if was and not down(): _refloat()


func _picture(into: Dictionary) -> void:
	into.boat = boat
	into.aim = aim
	into.points = points
	into.posts = posts
	into.leg = leg
	into.roped = roped
	into.gap = gap
	into.full_gap = GAP
	into.caught = caught
	into.caught_at = caught_at
	into.clean_at = clean_at
	into.streak = streak
	into.wake = wake
	into.half = half()
	into.reach = REACH
	into.lamp = _along(gap)


## Spot on the middle line `far` ahead of the player.
func _along(far: float) -> Vector2:
	var at := boat
	for index in range(leg, points.size() - 1):
		var span := at.distance_to(points[index + 1])
		if span >= far: return at + at.direction_to(points[index + 1]) * far
		far -= span
		at = points[index + 1]
	return at
