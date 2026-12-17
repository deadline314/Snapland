extends "res://game/minigames/arcade/arcade_view.gd"
## Stage coordinates, not button state, drive the feet. Present may run
## twice in one tick (input and simulation) or many times between paints.
## Travel is sampled once per advancing clock, before any decorative lean.
const TOP_CADENCE := 2.5 # complete strides / second
const MAX_SPEED := 1700.0
const RESTART := 0.3
var stride_active := false
var stride_view := "front"
var stride_phase := 0.0
var stride_elevation := 0.0
var _stride_scale: float
var _ground := Vector2.ZERO
var _sample_time := -1.0
var _walking_stage := ""


func _init(unit: float = 3.0) -> void:
	super()
	_stride_scale = unit


## Return the actual floor point, excluding jump height. On a moving belt
## or a scrolling stage use travelled floor distance, not the camera.
func _track() -> Vector2:
	return Vector2.ZERO


func present(next_state: Dictionary, reduced: bool) -> void:
	super.present(next_state, reduced)
	var at := _track()
	var tick := now - _sample_time
	var stage := str(state.get("stage", ""))
	var delta := at - _ground
	if not at.is_finite() or not is_finite(now):
		_sample_time = -1.0
		_rest()
		return
	if reduced or _sample_time < 0.0 or stage != _walking_stage or stage not in ["ready", "play"] \
		or tick < 0.0 or tick > RESTART:
		stride_phase = 0.0
		_rest()
	elif tick == 0.0:
		return
	else:
		var distance := delta.length()
		if distance < 0.004 or distance > tick * MAX_SPEED + 1.0:
			_rest()
		else:
			_advance(delta, distance, tick)
	_ground = at
	_walking_stage = stage
	_sample_time = now


func _advance(displacement: Vector2, distance: float, tick: float) -> void:
	var facing := posmod(roundi(atan2(displacement.x, displacement.y) * 4.0 / PI), 8)
	stride_view = Visitor.Steps.VIEWS[facing]
	var cycles := distance / (_stride_scale * Visitor.STRIDE)
	var advance := minf(cycles, TOP_CADENCE * tick)
	stride_active = true
	stride_phase = fposmod(stride_phase + advance, 1.0)
	# The fastest cloud games can cover ten body lengths in one second.
	# Take longer airborne bounds instead of flashing through twelve loops.
	var airborne := 1.0 - advance / cycles
	var arc := cos(stride_phase * TAU)
	stride_elevation = _stride_scale * 4.2 * airborne * arc * arc


func _rest() -> void:
	stride_active = false
	stride_elevation = 0.0


func stride_side() -> int:
	return -1 if stride_view == "left" else 1


func runner(carry := false, startled := false) -> Texture2D:
	var frame := Visitor.Steps.exposure(stride_phase, 1.0)
	return player_art.travel(stride_view, frame, carry, startled)
