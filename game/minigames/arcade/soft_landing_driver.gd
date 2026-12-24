extends "res://game/minigames/arcade/arcade_challenge.gd"

const View = preload("res://game/minigames/arcade/soft_landing_view.gd")
const GROUND := 559.0
const SPAWN := 280.0
## What missing the pad with the umbrella open costs, so holding the button all along never pays. The first one in a round is free.
const MISS_COST := 5
var _opened := false
var feet := Vector2.ZERO
var speed := 0.0
var canopy := false
var wind := 0.0
var pad_x := 0.0
var resting := 0.0
var cracked := false
var _gust := 0.0
var _phase := 0.0
var _anchor := 0.0


func _init() -> void:
	verb = "把傘打開，輕輕落在雲台上"
	hint = [["← →", "移動"], ["按住空白鍵", "開傘"]]
	round_seconds = 42.0
	thresholds = [40, 110, 180]
	verdicts = [
		"蛋破掉了，早餐可以吃蛋了。",
		"蛋沒有破，不過你扭到腳。",
		"落地都沒有聲音。",
		"蛋還在睡，下面的人也還在睡。",
	]
	variants = [{"id":"trade", "label":"今天順風", "blow":112.0}, {"id":"switch", "label":"風會吹回來", "blow":158.0}]
	view_script = View


func _start() -> void:
	_anchor = 640.0
	_new_jump()


func _new_jump() -> void:
	_opened = false
	cracked = false
	resting = 0.0
	canopy = false
	speed = 60.0
	feet = Vector2(rng.randf_range(570, 710), SPAWN)
	_gust = [-1, 1][rng.randi_range(0, 1)] * float(variant.blow)
	_phase = rng.randf_range(0.0, TAU)
	_anchor = 640.0 + (-1 if _anchor > 640 else 1) * rng.randf_range(122.0, 245.0)
	_drift(0)


func _drift(delta: float) -> void:
	_phase += delta * pace(0.95 + heat() * 1.45)
	pad_x = _anchor + sin(_phase) * 80.0
	wind = _gust * (0.65 + heat() * 0.35)
	if variant.id == "switch" and feet.y > 395:
		wind *= -1.0


func radius() -> float:
	return window(128.0 - 57.0 * heat())


func gentle() -> bool:
	return speed <= window(147.0)


func _warm_up(_delta: float) -> void:
	var t := smoothstep(0.0, 2.2, clock)
	feet = Vector2(lerpf(640.0, pad_x, t), lerpf(SPAWN, GROUND, t))
	canopy = clock > 0.48 and t < 1


func _advance(delta: float) -> void:
	if resting > 0.0:
		resting += delta
		if resting > 0.64:
			_new_jump()
		return
	if not canopy and held(&"action"):
		sound(68)
	canopy = held(&"action")
	_opened = _opened or canopy
	# Limit the final integration step so braking after impact cannot save an egg.
	while delta > 0.00001 and feet.y < GROUND:
		var dt := minf(delta, 1.0 / 60.0)
		delta -= dt
		_drift(dt)
		var terminal := pace(99.0 if canopy else 358.0 + 80.0 * heat())
		speed = move_toward(speed, terminal, dt * (1130.0 if canopy else 430.0))
		var drift := wind if canopy else wind * 0.18
		feet.x = clampf(feet.x + (axis() * 344.0 + drift) * dt, 167, 1113)
		feet.y = minf(GROUND, feet.y + speed * dt)
	if feet.y >= GROUND:
		cracked = not gentle()
		canopy = false
		var error := absf(feet.x - pad_x)
		if cracked or error > radius():
			stumble(_fine("變荷包蛋了！" if cracked else "踩空了！", misses > 0 and _opened))
		else:
			resting = 0.001
			reward(15 if error <= 37 else 10, "很穩！", 82 if error <= 37 else 73)


func _resume_play() -> void:
	_new_jump()


func _picture(into: Dictionary) -> void:
	into.feet = feet
	into.pad_x = pad_x
	into.radius = radius()
	into.speed = speed
	into.gentle = gentle()
	into.open = canopy
	into.wind = wind
	into.resting = resting
	into.cracked = cracked


func _fine(word: String, charged: bool) -> String:
	if not charged:
		return word
	add_score(-MISS_COST)
	return "%s−%d" % [word, MISS_COST]
