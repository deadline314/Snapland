extends Control
signal retake_requested(game_id: String, devil: bool)
signal practice_requested(game_id: String, devil: bool)
signal postcard_pinned(id: String)
signal rift_requested(region: String, page: int)
## The stickers and the names after the ending that this photograph is from.
signal credits_requested(photo_id: String)
signal story_replay_requested(region: String)
signal errand_replay_requested(region: String)
## A photo the player wants to take to the sticker machine.
signal decorate_requested(photo_id: String)
## A paged paper book over the existing photo and achievement records.

const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const PageKeys := preload("res://game/ui/page_keys.gd")
const TimeOfDay = preload("res://game/core/time_of_day.gd")
const DistrictArt := preload("res://game/ui/district_art.gd")
const WELCOME_PRINT := "res://assets/ui/welcome-memory.webp"
const WELCOME_STORY := "photo-welcome-story-1"
const PhotoViewer = preload("res://game/ui/photo_viewer.gd")
const ScriptPages = preload("res://game/story/script_pages.gd")
const ClosingParty = preload("res://game/story/closing_party.gd")
const Finale = preload("res://game/story/theatre_finale.gd")
const Programme = preload("res://game/core/theatre_programme.gd")
const GameCatalog = preload("res://game/core/game_catalog.gd")
const PostcardStops = preload("res://game/story/postcard_stops.gd")
const RegionalVisit = preload("res://game/story/regional_visit.gd")
const ResidentErrands = preload("res://game/story/resident_errands.gd")
const RegionRoutes = preload("res://game/core/region_routes.gd")
const FailReplayViewer = preload("res://game/ui/fail_replay_viewer.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const StickerMachine = preload("res://game/photo/sticker_machine.gd")
const StuckPrint = preload("res://game/ui/stuck_print.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")
const IslandEventCatalog = preload("res://game/core/island_event_catalog.gd")
const RiftCatalog = preload("res://game/core/rift_catalog.gd")
const BossPhotos = preload("res://game/combat/data/boss_photos.gd")
## Each album category is a postage stamp of its own colour.
const Homecomers = preload("res://game/world/homecomers.gd")
const RegisterSheet = preload("res://game/ui/register_sheet.gd")
const MissingNames = preload("res://game/combat/data/missing_names.gd")
const TAB_TONES := {"normal": Paper.GOLD, "devil": Paper.CORAL, "own": Paper.KEY_LIT, "time": Paper.PAPER, "fail": Paper.TEAL, "back": Paper.CORAL, "register": Paper.PAPER}
const PAGE_SIZE := 4
const MAX_PHOTO_FRAME_CANDIDATES := 12
const MAX_LEGACY_UI_PHOTO_BYTES := 16 * 1024 * 1024

## The page the photos are pinned to; the journal sheet behind shows through.
class BookSpread extends Control:
	pass


## Four stickers across are two on each page of the album: the rings between the
## pages keep their own space.
class StickerPages extends GridContainer:
	## Width left free in the middle, 0 for a plain grid.
	var rings := 0.0:
		set(value):
			rings = value
			queue_sort()

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN or rings <= 0.0 or columns not in [2, 4]: return
		var side := columns >> 1
		var gap := float(get_theme_constant("h_separation"))
		var wide := (size.x - rings - gap * 2.0 * (side - 1)) / columns
		var shown := 0
		for tile: Control in get_children():
			if not tile.visible: continue
			var column := shown % columns
			shown += 1
			fit_child_in_rect(tile, Rect2(column * (wide + gap) + ((rings - gap) if column >= side else 0.0), tile.position.y, wide, tile.size.y))

var _progress: Node
var _definitions: Array = []
var _time_phases: Array = []
var _photo_loader: Callable
var _category := "normal"
var _region := "welcome"
var _door: Button
var _page := 0
## How many pages the chosen kind has.
var pages := 1
var _spread: GridContainer
var _spread_surface: Control
var _scroll: ScrollContainer
var _scroll_content: VBoxContainer
var _top_spacer: Control
var _bottom_spacer: Control
var _tabs: HBoxContainer
var _nav: HBoxContainer
var _page_label: Label
var _empty_message: Label
var _collection_state: Label
var _photo_details: Label
var _details := ""
var _normal_button: Button
var _devil_button: Button
var _time_button: Button
var _fail_button: Button
var _own_button: Button
var _back_button: Button
var _register_button: Button
var _game_photo_texture_cache: Dictionary = {}
var _thumbnail_decode_count := 0
var _original_decode_count := 0
var _rebuild_queued := false
var _built_profile := ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_book_controls()
		_apply_responsive_spread_columns()

func setup(progress: Node, _definitions_source: Array, phases: Array, photo_loader: Callable, region: String = "welcome", devil_page := -1) -> void:
	if devil_page >= 0:
		_category = "devil"
		_page = devil_page
	_region=region if RegionRoutes.supports(region) else "welcome"
	_progress=progress
	_definitions=GameCatalog.definitions(_region)
	_time_phases=phases.duplicate(true)
	_photo_loader=photo_loader
	_game_photo_texture_cache.clear()
	_thumbnail_decode_count=0
	_original_decode_count=0

func add_rift_door(footer: Control) -> Button:
	_door = Paper.button("", _visit_rift, footer)
	_door.name = "AlbumRiftDoor"
	_door.hide()
	Collage.dress(_door, "stub", 7, "star")
	return _door


func _visit_rift() -> void:
	if _category == "devil" and RiftCatalog.SHOWS.has(_region):
		rift_requested.emit(_region, _page)


func _sync_door(have: int) -> void:
	if not is_instance_valid(_door): return
	_door.visible = _category == "devil" and RiftCatalog.SHOWS.has(_region)
	if not _door.visible: return
	var show: Dictionary = RiftCatalog.SHOWS[_region]
	_door.text = str(show.name) if have >= 12 else "%s · 還差 %d 張" % [show.place, 12 - have]
	_door.tooltip_text = str(show.goal) if have >= 12 else "看看還缺哪些小惡魔拍貼"


func _ready() -> void:
	if not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	tooltip_text="拍貼不會被扣掉，重拍也不會多算。點一格可以看要怎麼拍。"
	_scroll=ScrollContainer.new()
	_scroll.name="AdaptiveMenuScroll"
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_scroll_content=VBoxContainer.new()
	_scroll_content.name="AlbumScrollContent"
	_scroll_content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_scroll_content.add_theme_constant_override("separation",8)
	_scroll.add_child(_scroll_content)
	_top_spacer=Control.new()
	_top_spacer.name="AlbumTopControlClearance"
	_scroll_content.add_child(_top_spacer)
	_empty_message=Paper.label("這頁還是空的。",16,Paper.INK)
	_empty_message.name="AlbumEmptyState"
	_empty_message.visible=false
	_scroll_content.add_child(_empty_message)
	_spread_surface=BookSpread.new()
	_spread_surface.name="AlbumBookSpread"
	_spread_surface.custom_minimum_size=Vector2(0,0)
	_spread_surface.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_spread_surface.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_scroll_content.add_child(_spread_surface)
	_bottom_spacer=Control.new()
	_bottom_spacer.name="AlbumBottomControlClearance"
	_scroll_content.add_child(_bottom_spacer)
	_spread=StickerPages.new()
	_spread.name="AlbumPhotoGrid"
	_spread.columns=2
	_spread.add_theme_constant_override("h_separation",16)
	_spread.add_theme_constant_override("v_separation",8)
	_spread.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spread.offset_left=14
	_spread.offset_top=2
	_spread.offset_right=-14
	_spread.offset_bottom=-2
	_spread_surface.add_child(_spread)
	_tabs=HBoxContainer.new()
	_tabs.name="AlbumCategoryTabs"
	_tabs.add_theme_constant_override("separation",6)
	add_child(_tabs)
	_normal_button=Paper.button("普通拍貼  0 / 18",func(): _set_category("normal"),_tabs)
	_normal_button.name="AlbumTab_normal"
	_devil_button=Paper.button("小惡魔  0 / 12",func(): _set_category("devil"),_tabs)
	_devil_button.name="AlbumTab_devil"
	_own_button=Paper.button("自己印  0",func(): _set_category("own"),_tabs)
	_own_button.name="AlbumTab_own"
	_own_button.tooltip_text="你在拍貼機印的都在這裡"
	_time_button=Paper.button("四時明信片  0 / 4",func(): _set_category("time"),_tabs)
	_time_button.name="AlbumTab_time"
	_fail_button=Paper.button("失敗拍貼  0 / 0",func(): _set_category("fail"),_tabs)
	_fail_button.name="AlbumTab_fail"
	_fail_button.tooltip_text="都是糗照，可以重播"
	_back_button=Paper.button("回來的人  0 / 18",func(): _set_category("back"),_tabs)
	_back_button.name="AlbumTab_back"
	_back_button.tooltip_text="你每收一張普通拍貼，就會有一個人回來"
	_tabs.move_child(_back_button,1)
	_register_button=Paper.button("名冊  0 / 312",func(): _set_category("register"),_tabs)
	_register_button.name="AlbumTab_register"
	_register_button.tooltip_text="打架的時候拍照救回來的人都在這裡"
	_tabs.move_child(_register_button,2)
	for button in [_normal_button,_devil_button,_own_button,_time_button,_fail_button,_back_button,_register_button]:
		button.custom_minimum_size=Vector2(0,44)
		var category := str(button.name).trim_prefix("AlbumTab_")
		Collage.dress(button,"stamp",TAB_TONES.keys().find(category),"",TAB_TONES[category])
	_photo_details=Paper.label("點一格，就會告訴你怎麼拿。",16,Paper.INK)
	_photo_details.name="AlbumPhotoDetails"
	_photo_details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_photo_details.custom_minimum_size.y=32.0/Paper.physical_scale(self)
	_photo_details.minimum_size_changed.connect(func(): call_deferred("_fit_album_cards_to_available_height"))
	add_child(_photo_details)
	_nav=HBoxContainer.new()
	_nav.name="AlbumPageControls"
	add_child(_nav)
	var regions := OptionButton.new()
	regions.name="AlbumRegionSelector"
	for region in RegionRoutes.ORDER:
		regions.add_item(RegionRoutes.title(region))
	regions.select(RegionRoutes.ORDER.find(_region))
	regions.tooltip_text="換到別區看看。"
	regions.item_selected.connect(func(index: int):
		_region=RegionRoutes.ORDER[index]
		_definitions=GameCatalog.definitions(_region)
		if _region!="welcome" and _category=="time": _category="normal"
		if _category=="fail" and _arcade_games().is_empty(): _category="normal"
		if _category=="back" and _region==Programme.REGION: _category="normal"
		_page=0
		_refresh_book()
	)
	_nav.add_child(regions)
	var gap := Control.new()
	gap.name="AlbumRegionGap"
	gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gap.hide()
	_nav.add_child(gap)
	var previous := Paper.button("← 上一頁",func(): _change_page(-1),_nav)
	previous.name="AlbumPreviousPage"
	previous.custom_minimum_size=Vector2(130,44)
	var next := Paper.button("下一頁 →",func(): _change_page(1),_nav)
	next.name="AlbumNextPage"
	next.custom_minimum_size=Vector2(130,44)
	Collage.dress(previous,"stamp",4,"",Collage.CREAM)
	Collage.dress(next,"stamp",5,"",Collage.CREAM)
	_page_label=Paper.label("第 1 / 1 頁",16,Paper.INK)
	_page_label.name="AlbumPageLabel"
	_page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_nav.add_child(_page_label)
	_nav.move_child(_page_label,3)
	_collection_state=Paper.label("",16,Paper.GOLD)
	_collection_state.name="AlbumCollectionState"
	add_child(_collection_state)
	remove_child(_collection_state)
	_scroll_content.add_child(_collection_state)
	_scroll_content.move_child(_collection_state,2)
	_collection_state.custom_minimum_size.y=0
	_layout_book_controls()
	_refresh_book()

func _layout_book_controls() -> void:
	if not is_inside_tree(): return
	if not is_instance_valid(_scroll):
		return
	var scale_factor := Paper.physical_scale(self)
	var tabs_height := maxf(44.0/scale_factor,_tabs.get_combined_minimum_size().y if is_instance_valid(_tabs) else 0.0)
	var detail_height := maxf(32.0/scale_factor,_photo_details.get_combined_minimum_size().y if is_instance_valid(_photo_details) else 0.0)
	var nav_height := maxf(44.0/scale_factor,_nav.get_combined_minimum_size().y if is_instance_valid(_nav) else 0.0)
	var top_height := tabs_height + detail_height + 2.0/scale_factor
	if is_instance_valid(_tabs):
		_tabs.position=Vector2.ZERO
		_tabs.size=Vector2(size.x,tabs_height)
	if is_instance_valid(_collection_state):
		_collection_state.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if is_instance_valid(_photo_details):
		_photo_details.position=Vector2(0,tabs_height+2.0/scale_factor)
		_photo_details.size=Vector2(size.x,detail_height)
	if is_instance_valid(_nav):
		_nav.position=Vector2(0,maxf(0.0,size.y-nav_height-2.0/scale_factor))
		_nav.size=Vector2(size.x,nav_height)
	# Keep the actual scroll clip pinned to the book bounds. Spacers reserve the
	# fixed header and pager bands within that clipped viewport.
	if is_instance_valid(_top_spacer):
		_top_spacer.custom_minimum_size=Vector2(0,ceilf(top_height)+2.0)
	if is_instance_valid(_bottom_spacer):
		_bottom_spacer.custom_minimum_size=Vector2(0,nav_height+4.0/scale_factor)
	if is_instance_valid(_scroll_content):
		_scroll_content.add_theme_constant_override("separation",0)

func _set_category(category: String) -> void:
	_category=category
	# The register opens where the last one came back.
	_page=floori(maxi(0,_rescued()-1)/float(RegisterSheet.ROWS*2)) if category=="register" else 0
	_refresh_book()

func _rescued() -> int:
	return int((_progress.get("refit") as Dictionary).get("names",0)) if _progress!=null and _progress.get("refit") is Dictionary else 0

## People are in it from the first fight on; before that nobody would know who they are.
func _has_register() -> bool:
	return _rescued()>0 or _progress!=null and _progress.get("refit") is Dictionary and int(_progress.refit.get("fights",0))>0

func _change_page(amount: int) -> void:
	var pages := maxi(1,ceili(float(_entries().size())/float(_page_capacity())))
	_page=clampi(_page+amount,0,pages-1)
	_refresh_book()

## The first sticker of the page, or its tab while the page is empty.
func select_first() -> void:
	for tile: Control in _spread.get_children():
		if tile.visible and tile.focus_mode==Control.FOCUS_ALL:
			tile.grab_focus()
			return
	var tab := _tabs.get_node_or_null("AlbumTab_"+_category) as Button
	if tab!=null: tab.grab_focus()

## Shoulder buttons, triggers, Q and E, wherever the choice stands. A photo opened
## over the book keeps the choice to itself.
func _unhandled_input(event: InputEvent) -> void:
	var page := PageKeys.page(event)
	var shelf := PageKeys.shelf(event)
	if page==0 and shelf==0 or not is_visible_in_tree(): return
	var chosen := get_viewport().gui_get_focus_owner()
	var overlay := _find_modal_overlay()
	if overlay!=null and chosen!=null:
		var sheet := overlay.find_child("AdaptiveMenuPanel",true,false)
		if sheet!=null and not sheet.is_ancestor_of(chosen): return
	get_viewport().set_input_as_handled()
	if page!=0:
		if _page+page<0 or _page+page>=pages: return
		_change_page(page)
	else:
		var kinds := _tabs.get_children().filter(func(tab: Node) -> bool: return tab.visible)
		var at := kinds.find_custom(func(tab: Node) -> bool: return str(tab.name)=="AlbumTab_"+_category)
		_set_category(str(kinds[posmod(at+shelf,kinds.size())].name).trim_prefix("AlbumTab_"))
	select_first()

func _refresh_book() -> void:
	_built_profile="%s:%s:%s" % [Paper.physical_scale(self),_compact_cards(),_page_capacity()]
	if _progress==null or not is_instance_valid(_spread):
		return
	_describe(_category_prompt())
	var any_photos := _set_tab_labels(Paper.physical_scale(self))
	_collection_state.visible = not any_photos and _category not in ["fail","own","back","register"] and (_region==Programme.REGION or BossPhotos.entries(_region,_progress.photos).is_empty())
	_collection_state.text = "拿到銅牌就會有第一幕。" if _region == Programme.REGION else "你現在一張都沒有，票票還在等你。"
	_time_button.visible=_region=="welcome"
	_back_button.visible=_region!=Programme.REGION
	# Every print the player made is on one shelf, whatever district it came from.
	var areas := _nav.get_node("AlbumRegionSelector") as Control
	areas.visible=_category not in ["own","register"]
	_register_button.visible=_has_register()
	# The page buttons and the page number stay where they were.
	var gap := _nav.get_node("AlbumRegionGap") as Control
	gap.custom_minimum_size.x=areas.get_combined_minimum_size().x
	gap.visible=not areas.visible
	for tab in [_normal_button,_devil_button,_own_button,_time_button,_fail_button,_back_button,_register_button]:
		var art := tab.get_node_or_null("CollageArt") as Collage.Item
		if art!=null: art.set_chosen(str(tab.name)=="AlbumTab_"+_category)
	_fail_button.visible=not _arcade_games().is_empty()
	_empty_message.text="你還沒印過拍貼。去找一台拍貼機，拍完可以自己貼。" if _category=="own" else "這頁還是空的。"
	var entries := _entries()
	if _region=="nightmarket" and entries.is_empty():
		_empty_message.text="夜市的攤子還沒有擺出來。"
	elif _region=="circus" and entries.is_empty():
		_empty_message.text="馬戲團這一頁還沒有開放。"
	elif _region=="toy" and entries.is_empty():
		_empty_message.text="玩具城這一頁還沒有開放。"
	elif _region=="garden" and entries.is_empty():
		_empty_message.text="溫室這一頁還沒有開放。"
	elif _region=="hotel" and entries.is_empty():
		_empty_message.text="旅館的攤子還沒有擺出來。"
	elif _region=="sky" and entries.is_empty():
		_empty_message.text="雲端的攤子還沒有擺出來。"
	elif _region=="cinema" and entries.is_empty():
		_empty_message.text="影城的攤子還沒有擺出來。"
	elif _region=="theatre" and entries.is_empty():
		_empty_message.text="劇場那八場在另外一本裡面。"
	var capacity := _page_capacity()
	var page_count := maxi(1,ceili(float(entries.size())/float(capacity)))
	pages=page_count
	_page=clampi(_page,0,page_count-1)
	_page_label.text="第 %d / %d 頁" % [_page+1,page_count]
	var previous := get_node_or_null("AlbumPageControls/AlbumPreviousPage") as Button
	var next := get_node_or_null("AlbumPageControls/AlbumNextPage") as Button
	if previous != null:
		previous.disabled=_page<=0
	if next != null:
		next.disabled=_page>=page_count-1
	_empty_message.visible=entries.is_empty()
	for child in _spread.get_children():
		_spread.remove_child(child)
		child.queue_free()
	if entries.is_empty():
		_spread_surface.custom_minimum_size.y=0
		return
	_apply_responsive_spread_columns()
	for entry_index in range(entries.size()):
		var tile := _photo_tile(entries[entry_index])
		tile.name="AlbumPhoto_"+str(entries[entry_index].id)
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tile.visible=entry_index>=_page*capacity and entry_index<(_page+1)*capacity
		_spread.add_child(tile)
	_spread_surface.custom_minimum_size.y=_spread.get_combined_minimum_size().y+4.0/Paper.physical_scale(self)
	Paper.adapt_menu(self,Paper.physical_scale(self))
	_apply_responsive_spread_columns()
	call_deferred("_fit_album_cards_to_available_height")

func _on_viewport_size_changed() -> void:
	if not is_inside_tree(): return
	var scale_factor := Paper.physical_scale(self)
	Paper.adapt_menu(self,scale_factor)
	_set_tab_labels(scale_factor)
	if is_instance_valid(_photo_details):
		_photo_details.custom_minimum_size.y=32.0/scale_factor
	_layout_book_controls()
	_apply_responsive_spread_columns()
	call_deferred("_fit_album_cards_to_available_height")

## Return whether the selected district already has a collectible. This also
## keeps both full and compact tab labels in sync after a resize or a switch.
func _set_tab_labels(scale_factor: float) -> bool:
	if not is_instance_valid(_normal_button) or _progress == null:
		return false
	var compact := scale_factor < 0.9
	var special := _region == Programme.REGION
	var normal := Programme.count(_progress.photos) if special else int(_progress.normal_count_for_zone(_region))
	var devil := Programme.count(_progress.photos, true) if special else int(_progress.devil_count(_region))
	_sync_door(devil)
	var time_count := _time_count() if _region == "welcome" else 0
	if special:
		_normal_button.text = ("終場 " if compact else "終場拍貼  ") + "%d / %d" % [normal, Programme.ACTS]
		_devil_button.text = "小惡魔 %d / %d" % [devil, Programme.ACTS]
	else:
		_normal_button.text = ("普通 %d / 18" if compact else "普通拍貼  %d / 18") % normal
		_devil_button.text = ("小惡魔 %d / 12" if compact else "小惡魔  %d / 12") % devil
	_normal_button.tooltip_text = Programme.HINT if special else ""
	_devil_button.tooltip_text = Programme.ENCORE_HINT if special else ""
	_time_button.text = ("四時 %d / %d" if compact else "時段與事件  %d / %d") % [time_count,_time_total()]
	if is_instance_valid(_back_button) and not special: _back_button.text = ("回來 %d / 18" if compact else "回來的人  %d / 18") % mini(normal, 18)
	if is_instance_valid(_own_button): _own_button.text = ("自己印 %d" if compact else "自己印  %d") % _prints().size()
	if is_instance_valid(_register_button): _register_button.text = ("名冊 %d" % _rescued()) if compact else "名冊  %d / %d" % [_rescued(),MissingNames.TOTAL]
	if is_instance_valid(_fail_button):
		_fail_button.text = ("失敗 %d / %d" if compact else "失敗拍貼  %d / %d") % [_fail_count(),_arcade_games().size()]
	return normal + devil + time_count > 0

func _apply_responsive_spread_columns() -> void:
	if not is_instance_valid(_spread):
		return
	var physical_width := get_viewport_rect().size.x * Paper.physical_scale(self)
	var wide_layout := physical_width >= 1200.0
	_spread.columns=2 if _category=="register" else 4 if wide_layout or _category=="own" else 2
	(_spread as StickerPages).rings=roundf(get_viewport_rect().size.x*0.081) if wide_layout else 0.0
	_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	if is_instance_valid(_spread_surface):
		_spread_surface.custom_minimum_size.y=(_spread.get_combined_minimum_size().y+4.0/Paper.physical_scale(self)) if _spread.get_child_count()>0 else 0.0
	_spread.add_theme_constant_override("h_separation",8.0/Paper.physical_scale(self))
	_spread.add_theme_constant_override("v_separation",8.0/Paper.physical_scale(self))
	if _progress != null and is_instance_valid(_page_label):
		var focused := get_viewport().gui_get_focus_owner()
		if focused!=null and focused.get_parent()==_spread:
			_page=floori(float(focused.get_index())/_page_capacity())
		var page_count := maxi(1, ceili(float(_entries().size()) / float(_page_capacity())))
		_page=clampi(_page,0,page_count-1)
		_page_label.text="第 %d / %d 頁" % [_page+1,page_count]
		for entry_index in range(_spread.get_child_count()):
			(_spread.get_child(entry_index) as Control).visible=entry_index>=_page*_page_capacity() and entry_index<(_page+1)*_page_capacity()
		call_deferred("_fit_album_cards_to_available_height")
		# Containers settle a frame later while the page is still swinging in.
		if not get_tree().process_frame.is_connected(_fit_album_cards_to_available_height):
			get_tree().process_frame.connect(_fit_album_cards_to_available_height, CONNECT_ONE_SHOT)

## Height between the first row and the pager, in this page's own units so the
## entrance animation cannot change it.
func _room_for_cards() -> float:
	var to_page := get_global_transform().affine_inverse()
	return (to_page*_nav.global_position).y-(to_page*_spread.global_position).y-2.0

func _compact_cards() -> bool:
	return get_viewport_rect().size.y*Paper.physical_scale(self)<550.0

func _queue_profile_rebuild() -> void:
	if _rebuild_queued or _progress==null:
		return
	_rebuild_queued=true
	call_deferred("_rebuild_profile")

func _rebuild_profile() -> void:
	if not is_inside_tree(): return
	_rebuild_queued=false
	var profile := "%s:%s:%s" % [Paper.physical_scale(self),_compact_cards(),_page_capacity()]
	if profile==_built_profile:
		return
	_built_profile=profile
	var details := _details
	var focused := get_viewport().gui_get_focus_owner()
	var focused_name := str(focused.name) if focused!=null and focused.get_parent()==_spread else ""
	_refresh_book()
	_describe(details)
	if not focused_name.is_empty():
		var replacement := _spread.get_node_or_null(NodePath(focused_name)) as Control
		if replacement!=null and replacement.is_visible_in_tree(): replacement.grab_focus()

func _fit_album_cards_to_available_height() -> void:
	if not is_inside_tree(): return
	_layout_book_controls()
	_queue_profile_rebuild()
	if not is_instance_valid(_spread) or not is_instance_valid(_nav):
		return
	# Let the real caption and image minima win; trim only surplus card padding
	# when the modal's fixed header and pager leave less than the roomy height.
	var rows := float(maxi(1,ceili(float(_page_capacity())/maxi(1,_spread.columns))))
	var gap := float(_spread.get_theme_constant("v_separation"))
	for child in _spread.get_children():
		var tile := child as Control
		if tile is RegisterSheet: tile.custom_minimum_size.y=minf(_room_for_cards(),430.0)
		if not tile.visible or tile.get_child_count()==0:
			continue
		var available := (_room_for_cards()-gap*(rows-1.0))/rows
		var natural := (tile.get_child(0) as Control).get_combined_minimum_size().y
		var roomy := (98.0 if _compact_cards() and _category!="own" else 340.0)/Paper.physical_scale(self)
		var fitted := maxf(natural,minf(roomy,available)) if available>0.0 else maxf(natural,roomy)
		if not is_equal_approx(fitted,tile.custom_minimum_size.y):
			tile.custom_minimum_size.y=fitted
			tile.set_meta("menu_base_minimum",tile.custom_minimum_size)
	_spread_surface.custom_minimum_size.y=_spread.get_combined_minimum_size().y+4.0/Paper.physical_scale(self)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		get_viewport().set_input_as_handled()
	elif event is InputEventPanGesture or event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()

func _page_capacity() -> int:
	if _category=="register": return 2
	var physical_width := get_viewport_rect().size.x * Paper.physical_scale(self)
	var wide := physical_width >= 1200.0
	if wide and (not is_instance_valid(_spread) or not is_instance_valid(_nav) or _spread.get_child_count()==0): return PAGE_SIZE
	if _compact_cards() or not is_instance_valid(_spread) or not is_instance_valid(_nav): return PAGE_SIZE if _category=="own" else 2
	# Use every current entry's natural minimum so changing pages cannot change capacity.
	var row_height := 0.0
	for tile in _spread.get_children():
		if tile.get_child_count()>0:
			row_height=maxf(row_height,(tile.get_child(0) as Control).get_combined_minimum_size().y)
	var available := _room_for_cards()
	var two_rows := row_height>0.0 and available>=2.0*row_height+_spread.get_theme_constant("v_separation")
	if wide: return PAGE_SIZE*2 if two_rows else PAGE_SIZE
	return PAGE_SIZE if two_rows or _category=="own" else 2

func _entries() -> Array[Dictionary]:
	var entries: Array[Dictionary]=[]
	match _category:
		"normal":
			# Photos of a fight, not cards: a boss nobody has beaten yet is not missing here.
			if _progress != null: entries.append_array(BossPhotos.entries(_region, _progress.photos))
			for game in _definitions:
				var identity := GameCatalog.identity(str(game.get("id","")))
				if identity.get("zone", "") != _region: continue
				entries.append(_game_entry(game,identity,false))
			if _region == Programme.REGION and _progress != null and _progress.photos.has(Finale.ID):
				entries.append(_entry(Finale.ID, "第 312 格", "翻到背面是日誌的最後一頁。回謝幕台可以再走一次。"))
			var explorations := [{"id":"photo-welcome-explore-1","name":"花壇裡的眼睛","how":"站到腳印上，先擺好表情再拍。"},{"id":"photo-welcome-explore-2","name":"歡迎牌的影子","how":"轉動展示燈，等影子進到框裡再拍。"},{"id":"photo-welcome-explore-3","name":"保人合照","how":"去借小角的立牌，坐在長椅上拍照。"},{"id":"photo-welcome-story-1","name":"門第一次開","how":"去導覽亭找票票報到。"},{"id":"photo-welcome-quest-1","name":"替小角作保","how":"把小角的三步工作做完。"},{"id":"photo-welcome-quest-2","name":"被轉過的入口牌","how":"把阿浪的三步工作做完。"}] if _region=="welcome" else []
			for exploration in explorations:
				var item := _entry(str(exploration.id),str(exploration.name),str(exploration.how))
				if item.id == WELCOME_STORY: item.story_region = "welcome"
				entries.append(item)
			var regional_story := RegionalVisit.entry(_region)
			if not regional_story.is_empty():
				entries.append(regional_story)
			var errand := ResidentErrands.entry(_region)
			if not errand.is_empty():
				entries.append(errand)
			for stop in PostcardStops.for_region(_region):
				if stop.kind != "story":
					entries.append(_entry(stop.id, stop.title, stop.instructions))
		"devil":
			for game in _definitions:
				var identity := GameCatalog.identity(str(game.get("id","")))
				if identity.get("zone", "") != _region: continue
				entries.append(_game_entry(game,identity,true))
			# Each finale tucks its keepsakes in after the twelve cards once
			# they exist; they are photos, not cards, so the page never lists them as missing.
			if _progress!=null and RiftCatalog.SHOWS.has(_region):
				var keepsakes: Array = RiftCatalog.SHOWS[_region].keepsakes
				for index in 2:
					var id := RiftCatalog.photo_id(_region, index == 1)
					if _progress.photos.has(id):
						entries.append(_entry(id,str(keepsakes[index * 2]),str(keepsakes[index * 2 + 1])+"這張不會算進拍貼數。"))
		"time":
			if _region!="welcome": return entries
			if _progress.photos.has(ClosingParty.ID):
				entries.append(_entry(ClosingParty.ID, "員工大合照 · 多一個人", "在月影劇台拍的，直播忘了關。回到三腳架那裡可以重拍。"))
			for phase in _time_phases:
				var id := str(phase.get("id",""))
				entries.append(_entry(TimeOfDay.postcard_id(id),str(phase.get("label","時段"))+" · "+str(phase.get("clock","")),"換到這個時段，再去導覽亭拍。"))
			# Island events' souvenir stickers share the page: they too are moments of the day.
			for row: Dictionary in IslandEventCatalog.EVENTS:
				entries.append(_entry(str(row.sticker),str(row.title),str(row.how)))
		"own":
			# The newest sticker is on the first page.
			var prints := _prints()
			for index in range(prints.size()-1,-1,-1):
				var print_entry := _entry("print-%d" % index,str(prints[index].title),"在%s印的。" % RegionRoutes.title(str(prints[index].zone)))
				print_entry.print_frame=str(prints[index].frame)
				print_entry.foil=bool(prints[index].foil)
				print_entry.strip=str(prints[index].source).begins_with("story:")
				if print_entry.foil: print_entry.instructions+="這張是閃亮版。"
				entries.append(print_entry)
			return entries
		"register":
			for sheet in RegisterSheet.count(): entries.append({"id":"register-%d" % sheet,"register":sheet})
			return entries
		"back":
			var met := {}
			for made: Dictionary in _prints():
				for who: Variant in made.get("who",[]): met[str(who)]=true
			for index in (Homecomers.table().people.get(_region,[]) as Array).size():
				var id := "%s:%d" % [_region,index]
				var photo := Homecomers.photo_of(id)
				var here: bool = _progress.photos.has(photo)
				var row := Homecomers.person(id)
				var entry := _entry("back-%s-%d" % [_region,index],str(row.name) if here else "還沒回來","「%s」" % str(row.line) if here else _way_back(photo))
				entry.homecomer=id if here else ""
				entry.met=met.has("back:"+id)
				entry.where=_way_name(photo)
				entries.append(entry)
			return entries
		"fail":
			for game in _arcade_games():
				var entry := _entry("fail-"+str(game.id),str(game.name)+" · 失敗","輸一次就會有，不會算進拍貼數。")
				entry.fail_game=str(game.id)
				entries.append(entry)
	var collected: Array[Dictionary] = []
	var waiting: Array[Dictionary] = []
	for entry in entries:
		if _progress != null and _collected(entry):
			collected.append(entry)
		else:
			waiting.append(entry)
	# Partitioning preserves catalog order within both groups and never changes IDs.
	collected.append_array(waiting)
	return collected

func _category_prompt() -> String:
	if _region == Programme.REGION and _category == "normal":
		return "終場節目單｜" + (Finale.hint(_progress) if _progress != null else Programme.HINT)
	match _category:
		"devil": return "小惡魔拍貼｜點空的格子可以補拍，但是補拍不算過關。"
		"back": return "回來的人｜這些人是你收普通拍貼帶回來的，收一張就會回來一個。"
		"register":
			var left: int = MissingNames.TOTAL-_rescued()
			if left<=0: return "名冊｜%d 個人全部都回來了。" % MissingNames.TOTAL
			return "名冊｜這些人要靠打架救。打架的時候拍照，人就會回來。" if _rescued()==0 else "名冊｜你打架的時候拍照救回 %d 個人了，還有 %d 個人在等。" % [_rescued(),left]
		"own": return "自己印的拍貼｜都是你在拍貼機拍完、自己貼的。"
		"time": return "明信片與事件｜換時段去拍，或是剛好遇到。"
		"fail": return "失敗拍貼｜每一款第一次輸掉的樣子，點了就會重播。"
		_:
			if _region == "welcome":
				return "普通拍貼｜點空的格子可以看怎麼拿。"
			return "普通拍貼｜12 款遊戲、3 處探索、1 張報到照、2 件工作。"

func _game_entry(game: Dictionary, identity: Dictionary, devil: bool) -> Dictionary:
	var photo_id: String = identity.devil_photo_id if devil else identity.photo_id
	var instructions := ("條件："+str(game.devil_hint)) if devil else "玩到結束就會有，輸了也算。"
	if not devil and bool(game.get("arcade",false)): instructions="拿到銅牌就會有。"
	instructions += "｜"+RegionRoutes.title(identity.zone)
	if _progress.photos.has(photo_id):
		var record: Dictionary = _progress.photos[photo_id]
		instructions += "｜"+("這張是補拍的" if record.get("acquisition_method","")=="retake" else "這張是玩到的")
		if devil: instructions += "｜"+("你有真的過關" if record.get("challenge_earned",record.get("acquisition_method","")!="retake") else "你還沒真的過關")
	else:
		instructions += "｜"+("可以補拍" if _progress.has_attempted_game(str(game.id)) else "先練一次才能補拍")
	var entry := _entry(photo_id,str(game.name)+(" · 小惡魔" if devil else ""),instructions)
	entry.game_id=str(game.id)
	entry.devil=devil
	return entry

## Postcards and island-event stickers kept, for the time page's tab.
func _time_count() -> int:
	var count := int(_progress.photos.has(ClosingParty.ID))
	for phase in _time_phases:
		if phase is Dictionary and _progress.photos.has(TimeOfDay.postcard_id(str(phase.get("id","")))):
			count+=1
	for sticker in IslandEventCatalog.sticker_ids():
		if _progress.photos.has(sticker): count+=1
	return count

func _time_total() -> int:
	return _time_phases.size()+IslandEventCatalog.EVENTS.size()+int(_progress.photos.has(ClosingParty.ID))

func _entry(photo_id: String, title: String, instructions: String) -> Dictionary:
	return {"id":photo_id,"title":title,"instructions":instructions}

## The game whose ordinary sticker this is, or {}.
func _game_of(photo_id: String) -> Dictionary:
	for game in _definitions:
		if GameCatalog.identity(str(game.get("id",""))).get("photo_id","")==photo_id: return game
	return {}

## The line over the page; it names the keys of whatever the player holds.
func _describe(line: String) -> void:
	_details=line
	Prompts.tell(_photo_details,line)

## Short enough for the tile: where the person who is missing can be found.
func _way_name(photo_id: String) -> String:
	var game := _game_of(photo_id)
	if not game.is_empty(): return str(game.name)
	if "-explore-" in photo_id: return "園區裡的拍照點"
	return "一段故事" if "-story-" in photo_id else "有人要你幫忙"

func _way_back(photo_id: String) -> String:
	var zone := RegionRoutes.title(_region)
	var game := _game_of(photo_id)
	if not game.is_empty(): return "他在%s的「%s」等你。把那一攤的普通拍貼拍到，他就會回來。" % [zone,str(game.name)]
	if "-explore-" in photo_id: return "他在%s的某個拍照點等你。到處走走，找到了就按 R 拍一張。" % zone
	if "-story-" in photo_id: return "把%s的故事聽完，他就會回來。" % zone
	return "%s有人需要幫忙。把事情幫他做完，他就會回來。" % zone

## Arcade games of the open region, in catalog order.
func _arcade_games() -> Array:
	var games: Array = []
	for game in _definitions:
		if bool(game.get("arcade",false)) and GameCatalog.identity(str(game.get("id",""))).get("zone","") == _region:
			games.append(game)
	return games

func _fail_count() -> int:
	var count := 0
	if _progress != null:
		for game in _arcade_games():
			if _progress.fail_stickers.has(str(game.id)): count+=1
	return count

func _prints() -> Array:
	return _progress.prints if _progress!=null and "prints" in _progress else []

func _collected(entry: Dictionary) -> bool:
	if entry.has("print_frame"): return true
	if entry.has("homecomer"): return not str(entry.homecomer).is_empty()
	if entry.has("fail_game"):
		return _progress.fail_stickers.has(str(entry.fail_game))
	return _progress.photos.has(entry.id)

func _fail_texture(game_id: String) -> Texture2D:
	var path := str(_progress.fail_stickers.get(game_id,{}).get("frame",""))
	return _legacy_ui_photo_texture(path) if not path.is_empty() else null

func _photo_tile(entry: Dictionary) -> Control:
	if entry.has("register"):
		var sheet := RegisterSheet.new()
		sheet.setup(int(entry.register),_rescued())
		sheet.custom_minimum_size=Vector2(200,200)
		return sheet
	var collected: bool=_collected(entry)
	var tile := Button.new()
	tile.name="AlbumPhoto_"+str(entry.id)
	var menu_scale := Paper.physical_scale(self)
	var compact_layout := _compact_cards()
	tile.custom_minimum_size=Vector2(200.0/menu_scale,(98.0 if compact_layout else 160.0)/menu_scale)
	tile.set_meta("menu_base_minimum",tile.custom_minimum_size)
	tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tile.focus_mode=Control.FOCUS_ALL
	tile.mouse_filter=Control.MOUSE_FILTER_STOP
	tile.text=""
	var stop := PostcardStops.lookup(entry.id)
	tile.tooltip_text = "查看原圖" if collected and entry.id in [ClosingParty.ID, Finale.ID] else str(entry.instructions)
	if not stop.is_empty():
		tile.tooltip_text = "查看原圖" if collected else "帶你去" + str(stop.spot)
	if entry.has("game_id"):
		tile.tooltip_text="查看原圖" if collected else ("可以補拍" if _progress.has_attempted_game(str(entry.game_id)) else "先練一次才能補拍")
	if entry.has("print_frame"):
		tile.tooltip_text="放大看"
		tile.custom_minimum_size=Vector2(120.0,150.0)/menu_scale
		tile.set_meta("menu_base_minimum",tile.custom_minimum_size)
		var stuck := StuckPrint.new()
		stuck.custom_minimum_size.y=(150.0 if compact_layout else 220.0)/menu_scale
		stuck.setup(tile,entry,_spread.get_child_count(),_still(),StickerMachine.thumbnail)
		_wire_tile(tile,entry)
		return tile
	var inset := MarginContainer.new()
	inset.name="AlbumCardContent"
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]:
		inset.add_theme_constant_override("margin_"+side,ceili(8.0/menu_scale))
	tile.add_child(inset)
	var content_row: BoxContainer = HBoxContainer.new() if compact_layout else VBoxContainer.new()
	content_row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content_row.add_theme_constant_override("separation",8 if compact_layout else 0)
	inset.add_child(content_row)
	var photo_frame := PanelContainer.new()
	photo_frame.name="SavedPhotoFrame"
	photo_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	photo_frame.custom_minimum_size=Vector2(144.0/menu_scale,81.0/menu_scale) if compact_layout else Vector2(188.0/menu_scale,100.0/menu_scale)
	photo_frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	photo_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	if compact_layout:
		photo_frame.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		photo_frame.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		photo_frame.size_flags_stretch_ratio=0.0
	# A waiting slot shows only a dashed outline drawn by its card.
	var frame_style: StyleBox = Paper.plaque(Paper.DEEP) if collected else StyleBoxEmpty.new()
	frame_style.content_margin_left=4.0/menu_scale
	frame_style.content_margin_right=4.0/menu_scale
	frame_style.content_margin_top=4.0/menu_scale
	frame_style.content_margin_bottom=4.0/menu_scale
	photo_frame.add_theme_stylebox_override("panel",frame_style)
	content_row.add_child(photo_frame)
	var texture: Texture2D = null
	if entry.has("homecomer"): texture = Homecomers.bust(str(entry.homecomer)) if collected else null
	elif collected: texture = _fail_texture(str(entry.fail_game)) if entry.has("fail_game") else _saved_texture(str(entry.id))
	if texture!=null:
		if entry.has("homecomer"): photo_frame.add_child(_backdrop())
		var thumbnail := TextureRect.new()
		thumbnail.texture=texture
		thumbnail.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		thumbnail.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED if entry.has("homecomer") else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumbnail.custom_minimum_size=Vector2.ZERO if compact_layout else Vector2(180.0/menu_scale,92.0/menu_scale)
		thumbnail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		thumbnail.size_flags_vertical=Control.SIZE_EXPAND_FILL
		thumbnail.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if entry.has("homecomer"): thumbnail.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		photo_frame.add_child(thumbnail)
	else:
		var fallback_text := "照片糊了" if collected else ("空的" if entry.has("homecomer") else "還沒拍")
		var blank := Paper.label(fallback_text,16,Paper.TEAL if collected else Paper.INK)
		blank.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		blank.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		blank.custom_minimum_size=Vector2.ZERO
		blank.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		blank.size_flags_vertical=Control.SIZE_EXPAND_FILL
		photo_frame.add_child(blank)
	var title := Paper.label(str(entry.title),17)
	if collected: title.add_theme_color_override("font_color",Paper.TICKET_INK)
	title.name="AlbumPhotoTitle"
	title.custom_minimum_size.x=0
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var copy_column: VBoxContainer = VBoxContainer.new() if compact_layout else null
	if compact_layout:
		copy_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		copy_column.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		copy_column.add_theme_constant_override("separation",4)
		content_row.add_child(copy_column)
		copy_column.add_child(title)
	else:
		content_row.add_child(title)
	var status := Paper.label("已收藏" if collected else "還沒拍",16,Paper.TEAL if collected else Paper.INK)
	if collected and entry.id == Finale.ID:
		status.text = "已收藏 · 謝幕"
	elif collected and entry.has("story_region"):
		status.text="已收藏 · 主線"
		tile.tooltip_text="翻看照片"
	if collected and entry.has("story_errand"):
		status.text="已收藏 · 工作"
	if entry.has("boss"):
		status.text="已收藏 · 頭目"
		tile.tooltip_text="看大張的"
	if entry.has("homecomer"):
		status.text="合照過了" if bool(entry.met) else "已經回來了" if collected else str(entry.get("where","還在等你"))
		tile.tooltip_text="看看他說了什麼" if collected else str(entry.instructions)
	if entry.has("fail_game"):
		status.text="已收藏 · 可重播" if collected else "你還沒輸過"
		tile.tooltip_text="重播" if collected else "輸一次就會有"
	if collected and entry.has("game_id"):
		status.text="已收藏 · "+("補拍" if _progress.photos[entry.id].get("acquisition_method","")=="retake" else "遊戲")
	if not collected and entry.has("game_id"):
		status.text="可以補拍" if _progress.has_attempted_game(str(entry.game_id)) else "先練再補拍"
	if collected: status.add_theme_color_override("font_color",Paper.DEEP_TEAL)
	if not stop.is_empty() and not collected:
		status.text = PostcardStops.TYPES[stop.kind] + " · " + str(stop.spot)
	status.name="AlbumPhotoStatus"
	(copy_column if compact_layout else content_row).add_child(status)
	var method := Paper.label(str(entry.instructions),16,Paper.INK)
	method.visible=false
	(copy_column if compact_layout else content_row).add_child(method)
	_wire_tile(tile,entry)
	_set_children_mouse_ignored(tile)
	var card := Collage.dress(tile,"polaroid",_spread.get_child_count())
	card.set_chosen(collected)
	return tile

