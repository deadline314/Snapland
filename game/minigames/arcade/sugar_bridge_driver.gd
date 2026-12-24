extends "res://game/minigames/candy/plant_driver.gd"
## 拉糖過料: hold to throw a sugar rope at the next hook and swing on it, let go
## to fly. Hot sugar balls hang between the hooks; they only count once they are
## dropped in a hopper, and a fall into the syrup loses the whole armful.
##
## Halfway through the syrup rises and the good hooks are further apart.

const View = preload("res://game/minigames/arcade/sugar_bridge_view.gd")
const GRAVITY := 1050.0
const ROPE_MIN := 130.0
const REEL := 70.0
const DRIVE := 300.0
const TOP_SPEED := 860.0
const REACH := 390.0
## More than this he cannot carry, so waiting for ever is not a plan.
const ARMS := 8
const GRAB := 46.0
const MOUTH := 118.0
const BURNT := 1.7
const BURN_FINE := 50
## The rope has to be wound up again before the next throw; held down, it goes by itself.
const WIND := 0.3
const HOPPER_EVERY := 4
const NEW_HOOK := 5
const RUST_SECONDS := 1.15

var at := Vector2.ZERO
var speed := Vector2.ZERO
var hooks: Array[Dictionary] = []
## Each ball: {"at", "gap", "taken"}.
var balls: Array[Dictionary] = []
var hoppers: Array[Dictionary] = []
var tied := -1
var rope := 0.0
var tied_at := -99.0
var let_go_at := -99.0
## Hanging by itself after a rescue; the first press takes over.
var idle_hang := true
var armful := 0
var best_hook := 0
var bank_at := -99.0
var banked := 0
var last_hook := 0
var flood_said := false
## Left edge of the picture, following at an easy pace.
var camera := 0.0


func _init() -> void:
	verb = "盪過去"
	hint = [["按住", "丟糖繩"], ["放開", "飛出去"]]
	round_seconds = 50.0
	thresholds = [450, 850, 1250]
	verdicts = ["你現在變成一支棒棒糖。", "有送到幾顆，你的袖子在冒煙。", "領班說，繩子不用還他了。", "吊車司機今天可以請假了。"]
	variants = [
		{"id": "steady", "label": "鉤子都很牢", "rust": 0.0, "gap": 300.0},
		{"id": "rust", "label": "有些鉤子生鏽了", "rust": 0.34, "gap": 280.0},
	]
	participation_buttons = [&"action"]
	score_label = "過料"
	view_script = View


func _set_up(_choice: Dictionary) -> void:
	hooks.clear()
	balls.clear()
	hoppers.clear()
	armful = 0
	best_hook = 0
	last_hook = 0
	bank_at = -99.0
	let_go_at = -99.0
	flood_said = false
	hooks.append({"at": Vector2(300, 210), "rust": false, "broke_at": -99.0})
	while hooks.size() < 8: _add_hook()
	_hang(0)
	camera = _view_goal()


func _view_goal() -> float:
	return (hooks[tied].at.x if tied >= 0 else at.x) - 430.0


func _add_hook() -> void:
	var index := hooks.size()
	var from: Vector2 = hooks[index - 1].at
	var far := minf(1.0, index / 26.0)
	var gap := float(variant.gap) + rng.randf_range(-20.0, 40.0) + 60.0 * far
	var next := from + Vector2(gap, 0)
	next.y = rng.randf_range(178.0, 268.0)
	hooks.append({"at": next, "rust": index > 3 and rng.randf() < float(variant.rust) * (0.6 + far), "broke_at": -99.0})
	var middle := (from + next) * 0.5
	if index % HOPPER_EVERY == 0:
		hoppers.append({"at": Vector2(middle.x, rng.randf_range(350.0, 430.0)), "used": false})
		return
	var count := 1 + rng.randi() % 3
	var height := rng.randf_range(330.0, 470.0)
	for step in count:
		var share := (step - (count - 1) * 0.5)
		balls.append({"at": Vector2(middle.x + share * 58.0, height - 26.0 * (1.0 - absf(share))), "taken": false})


func _hang(index: int) -> void:
	tied = index
	last_hook = index
	rope = 190.0
	var from: Vector2 = hooks[index].at
	at = from + Vector2.from_angle(PI * 0.5 + 0.75) * rope
	speed = Vector2.ZERO
	tied_at = clock
	idle_hang = true


func syrup() -> float:
	return 640.0 - 70.0 * smoothstep(0.5, 0.58, heat())


