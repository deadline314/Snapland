extends VBoxContainer
## Read-only stamp catalogue backed by the stable Progress achievement and photo IDs.

const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const TimeOfDay = preload("res://game/core/time_of_day.gd")
const GameCatalog = preload("res://game/core/game_catalog.gd")
const ProgressScript = preload("res://game/core/progress.gd")

class StampMark extends Control:
	var number := "01"
	var unlocked := false
	## An inked rubber stamp, pressed a little crooked and worn thin in places.
	## Until it is earned the page only shows the pencilled ring it will fill.
	func _draw() -> void:
		var center := size*0.5
		var reach := minf(size.x,size.y)*0.5-3.0
		var tone := Paper.GOLD if unlocked else Paper.WOOD
		var turn := (float(posmod(hash(number),7))-3.0)*0.05 if unlocked else 0.0
		draw_set_transform(center,turn,Vector2.ONE)
		if unlocked:
			draw_arc(Vector2.ZERO,reach-1.5,0,TAU,48,tone,3.0,true)
			draw_circle(Vector2.ZERO,reach-6.0,tone)
			draw_arc(Vector2.ZERO,reach-9.5,0,TAU,48,Color(Paper.ON_ACCENT,0.7),1.0,true)
			for speck in 14:
				var at := Vector2.from_angle(speck*2.4+hash(number)%9)*reach*sqrt((speck+1.0)/15.0)
				draw_circle(at,1.2+0.5*(speck%3),Color(Paper.FRAME,0.55))
		else:
			for part in 12: draw_arc(Vector2.ZERO,reach-2.0,part*TAU/12.0,(part+0.55)*TAU/12.0,6,tone,2.0,true)
		var face := Paper.numeral_font()
		var type := 24 if number.length()<3 else 20
		var baseline := roundf((face.get_ascent(type)-face.get_descent(type))*0.5)
		draw_string(face,Vector2(-reach,baseline),number,HORIZONTAL_ALIGNMENT_CENTER,reach*2.0,type,Paper.ON_ACCENT if unlocked else Paper.TEAL)
		draw_set_transform(Vector2.ZERO)

var _progress: Node
var _games: Array = []
var _zone := "welcome"
var _game_section: VBoxContainer
var _milestone_section: HFlowContainer
var _milestone_heading: Label
var _game_tab: Button
var _milestone_tab: Button
var _page := 0
var _page_controls: HBoxContainer
var _page_label: Label
var _content_scroll: ScrollContainer
var _game_body: BoxContainer
var _game_summary: BoxContainer
var _summary_title: Label
var _summary_copy: Label
var _pagination_queued := false
var _game_grid: GridContainer

func setup(progress: Node, games: Array, zone: String = "") -> void:
	_progress=progress
	_games=GameCatalog.definitions(zone) if not zone.is_empty() else games.duplicate(true)
	_zone="welcome"
	if not zone.is_empty(): _zone=zone
	elif not _games.is_empty(): _zone=str(GameCatalog.identity(str(_games[0].get("id",""))).get("zone","welcome"))

