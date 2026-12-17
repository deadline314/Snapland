extends "res://game/minigames/arcade/arcade_view.gd"
const Stride = preload("res://game/minigames/visitor_stride.gd")
var _gait: Stride
var stride_active: bool:
	get: return _gait.active
var stride_view: String:
	get: return _gait.view
var stride_elevation: float:
	get: return _gait.lift
var stride_phase: float:
	get: return _gait.phase


func _init(unit: float = 3.0) -> void:
	super()
	_gait = Stride.new(unit / Visitor.SOURCE_SCALE, 1700.0)


## Return the actual floor point, excluding jump height. On a moving belt
## or a scrolling stage use travelled floor distance, not the camera.
func _track() -> Vector2:
	return Vector2.ZERO


func present(next_state: Dictionary, reduced: bool) -> void:
	super.present(next_state, reduced)
	_gait.sample(_track(),now,reduced,str(state.get("stage","")))


func stride_side() -> int:
	return -1 if stride_view == "left" else 1


func runner(carry := false, startled := false) -> Texture2D:
	return player_art.travel(stride_view, _gait.exposure(), carry, startled)
