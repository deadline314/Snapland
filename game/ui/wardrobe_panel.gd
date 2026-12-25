extends RefCounted
## Native fitting-room panel. All edits stay in a local draft until the player commits them.

const Paper = preload("res://game/ui/paper_ui.gd")
const AvatarRenderer = preload("res://game/world/avatar_renderer.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const FittingMirror = preload("res://game/ui/fitting_mirror.gd")
const ClothingCard = preload("res://game/ui/clothing_card.gd")
const Poses = preload("res://game/photo/pose_book.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")

var host: Node
var body: VBoxContainer
var renderer: AvatarRenderer
## The mirror waits for the long vest to be checked.
var _preview_waits := false
var cards: Array[ClothingCard] = []
var preview: TextureRect
var mirror: FittingMirror
var walk_button: Button
var step_button: Button
var pose_button: Button
## A pose of the sticker machine in the mirror, or "" for walking and turning.
var sticker_pose := ""
var direction_buttons := {}
var preview_caption: Label
var balance_label: Label
var status_label: Label
var status_price_plate: PanelContainer
var content: VBoxContainer
var action_row: HBoxContainer
var item_scroll: ScrollContainer
var main_row: HBoxContainer
var preview_stack: VBoxContainer
var controls: VBoxContainer
var current_tab := "appearance"
var selected_item_id := ""
var selected_slot := "outfit"
var preview_direction := "front"
var draft_appearance: Dictionary = {}
var draft_equipped: Dictionary = {}
var tab_group := ButtonGroup.new()
var tab_buttons: Dictionary = {}
var appearance_page := 0
var appearance_pages: Array[VBoxContainer] = []

const CATEGORY_NAMES := {
	"skin": "膚色", "species": "種族", "gender": "性別",
	"hair": "髮型", "hair_color": "髮色", "face": "表情",
}

func open(main: Node, modal_body: VBoxContainer) -> void:
	host=main
	body=modal_body
	# Validate once for this wearer. Saving an outfit can then reuse both
	# the exact preview and the verified family on the island.
	renderer=main.world.avatar_renderer
	draft_appearance=Progress.appearance.duplicate(true)
	draft_equipped=Progress.equipped.duplicate(true)
	_build()
	_show_tab("appearance")
	var root_viewport := host.get_tree().root
	if not root_viewport.size_changed.is_connected(_queue_responsive_profile):
		root_viewport.size_changed.connect(_queue_responsive_profile)
	if not body.tree_exiting.is_connected(_disconnect_responsive_profile):
		body.tree_exiting.connect(_disconnect_responsive_profile)

func stop_preparing() -> void:
	_preview_waits = false
	renderer.garment_overlays.pause_scan()


## Once a frame: one more card gets its picture, or the vest is checked a bit further.
func prepare_clothes() -> void:
	# Browsing hair or colours never requests a full wardrobe validation.
	var wanted := _preview_waits
	for card in cards:
		# What the mirror is waiting for goes before the pictures on the page.
		if _preview_waits: break
		if not is_instance_valid(card) or card.filled(): continue
		var clothes: Dictionary = draft_equipped.duplicate()
		clothes[str(card.item.slot)] = str(card.item.id)
		if _needs_cloth(clothes):
			wanted = true
			continue
		card.fill(renderer, draft_appearance, clothes)
		return
	if not wanted: return
	var garments: RefCounted = renderer.garment_overlays
	garments.prepare(renderer, 5500)
	if garments.complete() and _preview_waits:
		_preview_waits = false
		_refresh_preview()


func _needs_cloth(clothes: Dictionary) -> bool:
	return clothes.get("outfit") == renderer.garment_overlays.OUTFIT and not renderer.garment_overlays.complete()


func _build() -> void:
	main_row=HBoxContainer.new()
	main_row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	main_row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	main_row.add_theme_constant_override("separation",14)
	body.add_child(main_row)
	var preview_card := PanelContainer.new()
	preview_card.custom_minimum_size=Vector2(260,0)
	preview_card.size_flags_vertical=Control.SIZE_EXPAND_FILL
	preview_card.add_theme_stylebox_override("panel",Paper.plaque())
	main_row.add_child(preview_card)
	preview_stack=VBoxContainer.new()
	preview_stack.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var compact_spacing := _is_compact_profile(Paper.physical_scale(body))
	preview_stack.add_theme_constant_override("separation",4 if compact_spacing else 6)
	preview_card.add_child(preview_stack)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 5)
	preview_stack.add_child(header)
	mirror = FittingMirror.new()
	mirror.name = "TailorStage"
	mirror.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mirror.add_theme_stylebox_override("panel",Paper.fitting_frame())
	preview_stack.add_child(mirror)
	walk_button = Paper.button("試走", _move_mirror.bind(false), header)
	walk_button.name = "PreviewWalk"
	step_button = Paper.button("單步", _move_mirror.bind(true), header)
	step_button.name = "PreviewStep"
	step_button.tooltip_text = "停在下一個走路姿勢"
	pose_button = Paper.button("拍貼", _next_sticker_pose, header)
	pose_button.name = "PreviewSticker"
	pose_button.tooltip_text = "換一個拍貼的姿勢來看"
	for button: Button in [walk_button, step_button, pose_button]:
		button.add_theme_font_size_override("font_size", 16)
		button.custom_minimum_size = Vector2(60, 40)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mirror.exposure_changed.connect(_display_pose)
	preview=TextureRect.new()
	preview.name="AvatarPreview"
	preview.custom_minimum_size=Vector2(210,265)
	preview.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical=Control.SIZE_EXPAND_FILL
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mirror.mount(preview)
	var directions := GridContainer.new()
	directions.columns=4
	directions.add_theme_constant_override("h_separation",3)
	directions.add_theme_constant_override("v_separation",3)
	preview_stack.add_child(directions)
	var direction_group := ButtonGroup.new()
	for entry in [["front","前"],["front_left","左前"],["left","左"],["back_left","左後"],["back","後"],["back_right","右後"],["right","右"],["front_right","右前"]]:
		var direction: String=entry[0]
		var direction_button := Paper.button(entry[1],func(): _set_preview_direction(direction),directions)
		direction_button.name="Preview_"+direction
		direction_buttons[direction] = direction_button
		direction_button.toggle_mode=true
		direction_button.button_group=direction_group
		direction_button.button_pressed=direction==preview_direction
		direction_button.add_theme_font_size_override("font_size",16)
		_style_direction(direction_button)
		direction_button.tooltip_text="轉向%s方" % str(entry[1])
		direction_button.custom_minimum_size.x=0
		# Paper raises the target to 44 physical pixels.
		direction_button.custom_minimum_size.y=26
		direction_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	preview_caption=Paper.label("正面預覽",16,Paper.TEAL)
	preview_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	preview_stack.add_child(preview_caption)
	controls=VBoxContainer.new()
	controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.size_flags_vertical=Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation",4 if compact_spacing else 6)
	main_row.add_child(controls)
	var ledger := PanelContainer.new()
	ledger.add_theme_stylebox_override("panel",Paper.plaque())
	controls.add_child(ledger)
	var ledger_row := HBoxContainer.new()
	ledger_row.add_theme_constant_override("separation",5)
	ledger.add_child(ledger_row)
	ledger_row.add_child(Paper.icon("ticket",20,Paper.GOLD))
	balance_label=Paper.label("代幣  %d"%Progress.coins,20,Paper.INK)
	balance_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	balance_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	ledger_row.add_child(balance_label)
	var bonus := Paper.label("每款第一次過關 ＋40",16,Paper.DEEP_TEAL)
	bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ledger_row.add_child(bonus)
	tab_buttons.clear()
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation",5)
	controls.add_child(tabs)
	for entry in [["appearance","免費外觀"],["closet","衣櫃"],["shop","服飾店"]]:
		var tab_id: String=entry[0]
		var button := Paper.button(entry[1],func(): _show_tab(tab_id),tabs)
		button.name="Tab_"+tab_id
		button.toggle_mode=true
		button.button_group=tab_group
		tab_buttons[tab_id]=button
		button.custom_minimum_size.x=0
		button.custom_minimum_size.y=48
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content=VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",7)
	controls.add_child(content)
	status_label=Paper.label("",16,Paper.TEAL)
	status_label.custom_minimum_size.y=0
	status_label.hide()
	status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status_price_plate=_add_price_contrast_plate(status_label,false)
	controls.add_child(status_label)
	action_row=HBoxContainer.new()
	action_row.add_theme_constant_override("separation",6)
	controls.add_child(action_row)
	_refresh_preview()
	_apply_responsive_profile(Paper.physical_scale(body))