func _ready() -> void:
	if not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",6)
	var tabs := HBoxContainer.new()
	tabs.name="AchievementCategoryTabs"
	add_child(tabs)
	_game_tab=Paper.button("設施印章",func(): _set_section("games"),tabs)
	_game_tab.name="AchievementTab_games"
	_milestone_tab=Paper.button("全島成就",func(): _set_section("milestones"),tabs)
	_milestone_tab.name="AchievementTab_milestones"
	for tab in [_game_tab,_milestone_tab]:
		tab.custom_minimum_size=Vector2(0,44)
		tab.toggle_mode=true
	var scroll := ScrollContainer.new()
	_content_scroll=scroll
	scroll.name="AdaptiveMenuScroll"
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.gui_input.connect(_on_scroll_gui_input)
	scroll.resized.connect(_queue_page_fit)
	add_child(scroll)
	var content := VBoxContainer.new()
	content.name="AchievementContent"
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",10)
	scroll.add_child(content)
	var game_card := PanelContainer.new()
	_game_section=VBoxContainer.new()
	_game_section.name="MinigameStampSection"
	_game_section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_game_section.add_child(game_card)
	var surface := Paper.plaque()
	# The compact spread already has framed cards. A thin outer margin leaves
	# enough vertical room for their real two-line captions at 125% text.
	surface.content_margin_left=8
	surface.content_margin_right=8
	surface.content_margin_top=4
	surface.content_margin_bottom=4
	game_card.add_theme_stylebox_override("panel",surface)
	game_card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_game_body=BoxContainer.new()
	_game_body.vertical=true
	_game_body.add_theme_constant_override("separation",8)
	game_card.add_child(_game_body)
	_game_summary=BoxContainer.new()
	_game_summary.vertical=true
	_game_summary.add_theme_constant_override("separation",6)
	_summary_title=Paper.section_title("%s設施｜首張拍貼 · %d 枚" % [{"welcome":"迎賓","harbor":"碼頭","candy":"糖廠"}.get(_zone,"迎賓"),_games.size()])
	_summary_copy=Paper.label("這一區還沒有開攤，所以沒有章。" if _games.is_empty() else "每一款拍到一張就會蓋章，哪一種都可以。",16,Paper.INK)
	_game_summary.add_child(_summary_title)
	_game_summary.add_child(_summary_copy)
	_game_body.add_child(_game_summary)
	var columns := GridContainer.new()
	_game_grid=columns
	columns.name="MinigameStampGrid"
	columns.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	columns.resized.connect(_fit_stamp_columns.bind(columns))
	columns.resized.connect(_queue_page_fit)
	_fit_stamp_columns.call_deferred(columns)
	var viewport_width := get_viewport().get_visible_rect().size.x
	columns.columns=clampi(floori(viewport_width/245.0),2,4)
	columns.add_theme_constant_override("h_separation",8)
	columns.add_theme_constant_override("v_separation",8)
	_game_body.add_child(columns)
	for index in range(mini(12,_games.size())):
		var game: Dictionary=_games[index]
		var identity := GameCatalog.identity(str(game.get("id","")))
		if identity.is_empty(): continue
		var id := str(identity.achievement_id)
		var unlocked: bool=_progress.achievements.has(id)
		var tile := PanelContainer.new()
		tile.name="AchievementStamp_"+id
		tile.custom_minimum_size=Vector2(200.0/Paper.physical_scale(self),106)
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel",Paper.plaque(Paper.FRAME if unlocked else Paper.DEEP))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",7)
		tile.add_child(row)
		row.add_child(_stamp("%02d" % int(id.trim_prefix("ACH_GAME_")),unlocked))
		var copy := VBoxContainer.new()
		copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var title := Paper.label(str(game.get("name","設施 %02d" % (index+1))),17)
		title.name="StampCaption"
		title.custom_minimum_size.x=140.0/Paper.physical_scale(self)
		copy.add_child(title)
		copy.add_child(Paper.label("已蓋章" if unlocked else "還沒有",15,Paper.TEAL if unlocked else Paper.INK))
		var condition := Paper.label("拍到一張就會蓋章",16,Paper.INK)
		condition.name="StampCondition"
		copy.add_child(condition)
		row.add_child(copy)
		columns.add_child(tile)

	var milestone_card := PanelContainer.new()
	milestone_card.name="ParkMilestoneStampFrame"
	milestone_card.add_theme_stylebox_override("panel",surface.duplicate())
	milestone_card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_milestone_section=HFlowContainer.new()
	_milestone_section.add_theme_constant_override("h_separation",8)
	_milestone_section.add_theme_constant_override("v_separation",8)
	_milestone_section.resized.connect(_fit_milestone_spread)
	_milestone_section.name="ParkMilestoneStampSection"
	_milestone_section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_milestone_heading=Paper.label("全島成就",20,Paper.GOLD)
	_milestone_section.add_child(_milestone_heading)
	milestone_card.add_child(_milestone_section)
	var normal_games := _photo_count("photo-welcome-game-%d",12)
	var welcome_devils := int(_progress.devil_count("welcome"))
	var total_devils := 0
	for zone in _progress.ZONES:
		total_devils+=int(_progress.devil_count(str(zone)))
	var time_count := 0
	for photo_id in TimeOfDay.all_postcard_ids():
		if _progress.photos.has(photo_id):
			time_count+=1
	var thief_catches := int(_progress.get("thief_catches")) if "thief_catches" in _progress else 0
	var milestones := [
		{"id":"ACH_WELCOME_CLEAR","number":"N","title":"迎賓普通拍貼收齊","condition":"迎賓大道 12 張普通遊戲拍貼","current":normal_games,"target":12},
		{"id":"ACH_WELCOME_DEVILS","number":"D","title":"尾巴藏不住了","condition":"迎賓大道 12 張小惡魔","current":welcome_devils,"target":12},
		{"id":"ACH_ALL_DEVILS","number":"120","title":"一個都沒漏","condition":"十區 120 張小惡魔","current":total_devils,"target":120},
		{"id":TimeOfDay.ACHIEVEMENT_ALL_POSTCARDS,"number":"4","title":"四時留影","condition":"凌晨、中午、傍晚、晚上各拍一張","current":time_count,"target":4},
		{"id":ProgressScript.THIEF_ACHIEVEMENT,"number":"M","title":"團長的面具","condition":"要抓到怪盜三次","current":thief_catches,"target":ProgressScript.THIEF_CATCH_GOAL,
			"back":"背面蓋章：「馬戲團資產，團長專用」。報廢日期是七年前。"},
	]
	for item in milestones:
		var unlocked: bool=_progress.achievements.has(item.id)
		var tile := PanelContainer.new()
		tile.name="AchievementStamp_"+str(item.id)
		tile.add_theme_stylebox_override("panel",Paper.plaque(Paper.FRAME if unlocked else Paper.DEEP))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		tile.add_child(row)
		row.add_child(_stamp(str(item.number),unlocked))
		var copy := VBoxContainer.new()
		copy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		copy.add_child(Paper.label(str(item.title),19))
		copy.add_child(Paper.label(str(item.condition),16,Paper.INK))
		copy.add_child(Paper.label("已蓋章" if unlocked else "%d / %d" % [int(item.current),int(item.target)],15,Paper.TEAL if unlocked else Paper.INK))
		# A keepsake's back is only readable once it is in your hands.
		if unlocked and item.has("back"):
			var back := Paper.label("背面｜"+str(item.back),15,Paper.INK)
			back.name="AchievementBack_"+str(item.id)
			back.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			back.add_theme_color_override("font_color",Paper.TEAL)
			copy.add_child(back)
		row.add_child(copy)
		_milestone_section.add_child(tile)
	milestone_card.tooltip_text="成就只存在這台電腦，還沒有連上 Steam。"
	content.add_child(_game_section)
	content.add_child(milestone_card)
	_page_controls=HBoxContainer.new()
	_page_controls.name="AchievementPageControls"
	_page_controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_page_controls.alignment=BoxContainer.ALIGNMENT_CENTER
	add_child(_page_controls)
	var previous := Paper.button("← 上一頁",func(): _change_page(-1),_page_controls)
	previous.name="AchievementPreviousPage"
	var next := Paper.button("下一頁 →",func(): _change_page(1),_page_controls)
	next.name="AchievementNextPage"
	_page_label=Paper.label("",16,Paper.INK)
	_page_label.name="AchievementPageLabel"
	_page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_page_controls.add_child(_page_label)
	_page_controls.move_child(_page_label,1)
	_set_section("games")