func _wire_tile(tile: Button, entry: Dictionary) -> void:
	var show_details := func(): _describe(str(entry.title)+"｜"+str(entry.instructions))
	tile.mouse_entered.connect(show_details)
	tile.focus_entered.connect(show_details)
	tile.pressed.connect(func(): _open_collected_photo(entry,tile))

func _set_children_mouse_ignored(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter=Control.MOUSE_FILTER_IGNORE
		_set_children_mouse_ignored(child)

func _open_collected_photo(entry: Dictionary, tile: Button) -> void:
	if entry.has("fail_game"):
		_open_fail_replay(entry,tile)
		return
	if entry.has("print_frame"):
		_open_print(entry,tile)
		return
	if entry.has("homecomer"):
		_describe(str(entry.title)+"｜"+str(entry.instructions))
		return
	if not _progress.photos.has(entry.id):
		if entry.has("game_id"):
			if _progress.has_attempted_game(str(entry.game_id)):
				retake_requested.emit(str(entry.game_id),bool(entry.devil))
			else:
				practice_requested.emit(str(entry.game_id),bool(entry.devil))
			return
		_describe(str(entry.instructions))
		if not PostcardStops.lookup(entry.id).is_empty():
			postcard_pinned.emit(str(entry.id))
		return
	var photo_id := str(entry.id)
	var has_original := _has_original_photo_path(photo_id)
	var texture := _saved_original_texture(photo_id)
	var original := texture != null
	if texture == null:
		texture = _saved_texture(photo_id)
		if texture != null and not has_original:
			_describe(str(entry.title) + "｜原圖已經不在了，只剩下這一格。")
		elif texture != null:
			_describe(str(entry.title) + "｜原圖打不開，先看這一格吧。")
	var illustration := texture != null and texture.resource_path == WELCOME_PRINT
	# Welcome has always awarded a story card, without a frame file.
	# For an unreadable old regional card never invent a saved photograph.
	if texture == null and (entry.has("story_region") or entry.has("story_errand")):
		var district := str(entry.get("story_region", entry.get("story_errand", "")))
		var index: int = RegionRoutes.ORDER.find(district)
		var sheet := DistrictArt.open(DistrictArt.FLATS)
		if index >= 0 and sheet != null:
			var backdrop := AtlasTexture.new()
			backdrop.atlas = sheet
			backdrop.region = DistrictArt.cell(sheet, index, 2.0)
			texture = backdrop
			illustration = true
	var back := ScriptPages.page(photo_id, _progress.photos.get(photo_id, {}) if _progress != null else {})
	if texture == null and back.is_empty():
		if entry.has("story_region"):
			story_replay_requested.emit(str(entry.story_region))
		elif entry.has("story_errand"):
			errand_replay_requested.emit(str(entry.story_errand))
		else:
			_describe("這張照片糊掉了，先幫你留在本子裡。")
		return
	var modal_overlay := _find_modal_overlay()
	if modal_overlay == null:
		_describe("這張照片打不開。")
		return
	var viewer := PhotoViewer.new()
	var replay := Callable()
	if entry.has("story_region"):
		replay = func(): story_replay_requested.emit(str(entry.story_region))
	elif entry.has("story_errand"):
		replay = func(): errand_replay_requested.emit(str(entry.story_errand))
	elif photo_id in [ClosingParty.ID, Finale.ID]:
		replay = func(): credits_requested.emit(photo_id)
		viewer.replay_label = "重看片尾"
		viewer.replay_tip = "再看一次你印的拍貼跟回來的人"
	if illustration: viewer.source_label = "存檔照片"
	elif not original and texture != null: viewer.source_label = "拍貼本裡的那一格"
	viewer.focus_resolver = _resolve_origin.bind(tile.name)
	if entry.has("boss") or photo_id in [ClosingParty.ID, Finale.ID]: viewer.decorate = func(): decorate_requested.emit(photo_id)
	viewer.setup(texture,str(entry.title),tile,replay,back)
	modal_overlay.add_child(viewer)

func _open_print(entry: Dictionary, tile: Button) -> void:
	var texture := StickerMachine.thumbnail(str(entry.print_frame))
	var modal_overlay := _find_modal_overlay()
	if texture == null or modal_overlay == null:
		_describe("這張照片打不開。")
		return
	var viewer := PhotoViewer.new()
	viewer.source_label=Prompts.words(str(entry.instructions))
	viewer.print_frame=str(entry.print_frame)
	viewer.focus_resolver=_resolve_origin.bind(tile.name)
	viewer.setup(texture,str(entry.title),tile,Callable(),{})
	modal_overlay.add_child(viewer)
	if bool(entry.get("foil",false)): viewer.shine(_still())


func _still() -> bool:
	return _progress!=null and bool(_progress.settings.get("reduced_motion",false))


## Resizing can change a spread from four slots to two while a photo is
## open. Resolve the replacement by id, including its new page.
func _resolve_origin(card_name: StringName) -> Control:
	var tile := _spread.get_node_or_null(NodePath(card_name)) as Control
	if tile == null: return null
	if not tile.visible:
		_page = floori(float(tile.get_index()) / _page_capacity())
		_refresh_book()
		tile = _spread.get_node_or_null(NodePath(card_name)) as Control
	return tile


func _open_fail_replay(entry: Dictionary, tile: Button) -> void:
	var game_id := str(entry.fail_game)
	if not _progress.fail_stickers.has(game_id):
		_describe(str(entry.instructions))
		return
	var modal_overlay := _find_modal_overlay()
	if modal_overlay == null:
		_describe("這張照片打不開。")
		return
	var path := "res://game/minigames/arcade/%s_driver.gd" % str(GameCatalog.find(game_id).get("mode",""))
	var view_script: Script = (load(path) as Script).new().view_script if ResourceLoader.exists(path) else null
	var viewer := FailReplayViewer.new()
	viewer.setup(str(entry.title),_fail_texture(game_id),_progress.fail_replay(game_id),view_script,tile)
	modal_overlay.add_child(viewer)

func _has_original_photo_path(photo_id: String) -> bool:
	var photo: Variant = _progress.photos.get(photo_id, {})
	if not photo is Dictionary:
		return false
	var originals: Variant = photo.get("original_frames", [])
	return originals is Array and not originals.is_empty()

func _saved_original_texture(photo_id: String) -> Texture2D:
	var photo: Variant = _progress.photos.get(photo_id, {})
	if not photo is Dictionary:
		return null
	var original_frames: Variant = photo.get("original_frames", [])
	if not original_frames is Array or original_frames.is_empty():
		return null
	var path_value: Variant = original_frames[0]
	if typeof(path_value) != TYPE_STRING or str(path_value).strip_edges().is_empty():
		return null
	if not _progress.has_method("_read_game_photo_original_image"):
		return null
	_original_decode_count += 1
	var image: Image = _progress.call("_read_game_photo_original_image", photo_id, str(path_value))
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)

