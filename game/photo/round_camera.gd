extends SubViewport
## Takes the pictures of a minigame round. It looks at the same canvas as the
## screen, in the same frame, but not at the interface (game/ui/photo_sheet.gd).
## The screen itself is never touched, so nothing can flicker; the cost is one
## more pass over the flat picture, because rooms in 3D are not drawn again.

const Sheet = preload("res://game/ui/photo_sheet.gd")

var _canvas := RID()


func _init() -> void:
	name = "RoundCamera"
	size = Vector2i(2, 2)
	disable_3d = true
	gui_disable_input = true
	handle_input_locally = false
	canvas_cull_mask = 0xffffffff & ~Sheet.LAYER
	render_target_update_mode = SubViewport.UPDATE_DISABLED


## Point the camera at the canvas `subject` is drawn on. Whatever else lies on
## that canvas beside it (key hints, notes, menus) stays out of the picture.
func aim(subject: Control) -> void:
	var screen := subject.get_viewport()
	var picture := Vector2i(screen.get_texture().get_size())
	if size != picture: size = picture
	canvas_item_default_texture_filter = screen.canvas_item_default_texture_filter
	canvas_item_default_texture_repeat = screen.canvas_item_default_texture_repeat
	snap_2d_transforms_to_pixel = screen.snap_2d_transforms_to_pixel
	snap_2d_vertices_to_pixel = screen.snap_2d_vertices_to_pixel
	msaa_2d = screen.msaa_2d
	use_hdr_2d = screen.use_hdr_2d
	global_canvas_transform = screen.get_final_transform()
	var canvas := subject.get_canvas()
	if canvas != _canvas:
		_let_go()
		RenderingServer.viewport_attach_canvas(get_viewport_rid(), canvas)
		_canvas = canvas
	var layer := subject.get_canvas_layer_node()
	RenderingServer.viewport_set_canvas_transform(get_viewport_rid(), canvas, layer.get_final_transform() if layer != null else screen.canvas_transform)
	for beside in subject.get_parent().get_children():
		if beside is CanvasItem and beside != subject: Sheet.keep_out(beside)


## The picture as this frame shows it; null when `subject` went away meanwhile.
func shoot(subject: Control) -> Image:
	aim(subject)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	return get_texture().get_image() if is_inside_tree() and is_instance_valid(subject) else null


## Give the memory back between rounds.
func rest() -> void:
	_let_go()
	size = Vector2i(2, 2)


func _let_go() -> void:
	if _canvas.is_valid(): RenderingServer.viewport_remove_canvas(get_viewport_rid(), _canvas)
	_canvas = RID()


func _exit_tree() -> void:
	_let_go()