func _stamp(number: String, unlocked: bool) -> Control:
	var stamp := StampMark.new()
	stamp.name="StampMark_"+number
	stamp.number=number
	stamp.unlocked=unlocked
	stamp.custom_minimum_size=Vector2(64,64)
	stamp.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	stamp.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return stamp

func _photo_count(pattern: String, count: int) -> int:
	var result := 0
	for index in range(1,count+1):
		if _progress.photos.has(pattern % index):
			result+=1
	return result

func _fit_stamp_columns(grid: GridContainer) -> void:
	if not is_instance_valid(grid): return
	var scale_factor := Paper.physical_scale(grid)
	var compact := grid.get_viewport_rect().size.x*scale_factor<1200.0
	grid.columns=2 if compact else 4
	_game_body.vertical=true
	_game_summary.vertical=not compact
	_game_summary.custom_minimum_size.x=0.0
	_summary_title.text=("%s印章 · %d 枚" if compact else "%s設施｜首張拍貼 · %d 枚") % [{"welcome":"迎賓","harbor":"碼頭","candy":"糖廠"}.get(_zone,"迎賓"),_games.size()]
	_summary_copy.text="灰色是還沒拍到的，哪一種都算" if compact else "每一款拍到一張就會蓋章，哪一種都可以。"
	if _games.is_empty(): _summary_copy.text="這一區還沒有開攤，所以沒有章。"
	_summary_copy.tooltip_text="這一區還沒有開攤，所以沒有章。" if _games.is_empty() else "每一款拍到一張就會蓋章，哪一種都可以。"
	_summary_title.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN if compact else Control.SIZE_EXPAND_FILL
	_summary_title.autowrap_mode=TextServer.AUTOWRAP_OFF if compact else TextServer.AUTOWRAP_WORD_SMART
	_summary_copy.autowrap_mode=TextServer.AUTOWRAP_OFF if compact else TextServer.AUTOWRAP_WORD_SMART
	grid.size_flags_horizontal=Control.SIZE_SHRINK_CENTER if compact else Control.SIZE_EXPAND_FILL
	grid.custom_minimum_size.x=568.0/scale_factor if compact else 0.0
	# Hidden records stay in the catalogue, so update their geometry as well as
	# the current spread when the window changes. Containers do not lay out
	# invisible children and would otherwise leave their old wide-window sizes.
	var width := (568.0/scale_factor-grid.get_theme_constant("h_separation"))/2.0 if compact else 200.0/scale_factor
	for tile in grid.get_children():
		tile.custom_minimum_size.x=width
		if not tile.visible:
			tile.size.x=width
			for label in tile.find_children("*","Label",true,false):
				(label as Label).size.x=maxf(140.0/scale_factor,width-100.0)

