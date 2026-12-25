extends Control

const Paper = preload("res://game/ui/paper_ui.gd")
const HintLine = preload("res://game/ui/hint_line.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const PrintCopy = preload("res://game/photo/print_copy.gd")

var source_label := "原始照片"
var focus_resolver := Callable()
var _texture: Texture2D
var _photo_title := ""
var _focus_origin: Control
var _replay_action := Callable()
## The sticker's back: {"page": int, "text": String}; empty when it has none.
var _back: Dictionary = {}
var _image_rect: TextureRect
var _back_card: Control
var _flip: Button
## The file of a sticker the player printed; it can be copied out of the game.
var print_frame := ""
var _copy: Button
## Takes this photo to the sticker machine; without it there is no such button.
var decorate := Callable()
var _copied := ""
var _told: Label

func setup(texture: Texture2D, photo_title: String, focus_origin: Control, replay_action := Callable(), back := {}) -> void:
	_texture=texture
	_photo_title=photo_title
	_focus_origin=focus_origin
	_replay_action=replay_action
	_back=back

func _ready() -> void:
	name="PhotoViewer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index=1000
	focus_mode=Control.FOCUS_ALL
	mouse_filter=Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color=Color(Paper.SHADE,0.9)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.name="PhotoViewerPanel"
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	center.add_child(panel)
	Collage.sheet(panel)
	var margin := MarginContainer.new()
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,26)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,22)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	margin.add_child(body)
	var heading := HBoxContainer.new()
	body.add_child(heading)
	var title := Paper.label(_photo_title,24)
	title.name="PhotoViewerTitle"
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(Paper.label(source_label,14,Paper.GOLD))
	var picture_frame := PanelContainer.new()
	picture_frame.name="PhotoViewerPictureFrame"
	picture_frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	picture_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	picture_frame.add_theme_stylebox_override("panel",Paper.plaque(Paper.DEEP))
	body.add_child(picture_frame)
	var image_rect := TextureRect.new()
	image_rect.name="PhotoViewerImage"
	image_rect.texture=_texture
	image_rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image_rect.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image_rect.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	image_rect.size_flags_vertical=Control.SIZE_EXPAND_FILL
	image_rect.custom_minimum_size=Vector2(0,0)
	image_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture_frame.add_child(image_rect)
	_image_rect=image_rect
	var controls := HBoxContainer.new()
	controls.alignment=BoxContainer.ALIGNMENT_END
	body.add_child(controls)
	if not print_frame.is_empty():
		_told=Paper.label("",17,Paper.TEAL)
		_told.name="PhotoViewerTold"
		_told.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_told.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		controls.add_child(_told)
		_copy=Paper.button("存成圖片",_save_copy,controls)
		_copy.name="PhotoViewerCopy"
		_copy.tooltip_text="存到電腦的圖片資料夾，可以傳給朋友"
	if not _back.is_empty():
		_back_card=_make_back()
		picture_frame.add_child(_back_card)
		_flip=Paper.button("翻到背面",_toggle_back,controls)
		_flip.name="PhotoViewerFlip"
		_flip.tooltip_text="背面有寫字"
		# A sticker with no picture left to show opens on its back.
		_show_back(_texture==null)
	if _replay_action.is_valid():
		var replay := Paper.button("重看這段", _replay, controls)
		replay.name = "PhotoViewerReplayStory"
		replay.tooltip_text = "在原地再演一次"
	if decorate.is_valid() and _texture!=null:
		Paper.button("拿去拍貼機裝飾",decorate,controls).name="PhotoViewerDecorate"
	var close_button := Paper.button("返回",_close,controls)
	close_button.name="PhotoViewerClose"
	close_button.tooltip_text="回到拍貼本"
	close_button.custom_minimum_size=Vector2(156,48)
	close_button.grab_focus()
	get_viewport().size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()

## The back of the sticker: a torn page of the duty log in pencil.
func _make_back() -> Control:
	var card := PanelContainer.new()
	card.name="PhotoViewerBack"
	card.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size=Vector2(520,0)
	card.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	Collage.backing(card,"note",3,Collage.CREAM)
	# Margins live on a container so a menu-wide restyle cannot squeeze the pencil text to the edge.
	var margin := MarginContainer.new()
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,34)
	margin.add_theme_constant_override("margin_top",26)
	margin.add_theme_constant_override("margin_bottom",28)
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	margin.add_child(column)
	var stamp := Paper.label("值班日誌　第 %d 頁" % int(_back.get("page",0)),16,Color("#8a2f1c"))
	stamp.name="PhotoViewerBackStamp"
	column.add_child(stamp)
	var text := Paper.label(str(_back.get("text","")),22,Paper.TICKET_INK)
	text.name="PhotoViewerBackText"
	text.add_theme_color_override("font_color",Color("#3a382c"))
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size=Vector2(440,0)
	column.add_child(text)
	return card

## A print on glossy paper catches the light for as long as it is held up.
func shine(still: bool) -> void:
	preload("res://game/photo/foil_sheen.gd").over(_image_rect,still).play(true)

func _save_copy() -> void:
	if not _copied.is_empty():
		PrintCopy.show_folder(_copied)
		return
	_copy.disabled=true
	_copied=await PrintCopy.save(self,print_frame,_photo_title)
	if not is_inside_tree(): return
	_copy.disabled=false
	_copy.grab_focus()
	_told.text="沒有存成功，請再試一次。" if _copied.is_empty() else "存好了，在圖片資料夾的 Snapland 裡。"
	if _copied.is_empty(): return
	_copy.text="打開資料夾"
	_copy.tooltip_text="看看存好的圖片"

func _toggle_back() -> void:
	_show_back(_image_rect.visible)

func _show_back(on: bool) -> void:
	_image_rect.visible=not on
	_back_card.visible=on
	_flip.text="翻回正面" if on else "翻到背面"

func _fit() -> void:
	var scale_factor := Paper.physical_scale(self)
	Paper.adapt_menu(self,scale_factor)
	var view_size := get_viewport_rect().size
	var inset := 14.0/scale_factor
	var line := HintLine.reserve()/scale_factor
	(find_child("PhotoViewerPanel",true,false).get_parent() as Control).offset_bottom=-line
	var panel := find_child("PhotoViewerPanel",true,false) as Control
	if panel != null:
		panel.custom_minimum_size=Vector2(maxf(280,view_size.x-inset*2),maxf(220,view_size.y-line-inset*2))

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_queued_for_deletion(): return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		_close()
		get_viewport().set_input_as_handled()

func _replay() -> void:
	if not _replay_action.is_valid():
		return
	if _back_card != null and _texture != null:
		_show_back(false)
	_replay_action.call()


func photo_source() -> TextureRect:
	return _image_rect


func refocus() -> void:
	var button := find_child("PhotoViewerReplayStory", true, false) as Button
	if button != null and button.is_visible_in_tree(): button.grab_focus()

func _close() -> void:
	if (not is_instance_valid(_focus_origin) or not _focus_origin.is_visible_in_tree()) and focus_resolver.is_valid():
		_focus_origin = focus_resolver.call()
	if is_instance_valid(_focus_origin) and _focus_origin.is_visible_in_tree() and _focus_origin.focus_mode!=Control.FOCUS_NONE:
		_focus_origin.call_deferred("grab_focus")
	queue_free()
