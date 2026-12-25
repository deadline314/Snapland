extends MeshInstance3D
## Holds the full-screen finish in front of a camera and feeds it the grade the
## world blends for the walker's position. See lens_finish.gdshader.

const FINISH = preload("res://game/world/lens_finish.gdshader")
const LongLens = preload("res://game/world/long_lens.gd")
const GRADE_KEYS := ["shadow_tint", "light_tint", "tint_strength", "contrast", "vignette"]

var finish: ShaderMaterial
var _depth := -1.0
var _height := -1.0
## The frame a photograph borrowed the focus for.
var _pulled := -1


func _init() -> void:
	name = "LensFinish"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mesh = quad
	finish = ShaderMaterial.new()
	finish.shader = FINISH
	# Drawn before every other transparent thing that must stay crisp (labels).
	finish.render_priority = -128
	material_override = finish
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	# The vertex shader ignores the transform: never cull it.
	custom_aabb = AABB(Vector3.ONE * -10000.0, Vector3.ONE * 20000.0)
	position = Vector3(0, 0, -2)


func grade(target: Dictionary) -> void:
	for key: String in GRADE_KEYS:
		if target.has(key): finish.set_shader_parameter(key, target[key])


## `level` is a RenderQuality profile: low keeps the grade and drops the blur.
func apply_quality(level: Dictionary) -> void:
	finish.set_shader_parameter("blur", float(level.get("lens_blur", 1.0)))
	finish.set_shader_parameter("grain", 0.02 if float(level.get("lens_blur", 1.0)) > 0.0 else 0.0)


## Follows whichever lens is live, so a story shot pulls focus to its own subject
## and a close shot has a shallower field than the walking view.
func _process(_delta: float) -> void:
	if _pulled == Engine.get_process_frames(): return
	var lens := get_viewport().get_camera_3d() as LongLens
	if lens == null or (lens.focus_depth == _depth and lens.size == _height): return
	_depth = lens.focus_depth
	_height = lens.size
	_focus(_depth, clampf(_height * 0.36, 1.4, 5.0), clampf(_height * 0.9, 5.0, 13.0))


## A photograph shares this pass: its lens stands close, so for one exposure the
## focus belongs to whoever is in the picture. A picture of a whole place keeps more
## of it `sharp`.
func pull_focus(depth: float, sharp := 2.4, ramp := 16.0) -> void:
	_focus(depth, sharp, ramp)
	_depth = -1.0
	_pulled = Engine.get_process_frames()


func _focus(depth: float, sharp: float, ramp: float) -> void:
	finish.set_shader_parameter("focus_depth", depth)
	finish.set_shader_parameter("sharp_range", sharp)
	finish.set_shader_parameter("blur_ramp", ramp)