func _queue_page_fit() -> void:
	if _pagination_queued or not is_inside_tree() or is_queued_for_deletion(): return
	_pagination_queued=true
	call_deferred("_fit_pages_after_layout")

func _fit_pages_after_layout() -> void:
	_pagination_queued=false
	if not is_inside_tree(): return
	_update_pages()

func _measured_stamp_height(tile: Control, card_width: float) -> float:
	var panel := tile.get_theme_stylebox("panel")
	var row := tile.get_child(0) as HBoxContainer
	var stamp := row.get_child(0) as Control
	var copy := row.get_child(1) as VBoxContainer
	var copy_width := maxf(1.0,card_width-panel.get_minimum_size().x-stamp.get_combined_minimum_size().x-row.get_theme_constant("separation"))
	var copy_height := 0.0
	for child in copy.get_children():
		var label := child as Label
		if label==null or not label.visible: continue
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		var measured := font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,copy_width,font_size)
		var lines := maxi(1,ceili(measured.y/font.get_height(font_size)))
		copy_height+=measured.y+float(lines-1)*label.get_theme_constant("line_spacing")
	copy_height+=maxi(0,copy.get_child_count()-1)*copy.get_theme_constant("separation")
	return maxf(tile.get_combined_minimum_size().y,maxf(stamp.get_combined_minimum_size().y,copy_height)+panel.get_minimum_size().y)

func _page_capacity() -> int:
	var scale_factor := Paper.physical_scale(self)
	if get_viewport().get_visible_rect().size.x*scale_factor<1200.0: return 2
	if not is_instance_valid(_page_controls) or _content_scroll.size.y<=0.0: return 4
	var games := _game_section.visible
	var columns := 4 if games else 2
	var entries := _game_section.find_children("AchievementStamp_ACH_GAME_*","PanelContainer",true,false) if games else _milestone_section.find_children("AchievementStamp_*","PanelContainer",true,false)
	var available := _content_scroll.size.y
	# Reserve the fixed pager before measuring so showing it cannot invalidate a page.
	if not _page_controls.visible:
		available-=_page_controls.get_combined_minimum_size().y+get_theme_constant("separation")
	var surface := (_game_body.get_parent() if games else _milestone_section.get_parent()).get_theme_stylebox("panel") as StyleBox
	available-=surface.get_minimum_size().y
	if games:
		available-=_game_summary.get_combined_minimum_size().y+_game_body.get_theme_constant("separation")
	elif _milestone_heading.visible:
		available-=_milestone_heading.get_combined_minimum_size().y+_milestone_section.get_theme_constant("v_separation")
	var separation := _game_grid.get_theme_constant("v_separation") if games else _milestone_section.get_theme_constant("v_separation")
	var spread_width := _content_scroll.size.x-surface.get_minimum_size().x
	var card_width := (spread_width-float(columns-1)*separation)/float(columns)
	var row_height := 1.0
	for tile in entries:
		row_height=maxf(row_height,_measured_stamp_height(tile,card_width))
	var rows := maxi(1,floori((available+separation)/(row_height+separation)))
	return columns*rows

