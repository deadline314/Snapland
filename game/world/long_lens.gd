extends Camera3D
## The park's camera: a long perspective lens that keeps the orthographic
## contract the rest of the game relies on. Callers set `size` (metres of height
## in view at the subject) exactly as before; the lens turns it into the narrow
## field of view that frames the same height at `focus_depth`. Switching
## `projection` to orthogonal (the ferry prologue) leaves `size` to the engine.

## Distance from the follow camera to the plane through the walker's chest.
const FOLLOW_DEPTH := 29.4
const FOV_LIMITS := Vector2(2.0, 75.0)

var focus_depth := FOLLOW_DEPTH


static func fov_for(height: float, depth: float) -> float:
	return clampf(rad_to_deg(2.0 * atan(maxf(height, 0.01) * 0.5 / maxf(depth, 0.1))), FOV_LIMITS.x, FOV_LIMITS.y)


func _init() -> void:
	projection = PROJECTION_PERSPECTIVE
	near = 0.5
	# After every script that frames a shot this frame.
	process_priority = 1000


func _ready() -> void:
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if projection != PROJECTION_PERSPECTIVE: return
	var wanted := fov_for(size, focus_depth)
	if not is_equal_approx(fov, wanted): fov = wanted
