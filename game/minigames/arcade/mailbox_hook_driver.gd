extends "res://game/minigames/harbor/harbor_driver.gd"
## 撈郵筒: a hook swings under the boat. One press lets it go, whatever it hits
## comes up as slowly as it weighs. A second press cuts the catch loose, which
## is the whole decision: an iron boot takes as long as a mailbox.
##
## Mines look like mailboxes in bad light. From half time a shark follows every
## catch up and takes it at the last metre if the haul is slow.

const TOP := Vector2(640, 236)
const REST := 44.0
const SWING := 1.12
const SPEED := 1.75
const SHOOT := 620.0
const EMPTY := 900.0
const DEPTH := 640.0
const SIDE := Rect2(70, 236, 1140, 410)
const GRAB := 16.0
## radius, reel speed, pay
const GOODS := {
	"mailbox": [32.0, 250.0, 60], "bottle": [17.0, 620.0, 35], "safe_side": [36.0, 105.0, 150],
	"boot": [24.0, 185.0, 5], "sea_mine": [30.0, 420.0, 0],
}
const BLAST := 1.5
const SHARK := 205.0

var angle := 0.0
var reach := REST
var state := "swing"
var catches: Dictionary = {}
var goods: Array[Dictionary] = []
var cut_at := -99.0
var cut_kind := ""
var cut_spot := Vector2.ZERO
var landed_at := -99.0
var landed := ""
var shark := Vector2(-300, 520)
var shark_way := 1.0
var bit_at := -99.0
var hauled := 0
var _swing := 0.0
var _shark_in := false


func _init() -> void:
	verb = "放下鉤子撈郵筒，不值錢就剪掉"
	hint = [["空白鍵", "放鉤，再按剪線"]]
	round_seconds = 55.0
	thresholds = [200, 520, 900]
	verdicts = ["你撈到水雷，它也嚇了一跳。", "郵差說他明年再來收信。", "信都濕掉了，還是有人把它看完。", "現在海底沒有郵筒可以寄信了。"]
	variants = [
		{"id": "still", "label": "海底很安靜", "drift": 0.0, "mines": 3},
		{"id": "current", "label": "底下的水流會搬動東西", "drift": 26.0, "mines": 2},
	]
	participation_buttons = [&"action"]
	score_label = "撈到"
	view_script = load("res://game/minigames/arcade/mailbox_hook_view.gd")


func _start() -> void:
	angle = 0.0
	reach = REST
	state = "swing"
	catches = {}
	goods.clear()
	cut_at = -99.0
	landed_at = -99.0
	bit_at = -99.0
	hauled = 0
	_swing = 0.0
	_shark_in = false
	shark = Vector2(-300, 520)
	for kind in ["mailbox", "mailbox", "mailbox", "bottle", "bottle", "safe_side", "boot", "boot"]: _sink(kind)
	for index in int(variant.mines): _sink("sea_mine")


func _sink(kind: String) -> void:
	var at := Vector2.ZERO
	var room: float = GOODS[kind][0] + 48.0
	for tries in 60:
		var deep := rng.randf_range(0.55, 1.0) if kind == "safe_side" else rng.randf()
		at = Vector2(rng.randf_range(150, 1130), lerpf(400, 612, deep))
		if absf(angle_to(at)) > SWING - 0.06: continue
		var clear := true
		for other in goods:
			if other.at.distance_to(at) < room + GOODS[other.kind][0]: clear = false
		if clear: break
	goods.append({"kind": kind, "at": at, "way": 1.0 if rng.randf() < 0.5 else -1.0, "born": clock})


func angle_to(at: Vector2) -> float:
	return atan2(at.x - TOP.x, at.y - TOP.y)


func hook() -> Vector2:
	return TOP + Vector2(sin(angle), cos(angle)) * reach


func _warm_up(delta: float) -> void:
	_rock(delta)


func _rock(delta: float) -> void:
	_swing += delta * SPEED * lerpf(1.0, 1.35, heat() if stage == "play" else 0.0) * (0.85 if assisted else 1.0)
	angle = sin(_swing) * SWING