func _fit_milestone_spread() -> void:
	if not is_instance_valid(_milestone_section): return
	var scale_factor := Paper.physical_scale(self)
	var compact := get_viewport_rect().size.x*scale_factor<1200.0
	var spread_width := 568.0/scale_factor if compact else maxf(600.0,_content_scroll.size.x-16.0)
	_milestone_section.size_flags_horizontal=Control.SIZE_SHRINK_CENTER if compact else Control.SIZE_EXPAND_FILL
	_milestone_section.custom_minimum_size.x=spread_width
	# The category tab already names this section in a compact book; reserve
	# its viewport for the two complete eligibility cards instead of a second heading.
	_milestone_heading.visible=not compact
	_milestone_heading.custom_minimum_size.x=spread_width
	var card_width := (spread_width-_milestone_section.get_theme_constant("h_separation"))/2.0
	for tile in _milestone_section.get_children():
		if tile==_milestone_heading: continue
		(tile as Control).custom_minimum_size.x=card_width
		if not tile.visible:
			(tile as Control).size.x=card_width
			for label in tile.find_children("*","Label",true,false):
				(label as Label).size.x=maxf(140.0/scale_factor,card_width-100.0)

func _on_viewport_size_changed() -> void:
	Paper.adapt_menu(self,Paper.physical_scale(self))
	for grid in find_children("MinigameStampGrid", "GridContainer", true, false):
		_fit_stamp_columns(grid)
	_update_pages()

func _set_section(section: String) -> void:
	if not is_instance_valid(_game_section) or not is_instance_valid(_milestone_section):
		return
	var show_games := section != "milestones"
	if show_games != _game_section.visible: Collage.turn_leaf(self)
	_game_section.visible=show_games
	_milestone_section.get_parent().visible=not show_games
	_game_tab.button_pressed=show_games
	_milestone_tab.button_pressed=not show_games
	for tab: Button in [_game_tab,_milestone_tab]: Paper.set_button_role(tab,"tab_selected" if tab.button_pressed else "tab_idle")
	_page=0
	_update_pages()

func _change_page(delta: int) -> void:
	var pages := _page_count()
	if clampi(_page+delta,0,pages-1) != _page: Collage.turn_leaf(self)
	_page=clampi(_page+delta,0,pages-1)
	_update_pages()

func _page_count() -> int:
	var count := mini(12,_games.size()) if _game_section != null and _game_section.visible else 4
	return maxi(1,ceili(float(count)/float(_page_capacity())))

func _update_pages() -> void:
	if _page_controls == null or not is_instance_valid(_page_controls): return
	var scale_factor := Paper.physical_scale(self)
	var physical_width := get_viewport().get_visible_rect().size.x * scale_factor
	var compact := physical_width < 1200.0
	var show_games := _game_section.visible
	var capacity := _page_capacity()
	var total := mini(12,_games.size()) if show_games else 4
	var pages := maxi(1,ceili(float(total)/float(capacity)))
	_page=clampi(_page,0,pages-1)
	_page_controls.visible=pages>1
	# This is the panel's sole flexible content region. Keeping it expand-fill is
	# important in the compact Main host: shrink-begin can collapse it to zero
	# after the host removes scroll minimums, clipping the real stamp captions.
	# The page controls stay outside this viewport and retain their own fixed row.
	_content_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_content_scroll.custom_minimum_size.y=0.0
	_page_label.text="第 %d / %d 頁" % [_page+1,pages]
	_page_controls.get_node("AchievementPreviousPage").set("disabled",_page<=0)
	_page_controls.get_node("AchievementNextPage").set("disabled",_page>=pages-1)
	var entries := _game_section.find_children("AchievementStamp_ACH_GAME_*","PanelContainer",true,false) if show_games else _milestone_section.find_children("AchievementStamp_*","PanelContainer",true,false)
	# Keep every record as a real node for stable IDs, but put only the current
	# two-card spread in the compact grid. Programmatic scroll positioning alone
	# leaves later rows simultaneously exposed in a tall logical host.
	for index in range(entries.size()):
		(entries[index] as Control).visible=index>=_page*capacity and index<(_page+1)*capacity
	# A page is a complete spread at the viewport origin. Scrolling to a card
	# can move its summary above the clip when card minima change after sorting.
	_content_scroll.scroll_vertical=0
	_content_scroll.scroll_horizontal=0
	_fit_stamp_columns(_game_grid)
	_fit_milestone_spread()
	if _game_section.find_child("MinigameStampGrid",true,false) is GridContainer:
		(_game_section.find_child("MinigameStampGrid",true,false) as GridContainer).columns=4 if not compact else 2

func _on_scroll_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_content_scroll.accept_event()
	elif event is InputEventPanGesture:
		_content_scroll.accept_event()
