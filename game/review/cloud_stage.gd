extends Node
## Opens another review scene on a machine without a graphics card and makes
## sure the picture is the game's own. `python tools/run_cloud_capture.py` starts
## it; the scene to show comes in SNAPLAND_STAGE_SCENE.
##
## The software Vulkan driver has no 2x edge smoothing. The game asks for it, the
## depth picture comes back empty, and the lens blurs everything as if it were far
## away. The stage photographs a box to find that out and gives every view that
## asked for 2x the 4x the driver does have. A real graphics card passes the
## first check and nothing is changed.
##
## Prints one line the tool waits for: STAGE_READY {"frame", "device", "smoothing"}.

const PROBE_SIZE := Vector2i(64, 64)
const PROBE_DISTANCE := 8.0
const PROBE_REACH := 20.0
## Paints how far away the depth picture says each pixel is.
const PROBE_SHADER := "shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
uniform float reach;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
void fragment() {
	vec4 hit = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depth_map, SCREEN_UV, 0.0).r, 1.0);
	ALBEDO = vec3(clamp(-hit.z / hit.w / reach, 0.0, 1.0));
}"

var _views: Array[Viewport] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene := OS.get_environment("SNAPLAND_STAGE_SCENE")
	if not ResourceLoader.exists(scene):
		_refuse("SNAPLAND_STAGE_SCENE must name a scene; got '%s'" % scene)
		return
	if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "forward_plus":
		_refuse("the picture would not be the game's own: it needs forward_plus, this run has '%s'" % RenderingServer.get_current_rendering_method())
		return
	var smoothing := "2x"
	if not await _depth_reads(Viewport.MSAA_2X):
		smoothing = "4x"
		if not await _depth_reads(Viewport.MSAA_4X):
			_refuse("the driver gives no depth picture, so depth of field would be wrong")
			return
		_watch_views()
	# The stage stays behind to look after the views; the scene becomes the current one.
	get_tree().current_scene = null
	print("STAGE_READY ", JSON.stringify({
		"frame": Engine.get_process_frames(), "device": RenderingServer.get_video_adapter_name(), "smoothing": smoothing,
	}))
	var error := get_tree().change_scene_to_file(scene)
	if error != OK: _refuse("could not open %s (%s)" % [scene, error_string(error)])


func _refuse(reason: String) -> void:
	push_error("STAGE_REFUSED: " + reason)
	get_tree().quit(1)


## Photographs a box at a known distance and reads that distance back.
func _depth_reads(smoothing: Viewport.MSAA) -> bool:
	var view := SubViewport.new()
	view.size = PROBE_SIZE
	view.own_world_3d = true
	view.msaa_3d = smoothing
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	view.add_child(air)
	var lens := Camera3D.new()
	view.add_child(lens)
	lens.make_current()
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.scale = Vector3.ONE * 4.0
	box.position = Vector3(0, 0, -PROBE_DISTANCE - 2.0)
	view.add_child(box)
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = PROBE_SHADER
	paint.set_shader_parameter("reach", PROBE_REACH)
	var reader := MeshInstance3D.new()
	reader.mesh = QuadMesh.new()
	reader.material_override = paint
	reader.position = Vector3(0, 0, -1)
	view.add_child(reader)
	for frame in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var seen := view.get_texture().get_image().get_pixel(PROBE_SIZE.x / 2, PROBE_SIZE.y / 2)
	view.queue_free()
	# The view hands its picture over ready for a screen; the distance was painted linear.
	return absf(seen.srgb_to_linear().r * PROBE_REACH - PROBE_DISTANCE) < 1.0


## Every view that is open, and every one opened later.
func _watch_views() -> void:
	_views = [get_tree().root]
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is SubViewport: _views.append(node))
	RenderingServer.frame_pre_draw.connect(_mend_smoothing)


func _mend_smoothing() -> void:
	for index in range(_views.size() - 1, -1, -1):
		if not is_instance_valid(_views[index]): _views.remove_at(index)
		elif _views[index].msaa_3d == Viewport.MSAA_2X: _views[index].msaa_3d = Viewport.MSAA_4X