func _find_modal_overlay() -> Control:
	var ancestor: Node = self
	while ancestor != null:
		if ancestor is PanelContainer and ancestor.name == "AdaptiveMenuPanel":
			var host := ancestor.get_parent()
			if host is CenterContainer:
				host=host.get_parent()
			if host is Control:
				return host as Control
		ancestor=ancestor.get_parent()
	return null

func _blank_tile() -> Control:
	var blank := PanelContainer.new()
	blank.custom_minimum_size=Vector2(0,98)
	blank.add_theme_stylebox_override("panel",Paper.plaque())
	var label := Paper.label("空格",16,Paper.INK)
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	blank.add_child(label)
	return blank

## The curtain of the zone's sticker machine, behind somebody who came back.
func _backdrop() -> TextureRect:
	var cloth := TextureRect.new()
	cloth.name="HomecomerBackdrop"
	cloth.texture=Stamps.art("bg_"+_region)
	cloth.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cloth.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cloth.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return cloth

func _saved_texture(photo_id: String) -> Texture2D:
	var saved := _read_thumbnail(photo_id)
	if saved == null and photo_id == WELCOME_STORY and ResourceLoader.exists(WELCOME_PRINT):
		return load(WELCOME_PRINT) as Texture2D
	return saved


func _read_thumbnail(photo_id: String) -> Texture2D:
	var photo: Variant=_progress.photos.get(photo_id,{})
	if not photo is Dictionary:
		return null
	var frames: Variant=photo.get("frames",[])
	if not frames is Array:
		return null
	var is_game_photo := false
	for zone: String in GameCatalog.DATA_PATHS:
		if photo_id.begins_with("photo-%s-game-" % zone) or photo_id.begins_with("photo-%s-devil-" % zone):
			is_game_photo = true
			break
	for frame_index in range(mini(frames.size(),MAX_PHOTO_FRAME_CANDIDATES)):
		var path_value: Variant=frames[frame_index]
		if typeof(path_value)!=TYPE_STRING or str(path_value).strip_edges().is_empty():
			continue
		var path := str(path_value)
		if is_game_photo:
			if _game_photo_texture_cache.has(path):
				var cached: Variant=_game_photo_texture_cache[path]
				if cached is Texture2D:
					return cached
				continue
			_thumbnail_decode_count+=1
			var image_cache: Dictionary={}
			var image: Image=_progress.call("_read_game_photo_image",photo_id,path,image_cache) if _progress.has_method("_read_game_photo_image") else null
			if image==null:
				var legacy_texture := _legacy_ui_photo_texture(path)
				_game_photo_texture_cache[path]=legacy_texture
				if legacy_texture!=null:
					return legacy_texture
				continue
			var game_texture := ImageTexture.create_from_image(image)
			_game_photo_texture_cache[path]=game_texture
			return game_texture
		if FileAccess.file_exists(path) and _photo_loader.is_valid():
			var texture: Variant=_photo_loader.call(path)
			if texture is Texture2D:
				return texture
	return null

func _legacy_ui_photo_texture(path: String) -> Texture2D:
	# Album records also include older exploration images and postcards that are
	# not minigame captures. Bound the generic UI loader before it decodes them;
	# Progress keeps its stricter 320x180 validation for game-result records.
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null:
		return null
	var length := file.get_length()
	if length<45 or length>MAX_LEGACY_UI_PHOTO_BYTES:
		file.close()
		return null
	var header := file.get_buffer(24)
	file.close()
	var signature := PackedByteArray([137,80,78,71,13,10,26,10])
	if header.size()!=24 or header.slice(0,8)!=signature or header.slice(12,16).get_string_from_ascii()!="IHDR":
		return null
	var width := _album_png_u32(header,16)
	var height := _album_png_u32(header,20)
	if width<=0 or height<=0 or width>4096 or height>4096 or width*height>4*1024*1024:
		return null
	if not _photo_loader.is_valid():
		return null
	var texture: Variant=_photo_loader.call(path)
	return texture as Texture2D if texture is Texture2D else null

func _album_png_u32(bytes: PackedByteArray, offset: int) -> int:
	return (int(bytes[offset])<<24) | (int(bytes[offset+1])<<16) | (int(bytes[offset+2])<<8) | int(bytes[offset+3])
