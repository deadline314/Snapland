extends SubViewport
## Takes the pictures of a minigame round. It looks at the same canvas as the
## screen, in the same frame, but not at the interface (game/ui/photo_sheet.gd).
## The screen itself is never touched, so nothing can flicker; the cost is one
## more pass over the flat picture, because rooms in 3D are not drawn again.

const Sheet = preload("res://game/ui/photo_sheet.gd")
const Framing = preload("res://game/photo/photo_framing.gd")
const Finder = preload("res://game/photo/player_finder.gdshader")
const Guest = preload("res://game/minigames/arcade/arcade_guest.gd")
## The small map on which the camera looks for the player.
## Width by height of what the machine prints (print_sheet.gd).
const STICKER := 0.8
const MAP := Vector2i(160, 90)

## What the last close picture showed, in design coordinates.
var framed := Rect2()
var found := Rect2()
var _canvas := RID()
var _finder: ShaderMaterial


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
## A close one looks for the player first, which takes one frame more. With `sticker`
## the picture also remembers where the player and the words are (see _note).
func shoot(subject: Control, close := false, sticker := false) -> Image:
	if close:
		framed = await _frame(subject)
		if not is_inside_tree() or not is_instance_valid(subject): return null
		if sticker: framed = Framing.for_sticker(framed, STICKER, found if found.has_area() else subject.photo_figure(), subject.photo_words_box())
	aim(subject)
	if close: _narrow(subject, framed)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var words: Rect2 = subject.photo_words_box() if sticker else Rect2()
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or not is_instance_valid(subject): return null
	var picture := get_texture().get_image()
	if sticker and picture != null:
		var shown := framed if close else _whole(subject)
		var hero := found if close else await _hero(subject)
		if is_inside_tree() and is_instance_valid(subject): _note(picture, shown, hero if hero.has_area() else subject.photo_figure(), words)
	return picture


## The box in design coordinates that a picture of the whole screen shows.
func _whole(subject: Control) -> Rect2:
	var layer := subject.get_canvas_layer_node()
	var screen := subject.get_viewport()
	var into := screen.get_final_transform() * (layer.get_final_transform() if layer != null else screen.canvas_transform) * (subject.design_transform() as Transform2D)
	return into.affine_inverse() * Rect2(Vector2.ZERO, size)


## A sticker is taller than the photo, so whoever trims it has to know where to look.
## Both boxes are kept in shares of the picture; nothing is kept that is not in it.
static func _note(picture: Image, shown: Rect2, hero: Rect2, words: Rect2) -> void:
	var seen := hero.intersection(shown)
	if seen.has_area(): picture.set_meta("hero", Rect2((seen.position - shown.position) / shown.size, seen.size / shown.size))
	if words.has_area() and shown.grow(1.0).encloses(words): picture.set_meta("words", Rect2((words.position - shown.position) / shown.size, words.size / shown.size))


## The same picture for the sticker machine, still knowing what the camera noted.
static func texture(picture: Image, noted: Image = picture) -> ImageTexture:
	var made := ImageTexture.create_from_image(picture)
	carry(noted, made)
	return made


## A copy of a picture does not take the notes along by itself.
static func carry(noted: Image, onto: Resource) -> void:
	if noted == null: return
	for key: StringName in [&"hero", &"words"]:
		if noted.has_meta(key): onto.set_meta(key, noted.get_meta(key))


func _hero(subject: Control) -> Rect2:
	var hero: Rect2 = subject.photo_hero()
	if hero.has_area(): return hero
	var view: Control = subject.photo_view()
	return await _find(subject, view) if view != null else hero


## What goes into a close picture of this round (photo_framing.gd).
func _frame(subject: Control) -> Rect2:
	var hero := await _hero(subject)
	if not is_inside_tree() or not is_instance_valid(subject): return Framing.FIELD
	found = hero
	return Framing.close_up(hero, subject.photo_place(), subject.photo_words_box(), not subject.photo_place_known())


## Point at one part of the field only, drawn at full size instead of enlarged.
func _narrow(subject: Control, part: Rect2) -> void:
	var drawn: Transform2D = subject.design_transform()
	var factor := size.y / part.size.y
	var picture := Vector2i(Framing.FIELD.size * (size.y / Framing.FIELD.size.y))
	if size != picture and size.x > picture.x: size = picture
	var layer := subject.get_canvas_layer_node()
	var screen := subject.get_viewport()
	var into := screen.get_final_transform() * (layer.get_final_transform() if layer != null else screen.canvas_transform) * drawn
	# The field point under each pixel stays the same whatever lies between.
	global_canvas_transform = Transform2D(0.0, Vector2.ONE * factor, 0.0, -part.position * factor) * into.affine_inverse() * screen.get_final_transform()


## Where the player's figure stands on the screen right now, in design coordinates.
## The game does not have to know: every arcade view draws the same card
## (arcade_guest.gd), and for this one small picture that card is marked.
func _find(subject: Control, view: Control) -> Rect2:
	if _finder == null:
		_finder = ShaderMaterial.new()
		_finder.shader = Finder
		_finder.set_shader_parameter("figure", Vector2(Guest.SIZE))
	aim(subject)
	size = MAP
	var whole := Framing.FIELD
	var screen := subject.get_viewport()
	var layer := subject.get_canvas_layer_node()
	var into := screen.get_final_transform() * (layer.get_final_transform() if layer != null else screen.canvas_transform) * (subject.design_transform() as Transform2D)
	var factor := MAP.y / whole.size.y
	global_canvas_transform = Transform2D(0.0, Vector2.ONE * factor, 0.0, Vector2.ZERO) * into.affine_inverse() * screen.get_final_transform()
	var plain: Array[CanvasItem] = []
	_plain(view, plain)
	for item in plain: RenderingServer.canvas_item_set_material(item.get_canvas_item(), _finder.get_rid())
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	for item in plain:
		if is_instance_valid(item): RenderingServer.canvas_item_set_material(item.get_canvas_item(), item.material.get_rid() if item.material != null else RID())
	if not is_inside_tree(): return Rect2()
	var map := get_texture().get_image()
	map.convert(Image.FORMAT_RGBA8)
	var bytes := map.get_data()
	var marks := PackedByteArray()
	marks.resize(MAP.x * MAP.y)
	for index in marks.size(): marks[index] = 1 if bytes[index * 4] > 110 else 0
	var patch := Framing.patch(marks, MAP.x)
	return Rect2(patch.position * whole.size, patch.size * whole.size)


## Everything in the view that is drawn without a material of its own.
func _plain(item: CanvasItem, into: Array[CanvasItem]) -> void:
	if not item.visible or item.visibility_layer == Sheet.LAYER: return
	if item.material == null and not item.use_parent_material: into.append(item)
	for child in item.get_children(true):
		if child is CanvasItem: _plain(child, into)


## Give the memory back between rounds.
func rest() -> void:
	_let_go()
	size = Vector2i(2, 2)


func _let_go() -> void:
	if _canvas.is_valid(): RenderingServer.viewport_remove_canvas(get_viewport_rid(), _canvas)
	_canvas = RID()


func _exit_tree() -> void:
	_let_go()