func _show_tab(tab_id: String) -> void:
	stop_preparing()
	var turned := tab_id!=current_tab
	current_tab=tab_id
	selected_item_id=""
	cards.clear()
	status_label.text=""
	_sync_status_visibility()
	_set_status_price_plate(false)
	for key in tab_buttons:
		var tab: Button=tab_buttons[key]
		var selected := str(key)==tab_id
		tab.button_pressed=selected
		Paper.set_button_role(tab,"tab_selected" if selected else "tab_idle")
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	for child in action_row.get_children():
		action_row.remove_child(child)
		child.queue_free()
	item_scroll=ScrollContainer.new()
	item_scroll.name="WardrobePageViewport"
	item_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	item_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	item_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	# Everything fits on the page; nobody ever needs to scroll.
	item_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	item_scroll.gui_input.connect(_block_item_scroll_gesture)
	content.add_child(item_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",5)
	item_scroll.add_child(list)
	match tab_id:
		"appearance": _fill_appearance(list)
		"closet": _fill_closet(list)
		"shop": _fill_shop(list)
	_refresh_ledger()
	if tab_id=="appearance":
		var apply_button := Paper.button("套用外觀",_apply_appearance,action_row)
		apply_button.name="ApplyAppearance"
		apply_button.tooltip_text="把髮型、膚色和表情存起來"
		Paper.set_button_role(apply_button,"primary")
		apply_button.grab_focus()
		var appearance_cancel_button := Paper.button("取消試穿",_cancel,action_row)
		appearance_cancel_button.name="CancelFitting"
		Paper.set_button_role(appearance_cancel_button,"secondary")
	elif tab_id=="closet":
		var closet_wear_button := Paper.button("穿上",_wear_selected,action_row)
		closet_wear_button.name="WearSelected"
		Paper.set_button_role(closet_wear_button,"primary")
		closet_wear_button.grab_focus()
		var closet_cancel_button := Paper.button("取消試穿",_cancel,action_row)
		closet_cancel_button.name="CancelFitting"
		Paper.set_button_role(closet_cancel_button,"secondary")
	else:
		var purchase_button := Paper.button("買下來",_purchase_selected,action_row)
		purchase_button.name="PurchaseSelected"
		Paper.set_button_role(purchase_button,"primary")
		purchase_button.grab_focus()
		var shop_wear_button := Paper.button("穿上",_wear_selected,action_row)
		shop_wear_button.name="WearSelected"
		Paper.set_button_role(shop_wear_button,"secondary")
		var shop_cancel_button := Paper.button("返回",_cancel,action_row)
		shop_cancel_button.name="CancelWardrobe"
		Paper.set_button_role(shop_cancel_button,"secondary")
	_refresh_preview()
	# After the refill: clearing the page would also clear the leaf.
	if turned: Collage.turn_leaf(content)
	# Tabs replace their controls after the initial menu layout. Reapply the
	# idempotent physical sizing before the next frame is presented.
	host.call_deferred("_adapt_open_menu")

func _fill_appearance(list: VBoxContainer) -> void:
	appearance_page=0
	appearance_pages.clear()
	var intro := Paper.label("挑好之後按「套用外觀」。",18,Paper.DEEP_TEAL)
	intro.name="AppearanceIntro"
	intro.visible=not _is_compact_profile(Paper.physical_scale(body))
	list.add_child(intro)
	var page_nav := HBoxContainer.new()
	page_nav.name="AppearancePageNavigation"
	page_nav.alignment=BoxContainer.ALIGNMENT_CENTER
	page_nav.add_theme_constant_override("separation",8)
	list.add_child(page_nav)
	var page_group := ButtonGroup.new()
	var appearance_page_count := _appearance_page_count()
	for page_index in appearance_page_count:
		var selected_page := page_index
		var page_button := Paper.button("外觀 %d / %d" % [page_index+1,appearance_page_count],func(): _show_appearance_page(selected_page),page_nav)
		page_button.name="AppearancePage_%d" % (page_index+1)
		page_button.toggle_mode=true
		page_button.button_group=page_group
		page_button.custom_minimum_size=Vector2(0,44)
	var options: Dictionary=Progress.appearance_options()
	for _page_index in appearance_page_count:
		var page := VBoxContainer.new()
		page.name="AppearancePageContent_%d" % (_page_index+1)
		page.add_theme_constant_override("separation",4)
		list.add_child(page)
		appearance_pages.append(page)
	var appearance_keys := ["skin","species","gender","hair","hair_color","face"]
	var fields_per_page := 3 if appearance_page_count > 1 else appearance_keys.size()
	for key_index in appearance_keys.size():
		var key: String=appearance_keys[key_index]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		appearance_pages[int(key_index/fields_per_page)].add_child(row)
		var label := Paper.label(CATEGORY_NAMES[key],18)
		label.custom_minimum_size.x=72
		label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		row.add_child(label)
		var selector := OptionButton.new()
		selector.name="Appearance_"+key
		# 16px copy becomes 20 physical pixels at 125%, leaving each selector
		# its full 44px target while all three fields fit the compact page.
		selector.add_theme_font_size_override("font_size",16)
		selector.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(selector)
		var values: Array=options.get(key,[])
		var colors := _palette(key)
		for i in range(values.size()):
			selector.add_item(str(values[i].name),i)
			if colors.has(values[i].id):
				selector.set_item_icon(i, _swatch(colors[values[i].id]))
			selector.set_item_metadata(i,str(values[i].id))
			if str(values[i].id)==str(draft_appearance.get(key,"")): selector.select(i)
		selector.item_selected.connect(func(index: int):
			if index>=0 and index<values.size():
				draft_appearance[key]=str(values[index].id)
				_refresh_preview()
		)
	_show_appearance_page(0)
	page_nav.visible=appearance_page_count>1

static func _palette(key: String) -> Dictionary:
	if key == "skin": return AvatarRenderer.SKIN_COLORS
	if key == "hair_color": return AvatarRenderer.HAIR_COLORS
	return {}

static func _swatch(tint: Color) -> Texture2D:
	var image := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	image.fill(Paper.INK)
	image.fill_rect(Rect2i(1, 1, 16, 16), Paper.PAPER)
	image.fill_rect(Rect2i(2, 2, 14, 14), tint)
	return ImageTexture.create_from_image(image)

func _appearance_page_count() -> int:
	var root_size := host.get_tree().root.size
	return 2 if Paper.text_scale()>1.0 or root_size.y<=600 else 1

func _show_appearance_page(page_index: int) -> void:
	appearance_page=clampi(page_index,0,appearance_pages.size()-1)
	for index in appearance_pages.size():
		appearance_pages[index].visible=index==appearance_page
	var page_nav := content.find_child("AppearancePageNavigation",true,false) as HBoxContainer
	if page_nav!=null:
		for index in appearance_pages.size():
			var button := page_nav.find_child("AppearancePage_%d"%(index+1),false,false) as Button
			if button!=null:
				button.button_pressed=index==appearance_page
				Paper.set_button_role(button,"tab_selected" if button.button_pressed else "tab_idle")
	if is_instance_valid(host): host.call_deferred("_adapt_open_menu")

func _fill_closet(list: VBoxContainer) -> void:
	_fill_cards(list, Progress.wardrobe_items().filter(func(item: Dictionary) -> bool: return item.id=="hat-none" or Progress.owned_clothes.has(item.id)),
		"試穿不用錢，按「穿上」才會真的換掉。")

func _fill_shop(list: VBoxContainer) -> void:
	_fill_cards(list, Progress.wardrobe_items(), "挑一件看看，每一件都是印成拍貼的樣子。")

## Every piece as the sticker it makes, the whole catalogue on one page.
func _fill_cards(list: VBoxContainer, items: Array, guidance: String) -> void:
	var grid := GridContainer.new()
	grid.name="ClothingCards"
	grid.columns=3
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	list.add_child(grid)
	for item: Dictionary in items:
		var card := ClothingCard.new()
		card.setup(item)
		card.pressed.connect(_select_item.bind(item))
		grid.add_child(card)
		cards.append(card)
	# Half empty rows keep the size of a full page.
	for spare in range(items.size(),9):
		var gap := Control.new()
		gap.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
		grid.add_child(gap)
	(tab_buttons[current_tab] as Button).tooltip_text=guidance
	status_label.text=guidance
	status_label.add_theme_color_override("font_color",Paper.DEEP_TEAL)
	_sync_status_visibility()
	_refresh_cards()

func _refresh_cards() -> void:
	for card in cards:
		var id := str(card.item.id)
		var worn := str(Progress.equipped.get(card.item.slot,""))==id
		var mine: bool = id=="hat-none" or Progress.owned_clothes.has(id)
		card.picked=id==selected_item_id
		Paper.set_button_role(card,"tab_selected" if card.picked else "tab_idle")
		card.price("穿著中" if worn else ("已經有了" if mine else "%d 幣"%int(card.item.price)), not mine)

func _card(id: String) -> ClothingCard:
	for card in cards:
		if str(card.item.id)==id: return card
	return null

func _select_item(item: Dictionary) -> void:
	var changed: bool = draft_equipped.get(item.slot)!=item.id
	selected_slot=str(item.slot)
	selected_item_id=str(item.id)
	draft_equipped[selected_slot]=selected_item_id
	# Hats are shown on the coat that is being tried on, and the other way round.
	if changed:
		for card in cards:
			if str(card.item.slot)!=selected_slot: card.stale=true
	_refresh_cards()
	status_label.text=_about(item)
	status_label.add_theme_color_override("font_color",Paper.TEAL)
	_sync_status_visibility()
	_refresh_selected_purchase_state()
	_refresh_preview()
	var card := _card(selected_item_id)
	if card!=null: card.grab_focus()

## The piece and the districts it suits, for a card too small to say it.
func _about(item: Dictionary) -> String:
	var suits := ClothingCard.suits_line(str(item.id),Progress.visited)
	return str(item.name) if suits.is_empty() else "%s。%s。"%[str(item.name),suits]

func _block_item_scroll_gesture(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
		item_scroll.accept_event()
	elif event is InputEventPanGesture:
		item_scroll.accept_event()

func _add_price_contrast_plate(label: Label, visible: bool) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.name="PriceContrastPlate"
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plate.show_behind_parent=true
	plate.visible=visible
	var raw_surface := StyleBoxFlat.new()
	raw_surface.bg_color=Paper.DEEP
	raw_surface.border_color=Paper.WOOD
	raw_surface.set_border_width_all(1)
	raw_surface.set_corner_radius_all(0)
	raw_surface.set_content_margin_all(3)
	plate.add_theme_stylebox_override("panel",raw_surface)
	label.add_child(plate)
	return plate

func _set_status_price_plate(visible: bool) -> void:
	if is_instance_valid(status_price_plate):
		status_price_plate.visible=visible

func _queue_responsive_profile() -> void:
	# Main's size handler adapts font and hit-target sizes first. Defer this geometry
	# pass so it reads the new final viewport transform and stays idempotent.
	call_deferred("_apply_current_responsive_profile")

func _apply_current_responsive_profile() -> void:
	if not is_instance_valid(body): return
	_apply_responsive_profile(Paper.physical_scale(body))

func _disconnect_responsive_profile() -> void:
	stop_preparing()
	Stamps.forget()
	if not is_instance_valid(host) or not host.is_inside_tree(): return
	var root_viewport := host.get_tree().root
	var callback := Callable(self,"_queue_responsive_profile")
	if root_viewport.size_changed.is_connected(callback):
		root_viewport.size_changed.disconnect(callback)

func _apply_responsive_profile(scale_factor: float) -> void:
	if not is_instance_valid(body) or not is_instance_valid(preview): return
	var compact := _is_compact_profile(scale_factor)
	main_row.add_theme_constant_override("separation",10 if compact else 14)
	preview_stack.add_theme_constant_override("separation",3 if compact else 6)
	controls.add_theme_constant_override("separation",4 if compact else 6)
	content.add_theme_constant_override("separation",5 if compact else 7)
	var intro := content.find_child("AppearanceIntro",true,false) as Label
	if intro!=null: intro.visible=not compact
	preview.custom_minimum_size.y=220 if compact else 265
	for key in tab_buttons:
		var tab: Button=tab_buttons[key]
		Paper.set_button_role(tab,"tab_selected" if tab.button_pressed else "tab_idle")

func _is_compact_profile(scale_factor: float) -> bool:
	# On fixed-resolution windows, Godot's canvas transform can report a scale
	# above 1 while the actual display is small. Use window pixels as a second
	# signal so the preview and spacing shrink before the fixed shell overflows.
	return scale_factor<0.9 or (scale_factor>1.0 and host.get_tree().root.size.y<=600)

func _refresh_selected_purchase_state() -> void:
	if current_tab!="shop" or not is_instance_valid(action_row): return
	var purchase := action_row.find_child("PurchaseSelected",false,false) as Button
	if purchase==null: return
	if selected_item_id.is_empty():
		_set_status_price_plate(false)
		purchase.disabled=false
		return
	var item: Dictionary=Progress.wardrobe_item(selected_item_id)
	if item.is_empty():
		_set_status_price_plate(false)
		purchase.disabled=true
		status_label.text="這件現在沒有貨。"
		_sync_status_visibility()
		status_label.add_theme_color_override("font_color",Paper.PRICE_INK)
		return
	var mine: bool = selected_item_id=="hat-none" or Progress.owned_clothes.has(selected_item_id)
	_lead_with("WearSelected" if mine else "PurchaseSelected")
	if mine:
		_set_status_price_plate(false)
		purchase.disabled=true
		if str(Progress.equipped.get(item.slot,""))==selected_item_id: status_label.text=_about(item)+"你現在就穿著這件。"
		else: status_label.text=_about(item)+"這件你已經有了，要穿上嗎？"
		_sync_status_visibility()
		status_label.add_theme_color_override("font_color",Paper.TEAL)
		return
	var price := int(item.price)
	if Progress.coins<price:
		_set_status_price_plate(true)
		purchase.disabled=true
		status_label.text="這件要 %d，你還差 %d。"%[price,price-Progress.coins]
		_sync_status_visibility()
		status_label.add_theme_color_override("font_color",Paper.PRICE_INK)
	else:
		_set_status_price_plate(false)
		purchase.disabled=false
		status_label.text=_about(item)
		_sync_status_visibility()
		status_label.add_theme_color_override("font_color",Paper.TEAL)

func _purchase_selected() -> void:
	if selected_item_id.is_empty():
		_show_status("你要先挑一件。",Paper.CORAL)
		return
	var item: Dictionary=Progress.wardrobe_item(selected_item_id)
	if item.is_empty():
		_show_status("這件現在沒有貨。",Paper.CORAL)
		return
	if Progress.owned_clothes.has(selected_item_id) or selected_item_id=="hat-none":
		_show_status("這件你已經有了。",Paper.TEAL)
		return
	if Progress.coins<int(item.price):
		_show_status("你的錢不夠，還差 %d。"%[int(item.price)-Progress.coins],Paper.PRICE_INK)
		return
	var bought_id := selected_item_id
	if not Progress.buy_clothing(bought_id):
		_show_status("剛剛沒有買成，也沒有扣錢。",Paper.CORAL)
		return
	_refresh_ledger()
	_refresh_cards()
	_refresh_selected_purchase_state()
	_show_status("你買了「%s」。要現在穿上嗎？"%str(item.name),Paper.TEAL)
	var wear := action_row.find_child("WearSelected",false,false) as Button
	if wear!=null: wear.grab_focus()

## One button of the row stands out: the one that comes next.
func _lead_with(which: String) -> void:
	for name: String in ["PurchaseSelected","WearSelected"]:
		var button := action_row.find_child(name,false,false) as Button
		if button!=null: Paper.set_button_role(button,"primary" if name==which else "secondary")

func _wear_selected() -> void:
	if selected_item_id == renderer.garment_overlays.OUTFIT:
		if _needs_cloth(draft_equipped): return
		if not renderer.garment_overlays.ready(renderer):
			_show_status("這件現在缺貨，先穿原本的。", Paper.CORAL)
			return
	if selected_item_id.is_empty():
		_show_status("你要先挑一件。",Paper.CORAL)
		return
	var item: Dictionary=Progress.wardrobe_item(selected_item_id)
	if item.is_empty() or (selected_item_id!="hat-none" and not Progress.owned_clothes.has(selected_item_id)):
		_show_status("你還沒買，不能穿走。",Paper.CORAL)
		return
	if str(Progress.equipped.get(item.slot,""))==selected_item_id:
		_show_status("你現在就穿著這件。",Paper.TEAL)
		return
	if not Progress.equip_clothing(selected_item_id):
		draft_equipped=Progress.equipped.duplicate(true)
		_refresh_preview()
		_show_status("剛剛沒有存到，還是原本那套。",Paper.CORAL)
		return
	draft_equipped=Progress.equipped.duplicate(true)
	for card in cards: card.stale=true
	_refresh_cards()
	_refresh_preview()
	_show_status("你穿上「%s」了。"%str(item.name),Paper.TEAL)
	if host.world.has_method("play_action"): host.world.play_action("wave")

func _apply_appearance() -> void:
	var available: Dictionary=Progress.appearance_options()
	for key in CATEGORY_NAMES:
		var value := str(draft_appearance.get(key,""))
		var valid := false
		for option: Dictionary in available.get(key,[]):
			if str(option.id)==value: valid=true; break
		if not valid:
			_show_status("有一項現在不能用，你重新挑一下。",Paper.CORAL)
			return
	if not Progress.set_appearance_batch(draft_appearance):
		draft_appearance=Progress.appearance.duplicate(true)
		_refresh_preview()
		_show_status("剛剛沒有存到，還是原本的樣子。",Paper.CORAL)
		return
	_show_status("換好了。",Paper.TEAL)
	if host.world.has_method("play_action"): host.world.play_action("wave")

func _cancel() -> void:
	draft_appearance=Progress.appearance.duplicate(true)
	draft_equipped=Progress.equipped.duplicate(true)
	host._close()

func _show_status(message: String, tint: Color) -> void:
	status_label.text=message
	_sync_status_visibility()
	status_label.add_theme_color_override("font_color",tint)
	_set_status_price_plate(tint==Paper.PRICE_INK)
	# Feedback already lives in this panel; do not repeat it over world wayfinding.

func _refresh_ledger() -> void:
	if is_instance_valid(balance_label): balance_label.text="代幣：%d"%Progress.coins

func _refresh_preview() -> void:
	if not is_instance_valid(preview): return
	var wear := action_row.find_child("WearSelected", false, false) as Button
	var pending := _needs_cloth(draft_equipped)
	var missing: bool = not pending and draft_equipped.get("outfit") == renderer.garment_overlays.OUTFIT and not renderer.garment_overlays.ready(renderer)
	walk_button.disabled = pending or missing
	step_button.disabled = pending or missing
	pose_button.disabled = pending or missing
	if wear != null:
		wear.disabled = pending or missing
		wear.tooltip_text = "缺貨" if missing else ("正在拿衣服" if pending else "把選的這件穿上")
	if pending:
		mirror.stop()
		preview_caption.text = "在拿衣服…"
		_preview_waits = true
		return
	if missing:
		mirror.stop()
		preview_caption.text = "這件現在缺貨，先穿原本的。"
		return
	_display_pose()
	var caption := "%s\n%s" if Paper.text_scale() > 1.0 or Paper.physical_scale(body)<0.9 else "%s  ·  %s"
	preview_caption.text=caption%[
		str(Progress.wardrobe_item(str(draft_equipped.get("outfit",""))).get("name","訪客背心")),
		str(Progress.wardrobe_item(str(draft_equipped.get("hat",""))).get("name","不戴帽子")),
	]

func _display_pose() -> void:
	if not is_instance_valid(preview) or walk_button.disabled: return
	var step := mirror.exposure
	var caption := "站好" if step >= 0 else "試走"
	if walk_button.text != caption or walk_button.tooltip_text.is_empty():
		walk_button.text = caption
		walk_button.tooltip_text = "回到站姿" if step >= 0 else ("看看起步的姿勢" if Paper.reduced_motion() else "原地走兩步")
	if step >= 0: sticker_pose = ""
	if not sticker_pose.is_empty():
		mirror.pose(Poses.texture(sticker_pose, draft_appearance, draft_equipped, renderer))
		return
	if step < 0:
		mirror.pose(renderer.texture(draft_appearance, draft_equipped, preview_direction, 0, "idle"))
		return
	var enhanced := renderer.island_steps != null and renderer.island_steps.sheet != null and renderer.walk_frame_count(preview_direction) == 8
	var offset := AvatarRenderer.BoardwalkSteps.balance(preview_direction, step) if enhanced and not Paper.reduced_motion() else Vector2.ZERO
	var drawing := renderer.texture(draft_appearance, draft_equipped, preview_direction, step / 2, "walk", step if enhanced else -1)
	mirror.pose(drawing, offset)

func _move_mirror(one_step: bool) -> void:
	sticker_pose = ""
	if one_step: mirror.step()
	else: mirror.toggle()

## The mirror goes through the poses of the sticker machine, one a press.
func _next_sticker_pose() -> void:
	var next := Poses.STUDIO.find(sticker_pose) + 1
	mirror.stop()
	sticker_pose = Poses.STUDIO[next % Poses.STUDIO.size()]
	pose_button.tooltip_text = "現在是「%s」，再按一次換下一個" % Poses.POSES[sticker_pose][0]
	_refresh_preview()

func _set_preview_direction(direction: String) -> void:
	if not direction_buttons.has(direction): return
	sticker_pose = ""
	var previous: Button = direction_buttons[preview_direction]
	preview_direction=direction
	direction_buttons[direction].button_pressed = true
	_style_direction(previous)
	_style_direction(direction_buttons[direction])
	_refresh_preview()

static func _style_direction(button: Button) -> void:
	Paper.set_button_role(button,"tab_selected" if button.button_pressed else "tab_idle")

func _sync_status_visibility() -> void:
	status_label.visible=not status_label.text.strip_edges().is_empty()
	if is_instance_valid(host): host.call_deferred("_adapt_open_menu")
