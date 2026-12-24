extends Node

const RULE_SIZES := [Vector2i(1280, 720), Vector2i(1152, 648), Vector2i(800, 600)]
const MainScene = preload("res://game/main.tscn")
const Films = preload("res://game/story/cutscene_book.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const RulesReview = preload("res://game/tests/native_game_rules_layout_review.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const Release = preload("res://game/tests/audio_playback_release.gd")
const PAUSE_BUTTONS := [
	"PauseResumeButton", "PauseMapButton", "PauseTasksButton", "PauseAlbumButton",
	"PauseAchievementsButton", "PauseWardrobeButton", "PauseTimeButton",
	"PauseSettingsButton", "PauseTicketButton", "PauseControlsButton", "PauseQuitButton"
]
const PAUSE_READING_ORDER: Array[String] = [
	"PauseResumeButton", "PauseMapButton", "PauseAlbumButton", "PauseWardrobeButton",
	"PauseTasksButton", "PauseTicketButton", "PauseAchievementsButton", "PauseControlsButton",
	"PauseTimeButton", "PauseSettingsButton", "PauseQuitButton"
]
var _failures: Array[String] = []
var _main: Node

func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before pixel shell test.")
		get_tree().quit(1)
		return
	call_deferred("_run")

func _run() -> void:
	# The districts' own films have their tests; here every visit starts on foot.
	Films.use({"none": {}})
	_check_paper_contrast()
	Progress.reset_progress()
	Progress.intro_seen=true
	Progress.settings["unlock_all"] = true
	Progress.settings["ui_scale"]=1.25
	_main=MainScene.instantiate()
	get_tree().root.add_child(_main)
	await _frames(3)
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "--rules-batch":
		var dimensions := Vector2i.ZERO
		for candidate: Vector2i in RULE_SIZES:
			if "%dx%d" % [candidate.x, candidate.y] == args[1]:
				dimensions = candidate
		if dimensions == Vector2i.ZERO or args[2] not in ["0", "1"]:
			_check(false, "unknown rules batch")
		else:
			await _check_rules_catalog([dimensions], int(args[2]))
		await _finish("PASS: rules layout %s part %s" % [args[1], args[2]])
		return
	_check(args.is_empty() or args == PackedStringArray(["--shell-only"]), "unexpected shell arguments")
	_check(not _main.hud.get_node("ParkKeepsakeBanner").find_child("ParkCollectionDetails",true,false).visible,"park exploration keeps collection totals in the travel tools instead of the permanent HUD")
	var window := get_window()
	window.content_scale_size=Vector2i(1280,720)
	window.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.size=Vector2i(1280,720)
	Progress.settings["ui_scale"]=1.0
	_main._refresh()
	await _frames(3)
	_main._show_settings()
	await _frames(3)
	var settings_weak: WeakRef=_settings_owner_weakref()
	_main._show_controls()
	await _frames(5)
	_check(settings_weak.get_ref()==null,"replacing Main Settings releases its RefCounted callback owner")
	_main._close()
	_main._show_wardrobe()
	await _frames(5)
	var wardrobe = _main.wardrobe_panel
	_check(not wardrobe.status_label.visible,"empty wardrobe status reserves no content row")
	for key in ["skin","species","gender","hair","hair_color","face"]:
		var selector := wardrobe.body.find_child("Appearance_"+key,true,false) as OptionButton
		_check(selector!=null and wardrobe.item_scroll.get_global_rect().encloses(selector.get_global_rect()),"normal1280 wardrobe selector %s fully fits its actual scroll viewport"%key)
	var scrollbar = wardrobe.item_scroll.get_v_scroll_bar()
	_check(scrollbar.max_value<=scrollbar.page,"six normal1280 appearance fields need no vertical scrolling")
	_main._close()
	wardrobe=null
	Progress.settings["ui_scale"]=1.25
	_main._refresh()
	for dimensions in [Vector2i(800,450),Vector2i(1280,720),Vector2i(1920,1080)]:
		window.size=dimensions
		await _frames(3)
		Progress.settings["ui_scale"]=1.0
		_main._refresh()
		var hud_base: int=_main.coin_count_label.get_theme_font_size("font_size")
		Progress.settings["ui_scale"]=1.25
		_main._refresh()
		_check(_main.coin_count_label.get_theme_font_size("font_size")>hud_base,"changing text scale immediately adapts HUD at %s"%str(dimensions))
		# The district line is only there for a moment after a change of place.
		_main._place_left=0.0
		await _frames(2)
		var location_strip := _main.hud.get_node("ParkKeepsakeBanner") as Control
		_check(location_strip.size.y*Paper.physical_scale(location_strip)<74.0,"large-text stock plate is one row at %s"%str(dimensions))
		var context_was_visible: bool=_main.context_bar.visible
		_main.context_bar.show()
		await _frames(2)
		var hud_viewport := get_viewport().get_visible_rect()
		for hud_control: Control in [_main.ticket_button,_main.context_bar,_main.context_action]:
			_check(hud_viewport.encloses(hud_control.get_global_rect()),"large-text HUD %s fits actual viewport at %s: %s" % [hud_control.name,dimensions,hud_control.get_global_rect()])
			_check(hud_control.size.x+0.001>=hud_control.get_combined_minimum_size().x and hud_control.size.y+0.001>=hud_control.get_combined_minimum_size().y,"large-text HUD %s preserves its intrinsic content minimum: size=%s minimum=%s" % [hud_control.name,hud_control.size,hud_control.get_combined_minimum_size()])
		_main.context_bar.visible=context_was_visible
		_main._show_wardrobe()
		await _frames(5)
		_check(is_equal_approx(get_viewport().get_visible_rect().size.x,1280.0) and is_equal_approx(get_viewport().get_visible_rect().size.y,720.0),"large-text wardrobe uses native-matching logical1280x720")
		_check(is_equal_approx(Paper.physical_scale(_main.overlay),minf(1.0,float(dimensions.x)/1280.0)),"menus keep their size in small windows and grow with large ones at %s"%str(dimensions))
		var wardrobe_panel := _main.overlay.find_child("AdaptiveMenuPanel",true,false) as Control
		_check(get_viewport().get_visible_rect().encloses(wardrobe_panel.get_global_rect()),"large-text wardrobe full frame fits %s: %s"%[str(dimensions),str(wardrobe_panel.get_global_rect())])
		for key in ["Tab_appearance","Tab_closet","Tab_shop","ApplyAppearance","CancelFitting"]:
			var action := _main.overlay.find_child(key,true,false) as Control
			_check(action!=null and get_viewport().get_visible_rect().encloses(action.get_global_rect()),"large-text wardrobe %s fits %s: %s"%[key,str(dimensions),str(action.get_global_rect()) if action!=null else "missing"])
			if action!=null: _check(action.size.y*Paper.physical_scale(action)>=43.9,"large-text wardrobe %s retains44physical target"%key)
		var selector := _main.wardrobe_panel.body.find_child("Appearance_skin",true,false) as OptionButton
		var popup := selector.get_popup()
		_check(popup.item_count==selector.item_count and popup.get_item_text(0)==selector.get_item_text(0),"styled dropdown retains real catalog items")
		_check(popup.get_theme_font_size("font_size")==selector.get_theme_font_size("font_size"),"dropdown text matches adapted selector once at %s"%str(dimensions))
		var row_height := popup.get_theme_font("font").get_height(popup.get_theme_font_size("font_size"))+popup.get_theme_constant("v_separation")
		_check(row_height*Paper.physical_scale(selector)>=43.9,"dropdown text and row padding retain44physical height")
		popup.position=Vector2i(1200,650)
		popup.popup()
		await _frames(4)
		var popup_rect := Rect2(Vector2(popup.position),Vector2(popup.size))
		_check(get_viewport().get_visible_rect().encloses(popup_rect),"opened embedded popup actualposition/size stays inside owner viewport at %s: %s"%[str(dimensions),str(popup_rect)])
		_check(popup.max_size.y<=720,"long dropdown lists use bounded built-in scrolling")
		popup.hide()
		var popup_panel := popup.get_theme_stylebox("panel") as Paper.Board
		var popup_hover := popup.get_theme_stylebox("hover") as Paper.Board
		_check(popup_panel!=null and popup_hover!=null and popup_panel.shadow_size==0 and popup_hover.bg_color==Paper.GOLD,"dropdown is a flat dark plate with an amber row")
		_check(_contrast(popup.get_theme_color("font_color"),popup_panel.bg_color)>=4.5 and _contrast(popup.get_theme_color("font_hover_color"),popup_hover.bg_color)>=4.5 and _contrast(popup.get_theme_color("font_disabled_color"),popup_panel.bg_color)>=4.5,"dropdown normal hover disabled ink contrasts actual faces")
		_main._close()
		_main._show_pause()
		await _frames(3)
		_check(_main.overlay.get_child(1) is CenterContainer and _main.overlay.get_child(1).get_child(0).name=="AdaptiveMenuPanel","modal preserves real CenterContainer and panel contract")
		var check_button := CheckButton.new()
		_main.modal_body.add_child(check_button)
		Paper.adapt_menu(check_button,Paper.physical_scale(check_button))
		_check(check_button.get_theme_font_size("font_size")==ceili(20.0*1.25/Paper.physical_scale(check_button)),"fresh CheckButton text scales exactly once")
		_main.modal_body.remove_child(check_button)
		check_button.queue_free()
		_check_pause_layout(dimensions)
		var resume := _main.overlay.find_child("PauseResumeButton",true,false) as Button
		if resume != null:
			resume.grab_focus()
			_check(get_viewport().gui_get_focus_owner()==resume,"pause keyboard focus reaches resume at %s"%str(dimensions))
			var seen_focus: Array[String]=[]
			var tab := InputEventKey.new()
			tab.keycode=KEY_TAB
			tab.physical_keycode=KEY_TAB
			tab.pressed=true
			for _step in range(PAUSE_BUTTONS.size()+2):
				get_viewport().push_input(tab)
				await _frames(1)
				var owner := get_viewport().gui_get_focus_owner()
				if owner is Button and PAUSE_BUTTONS.has(owner.name): seen_focus.append(owner.name)
			for button_name in PAUSE_BUTTONS:
				_check(seen_focus.has(button_name),"real Tab navigation reaches %s at %s: %s"%[button_name,str(dimensions),str(seen_focus)])
			# Reading order: the four big lines, then the small keys, then the footer.
			var cycle: Array[String]=[]
			for button_name in seen_focus:
				if not cycle.has(button_name): cycle.append(button_name)
			var start := cycle.find(PAUSE_READING_ORDER[0])
			var rotated: Array[String]=[]
			for step in range(cycle.size()): rotated.append(cycle[(start+step)%cycle.size()])
			_check(rotated==PAUSE_READING_ORDER,"pause Tab order follows reading order at %s: %s"%[str(dimensions),str(rotated)])
		_main._close()
		_check(_main.modal_kind=="" and _main.hud.visible,"pause return restores the park HUD at %s"%str(dimensions))
		_main._show_pause()
		await _frames(2)
		var escape := InputEventAction.new()
		escape.action="pause"
		escape.pressed=true
		_main._unhandled_input(escape)
		_check(_main.modal_kind=="","Escape closes the pause shell at %s"%str(dimensions))
		var previous_nearest: Dictionary=_main.world.nearest.duplicate(true)
		_main.world.nearest={"id":"guide"}
		_main._show_time_panel()
		_main.world.nearest=previous_nearest
		await _frames(5)
		var postcards := _main.overlay.find_child("TimePostcardScroll",true,false) as ScrollContainer
		_check(postcards!=null and postcards.size.y*Paper.physical_scale(postcards)>80.0,"time postcard viewport has real usable height above80physical pixels at %s: %s"%[str(dimensions),str(postcards.size) if postcards!=null else "missing"])
		var summary := _main.time_panel.collection_summary as Label
		_check(summary.is_visible_in_tree() and not summary.text.is_empty() and postcards.get_global_rect().encloses(summary.get_global_rect()),"time postcard collection summary is actually visible inside content viewport")
		var collect := _main.overlay.find_child("CollectTimePostcard",true,false) as Button
		_check(collect!=null and collect.get_parent()==_main.modal_footer,"time collection action belongs to fixed modal footer")
		_check_active_layout("time",dimensions)
		await _click_return(dimensions)
		_main._show_game_rules("game-001")
		await _frames(5)
		_check_active_layout("rules",dimensions)
		await _check_page_sequence("GameRulesExtraDetails",["RulesNote0","RulesNote1","RulesNote2"],dimensions)
		for button_text in ["圖解教學","練習操作","開始遊玩","輔助挑戰"]:
			var found := false
			for action in _main.modal_footer.find_children("*","Button",true,false):
				if action is Button and action.text==button_text:
					found=true
					_check(get_viewport().get_visible_rect().encloses(action.get_global_rect()),"rules fixed %s fits %s"%[button_text,str(dimensions)])
			_check(found,"rules preserves %s in fixed footer"%button_text)
		await _click_return(dimensions)
		_main._show_tasks()
		await _frames(5)
		await _check_page_sequence("TaskPages",["Task_quest-001","Task_quest-002"],dimensions)
		_check_active_layout("tasks",dimensions)
		await _click_return(dimensions)
		for page in ["_show_ticket","_show_controls"]:
			_main.call(page)
			await _frames(4)
			_check_active_layout(page,dimensions)
			await _click_return(dimensions)
		for discovery in ["explore-1","explore-2","explore-3"]:
			_main._show_exploration(discovery)
			await _frames(4)
			_check_active_layout(discovery,dimensions)
			await _click_return(dimensions)
		_main._game_finished({"game_id":"game-001","practice":false,"success":false,"score":120,"score_summary":{"qualification_text":"本次未達成普通拍貼；可重試或開啟輔助，既有收藏不變。","rows":[{"label":"命中：第 1 環・中心穿環","amount":100},{"label":"連續加分","amount":20},{"label":"回合節奏","amount":30},{"label":"完成獎勵","amount":40},{"label":"準確操作","amount":50},{"label":"失誤","amount":0,"count":1,"progress_only":true}]}})
		await _frames(4)
		_check_active_layout("result",dimensions)
		await _check_page_sequence("ResultScorePages",["ResultScoreRow0","ResultScoreRow1","ResultScoreRow2","ResultScoreRow3","ResultScoreRow4","ResultScoreRow5"],dimensions)
		await _click_return(dimensions)
		_main._launch_game("game-001",false,true)
		await _frames(5)
		_main._show_pause()
		await _frames(5)
		_check_pause_layout(dimensions)
		var lesson := _main.overlay.find_child("PauseTutorialButton",true,false) as Button
		_check(lesson!=null and get_viewport().get_visible_rect().encloses(lesson.get_global_rect()),"active-session tutorial pause action fits %s"%dimensions)
		_check(_main.overlay.get_index()>_main.session.get_index() and _main.overlay.modulate.a==1.0 and _main.overlay.self_modulate.a==1.0,"whole Main pause is drawn above active session with opaque ink")
		for label in _main.overlay.find_children("*","Label",true,false):
			if not label.is_visible_in_tree(): continue
			_check(get_viewport().get_visible_rect().encloses(label.get_global_rect()) and label.size.y+1>=label.get_theme_font("font").get_height(label.get_theme_font_size("font_size")),"active-session pause label has full in-bounds line: %s"%label.text)
		var session_escape := InputEventKey.new()
		session_escape.keycode=KEY_ESCAPE
		session_escape.physical_keycode=KEY_ESCAPE
		session_escape.pressed=true
		get_viewport().push_input(session_escape)
		await _frames(2)
		_check(_main.modal_kind=="" and not _main.overlay.visible and _main.session!=null,"routed Escape closes only the Main session pause")
		for page_name in ["settings","map","wardrobe","ticket","tasks","album","achievements","time","controls","explore"]:
			if page_name=="album": Progress.photos["photo-welcome-game-1"]={"frames":["res://assets/ui/tutorials/park-step-01.png"]}
			if page_name=="explore": _main._show_exploration("explore-1")
			elif page_name=="time": _main._show_time_panel()
			else: _main.call("_show_"+page_name)
			await _frames(5)
			_check(_main.modal_kind==page_name,"active session opens real %s"%page_name)
			var modal_escape := InputEventKey.new()
			modal_escape.keycode=KEY_ESCAPE
			modal_escape.physical_keycode=KEY_ESCAPE
			modal_escape.pressed=true
			if page_name=="wardrobe":
				var session_selector := _main.wardrobe_panel.body.find_child("Appearance_skin",true,false) as OptionButton
				var session_popup := session_selector.get_popup()
				session_popup.popup()
				await _frames(3)
				_check(session_popup.visible,"Main detects actual open session wardrobe popup")
				Input.parse_input_event(modal_escape)
				await _frames(3)
				_check(not session_popup.visible and _main.modal_kind=="wardrobe" and _main.overlay.visible,"first Escape closes only actual wardrobe popup in active session: popup=%s modal=%s"%[session_popup.visible,_main.modal_kind])
			_check(not _main.session.is_processing_unhandled_input() and _main.session.paused,"Main modal suspends only active session unhandled input and releases held input")
			if page_name=="album":
				var photo_tile := _main.overlay.find_child("AlbumPhoto_photo-welcome-game-1",true,false) as Button
				_check(photo_tile!=null,"active-session album retains real saved-photo tile")
				if photo_tile!=null: photo_tile.pressed.emit()
				await _frames(3)
				_check(_main.overlay.find_child("PhotoViewer",true,false)!=null,"real album tile opens nested photo viewer")
				Input.parse_input_event(modal_escape)
				await _frames(3)
				_check(_main.overlay.find_child("PhotoViewer",true,false)==null and _main.modal_kind=="album","first Escape closes only actual nested photo viewer")
			get_viewport().push_input(modal_escape)
			await _frames(3)
			_check(_main.modal_kind=="" and not _main.overlay.visible and _main.session!=null and _main.session.is_processing_unhandled_input() and not _main.session.paused,"active-session %s routed Escape returns to same session at %s"%[page_name,dimensions])
			if _main.modal_kind!="": _main._close()
		_main._cancel_game()
		await _frames(2)
		_main._start_dialogue([{"speaker":"小角","text":"海風吹來了。先逛逛迎賓大道，再一起看看今天的拍貼。"}],Callable())
		await _frames(4)
		_main._dialogue_panel_resized()
		await _frames(3)
		for node_name in ["DialoguePlaque","DialogueCancel","DialogueAdvance","DialogueSubtitle"]:
			var node := _main.dialogue_panel.find_child(node_name,true,false) as Control
			_check(node!=null and get_viewport().get_visible_rect().encloses(node.get_global_rect()),"Main dialogue %s fits %s"%[node_name,str(dimensions)])
		_main._cancel_dialogue()
		await _frames(2)
		_check(_main.modal_kind=="" and not _main.world.blocked,"dialogue cancellation restores world input")
	# A direct scene run remains exhaustive. The suite runs the same catalog
	# separately and keeps the real keyboard, pointer and session flows here.
	if args.is_empty():
		await _check_rules_catalog(RULE_SIZES)
	else:
		await _rules_size(Vector2i(800, 600))
	await _check_rules_callbacks()
	await _check_photo_pages()
	var theme := Paper.theme()
	var disabled := theme.get_stylebox("disabled","Button") as Paper.Board
	_check(_contrast(theme.get_color("font_disabled_color","Button"),disabled.bg_color)>=4.5,"default disabled button meets 4.5 contrast")
	_check(_contrast(Paper.PRICE_INK,Paper.DEEP)>=4.5,"a price out of reach reads on the dark plate")
	_check(Paper.text_scale()>=1.0 and Paper.text_scale()<=1.25,"text scale remains within its persisted accessible range")
	await _finish("PASS: pixel shell pause, ticket, controls, three explorations, synthetic result and Main dialogue; geometry, Tab and pointer return at 800/1280/1920")


func _finish(marker: String) -> void:
	_main.quitting=true
	var playbacks: Array[WeakRef]=Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await _frames(2)
	_check(await Release.wait_for_release(get_tree(),playbacks),"pixel UI releases stopped audio playback before exit")
	if _failures.is_empty():
		print(marker)
		get_tree().quit(0)
	else:
		for failure in _failures: push_error(failure)
		get_tree().quit(1)

func _check_pause_layout(dimensions: Vector2i) -> void:
	var viewport_rect := get_viewport().get_visible_rect()
	var panel := _main.overlay.find_child("AdaptiveMenuPanel",true,false) as Control
	var actions := _main.overlay.find_child("PauseActions",true,false) as Control
	var status := _main.overlay.find_child("PauseIslandStatus",true,false) as Control
	_check(panel!=null and viewport_rect.encloses(panel.get_global_rect()),"pause frame stays inside the viewport at %s: %s"%[str(dimensions),str(panel.get_global_rect())])
	_check(viewport_rect.encloses(_main.modal_body.get_global_rect()),"pause content stays inside the viewport at %s"%str(dimensions))
	_check(viewport_rect.encloses(_main.modal_footer.get_global_rect()),"pause footer stays inside the viewport at %s"%str(dimensions))
	for button_name in PAUSE_BUTTONS:
		var button := _main.overlay.find_child(button_name,true,false) as Button
		_check(button!=null and button.visible,"%s remains visible at %s"%[button_name,str(dimensions)])
		if button==null: continue
		var rect := button.get_global_rect()
		_check(viewport_rect.encloses(rect),"%s stays inside the viewport at %s: %s"%[button_name,str(dimensions),str(rect)])
		var physical_size := button.custom_minimum_size*Paper.physical_scale(button)
		_check(physical_size.x>=44.0 and physical_size.y>=44.0,"%s retains 44px physical target at %s"%[button_name,str(dimensions)])
	var scroll: Node = _main.overlay.find_child("AdaptiveMenuScroll",true,false)
	var content_scroll: Node = _main.overlay.find_child("ContentScroll",true,false)
	_check(scroll==null and content_scroll==null,"pause shell has no scroll container at %s"%str(dimensions))
	var keys := _main.overlay.find_child("PauseActionGrid",true,false) as GridContainer
	_check(keys!=null and keys.columns>=2 and keys.columns<=3,"pause keeps its small keys in two or three columns at %s"%str(dimensions))
	# The big lines never share a hit area and each outsizes a small key.
	var cards: Array[Rect2]=[]
	for card_name in ["PauseMapButton","PauseAlbumButton","PauseWardrobeButton","PauseResumeButton"]:
		var card := _main.overlay.find_child(card_name,true,false) as Button
		if card!=null: cards.append(card.get_global_rect())
	var tag := _main.overlay.find_child("PauseTasksButton",true,false) as Button
	_check(cards.size()==4,"pause shows four big lines at %s"%str(dimensions))
	for index in range(cards.size()):
		# Both as drawn: the panel may still be scaling in.
		var key_size := tag.get_global_rect().size if tag!=null else Vector2.ZERO
		_check(tag!=null and cards[index].size.y+0.5>=key_size.y,"pause card %d is at least as tall as a small key at %s: %s, key %s"%[index,str(dimensions),cards[index].size,key_size])
		for other in range(index+1,cards.size()):
			_check(not cards[index].grow(-0.5).intersects(cards[other]),"pause cards %d and %d keep separate hit areas at %s"%[index,other,str(dimensions)])
	var portrait := _main.overlay.find_child("PausePlayerPortrait",true,false) as TextureRect
	_check(portrait!=null and portrait.texture!=null,"pause uses the current cached player portrait at %s"%str(dimensions))
	for status_name in ["PauseCurrentArea","PauseCurrentPhase","PauseCollectionStatus","PauseSavedStatus"]:
		_check(_main.overlay.find_child(status_name,true,false)!=null,"pause keeps %s visible at %s"%[status_name,str(dimensions)])

func _frames(count: int) -> void:
	for _index in range(count): await get_tree().process_frame

func _check(condition: bool, message: String) -> void:
	if not condition: _failures.append(message)

func _check_active_layout(page: String, dimensions: Vector2i) -> void:
	var viewport_rect := get_viewport().get_visible_rect()
	for control in [_main.modal_body,_main.modal_footer]:
		_check(viewport_rect.encloses(control.get_global_rect()),"%s content/footer fits %s: %s"%[page,str(dimensions),str(control.get_global_rect())])
	for button in _main.overlay.find_children("*","Button",true,false):
		if not button.is_visible_in_tree(): continue
		_check(viewport_rect.encloses(button.get_global_rect()),"%s button %s fits %s: %s"%[page,button.text,str(dimensions),str(button.get_global_rect())])
		_check(button.size.y*Paper.physical_scale(button)>=43.9,"%s button retains actual 44px target"%page)
		button.grab_focus()
		var tab := InputEventKey.new()
		tab.keycode=KEY_TAB
		tab.pressed=true
		get_viewport().push_input(tab)
		_check(get_viewport().gui_get_focus_owner()!=null,"%s Tab keeps active focus"%page)
	var content_viewport := _main.overlay.find_child("AdaptiveMenuScroll",true,false) as ScrollContainer
	_check(content_viewport==null or (content_viewport.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED and content_viewport.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED),"%s has no manual outer/content scroll"%page)

func _click_return(dimensions: Vector2i) -> void:
	var button := _main.overlay.find_child("MenuBackButton",true,false) as Button
	if button==null:
		_check(false,"page has fixed return action")
		return
	var point := button.get_global_rect().get_center()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		get_viewport().push_input(event,true)
		await _frames(1)
	_check(_main.modal_kind=="" and _main.hud.visible,"actual return click restores HUD at %s"%str(dimensions))


func _contrast(first: Color, second: Color) -> float:
	var a := _luminance(first)
	var b := _luminance(second)
	return (maxf(a,b)+0.05)/(minf(a,b)+0.05)

func _luminance(color: Color) -> float:
	var channels := Vector3(color.r,color.g,color.b)
	for index in range(3):
		channels[index]=channels[index]/12.92 if channels[index]<=0.04045 else pow((channels[index]+0.055)/1.055,2.4)
	return channels.dot(Vector3(0.2126,0.7152,0.0722))

func _check_paper_contrast() -> void:
	var pixel_theme := Paper.theme()
	for icon_key in ["checked","unchecked","checked_disabled","unchecked_disabled","checked_mirrored","unchecked_mirrored","checked_disabled_mirrored","unchecked_disabled_mirrored"]:
		_check(pixel_theme.get_icon(icon_key,"CheckButton").get_size()==Vector2(44,24),"switch %s is 44 by 24"%icon_key)
	for icon_key in ["grabber","grabber_highlight","grabber_disabled"]:
		_check(pixel_theme.get_icon(icon_key,"HSlider").get_size()==Vector2(14,28),"slider %s is 14 by 28"%icon_key)
	for role in ["primary","secondary","danger","tab_selected","tab_idle"]:
		var button := Button.new()
		button.theme=Paper.theme()
		Paper.set_button_role(button,role)
		for state in ["normal","hover","pressed","disabled"]:
			var face := button.get_theme_stylebox(state) as Paper.Board
			var ink_key := "font_color" if state=="normal" else "font_%s_color"%state
			_check(face!=null and _contrast(button.get_theme_color(ink_key),face.bg_color)>=4.5,"%s %s actual foreground/background contrast meets4.5"%[role,state])
		button.free()
	for old_ink in [Paper.DEEP_TEAL,Color("#52605d")]:
		var label := Paper.label("提示",18,old_ink)
		_check(_contrast(label.get_theme_color("font_color"),Paper.DEEP)>=4.5,"legacy dark hint uses readable ink on navy")
		label.free()
	var price := Paper.label("120 幣",18,Paper.PRICE_INK)
	_check(price.get_theme_color("font_color")==Paper.PRICE_INK,"price keeps the alarm ink")
	price.free()

func _check_page_sequence(pager_name: String, expected: Array, dimensions: Vector2i) -> void:
	var pager := _main.overlay.find_child(pager_name,true,false) as VBoxContainer
	_check(pager!=null,"%s provides real paged content"%pager_name)
	if pager==null: return
	var seen: Array[String]=[]
	var photo_rectangles:Array[Rect2]=[]
	for index in range(int(pager.get_meta("page_count"))):
		if pager_name=="ResultScorePages":
			for photo_index in 4:
				var photo:=_main.overlay.find_child("ResultPhoto%d"%photo_index,true,false) as Control
				_check(photo!=null,"result pagination retains its photo slot")
				if photo==null:continue
				if index==0:photo_rectangles.append(photo.get_global_rect())
				else:_check(photo_rectangles[photo_index].is_equal_approx(photo.get_global_rect()),"result pagination keeps every photo position and size stable at %s: %s, then %s"%[dimensions,photo_rectangles[photo_index],photo.get_global_rect()])
		var view := pager.find_child("PageContent",true,false) as Control
		var labels: Array[Label]=[]
		for label in view.find_children("*","Label",true,false):
			if not label.is_visible_in_tree(): continue
			labels.append(label)
			_check(view.get_global_rect().encloses(label.get_global_rect()),"%s page%s label fits real content viewport at%s: %s"%[pager_name,index,dimensions,label.get_global_rect()])
			_check(label.size.y+0.1>=label.get_theme_font("font").get_height(label.get_theme_font_size("font_size")),"%s preserves readable full text line height"%pager_name)
		for first in range(labels.size()):
			for second in range(first+1,labels.size()):
				_check(not labels[first].get_global_rect().intersects(labels[second].get_global_rect()),"%s paged text lines never overlap"%pager_name)
		for name in expected:
			var item := view.find_child(name,true,false) as Control
			if item!=null and item.is_visible_in_tree(): seen.append(str(name))
		var next := _main.overlay.find_child(pager_name+"Next",true,false) as Button
		if index<int(pager.get_meta("page_count"))-1:
			_check(next!=null and not next.disabled and next.is_visible_in_tree(),"%s next page remains operable"%pager_name)
			await _click_control(next)
			await _frames(4)
			_check(int(pager.get_meta("page_index"))==index+1,"actual pointer flips %s content page"%pager_name)
	for name in expected: _check(seen.has(str(name)),"%s retains readable item%s across all pages"%[pager_name,name])
	for scroll in _main.overlay.find_children("*","ScrollContainer",true,false):
		_check(scroll.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED and scroll.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED,"%s has no active scroll navigation"%pager_name)

func _click_control(control: Control) -> void:
	if control==null: return
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=control.get_global_rect().get_center()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		get_viewport().push_input(event,true)
		await _frames(1)

func _rules_size(dimensions: Vector2i) -> void:
	var window := get_window()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.content_scale_size = dimensions
	window.size = dimensions
	Progress.settings["ui_scale"] = 1.25 if dimensions.x == 800 else 1.0
	Progress.settings["reduced_motion"] = dimensions.x == 800
	_main._refresh()
	await _frames(4)
	_check(get_viewport().get_visible_rect().size == Vector2(dimensions), "rules uses requested viewport %s" % dimensions)


func _check_rules_catalog(sizes: Array, parity := -1) -> void:
	var cases := 0
	var games := Catalog.all_definitions()
	var first := maxi(0, parity)
	var stride := 1 if parity < 0 else 2
	var expected_contexts := ceili(float(games.size() - first) / stride) * sizes.size() * 5
	var contexts := 0
	for dimensions: Vector2i in sizes:
		await _rules_size(dimensions)
		for game_index in range(first, games.size(), stride):
			var definition: Dictionary = games[game_index]
			for context in 5:
				contexts += 1
				RulesReview.set_context(definition.id,context)
				_main._show_game_rules(definition.id)
				await _frames(4)
				var pager: Control=_main.overlay.find_child("GameRulesExtraDetails",true,false)
				for page in int(pager.get_meta("page_count")):
					cases+=1
					for problem in RulesReview.inspect_layout(_main): _check(false,"%s %s ownership%s page%s: %s"%[dimensions,definition.id,context,page,problem])
					for action_name in ["KioskRetakeOrdinary","KioskRetakeDevil"]:
						var action: Button=_main.overlay.find_child(action_name,true,false)
						var expected := context not in [2,4] if action_name=="KioskRetakeOrdinary" else context not in [3,4]
						_check((action!=null)==expected,"rules retains ownership-specific %s for context%s"%[action_name,context])
						if action!=null: _check(action.text.begins_with("先練再補拍" if context==0 else "補拍"),"rules retains attempt-specific retake prerequisite")
					var page_text := ""
					for label: Label in pager.find_children("*","Label",true,false):
						if not label.is_visible_in_tree(): continue
						page_text+=label.text
						if label.text in [definition.goal,definition.instructions] or str(label.name).begins_with("RulesNote"):
							var base_size: int=[22,20,18][mini(page,2)]
							_check(label.get_theme_font_size("font_size")==ceili(base_size*(1.25 if dimensions.x==800 else 1.0)),"rules retains original readable text size on page%s"%page)
					if page==0: _check(page_text.contains(definition.goal),"first rules page retains complete selected goal")
					elif page==1: _check(page_text.contains(definition.instructions),"second rules page retains complete selected instructions")
					else: _check(pager.find_child("RulesNote%d"%(page-2),true,false)!=null,"rules notes preserve their ordered named pages")
					if page<int(pager.get_meta("page_count"))-1:
						var next: Button=_main.overlay.find_child("GameRulesExtraDetailsNext",true,false)
						_check(next!=null and not next.disabled,"catalog rules Next remains enabled before final page")
						next.pressed.emit()
						await _frames(3)
						_check(int(pager.get_meta("page_index"))==page+1,"connected rules callback reaches next page")
					else:
						_check(_main.overlay.find_child("GameRulesExtraDetailsNext",true,false).disabled,"catalog final page disables Next")
				_main._close()
				_check(_main.modal_kind=="" and _main.hud.visible,"catalog rules close restores HUD")
	_check(expected_contexts > 0 and contexts == expected_contexts and cases >= 2 * expected_contexts, "complete rules matrix, including goal and instruction pages")
	print("Rules geometry: %s, part %d, %d ownership cases, %d pages" % [str(sizes), parity, contexts, cases])

func _rules_action(text: String) -> Button:
	for action: Button in _main.modal_footer.find_children("*","Button",true,false):
		if action.text==text: return action
	return null

func _rules_key(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=pressed
		get_viewport().push_input(event)
		await _frames(1)

func _check_rules_callbacks() -> void:
	# Synthetic ownership isolates entry routes; only real Main callbacks start/cancel Sessions.
	for id in ["game-001","game-025"]:
		var zone: String=Catalog.identity(id).zone
		if _main.world_region!=zone:
			for index in range(1,7): Progress.grant_photo("photo-welcome-game-%d"%index)
			_check(_main._travel_to_region(zone),"synthetic admission uses actual regional travel before selected rules callbacks")
			await _frames(5)
		RulesReview.set_context(id,0)
		Progress.settings["assist"]=false
		_main._show_game_rules(id)
		await _frames(4)
		var actions: Array[Button]=[]
		for action: Button in _main.modal_footer.find_children("*","Button",true,false):
			if not str(action.name).begins_with("KioskRetake"): actions.append(action)
		_check(actions.size()==5,"rules retains four play choices and return")
		var expected := ["圖解教學","練習操作","開始遊玩","輔助挑戰",Localization.text("button.back")]
		for index in mini(actions.size(),expected.size()): _check(actions[index].text==expected[index],"rules action reading order remains %s"%expected[index])
		var seen: Array[String]=[]
		_main.overlay.find_child("KioskRetakeOrdinary",true,false).grab_focus()
		for step in 13:
			var owner := get_viewport().gui_get_focus_owner()
			if owner is Button: seen.append(owner.text)
			await _rules_key(KEY_TAB)
		for text in expected: _check(seen.has(text),"rules keyboard Tab reaches "+text)
		for retake_name in ["KioskRetakeOrdinary","KioskRetakeDevil"]:
			_check(seen.has("先練再補拍"+("普通卡" if retake_name=="KioskRetakeOrdinary" else "小惡魔")),"Tab reaches longest unattempted retake")
		await _click_control(_rules_action("圖解教學"))
		await _frames(3)
		_check(is_instance_valid(_main.tutorial_panel) and _main.tutorial_target==id and _main.tutorial_origin=="game_info","rules tutorial opens selected actual lesson")
		_main._tutorial_close()
		await _frames(2)
		var pager: Control=_main.overlay.find_child("GameRulesExtraDetails",true,false)
		_main.overlay.find_child("GameRulesExtraDetailsNext",true,false).grab_focus()
		await _rules_key(KEY_ENTER)
		await _frames(3)
		_check(int(pager.get_meta("page_index"))==1,"rules keyboard Next opens instructions")
		_main.overlay.find_child("GameRulesExtraDetailsPrevious",true,false).grab_focus()
		await _rules_key(KEY_ENTER)
		await _frames(3)
		_check(int(pager.get_meta("page_index"))==0 and get_viewport().gui_get_focus_owner() is Button,"rules keyboard Previous returns to goal and retains active focus")
		await _click_control(_rules_action("練習操作"))
		await _frames(3)
		_check(_main.session!=null and _main.session.game_id==id and _main.session.practice_mode and not _main.session.assisted,"rules practice starts actual selected unassisted Session")
		_main._cancel_game(false)
		Progress.settings["assist"]=true
		_main._show_game_rules(id)
		await _frames(3)
		await _click_control(_rules_action("練習操作"))
		await _frames(3)
		_check(_main.session!=null and _main.session.practice_mode and _main.session.assisted,"rules practice preserves persisted assist setting")
		_main._cancel_game(false)
		Progress.settings["assist"]=false
		for assisted in [false,true]:
			Progress.tutorial_seen_games.erase(id)
			_main._show_game_rules(id)
			await _frames(3)
			_rules_action("輔助挑戰" if assisted else "開始遊玩").grab_focus()
			await _rules_key(KEY_ENTER)
			await _frames(3)
			if bool(_main._definition(id).get("arcade",false)):
				# An arcade round teaches itself in its first three seconds, so it starts at once.
				_check(_main.session!=null and _main.session.game_id==id and _main.session.assisted==assisted,"rules formal/assist starts an arcade round without a lesson in between")
				_main._cancel_game(false)
				continue
			_check(is_instance_valid(_main.tutorial_panel) and _main.tutorial_target==id and _main.tutorial_origin=="first_entry" and _main.tutorial_assist==assisted,"rules formal/assist preserves first-entry tutorial prerequisite")
			_main._tutorial_close()
			Progress.tutorial_seen_games.append(id)
			_main._show_game_rules(id)
			await _frames(3)
			await _click_control(_rules_action("輔助挑戰" if assisted else "開始遊玩"))
			await _frames(3)
			_check(_main.session!=null and _main.session.game_id==id and not _main.session.practice_mode and _main.session.assisted==assisted,"rules formal/assist launches actual selected Session")
			_main._cancel_game(false)
		for attempted in [false,true]:
			for devil in [false,true]:
				RulesReview.set_context(id,1 if attempted else 0)
				_main._show_game_rules(id)
				await _frames(3)
				var button: Button=_main.overlay.find_child("KioskRetakeDevil" if devil else "KioskRetakeOrdinary",true,false)
				if devil:
					button.grab_focus()
					await _rules_key(KEY_ENTER)
				else: await _click_control(button)
				await _frames(3)
				if attempted:
					_check(_main.modal_kind=="retake" and _main.retake_target=={"id":id,"devil":devil} and _main.retake_panel!=null,"attempted rules retake opens selected actual panel")
					_main._close()
				else:
					_check(_main.session!=null and _main.session.game_id==id and _main.session.practice_mode and _main.retake_practice_target=={"id":id,"devil":devil},"unattempted rules retake starts selected practice")
					_main._cancel_game(false)
					_main.retake_practice_target.clear()
				_check(Progress.photos.is_empty(),"rules callbacks and cancelled practice grant no photos")
		_main._show_game_rules(id)
		await _frames(3)
		_main.overlay.find_child("MenuBackButton",true,false).grab_focus()
		await _rules_key(KEY_ENTER)
		_check(_main.modal_kind=="" and _main.hud.visible,"rules keyboard return restores HUD")
		_main._show_game_rules(id)
		await _frames(3)
		await _click_return(get_window().size)
	print("Rules callbacks: two selected games; real tutorial/practice/formal/assist, both retakes before/after attempt, Tab, Enter, pointer and back")

## The page before a retake names the game, and a photo of the time of day is only
## the park: the line of keys leaves the screen for it and comes back afterwards.
func _check_photo_pages() -> void:
	var id := "game-025"
	RulesReview.set_context(id,0)
	_main._request_retake(id,false)
	await _frames(2)
	var words := ""
	for label: Label in _main.overlay.find_children("*","Label",true,false): words+=label.text+"\n"
	_check(_main.modal_kind=="retake_practice" and words.contains(str(_main._definition(id).name)) and not words.contains("photo-"),"the page before a retake says which game it is")
	_main._close()
	await _frames(2)
	_main._show_time_panel()
	await _frames(2)
	var near: Dictionary=_main.world.nearest
	_main.world.nearest={"id":"guide"}
	var phase := str(Progress.settings.get("time_phase",""))
	var records: Dictionary=Progress.photos.duplicate()
	Progress.photos.erase(_main.TimeOfDay.postcard_id(phase))
	_check(_main._can_capture_time_postcard(phase,_main.time_capture_token),"a photo of this time of day can be taken")
	_main._capture_time_postcard_frame(phase,_main.time_capture_token)
	_check(not _main.hint_line.visible and not _main.hud.visible and not _main.overlay.visible,"the photo of a time of day shows no keys")
	_main._close()
	await _frames(3)
	_check(_main.hint_line.visible and _main.hud.visible,"the keys come back after the photo")
	Progress.photos=records
	_main.world.nearest=near

# Keep callback inspection out of the coroutine frame: only the weak reference
# may survive while queued controls and their signal connections are freed.
func _settings_owner_weakref() -> WeakRef:
	var tab := _main.overlay.find_child("SettingsTab_audio",true,false) as Button
	var connections := tab.get_signal_connection_list("pressed")
	var callback: Callable=connections[0]["callable"]
	var owner := callback.get_object() as RefCounted
	_check(owner!=null,"Main Settings callbacks have a real panel owner")
	var result: WeakRef=weakref(owner)
	owner=null
	callback=Callable()
	connections.clear()
	tab=null
	return result
