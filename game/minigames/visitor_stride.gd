extends RefCounted
## The floor point can be in stage pixels or world units. Register once
## per advancing model timestamp. No delta is taken from rendering time.
const Steps := preload("res://game/world/boardwalk_steps.gd")
const Renderer := preload("res://game/world/avatar_renderer.gd")
const SOURCE_STRIDE := 182.94 # paired source contacts in a 280 by 360 drawing
const TOP_CADENCE := 2.5
const RESTART := 0.3
var active := false
var view := "front"
var phase := 0.0
var lift := 0.0
var distance := 0.0
var _scale: float
var _speed_limit: float
var _ground := Vector2.ZERO
var _sample_time := -1.0
var _stage := ""


func _init(units_per_pixel: float, speed_limit: float) -> void:
	_scale = units_per_pixel
	_speed_limit = speed_limit


func sample(at: Vector2, now: float, reduced: bool, stage := "play") -> void:
	if not at.is_finite() or not is_finite(now):
		reset()
		return
	var tick := now - _sample_time
	if reduced or _sample_time < 0.0 or stage != _stage or stage not in ["ready","play"] \
			or tick < 0.0 or tick > RESTART:
		reset()
	elif tick == 0.0:
		return
	else:
		var delta := at - _ground
		var amount := delta.length()
		if amount < minf(0.004, _scale * 0.01) or amount > tick * _speed_limit + 2.0 * _scale:
			active = false
			lift = 0.0
		else:
			distance += amount
			view = direction(delta)
			var cycles := amount / (SOURCE_STRIDE * _scale)
			var advance := minf(cycles, TOP_CADENCE * tick)
			phase = fposmod(phase + advance, 1.0)
			active = true
			# A sprint covers the extra ground in flight at mid-stride.
			var arc := cos(phase * TAU)
			lift = _scale * 25.2 * (1.0 - advance / cycles) * arc * arc
	_ground = at
	_sample_time = now
	_stage = stage


func reset() -> void:
	_sample_time = -1.0
	active = false
	distance = 0.0
	phase = 0.0
	lift = 0.0


func exposure() -> int:
	return Steps.exposure(phase, 1.0)


static func direction(delta: Vector2) -> String:
	if not delta.is_finite() or delta.is_zero_approx(): return "front"
	return Steps.VIEWS[posmod(roundi(atan2(delta.x, delta.y) * 4.0 / PI), Steps.VIEWS.size())]


## Request just this whole pose. The renderer validates the paired source
## and falls back to its original walk atlas if the overlay is unavailable.
static func drawing(renderer: Renderer, appearance: Dictionary, gear: Dictionary, facing: String, step: int) -> Texture2D:
	if step < 0 or step >= Steps.KEYS:
		return renderer.texture(appearance, gear, facing, 0, "idle")
	if renderer.island_steps == null: renderer.island_steps = Steps.new()
	return renderer.texture(appearance, gear, facing, step / 2, "walk", step)