func _warm_up(delta: float) -> void:
	_move(delta)


func _push(_button: StringName) -> void:
	if idle_hang and tied >= 0:
		idle_hang = false
		tied_at = clock
		return
	if clock - let_go_at > WIND: _throw()


func _lift(_button: StringName) -> void:
	if tied < 0 or idle_hang: return
	tied = -1
	let_go_at = clock
	sound(1)


## The rope finds the hook that carries him furthest among those in reach.
func aim() -> int:
	var found := -1
	for index in hooks.size():
		var way: Vector2 = hooks[index].at - at
		if hooks[index].broke_at > 0.0 or way.y > -40.0 or way.length() > REACH * (1.2 if assisted else 1.0): continue
		if way.x < -60.0: continue
		if found < 0 or way.x > hooks[found].at.x - at.x: found = index
	return found


func _throw() -> void:
	var index := aim()
	if index < 0: return
	tied = index
	last_hook = index
	rope = maxf(ROPE_MIN, at.distance_to(hooks[index].at))
	tied_at = clock
	sound(2)
	if index > best_hook:
		best_hook = index
		add_score(NEW_HOOK)
	while hooks.size() < index + 8: _add_hook()


func _play(delta: float) -> void:
	if not flood_said and heat() >= 0.5:
		flood_said = true
		say("糖漿漲上來了", false)
		sound(0)
	_move(delta)
	if tied < 0 and holding(&"action") and clock - let_go_at > WIND: _throw()
	_pick()
	if at.y > syrup(): _burn()


func _move(delta: float) -> void:
	camera = lerpf(camera, _view_goal(), 1.0 - exp(-4.5 * delta))
	var slice := delta / (1.22 if assisted else 1.0)
	var hops := maxi(1, ceili(slice / 0.004))
	var bit := slice / hops
	for hop in hops:
		speed.y += GRAVITY * bit
		if tied >= 0 and not idle_hang:
			if speed.x > -40.0: speed.x += DRIVE * bit
			rope = maxf(ROPE_MIN, rope - REEL * bit)
		speed = speed.limit_length(TOP_SPEED)
		at += speed * bit
		if tied < 0: continue
		var out: Vector2 = at - hooks[tied].at
		if out.length() <= rope: continue
		var line := out.normalized()
		at = hooks[tied].at + line * rope
		var pull := speed.dot(line)
		if pull > 0.0: speed -= line * pull
	if tied >= 0 and not idle_hang and hooks[tied].rust and clock - tied_at > window(RUST_SECONDS):
		hooks[tied].broke_at = clock
		tied = -1
		let_go_at = clock
		say("鉤子斷了", false)
		sound(0)
		feel(&"near", 1.0)


func _pick() -> void:
	for ball in balls:
		if armful < ARMS and not ball.taken and at.distance_to(ball.at) < GRAB * (1.3 if assisted else 1.0):
			ball.taken = true
			armful += 1
			sound(3)
			feel(&"hit", 0.5)
			if armful == ARMS: say("抱不動了", false)
	for hopper in hoppers:
		if hopper.used or absf(at.x - hopper.at.x) > 40.0: continue
		if absf(at.y - hopper.at.y) > MOUTH * (1.25 if assisted else 1.0):
			continue
		if armful == 0: continue
		hopper.used = true
		banked = armful
		bank_at = clock
		add_score(pay(armful), "過料 %d 顆" % armful)
		if armful >= 5: feel(&"big")
		sound(3)
		armful = 0


static func pay(count: int) -> int:
	return 24 * count + 5 * count * count


func _burn() -> void:
	armful = 0
	tied = -1
	fine(BURN_FINE)
	blunder("你熟了，扣 %d 分" % BURN_FINE, BURNT, Vector2(at.x, syrup()))


func _back() -> void:
	# He comes up on the last sound hook at or behind the place he fell.
	var index := last_hook
	while index > 0 and hooks[index].broke_at > 0.0: index -= 1
	_hang(index)


func _picture(into: Dictionary) -> void:
	into.at = at
	into.speed = speed
	into.camera = camera
	into.hooks = hooks
	into.balls = balls
	into.hoppers = hoppers
	into.tied = tied
	into.tied_at = tied_at
	into.idle_hang = idle_hang
	into.armful = armful
	into.syrup = syrup()
	into.bank_at = bank_at
	into.banked = banked
	into.aim = aim() if tied < 0 and not cut() else -1
	into.rust_seconds = window(RUST_SECONDS)