func _advance(delta: float) -> void:
	for piece in goods:
		piece.at.x += piece.way * float(variant.drift) * delta
		if piece.at.x < 130.0 or piece.at.x > 1150.0: piece.way = signf(640.0 - piece.at.x)
	_prowl(delta)
	if down(): return
	match state:
		"swing": _rock(delta)
		"out":
			reach += SHOOT * delta
			var tip := hook()
			for index in goods.size():
				if goods[index].at.distance_to(tip) < GOODS[goods[index].kind][0] + GRAB * (1.35 if assisted else 1.0):
					_take(index)
					return
			if reach > DEPTH or not SIDE.has_point(tip): state = "back"
		"back":
			reach = maxf(REST, reach - EMPTY * delta)
			if reach <= REST: state = "swing"
		"haul":
			reach = maxf(REST, reach - pull() * delta)
			if reach <= REST + 6.0: _land()


func pull() -> float:
	return float(GOODS[catches.kind][1]) if not catches.is_empty() else EMPTY


func _take(index: int) -> void:
	catches = goods[index]
	goods.remove_at(index)
	state = "haul"
	sound(40 if catches.kind in ["safe_side", "boot"] else 58)
	if catches.kind == "sea_mine": say("這個不是郵筒", false)


func _push(button: StringName) -> void:
	if button != &"action" or down(): return
	if state == "swing":
		state = "out"
		sound(SPLASH)
	elif state == "haul" and reach < DEPTH:
		cut_at = clock
		cut_kind = catches.kind
		cut_spot = hook()
		sound(LATCH)
		# It sinks back to where it was. A mine cut in time is a mine avoided.
		_sink(cut_kind)
		catches = {}
		state = "back"


func _land() -> void:
	var kind: String = catches.kind
	var pay: int = GOODS[kind][2]
	catches = {}
	state = "swing"
	reach = REST
	if kind == "sea_mine":
		sound(THUNDER)
		_sink(kind)
		fall("在臉上爆炸了", BLAST)
		return
	landed = kind
	landed_at = clock
	hauled += 1
	_sink(kind)
	if not earns(): return
	add_score(pay, {"mailbox": "一箱信", "bottle": "瓶中信", "safe_side": "保險箱", "boot": "靴子"}[kind])
	sound(64 + mini(18, pay / 8))
	if pay >= 150: feel(&"big", 1.0, TOP)


## The shark is a clock with teeth: it only wants what is already on the hook.
func _prowl(delta: float) -> void:
	if heat() < 0.45: return
	if not _shark_in:
		_shark_in = true
		shark = Vector2(-160, 470)
		sound(CROWD)
	var goal := Vector2(640 + 520 * shark_way, 470)
	var speed := 120.0
	if state == "haul" and clock - bit_at > 6.0 and not catches.is_empty() and catches.kind != "sea_mine":
		goal = hook()
		speed = pace(SHARK)
		if shark.distance_to(goal) < 46.0:
			bit_at = clock
			catches = {}
			state = "back"
			sound(LATCH)
			add_mistake("被鯊魚咬走了")
			return
	elif absf(shark.x - goal.x) < 30.0: shark_way = -shark_way
	var step := shark.direction_to(goal) * speed * delta
	shark += step
	if absf(step.x) > 0.2: shark_way = signf(step.x) if state == "haul" else shark_way


func _picture(into: Dictionary) -> void:
	into.angle = angle
	into.reach = reach
	into.top = TOP
	into.hook = hook()
	into.state = state
	into.catches = catches
	into.goods = goods
	into.cut_at = cut_at
	into.cut_kind = cut_kind
	into.cut_spot = cut_spot
	into.landed_at = landed_at
	into.landed = landed
	into.shark = shark
	into.shark_way = shark_way
	into.shark_in = _shark_in
	into.bit_at = bit_at
	into.effort = clampf(1.0 - pull() / 620.0, 0.0, 1.0) if state == "haul" else 0.0
