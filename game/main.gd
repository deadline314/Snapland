extends Node
const CameraFlash = preload("res://game/ui/camera_flash.gd")
const WorldScene = preload("res://game/world/park_world.gd")
const Programme = preload("res://game/core/theatre_programme.gd")
const RegionRoutes = preload("res://game/core/region_routes.gd")
const DistrictSites = preload("res://game/world/district_sites.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const CollageLife = preload("res://game/ui/collage_life.gd")
const FieldGameChip = preload("res://game/ui/field_game_chip.gd")
const Coach = preload("res://game/ui/coach.gd")
const ResultPage = preload("res://game/ui/result_page.gd")
const PrintViewer = preload("res://game/ui/print_viewer.gd")
const HintLine = preload("res://game/ui/hint_line.gd")
const Rumble = preload("res://game/ui/pad_rumble.gd")
const PageKeys = preload("res://game/ui/page_keys.gd")
const PassingWords = preload("res://game/ui/passing_words.gd")
const Homecomers = preload("res://game/world/homecomers.gd")
const AlbumCover = preload("res://game/ui/album_cover.gd")
const TitleScreen = preload("res://game/ui/title_screen.gd")
const TitleClock = preload("res://game/ui/title_clock.gd")
const InputPrompts = preload("res://game/ui/input_prompts.gd")
const PadWatch = preload("res://game/core/pad_watch.gd")
const RoamingThief = preload("res://game/world/roaming_thief.gd")
const IslandEvents = preload("res://game/world/island_events.gd")
const EncounterDirector = preload("res://game/combat/encounter_director.gd")
const EncounterFlow = preload("res://game/combat/encounter_flow.gd")
const ArcadeMedal = preload("res://game/ui/arcade_medal.gd")
const ArcadeDriver = preload("res://game/minigames/arcade/arcade_driver.gd")
const ParkVariety = preload("res://game/core/park_variety.gd")
const RegionTransitionScript = preload("res://game/ui/region_transition.gd")
const ArrivalStampScript = preload("res://game/ui/arrival_stamp.gd")
const FilmHost = preload("res://game/story/film_host.gd")
const Story = preload("res://game/story/story_director.gd")
const DistrictTalk = preload("res://game/story/district_talk.gd")
const Audio = preload("res://game/audio/audio_director.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const ProgressScript = preload("res://game/core/progress.gd")
const Session = preload("res://game/minigames/session.gd")
const PhotoStage = preload("res://game/ui/photo_stage.gd")
const WardrobePanel = preload("res://game/ui/wardrobe_panel.gd")
const TimeOfDay = preload("res://game/core/time_of_day.gd")
const TimePanel = preload("res://game/ui/time_panel.gd")
const SettingsPanel = preload("res://game/ui/settings_panel.gd")
const TutorialPanelScript = preload("res://game/ui/tutorial_panel.gd")
const RetakePanelScript = preload("res://game/ui/retake_panel.gd")
const RetakeLessons = preload("res://game/ui/tutorial_catalog.gd")
const PostcardStops = preload("res://game/story/postcard_stops.gd")
const PostcardGuide = preload("res://game/ui/postcard_guide.gd")
const PostcardPanel = preload("res://game/ui/postcard_panel.gd")
const ClosingParty = preload("res://game/story/closing_party.gd")
const EnsemblePanel = preload("res://game/ui/ensemble_panel.gd")
const Finale = preload("res://game/story/theatre_finale.gd")
const FinalePanel = preload("res://game/ui/finale_panel.gd")
const ClosingPartyPanel = preload("res://game/ui/closing_party_panel.gd")
const RegionalVisit = preload("res://game/story/regional_visit.gd")
const Errands = preload("res://game/story/resident_errands.gd")
const NextStop = preload("res://game/story/next_stop.gd")
const FirstLoop = preload("res://game/story/first_loop.gd")
const Unlocks = preload("res://game/core/feature_unlocks.gd")
const FirstLight = preload("res://game/story/first_light.gd")
const IslandLayout = preload("res://game/world/island_layout.gd")
const AlbumMemory = preload("res://game/ui/album_memory.gd")
const PhotoViewer = preload("res://game/ui/photo_viewer.gd")
const GroupShots = preload("res://game/photo/group_shots.gd")
const BossPhotos = preload("res://game/combat/data/boss_photos.gd")
const RegionalVisitPhotoPanel = preload("res://game/ui/regional_visit_photo_panel.gd")
const DialoguePanelScript = preload("res://game/ui/dialogue_panel.gd")
const BoatPrologueStage = preload("res://game/story/boat_prologue_stage.gd")
const StageCues = preload("res://game/story/stage_cues.gd")
const ScriptPages = preload("res://game/story/script_pages.gd")
const STAGE_ACTOR_BY_SPEAKER := {"票票": "ticket", "小角": "imp", "阿浪": "announcer", "主角": "player", "怪盜": "thief"}
## Anyone else is looked up by name among the people who live here.
const RESIDENT_ACTOR := "resident:"
var world: Node3D
var world_region := "welcome"
var changing_region := false
var audio: Node
var story: RefCounted
var district_talk := DistrictTalk.new()
var ui: Control
var hud: Control
var overlay: Control
var region_transition: Control
var arrival_stamp: Control
## The opening and the first look at every district.
var films: FilmHost
## Collection totals last shown on the HUD; gains since then are announced when it returns.
var _hud_seen: Dictionary = {}
## The photo a new sticker peels off when the HUD next announces gains.
var _sticker_source: Dictionary = {}
var modal_body: VBoxContainer
var modal_footer: HBoxContainer
var area_label: Label
var normal_count_label: Label
var devil_count_label: Label
var coin_count_label: Label
var phase_label: Label
var breadcrumbs: Array[Label] = []
var context_action: Button
var context_bar: PanelContainer
var ticket_button: Button
var premiere_stub: Button
var toast: Label
## The album while it is open, and the menu that was cut into pages last.
var album_book: Control
var _pager: VBoxContainer
## The message on the toast as it was given, before it is told for a pad.
var _toast_line := ""
## HUD values by id: photos, parts, film.
var stock_labels := {}
## The word before each of those numbers.
var stock_captions := {}
var place_row: Control
var _place_left := 0.0
var _pointer_left := 0.0
var coach: Coach
var hint_line: HintLine
## What the people who came back say in passing.
var passing_words: PassingWords
var title_screen: Control
## The scene was reloaded to start a new save: go straight into it.
static var _skip_title := false
var field_chip: FieldGameChip
## The masked thief who roams the island world; null in a world of its own.
var thief: Node3D
## Machines walking the worn ground, and the fights they start.
var patrols: Node3D
var encounters: Node
## The island's occasional weather and evening events; null in a world of its own.
var island_events: Node3D
var quest_label: Label
var session: Control
var modal_kind := ""
var wardrobe_panel: RefCounted
var time_panel: RefCounted
var celebrate_on_close := false
## The arcade marathon in progress: {games, index, total, scores, lines}; empty when none.
var marathon: Dictionary = {}
## The game whose fail sticker was saved during the round now ending.
var fresh_fail_sticker := ""
const RiftCatalog = preload("res://game/core/rift_catalog.gd")
const RiftPass = preload("res://game/ui/rift_pass.gd")
const JobBoard = preload("res://game/ui/job_board.gd")
const SideJobs = preload("res://game/core/side_jobs.gd")
const RoundCamera = preload("res://game/photo/round_camera.gd")
const PhotoPark = preload("res://game/photo/photo_park.gd")
const StickerMachine = preload("res://game/photo/sticker_machine.gd")
const FacePhoto = preload("res://game/ui/face_photo.gd")
## Rides, sticker machines and their prints; null in a world without rides.
var photo_park: Node
var _rift_album_page := -1
## Menus written straight onto the two pages of the open album.
const BOOK_MENUS := ["pause","album"]
## The finale's closing picture (curtain call or keepsake of a loss), grabbed while it is on screen.
var rift_shot: Image
## Which district's finale is playing or just ended.
var rift_zone := "welcome"
## Seconds after a fail beat starts before it is photographed, so the gag shows.
const FAIL_CAPTURE_DELAY := 0.5
const MOMENT_DELAY := 0.4
var dialogue: Array=[]
var dialogue_index := 0
var dialogue_label: Label
var dialogue_panel: Control
var boat_stage: Node3D
var boat_first_run := false
## Per-line dialogue staging (camera, emotes, holds); lives only while a cued dialogue plays.
var stage_cues: Node3D
var cue_hold_left := 0.0
## The thing at the edge of a greeting photo's frame, while that photo is open.
var frame_clue: Sprite3D
var cue_pantomime := false
var dialogue_done := Callable()
var dialogue_cancelled := Callable()
var reveal := 0.0
## Seconds the typewriter still rests after the punctuation it just revealed.
var reveal_hold := 0.0
## Game-time clock that paces dialogue beeps; only advances while text reveals.
var dialogue_clock_msec := 100000
var definitions: Array=[]
var dialogue_skip_label := ""
var encounter := preload("res://game/story/encounter_shot.gd").new()
var postcard_guide: PostcardGuide
var postcard_panel: PostcardPanel
var ensemble_panel: EnsemblePanel
var visit_photo_panel: RegionalVisitPhotoPanel
var visit_photo_from_album := false
var album_memory: AlbumMemory
var _shelved_album := false
## The open regional photo stage is for the host's errand, not the greeting.
var visit_photo_errand := false
var capture_mode := false
var photo_frames: Array[Image] = []
## The best picture so far of this part of the round: frame, good and picture.
var moment_photo := {}
var photo_turn := 0
var photo_original_frames: Array[Image] = []
## Photos of a minigame round: the same picture as the screen, without the interface.
var round_camera: RoundCamera
var sampled_frame := -1
var next_snapshot := 0.0
var time_capture_token := 0
var quitting := false
var tutorial_panel: Control
var tutorial_target := ""
var tutorial_origin := ""
var tutorial_assist := false
var retake_panel: Control
var retake_target: Dictionary = {}
var retake_practice_target: Dictionary = {}
var retake_generation := 0
var retake_saving := false
var quit_unsaved := false
## Last contextual conversation id chosen for an island character (review/tests).
var last_conversation_id := ""
## A quest result finished during a game is announced after returning to the park.
## What the note says and where it leads; see next_stop().
const NOTE_SECONDS := 0.2
const NOTE_NEAR := 4.0
## Where the map was asked to lead: a stop like NextStop's, empty when nowhere.
var _walk_to: Dictionary = {}
const MET_PATROL := Unlocks.MET_PATROL
var _going := {}
## The scene after the first print, while it plays.
var first_light: Control
var _last_point := ""
var _note_wait := 0.0
## The conversation on screen is one that is only ever said once.
var _said_once := false
## News that waits until the walk is back and the last line has been read.
const MOST_NEWS := 6
var _news: Array[String] = []
var _gates_opened: Array[String] = []
const STORY_CHARACTER_BY_POINT := {"guide": "ticket", "quest-001": "imp", "quest-002": "announcer"}
const STORY_CELEBRATION := {"quest-001": ["imp", "dance"], "quest-002": ["announcer", "special"]}

# Some input profiles only supply keyboard events for the built-in UI actions.
# Extend those actions once, leaving the game's existing walk and play bindings alone.
static func _menu_pad_bindings() -> void:
	PadWatch.open_to_any_pad()
	var bindings := {
		&"ui_accept": JOY_BUTTON_A, &"ui_left": JOY_BUTTON_DPAD_LEFT,
		&"ui_right": JOY_BUTTON_DPAD_RIGHT, &"ui_up": JOY_BUTTON_DPAD_UP,
		&"ui_down": JOY_BUTTON_DPAD_DOWN,
	}
	for action: StringName in bindings:
		if not InputMap.has_action(action): continue
		var button := InputEventJoypadButton.new()
		button.device = -1
		button.button_index = bindings[action]
		if not InputMap.action_has_event(action, button):
			InputMap.action_add_event(action, button)


## The pad in use was unplugged: stop the round or the fight the way a lost window
## does. Any other pad, the same one plugged in again or the keyboard carries on.
func _on_pad_lost() -> void:
	var playing: Node = session
	if playing == null and is_instance_valid(encounters): playing = encounters.fight
	if is_instance_valid(playing): playing.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)


func _ready() -> void:
	_menu_pad_bindings()
	var pads := PadWatch.new()
	pads.lost.connect(_on_pad_lost)
	add_child(pads)
	get_tree().auto_accept_quit=false
	capture_mode=OS.get_cmdline_user_args().has("--capture")
	var welcome_review := capture_mode or OS.get_cmdline_user_args().has("--smoke-art")
	world_region="welcome" if welcome_review else Progress.current_region
	world=_new_region_world(world_region)
	add_child(world)
	if not welcome_review and _on_island(world_region):
		world.restore_walker(Progress.player_position, world_region)
	audio=Audio.new()
	add_child(audio)
	story=Story.new()
	definitions=Session.definitions()
	_build_ui()
	films=FilmHost.attach(self)
	_bind_world()
	# A restored position decides the region the walker is really standing in.
	_on_district_changed(world.standing_region())
	Progress.changed.connect(_refresh)
	Progress.save_failed.connect(_save_line.bind("剛剛的進度沒有存到。打開選單按「再存一次」就可以重試。"))
	Localization.locale_changed.connect(_on_locale_changed)
	Progress.achievement_unlocked.connect(_achievement_toast)
	_refresh()
	_hud_seen=_collection_totals()
	audio.play_context(_island_audio_context())
	if capture_mode:
		world.player.position=Vector3(0,0.4,9)
		_capture_sequence.call_deferred()
	elif _launched_by_player() and not _skip_title: show_title()
	else: _begin_shift()
	_skip_title=false
	var user_args := OS.get_cmdline_user_args()
	if user_args.has("--smoke-test"):
		if user_args.has("--smoke-art"):
			_smoke_art_test.call_deferred()
		else:
			_smoke_test.call_deferred()

## True when a person started the game, not a check or a capture that carries
## the scene inside its own.
func _launched_by_player() -> bool:
	return get_tree().current_scene==self and DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().is_empty()

## First arrival on the island, for a save that has not had it.
func _begin_shift() -> void:
	if world_region!="welcome" or Progress.intro_seen: return
	if Progress.prologue_seen: _show_arrival()
	elif not films.opening(_opening_seen): _show_boat_lines(true)

## The opening tells the boat trip and the gate; skipped or not, both are done.
func _opening_seen() -> void:
	Progress.prologue_seen=true
	Progress.intro_seen=true
	Progress.save_progress()
	_refresh_quest_line()

func show_title() -> void:
	if is_instance_valid(title_screen): return
	title_screen=TitleScreen.new()
	ui.add_child(title_screen)
	ui.move_child(title_screen,overlay.get_index())
	title_screen.continue_requested.connect(_leave_title)
	title_screen.new_requested.connect(_start_over)
	title_screen.party_requested.connect(_show_party)
	title_screen.settings_requested.connect(_show_settings)
	title_screen.quit_requested.connect(_quit_game)
	_fill_title()
	_back_to_title()
	if not Progress.load_news.is_empty(): _save_line(Progress.load_news,true)
	Progress.load_news=""

## A sticker alone is something to go back to as well: people may have played
## together before anybody started the story.
func _fill_title() -> void:
	title_screen.setup(Progress.prologue_seen or Progress.intro_seen or Progress.normal_count()>0 or not Progress.prints.is_empty(),Progress.normal_count(),_title_prints())

## People playing together on this computer. It covers the title like a sticker
## machine does, and is loaded only when somebody asks for it.
func _show_party() -> void:
	if quitting or modal_kind!="" or not is_instance_valid(title_screen): return
	var scene: GDScript=load("res://game/minigames/party/party_screen.gd")
	if scene==null:
		push_error("The party screen could not be loaded")
		return
	var party: Control=scene.new()
	# Before anybody has met their own hero, the first seat is one of the four regulars.
	var hero: Array=[Progress.appearance,Progress.equipped] if Progress.prologue_seen or Progress.intro_seen else []
	party.setup({"audio":audio,"save":Progress,"directory":_photo_directory(),"hero":hero,"still":bool(Progress.settings.get("reduced_motion",false))})
	party.closed.connect(_hide_party.bind(party))
	modal_kind="machine"
	title_screen.hide()
	hint_line.hide()
	ui.add_child(party)

func _hide_party(party: Control) -> void:
	party.queue_free()
	modal_kind=""
	hint_line.show()
	title_screen.show()
	_fill_title()
	_back_to_title()

## The newest stickers the player printed, newest first: they ride the title's wheel.
func _title_prints() -> Array[Texture2D]:
	var found: Array[Texture2D]=[]
	for index in range(Progress.prints.size()-1,maxi(-1,Progress.prints.size()-13),-1):
		var picture:=StickerMachine.thumbnail(str(Progress.prints[index].frame))
		if picture!=null: found.append(picture)
	return found

## The title has a small park of its own, so nothing behind it needs to run or draw.
func _back_to_title() -> void:
	hud.hide()
	world.blocked=true
	world.set_process(false)
	get_viewport().disable_3d=true
	audio.set_paused(false)
	audio.play_context("menu")
	hint_line.menu=true
	hint_line.can_go_back=false
	title_screen.focus_first()

func _leave_title() -> void:
	if not is_instance_valid(title_screen): return
	title_screen.say_goodbye(ui)
	title_screen.queue_free()
	title_screen=null
	get_viewport().disable_3d=false
	hint_line.menu=false
	hint_line.can_go_back=true
	world.blocked=false
	world.set_process(true)
	hud.show()
	audio.play_context(_island_audio_context())
	_select_time_phase(TitleClock.phase(TitleClock.hour()))
	_pointer_left=0.0
	_begin_shift()

## A new save needs a new park: districts, characters and gates all read the
## progress when they are built.
func _start_over() -> void:
	if quitting or not is_instance_valid(title_screen): return
	var kept: Dictionary=Progress.settings.duplicate(true)
	Progress.reset_progress()
	Progress.settings.merge(kept,true)
	Progress.settings["time_phase"]=TitleClock.phase(TitleClock.hour())
	Progress.save_progress()
	get_viewport().disable_3d=false
	_skip_title=true
	quitting=true
	get_tree().reload_current_scene()

func _bind_world() -> void:
	if is_instance_valid(world.coastal_play):
		world.coastal_play.note_requested.connect(audio.play_note)
	if world.has_signal("note_requested"):
		world.note_requested.connect(audio.play_note)
	if is_instance_valid(world.field_games):
		world.field_games.note_requested.connect(audio.play_note)
		world.field_games.feedback_requested.connect(audio.play_sfx)
		world.field_games.round_finished.connect(func(result: Dictionary): _errand_event("field_game","field:"+str(result.get("id",""))))
	field_chip.bind(world.field_games)
	photo_park=PhotoPark.attach(self,world)
	if is_instance_valid(world.district_host):
		thief=RoamingThief.attach(world)
		thief.notice_requested.connect(_notice)
		thief.sfx_requested.connect(audio.play_sfx)
		thief.note_requested.connect(audio.play_note)
		thief.arc_finished.connect(_on_thief_arc_finished)
		island_events=IslandEvents.attach(world)
		island_events.notice_requested.connect(_notice)
		island_events.sfx_requested.connect(audio.play_sfx)
		island_events.note_requested.connect(audio.play_note)
		island_events.sticker_earned.connect(_keep_event_sticker)
		patrols=EncounterDirector.attach(world,thief)
		patrols.notice_requested.connect(_notice)
		if is_instance_valid(encounters): encounters.bind(patrols)
		else:
			encounters=EncounterFlow.attach(self,patrols)
			encounters.finished.connect(_fight_over)
	world.interaction_requested.connect(_on_world_interaction_requested.bind(world))
	world.area_changed.connect(_on_world_area_changed.bind(world))
	world.district_changed.connect(_on_district_changed)
	world.gate_opened.connect(_on_gate_opened)
	_on_world_area_changed(world.current_area,world)
	_mark_daily_picks()

## Regions that stand on the continuous island share one world; the rest still
## load a world of their own.
func _on_island(region: String) -> bool:
	return region=="welcome" or DistrictSites.has(region)

## The world that carries the walker's region: an embedded district, or `world` itself.
func region_world(region := "") -> Node3D:
	return world.region_world(world_region if region.is_empty() else region)

## The walker walked into another district: the HUD and the save follow.
func _on_district_changed(region: String) -> void:
	if quitting or changing_region or region==world_region or not _on_island(world_region): return
	var previous := world_region
	world_region=region
	Progress.player_position=world.player.global_position
	if not Progress.set_current_region(region):
		world_region=previous
		return
	_greet_arrival(region)
	_refresh_collection_labels()
	_hud_seen=_collection_totals()
	_refresh_quest_line()
	_sync_audio_environment()
	if session==null and not is_instance_valid(title_screen): audio.play_context(_island_audio_context())

## Several gates share one threshold; they are one piece of news.
func _on_gate_opened(region: String) -> void:
	if _gates_opened.is_empty(): _tell_gates.call_deferred()
	_gates_opened.append(RegionRoutes.title(region))

func _tell_gates() -> void:
	if _gates_opened.is_empty(): return
	audio.play_sfx("big_win")
	_tell("%s的門都開了，隨時可以過去。" % "、".join(_gates_opened) if _gates_opened.size()>1 else "%s的門開了，隨時可以過去。" % _gates_opened[0],true)
	_gates_opened.clear()

func _on_world_interaction_requested(id: String, title: String, source: Node3D) -> void:
	if source!=world: return
	_interact(id,title)

## Every region is a district of the one island world; the world builds a
## district itself when the walker (or a restored save) first needs it.
func _new_region_world(_region: String) -> Node3D:
	var welcome := WorldScene.new()
	welcome.allow_follow_interpolation = true
	return welcome

func _region_name() -> String:
	return RegionRoutes.title(world_region)

func _on_world_area_changed(area: String, source: Node3D) -> void:
	if quitting or changing_region or source!=world: return
	if area_label.text!=area:
		area_label.text=area
		_place_left=4.0
	_update_premiere_visibility()
	_update_breadcrumb(area)
	_sync_audio_environment()
	if session==null: audio.play_context(_island_audio_context())

## The slip with the place's name, when something bigger is already saying it.
func hush_place_note() -> void:
	_place_left=0.0
	place_row.visible=false

func _island_audio_context() -> String:
	return "harbor" if is_instance_valid(world) and world.current_area=="海風碼頭" else world_region

func _travel_to_region(destination: String) -> bool:
	if quitting or changing_region or _transition_busy() or session!=null or capture_mode or is_instance_valid(boat_stage) or modal_kind not in ["","gate","map","tasks"]:
		return false
	if not Progress.SUPPORTED_REGIONS.has(destination) or destination==world_region: return false
	var threshold := RegionRoutes.threshold(destination)
	if Progress.normal_count() < threshold:
		_notice("還差 %d 張普通拍貼才能進去。拍貼不會被扣掉。" % (threshold-Progress.normal_count()))
		return false
	changing_region=true
	# Until the walker lands, the save points at the destination's arrival point.
	var saved_position: Vector3=Progress.player_position
	Progress.player_position=Vector3.INF
	if not Progress.set_current_region(destination):
		Progress.player_position=saved_position
		changing_region=false
		_notice("剛剛沒有存到，再試一次。")
		return false
	world.blocked=true
	_begin_region_travel(destination)
	return true

func _transition_busy() -> bool:
	return is_instance_valid(region_transition) and region_transition.busy()

## Move behind a cover: the camera jump inside the island, or the build of a
## region that still has a world of its own, never shows as a frozen view.
func _begin_region_travel(destination: String) -> void:
	if not PaperMotion.has_display() or not is_instance_valid(region_transition):
		# Interaction signals can still be on the old world's stack.
		_replace_region.call_deferred(destination,true)
		return
	region_transition.move_to_front()
	region_transition.cover()
	await region_transition.covered
	if quitting or not is_instance_valid(region_transition): return
	_replace_region(destination,true)
	if is_instance_valid(region_transition): region_transition.reveal()

## First arrival in a district: its film, and its name once at the end (MAIN-127).
func _greet_arrival(region: String) -> void:
	if is_instance_valid(films): films.arrive(region)

## A message under a film or a district's name would never be read: it waits its turn.
func hold_message() -> void:
	if not toast.visible or toast.text.is_empty(): return
	_tell(_toast_line if not _toast_line.is_empty() else toast.text,true)
	toast.visible=false
	toast.text=""
	_toast_line=""

func _replace_region(destination: String, returning: bool = false) -> void:
	if quitting: return
	_close()
	_walk_to={}
	var departure := world_region
	world_region=destination
	# Districts on the island are a walk apart: only the walker moves.
	var same_world := _on_island(departure) and _on_island(destination)
	if not same_world:
		world.free()
		world=_new_region_world(destination)
		add_child(world)
	if same_world:
		# The district is built behind the cover; one that cannot be built keeps the walker here.
		var spot: Vector3 = world.arrival_point(destination)
		if not spot.is_finite():
			world_region=departure
			Progress.set_current_region(departure)
			_notice("%s現在沒有開放。" % RegionRoutes.title(destination))
		else:
			world.place_player(spot)
			world.settle_avatar()
		world.refresh_standing()
	elif returning and destination=="welcome":
		for point in world.points:
			if point.id=="gate:"+departure: world.place_player(point.position+Vector3(0,0.3,1.8))
	world.current_area=world._area_at_position(world.player.position)
	if not same_world: _bind_world()
	world.blocked=false
	changing_region=false
	_on_world_area_changed(world.current_area,world)
	_refresh()
	_hud_seen=_collection_totals()
	# Behind the cover, so the film is what the cover opens onto.
	if same_world and world_region==destination: _greet_arrival(destination)

func _smoke_test() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Smoke test requires isolated SNAPLAND_SAVE_PATH")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.5).timeout
	print("PASS: game startup and clean shutdown")
	await _quit_game()

func _smoke_art_test() -> void:
	if DisplayServer.get_name()=="headless":
		await _smoke_art_abort("--smoke-art requires a GPU-backed, non-headless display")
		return
	var review_profile := OS.get_environment("SNAPLAND_SAVE_PATH")
	if not review_profile.is_absolute_path():
		await _smoke_art_abort("--smoke-art requires an absolute isolated SNAPLAND_SAVE_PATH")
		return
	var review_directory := review_profile.get_base_dir()
	var directory_error := DirAccess.make_dir_recursive_absolute(review_directory)
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		await _smoke_art_abort("Could not prepare the private art review directory")
		return
	var final_status: Dictionary={}
	var final_ready := false
	for game_index in range(1,13):
		var id := "game-%03d"%game_index
		_launch_game(id,false)
		if session==null or session.game_id!=id:
			await _smoke_art_abort("Could not start art smoke game %s"%id)
			return
		# Let the CanvasItem draw the real game frame before checking its shared caches.
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await get_tree().create_timer(0.08).timeout
		await RenderingServer.frame_post_draw
		if not is_instance_valid(session.presentation) or not session.presentation.is_visible_in_tree() or session.presentation_mode != session.mode:
			await _smoke_art_abort("The actual minigame renderer did not become visible: %s"%id)
			return
		var image := get_viewport().get_texture().get_image()
		var capture := review_directory.path_join("art-smoke-%s.png"%id)
		if image == null or image.is_empty() or FileAccess.file_exists(capture) or image.save_png(capture) != OK:
			await _smoke_art_abort("Could not preserve a fresh rendered frame for %s"%id)
			return
		print("ART SMOKE DRAW: %s renderer=%s capture=%s"%[id,session.presentation.get_script().resource_path,capture])
		if Session._backdrop_warning_emitted or Session._props_warning_emitted or not world.foliage_warnings.is_empty():
			await _smoke_art_abort("An art resource warning occurred while drawing %s"%id)
			return
		if game_index==12:
			# Bespoke 2D/3D renderers need not draw the old common backdrop.
			# Resolve every shared region separately; do not call it gameplay use.
			if not session.resolve_shared_art_resources():
				await _smoke_art_abort("Shared art resource resolution is incomplete")
				return
			final_status=session.art_cache_status()
			final_ready=session.art_assets_ready()
		_cancel_game()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	# Explicit resolution above proves unused prop regions load as Texture2D; it
	# does not claim those props were drawn by a game.
	var expected_scenes: Array[String]=Session.BACKDROP_SCENES.duplicate()
	var loaded_scenes: Array=final_status.get("backdrops_loaded",[])
	var missing_scenes: Array=final_status.get("backdrops_missing",[])
	if not final_ready or not bool(final_status.get("backdrop_atlas_loaded",false)) or not missing_scenes.is_empty() or loaded_scenes.size()!=expected_scenes.size():
		await _smoke_art_abort("Backdrop cache incomplete: %s"%str(final_status))
		return
	if not bool(final_status.get("props_atlas_loaded",false)) or not bool(final_status.get("props_regions_loaded",false)) or not final_status.get("props_missing",[]).is_empty() or final_status.get("props_loaded",[]).size()!=Session.REQUIRED_PROP_KEYS.size():
		await _smoke_art_abort("Prop cache incomplete: %s"%str(final_status))
		return
	var foliage_keys: Array[String]=["oak","ginkgo","palm","pine","shrub","planter","rocks","lamp"]
	var actual_foliage_keys: Array[String]=[]
	for key in world.foliage_textures:
		actual_foliage_keys.append(str(key))
		if not world.foliage_textures[key] is Texture2D:
			await _smoke_art_abort("Foliage '%s' is not a Texture2D"%str(key))
			return
	actual_foliage_keys.sort()
	foliage_keys.sort()
	if not world.foliage_atlas_loaded or actual_foliage_keys!=foliage_keys or not world.foliage_warnings.is_empty():
		await _smoke_art_abort("Foliage cache incomplete or warned: %s"%str(actual_foliage_keys))
		return
	if Session._backdrop_warning_emitted or Session._props_warning_emitted:
		await _smoke_art_abort("A minigame art resource warning was emitted during the smoke test")
		return
	var avatar_source=world.avatar_renderer
	if not avatar_source.is_asset_ready() or not avatar_source.has_hat_atlas() or not avatar_source.has_hair_atlas() or not avatar_source.has_species_atlas() or not avatar_source.has_walk_atlas() or not avatar_source.has_diagonal_parts():
		await _smoke_art_abort("Character, hair, hat or species atlas failed to load from the exported resources")
		return
	if world.identity_textures.size()!=3 or not world.identity_warnings.is_empty():
		await _smoke_art_abort("Named character atlas regions failed to load")
		return
	for actor_role in ["ticket", "imp", "announcer"]:
		if world.npc_activity.load_action_frames(actor_role).size() != 4:
			await _smoke_art_abort("Authored NPC activity assets failed to load: " + actor_role)
			return
	var motion_status:Dictionary=world.component_motion.statistics()
	# A saved reduced-motion preference intentionally stops decorative tracks.
	# Acceptance must check that preference rather than require motion anyway.
	var motion_expected := not bool(world.reduced_motion)
	if bool(motion_status.get("playing",false))!=motion_expected or bool(motion_status.get("reduced_motion",false))!=bool(world.reduced_motion) or int(motion_status.get("registration_count",0))<100:
		await _smoke_art_abort("Scene component animation disagrees with saved motion preference")
		return
	if int(world.occlusion_controller.statistics().get("registered_buildings",0))<15:
		await _smoke_art_abort("Eligible building cutaways were not registered")
		return
	print("PASS: character source assets, three NPC regions, component animation and building cutaway registration")
	print("PASS: art resources loaded (props=%d, scenes=%d, foliage=%d)"%[Session.REQUIRED_PROP_KEYS.size(),loaded_scenes.size(),actual_foliage_keys.size()])
	_cancel_game()
	world.blocked=true
	world.set_process(false)
	audio.shutdown()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func _smoke_art_abort(reason: String) -> void:
	push_error("ART SMOKE FAILED: "+reason)
	if session!=null: _cancel_game()
	world.blocked=true
	world.set_process(false)
	audio.shutdown()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit(1)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST: _quit_game()

func _exit_tree() -> void:
	_clear_boat_prologue()

func _quit_game() -> void:
	if quitting: return
	# Asked once: a disk that stays full must not keep the player here for good.
	var warned := quit_unsaved and Progress.save_trouble
	if not Progress.save_progress() and not warned:
		quit_unsaved=true
		_save_line("剛剛沒有存到，所以先不關遊戲。清出一點硬碟空間再按一次離開，就會再存一次。")
		return
	quitting=true
	_dispose_ensemble()
	_dispose_retake()
	_clear_boat_prologue()
	films.drop()
	world.blocked=true
	audio.shutdown()
	# Let the audio server consume stop commands before releasing the scene.
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func _build_ui() -> void:
	Paper.set_text_scale(float(Progress.settings.get("ui_scale",1.0)))
	Paper.set_font_style(str(Progress.settings.get("font_style", "rounded")))
	var canvas := CanvasLayer.new()
	add_child(canvas)
	ui=Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.theme=Paper.theme()
	canvas.add_child(ui)
	round_camera=RoundCamera.new()
	add_child(round_camera)
	hud=Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	# Only what the player steers by stays on screen: the current job, photos,
	# parts and film. Place and time show when they change; the menu key shows
	# while the pointer is in use.
	var banner := PanelContainer.new()
	banner.name="ParkKeepsakeBanner"
	banner.position=Vector2(24,20)
	var banner_face := Paper.nameplate(Paper.DEEP)
	banner_face.bg_color=Color(Paper.FRAME,0.95)
	banner_face.content_margin_top=5
	banner_face.content_margin_bottom=5
	banner.add_theme_stylebox_override("panel",banner_face)
	hud.add_child(banner)
	var banner_row := HBoxContainer.new()
	banner_row.add_theme_constant_override("separation",12)
	banner.add_child(banner_row)
	banner_row.add_child(FacePhoto.new())
	var banner_box := VBoxContainer.new()
	banner_box.alignment=BoxContainer.ALIGNMENT_CENTER
	banner_box.add_theme_constant_override("separation",2)
	banner_row.add_child(banner_box)
	var stock := HBoxContainer.new()
	stock.name="ParkStock"
	stock.add_theme_constant_override("separation",8)
	banner_box.add_child(stock)
	for entry: Array in [["photos","照片"],["parts","零件"],["film","底片"]]:
		var caption := Paper.label(str(entry[1]),16,Paper.TEAL)
		caption.autowrap_mode=TextServer.AUTOWRAP_OFF
		caption.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		stock.add_child(caption)
		stock_captions[entry[0]]=caption
		var value := Paper.label("",20,Paper.PAPER)
		value.name="Stock_"+str(entry[0])
		value.theme_type_variation=&"NumeralLabel"
		value.autowrap_mode=TextServer.AUTOWRAP_OFF
		value.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		stock.add_child(value)
		stock_labels[entry[0]]=value
	place_row=HBoxContainer.new()
	place_row.name="ParkPlaceNote"
	place_row.add_theme_constant_override("separation",12)
	place_row.visible=false
	banner_box.add_child(place_row)
	area_label=Paper.label("海風碼頭",20,Paper.GOLD)
	area_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	place_row.add_child(area_label)
	phase_label=Paper.label("",16,Paper.TEAL)
	phase_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	phase_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	place_row.add_child(phase_label)
	# This district's own totals: read by the theatre stub and the checks, shown
	# on the staff card instead of here.
	var keepsakes := HBoxContainer.new()
	keepsakes.name="ParkCollectionDetails"
	keepsakes.visible=false
	banner_box.add_child(keepsakes)
	normal_count_label=Paper.label("",18)
	keepsakes.add_child(normal_count_label)
	devil_count_label=Paper.label("",18,Paper.CORAL)
	keepsakes.add_child(devil_count_label)
	coin_count_label=Paper.label("",18,Paper.GOLD)
	keepsakes.add_child(coin_count_label)
	ticket_button=Paper.button("員工證  "+InputPrompts.cap("map"),_press_ticket,hud)
	ticket_button.name="VoyageTicket"
	ticket_button.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	ticket_button.anchor_left=1.0
	ticket_button.anchor_right=1.0
	ticket_button.custom_minimum_size=Vector2(120,44)
	ticket_button.tooltip_text="把員工證拿出來"
	Collage.dress(ticket_button,"stub",4,"ticket")
	premiere_stub=Paper.button("",_show_album.bind(Programme.REGION),hud)
	premiere_stub.name="TheatreProgramme"
	premiere_stub.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	premiere_stub.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	premiere_stub.custom_minimum_size=Vector2(198,46)
	premiere_stub.hide()
	Collage.dress(premiere_stub,"stub",7,"album")
	quest_label=Paper.label("",18,Paper.PAPER)
	quest_label.position=Vector2(24,70)
	quest_label.size=Vector2(376,48)
	quest_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	quest_label.add_theme_stylebox_override("normal",Paper.ticket())
	hud.add_child(quest_label)
	context_bar=PanelContainer.new()
	context_bar.grow_horizontal=Control.GROW_DIRECTION_BOTH
	context_bar.grow_vertical=Control.GROW_DIRECTION_BEGIN
	context_bar.anchor_left=0.5
	context_bar.anchor_right=0.5
	context_bar.anchor_top=1.0
	context_bar.anchor_bottom=1.0
	context_bar.offset_left=-200
	context_bar.offset_right=200
	context_bar.offset_top=-62
	context_bar.offset_bottom=-18
	context_bar.custom_minimum_size=Vector2(400,44)
	var context_style := StyleBoxEmpty.new()
	context_style.content_margin_left=8
	context_style.content_margin_right=8
	context_style.content_margin_top=0
	context_style.content_margin_bottom=0
	context_bar.add_theme_stylebox_override("panel",context_style)
	hud.add_child(context_bar)
	var row := HBoxContainer.new()
	context_bar.add_child(row)
	context_action=Paper.button("",_interact_nearest,row)
	context_action.name="ContextAction"
	context_action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	context_action.visible=false
	var prompt_art := Collage.dress(context_action,"prompt",6)
	InputPrompts.follow(context_action,prompt_art.queue_redraw,"cap")
	context_bar.visible=false
	postcard_guide = PostcardGuide.new()
	postcard_guide.requested.connect(_try_postcard)
	hud.add_child(postcard_guide)
	toast=Paper.label("",20,Paper.PAPER)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var toast_face := Paper.nameplate(Paper.DEEP)
	toast_face.content_margin_left=24
	toast_face.content_margin_right=24
	toast.add_theme_stylebox_override("normal",toast_face)
	toast.visible=false
	hud.add_child(toast)
	field_chip=FieldGameChip.new()
	hud.add_child(field_chip)
	arrival_stamp=ArrivalStampScript.new()
	hud.add_child(arrival_stamp)
	overlay=Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(overlay)
	overlay.hide()
	coach=Coach.new()
	ui.add_child(coach)
	coach.keep_above(postcard_guide.action)
	# Lessons belong to the walk: whatever hides the HUD hides them too, a
	# photograph included.
	hud.visibility_changed.connect(func(): coach.visible=hud.visible)
	passing_words=PassingWords.new()
	hud.add_child(passing_words)
	hud.move_child(passing_words,0)
	hint_line=HintLine.new()
	# Full-screen cards (photo, lesson, retake) are added later; the line stays
	# above them and they keep clear of it.
	hint_line.z_index=1001
	ui.add_child(hint_line)
	region_transition=RegionTransitionScript.new()
	ui.add_child(region_transition)
	_update_breadcrumb("海風碼頭")
	get_tree().root.size_changed.connect(_adapt_hud)
	call_deferred("_adapt_hud")

func _update_breadcrumb(current: String) -> void:
	var active := 0 if current=="海風碼頭" else (2 if current=="迎賓大道" else 1)
	for i in range(breadcrumbs.size()):
		if not is_instance_valid(breadcrumbs[i]): continue
		breadcrumbs[i].add_theme_color_override("font_color",Paper.CORAL if i==active else Paper.DEAD_INK)
		breadcrumbs[i].add_theme_font_size_override("font_size",14 if i==active else 12)

func _open(title: String, subtitle: String, kind: String) -> VBoxContainer:
	_discard_memory()
	var was_open := overlay.visible and modal_kind!=""
	# Re-rendering the panel that is already showing (paging, tabs) must not replay its entrance.
	var same_panel := was_open and modal_kind==kind
	_dispose_retake()
	# From one page to the next, the old one is cut away above the new one.
	var swept: Control = null
	if was_open and not same_panel and PaperMotion.enabled():
		swept=overlay.get_node_or_null("AdaptiveMenuCenter") as Control
	for child in overlay.get_children():
		overlay.remove_child(child)
		if child!=swept: child.queue_free()
	# Sessions are added later to the same canvas; raise the whole modal,
	# including its ink and panel face, above that active session.
	overlay.move_to_front()
	if swept!=null:
		ui.add_child(swept)
		Collage.sweep_off(swept)
	if is_instance_valid(session):
		session.set_paused(true)
		session.set_process_unhandled_input(false)
	overlay.show()
	modal_kind=kind
	world.blocked=true
	world.sync_activity_pause()
	world.set_process(kind!="pause")
	audio.set_paused(kind == "pause" or session != null)
	if not was_open: audio.play_sfx("ui_open")
	var dim := Collage.Desk.new()
	overlay.add_child(dim)
	hud.hide()
	hint_line.menu=true
	hint_line.can_go_back=true
	var center := CenterContainer.new()
	center.name="AdaptiveMenuCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom=-HintLine.reserve()/Paper.physical_scale(overlay)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.name="AdaptiveMenuPanel"
	panel.custom_minimum_size=Vector2.ZERO
	center.add_child(panel)
	Collage.sheet(panel)
	_layout_open_panel(panel)
	var margin := MarginContainer.new()
	margin.name="AdaptiveMenuMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,14)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,10)
	panel.add_child(margin)
	var shell := VBoxContainer.new()
	shell.name="AdaptiveMenuShell"
	shell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical=Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation",8)
	margin.add_child(shell)
	var ticket_heading := HBoxContainer.new()
	ticket_heading.name="AdaptiveMenuHeader"
	ticket_heading.add_theme_constant_override("separation",12)
	ticket_heading.custom_minimum_size.y=56
	shell.add_child(ticket_heading)
	var heading_stack := VBoxContainer.new()
	heading_stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading_stack.add_theme_constant_override("separation",1)
	ticket_heading.add_child(heading_stack)
	var eyebrow := Paper.label(subtitle,14,Paper.TEAL)
	eyebrow.name="AdaptiveMenuEyebrow"
	heading_stack.add_child(eyebrow)
	var title_label := Paper.label(title,36)
	title_label.name="AdaptiveMenuTitle"
	heading_stack.add_child(title_label)
	Collage.headline(title_label,eyebrow)
	var content := VBoxContainer.new()
	content.name="AdaptiveMenuContent"
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",10)
	shell.add_child(content)
	modal_body=shell
	modal_footer=HBoxContainer.new()
	modal_footer.name="AdaptiveMenuFooter"
	modal_footer.alignment=BoxContainer.ALIGNMENT_END
	modal_footer.add_theme_constant_override("separation",10)
	modal_footer.custom_minimum_size.y=0
	shell.add_child(modal_footer)
	call_deferred("_adapt_open_menu")
	if not get_tree().root.size_changed.is_connected(_adapt_open_menu):
		get_tree().root.size_changed.connect(_adapt_open_menu)
	if not same_panel:
		if was_open: PaperMotion.fade_in(center)
		else: PaperMotion.page_turn(center)
		if not was_open: PaperMotion.fade_in(dim)
	return content

## The pages of the open menu, when it has more than one.
func _open_pager() -> VBoxContainer:
	if modal_kind=="" or not is_instance_valid(_pager) or not _pager.is_visible_in_tree() or int(_pager.get_meta("page_count",1))<2: return null
	return _pager

func _content_pager(parent: VBoxContainer, node_name: String, entries: Array, render: Callable, capacity: int, navigation_parent: Node = null) -> VBoxContainer:
	var pager := VBoxContainer.new()
	pager.name=node_name
	pager.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pager.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pager.add_theme_constant_override("separation",8)
	parent.add_child(pager)
	_pager=pager
	pager.set_meta("page_entries",entries)
	pager.set_meta("page_renderer",render)
	pager.set_meta("page_capacity",capacity)
	var view := VBoxContainer.new()
	view.name="PageContent"
	view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	view.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	view.add_theme_constant_override("separation",10)
	if node_name=="TaskPages":
		var viewport := ScrollContainer.new()
		viewport.name="AdaptiveMenuScroll"
		viewport.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		viewport.size_flags_vertical=Control.SIZE_EXPAND_FILL
		viewport.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		viewport.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		pager.add_child(viewport)
		viewport.add_child(view)
	else:
		pager.add_child(view)
	var navigation := HBoxContainer.new()
	navigation.name=node_name+"Navigation"
	navigation.add_theme_constant_override("separation",8)
	navigation.alignment=BoxContainer.ALIGNMENT_END
	(navigation_parent if navigation_parent!=null else pager).add_child(navigation)
	pager.set_meta("page_navigation",navigation)
	var previous := Paper.button("‹",_step_content_page.bind(pager,-1),navigation)
	previous.name=node_name+"Previous"
	previous.tooltip_text="上一頁"
	var counter := Paper.label("",16,Paper.TEAL)
	counter.name="PageCounter"
	counter.autowrap_mode=TextServer.AUTOWRAP_OFF
	counter.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	navigation.add_child(counter)
	var next := Paper.button("›",_step_content_page.bind(pager,1),navigation)
	next.name=node_name+"Next"
	next.tooltip_text="下一頁"
	_render_content_page(pager,0)
	return pager

func _step_content_page(pager: VBoxContainer, amount: int) -> void:
	if not is_instance_valid(pager): return
	_render_content_page(pager,int(pager.get_meta("page_index",0))+amount)
	var navigation: HBoxContainer=pager.get_meta("page_navigation")
	for control in navigation.get_children():
		if control is Button and not control.disabled:
			control.grab_focus()
			break

func _render_content_page(pager: VBoxContainer, requested: int, reset_reserved_height: bool = false) -> void:
	var entries: Array=pager.get_meta("page_entries")
	var capacity: int=pager.get_meta("page_capacity")
	var count := maxi(1,ceili(float(entries.size())/capacity))
	var index := clampi(requested,0,count-1)
	pager.set_meta("page_index",index)
	pager.set_meta("page_count",count)
	var view := pager.find_child("PageContent",true,false) as VBoxContainer
	if pager.name=="ResultScorePages":
		if reset_reserved_height:
			view.custom_minimum_size.y=0.0
		elif view.get_child_count()>0:
			# A short last page must retain the previous score area's height;
			# otherwise the modal and neighboring photo grid shrink mid-navigation.
			view.custom_minimum_size.y=maxf(view.custom_minimum_size.y,view.get_combined_minimum_size().y)
	for child in view.get_children():
		view.remove_child(child)
		child.queue_free()
	var renderer: Callable=pager.get_meta("page_renderer")
	for item in range(index*capacity,mini((index+1)*capacity,entries.size())):
		renderer.call(view,entries[item],item)
	var navigation: HBoxContainer=pager.get_meta("page_navigation")
	(navigation.get_child(0) as Button).disabled=index==0
	(navigation.get_child(1) as Label).text="%d / %d"%[index+1,count]
	(navigation.get_child(2) as Button).disabled=index==count-1
	navigation.visible=count>1
	call_deferred("_adapt_open_menu")

func _adapt_content_pagers(compact: bool) -> void:
	for node in overlay.find_children("*","VBoxContainer",true,false):
		if not node.has_meta("page_entries"): continue
		var capacity := int(node.get_meta("page_capacity"))
		var desired := capacity
		if node.name=="TaskPages": desired=1 if compact else 2
		elif node.name=="ResultScorePages": desired=1 if compact or Paper.text_scale()>1.1 else 5
		if desired!=capacity:
			var first := int(node.get_meta("page_index",0))*capacity
			node.set_meta("page_capacity",desired)
			_render_content_page(node,floori(float(first)/desired),true)

func _close() -> void:
	# A film gives the screen back by itself, whoever else is closing panels.
	if modal_kind==FilmHost.MODAL: return
	if modal_kind == "rift" and _rift_album_page >= 0 and not changing_region and not quitting:
		_show_album(rift_zone, _rift_album_page)
		return
	if modal_kind == "wardrobe" and wardrobe_panel != null:
		wardrobe_panel.stop_preparing()
		wardrobe_panel = null
		# Leave the island renderer warm, but release the preview, item
		# thumbnails and resize callbacks when the fitting is dismissed.
		for child in overlay.get_children():
			overlay.remove_child(child)
			child.queue_free()
		modal_body = null
	if modal_kind == "album" or changing_region or quitting: _discard_memory()
	if modal_kind=="region_games" and not changing_region and not quitting:
		_show_map()
		return
	var practice_return := retake_practice_target.duplicate() if modal_kind == "result" and session == null else {}
	if not practice_return.is_empty(): retake_practice_target.clear()
	_dispose_retake()
	if modal_kind=="dialogue":
		_finish_dialogue()
		return
	_dispose_region_story_photo()
	_dispose_postcard()
	_dispose_ensemble()
	if modal_kind == "time":
		time_capture_token += 1
	# Leaving the between-games card gives the marathon up.
	if modal_kind=="marathon" and session==null: marathon.clear()
	var celebrate := celebrate_on_close and modal_kind=="result"
	celebrate_on_close=false
	if modal_kind=="result": _sticker_source=_result_photo_source()
	if overlay.visible and modal_kind!="": audio.play_sfx("ui_back")
	overlay.hide()
	modal_kind=""
	hint_line.menu=false
	if is_instance_valid(title_screen):
		_back_to_title()
		return
	world.blocked=session!=null
	world.set_process(true)
	audio.set_paused(false)
	if session != null:
		session.process_mode=Node.PROCESS_MODE_INHERIT
		session.set_process_unhandled_input(true)
		if session.has_method("set_paused"):
			session.set_paused(false)
	if session==null:
		hud.show()
		PaperMotion.fade_in(hud,0.14)
		_announce_gains()
	if celebrate and session==null and world.has_method("play_action"):
		world.play_action("celebrate")
	if not practice_return.is_empty():
		_request_retake(str(practice_return.id),bool(practice_return.devil))

func _update_premiere_visibility() -> void:
	if not is_instance_valid(premiere_stub):
		return
	var theatre := region_world() if world_region == Programme.REGION else null
	premiere_stub.visible = theatre != null and theatre.has_method("is_below") and theatre.is_below(world.player.global_position.y)

func _refresh_collection_labels() -> void:
	if world_region == Programme.REGION:
		normal_count_label.text = Localization.text("hud.premiere", {"count":Programme.count(Progress.photos),"total":Programme.ACTS})
		devil_count_label.text = Localization.text("hud.premiere_devil", {"count":Programme.count(Progress.photos,true),"total":Programme.ACTS})
		premiere_stub.text = normal_count_label.text
		premiere_stub.tooltip_text = Localization.text("hud.premiere_tip")
	else:
		normal_count_label.text=Localization.text("hud.normal_count", {"count": Progress.normal_count_for_zone(world_region)})
		devil_count_label.text=Localization.text("hud.devil_count", {"count": Progress.devil_count(world_region)})
	coin_count_label.text=Localization.text("hud.coins", {"count": Progress.coins})
	var refit: Variant = Progress.get("refit")
	var stock := {"photos":Progress.normal_count(),"parts":0,"film":0}
	if refit is Dictionary:
		for id in ["parts","film"]: stock[id]=int(refit.get(id,0))
	for id in stock_labels: stock_labels[id].text=str(stock[id])
	_update_premiere_visibility()

func _collection_totals() -> Dictionary:
	if world_region==Programme.REGION:
		return {"normal":Programme.count(Progress.photos),"devil":Programme.count(Progress.photos,true),"coins":Progress.coins}
	return {"normal":Progress.normal_count(),"devil":Progress.devil_count(world_region),"coins":Progress.coins}

## Every ordinary sticker has brought somebody back; the park hears how many.
func _bring_people_back() -> void:
	if not is_instance_valid(world.get("homecomers")): return
	var people: Homecomers=world.homecomers
	if not people.spoke.is_connected(_on_passing_words): people.spoke.connect(_on_passing_words)
	people.set_back(Progress.photos)

func _on_passing_words(figure: Node3D, who: String, line: String) -> void:
	# Whoever was just saved in a fight has something of their own to say.
	var own := figure!=null and str(figure.id).begins_with(Homecomers.SAVED)
	passing_words.say(figure,world.camera,who,photo_park.remark(figure,line) if is_instance_valid(photo_park) and not own else line)

## Who just came back, in one line; a crowd is named by its first two.
func _homecoming_line() -> String:
	if not is_instance_valid(world.get("homecomers")): return ""
	var names := []
	for id: String in world.homecomers.take_news(): names.append(str(Homecomers.person(id).name))
	if names.is_empty(): return ""
	return "、".join(names)+"回來了" if names.size()<=2 else "%s、%s和另外 %d 個人回來了" % [names[0],names[1],names.size()-2]

## Show what was collected while the HUD was hidden: each new sticker peels off
## its photo and sticks onto the park banner, then the gains rise as short notes.
func _announce_gains() -> void:
	var totals := _collection_totals()
	var gains := {}
	for key in totals: gains[key]=int(totals[key])-int(_hud_seen.get(key,totals[key]))
	_hud_seen=totals
	var source := _sticker_source
	_sticker_source={}
	var banner := hud.get_node_or_null("ParkKeepsakeBanner") as Control
	if not PaperMotion.has_display() or banner==null: return
	var stickers := mini(int(gains.normal),CollageLife.STICK_QUEUE)
	if stickers<=0:
		_gain_notes(gains)
		return
	for index in stickers:
		CollageLife.stick(hud,source.get("photo"),source.get("rect",_sticker_origin()),banner,_gain_notes.bind(gains) if index==stickers-1 else Callable())

func _gain_notes(gains: Dictionary) -> void:
	var banner := hud.get_node_or_null("ParkKeepsakeBanner") as Control
	if banner==null: return
	var row := 0
	for entry in [["normal","+%d 拍貼  ·  共 %d 張",Paper.TEAL],["devil","+%d 小惡魔",Paper.CORAL],["coins","+%d 代幣",Paper.GOLD]]:
		var gained := int(gains.get(entry[0],0))
		if gained<=0: continue
		var text := str(entry[1])%[gained,Progress.normal_count()] if entry[0]=="normal" else str(entry[1])%gained
		if world_region == Programme.REGION and entry[0]=="normal":
			text = "+%d 終場拍貼  ·  %s" % [gained, Programme.number(Progress.photos)]
		var note := Paper.label(text,20,entry[2])
		note.name="CollectionGainNote"
		note.add_theme_color_override("font_shadow_color",Paper.ON_ACCENT)
		note.add_theme_constant_override("shadow_offset_y",2)
		note.position=banner.position+Vector2(banner.size.x+14.0,10.0+row*28.0)
		note.size=Vector2(320,28)
		hud.add_child(note)
		PaperMotion.pop(note,1.3)
		PaperMotion.rise_and_free(note,22.0)
		row+=1
	var homecoming := _homecoming_line()
	if homecoming.is_empty(): return
	_tell(homecoming)

## Where a sticker without a photo on screen starts: the middle of the view.
func _sticker_origin() -> Rect2:
	return Rect2(get_viewport().get_visible_rect().get_center()-Vector2(90,52),Vector2(180,104))

## The first result photo, as shown (its fitted picture rect), for the sticker.
func _result_photo_source() -> Dictionary:
	var photo := overlay.find_child("ResultPhoto0",true,false) as TextureRect
	if photo==null or photo.texture==null or not photo.is_visible_in_tree(): return {}
	var area := photo.get_global_rect()
	var picture := photo.texture.get_size()
	var fit := minf(area.size.x/maxf(picture.x,1.0),area.size.y/maxf(picture.y,1.0))
	return {"photo":photo.texture,"rect":Rect2(area.get_center()-picture*fit*0.5,picture*fit)}

func _back(parent: Node, caption := "") -> void:
	var button := Paper.button("",_close,modal_footer)
	InputPrompts.tell(button,Localization.text("button.back") if caption.is_empty() else caption)
	button.name="MenuBackButton"
	button.custom_minimum_size=Vector2(190,44)
	button.tooltip_text="回到上一個畫面"
	Collage.dress(button,"stamp",9)
	button.grab_focus()

func _refresh() -> void:
	if not is_instance_valid(ui): return
	if not changing_region and world_region!=Progress.current_region and not capture_mode and not OS.get_cmdline_user_args().has("--smoke-art"):
		changing_region=true
		world.blocked=true
		_replace_region.call_deferred(Progress.current_region)
		return
	Paper.set_font_style(str(Progress.settings.get("font_style", "rounded")))
	Paper.set_reduced_motion(bool(Progress.settings.get("reduced_motion",false)))
	CameraFlash.set_soft(bool(Progress.settings.get("soft_flash",false)))
	Paper.set_text_scale(float(Progress.settings.get("ui_scale",1.0)))
	if is_instance_valid(ui): ui.theme=Paper.theme()
	if is_instance_valid(world) and world.has_method("refresh_label_fonts"):
		world.refresh_label_fonts(Paper.font())
	if is_instance_valid(ui): ui.layout_direction=Control.LAYOUT_DIRECTION_RTL if Localization.is_rtl() else Control.LAYOUT_DIRECTION_LTR
	_adapt_hud()
	_adapt_open_menu()
	_refresh_collection_labels()
	var phase := TimeOfDay.phase_for_id(Progress.settings.get("time_phase",TimeOfDay.DEFAULT_PHASE))
	phase_label.text="%s %s"%[str(phase.get("label","中午")),str(phase.get("clock","12:00"))]
	_refresh_quest_line()
	audio.apply_settings(Progress.settings)
	if is_instance_valid(session) and session.has_method("refresh_audio_mix"): session.refresh_audio_mix()
	world.apply_settings(Progress.settings)
	_apply_time_phase()
	world.set_sticker_count(Progress.normal_count())
	_bring_people_back()
	world.update_collection(Progress.photos)
	_mark_daily_picks()
	if world.has_method("set_story_progress"):
		world.set_story_progress(_story_snapshot())
	if world.has_method("set_avatar_look"):
		world.set_avatar_look(Progress.appearance,Progress.equipped)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if Progress.settings.get("fullscreen",false) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name()!="headless" and not capture_mode:
		DisplayServer.window_set_mode(mode)

## The note under the portrait: this district's errand, else one under way
## elsewhere (its game may be on the meadow), else the group photographs once
## they are ready, else whatever NextStop suggests.
func _refresh_quest_line() -> void:
	_open_features()
	if is_instance_valid(patrols): patrols.quiet=not Progress.has_feature("fights")
	_going={}
	for region: String in [world_region]+Errands.regions():
		var errand_line := Errands.hud_line(region,Progress.errand_step(region))
		if errand_line.is_empty() or Progress.photos.has(Errands.photo_id(region)): continue
		_going={"id":"errand","point":str(Errands.step(region,Progress.errand_step(region)).point),"text":errand_line}
		break
	if _going.is_empty() and not Progress.photos.has(ClosingParty.ID) and ClosingParty.ready(Progress):
		_going={"id":"party","point":ClosingParty.POINT if world_region=="welcome" else "","text":"員工大合照 · 月影劇台" if world_region=="welcome" else "員工大合照 · 回迎賓大道"}
	if world_region == Programme.REGION and not Progress.photos.has(Finale.ID) and Finale.ready(Progress):
		_going={"id":"finale","point":Finale.POINT,"text":"名冊主機 · 舞台後的金星"}
	if _going.is_empty() and is_instance_valid(world) and Progress.intro_seen: _going=NextStop.pick(_stop_state())
	if not _walk_to.is_empty(): _going=_walk_to.duplicate()
	_write_note()

## The player asked the map for the way to a place: until it is reached, that is the next stop.
func _walk_from_map(point: String, words: String) -> void:
	_walk_to={"id":"walk","point":point,"text":words}
	_close()
	_refresh_quest_line()

## Whatever the last thing done has opened: kept, told once, and marked in the menu
## until it has been looked at. Every entrance asks Progress.has_feature by itself.
func _open_features() -> void:
	if not Progress.intro_seen or capture_mode: return
	if Unlocks.everything(Progress) and is_instance_valid(photo_park): photo_park.set_live(true)
	var opened := Progress.open_features()
	for row in opened:
		# What a sticker machine can do is said by the machine, where it is seen.
		if not str(row.news).is_empty() and not bool(row.get("tool",false)): _tell(str(row.news))
		# Without a word and without a key there is nothing to look at.
		if not row.has("button") and not bool(row.get("tool",false)): Progress.mark_feature_seen(str(row.id))
	if not opened.is_empty() and not Progress.save_progress(): push_warning("What has just opened could not be saved; it will be said again.")
	var shut := Unlocks.shut_points(Progress)
	if is_instance_valid(world) and world.shut_points.keys()!=shut.keys():
		world.shut_points=shut
		get_tree().call_group("wish_corners","refresh")
	_dress_hud()

## The numbers over the park appear with what they are for.
func _dress_hud() -> void:
	var with_film := Progress.has_feature("film")
	for id: String in ["parts","film"]:
		if stock_labels.has(id):
			stock_labels[id].visible=with_film
			stock_captions[id].visible=with_film
	InputPrompts.follow(ticket_button,func():
		var words := ("員工證  " if Progress.has_feature("ticket") else "園區地圖  ")+InputPrompts.cap("map")
		if ticket_button.text!=words: ticket_button.text=words)
	ticket_button.tooltip_text="" if Progress.has_feature("ticket") else "看你在哪裡、各區要幾張"

## A page of the menu has been opened: its mark has done its work.
func _look_at(id: String, show_page: Callable) -> void:
	if Progress.feature_is_new(id):
		Progress.mark_feature_seen(id)
		if not Progress.save_progress(): push_warning("The mark on '%s' could not be saved as seen." % id)
	show_page.call()

## The menu's entry for a feature, or [] while it is closed.
func _menu_entry(id: String, label: String, page: Callable, node_name: String, motif := "") -> Array:
	return [label,_look_at.bind(id,page),node_name,motif,id] if Progress.has_feature(id) else []

## Says why something does not open yet. False when it does.
func _still_shut(id: String) -> bool:
	if Progress.has_feature(id): return false
	var soon := str(Unlocks.row(id).get("soon",""))
	if not soon.is_empty(): _notice(soon)
	return true

## The key beside the clock: the staff card, and the map until there is one.
func _press_ticket() -> void:
	if Progress.has_feature("ticket"): _look_at("ticket",_show_ticket)
	else: _show_map()

func _stop_state() -> Dictionary:
	var state := _story_snapshot()
	var goals := {}
	for quest: String in state.steps:
		var steps: Array=story.quest_mission_data(quest).get("steps",[])
		if int(state.steps[quest])<steps.size(): goals[quest]=NextStop.goal_of(steps[int(state.steps[quest])])
	state.merge({
		"region":world_region, "goals":goals, "prints":Progress.prints.size(),
		"powered":Progress.has_feature("rides"),
		"rides":Progress.rides.keys().filter(Progress.ride_whole).size(),
		"fought":_met_patrol(),
		"registered":(state.heard as Array).has("ticket-six"), "errand":Progress.errand_step(world_region),
		"here":world.player.global_position, "place":_stop_position, "going":_last_point,
	})
	return state

## Where the note leads: NextStop's stop with its "position", INF while the place
## is not standing; {} when the note is empty. The map marks the same spot.
func next_stop() -> Dictionary:
	if _going.is_empty(): return {}
	var stop := _going.duplicate()
	stop["position"]=_stop_position(str(stop.point))
	return stop

func _stop_position(point: String) -> Vector3:
	if point==NextStop.PATROL: return patrols.lead(world.player.global_position) if is_instance_valid(patrols) else Vector3.INF
	if point.begins_with("gate:"): return IslandLayout.gate_point(point.trim_prefix("gate:"))
	var record: Dictionary=world._point_by_id(point)
	return record.position if not record.is_empty() else Vector3.INF

## Which way and how far in front of the words, rounded so they do not flicker.
func _write_note() -> void:
	_note_wait=NOTE_SECONDS
	var words := str(_going.get("text",""))
	_last_point=str(_going.get("point",""))
	if not words.is_empty() and is_instance_valid(world) and world.is_inside_tree():
		var at := _stop_position(_last_point)
		var here: Vector3=world.player.global_position
		var gap := Vector2(at.x-here.x,at.z-here.z).length()
		if str(_going.id)=="walk" and (not at.is_finite() or gap<=NOTE_NEAR):
			_walk_to={}
			_refresh_quest_line()
			return
		if at.is_finite() and gap>NOTE_NEAR: words="%s %d 公尺　%s" % [PostcardGuide.arrow(world,at),maxi(5,roundi(gap/5.0)*5),words]
	if quest_label.text==words and quest_label.visible!=words.is_empty(): return
	quest_label.text=words
	quest_label.visible=not words.is_empty()
	quest_label.size=quest_label.get_combined_minimum_size()

func _met_patrol() -> bool:
	return int(Progress.refit.fights)>0 or Progress.has_seen_lesson(MET_PATROL)

func _fight_over(_outcome: Dictionary) -> void:
	Progress.mark_lesson_seen(MET_PATROL)
	_refresh_quest_line()

## A running fight shows its own keys; its pause card and its result page are menus.
func _fighting() -> bool:
	return is_instance_valid(encounters) and is_instance_valid(encounters.fight) and not encounters.fight.paused and not is_instance_valid(encounters.results)

func _process(delta: float) -> void:
	if quitting or changing_region: return
	if modal_kind=="wardrobe" and wardrobe_panel!=null: wardrobe_panel.prepare_clothes()
	# Dialogue has its own key beside the words; everything else that covers the
	# park gets the line along the bottom.
	hint_line.menu=is_instance_valid(title_screen) or (modal_kind not in ["","dialogue"] and not _fighting()) or is_instance_valid(tutorial_panel)
	hint_line.can_go_back=modal_kind!="" or is_instance_valid(tutorial_panel)
	var book_open := modal_kind=="album" and is_instance_valid(album_book)
	hint_line.pages=album_book.pages>1 if book_open else _open_pager()!=null
	hint_line.shelves=book_open
	if cue_hold_left>0.0:
		cue_hold_left-=delta
		if cue_hold_left<=0.0: _end_cue_hold()
	if is_instance_valid(world) and _on_island(world_region):
		Progress.player_position=world.player.global_position
		audio.hear_from(world.attention_spot())
	if session!=null and not session.paused and rift_shot==null and session.game_id.begins_with("rift-") and DisplayServer.get_name()!="headless" and bool(session._driver_state.get("photo_ready",false)):
		rift_shot=Image.new()
		_grab_rift_shot.call_deferred(session.get_instance_id())
	# An arcade round takes its own four pictures (frame_taken).
	if session!=null and session.active_driver==null and not session.endless and DisplayServer.get_name()!="headless" and session.elapsed>=next_snapshot and not session.ended:
		next_snapshot=session.elapsed+0.9
		# Of any four in a row, one shows the whole place.
		photo_turn+=1
		_sample_photo.call_deferred(photo_turn%Progress.MAX_GAME_PHOTO_FRAMES!=0)
	if is_instance_valid(world) and modal_kind=="" and session==null and not world.nearest.is_empty():
		_errand_event("reach",str(world.nearest.get("id","")))
	_guide_newcomer(delta)
	if is_instance_valid(world) and modal_kind=="" and session==null:
		_tell_next()
		_note_wait-=delta
		if _note_wait<=0.0: _write_note()
		postcard_guide.update_nearby(world, world_region, delta)
		var has_context: bool = not world.nearest.is_empty() or world.is_riding()
		var context_appeared := has_context and not context_bar.visible
		context_bar.visible=has_context
		context_action.visible=has_context
		if has_context:
			var prompt := _context_prompt()
			if context_action.text!=prompt:
				context_action.text=prompt
				context_action.get_node("CollageArt").queue_redraw()
				context_action.tooltip_text = "按 F 可以跟他揮手" if not world.is_riding() and STORY_CHARACTER_BY_POINT.has(str(world.nearest.get("id", ""))) else ""
				_adapt_hud()
		if context_appeared:
			PaperMotion.fade_in(context_bar,0.12)
			context_action.get_node("CollageArt").fly_in(0.0)
	if modal_kind=="dialogue" and is_instance_valid(dialogue_label) and dialogue_label.visible_characters>=0 and cue_hold_left<=0.0:
		var previous_count := dialogue_label.visible_characters
		if reveal_hold>0.0: reveal_hold=maxf(0.0,reveal_hold-delta)
		else: reveal+=delta*34.0*float(Progress.settings.get("text_speed",1.0))
		dialogue_clock_msec+=int(round(delta*1000.0))
		var next_count := mini(int(reveal), dialogue_label.text.length())
		# Rest after punctuation inside the line (never after its last character).
		for char_index in range(previous_count, next_count):
			var pause := DialoguePanelScript.pause_after(dialogue_label.text.substr(char_index, 1))
			if pause>0.0 and char_index<dialogue_label.text.length()-1:
				next_count=char_index+1
				reveal=float(next_count)
				reveal_hold=pause/maxf(0.25,float(Progress.settings.get("text_speed",1.0)))
				break
		dialogue_label.visible_characters=next_count
		for char_index in range(previous_count, next_count):
			var current_speaker := str(dialogue[dialogue_index].get("speaker", "")) if dialogue_index < dialogue.size() else ""
			audio.play_dialogue_beep(current_speaker, dialogue_label.text.substr(char_index, 1), dialogue_clock_msec)

## Onboarding by doing: each line comes up the first time its action is possible
## and goes away once the player has done it (game/ui/coach.gd). Also fades out
## the parts of the HUD that only matter for a moment.
var _coach_from := Vector3.INF
var _coach_clock := 0.0
func _guide_newcomer(delta: float) -> void:
	var walking: bool = is_instance_valid(world) and modal_kind=="" and session==null and not is_instance_valid(title_screen) and not is_instance_valid(boat_stage)
	_place_left=maxf(0.0,_place_left-delta)
	if place_row.visible!=(_place_left>0.0):
		place_row.visible=_place_left>0.0
		_adapt_hud()
	_pointer_left=maxf(0.0,_pointer_left-delta)
	ticket_button.visible=_pointer_left>0.0 or ticket_button.has_focus()
	if not walking or not Progress.intro_seen: return
	var here: Vector3 = world.player.global_position
	if _coach_from==Vector3.INF: _coach_from=here
	coach.teach("move")
	if _coach_from.distance_to(here)>1.5: coach.done("move")
	if not coach.seen("move"): return
	_coach_clock+=delta
	if not world.nearest.is_empty(): coach.teach("interact")
	if not postcard_guide.active.is_empty(): coach.teach("photo")
	# The first trip round is all there is to learn until it is over.
	if FirstLoop.leading(first_loop_state()):
		if _coach_clock>2.0: coach.teach("skip")
		if Progress.normal_count()>0: coach.teach("map")
		return
	if _coach_clock>25.0: coach.teach("camera")
	if _coach_clock>40.0 or Progress.normal_count()>0: coach.teach("map")
	if _coach_clock>150.0: coach.teach("menu")

func _context_prompt() -> String:
	if world.is_riding(): return "E   下來走路"
	var id := str(world.nearest.get("id",""))
	if is_instance_valid(photo_park) and photo_park.handles(id): return "E   "+photo_park.prompt(id)
	var play_prompt: String=world.coastal_play.prompt(id) if is_instance_valid(world.coastal_play) else ""
	if is_instance_valid(world.coastal_play) and is_instance_valid(world.coastal_play.discoveries) and world.coastal_play.discoveries.controlling: return play_prompt
	if not play_prompt.is_empty(): return "E   "+play_prompt
	var errand_prompt := _errand_prompt(id)
	if not errand_prompt.is_empty(): return "E   "+errand_prompt
	if id.begins_with("game-"): return "E   玩"+str(_definition(id).get("name","這個遊戲"))
	var actor_prompts := {"guide":"和票票說話","quest-001":"和小角說話","quest-002":"和阿浪說話","arrival":"再聽一次報到那段","ride-tide":"搭乘貝殼輪"}
	return "E   "+str(actor_prompts.get(id,world.nearest.get("label","附近")))

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton: _pointer_left=3.0
	# Any key or click finishes a running celebration; the press still counts.
	if event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion: PaperMotion.skip()
	if quitting or changing_region or _transition_busy(): return
	if modal_kind=="camera":
		if photo_park.steer_camera(event): get_viewport().set_input_as_handled()
		return
	if modal_kind=="first_light":
		if is_instance_valid(first_light) and first_light.handle(event): get_viewport().set_input_as_handled()
		return
	if modal_kind=="machine":
		if is_instance_valid(photo_park.machine) and photo_park.machine.handle(event): get_viewport().set_input_as_handled()
		return
	if modal_kind in ["postcard", "party", "finale", FilmHost.MODAL]:
		return
	if is_instance_valid(album_memory) and modal_kind in ["dialogue", "visit_photo"] and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)):
		if modal_kind == "dialogue": _cancel_dialogue()
		else: _exit_region_story_photo()
		get_viewport().set_input_as_handled()
		return
	var photo_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R
	var photo_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X
	if (photo_key or photo_pad) and (_try_postcard() or _raise_camera()):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		if modal_kind == "time":
			_close()
		elif modal_kind == "" and not _still_shut("time"):
			_look_at("time",_show_time_panel)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P and modal_kind == "visit_photo":
		_take_region_story_photo()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M and modal_kind=="" and session==null:
		_press_ticket()
		get_viewport().set_input_as_handled()

## R anywhere on the walk: the player's own camera comes up.
func _raise_camera() -> bool:
	if modal_kind != "" or session != null or not is_instance_valid(photo_park) or is_instance_valid(title_screen) or is_instance_valid(boat_stage): return false
	if world.blocked or world.is_riding() or world.staging_photo() or not Progress.intro_seen: return false
	if is_instance_valid(world.field_games) and world.field_games.is_busy(): return false
	if is_instance_valid(world.coastal_play) and is_instance_valid(world.coastal_play.discoveries) and world.coastal_play.discoveries.controlling: return false
	if _still_shut("camera"): return true
	coach.done("camera")
	photo_park.raise_camera(world_region)
	return true

func show_camera(camera: Control) -> void:
	hud.hide()
	modal_kind="camera"
	world.blocked=true
	world.sync_activity_pause()
	hint_line.hide()
	ui.add_child(camera)

## A film has the whole screen; the park goes on behind it.
func show_film() -> void:
	hold_message()
	arrival_stamp.dismiss()
	hud.hide()
	modal_kind=FilmHost.MODAL
	world.blocked=true
	hint_line.hide()

func hide_film() -> void:
	modal_kind=""
	hint_line.show()
	world.blocked=session!=null
	hud.show()
	PaperMotion.fade_in(hud,0.14)
	audio.play_context(_island_audio_context())
	_sync_audio_environment()

func hide_camera() -> void:
	modal_kind=""
	hint_line.show()
	world.blocked=session!=null
	hud.show()
	PaperMotion.fade_in(hud,0.14)

## Give the whole screen to a sticker machine, and take it back.
func show_machine(machine: Control) -> void:
	overlay.hide()
	hud.hide()
	modal_kind="machine"
	world.blocked=true
	world.sync_activity_pause()
	hint_line.hide()
	ui.add_child(machine)

## What FirstLoop's rules read from the save.
func first_loop_state() -> Dictionary:
	return {"powered":Progress.has_feature("rides"),"cards":Progress.normal_count(),"photos":Progress.photos,"steps":Progress.quests}

## The first print has just been made: the player is shown what it did to the park.
## Without a free screen (`staged` false) the lights simply come on.
func show_first_light(staged := true) -> void:
	Progress.mark_lesson_seen(FirstLoop.DONE)
	if not Progress.save_progress(): push_warning("The first trip round could not be marked as seen; a print in the album still says so.")
	first_light=FirstLight.new()
	ui.add_child(first_light)
	var person: String=world.homecomers.expected() if is_instance_valid(world.get("homecomers")) else ""
	if not staged or not first_light.begin(world,person,bool(Progress.settings.get("reduced_motion",false)),audio.play_sfx):
		first_light.queue_free()
		first_light=null
		photo_park.set_live(true)
		return
	# One thing at a time: a message comes back afterwards, a district's name does not.
	hold_message()
	arrival_stamp.dismiss()
	films.clear_name()
	# The scene says who is back; the slip under the banner need not repeat it.
	if not person.is_empty(): _news.erase(str(Homecomers.person(person).name)+"回來了")
	modal_kind="first_light"
	world.blocked=true
	hud.hide()
	hint_line.hide()
	first_light.finished.connect(_first_light_over)

func _first_light_over() -> void:
	if is_instance_valid(first_light): first_light.queue_free()
	first_light=null
	if modal_kind!="first_light": return
	modal_kind=""
	photo_park.set_live(true)
	hint_line.show()
	world.blocked=session!=null
	hud.show()
	PaperMotion.fade_in(hud,0.14)
	_refresh_quest_line()

## Somebody who knows the game does not need to be walked round once more.
func _show_skip_guide() -> void:
	var body := _open("要跳過開頭的引導嗎？",_region_name(),"skip_guide")
	var words := Paper.label("跳過之後，園區的設施會直接通電，便條也不會再帶你走第一圈。照片、拍貼和道具都不會少。",22)
	words.name="SkipGuideWords"
	body.add_child(words)
	var skip := Paper.button("跳過引導",_skip_guide,modal_footer)
	skip.name="SkipGuideConfirm"
	Collage.dress(skip,"stamp",0).primary=true
	_back(body)

func _skip_guide() -> void:
	Progress.mark_lesson_seen(FirstLoop.DONE)
	if not Progress.save_progress(): _tell("剛剛的進度沒有存到。打開選單按「再存一次」就可以重試。",true)
	photo_park.set_live(true)
	_close()
	_refresh_quest_line()

func hide_machine(machine: Control) -> void:
	if is_instance_valid(machine): machine.queue_free()
	modal_kind=""
	hint_line.show()
	world.blocked=session!=null
	hud.show()
	PaperMotion.fade_in(hud,0.14)
	_refresh_quest_line()

func _unhandled_input(event: InputEvent) -> void:
	if quitting or changing_region or _transition_busy(): return
	if modal_kind in ["machine", "camera", "first_light"]: return
	if modal_kind in ["postcard", "party", "finale", FilmHost.MODAL]:
		return
	if is_instance_valid(title_screen) and modal_kind=="":
		var pad_back: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
		if pad_back or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			title_screen.back()
			get_viewport().set_input_as_handled()
		return
	var turn := PageKeys.page(event)
	if turn!=0 and _open_pager()!=null:
		_step_content_page(_pager,turn)
		get_viewport().set_input_as_handled()
		return
	var back_from_show: bool = modal_kind!="" and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	if event.is_action_pressed("pause") or back_from_show:
		if modal_kind=="" and world.is_riding(): world.end_ride()
		elif modal_kind=="" and session==null and is_instance_valid(world.field_games) and world.field_games.abort(): pass
		elif modal_kind=="" and session==null and is_instance_valid(world.coastal_play) and is_instance_valid(world.coastal_play.discoveries) and world.coastal_play.discoveries.end_control(): pass
		elif modal_kind=="dialogue": _cancel_dialogue()
		elif modal_kind=="visit_photo": _exit_region_story_photo()
		elif modal_kind!="": _close()
		elif session==null: _show_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		if modal_kind=="dialogue":
			_next_dialogue()
		elif modal_kind=="" and session==null:
			world.interact()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE and modal_kind=="dialogue":
		_next_dialogue()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and cue_pantomime and modal_kind=="dialogue":
		# A pantomime beat has no plaque to click: any click moves it on.
		_next_dialogue()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_C:
		if modal_kind=="" and session==null:
			if not _still_shut("wardrobe"): _look_at("wardrobe",_show_wardrobe)
		elif modal_kind=="wardrobe":
			_close()
		get_viewport().set_input_as_handled()

func _apply_time_phase() -> void:
	var phase_id := TimeOfDay.normalize(Progress.settings.get("time_phase", TimeOfDay.DEFAULT_PHASE))
	_sync_audio_environment()
	# A film has hours of its own and puts the player's back at the end.
	if is_instance_valid(films) and films.running(): return
	if world.has_method("set_time_of_day"):
		world.set_time_of_day(phase_id)
	else:
		world.set_night(phase_id == "night")
	if session != null and session.has_method("set_time_of_day"):
		session.set_time_of_day(phase_id)

func _sync_audio_environment() -> void:
	if not is_instance_valid(audio):
		return
	var area := _island_audio_context()
	var phase := TimeOfDay.normalize(Progress.settings.get("time_phase", TimeOfDay.DEFAULT_PHASE))
	audio.set_island_state(area, phase)

func _select_time_phase(phase_id: String) -> bool:
	if not Progress.set_time_phase(phase_id):
		return false
	_apply_time_phase()
	return true

func _collect_time_postcard(phase_id: String) -> String:
	if not _can_capture_time_postcard(phase_id, time_capture_token):
		return ""
	var token := time_capture_token
	var saved_paths: Dictionary = await _capture_time_postcard_frame(phase_id, token)
	var frame_path := str(saved_paths.get("thumbnail", ""))
	var original_path := str(saved_paths.get("original", ""))
	if frame_path.is_empty() or not _can_capture_time_postcard(phase_id, token):
		_remove_photo_paths([frame_path, original_path])
		return ""
	if not Progress.collect_time_postcard(phase_id, frame_path, original_path):
		_remove_photo_paths([frame_path, original_path])
		return ""
	return frame_path

func _can_capture_time_postcard(phase_id: String, token: int) -> bool:
	return token == time_capture_token and modal_kind == "time" and session == null and is_instance_valid(world) and str(world.nearest.get("id", "")) == "guide" and str(Progress.settings.get("time_phase", "")) == phase_id and TimeOfDay.phase_ids().has(phase_id) and not Progress.photos.has(TimeOfDay.postcard_id(phase_id))

func _capture_time_postcard_frame(phase_id: String, token: int) -> Dictionary:
	if not _can_capture_time_postcard(phase_id, token):
		return {}
	var overlay_was_visible := overlay.visible
	var hud_was_visible := hud.visible
	overlay.hide()
	hud.hide()
	hint_line.hide()
	await get_tree().process_frame
	if not _can_capture_time_postcard(phase_id, token):
		_restore_time_capture_ui(token, overlay_was_visible, hud_was_visible)
		return {}
	await RenderingServer.frame_post_draw
	if not _can_capture_time_postcard(phase_id, token):
		_restore_time_capture_ui(token, overlay_was_visible, hud_was_visible)
		return {}
	var viewport := get_viewport()
	var snapshot := viewport.get_texture().get_image() if is_instance_valid(viewport) else null
	_restore_time_capture_ui(token, overlay_was_visible, hud_was_visible)
	if snapshot == null or snapshot.is_empty() or not _can_capture_time_postcard(phase_id, token):
		return {}
	var original := _prepare_photo_original(snapshot)
	var thumbnail := _prepare_photo_thumbnail(original)
	var directory := _photo_directory()
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK and error != ERR_ALREADY_EXISTS:
		push_warning("Cannot create time postcard directory: " + directory)
		return {}
	var base_path := directory + "/" + TimeOfDay.postcard_id(phase_id)+"-"+Crypto.new().generate_random_bytes(16).hex_encode()
	var path := base_path + ".png"
	var original_path := base_path + "-original.png"
	if not _save_bounded_photo_image(thumbnail,path) or not _save_bounded_photo_image(original, original_path):
		_remove_photo_paths([path, original_path])
		push_warning("Cannot save time postcard image: " + path)
		return {}
	return {"thumbnail": path, "original": original_path}

func _restore_time_capture_ui(token: int, overlay_visible: bool, hud_visible: bool) -> void:
	# The camera and the sticker machine keep the whole screen to themselves.
	if modal_kind not in ["camera","machine"]: hint_line.show()
	if token != time_capture_token or modal_kind != "time":
		return
	overlay.visible = overlay_visible
	hud.visible = hud_visible

func _show_time_panel() -> void:
	if modal_kind != "" or not is_instance_valid(world):
		return
	var body := _open("切換時段", "四個時段都可以各拍一套照片", "time")
	time_panel = TimePanel.new()
	time_capture_token += 1
	var at_photo_station := session == null and str(world.nearest.get("id", "")) == "guide"
	var time_card := Paper.card(body,Paper.FRAME,8)
	time_card.size_flags_vertical=Control.SIZE_EXPAND_FILL
	(time_card.get_parent() as Control).size_flags_vertical=Control.SIZE_EXPAND_FILL
	time_panel.open(self, time_card, Progress.settings.get("time_phase", TimeOfDay.DEFAULT_PHASE), Progress.photos, at_photo_station, _select_time_phase, _collect_time_postcard)
	if session != null:
		session.process_mode = Node.PROCESS_MODE_DISABLED
		body.add_child(Paper.label("這一局先暫停，關掉這個畫面就可以繼續玩。", 18, Paper.TEAL))
	if is_instance_valid(time_panel.collect_button):
		time_panel.collect_button.reparent(modal_footer)
		time_panel.collect_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_back(body)
	else:
		_back(body)

func _open_tutorial(target_id: String, origin: String, assisted_mode: bool = false) -> void:
	if is_instance_valid(tutorial_panel):
		return
	tutorial_target=target_id
	tutorial_origin=origin
	tutorial_assist=assisted_mode
	if origin=="session" and session!=null and session.has_method("set_paused"):
		session.set_paused(true)
		world.set_process(false)
	tutorial_panel=TutorialPanelScript.new()
	tutorial_panel.name="TutorialPanel"
	tutorial_panel.over_round=origin=="session" and session!=null
	ui.add_child(tutorial_panel)
	PaperMotion.fade_in(tutorial_panel,0.14)
	tutorial_panel.close_requested.connect(_tutorial_close)
	tutorial_panel.start_requested.connect(_tutorial_start)
	tutorial_panel.skip_requested.connect(_tutorial_skip)
	tutorial_panel.practice_requested.connect(_tutorial_practice)
	_open_tutorial_lesson(target_id)

func _open_tutorial_lesson(target_id: String) -> void:
	if not is_instance_valid(tutorial_panel):
		return
	var opened: bool = await tutorial_panel.open_tutorial(target_id)
	if not opened:
		_notice("教學打不開，你先直接玩吧。")
		_finish_tutorial_panel()

func _finish_tutorial_panel() -> void:
	if is_instance_valid(tutorial_panel):
		tutorial_panel.dismiss()
		tutorial_panel.queue_free()
	tutorial_panel=null

func _tutorial_close() -> void:
	_finish_tutorial_panel()
	if tutorial_origin=="session" and session!=null and session.has_method("set_paused"):
		world.set_process(true)
		# Closing the lesson returns to the paused session HUD; the player chooses when to resume.
		session.set_paused(true)

func _tutorial_skip(_target_id: String) -> void:
	_tutorial_start(tutorial_target)

func _tutorial_start(_target_id: String) -> void:
	var target := tutorial_target
	var origin := tutorial_origin
	var assisted_mode := tutorial_assist
	_finish_tutorial_panel()
	if target=="park":
		if origin=="session" and session!=null:
			world.set_process(true)
			session.set_paused(false)
		return
	if origin=="session" and session!=null:
		world.set_process(true)
		session.set_paused(false)
		return
	if target.begins_with("game-"):
		if origin in ["first_entry", "game_info"] and not Progress.mark_game_tutorial_seen(target):
			_notice("教學的紀錄沒有存到，下次還會再出現一次。")
		_launch_game(target,assisted_mode,false)

func _tutorial_practice(_target_id: String) -> void:
	var target := tutorial_target
	var origin := tutorial_origin
	var assisted_mode := tutorial_assist
	_finish_tutorial_panel()
	if not target.begins_with("game-"):
		if origin=="session" and session!=null:
			world.set_process(true)
			session.set_paused(false)
		return
	if origin=="session" and session!=null:
		if session.has_method("set_practice_mode"):
			world.set_process(true)
			session.set_practice_mode(true)
		return
	_launch_game(target,assisted_mode,true)

func _show_pause() -> void:
	coach.done("menu")
	var body := _open("拍貼本",_region_name(),"pause")
	var columns := HBoxContainer.new()
	columns.name="PauseNavigation"
	columns.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(columns)
	columns.add_child(_pause_cover())
	var actions := VBoxContainer.new()
	actions.name="PauseActions"
	actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.size_flags_vertical=Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation",18)
	columns.add_child(actions)
	# Four places worth a whole line, then everything else as small keys.
	var board := GridContainer.new()
	board.name="PauseCardBoard"
	board.columns=1
	board.add_theme_constant_override("h_separation",16)
	board.add_theme_constant_override("v_separation",0)
	actions.add_child(board)
	for entry: Array in [
		["回去玩",_close,"PauseResumeButton"],
		["園區地圖",_show_map,"PauseMapButton"],
		_menu_entry("album","拍貼本",_show_album,"PauseAlbumButton"),
		_menu_entry("wardrobe","換衣服",_show_wardrobe,"PauseWardrobeButton"),
	]:
		if entry.is_empty(): continue
		var line := Paper.button(str(entry[0]),entry[1],board)
		line.name=str(entry[2])
		line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.theme_type_variation=&"TitleLabel"
		Collage.dress(line,"entry",board.get_child_count()-1).fresh=entry.size()>4 and Progress.feature_is_new(str(entry[4]))
	var stack := GridContainer.new()
	stack.name="PauseActionGrid"
	stack.columns=3
	stack.add_theme_constant_override("h_separation",10)
	stack.add_theme_constant_override("v_separation",8)
	actions.add_child(stack)
	for entry: Array in [
		_menu_entry("tasks","要做的事",_show_tasks,"PauseTasksButton","task"),
		_menu_entry("ticket","員工證",_show_ticket,"PauseTicketButton","ticket"),
		_menu_entry("achievements","成就",_show_achievements,"PauseAchievementsButton","star"),
		["怎麼操作",_show_controls,"PauseControlsButton","book"],
		_menu_entry("time","換時間",_show_time_panel,"PauseTimeButton","clock"),
		["設定",_show_settings,"PauseSettingsButton","gear"],
	]:
		if entry.is_empty(): continue
		var key := _pause_action(stack,str(entry[0]),entry[1],str(entry[2]),str(entry[3]))
		(key.get_node("CollageArt") as Collage.Item).fresh=entry.size()>4 and Progress.feature_is_new(str(entry[4]))
	if session==null and world_region=="welcome" and Progress.has_feature("replay"):
		_pause_action(stack,"重看開場",_show_boat_prologue,"PauseBoatPrologueButton","play")
	if session==null and FirstLoop.leading(first_loop_state()):
		_pause_action(stack,"跳過引導",_show_skip_guide,"PauseSkipGuideButton","play")
	if session!=null:
		_pause_action(stack,"這款怎麼玩",func(): _open_tutorial(session.game_id,"session",session.assisted),"PauseTutorialButton","book")
	var saved := Paper.label("上次沒有存到" if Progress.save_trouble else "自動存檔",16,Paper.CORAL if Progress.save_trouble else Paper.TEAL)
	saved.name="PauseSavedStatus"
	saved.size_flags_horizontal=Control.SIZE_SHRINK_END
	saved.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	saved.autowrap_mode=TextServer.AUTOWRAP_OFF
	modal_footer.add_child(saved)
	if Progress.save_trouble:
		var again := Paper.button("再存一次",_save_again,modal_footer)
		again.name="PauseSaveAgainButton"
	var leave := Paper.button("存檔後離開",_quit_game,modal_footer)
	leave.name="PauseQuitButton"
	leave.custom_minimum_size=Vector2(180,0)
	Collage.dress(leave,"stamp",9).danger=true
	(board.get_node("PauseResumeButton") as Button).grab_focus()

## The page opposite the menu: the newest sticker and where the player is.
func _pause_cover() -> AlbumCover:
	var cover := AlbumCover.new()
	var phase_data := TimeOfDay.phase_for_id(Progress.settings.get("time_phase",TimeOfDay.DEFAULT_PHASE))
	var in_theatre := world_region==Programme.REGION
	var counts := "終場 %s　小惡魔 %s" % [Programme.number(Progress.photos),Programme.number(Progress.photos,true)] if in_theatre else "拍貼 %d / 18　小惡魔 %d / 12" % [Progress.normal_count_for_zone(world_region),Progress.devil_count(world_region)]
	var last: Dictionary = Progress.prints[-1] if not Progress.prints.is_empty() else {}
	var picture: Texture2D = StickerMachine.thumbnail(str(last.frame)) if not last.is_empty() else null
	cover.fill(picture,str(last.title) if picture!=null else _region_name(),world_region,
		str(world.current_area if not world.current_area.is_empty() else area_label.text),
		"%s  %s" % [phase_data.get("label","中午"),phase_data.get("clock","12:00")],
		counts+"　代幣 %d" % Progress.coins,
		"" if picture!=null else "你還沒印過拍貼，去找一台拍貼機吧。")
	return cover

func _save_again() -> void:
	var stored := Progress.save_progress()
	(overlay.find_child("PauseSavedStatus",true,false) as Label).text="存好了" if stored else "還是沒有存到"
	(overlay.find_child("PauseSaveAgainButton",true,false) as Button).visible=not stored
	if stored: (overlay.find_child("PauseQuitButton",true,false) as Button).grab_focus()

## One small key under the pause menu's big lines.
func _pause_action(stack: GridContainer,label: String,callback: Callable,node_name: String,motif: String) -> Button:
	var button := Paper.button(label,callback,stack)
	button.name=node_name
	button.custom_minimum_size=Vector2(0,0)
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	Collage.dress(button,"tag",stack.get_child_count()-1,motif)
	return button

## The opening again, from the pause menu.
func _show_boat_prologue(first_run: bool = false) -> void:
	if session!=null or is_instance_valid(boat_stage) or quitting or changing_region or world_region!="welcome": return
	if modal_kind=="pause": _close()
	if not films.opening(_opening_seen if first_run else Callable()): _show_boat_lines(first_run)

## The boat trip in words, for a build whose opening cannot be shown.
func _show_boat_lines(first_run: bool) -> void:
	if session!=null or is_instance_valid(boat_stage) or quitting or changing_region or world_region!="welcome": return
	var lines: Array = story.prologue_lines()
	if lines.is_empty():
		if first_run: _show_arrival()
		else: _close()
		return
	var stage := BoatPrologueStage.new()
	world.add_child(stage)
	if not stage.configure(world,Progress.appearance,Progress.equipped,bool(Progress.settings.get("reduced_motion",false))):
		stage.queue_free()
		if first_run: _show_arrival()
		else: _close()
		return
	_start_dialogue(lines,_complete_boat_prologue,_complete_boat_prologue)
	boat_stage=stage
	boat_first_run=first_run
	_render_dialogue()

func _clear_boat_prologue() -> void:
	if is_instance_valid(boat_stage):
		boat_stage.finish()
		boat_stage.queue_free()
	boat_stage=null
	boat_first_run=false

func _complete_boat_prologue() -> void:
	if not is_instance_valid(boat_stage): return
	var continue_arrival := boat_first_run
	_clear_boat_prologue()
	Progress.mark_prologue_seen()
	if continue_arrival: _show_arrival()

func _show_arrival() -> void:
	_start_dialogue(story.intro_lines(),func(): Progress.intro_seen=true; Progress.save_progress(),func(): Progress.intro_seen=true; Progress.save_progress())

func _start_dialogue(lines: Array, done: Callable, cancelled: Callable = Callable(), skip_label := "", partner := "") -> void:
	_clear_boat_prologue()
	encounter.restore()
	if lines.is_empty():
		if done.is_valid(): done.call()
		return
	if is_instance_valid(audio):
		audio.set_dialogue_active(true)
	dialogue=lines.duplicate(true)
	dialogue_index=0
	dialogue_done=done
	dialogue_cancelled=cancelled
	dialogue_skip_label=skip_label
	if not is_instance_valid(dialogue_panel):
		dialogue_panel=DialoguePanelScript.new()
		dialogue_panel.advance_requested.connect(_next_dialogue)
		dialogue_panel.finished.connect(_dismiss_dialogue_button)
		dialogue_panel.tree_exiting.connect(_dialogue_panel_exiting.bind(dialogue_panel))
		ui.add_child(dialogue_panel)
		dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_dialogue_panel_resized()
		if not get_tree().root.size_changed.is_connected(_dialogue_panel_resized):
			get_tree().root.size_changed.connect(_dialogue_panel_resized)
		hint_line.keep_clear=dialogue_panel.find_child("DialoguePlaque",true,false)
	else:
		dialogue_panel.show()
		dialogue_panel.set_process_unhandled_key_input(true)
	overlay.hide()
	hud.hide()
	world.set_dialogue_hold(true)
	world.blocked=true
	if not partner.is_empty() and world_region == "welcome": encounter.arrange(world, partner)
	_residents_listen(dialogue.map(func(line: Dictionary) -> String: return str(line.get("speaker", ""))))
	_render_dialogue()

## Whoever is part of the conversation puts the work down until it ends.
func _residents_listen(names: Array) -> void:
	var place := region_world() if is_instance_valid(world) else null
	if is_instance_valid(place) and is_instance_valid(place.get("residents")): place.residents.listen(names)

func _render_dialogue() -> void:
	if dialogue_index>=dialogue.size():
		_finish_dialogue()
		return
	var line: Dictionary=dialogue[dialogue_index]
	if is_instance_valid(boat_stage):
		boat_stage.show_beat(dialogue_index,str(line.get("pose","idle")))
		dialogue_panel.cancel_button.text="直接下船"
		dialogue_panel.cancel_button.tooltip_text="不看了，直接下船去" if boat_first_run else "不看了，回原地"
	elif not dialogue_skip_label.is_empty():
		dialogue_panel.cancel_button.text=dialogue_skip_label
		dialogue_panel.cancel_button.tooltip_text="回到這張照片" if is_instance_valid(album_memory) and dialogue_skip_label in ["略過", "回到拍貼本"] else "跳過後面的對話"
	else:
		dialogue_panel.cancel_button.text="結束對話"
		dialogue_panel.cancel_button.tooltip_text=""
	var speaker := str(line.get("speaker", "旁白"))
	var dialogue_text := str(line.get("text", ""))
	if line.has("text_key"):
		var text_args: Dictionary = line.get("text_args", {})
		dialogue_text=Localization.text(str(line.text_key), text_args)
	var actor_id := str(line.get("actor",STAGE_ACTOR_BY_SPEAKER.get(speaker,RESIDENT_ACTOR+speaker)))
	dialogue_panel.reduced_motion=bool(Progress.settings.get("reduced_motion",false))
	dialogue_panel.show_line(speaker,dialogue_text,dialogue_index,dialogue_index==dialogue.size()-1,_dialogue_side(actor_id),_dialogue_mood(line))
	if line.has("speaker_key"):
		var speaker_args: Dictionary = line.get("speaker_args", {})
		dialogue_panel.speaker_label.text=Localization.text(str(line.speaker_key), speaker_args)
	dialogue_label=dialogue_panel.text_label
	call_deferred("_dialogue_panel_resized")
	reveal=0
	reveal_hold=0.0
	modal_kind="dialogue"
	_stage_line(line, speaker)

## Which side of the screen the note docks to: the side the speaker stands on
## relative to the walker; the walker answers from the other side. Empty when unknown.
var _last_dialogue_side := "left"
func _dialogue_side(actor_id: String) -> String:
	if actor_id=="player": return "left" if _last_dialogue_side=="right" else "right"
	var camera := get_viewport().get_camera_3d()
	# On the ferry 小角 only exists while he peeks, so a lookup must not summon him.
	var who: Node3D = null
	if not actor_id.is_empty() and not (actor_id=="imp" and is_instance_valid(boat_stage)): who=_stage_actor(actor_id)
	var me := _stage_actor("player")
	if camera==null or who==null or me==null: return ""
	var gap := camera.unproject_position(who.global_position).x-camera.unproject_position(me.global_position).x
	if absf(gap)<4.0: return ""
	_last_dialogue_side="left" if gap<0.0 else "right"
	return _last_dialogue_side

## The bust's expression for a line: an explicit "mood", else the staged action or emote.
const MOOD_BY_EMOTE := {"!":"interact","!?":"interact","?":"interact","sweat":"crack","♪":"greet","♥":"greet"}
static func _dialogue_mood(line: Dictionary) -> String:
	if line.has("mood"): return str(line.mood)
	var cue: Dictionary = line.get("cue",{}) if line.get("cue",{}) is Dictionary else {}
	if cue.has("action") and str(cue.get("action_on","")).is_empty(): return str(cue.action)
	return str(MOOD_BY_EMOTE.get(str(cue.get("emote","")) if str(cue.get("emote_on","")).is_empty() else "","idle"))

## Plays a line's staging cue; a hold or a pantomime beat keeps the subtitle back.
func _stage_line(line: Dictionary, speaker: String) -> void:
	cue_hold_left=0.0
	cue_pantomime=bool(line.get("pantomime",false))
	var cue: Dictionary = line.get("cue",{}) if line.get("cue",{}) is Dictionary else {}
	var close_role: String = encounter.role if dialogue_index == 0 else ""
	if close_role.is_empty() and cue.is_empty() and not cue_pantomime: return
	if not is_instance_valid(stage_cues) and is_instance_valid(world):
		stage_cues=StageCues.new()
		stage_cues.actor_lookup=_stage_actor
		stage_cues.react=_stage_react
		stage_cues.pose_lookup=func(role: String, action: String) -> Texture2D: return region_world().story_pose(role,action) if is_instance_valid(world) and region_world().has_method("story_pose") else null
		world.add_child(stage_cues)
		if not stage_cues.begin(get_viewport().get_camera_3d(),bool(Progress.settings.get("reduced_motion",false))):
			stage_cues.queue_free()
			stage_cues=null
	var hold: float = stage_cues.apply(cue,str(line.get("actor",STAGE_ACTOR_BY_SPEAKER.get(speaker,""))),close_role) if is_instance_valid(stage_cues) else 0.0
	cue_hold_left=maxf(hold,0.9) if cue_pantomime else hold
	# A hold keeps the plaque and its advance button (the text simply waits); only pantomime has no subtitle.
	if cue_pantomime: dialogue_panel.hide()

## Actor id to the node staging cues frame.
func _stage_actor(id: String, _action := "") -> Node3D:
	if not is_instance_valid(world): return null
	if is_instance_valid(boat_stage): return boat_stage.actor(id)
	if id=="player": return world.get("avatar") as Node3D
	if id=="thief": return thief.sprite if is_instance_valid(thief) and thief.visible else null
	var place := region_world()
	if id.begins_with(RESIDENT_ACTOR):
		return place.residents.figure_of(id.trim_prefix(RESIDENT_ACTOR)) if is_instance_valid(place) and is_instance_valid(place.get("residents")) else null
	if not is_instance_valid(place) or not place.has_method("story_actor"): return null
	return place.story_actor(id)

## True when the stage or live actor owns the pose, even during recovery.
func _stage_react(id: String, action: String) -> bool:
	if not is_instance_valid(world): return false
	if is_instance_valid(boat_stage): return boat_stage.actor(id,action)!=null
	var place := region_world()
	return is_instance_valid(place) and place.has_method("stage_story_npc") and place.stage_story_npc(id,action)

func _end_cue_hold() -> void:
	cue_hold_left=0.0
	if cue_pantomime:
		cue_pantomime=false
		dialogue_index+=1
		_render_dialogue()
	elif is_instance_valid(dialogue_panel):
		dialogue_panel.show()

func _end_stage() -> void:
	encounter.restore()
	cue_hold_left=0.0
	cue_pantomime=false
	if is_instance_valid(stage_cues):
		stage_cues.finish()
		# Out of the world at once, so nothing staged lingers until the frame ends.
		if stage_cues.get_parent()!=null: stage_cues.get_parent().remove_child(stage_cues)
		stage_cues.queue_free()
	stage_cues=null

func _next_dialogue() -> void:
	if cue_hold_left>0.0:
		_end_cue_hold()
		return
	if not is_instance_valid(dialogue_label): return
	if dialogue_label.visible_characters>=0 and dialogue_label.visible_characters<dialogue_label.text.length():
		reveal=dialogue_label.text.length()
		reveal_hold=0.0
		dialogue_panel.reveal_all()
	else:
		dialogue_index+=1
		_render_dialogue()

func _finish_dialogue(cancelled: bool = false) -> void:
	var callback := dialogue_done
	var cancel_callback := dialogue_cancelled
	dialogue_done=Callable()
	dialogue_cancelled=Callable()
	_end_stage()
	if is_instance_valid(dialogue_panel):
		dialogue_panel.set_process_unhandled_key_input(false)
		dialogue_panel.hide()
		dialogue_panel.queue_free()
	dialogue_panel=null
	dialogue_label=null
	dialogue_skip_label=""
	dialogue.clear()
	if is_instance_valid(audio):
		audio.set_dialogue_active(false)
	overlay.hide()
	modal_kind=""
	if is_instance_valid(world):
		world.set_dialogue_hold(false)
		_residents_listen([])
		world.blocked=session!=null
	if is_instance_valid(hud): hud.show()
	if cancelled:
		if cancel_callback.is_valid(): cancel_callback.call()
	elif callback.is_valid():
		callback.call()
	if modal_kind=="": _refresh_quest_line()

func _dismiss_dialogue_button() -> void:
	_finish_dialogue(dialogue_skip_label.is_empty())

func _cancel_dialogue() -> void:
	_finish_dialogue(true)

func _dialogue_panel_exiting(panel: Control) -> void:
	if dialogue_panel!=panel: return
	_clear_boat_prologue()
	_end_stage()
	if is_instance_valid(audio):
		audio.set_dialogue_active(false)
	dialogue_panel=null
	dialogue_label=null
	dialogue_done=Callable()
	dialogue_cancelled=Callable()
	dialogue_skip_label=""
	dialogue.clear()
	if modal_kind=="dialogue":
		modal_kind=""
		if is_instance_valid(world):
			world.set_dialogue_hold(false)
			_residents_listen([])
			world.blocked=session!=null
		if is_instance_valid(hud): hud.show()

func _dialogue_panel_resized() -> void:
	if not is_instance_valid(dialogue_panel): return
	var scale_factor := Paper.physical_scale(dialogue_panel)
	Paper.adapt_menu(dialogue_panel, scale_factor)
	if is_instance_valid(dialogue_label): dialogue_label.custom_minimum_size.y=72.0/scale_factor
	dialogue_panel.fit(get_viewport().get_visible_rect().size,scale_factor)

func _interact(id: String, title: String) -> void:
	if quitting or changing_region or session!=null or modal_kind!="": return
	coach.done("interact")
	audio.play_sfx("interact")
	var shut: Dictionary=world.shut_row(id)
	if not shut.is_empty():
		_notice(str(shut.get("soon","")))
		return
	if is_instance_valid(world.field_games) and world.field_games.activate(id):
		if id.begins_with("toy:"): _errand_event("toy",id)
		return
	if is_instance_valid(photo_park) and photo_park.handles(id):
		photo_park.activate(id)
		return
	if is_instance_valid(thief) and thief.activate(id):
		return
	if is_instance_valid(island_events) and island_events.activate(id):
		return
	if is_instance_valid(patrols) and patrols.activate(id):
		return
	if id=="region:welcome":
		_travel_to_region("welcome")
		return
	# A point belongs to the district that built it, wherever the walker's feet are.
	# Every district has its own free return point, so prefer the one the walker stands at.
	var record: Dictionary = world.nearest if str(world.nearest.get("id","")) == id else world._point_by_id(id)
	var act: Callable = record.get("act",Callable())
	if act.is_valid():
		var sound := str(record.get("sound",""))
		if not sound.is_empty(): audio.play_sfx(sound)
		_notice(str(act.call()))
		return
	if id.begins_with(SideJobs.PREFIX):
		_open_job(id)
		return
	var here := str(record.get("region","welcome")) if _on_island(world_region) else world_region
	var place := region_world(here)
	if RiftCatalog.SHOWS.has(here) and id == RiftCatalog.point_id(here):
		_open_rift(here, title)
		return
	if not id.is_empty() and id == RegionalVisit.point_id(here):
		if not _talk_errand(here): _start_region_story_visit(here)
		return
	if id.begins_with("game-") and here in ["circus","toy","garden","hotel","sky","cinema","theatre"] and Catalog.identity(id).get("zone","")==here:
		_show_game_info(id)
		return
	if here=="hotel":
		match id:
			"hotel:bell": _notice(district_talk.with_remark(id,place.ring_bell()))
			"hotel:corridor": _notice(district_talk.with_remark(id,place.rustle_pages()))
			"hotel:lost": _notice(district_talk.with_remark(id,place.browse_lost()))
			"hotel:dream": _notice(district_talk.with_remark(id,place.fluff_dream()))
		return
	if here=="sky":
		match id:
			"sky:wheel": _notice(district_talk.with_remark(id,place.push_wheel()))
			"sky:balloon": _notice(district_talk.with_remark(id,place.tug_balloon()))
			"sky:kites": _notice(district_talk.with_remark(id,place.fly_kites()))
			"sky:photo": _notice(district_talk.with_remark(id,place.take_photo()))
		return
	if here=="theatre":
		match id:
			"theatre:ticket": _notice(place.read_programme())
			"theatre:costumes": _notice(place.rummage_costumes())
			"theatre:pit": _notice(place.strike_up())
			"theatre:spotlight": _notice(place.take_spotlight())
			Finale.POINT: _open_bow()
		return
	if here=="cinema":
		match id:
			"cinema:carpet": _notice(district_talk.with_remark(id,place.walk_carpet()))
			"cinema:projector": _notice(district_talk.with_remark(id,place.change_reel()))
			"cinema:flats": _notice(district_talk.with_remark(id,place.topple_flat()))
			"cinema:crane": _notice(district_talk.with_remark(id,place.call_action()))
		return
	if here=="garden":
		match id:
			"garden:louvers": _notice(district_talk.with_remark(id,place.switch_louvers()))
			"garden:wetland": _start_dialogue(district_talk.scene(id),Callable())
			"garden:vine": _start_dialogue(district_talk.scene(id),Callable())
			"garden:buds": _start_dialogue(district_talk.scene(id),Callable())
		return
	if here=="toy":
		match id:
			"toy:blocks": _start_dialogue(district_talk.scene(id),Callable())
			"toy:switch": _notice(district_talk.with_remark(id,place.switch_tracks()))
			"toy:train": _notice(district_talk.with_remark(id,world.operate_train()))
			"toy:repair": _notice(district_talk.with_remark(id,place.reset_train()))
			"toy:tower": _notice(district_talk.with_remark(id,place.wind_tower()))
		return
	if here=="circus":
		match id:
			"circus:mirrors": _start_dialogue(district_talk.scene(id),Callable())
			"circus:auditorium": _start_dialogue(district_talk.scene(id),Callable())
			"circus:shadow": _notice(district_talk.with_remark(id,place.switch_projection()))
			"circus:mats": _start_dialogue(district_talk.scene(id),Callable())
		return
	if here=="nightmarket":
		if id.begins_with("game-") and Catalog.identity(id).get("zone", "") == here:
			_show_game_info(id)
		else:
			match id:
				"nightmarket:trade":
					place.cycle_market()
					_notice(district_talk.with_remark(id,"攤街" + world.market_status() + "。"))
				"nightmarket:shelter":
					_start_dialogue(district_talk.scene(id),Callable())
				"nightmarket:rooftop":
					_start_dialogue(district_talk.scene(id),Callable())
				"nightmarket:signs":
					_start_dialogue(district_talk.scene(id),Callable())
				"nightmarket:reset":
					place.reset_to_entry()
					_notice("回到夜市入口。")
		return
	if here=="candy":
		if id.begins_with("game-") and Catalog.identity(id).get("zone","")=="candy":
			_show_game_info(id)
		elif id=="candy:temperature":
			place.cycle_temperature()
			_notice(district_talk.with_remark(id,place.temperature_label()))
		elif id=="candy:reset":
			place.reset_to_entry()
			_notice("回到工廠入口。")
		elif id.begins_with("candy:info:"):
			_start_dialogue(district_talk.scene(id),Callable())
		return
	if here=="harbor":
		if id.begins_with("game-"):
			_show_game_info(id)
		elif id=="harbor:tide":
			place.set_tide(not place.is_high_tide())
			_notice(district_talk.with_remark(id,"現在漲潮，沙洲走不過去，要搭渡船。" if place.is_high_tide() else "現在退潮，沙洲可以走過去。"))
		elif id.begins_with("harbor:ferry:"):
			place.take_ferry(id)
		elif id.begins_with("harbor:info:"):
			_start_dialogue(district_talk.scene(id),Callable())
		return
	if is_instance_valid(world.coastal_play) and world.coastal_play.activate(id):
		return
	if id.begins_with("game-"):
		_show_game_info(id)
	elif id=="arrival":
		_start_dialogue(story.intro_lines(),func(): Progress.intro_seen=true; Progress.save_progress(),func(): Progress.intro_seen=true; Progress.save_progress())
	elif id=="guide":
		if Progress.photos.has("photo-welcome-story-1"):
			var lines := _character_conversation("ticket")
			var kept := _keep_conversation.bind(last_conversation_id)
			_start_dialogue(lines,kept,kept,"","ticket")
		else:
			_start_dialogue(story.main_lines(), _complete_first_guide_conversation,Callable(),"","ticket")
	elif id=="quest-001" or id=="quest-002":
		# What the character says follows the saved quest step; finished requests
		# only chat and celebrate, so revisiting never reopens or re-awards them.
		var finished_before := int(Progress.quests.get(id,0))>=3
		var actor_lines := _character_conversation(str(STORY_CHARACTER_BY_POINT[id]))
		_start_dialogue(actor_lines,func():
			_record_story_mission_event({"type":"interaction","id":id})
			if finished_before:
				var reaction: Array = STORY_CELEBRATION[id]
				world.react_story_npc(str(reaction[0]),str(reaction[1]))
			else:
				_show_quest(id)
		,func(): _record_story_mission_event({"type":"interaction","id":id}),"",str(STORY_CHARACTER_BY_POINT[id]))
	elif id=="ride-tide":
		if world.is_riding():
			world.end_ride()
		else:
			world.start_ride()
	elif id=="album": _show_album()
	elif id=="settings": _show_settings()
	elif id=="clock":
		world.set_night(not world.night)
		_notice("換成晚上了，清場之前記得回來。" if world.night else "換成白天了。")
	elif id.begins_with("coast:"):
		var discovery: Dictionary = world.coast_description(id)
		if not discovery.is_empty():
			var lines: Array = [{ "speaker":str(discovery.name), "text":str(discovery.text) }]
			lines.append_array(district_talk.scene(id))
			_start_dialogue(lines,Callable())
	elif id.begins_with("explore-"): _show_exploration(id)
	elif id==ClosingParty.POINT: _start_party()
	elif id.begins_with("gate:"):
		var data: Dictionary=world.park_data()
		for zone in data.zones:
			if zone.id==id.trim_prefix("gate:"):
				var body := _open(zone.name,"園區閘門","gate")
				body.add_child(Paper.label(zone.theme,25))
				if RegionRoutes.supports(zone.id):
					var threshold := RegionRoutes.threshold(zone.id)
					var remaining := maxi(threshold-Progress.normal_count(),0)
					body.add_child(Paper.label("要有 %d 張普通拍貼才能進去，拍貼不會被扣掉。\n你現在有 %d 張。\n%s" % [threshold,Progress.normal_count(),"張數夠了，可以去%s。"%zone.name if remaining==0 else "還差 %d 張。"%remaining],22))
					if remaining==0:
						var travel := Paper.button("前往"+str(zone.name),_travel_to_region.bind(str(zone.id)),body)
						travel.name=RegionRoutes.travel_button(zone.id)
						travel.tooltip_text="拍滿 %d 張就能去，來回都不用錢。" % threshold
				else:
					body.add_child(Paper.label("要有 %d 張普通拍貼才能進去。\n你現在有 %d 張。\n\n這一區還沒開放。"%[zone.threshold,Progress.normal_count()],22))
				_back(body)
				break

## The errand, once the greeting photo is kept: ask, nudge, or wrap up with a
## photo. False when the host should play the greeting instead.
func _talk_errand(region: String) -> bool:
	if not _errand_open(region):
		return false
	var step := Progress.errand_step(region)
	if step<0:
		_start_dialogue(Errands.intro(region),_accept_errand.bind(region),_accept_errand.bind(region),"略過")
	elif step<Errands.PHOTO_STEP:
		_start_dialogue(Errands.reminder(region,step),Callable())
	else:
		_start_dialogue(Errands.finale(region),_open_region_story_photo.bind(region,false,true),Callable(),"略過到合照")
	return true

## The host has an errand to give or finish here and now.
func _errand_open(region: String) -> bool:
	return Errands.has(region) and world_region==region and Progress.photos.has(RegionalVisit.photo_id(region)) and not Progress.photos.has(Errands.photo_id(region))

func _accept_errand(region: String) -> void:
	if Progress.advance_errand(region,-1):
		_notice("接到新工作：%s　%s" % [Errands.title(region),Errands.step(region,0).goal])
		_refresh_quest_line()

func _errand_prompt(id: String) -> String:
	if id!=RegionalVisit.point_id(world_region) or not _errand_open(world_region): return ""
	var step := Progress.errand_step(world_region)
	var host := RegionalVisit.host_name(world_region)
	return "%s有事找你" % host if step<0 else ("和%s合照" % host if step>=Errands.PHOTO_STEP else "和%s說話" % host)

## Evidence from the walk, an instant game or a toy; finishes the step it matches.
func _errand_event(kind: String, point: String) -> void:
	for region: String in Errands.regions():
		var step := Progress.errand_step(region)
		if Errands.matches(region,step,kind,point) and Progress.advance_errand(region,step):
			audio.play_sfx("small_win")
			_notice(Errands.progress_notice(region,step))
			_refresh_quest_line()
			return

func _pin_party() -> void:
	postcard_guide.pin({"region":"welcome", "anchor":ClosingParty.POINT, "spot":"月影劇台・相機"})
	_close()


func _start_party() -> void:
	if world_region != "welcome" or modal_kind != "" or session != null: return
	postcard_guide.clear_pin()
	if not ClosingParty.ready(Progress):
		var body := _open("公司通知", "打烊後", "party_invitation")
		var left := ClosingParty.missing(Progress)
		body.add_child(Paper.section_title("普通拍貼  %d / 60　　　十區報到  %d / 10" % [mini(60, Progress.normal_count()), 10 - left.size()]))
		body.add_child(Paper.label(ClosingParty.invitation(Progress), 21, Paper.TEAL))
		body.add_child(Paper.label("人數不夠，相機不會動。拍貼不會被扣掉。", 18))
		if not left.is_empty() and left[0] != "welcome" and Progress.normal_count() >= RegionRoutes.threshold(left[0]):
			Paper.button("前往" + RegionRoutes.title(left[0]), _travel_to_region.bind(left[0]), body)
		Paper.button("打開拍貼本", _show_album, body)
		_back(body)
		return
	var panel := ClosingPartyPanel.new()
	panel.outside.connect(_look_outside.bind(panel))
	_start_ensemble(panel, "party")


## The other end of the broadcast: the pier everybody arrives at.
func _look_outside(owner: EnsemblePanel) -> void:
	if not _owns_ensemble(owner): return
	if films.ending(FilmHost.Book.PIER, _show_credits.bind(ClosingParty.ID)): _dispose_ensemble()
	else: (owner as ClosingPartyPanel).stay()


func _open_bow() -> void:
	if world_region != Programme.REGION or modal_kind != "" or session != null: return
	if not Finale.ready(Progress):
		_practise_bow()
		return
	var body := _open("謝幕台", "名冊 312", "bow")
	var replay := Progress.photos.has(Finale.ID)
	body.add_child(Paper.section_title("名冊主機"))
	body.add_child(Paper.label("你可以換背景再走一次，第一張照片不會被蓋掉。" if replay else "金星下面有風扇的聲音。它剛剛叫了你的員工編號。", 21, Paper.TEAL))
	var button := Paper.button("再走一次" if replay else "跟主機對帳", _start_finale, body)
	button.name = "StartCurtainCall"
	button.tooltip_text = "先看紀錄，再拍最後一張"
	var practise := Paper.button("只練習鞠躬", _practise_bow, body)
	practise.name = "PractiseBow"
	practise.tooltip_text = "練習怎麼謝幕"
	_back(body)


func _practise_bow() -> void:
	if modal_kind == "bow": _close()
	if world_region != Programme.REGION or modal_kind != "": return
	var report: String = region_world().practise_bow()
	if not Finale.ready(Progress): report += " " + Finale.hint(Progress)
	_notice(report)


func _start_finale() -> void:
	if modal_kind != "bow" or world_region != Programme.REGION or not Finale.ready(Progress): return
	_close()
	_start_ensemble(FinalePanel.new(), "finale")


func _start_ensemble(panel: EnsemblePanel, kind: String) -> void:
	world.blocked = true
	world.sync_activity_pause()
	hud.hide()
	modal_kind = kind
	audio.set_dialogue_active(true)
	ensemble_panel = panel
	panel.setup(world, audio)
	panel.cancelled.connect(_close)
	panel.shutter.connect(_take_group_photo.bind(panel))
	panel.ended.connect(_end_ensemble.bind(panel))
	ui.add_child(panel)


## The last button of an ending leads to the stickers and the names.
func _end_ensemble(owner: EnsemblePanel) -> void:
	if not _owns_ensemble(owner): return
	var id: String = owner.story.ID
	_close()
	_show_credits(id)


func _show_credits(id: String) -> void:
	var after := _notice.bind(ClosingParty.NEXT) if id == ClosingParty.ID else Callable()
	if not films.credits(id, after) and after.is_valid(): after.call()


## Again, from the photograph in the album, and back to that page.
func _replay_credits(id: String) -> void:
	if modal_kind != "album" or not overlay.visible or not Progress.photos.has(id): return
	_discard_memory()
	_shelved_album = true
	overlay.hide()
	modal_kind = ""
	var region := Programme.REGION if id == Finale.ID else "welcome"
	if not films.credits(id, _restore_album.bind(region), "回到拍貼本"): _restore_album(region)


func _dispose_ensemble() -> void:
	if not is_instance_valid(ensemble_panel): return
	ensemble_panel.hide()
	ensemble_panel.queue_free()
	ensemble_panel = null
	audio.set_dialogue_active(false)


func _owns_ensemble(owner: EnsemblePanel) -> bool:
	return not quitting and not changing_region and is_instance_valid(owner) and owner == ensemble_panel \
			and ((modal_kind == "party" and owner is ClosingPartyPanel) or (modal_kind == "finale" and owner is FinalePanel))


func _take_group_photo(owner: EnsemblePanel) -> void:
	if not _owns_ensemble(owner) or not owner.busy or owner.story.beat != owner.story.Beat.SHUTTER: return
	var details: Dictionary = owner.story.details()
	var eligible := ClosingParty.validate(Progress, details) if owner is ClosingPartyPanel else Finale.validate(Progress, details)
	if not eligible:
		owner.finish(false)
		return
	_shutter()
	var id: String = owner.story.ID
	if Progress.photos.has(id):
		owner.finish(true)
		return
	if DisplayServer.get_name() == "headless":
		owner.finish(false)
		return
	await get_tree().process_frame
	if not _owns_ensemble(owner): return
	await RenderingServer.frame_post_draw
	if not _owns_ensemble(owner): return
	var picture := _read_stage_picture(owner.stage)
	owner.finish(picture != null and _save_region_story_photo(world_region, id, picture))


func _read_stage_picture(stage: Control) -> Image:
	var viewport := get_viewport()
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty() or not is_instance_valid(stage): return null
	var rect := stage.get_global_rect()
	var scale := Vector2(image.get_size()) / viewport.get_visible_rect().size
	var frame := Rect2i((rect.position * scale).round(), (rect.size * scale).round())
	if not Rect2i(Vector2i.ZERO, image.get_size()).encloses(frame) or not frame.has_area(): return null
	return image.get_region(frame)


func _pin_postcard(id: String) -> void:
	var stop := PostcardStops.lookup(id)
	if modal_kind not in ["album", "tasks"] or stop.is_empty():
		return
	postcard_guide.pin(stop)
	_close()
	if world_region != stop.region:
		_notice("先去%s，再跟著箭頭找%s。" % [RegionRoutes.title(stop.region), stop.spot])


func _try_postcard() -> bool:
	if quitting or changing_region or modal_kind != "" or session != null or _transition_busy():
		return false
	var stop := PostcardGuide.nearby(world, world_region)
	if stop.is_empty():
		return false
	coach.done("photo")
	var needed := RegionRoutes.threshold(world_region) - Progress.normal_count()
	if needed > 0:
		_notice("你還差 %d 張拍貼，才能在這裡合照。" % needed)
		return true
	_open_postcard(stop)
	return true


func _open_postcard(stop: Dictionary, replay := false) -> void:
	world.blocked = true
	world.sync_activity_pause()
	hud.hide()
	modal_kind = "postcard"
	postcard_panel = PostcardPanel.new()
	postcard_panel.setup(stop, world, audio, STAGE_ACTOR_BY_SPEAKER, replay)
	postcard_panel.cancelled.connect(_exit_postcard)
	postcard_panel.shutter.connect(_take_postcard)
	ui.add_child(postcard_panel)


func _dispose_postcard() -> void:
	if is_instance_valid(postcard_panel):
		postcard_panel.hide()
		postcard_panel.queue_free()
		postcard_panel = null


func _exit_postcard() -> void:
	if is_instance_valid(postcard_panel) and postcard_panel.replay:
		_dispose_postcard()
		_restore_album(world_region)
	else:
		_close()


func _owns_postcard(owner: PostcardPanel) -> bool:
	return not quitting and not changing_region and modal_kind == "postcard" and is_instance_valid(owner) and owner == postcard_panel


func _take_postcard() -> void:
	var owner := postcard_panel
	if not _owns_postcard(owner) or not owner.take.done():
		return
	var stop := owner.take.stop
	if owner.replay:
		_exit_postcard()
		return
	if stop.region != world_region or Progress.current_region != world_region or DisplayServer.get_name() == "headless":
		owner.retry()
		return
	_shutter()
	await get_tree().process_frame
	if not _owns_postcard(owner):
		return
	await RenderingServer.frame_post_draw
	if not _owns_postcard(owner):
		return
	var replay := Progress.photos.has(stop.id)
	if not replay:
		var picture := _read_stage_picture(owner.stage)
		if picture == null or not _save_region_story_photo(world_region, stop.id, picture):
			owner.retry()
			return
	elif stop.kind == "story" and not Progress.record_region_story_visit(world_region, "", ""):
		owner.retry()
		return
	var notice := RegionalVisit.saved_notice(world_region) if stop.kind == "story" else "「%s」收進拍貼本了。" % stop.title
	owner.show_print("重拍好了，第一張照片還在。" if replay else notice)
	_refresh_quest_line()


func _record_local_frame(region: String, id: String, thumbnail: String, original: String) -> bool:
	if id in [ClosingParty.ID, Finale.ID]:
		if not _owns_ensemble(ensemble_panel) or ensemble_panel.story.ID != id or world_region != region: return false
		var details: Dictionary = ensemble_panel.story.details()
		if id == Finale.ID: return Progress.record_finale_photo(details, thumbnail, original)
		return Progress.record_party_photo(details, thumbnail, original)
	if id == Errands.photo_id(region):
		return Progress.record_errand_photo(region, thumbnail, original)
	if id == RegionalVisit.photo_id(region):
		return Progress.record_region_story_visit(region, thumbnail, original)
	return Progress.record_postcard(id, thumbnail, original)

func _discard_memory() -> void:
	if is_instance_valid(album_memory): album_memory.dispose()
	album_memory = null
	_shelved_album = false


func _begin_album_memory(remote: bool) -> void:
	_discard_memory()
	_shelved_album = modal_kind == "album" and overlay.visible
	if not _shelved_album: return
	var viewer := overlay.get_node_or_null("PhotoViewer") as PhotoViewer
	# Keep the original book, focused card, page and viewer. Closing or
	# rebuilding it here would re-read the files and reset the user's page.
	if viewer != null:
		album_memory = AlbumMemory.new()
		ui.add_child(album_memory)
		album_memory.begin(viewer.photo_source(), remote, bool(Progress.settings.get("reduced_motion", false)))
	overlay.hide()
	modal_kind = ""


func _restore_album(region: String) -> void:
	if quitting or changing_region or session != null or not is_inside_tree():
		_discard_memory()
		return
	if not _shelved_album or not overlay.has_node("AdaptiveMenuCenter"):
		_show_album(region)
		return
	_shelved_album = false
	world.blocked = true
	world.sync_activity_pause()
	hud.hide()
	modal_kind = "album"
	overlay.show()
	var viewer := overlay.get_node_or_null("PhotoViewer") as PhotoViewer
	if viewer != null: viewer.refocus()
	if is_instance_valid(album_memory): album_memory.finish()


func _start_region_story_visit(region: String, from_album := false, errand := false) -> void:
	var welcome := from_album and region == "welcome" and not errand
	var photo_id := Errands.photo_id(region) if errand else RegionalVisit.photo_id(region)
	var lines := Errands.finale(region) if errand else RegionalVisit.lines(region)
	if welcome:
		photo_id = "photo-welcome-story-1"
		lines = story.main_lines()
	if photo_id.is_empty() or (from_album and not Progress.photos.has(photo_id)):
		return
	if modal_kind not in ["", "album"]:
		return
	var back_to_album := _restore_album.bind(region) if from_album else Callable()
	if from_album:
		_begin_album_memory(world_region != region)
	elif modal_kind == "album":
		_close()
	if world_region != region:
		# Keep remote dialogue over this card and never direct local actors.
		if from_album:
			_start_dialogue(_unstaged(lines), back_to_album, back_to_album, "略過")
		return
	if welcome:
		_start_dialogue(lines, back_to_album, back_to_album, "回到拍貼本")
		return
	if not from_album and Progress.normal_count() < RegionRoutes.threshold(region):
		_notice("要拍滿 %d 張，才能在這裡合照。" % RegionRoutes.threshold(region))
		return
	var stop := PostcardStops.lookup(photo_id)
	if not stop.is_empty():
		_open_postcard(stop, from_album)
		return
	_start_dialogue(lines, _open_region_story_photo.bind(region, from_album, errand), back_to_album, "略過到合照")

static func _unstaged(lines: Array) -> Array:
	var spoken: Array = []
	for line: Dictionary in lines:
		if bool(line.get("pantomime", false)): continue
		var copy := line.duplicate()
		copy.erase("cue")
		spoken.append(copy)
	return spoken

func _open_region_story_photo(region: String, from_album: bool, errand := false) -> void:
	if quitting or changing_region or session != null or modal_kind != "" or world_region != region:
		return
	if not region_world().has_method("begin_story_photo") or not region_world().begin_story_photo():
		if from_album:
			_restore_album(region)
		else:
			_notice("相機沒有打開，再去找%s講一次。" % RegionalVisit.host_name(region))
		return
	visit_photo_from_album = from_album
	visit_photo_errand = errand
	world.blocked = true
	world.sync_activity_pause()
	hud.hide()
	modal_kind = "visit_photo"
	visit_photo_panel = RegionalVisitPhotoPanel.new()
	visit_photo_panel.replay = from_album
	visit_photo_panel.photo_title = Errands.title(region) if errand else RegionalVisit.title(region)
	visit_photo_panel.shutter_requested.connect(_take_region_story_photo)
	visit_photo_panel.cancel_requested.connect(_exit_region_story_photo)
	ui.add_child(visit_photo_panel)
	if not errand: _plant_frame_clue(region)

## Something that does not belong to the greeting shot peeks in at the right edge
## of the viewfinder (a cape corner, a glove, a hat brim) and is in the photo.
func _plant_frame_clue(region: String) -> void:
	var kind := ScriptPages.clue_for(RegionalVisit.photo_id(region))
	var camera := get_viewport().get_camera_3d()
	var host: Node3D = region_world().story_actor(str(STAGE_ACTOR_BY_SPEAKER.get(RegionalVisit.host_name(region),""))) if region_world().has_method("story_actor") else null
	if kind.is_empty() or camera==null or host==null: return
	var finder := RegionalVisitPhotoPanel.viewfinder_rect(get_viewport().get_visible_rect().size)
	var depth := -camera.to_local(host.global_position).z
	var at := Vector2(finder.end.x-finder.size.x*0.035,finder.position.y+finder.size.y*0.6)
	var clue := Sprite3D.new()
	clue.name="FrameEdgeClue"
	clue.texture=ScriptPages.clue_texture(kind)
	clue.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	clue.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	clue.no_depth_test=true
	clue.render_priority=8
	clue.shaded=false
	# About a hand's height on screen, whatever the photo camera's zoom.
	clue.pixel_size=(camera.size if camera.projection==Camera3D.PROJECTION_ORTHOGONAL else 2.0*depth*tan(deg_to_rad(camera.fov*0.5)))*0.2/56.0
	world.add_child(clue)
	clue.global_position=camera.project_position(at,maxf(depth,0.5))
	frame_clue=clue

func _exit_region_story_photo() -> void:
	if visit_photo_from_album:
		_dispose_region_story_photo()
		_restore_album(world_region)
	else:
		_close()

func _dispose_region_story_photo() -> void:
	if not is_instance_valid(visit_photo_panel):
		return
	visit_photo_panel.hide()
	visit_photo_panel.queue_free()
	visit_photo_panel = null
	if is_instance_valid(frame_clue): frame_clue.queue_free()
	frame_clue = null
	visit_photo_from_album = false
	visit_photo_errand = false
	if is_instance_valid(world) and region_world().has_method("end_story_photo"):
		region_world().end_story_photo()

## Every photo of the story sounds and feels the same.
func _shutter() -> void:
	audio.play_sfx("shutter")
	Rumble.shake(&"shutter")

func _take_region_story_photo() -> void:
	if quitting or modal_kind != "visit_photo" or not is_instance_valid(visit_photo_panel) or not visit_photo_panel.visible:
		return
	if visit_photo_from_album:
		_shutter()
		_exit_region_story_photo()
		return
	var owner := visit_photo_panel
	if DisplayServer.get_name() == "headless":
		owner.show_retry()
		return
	var region := world_region
	var errand := visit_photo_errand
	var source_id := Errands.photo_id(region) if errand else RegionalVisit.photo_id(region)
	owner.set_busy(true)
	owner.hide()
	_shutter()
	await get_tree().process_frame
	if not _owns_story_photo(owner):
		return
	await RenderingServer.frame_post_draw
	if not _owns_story_photo(owner):
		return
	var image := get_viewport().get_texture().get_image()
	owner.show()
	if image == null or image.is_empty():
		owner.show_retry()
		return
	var replay := Progress.photos.has(source_id)
	if replay:
		if not (Progress.record_errand_photo(region, "", "") if errand else Progress.record_region_story_visit(region, "", "")):
			owner.show_retry()
			return
	else:
		var bounds := RegionalVisitPhotoPanel.viewfinder_rect(Vector2(image.get_size()))
		var framed := image.get_region(Rect2i(bounds))
		if not _save_region_story_photo(region, source_id, framed):
			owner.show_retry()
			return
	_exit_region_story_photo()
	_notice("重拍好了，第一張照片還在。" if replay else (Errands.saved_notice(region) if errand else RegionalVisit.saved_notice(region)))
	_refresh_quest_line()

func _owns_story_photo(owner: Control) -> bool:
	return not quitting and not changing_region and modal_kind == "visit_photo" and is_instance_valid(owner) and owner == visit_photo_panel

func _save_region_story_photo(region: String, source_id: String, image: Image) -> bool:
	var directory := _photo_directory()
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK and error != ERR_ALREADY_EXISTS:
		push_warning("Cannot create regional visit photo directory: " + directory)
		return false
	var prefix := directory.path_join(source_id + "-" + Crypto.new().generate_random_bytes(16).hex_encode())
	var thumbnail := prefix + ".png"
	var original := prefix + "-original.png"
	var prepared := _prepare_photo_original(image)
	if (_save_bounded_photo_image(prepared, original)
		and _save_bounded_photo_image(_prepare_photo_thumbnail(prepared), thumbnail)
		and _record_local_frame(region, source_id, thumbnail, original)):
		return true
	_remove_photo_paths([thumbnail, original])
	return false

func _complete_first_guide_conversation() -> void:
	if not Progress.grant_photo("photo-welcome-story-1"): return
	if is_instance_valid(world): world.react_story_npc("ticket", "interact")
	_notice("報到照收進拍貼本了。便條上會寫你接下來要去哪裡。")

func _character_conversation(character_id: String) -> Array:
	var conversation: Dictionary=story.conversation_for(character_id,_story_snapshot())
	last_conversation_id=str(conversation.get("id",""))
	_said_once=bool(conversation.get("once",false))
	return conversation.get("lines",[])

## Something said only once stays said, in the save.
func _keep_conversation(id: String) -> void:
	if not _said_once: return
	_said_once=false
	Progress.mark_lesson_seen(id)
	if not Progress.save_progress(): push_warning("The conversation '%s' could not be marked as heard; it will be said again." % id)
	_refresh_quest_line()

## Saved-progress view shared by conversations, signposts and quest results.
func _story_snapshot() -> Dictionary:
	var steps := {}
	for quest_id in ["quest-001","quest-002"]:
		steps[quest_id]=int(Progress.quests.get(quest_id,0))
	return {
		"story_photo":Progress.photos.has("photo-welcome-story-1"),
		"steps":steps,
		"photos":Progress.photos,
		"cards":Progress.normal_count(),
		"answer":Finale.kept_answer(Progress.photos),
		"heard":Progress.lessons_seen(),
		"time_phase":TimeOfDay.normalize(Progress.settings.get("time_phase",TimeOfDay.DEFAULT_PHASE)),
	}

func _definition(id: String) -> Dictionary:
	return Catalog.find(id)


func _show_game_info(id: String) -> void:
	_dispose_retake()
	var definition := _definition(id)
	if definition.is_empty():
		_notice("這攤現在沒有人顧，先去別攤吧。")
		return
	id=str(definition.id)
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	modal_body=null
	overlay.show()
	modal_kind="game_info"
	hud.hide()
	world.blocked=true
	world.set_process(true)
	audio.set_paused(false)
	var invitation := preload("res://game/ui/island_game_invite.gd").new()
	invitation.definition=definition
	invitation.start_requested=_request_game_start.bind(id,bool(Progress.settings.get("assist",false)))
	invitation.rules_requested=_show_game_rules.bind(id)
	invitation.close_requested=_close
	invitation.person=Homecomers.of_photo(str(Catalog.identity(id).get("photo_id","")))
	invitation.person_home=Progress.photos.has(str(Catalog.identity(id).get("photo_id","")))
	if _strip_open(id):
		invitation.strip_requested=_launch_strip.bind(id)
		invitation.strip_best=Progress.best_strip(id)
	overlay.add_child(invitation)
	PaperMotion.fade_in(invitation,0.14)

func _show_game_rules(id: String) -> void:
	var definition := _definition(id)
	if definition.is_empty():
		_notice("這攤現在沒有人顧，先去別攤吧。")
		return
	id=str(definition.id)
	var body := _open(str(definition.get("name",id)),RegionRoutes.title(Catalog.identity(id).get("zone","welcome"))+"  /  玩法與選項","game_rules")
	var entry_stamp := HBoxContainer.new()
	entry_stamp.add_theme_constant_override("separation",8)
	body.add_child(entry_stamp)
	entry_stamp.add_child(Paper.icon("ticket",23,Paper.CORAL))
	entry_stamp.add_child(Paper.label("再玩一次不用錢   ·   拍貼不會被扣掉",18,Paper.TEAL))
	var objective_card := Paper.card(body,Paper.FRAME,8)
	objective_card.name="GameRulesDetails"
	var notes := [
		{"kind":"goal","definition":definition},
		{"kind":"instructions","definition":definition},
		{"text":"小惡魔："+str(definition.get("devil_hint","條件要到現場才看得到。")),"color":Paper.TEAL},
		{"text":"玩到結束就有普通拍貼，輸贏都算。小惡魔照上面的條件，或直接補拍。","color":Paper.INK},
		{"text":"輔助：時間或判定會放寬，一樣拿得到普通拍貼。練習的時候不會記分。","color":Paper.TEAL},
	]
	if bool(definition.get("arcade",false)):
		notes[3].text = "拿到銅牌就會有普通拍貼。沒拿到牌就沒有，但是可以馬上再玩一次。"
		notes[4].text = "輔助：速度會變慢，判定會變寬。沒有開輔助拿到金牌，才會有小惡魔。"
	_content_pager(objective_card,"GameRulesExtraDetails",notes,_render_game_rules_page,1,entry_stamp)
	var row := HFlowContainer.new()
	row.name="GameRulesActions"
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	modal_footer.add_child(row)
	row.add_theme_constant_override("h_separation",8)
	row.add_theme_constant_override("v_separation",8)
	var retakes := HBoxContainer.new()
	retakes.name="GameRulesRetakes"
	row.add_child(retakes)
	var canonical: String=definition.id
	var identity := Catalog.identity(canonical)
	for devil in [false,true]:
		var photo_id: String=identity.devil_photo_id if devil else identity.photo_id
		if Progress.photos.has(photo_id): continue
		var attempted := Progress.has_attempted_game(canonical)
		var action := _request_retake if attempted else _practice_for_retake
		var button := Paper.button(("補拍" if attempted else "先練再補拍")+("小惡魔" if devil else "普通卡"),action.bind(canonical,devil),retakes)
		button.name="KioskRetakeDevil" if devil else "KioskRetakeOrdinary"
	Paper.button("圖解教學",func(): _open_tutorial(id,"game_info",bool(Progress.settings.get("assist",false))),row)
	Paper.button("練習操作",func(): _launch_game(id,bool(Progress.settings.get("assist",false)),true),row)
	var start := Paper.button("開始遊玩",func(): _request_game_start(id,bool(Progress.settings.get("assist",false))),row)
	Collage.dress(start,"stamp",1).primary=true
	Paper.button("輔助挑戰",func(): _request_game_start(id,true),row)
	_strip_button(id,row)
	_back(body)
	modal_footer.get_node("MenuBackButton").reparent(row)
	start.grab_focus()

func _render_game_rules_page(parent: VBoxContainer, entry: Dictionary, index: int) -> void:
	if entry.get("kind","")=="instructions":
		parent.add_child(Paper.section_title("操作方式",Paper.DEEP_TEAL))
		var how := Paper.label("",20)
		how.name="GameRulesHow"
		InputPrompts.follow(how,func(): how.text=InputPrompts.field(entry.definition,"instructions","照畫面上寫的按就可以了。"))
		parent.add_child(how)
	elif entry.get("kind","")=="goal":
		var definition: Dictionary=entry.definition
		parent.add_child(Paper.section_title("本局目標"))
		var aim := Paper.label("",22)
		InputPrompts.tell(aim,str(definition.get("goal","完成挑戰")))
		parent.add_child(aim)
	else:
		_render_rules_note(parent,entry,index-2)

func _request_game_start(id: String, assist: bool) -> void:
	# Arcade games teach with their opening countdown; the lesson stays optional.
	# The first twelve start at once as well and say one short line at a time.
	var fresh := not bool(_definition(id).get("arcade",false)) and not Progress.has_seen_tutorial(id)
	_launch_game(id,assist)
	if not fresh or session==null: return
	session.lead_in()
	if not Progress.mark_game_tutorial_seen(str(_definition(id).get("id",id))): session.show_launch_notice("這次的紀錄沒有存到，下次還會再教一次。")

## The open-ended run is there once a game has been passed. An arcade game gives its
## ordinary sticker only for that; the welcome games keep a note of it.
func _strip_open(id: String) -> bool:
	if not Progress.has_feature("strip"): return false
	var definition := _definition(id)
	if Session.can_go_on(str(definition.get("mode",""))): return Progress.has_passed(id)
	return bool(definition.get("arcade",false)) and Progress.photos.has(str(Catalog.identity(id).get("photo_id","")))

func _launch_strip(id: String) -> void:
	if not _strip_open(id): return
	_launch_game(id,false,false,true)

func _strip_button(id: String, parent: Node) -> void:
	if not _strip_open(id): return
	var best := Progress.best_strip(id)
	var button := Paper.button("不停拍" if best==0 else "不停拍（最多 %d 格）"%best,_launch_strip.bind(id),parent)
	button.name="StripRunButton"
	button.tooltip_text="沒有時間上限，會越來越快。三張底片用完就結束。"

## Whose picture this game takes: the one its sticker brings back. A game without
## one of its own is kept company by somebody who is back.
func _strip_person(id: String) -> String:
	var own := Homecomers.of_photo(str(Catalog.identity(id).get("photo_id","")))
	if not own.is_empty(): return own
	var back := []
	for photo: String in Progress.photos:
		var who := Homecomers.of_photo(photo)
		if not who.is_empty(): back.append(who)
	return back.pick_random() if not back.is_empty() else ""

func _launch_game(id: String, assist: bool, practice: bool = false, endless: bool = false) -> void:
	if quitting or changing_region: return
	var definition := _definition(id)
	if definition.is_empty():
		_notice("這攤現在打不開，先去別攤吧。")
		return
	id=str(definition.id)
	if not _can_access_game(id): return
	if session != null: return
	if not practice or retake_practice_target.get("id","") != id:
		retake_practice_target.clear()
	_dispose_retake()
	moment_photo={}
	photo_turn=0
	photo_frames.clear()
	photo_original_frames.clear()
	next_snapshot=1.0
	overlay.hide()
	modal_kind=""
	hud.hide()
	world.blocked=true
	world.hide()
	world.set_process(false)
	session=Session.new()
	session.avatar_source = world.avatar_renderer
	ui.add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session.theme=Paper.theme()
	session.finished.connect(_game_finished)
	session.cancelled.connect(_session_cancelled)
	if session.has_signal("funny_failed"): session.funny_failed.connect(_on_funny_failed)
	if not marathon.is_empty(): session.round_scale=ParkVariety.MARATHON_ROUND_SCALE
	session.endless=endless
	session.vary=Progress.has_attempted_game(id)
	session.strip_person=_strip_person(id)
	session.strip_home=not session.strip_person.is_empty() and Progress.photos.has(Homecomers.photo_of(session.strip_person))
	session.pace_changed.connect(audio.set_round_pace)
	session.frame_taken.connect(_on_frame_taken)
	session.moment.connect(_on_moment)
	if DisplayServer.get_name()!="headless":
		round_camera.aim(session)
		session.keeps_photos=true
		session.round_closed.connect(func() -> void: if not _strip_is_full(): _sample_photo(true))
	session.help_requested.connect(func(game_id: String): _open_tutorial(game_id,"session",assist))
	session.note_played.connect(audio.play_note)
	session.feedback.connect(audio.play_gameplay_feedback)
	session.pause_changed.connect(audio.set_paused)
	if session.has_method("set_time_of_day"):
		session.set_time_of_day(TimeOfDay.normalize(Progress.settings.get("time_phase", TimeOfDay.DEFAULT_PHASE)))
	session.start(id,assist)
	if session == null or session.game_id != id or session.ended:
		_cancel_game(false)
		_notice("剛剛沒有打開。你先走出去，再進來一次。")
		return
	if practice and session.has_method("set_practice_mode"):
		session.set_practice_mode(true)
	if not Progress.mark_game_attempted(id):
		if practice and retake_practice_target.get("id","") == id:
			_cancel_game(false)
			retake_practice_target.clear()
			_notice("紀錄沒有存到，所以還不能補拍。再練習一次吧。")
			return
		var message := "紀錄沒有存到。這一局可以繼續玩，補拍要等下次。"
		_notice(message)
		session.show_launch_notice(message)
	audio.play_context("game", id)
	audio.set_music_suppressed(session.has_method("owns_music") and session.owns_music())

## An other-space door: how many devil stickers are still missing and where,
## or the way in once all twelve of the district's are kept.
func _preview_album_rift(zone: String, page: int) -> void:
	if modal_kind != "album" or not RiftCatalog.SHOWS.has(zone): return
	_open_rift(zone, str(RiftCatalog.SHOWS[zone].place), page)


func _open_rift(zone: String, title: String, album_page := -1) -> void:
	if not RiftCatalog.SHOWS.has(zone) or session != null or changing_region or quitting: return
	rift_zone = zone
	_rift_album_page = album_page
	var body := _open(title.trim_prefix("查看"), "異空間", "rift")
	var enter := RiftPass.mount(body, RiftCatalog.SHOWS[zone], Progress, _launch_rift)
	_back(body, "返回  ·  Esc" if album_page >= 0 else "")
	if enter != null: enter.grab_focus()


func _launch_rift(zone: String, assisted := false) -> void:
	if quitting or changing_region or session!=null or not RiftCatalog.SHOWS.has(zone) or not Progress.rift_open(zone): return
	var rift: Dictionary = RiftCatalog.SHOWS[zone]
	rift_zone=zone
	_rift_album_page = -1
	rift_shot=null
	photo_frames.clear()
	photo_original_frames.clear()
	overlay.hide()
	modal_kind=""
	hud.hide()
	world.blocked=true
	world.hide()
	world.set_process(false)
	session=Session.new()
	session.avatar_source = world.avatar_renderer
	session.encounter=rift
	ui.add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session.theme=Paper.theme()
	session.finished.connect(_rift_finished)
	session.cancelled.connect(_session_cancelled)
	session.note_played.connect(audio.play_note)
	session.feedback.connect(audio.play_gameplay_feedback)
	session.pause_changed.connect(audio.set_paused)
	if session.has_method("set_time_of_day"):
		session.set_time_of_day(TimeOfDay.normalize(Progress.settings.get("time_phase", TimeOfDay.DEFAULT_PHASE)))
	session.start(str(rift.id),assisted)
	if session==null or session.game_id!=str(rift.id) or session.ended:
		_cancel_game(false)
		_notice(str(rift.place)+"現在打不開，等一下再試試看。")
		return
	audio.play_context("game",str(rift.music))

## A side job (SG-152): a short game outside the 128. Its slip, the round, and
## the pay go through here; the medals themselves are Progress.field_records.
func _open_job(id: String) -> void:
	var job := SideJobs.find(id)
	if job.is_empty() or session!=null or changing_region or quitting: return
	var body := _open(str(job.name),"打零工  /  "+str(job.where),"job")
	var start := JobBoard.mount(body,job,Progress,_launch_job)
	_back(body)
	start.grab_focus()


func _launch_job(id: String, assisted := false) -> void:
	var job := SideJobs.find(id)
	if quitting or changing_region or session!=null or job.is_empty(): return
	photo_frames.clear()
	photo_original_frames.clear()
	# Jobs leave no sticker, so nothing is photographed along the way.
	next_snapshot=INF
	overlay.hide()
	modal_kind=""
	hud.hide()
	world.blocked=true
	world.hide()
	world.set_process(false)
	session=Session.new()
	session.avatar_source=world.avatar_renderer
	session.encounter=job
	ui.add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session.theme=Paper.theme()
	session.finished.connect(_job_finished)
	session.cancelled.connect(_session_cancelled)
	session.note_played.connect(audio.play_note)
	session.feedback.connect(audio.play_gameplay_feedback)
	session.pause_changed.connect(audio.set_paused)
	if session.has_method("set_time_of_day"):
		session.set_time_of_day(TimeOfDay.normalize(Progress.settings.get("time_phase",TimeOfDay.DEFAULT_PHASE)))
	session.start(id,assisted)
	if session==null or session.game_id!=id or session.ended:
		_cancel_game(false)
		_notice("現在沒有缺人，你晚一點再來。")
		return
	audio.play_context("game",str(job.music))


func _job_finished(result: Dictionary) -> void:
	var id := str(result.get("game_id",""))
	var job := SideJobs.find(id)
	var summary: Dictionary = result.get("score_summary",{})
	var medal := ParkVariety.medal_of(result)
	var practice := bool(result.get("practice",false))
	var pay := {} if practice else SideJobs.settle(Progress,id,int(result.get("score",0)),medal)
	_cancel_game(false)
	audio.play_sfx("success" if medal>0 else "miss")
	var body := _open("%s  ·  %s"%[str(job.name),"收工" if medal>0 else "沒有成功"],"打零工  /  "+str(job.where),"job_result")
	var detail := VBoxContainer.new()
	detail.name="JobResult"
	body.add_child(detail)
	_render_arcade_result(detail,summary)
	var line := Paper.label(SideJobs.pay_line(pay),20,Paper.TEAL)
	line.name="JobPay"
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(line)
	Paper.button("再做一次",_launch_job.bind(id,bool(result.get("assisted",false))),modal_footer).name="JobAgain"
	_back(body)


func _grab_rift_shot(owner_id: int) -> void:
	if session == null or session.get_instance_id() != owner_id: return
	var shot := await round_camera.shoot(session)
	if session == null or session.get_instance_id() != owner_id: return
	if session.paused or not bool(session._driver_state.get("photo_ready", false)):
		rift_shot = null
		return
	rift_shot = shot


func _rift_finished(result: Dictionary) -> void:
	var zone := rift_zone
	var rift: Dictionary = RiftCatalog.SHOWS[zone]
	var practice := bool(result.get("practice",false))
	var cleared := bool(result.get("success",false)) and not practice
	var reward := {}
	if not practice:
		var paths := _save_rift_shot(zone,cleared) if rift_shot!=null and not rift_shot.is_empty() else {}
		reward=Progress.record_rift_result(zone,cleared,int(result.get("score",0)),ParkVariety.medal_of(result),str(paths.get("thumbnail","")),str(paths.get("original","")))
		if not bool(reward.get("kept",false)): _remove_photo_paths(paths.values())
	rift_shot=null
	photo_frames.clear()
	photo_original_frames.clear()
	_cancel_game(false)
	audio.play_sfx("success" if cleared else "miss")
	var body := _open(str(rift.won) if cleared else str(rift.lost),str(rift.name),"result")
	body.add_child(Paper.label("%s %d 分"%[str(result.get("score_summary",{}).get("label","得分")),int(result.get("score",0))],24))
	if practice:
		body.add_child(Paper.label("這次是練習，不會記分。",20))
	elif cleared and bool(reward.get("first",false)):
		body.add_child(Paper.label(str(rift.kept)+"代幣 +%d"%int(reward.get("coins",0)),20,Paper.TEAL))
	elif cleared:
		body.add_child(Paper.label(str(rift.again)+"代幣 +%d"%int(reward.get("coins",0)),20,Paper.TEAL))
	elif bool(reward.get("kept",false)):
		body.add_child(Paper.label(str(rift.fail_kept),20,Paper.CORAL))
	else:
		body.add_child(Paper.label(str(rift.retry),20))
	var again := Paper.button("再來一次",_launch_rift.bind(zone,bool(result.get("assisted",false))),modal_footer)
	again.name="RiftAgain"
	_back(body)

func _save_rift_shot(zone: String, cleared: bool) -> Dictionary:
	var original := _prepare_photo_original(rift_shot)
	var thumbnail := _prepare_photo_thumbnail(original)
	if thumbnail == null: return {}
	var directory := _photo_directory()
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK and error != ERR_ALREADY_EXISTS: return {}
	var base_path := directory + "/" + ProgressScript.rift_photo_id(zone, not cleared) + "-" + Crypto.new().generate_random_bytes(16).hex_encode()
	var paths := {"thumbnail": base_path + ".png", "original": base_path + "-original.png"}
	if not _save_bounded_photo_image(thumbnail, paths.thumbnail) or not _save_bounded_photo_image(original, paths.original):
		_remove_photo_paths(paths.values())
		return {}
	return paths

func _cancel_game(return_to_retake: bool = true) -> void:
	rift_shot = null
	if session!=null:
		if session.has_signal("pause_changed") and session.is_connected("pause_changed", audio.set_paused):
			session.disconnect("pause_changed", audio.set_paused)
		ui.remove_child(session)
		session.queue_free()
		session=null
	if round_camera!=null: round_camera.rest()
	audio.set_paused(false)
	_sync_audio_environment()
	audio.set_music_suppressed(false)
	audio.play_context(_island_audio_context())
	hud.show()
	world.blocked=false
	world.show()
	world.set_process(true)
	if return_to_retake and not retake_practice_target.is_empty():
		var target := retake_practice_target.duplicate()
		retake_practice_target.clear()
		_request_retake(str(target.id),bool(target.devil))

func _session_cancelled() -> void:
	if marathon.is_empty():
		_cancel_game()
		return
	marathon.clear()
	_cancel_game(false)
	_notice("你放棄連玩了，想玩的時候隨時可以再來。")

func _game_finished(result: Dictionary, saved_frames: Array[String] = [], saved_original_frames: Array[String] = [], story_notified: bool = false) -> void:
	if not marathon.is_empty():
		_marathon_round_finished(result)
		return
	var id := str(result.get("game_id",""))
	if result.has("strip"):
		_strip_finished(result)
		return
	var practice := bool(result.get("practice",false))
	var success := bool(result.get("success",false))
	var wanted := Homecomers.of_photo(str(Catalog.identity(id).get("photo_id","")))
	if not wanted.is_empty() and Progress.photos.has(Homecomers.photo_of(wanted)) and not story_notified: wanted=""
	var ordinary_eligible := bool(result.get("ordinary_eligible",success)) and not practice
	var reward_saved := false
	var photos_saved := true
	if ordinary_eligible and DisplayServer.get_name()!="headless" and (saved_frames.is_empty() or saved_frames.size()<photo_frames.size() or saved_original_frames.size()<photo_original_frames.size()):
		# The finishing picture was already taken when the round closed.
		saved_frames=_save_photo_frames(id)
		saved_original_frames=_save_photo_original_frames(id)
	if ordinary_eligible:
		reward_saved=Progress.complete_game(id,success and bool(result.get("devil",false)),bool(result.get("assisted",false)))
		if reward_saved and not saved_frames.is_empty():
			photos_saved=_sync_finished_photo_thumbnails(result,saved_frames,saved_original_frames)
			if DisplayServer.get_name()!="headless":
				photos_saved=photos_saved and saved_frames.size()==photo_frames.size() and saved_original_frames.size()==photo_original_frames.size()
		elif DisplayServer.get_name()!="headless":
			photos_saved=false
	celebrate_on_close=success and not practice and reward_saved
	if success and not practice and Session.can_go_on(str(_definition(id).get("mode",""))): Progress.record_field_result(Progress.pass_record(id),1,0)
	var daily_coins := 0
	if not practice and _daily_picks().has(id):
		daily_coins=int(Progress.record_daily_pick_medal(id,ParkVariety.medal_of(result),ParkVariety.today()).coins)
	if success and not practice and reward_saved and not story_notified:
		story_notified=true
		_record_story_mission_event({"type":"minigame_result","id":id,"success":true,"practice":false})
	_cancel_game(false)
	audio.play_sfx("success" if result.get("success",false) else "miss")
	var definition := _definition(id)
	var result_title := "練習結束" if practice else ("過關了，照片是你的" if result.get("success",false) else "沒過關，不過攤子還開著")
	var body := _open(result_title,"本局紀錄  /  "+str(definition.get("name",id)),"result")
	var arcade_result := bool(result.get("score_summary",{}).get("arcade",false))
	var play_kind := "輔助遊玩" if result.get("assisted",false) else "標準遊玩"
	# The pictures lead the page; the score and the notes stand beside them.
	var page := ResultPage.new()
	if not practice:
		var pictures: Array=[]
		if saved_frames.is_empty(): pictures.resize(4)
		else:
			for index in saved_frames.size(): pictures.append(_result_photo(index,saved_frames,saved_original_frames))
		page.paste(pictures)
		page.photo_chosen.connect(_enlarge_result_photo.bind(page,saved_frames,saved_original_frames))
	body.add_child(page)
	var detail := page.words
	if arcade_result:
		# An arcade result shows its one score on the medal card.
		var kind_tag := Paper.label("練習（不會記錄）" if practice else play_kind,17,Paper.TEAL)
		kind_tag.name="ResultPlayKind"
		kind_tag.autowrap_mode=TextServer.AUTOWRAP_OFF
		kind_tag.size_flags_horizontal=Control.SIZE_SHRINK_END
		kind_tag.size_flags_vertical=Control.SIZE_SHRINK_END
		(overlay.find_child("AdaptiveMenuHeader",true,false) as Control).add_child(kind_tag)
		page.score_text="%d 分"%int(result.score_summary.get("total",0))
		_render_arcade_result(detail,result.score_summary)
	else:
		var score_record := Paper.label("練習 %d 分（不會記錄）"%int(result.get("score",0)) if practice else "本次成績 %d   ·   %s"%[int(result.get("score",0)),play_kind],22)
		_add_with_medal(detail,score_record,result)
		# The record keeps its full text from the first frame (readers and checks
		# see the real score); it pops once instead of rolling (ART-76).
		PaperMotion.pop(score_record,1.12,0.32)
	if ordinary_eligible and reward_saved:
		detail.add_child(_result_tag("普通拍貼收進拍貼本了",false))
		if success and result.get("devil",false): detail.add_child(_result_tag("小惡魔拍貼收進拍貼本了",true))
	elif ordinary_eligible:
		detail.add_child(Paper.label("剛剛沒有存到。按「重試」再存一次。",20,Paper.CORAL))
	if not practice and not wanted.is_empty(): _render_homecomer(detail,wanted,result)
	if fresh_fail_sticker==id:
		var fail_note := Paper.label("糗照收進拍貼本了。去拍貼本的「失敗拍貼」可以重播。",18,Paper.CORAL)
		fail_note.name="FailStickerSaved"
		detail.add_child(fail_note)
	fresh_fail_sticker=""
	if daily_coins>0:
		var bonus := Paper.label("這是今日推薦的攤位，獎牌代幣加倍 +%d"%daily_coins,20,Paper.GOLD)
		bonus.name="DailyPickBonus"
		detail.add_child(bonus)
	elif practice:
		detail.add_child(Paper.label("練習的時候不會記分，也不會給照片。",20,Paper.DEEP_TEAL))
	elif not arcade_result:
		var comment := Paper.label(Catalog.verdict_of(id,ParkVariety.medal_of(result) if success else 0),22)
		comment.name="ResultVerdict"
		detail.add_child(comment)
	if ordinary_eligible and reward_saved and not photos_saved:
		detail.add_child(Paper.label("拍貼拿到了，可是照片沒有存到。按「重試」再存一次。",18,Paper.CORAL))
	if ordinary_eligible and (not reward_saved or not photos_saved):
		var retry := Paper.button("重試",_game_finished.bind(result,saved_frames,saved_original_frames,story_notified),modal_footer)
		retry.name="RetryGameSave"
	var qualification_text:=str(result.get("score_summary",{}).get("qualification_text",""))
	if not qualification_text.is_empty():
		var qualification:=Paper.label(qualification_text,17,Paper.TEAL)
		qualification.name="ResultQualification"
		qualification.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		qualification.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		detail.add_child(qualification)
	if not arcade_result:
		detail.add_child(Paper.section_title("得分明細"))
		var score_rows: Array=result.get("score_summary",{}).get("rows",[])
		var rows: Array=[]
		for score_row in score_rows:
			if score_row is Dictionary: rows.append(score_row)
		if rows.is_empty(): rows.append({"label":"分數寫在上面。","empty":true})
		_content_pager(detail,"ResultScorePages",rows,_render_score_row,1)
	var again := Paper.button("再練一次" if practice else "再玩一次",func(): _launch_game(id,bool(result.get("assisted",false)),practice),modal_footer)
	var again_art := Collage.dress(again,"stamp",0)
	again_art.primary=true
	again.grab_focus()
	if not practice:
		# Stamp and confetti by medal; without one, a shrug and a swinging stamp.
		var medal_node := overlay.find_child("*ResultMedal",true,false) as Control
		var tier := ParkVariety.medal_of(result) if success else 0
		if tier>0: CollageLife.celebrate(medal_node if medal_node!=null else overlay.find_child("AdaptiveMenuTitle",true,false) as Control,tier,medal_node)
		else: CollageLife.flop(overlay.find_child("CollageHeadline",true,false) as Control,again_art,medal_node)
	if practice and retake_practice_target.get("id","") == id:
		Paper.button("回去補拍那張",_request_retake.bind(id,bool(retake_practice_target.devil)),modal_footer).name="PracticeReturnRetake"
	if not practice:
		Paper.button("練習操作",func(): _launch_game(id,bool(result.get("assisted",false)),true),modal_footer)
		Paper.button("輔助重試",func(): _launch_game(id,true),modal_footer)
	if not practice: _strip_button(id,modal_footer)
	var next_key: Button=null
	if not saved_original_frames.is_empty() and photo_park!=null:
		var decorate := Paper.button("拿去拍貼機裝飾",_decorate_result.bind(id,saved_original_frames),modal_footer)
		decorate.name="ResultDecorate"
		if FirstLoop.leading(first_loop_state()) and success:
			# The next step of the first trip round is this one.
			decorate.text="把照片印成拍貼"
			modal_footer.move_child(decorate,0)
			again_art.primary=false
			Collage.dress(decorate,"stamp",0).primary=true
			next_key=decorate
	# One red key, the rest plain.
	for index in range(modal_footer.get_child_count()):
		var action := modal_footer.get_child(index) as Button
		if action!=null and not action.has_node("CollageArt"): Collage.dress(action,"stamp",index+1)
	_back(body)
	# The row of keys still ends at its first one, now that pictures can be reached too.
	(modal_footer.get_child(0) as Control).focus_neighbor_left=^"."
	if next_key!=null: next_key.grab_focus()

## A red label for each sticker that went into the album.
func _result_tag(text: String, devil: bool) -> Label:
	var tag := Paper.dymo(text,20,devil)
	tag.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tag.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return tag

## A picture of the round, large enough for the big print on the page. The small copy
## only stands in when the large one cannot be read.
func _result_photo(index: int, saved_frames: Array[String], saved_original_frames: Array[String], widest := 1280) -> Texture2D:
	var picture: Image=null
	if photo_original_frames.size()==saved_frames.size(): picture=photo_original_frames[index].duplicate()
	elif index<saved_original_frames.size() and FileAccess.file_exists(saved_original_frames[index]): picture=Image.load_from_file(saved_original_frames[index])
	if picture==null or picture.is_empty(): return _photo_texture(saved_frames[index])
	if widest>0 and picture.get_width()>widest: picture.resize(widest,maxi(1,roundi(float(widest)*picture.get_height()/picture.get_width())),Image.INTERPOLATE_BILINEAR)
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)

## Hold one of them up over the whole page, at the size it was taken.
func _enlarge_result_photo(index: int, page: ResultPage, saved_frames: Array[String], saved_original_frames: Array[String]) -> void:
	if overlay.has_node("ResultPhotoViewer"): return
	var viewer := PrintViewer.new()
	viewer.setup(index,saved_frames.size(),func(which: int): return _result_photo(which,saved_frames,saved_original_frames,0))
	viewer.put_down.connect(page.return_to)
	overlay.add_child(viewer)

## The one this game was about: back now, or how much is missing until their face is clear.
func _render_homecomer(parent: BoxContainer, who: String, result: Dictionary) -> void:
	var home := Progress.photos.has(Homecomers.photo_of(who))
	var card := HBoxContainer.new()
	card.name="ResultHomecomer"
	card.add_theme_constant_override("separation",12)
	card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(card)
	var face := TextureRect.new()
	face.texture=Homecomers.face(who)
	face.custom_minimum_size=Vector2(44,44)
	face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if not home: face.modulate=Color("#1b2228")
	card.add_child(face)
	var lines: Array=result.get("score_summary",{}).get("thresholds",[])
	var short := int(lines[0])-int(result.get("score",0)) if not lines.is_empty() else 0
	var words := "%s回來了，在攤位旁邊等你。"%str(Homecomers.person(who).name)
	if not home: words="再多拿 %d 分，就看得出來是誰了。"%short if short>0 else "照片還很糊，再拍一次看看。"
	var line := Paper.label(words,22,Paper.GOLD if home else Paper.TEAL)
	line.name="ResultHomecomerLine"
	line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card.add_child(line)
	if home: PaperMotion.pop(line,1.12,0.32)

## The film is used up: how many pictures came out, and what they were worth.
func _strip_finished(result: Dictionary) -> void:
	var id := str(result.game_id)
	var kept := int(result.strip.kept)
	var counted := not bool(result.get("practice",false)) and not bool(result.get("assisted",false))
	var record := {}
	var pictures := []
	if DisplayServer.get_name()!="headless":
		for image in photo_original_frames: pictures.append(RoundCamera.texture(image))
	if counted: record=Progress.record_field_result(Progress.strip_record(id),kept,int(result.strip.medal))
	_cancel_game(false)
	audio.play_sfx("success" if int(result.strip.medal)>0 else "miss")
	var body := _open("底片用完了","不停拍  /  "+str(_definition(id).get("name",id)),"result")
	var detail := VBoxContainer.new()
	detail.name="StripResult"
	body.add_child(detail)
	_render_arcade_result(detail,result.score_summary)
	var next := -1
	for goal: int in ArcadeDriver.STRIP_GOALS:
		if kept<goal and next<0: next=goal
	var words := "三個獎勵都拿到了。" if next<0 else "再拍成 %d 格，就有下一個獎勵。"%(next-kept)
	if not counted: words="有開輔助或練習的時候，不會留紀錄。"
	elif bool(record.get("new_best",false)): words="新紀錄！你一共拍成了 %d 格。"%kept+words
	var line := Paper.label(words,20,Paper.TEAL)
	line.name="StripResultLine"
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(line)
	if int(record.get("coins",0))>0: body.add_child(Paper.label("代幣 +%d"%int(record.coins),20,Paper.GOLD))
	if counted and not bool(record.get("saved",true)): body.add_child(Paper.label("這次的紀錄沒有存到，要等下次了。",18,Paper.CORAL))
	var again := Paper.button("再拍一條",_launch_strip.bind(id),modal_footer)
	Collage.dress(again,"stamp",0).primary=true
	again.name="StripAgain"
	again.grab_focus()
	if not pictures.is_empty() and photo_park!=null:
		while pictures.size()<4: pictures.append(pictures[-1])
		Paper.button("拿去拍貼機裝飾",func():
			_close()
			photo_park.open_shots(world_region,str(_definition(id).get("name",id)),"game:"+id,pictures.slice(-4)),modal_footer).name="ResultDecorate"
	Paper.button("回到一般玩法",func(): _launch_game(id,false),modal_footer)
	_back(body)

## An arcade round has taken all its pictures itself.
func _strip_is_full() -> bool:
	return session!=null and (session.active_driver!=null or session.endless) and photo_frames.size()>=Progress.MAX_GAME_PHOTO_FRAMES

## The four pictures of the round go into the sticker machine.
func _decorate_result(id: String, originals: Array[String]) -> void:
	var pictures := []
	for index in originals.size():
		var image: Image = Image.load_from_file(originals[index]) if FileAccess.file_exists(originals[index]) else null
		# The files do not know where the player stands, the pictures of this round do.
		if image!=null: pictures.append(RoundCamera.texture(image,photo_original_frames[index] if photo_original_frames.size()==originals.size() else null))
	if pictures.is_empty():
		_notice("這幾張照片打不開。")
		return
	while pictures.size()<4: pictures.append(pictures[-1])
	_close()
	photo_park.open_shots(world_region,str(_definition(id).get("name",id)),"game:"+id,pictures.slice(0,4))

func _sync_finished_photo_thumbnails(result: Dictionary, saved_frames: Array[String], saved_original_frames: Array[String] = []) -> bool:
	if not bool(result.get("ordinary_eligible",result.get("success",false))) or bool(result.get("practice",false)):
		return false
	return Progress.attach_game_photo_frames(str(result.get("game_id","")),saved_frames,bool(result.get("success",false)) and bool(result.get("devil",false)),saved_original_frames)

func _show_album(album_region := "", devil_page := -1) -> void:
	_rift_album_page = -1
	var body := _open("拍貼本","已經拍到的都在這裡","album")
	var book_script = load("res://game/ui/collection_book_panel.gd")
	var book = book_script.new()
	album_book=book
	book.setup(Progress,definitions,TimeOfDay.PHASES,Callable(self,"_photo_texture"),world_region if album_region.is_empty() else album_region, devil_page)
	book.rift_requested.connect(_preview_album_rift)
	var door: Button = book.add_rift_door(modal_footer)
	book.postcard_pinned.connect(_pin_postcard)
	book.story_replay_requested.connect(_start_region_story_visit.bind(true))
	book.errand_replay_requested.connect(_start_region_story_visit.bind(true,true))
	book.credits_requested.connect(_replay_credits)
	book.retake_requested.connect(_request_retake)
	book.decorate_requested.connect(_decorate_photo)
	book.practice_requested.connect(_practice_for_retake)
	book.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	book.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(book)
	_back(body)
	if devil_page >= 0 and door.visible: door.grab_focus()
	else: book.select_first()

## The picture of a won boss fight or a group photograph, from the album into the sticker machine.
func _decorate_photo(photo_id: String) -> void:
	var boss := BossPhotos.boss_of(photo_id)
	var paths: Array=Progress.photos.get(photo_id,{}).get("original_frames",[])
	var picture: Image=Image.load_from_file(str(paths[0])) if not paths.is_empty() and FileAccess.file_exists(str(paths[0])) else null
	var group: String = {ClosingParty.ID: "員工大合照", Finale.ID: "第 312 格"}.get(photo_id, "")
	if (boss.is_empty() and group.is_empty()) or picture==null or photo_park==null:
		_notice("這張照片打不開。")
		return
	_close()
	if not group.is_empty():
		var zone: String=Programme.REGION if photo_id==Finale.ID else "welcome"
		photo_park.open_shots(zone,group,"group:"+zone,GroupShots.of(picture,zone),GroupShots.NAMES)
		return
	photo_park.open_shots(BossPhotos.region_of(boss),BossPhotos.title(boss),"boss:"+boss,[ImageTexture.create_from_image(BossPhotos.sticker(picture,Progress.photos[photo_id].get("middle")))])

func _can_access_game(id: String) -> bool:
	var identity := Catalog.identity(id)
	if identity.is_empty(): return false
	var threshold := RegionRoutes.threshold(identity.zone)
	if Progress.normal_count() < threshold and Progress.current_region != identity.zone:
		_notice("要去%s還差 %d 張拍貼，先在迎賓大道多拍幾張吧。" % [RegionRoutes.title(identity.zone),threshold-Progress.normal_count()])
		return false
	return true

func _practice_for_retake(id: String, devil: bool) -> void:
	if session != null: return
	var definition := Catalog.find(id)
	if definition.is_empty() or definition.id != id or not _can_access_game(id): return
	retake_practice_target={"id":id,"devil":devil}
	_launch_game(id,bool(Progress.settings.get("assist",false)),true)

func _request_retake(id: String, devil: bool) -> void:
	if quitting or changing_region: return
	var definition := Catalog.find(id)
	if definition.is_empty() or definition.id != id or session != null or not _can_access_game(id): return
	var identity := Catalog.identity(id)
	var photo_id: String = identity.devil_photo_id if devil else identity.photo_id
	if Progress.photos.has(photo_id):
		_notice("這張你已經有了，原圖在拍貼本裡看得到。")
		return
	if not Progress.has_attempted_game(id):
		var body := _open("先練一次，才能補拍",str(definition.name),"retake_practice")
		body.add_child(Paper.label("先進去練習一下，隨時可以退出，回來之後就能補拍。",20))
		Paper.button("進入練習",_practice_for_retake.bind(id,devil),modal_footer).name="RetakePracticeStart"
		_back(body)
		return
	retake_practice_target.clear()
	_close()
	retake_target={"id":id,"devil":devil}
	retake_panel=RetakePanelScript.new()
	retake_panel.name="RetakePanel"
	retake_panel.setup(definition,devil,RetakeLessons.new().get_lesson(id))
	retake_panel.capture_requested.connect(_retake_capture.bind(retake_panel,retake_generation,id,devil))
	retake_panel.close_requested.connect(_close)
	modal_kind="retake"
	world.blocked=true
	hud.hide()
	ui.add_child(retake_panel)
	PaperMotion.page_turn(retake_panel)

func _dispose_retake() -> void:
	retake_generation+=1
	if is_instance_valid(retake_panel):
		retake_panel.hide()
		retake_panel.queue_free()
	retake_panel=null
	retake_target.clear()

func _retake_capture(image: Image, owner: Control, generation: int, id: String, devil: bool) -> void:
	if quitting or retake_saving or is_queued_for_deletion(): return
	if not is_instance_valid(owner) or owner != retake_panel or owner.is_queued_for_deletion() or not owner.is_inside_tree(): return
	if generation != retake_generation or modal_kind != "retake" or retake_target != {"id":id,"devil":devil}: return
	if image == null or image.is_empty() or image.get_size() != Vector2i(1280,720):
		owner.set_capture_result(false,"剛剛沒有拍完整，再按一次。")
		return
	retake_saving=true
	var identity := Catalog.identity(id)
	var photo_id: String = identity.devil_photo_id if devil else identity.photo_id
	var directory := _photo_directory()
	var error := DirAccess.make_dir_recursive_absolute(directory)
	var saved := false
	var owned: Array[String] = []
	if error == OK or error == ERR_ALREADY_EXISTS:
		var base := directory.path_join(photo_id+"-retake-"+Crypto.new().generate_random_bytes(16).hex_encode())
		var thumbnail := base+".png"
		var original := base+"-original.png"
		owned.assign([thumbnail,original])
		if _save_bounded_photo_image(_prepare_photo_thumbnail(image),thumbnail) and _save_bounded_photo_image(_prepare_photo_original(image),original):
			if owner == retake_panel and generation == retake_generation and modal_kind == "retake":
				saved=Progress.complete_retake(id,devil,[thumbnail],[original])
	if not saved:
		# Only paths generated by this capture are eligible for removal.
		for path in owned:
			var referenced := false
			for record in Progress.photos.values():
				if record is Dictionary and (path in record.get("frames",[]) or path in record.get("original_frames",[])): referenced=true
			if not referenced: _remove_photo_paths([path])
	retake_saving=false
	if is_instance_valid(owner) and owner == retake_panel and generation == retake_generation:
		owner.set_capture_result(saved,"收進拍貼本了。這張是補拍的，不算過關。" if saved else "剛剛沒有存到，再按一次快門。")

func _show_tasks() -> void:
	if world_region!="welcome":
		var harbor_body := _open(_region_name()+"的工作","目前接到的工作","tasks")
		if Errands.has(world_region):
			var errand_card := Paper.label(_errand_status(world_region),22)
			errand_card.name="ErrandStatus"
			harbor_body.add_child(errand_card)
		if world_region == Programme.REGION:
			harbor_body.add_child(Paper.label("主機有八道鎖。你可以到後台看節目單，或是先回地面把工作做完。", 22))
		else:
			var walk_there := Paper.label("", 19, Paper.TEAL)
			InputPrompts.tell(walk_there, "選一站，然後跟著箭頭走。到了之後按 R。")
			harbor_body.add_child(walk_there)
			for stop in PostcardStops.for_region(world_region):
				if stop.kind != "quest":
					continue
				var kept := Progress.photos.has(stop.id)
				var button := Paper.button("%s  ·  %s" % [stop.title, stop.spot], _pin_postcard.bind(stop.id), harbor_body)
				button.name = "Errand_" + str(stop.id)
				button.tooltip_text = "看照片" if kept else "帶我過去"
				if kept:
					button.text += "  已收藏"
		Paper.button("回迎賓大道",func(): _travel_to_region("welcome"),harbor_body)
		_back(harbor_body)
		return
	var body := _open("誰在找你","目前接到的工作","tasks")
	body.add_child(Paper.label("工作做到一半先離開也沒關係，進度會留著。",18,Paper.DEEP_TEAL))
	_content_pager(body,"TaskPages",["quest-001","quest-002"],_render_task_card,1)
	body.add_child(Paper.label("小角和阿浪都在迎賓大道的兩邊。",18,Paper.TEAL))
	_back(body)

func _errand_status(region: String) -> String:
	var host := RegionalVisit.host_name(region)
	var step := Progress.errand_step(region)
	if Progress.photos.has(Errands.photo_id(region)): return "%s · 已經完成了，合照在拍貼本裡。" % Errands.title(region)
	if not Progress.photos.has(RegionalVisit.photo_id(region)): return "先去找%s報到。%s還有事情沒跟你說。" % [host,host]
	if step<0: return "%s在躲人。你去找%s問清楚。" % [host,host]
	return "%s · 進度 %d / 3\n%s" % [Errands.title(region),step+1,Errands.step(region,step).goal]

## Where the walker should head for a region's errand, in island coordinates;
## INF when nothing is under way or the place is not built yet.
func _errand_target(region: String) -> Vector3:
	var point := str(Errands.step(region,Progress.errand_step(region)).get("point",""))
	if point.is_empty() or Progress.photos.has(Errands.photo_id(region)) or not is_instance_valid(world): return Vector3.INF
	for record: Dictionary in world.points:
		if str(record.get("id",""))==point: return record.position
	return Vector3.INF

func _render_task_card(parent: VBoxContainer, id: String, _index: int) -> void:
	var quest: Dictionary=story.quest_data(id)
	var step := int(Progress.quests.get(id,0))
	var card := Paper.card(parent,Paper.FRAME,6)
	card.name="Task_"+id
	card.add_child(Paper.section_title(str(quest.get("title",id))))
	card.add_child(Paper.label("%s  ·  進度 %d / 3"%["已完成" if step>=3 else "進行中" if step>0 else "尚未開始",step],18,Paper.DEEP_TEAL))
	Paper.button("%s工作"%["查看" if step>=3 else "繼續" if step>0 else "開始"],func(): _show_quest(id),card)

func _render_rules_note(parent: VBoxContainer, note: Dictionary, index: int) -> void:
	var label := Paper.label(str(note.text),18,note.color)
	label.name="RulesNote%d"%index
	parent.add_child(label)

func _daily_picks() -> Array[String]:
	return ParkVariety.daily_picks(ParkVariety.today(),ParkVariety.opened_games(Progress.normal_count()))

## The ribbons on stalls and maps come with the staff card that explains them.
func _picks_on_show() -> Array[String]:
	return _daily_picks() if Progress.has_feature("ticket") else [] as Array[String]

func _mark_daily_picks() -> void:
	if is_instance_valid(world) and world.has_method("mark_daily_picks"): world.mark_daily_picks(_picks_on_show())

func _daily_picks_line() -> Label:
	var names: Array[String]=[]
	for id in _daily_picks(): names.append(str(_definition(id).get("name",id)))
	var line := Paper.label("★ 今日推薦：%s　這三攤的代幣會加倍。"%"、".join(names),17,Paper.GOLD)
	line.name="DailyPicksLine"
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.tooltip_text="每種獎牌一天只會加倍一次。"
	line.mouse_filter=Control.MOUSE_FILTER_PASS
	return line

## Keep the first fail beat of each arcade game: a thumbnail of the gag and the
## picture state needed to replay it from the album.
func _on_funny_failed(game_id: String, state: Dictionary) -> void:
	if Progress.fail_stickers.has(game_id): return
	var frame := ""
	if DisplayServer.get_name()!="headless":
		var source := session
		await get_tree().create_timer(FAIL_CAPTURE_DELAY).timeout
		if not is_instance_valid(source) or source!=session or session.paused: return
		var gag: Image = await round_camera.shoot(source)
		if gag==null or source!=session or session.paused: return
		var thumbnail := _prepare_photo_thumbnail(_prepare_photo_original(gag))
		var directory := _photo_directory()
		DirAccess.make_dir_recursive_absolute(directory)
		var path := directory+"/fail-%s.png"%game_id
		if thumbnail!=null and _save_bounded_photo_image(thumbnail,path): frame=path
	if Progress.record_fail_sticker(game_id,frame,state): fresh_fail_sticker=game_id

func _start_marathon() -> void:
	if session!=null: return
	var opened := ParkVariety.opened_games(Progress.normal_count(),true)
	if opened.is_empty():
		_notice("你要先開一個有街機的區，才能玩連玩挑戰。")
		return
	var games := ParkVariety.marathon_games(opened,randi())
	marathon={"games":games,"index":0,"total":0,"scores":[],"medals":[],"lines":ParkVariety.marathon_lines(games)}
	_next_marathon_game()

func _next_marathon_game() -> void:
	if marathon.is_empty(): return
	var id: String=marathon.games[marathon.index]
	_launch_game(id,false)
	if session==null or session.game_id!=id: marathon.clear()

func _marathon_round_finished(result: Dictionary) -> void:
	marathon.total+=int(result.get("score",0))
	marathon.scores.append(int(result.get("score",0)))
	marathon.medals.append(ParkVariety.medal_of(result))
	marathon.index+=1
	_cancel_game(false)
	audio.play_sfx("success" if result.get("success",false) else "miss")
	if marathon.index>=marathon.games.size():
		_finish_marathon()
		return
	var count: int=marathon.games.size()
	var body := _open("連玩挑戰 %d / %d"%[marathon.index,count],"連續玩五款，每款時間減半","marathon")
	var total := Paper.label("目前總分 %d"%int(marathon.total),34,Paper.GOLD)
	total.name="MarathonRunningTotal"
	body.add_child(total)
	var lane := HBoxContainer.new()
	lane.name="MarathonLane"
	lane.add_theme_constant_override("separation",10)
	body.add_child(lane)
	for index in count:
		var stop := Paper.card(lane,Paper.FRAME,4)
		stop.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
		stop.get_parent().custom_minimum_size.y=132
		stop.alignment=BoxContainer.ALIGNMENT_CENTER
		var played: bool=index<marathon.scores.size()
		var upcoming: bool=index==marathon.index
		var badge := ArcadeMedal.new()
		badge.medal=int(marathon.medals[index]) if played else 0
		badge.custom_minimum_size=Vector2(42,52)
		badge.modulate.a=1.0 if played else 0.35
		stop.add_child(badge)
		var heading := Paper.label(("%d 分"%int(marathon.scores[index])) if played else ("下一款" if upcoming else "第 %d 款"%(index+1)),20,Paper.GOLD if played else (Paper.TEAL if upcoming else Paper.INK))
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		stop.add_child(heading)
		var game_name := Paper.label(str(_definition(str(marathon.games[index])).get("name","")) if played or upcoming else "？",15,Paper.INK)
		game_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		game_name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		stop.add_child(game_name)
	var goals := HBoxContainer.new()
	goals.name="MarathonGoals"
	goals.add_theme_constant_override("separation",6)
	body.add_child(goals)
	var reached := ParkVariety.marathon_medal(int(marathon.total),marathon.lines)
	for tier in 3:
		var goal := ArcadeMedal.new()
		goal.medal=tier+1
		goal.custom_minimum_size=Vector2(28,38)
		goal.modulate.a=1.0 if reached>tier else 0.45
		goals.add_child(goal)
		var line := Paper.label("%d"%int(marathon.lines[tier]),18,ArcadeMedal.SHADES[tier+1].darkened(0.25))
		line.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		line.autowrap_mode=TextServer.AUTOWRAP_OFF
		line.custom_minimum_size.x=72
		goals.add_child(line)
	if reached<3:
		var chase := Paper.label("再拿 %d 分就有%s"%[int(marathon.lines[reached])-int(marathon.total),ArcadeMedal.NAMES[reached+1]],18,Paper.TEAL)
		chase.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		chase.autowrap_mode=TextServer.AUTOWRAP_OFF
		goals.add_child(chase)
	var next := Paper.button("下一款",_next_marathon_game,modal_footer)
	next.name="MarathonNextGame"
	var give_up := Paper.button("放棄挑戰",_close,modal_footer)
	give_up.name="MenuBackButton"
	give_up.custom_minimum_size=Vector2(190,44)
	next.grab_focus()

func _finish_marathon() -> void:
	var total: int=marathon.total
	var lines: Array=marathon.lines
	var earned := ParkVariety.marathon_medal(total,lines)
	marathon.clear()
	var record := Progress.record_field_result(ParkVariety.MARATHON_RECORD,total,earned,ParkVariety.MARATHON_COIN_SCALE)
	var body := _open("連玩挑戰完成","五款總分","marathon_result")
	var detail := VBoxContainer.new()
	detail.name="MarathonResult"
	body.add_child(detail)
	_render_arcade_result(detail,{"medal":earned,"total":total,"verdict":["五攤都跑完了，可是口袋還是空的。","五攤都跑完了，賺的夠你吃一頓晚餐。","有兩攤的老闆叫你不要再來了。","現在五攤的老闆都認得你了。"][earned]})
	var best := Paper.label("最佳紀錄 %d 分%s　·　銅 %d　銀 %d　金 %d"%[int(record.best)," · 新紀錄！" if bool(record.new_best) else "",int(lines[0]),int(lines[1]),int(lines[2])],18,Paper.TEAL)
	best.name="MarathonBest"
	body.add_child(best)
	if int(record.coins)>0:
		var coins := Paper.label("首次獎牌 +%d 代幣"%int(record.coins),20,Paper.GOLD)
		coins.name="MarathonCoins"
		body.add_child(coins)
	elif not bool(record.saved):
		body.add_child(Paper.label("這次的紀錄沒有存到，要等下次了。",18,Paper.CORAL))
	Paper.button("再挑戰一次",_start_marathon,modal_footer).name="MarathonAgain"
	_back(body)

## Arcade games end on one score, one medal and one line; no breakdown.
func _render_arcade_result(parent: VBoxContainer, summary: Dictionary) -> void:
	var earned := clampi(int(summary.get("medal",0)),0,3)
	var card := HBoxContainer.new()
	card.name="ArcadeResultCard"
	card.add_theme_constant_override("separation",18)
	parent.add_child(card)
	var medal := ArcadeMedal.new()
	medal.name="ArcadeResultMedal"
	medal.medal=earned
	medal.custom_minimum_size=Vector2(112,172)
	card.add_child(medal)
	var words := VBoxContainer.new()
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	card.add_child(words)
	var rank := Paper.label(ArcadeMedal.NAMES[earned],26,Paper.INK if earned==0 else ArcadeMedal.SHADES[earned].darkened(0.25))
	rank.name="ArcadeResultRank"
	rank.theme_type_variation=&"TitleLabel"
	words.add_child(rank)
	var total := Paper.label("%d 分"%int(summary.get("total",0)),40,Paper.GOLD)
	total.name="ArcadeResultScore"
	total.theme_type_variation=&"NumeralLabel"
	words.add_child(total)
	total.custom_minimum_size.x=total.get_minimum_size().x
	PaperMotion.count_up(total,int(summary.get("total",0)),"%d 分",0.6)
	var verdict := Paper.label(str(summary.get("verdict","")),20)
	verdict.name="ArcadeResultVerdict"
	verdict.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	verdict.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(verdict)

## The welcome games keep their score breakdown; the medal stands beside the score.
func _add_with_medal(parent: VBoxContainer, score_record: Label, result: Dictionary) -> void:
	if not result.get("score_summary",{}).has("medal"):
		parent.add_child(score_record)
		return
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",14)
	parent.add_child(line)
	var medal := ArcadeMedal.new()
	medal.name="WelcomeResultMedal"
	medal.medal=ParkVariety.medal_of(result)
	medal.custom_minimum_size=Vector2(56,84)
	line.add_child(medal)
	var words := VBoxContainer.new()
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	var rank := Paper.label(ArcadeMedal.NAMES[medal.medal],24,Paper.INK if medal.medal==0 else ArcadeMedal.SHADES[medal.medal].darkened(0.25))
	rank.name="WelcomeResultRank"
	words.add_child(rank)
	words.add_child(score_record)

func _render_score_row(parent: VBoxContainer, row: Dictionary, index: int) -> void:
	var label := Paper.label(ResultPage.row_text(row),18)
	label.name="ResultScoreRow%d"%index
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label)

func _show_quest(id: String) -> void:
	var quest: Dictionary=story.quest_data(id)
	var step := int(Progress.quests.get(id,0))
	var quest_title := str(quest.get("title","")).strip_edges()
	if quest_title.is_empty(): quest_title="要做的事"
	var subtitle := "工作 · 完成" if step>=3 else "工作 · 第%d步 / 3"%(step+1)
	var body := _open(quest_title,subtitle,"quest")
	var mission: Dictionary=story.quest_mission_data(id)
	if step>=3:
		var outcome := str(mission.get("outcome","")).strip_edges()
		if not outcome.is_empty():
			body.add_child(Paper.label(outcome,22,Paper.DEEP_TEAL))
		body.add_child(Paper.label("這個工作完成了。照片在拍貼本裡，帳記在保人名下。",24))
		_back(body)
		return
	var steps: Array=mission.get("steps",[])
	if step < 0 or step >= steps.size():
		push_error("Story mission '%s' has no step at saved cursor %d." % [id, step])
		body.add_child(Paper.label("這個工作的進度讀不到，你先回園區吧。",20,Paper.CORAL))
		_back(body)
		return
	var data: Dictionary=steps[step]
	var prompt_card := Paper.card(body,Paper.FRAME,8)
	var step_title := str(data.get("title","")).strip_edges()
	if step_title.is_empty(): step_title="要做的事"
	prompt_card.add_child(Paper.section_title("第 %d 步  ·  %s"%[step+1,step_title]))
	prompt_card.add_child(Paper.label(str(data.get("goal","照上面寫的做就可以了。")),22))
	match str(data.get("kind","")):
		"photo": prompt_card.add_child(Paper.label("把指定的合照拍完，就會自動完成這一步。",18,Paper.TEAL))
		"observation": prompt_card.add_child(Paper.label("去看展示燈，或是把歡迎牆對準了再拍下來。",18,Paper.TEAL))
		"minigame_result": prompt_card.add_child(Paper.label("要正式過關才算，練習的不算。",18,Paper.TEAL))
		_:
			var talk := Paper.label("",18,Paper.TEAL)
			InputPrompts.tell(talk,"走到他旁邊，按 E 跟他說話。")
			prompt_card.add_child(talk)
	_back(body)

func _advance_quest(id: String, step: int, quest: Dictionary) -> void:
	Progress.advance_quest(id,step+1)
	if step+1==3:
		Progress.grant_photo(quest.get("photo_id","photo-welcome-quest-%d"%(1 if id=="quest-001" else 2)))
		audio.play_sfx("success")
	_show_quest(id)

func _record_story_mission_event(evidence: Dictionary) -> void:
	for quest_id in ["quest-001", "quest-002"]:
		var cursor := int(Progress.quests.get(quest_id, 0))
		var event := evidence.duplicate(true)
		for _attempt in range(3):
			var result: Dictionary = story.mission_event_result(quest_id, cursor, event)
			if not bool(result.get("accepted", false)):
				# Saved source photos are durable proof of earlier real actions/results.
				# Practice games never persist their source photo, so cannot satisfy this path.
				var stored_evidence := _stored_mission_evidence(quest_id, cursor)
				if stored_evidence.is_empty():
					break
				event = stored_evidence
				result = story.mission_event_result(quest_id, cursor, event)
				if not bool(result.get("accepted", false)):
					break
			Progress.advance_quest(quest_id, int(result.get("next_step", cursor)))
			cursor = int(result.get("next_step", cursor))
			if bool(result.get("complete", false)):
				var reward_id := str(result.get("reward_photo_id", ""))
				if not reward_id.is_empty() and not Progress.photos.has(reward_id):
					Progress.grant_photo(reward_id)
				audio.play_sfx("success")
				_announce_story_outcome(quest_id)
				break
			event = _stored_mission_evidence(quest_id, cursor)
			if event.is_empty():
				break

func _announce_story_outcome(quest_id: String) -> void:
	var outcome := str(story.quest_mission_data(quest_id).get("outcome","")).strip_edges()
	if outcome.is_empty(): return
	_tell(outcome)

func _stored_mission_evidence(quest_id: String, cursor: int) -> Dictionary:
	var mission: Dictionary = story.quest_mission_data(quest_id)
	var steps: Array = mission.get("steps", [])
	if cursor < 0 or cursor >= steps.size():
		return {}
	var step: Dictionary = steps[cursor]
	var kind := str(step.get("kind", ""))
	var target_id := str(step.get("target_id", ""))
	if kind == "photo" and Progress.photos.has(target_id):
		return {"type":"photo_collected", "id":target_id}
	if kind == "observation":
		var proof_id := str(step.get("proof_photo_id", ""))
		if not proof_id.is_empty() and Progress.photos.has(proof_id):
			return {"type":"photo_collected", "id":proof_id}
	if kind == "minigame_result":
		var game_number := int(target_id.trim_prefix("game-"))
		var source_id := "photo-welcome-game-%d" % game_number
		if Progress.photos.has(source_id):
			return {"type":"minigame_result", "id":target_id, "success":true, "practice":false}
	return {}

func _show_exploration(id: String) -> void:
	var index := int(id.trim_prefix("explore-"))
	var titles := ["花壇裡的眼睛","歡迎牌的影子","保人合照"]
	var prompts := ["花壇的感應器一直跟著你轉，它在等你擺表情。","影子歪到框外面去了。轉一下燈座，看箭頭指哪裡。","長椅上空了一個位子。借用架上有小角的立牌，弄壞要賠兩千。"]
	var choices := [["假笑，等它眨眼","翻白眼，等它眨眼"],["向左轉  ·  對準空框","向右轉  ·  看看影子"],["借一個小角立牌","幫立牌戴帽子"]]
	var body := _open(titles[index-1],"自由探索","explore")
	var zones := HBoxContainer.new()
	zones.name="ExplorationZones"
	zones.size_flags_vertical=Control.SIZE_EXPAND_FILL
	zones.add_theme_constant_override("separation",18)
	body.add_child(zones)
	var controls := VBoxContainer.new()
	controls.name="ExplorationControls"
	controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.size_flags_stretch_ratio=0.85
	controls.add_theme_constant_override("separation",8)
	controls.add_child(Paper.label(prompts[index-1],20))
	var stage := PhotoStage.new()
	stage.kind=["flower","shadow","bench"][index-1]
	stage.reduced_motion=bool(Progress.settings.get("reduced_motion",false))
	stage.name="ExplorationPhotoStage"
	stage.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical=Control.SIZE_EXPAND_FILL
	zones.add_child(stage)
	zones.add_child(controls)
	if index==2:
		stage.offset=-90
		var slider := HSlider.new()
		slider.min_value=-120
		slider.max_value=120
		slider.value=-90
		slider.step=1
		slider.value_changed.connect(func(value: float): stage.offset=value)
		slider.name="ExplorationLightSlider"
		slider.custom_minimum_size.y=44
		controls.add_child(slider)
	else:
		for i in range(choices[index-1].size()):
			var choice_index := i
			Paper.button(choices[index-1][i],func():
				if index==1: stage.flower_face=choice_index+1
				else: stage.borrowed=true; stage.pose=choice_index
			,controls)
	Paper.button("按下快門",func():
		if index==1 and stage.flower_face==0:
			_notice("你要先擺個表情，它一直在看你。")
			return
		if index==2 and absf(stage.offset)>15:
			_notice("影子還沒有進到框裡，再轉一下。")
			return
		if index==3 and not stage.borrowed:
			_notice("先去借用架拿小角的立牌過來。")
			return
		if world.has_method("play_action"): world.play_action("photo")
		var photo_id := "photo-welcome-explore-%d" % index
		Progress.grant_photo(photo_id,{"pose":stage.pose})
		_record_story_mission_event({"type":"photo_collected","id":photo_id})
		audio.play_sfx("success")
		_close()
		_notice("這張收進拍貼本了："+titles[index-1])
	,controls)
	_back(body)

func _show_achievements() -> void:
	var body := _open("成就",_region_name(),"achievements")
	var stamp_script = load("res://game/ui/achievement_stamp_book.gd")
	var stamp_book = stamp_script.new()
	stamp_book.setup(Progress,Catalog.definitions(world_region),world_region)
	stamp_book.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stamp_book.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(stamp_book)
	_back(body)

func _show_map() -> void:
	coach.done("map")
	if world_region!="welcome":
		var harbor_body := _open(RegionRoutes.map_title(world_region),"本區平面圖","map")
		var harbor_map = load("res://game/ui/harbor_map_panel.gd").new()
		var region_snapshot: Dictionary=region_world().map_snapshot()
		region_snapshot["daily_picks"]=_picks_on_show()
		var errand_at := _errand_target(world_region)
		if errand_at.is_finite():
			region_snapshot["errand"]={"position":region_world().to_local(errand_at),"goal":str(Errands.step(world_region,Progress.errand_step(world_region)).goal)}
		harbor_map.setup(region_snapshot)
		harbor_body.add_child(harbor_map)
		var first: Button=null
		if not Catalog.definitions(world_region).is_empty():
			var games_button := Paper.button("遊戲入口",_show_region_games,modal_footer)
			games_button.name="RegionGamesButton"
			first=games_button
		if not FilmHost.Book.film(FilmHost.Book.arrival(world_region)).is_empty():
			var film_button := Paper.button("重看進場動畫",_replay_arrival,modal_footer)
			film_button.name="ReplayArrivalButton"
		if _on_island(world_region):
			var island_button := Paper.button("看整座島",_show_island_map,modal_footer)
			island_button.name="WholeIslandButton"
		if world_region in ["candy", "nightmarket", "circus", "toy", "garden", "hotel", "sky", "cinema", "theatre"]:
			var return_button := Paper.button("回迎賓大道",_travel_to_region.bind("welcome"),modal_footer)
			if world_region=="nightmarket":
				return_button.name="NightmarketReturnButton"
			elif world_region=="circus":
				return_button.name="CircusReturnButton"
			elif world_region=="toy":
				return_button.name="ToyReturnButton"
			elif world_region=="garden":
				return_button.name="GardenReturnButton"
			elif world_region=="hotel":
				return_button.name="HotelReturnButton"
			elif world_region=="sky":
				return_button.name="SkyReturnButton"
			elif world_region=="cinema":
				return_button.name="CinemaReturnButton"
			elif world_region=="theatre":
				return_button.name="TheatreReturnButton"
			return_button.tooltip_text="回去不用錢。"
		_back(harbor_body)
		if first!=null: first.grab_focus()
		return
	_show_island_map()

func _replay_arrival() -> void:
	_close()
	films.replay(world_region)

## The whole island with every district, its gates and where the walker stands.
func _show_island_map() -> void:
	var body := _open("島嶼地圖","迎賓大道與各區閘門","map")
	var map_script = load("res://game/ui/island_map_panel.gd")
	var map_panel = map_script.new()
	var park_data: Dictionary=world.park_data()
	map_panel.setup(park_data.get("zones",[]),Catalog.definitions("welcome"),Progress.normal_count(),world.points,world.player.global_position)
	map_panel.daily_picks=_picks_on_show()
	map_panel.footer=modal_footer
	if is_instance_valid(thief): map_panel.thief_area=thief.map_area()
	for region: String in Errands.regions():
		if _errand_target(region).is_finite(): map_panel.errand_marks.append(_errand_target(region))
	var next: Vector3=next_stop().get("position",Vector3.INF)
	map_panel.errand_marks.erase(next)
	map_panel.next=next_stop()
	map_panel.here=world_region
	map_panel.go_wanted.connect(_travel_to_region)
	map_panel.walk_wanted.connect(_walk_from_map)
	if is_instance_valid(island_events): map_panel.event_area=island_events.map_area()
	map_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(map_panel)
	var party_button := Paper.button("找員工大合照", _pin_party, modal_footer)
	party_button.name = "PinClosingParty"
	party_button.tooltip_text = "在地圖上標出月影劇台的相機"
	party_button.visible = Progress.has_feature("party")
	_back(body)
	map_panel.start()

func _show_region_games() -> void:
	var body := _open(_region_name()+"遊戲入口","本區可玩的遊戲","region_games")
	var entries := GridContainer.new()
	entries.name="RegionalGameEntriesGrid"
	entries.columns=2
	entries.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	entries.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(entries)
	for definition in Catalog.definitions(world_region):
		var action := Paper.button(str(definition.name),_show_game_info.bind(str(definition.id)),entries)
		action.name=("NightmarketGame" if world_region=="nightmarket" else "HarborGame")+str(definition.id)
		action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		action.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var back := Paper.button("返回地圖",_show_map,modal_footer)
	back.name="MenuBackButton"
	back.custom_minimum_size=Vector2(190,44)
	back.grab_focus()

func _show_settings() -> void:
	var body := _open("設定","聲音、畫面和輔助","settings")
	var settings := SettingsPanel.new()
	settings.open(self,body)
	_back(body)

func _on_locale_changed(_locale_id: String) -> void:
	_refresh()
	if is_instance_valid(dialogue_panel) and dialogue_index < dialogue.size():
		var line: Dictionary = dialogue[dialogue_index]
		if line.has("speaker_key"):
			var speaker_args: Dictionary = line.get("speaker_args", {})
			dialogue_panel.speaker_label.text = Localization.text(str(line.speaker_key), speaker_args)
		if line.has("text_key") and is_instance_valid(dialogue_label):
			var text_args: Dictionary = line.get("text_args", {})
			var shown_characters := dialogue_label.visible_characters
			dialogue_label.text = Localization.text(str(line.text_key), text_args)
			dialogue_label.visible_characters = shown_characters

func _show_wardrobe() -> void:
	var body := _open("衣櫃","換外觀與裁縫店","wardrobe")
	wardrobe_panel=WardrobePanel.new()
	wardrobe_panel.open(self,body)

## A notice too long for one line turns at its comma, not one character from the end.
func _two_lines(message: String) -> String:
	var wide := toast.offset_right-toast.offset_left-48.0
	var fits := func(line: String) -> bool: return Paper.font().get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,toast.get_theme_font_size("font_size")).x<=wide
	if message.contains("\n") or fits.call(message): return message
	var turn := -1
	for place in range(4,message.length()-4):
		if "，。！？".contains(message[place]) and absi(place*2-message.length())<absi(turn*2-message.length()): turn=place
	# Halves that would each wrap again are left to the label.
	if turn<0 or not fits.call(message.left(turn+1)) or not fits.call(message.substr(turn+1)): return message
	return message.left(turn+1)+"\n"+message.substr(turn+1)

## News about the save has to be seen wherever the player is. The title and every
## open page hide the toast, so there it gets a strip of its own at the top.
func _save_line(message: String, stays_on_title: bool = false) -> void:
	if hud.visible:
		_notice(message)
		return
	var home: Control=title_screen if stays_on_title else ui
	var line := home.get_node_or_null("SaveNews") as Label
	if line==null:
		line=Paper.label("",20,Paper.INK)
		line.name="SaveNews"
		line.autowrap_mode=TextServer.AUTOWRAP_OFF
		line.add_theme_stylebox_override("normal",toast.get_theme_stylebox("normal"))
		home.add_child(line)
	line.text=message
	line.move_to_front()
	line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP,Control.PRESET_MODE_MINSIZE,10)
	if stays_on_title: return
	await get_tree().create_timer(6.0).timeout
	if is_instance_valid(line) and line.text==message: line.queue_free()

## News for later: one line at a time, on the walk, after what is already up.
## `first` goes ahead of whatever else is waiting.
func _tell(message: String, first := false) -> void:
	if message.is_empty() or _news.has(message): return
	if _news.size()>=MOST_NEWS: _news.pop_back()
	if first: _news.push_front(message)
	else: _news.append(message)

func _tell_next() -> void:
	if _news.is_empty() or toast.visible or not hud.visible or not world.visible or arrival_stamp.showing() or films.busy(): return
	_notice(_news.pop_front())

func _notice(message: String) -> void:
	_toast_line=message
	InputPrompts.follow(toast,func(): toast.text=_two_lines(InputPrompts.words(_toast_line)))
	toast.visible=not message.is_empty()
	# Shrink the ticket to the wrapped message instead of a fixed slab.
	toast.size.y=0.0
	if not message.is_empty():
		PaperMotion.page_turn(toast)
		PaperMotion.flash(toast,PaperMotion.GAIN_TINT,0.3)
	# A long line stays until it can have been read.
	var timer := get_tree().create_timer(maxf(3.5,message.length()/8.0))
	timer.timeout.connect(func(): if is_instance_valid(toast) and _toast_line==message: _toast_line=""; toast.text=""; toast.visible=false)

## An island event's goal was met: keep the moment on screen as its souvenir
## sticker. Without a picture (no renderer, or the save of it failed) the
## sticker is still kept, with an empty frame.
func _keep_event_sticker(sticker: String) -> void:
	var paths := {}
	if DisplayServer.get_name() != "headless":
		paths = await _snap_island_moment(sticker)
	if not Progress.record_event_sticker(sticker, str(paths.get("thumbnail", "")), str(paths.get("original", ""))):
		_remove_photo_paths(paths.values())
	elif modal_kind=="" and session==null and hud.visible and PaperMotion.enabled():
		# Souvenirs do not count toward totals; the sticker still flies to the banner.
		var banner := hud.get_node_or_null("ParkKeepsakeBanner") as Control
		var photo := _photo_texture(str(paths.thumbnail)) if paths.has("thumbnail") else null
		if banner!=null: CollageLife.stick(hud,photo,_sticker_origin(),banner)

func _snap_island_moment(sticker: String) -> Dictionary:
	var hud_was_visible := hud.visible
	hud.hide()
	await RenderingServer.frame_post_draw
	var snapshot := get_viewport().get_texture().get_image()
	hud.visible = hud_was_visible
	var original := _prepare_photo_original(snapshot)
	var thumbnail := _prepare_photo_thumbnail(original)
	if thumbnail == null: return {}
	var directory := _photo_directory()
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK and error != ERR_ALREADY_EXISTS:
		push_warning("Cannot create event sticker directory: " + directory)
		return {}
	var base_path := directory + "/" + sticker + "-" + Crypto.new().generate_random_bytes(16).hex_encode()
	var paths := {"thumbnail": base_path + ".png", "original": base_path + "-original.png"}
	if not _save_bounded_photo_image(thumbnail, paths.thumbnail) or not _save_bounded_photo_image(original, paths.original):
		_remove_photo_paths(paths.values())
		push_warning("Cannot save event sticker image: " + str(paths.thumbnail))
		return {}
	return paths

## Third catch: the troupe leader, whose face the register wears, hands over the
## company lenses he has been collecting and leaves his mask (already saved).
func _on_thief_arc_finished() -> void:
	if session!=null or modal_kind!="": return
	# He is still standing there dizzy (the world holds while dialogue plays), so the
	# scene is staged on him; he slips away in his puff once it closes.
	_start_dialogue([
		{"speaker":"怪盜","text":"","pantomime":true,"cue":{"frame":"thief","zoom":0.55,"emote":"sweat","hold":1.2}},
		{"speaker":"怪盜","text":"……你抓到我三次了。你那年也是追了我三次。","cue":{"emote":"…"}},
		{"speaker":"怪盜","text":"東西都還你。氣球、帽子、魚和招牌，每個裡面都有一顆鏡頭。","cue":{"frame":"two","zoom":0.7}},
		{"speaker":"怪盜","text":"這個面具給你。戴著它，門口那個很有禮貌的就認不出你。","mood":"interact","cue":{"emote":"!","hold":0.4}},
		{"speaker":"主角","text":"那你自己要戴什麼？","cue":{"emote":"?","emote_on":"player"}},
		{"speaker":"怪盜","text":"","pantomime":true,"cue":{"emote":"sweat","hold":0.9}},
		{"speaker":"旁白","text":"「我的臉早就有人在用了。」他說完就不見了。面具放進成就頁了，背面有寫字。","cue":{"frame":"wide"}},
	],Callable())

func _achievement_toast(id: String) -> void:
	# Before there is a page for them they are only kept.
	if not Progress.has_feature("achievements"): return
	var label := ""
	if id.begins_with("ACH_GAME_"):
		label=str(_definition("game-%03d"%int(id.trim_prefix("ACH_GAME_"))).get("name","小遊戲"))+"，第一張"
	else:
		label={"ACH_WELCOME_CLEAR":"迎賓普通拍貼收齊","ACH_WELCOME_DEVILS":"迎賓小惡魔收齊","ACH_ALL_DEVILS":"十區小惡魔收齊",TimeOfDay.ACHIEVEMENT_ALL_POSTCARDS:"四時留影",Progress.THIEF_ACHIEVEMENT:"團長的面具"}.get(id,"新成就")
	_tell("成就解鎖  ✦  "+label)

func _capture_sequence() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		await _abort_capture("Capture requires isolated SNAPLAND_SAVE_PATH")
		return
	await get_tree().create_timer(2).timeout
	world.player.position=Vector3(0,0.4,-6)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-3-day.png"): return
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-hud.png"): return
	world.set_night(true)
	await get_tree().create_timer(1).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-3-night.png"): return
	world.set_night(false)
	world.player.position=Vector3(0,0.4,18)
	await get_tree().create_timer(1).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-3-dock.png"): return
	world.player.position=Vector3(0,0.4,-22)
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-3-avenue.png"): return
	_start_dialogue([story.intro_lines()[0]],Callable())
	reveal=1000
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-4-ticket-portrait.png"): return
	_start_dialogue([story.intro_lines()[2]],Callable())
	reveal=1000
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-4-kaku-portrait.png"): return
	_show_album()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-album.png"): return
	_show_settings()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-settings.png"): return
	_show_achievements()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-achievements.png"): return
	_start_dialogue(story.intro_lines(),Callable())
	reveal=1000
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-dialogue.png"): return
	_show_quest("quest-001")
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-quest.png"): return
	_show_game_info("game-001")
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-game-info.png"): return
	_close()
	print("CAPTURE PASS: native GPU views saved")
	await _quit_game()


## The four pictures read like a short comic: the whole place first, then the player
## when something happened in that part of the round, and the very last moment.
func _on_frame_taken(index: int) -> void:
	if session==null or (session.active_driver==null and not session.endless): return
	var kept: Image=moment_photo.get("picture") if int(moment_photo.get("frame",-1))==index else null
	moment_photo={}
	if kept!=null: _append_photo_image(kept)
	else: _sample_photo(index%Progress.MAX_GAME_PHOTO_FRAMES!=0)

## Points or a mistake in the middle of the round. A mistake is the funnier picture, so it
## may take the place of points; otherwise the first one stays.
func _on_moment(good: bool) -> void:
	if DisplayServer.get_name()=="headless" or session.active_driver==null: return
	var frame: int=session.strip.frame
	if not frame%Progress.MAX_GAME_PHOTO_FRAMES in [1,2]: return
	if int(moment_photo.get("frame",-1))==frame and (good or not bool(moment_photo.good)): return
	var claim := {"frame":frame,"good":good,"picture":moment_photo.get("picture") if int(moment_photo.get("frame",-1))==frame else null}
	moment_photo=claim
	var source := session
	# The word has popped up by then and the gag is in full swing.
	await get_tree().create_timer(MOMENT_DELAY,false).timeout
	if not is_instance_valid(source) or session!=source or session.paused or not is_same(moment_photo,claim): return
	var picture: Image = await round_camera.shoot(source,true,true)
	if picture!=null and is_instance_valid(source) and session==source and not session.paused: claim.picture=picture

func _sample_photo(close := false) -> void:
	if DisplayServer.get_name()=="headless": return
	# The last picture of the strip and the end of the round may share a frame.
	if session==null or sampled_frame==Engine.get_process_frames(): return
	sampled_frame=Engine.get_process_frames()
	var source_session := session
	var snapshot: Image = await round_camera.shoot(session,close,true)
	if not is_instance_valid(source_session) or session!=source_session or session.paused or is_instance_valid(tutorial_panel): return
	if snapshot==null or snapshot.is_empty():
		push_warning("Could not capture gameplay photo for "+str(session.game_id))
		return
	_append_photo_image(snapshot)

func _photo_texture(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		push_warning("Missing photo at "+path)
		return null
	var photo := Image.load_from_file(path)
	if photo==null:
		push_warning("Unreadable photo at "+path)
		return null
	photo.resize(320,180,Image.INTERPOLATE_LANCZOS)
	photo.convert(Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(photo)

func _save_photo_frames(id: String) -> Array[String]:
	var paths: Array[String]=[]
	var directory := _photo_directory()
	var err := DirAccess.make_dir_recursive_absolute(directory)
	if err!=OK:
		push_warning("Cannot create photo directory: "+directory)
		return paths
	for i in range(photo_frames.size()):
		var path := directory+"/"+id+"-%d.png"%i
		if _save_bounded_photo_image(photo_frames[i],path): paths.append(path)
		else: push_warning("Cannot save photo frame: "+path)
	return paths

func _save_photo_original_frames(id: String) -> Array[String]:
	var paths: Array[String] = []
	var directory := _photo_directory()
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK and error != ERR_ALREADY_EXISTS:
		push_warning("Cannot create original photo directory: " + directory)
		return paths
	for index in range(photo_original_frames.size()):
		var path := "%s/%s-original-%d.png" % [directory, id, index]
		if _save_bounded_photo_image(photo_original_frames[index], path):
			paths.append(path)
	return paths

func _save_bounded_photo_image(image: Image, path: String) -> bool:
	if image == null or image.is_empty() or image.get_width() > 4096 or image.get_height() > 4096 or image.get_width() * image.get_height() > 4 * 1024 * 1024:
		push_warning("Skipping original photo outside the 4-megapixel limit: " + path)
		return false
	var temporary := path+".staging-"+Crypto.new().generate_random_bytes(16).hex_encode()+".png"
	var encoded := image.save_png_to_buffer()
	if encoded.size() < 45 or encoded.size() > 16 * 1024 * 1024:
		push_warning("Cannot encode bounded original photo: " + path)
		return false
	var staged := FileAccess.open(temporary,FileAccess.WRITE)
	if staged == null:
		push_warning("Cannot write staged original photo: " + path)
		return false
	_put_photo(staged,encoded)
	staged.flush()
	var error := staged.get_error()
	staged.close()
	var file_size := -1
	if FileAccess.file_exists(temporary):
		var saved_file := FileAccess.open(temporary, FileAccess.READ)
		if saved_file != null:
			file_size = saved_file.get_length()
			saved_file.close()
	# A full disk can cut the file short without an error; the old photo stays then.
	if error == OK and file_size == encoded.size():
		error=DirAccess.rename_absolute(temporary,path)
	if error != OK or file_size != encoded.size():
		if FileAccess.file_exists(temporary):
			DirAccess.remove_absolute(temporary)
		push_warning("Cannot save bounded original photo: " + path)
		return false
	return true

## On its own so a check can stand in for a full disk.
func _put_photo(file: FileAccess, bytes: PackedByteArray) -> void:
	file.store_buffer(bytes)

func _remove_photo_paths(paths: Array) -> void:
	for path_value in paths:
		var path := str(path_value)
		if not path.is_empty() and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

func _photo_directory() -> String:
	# Preview sessions never write into the player's real profile.
	var override := OS.get_environment("SNAPLAND_SAVE_PATH")
	return (override.get_base_dir()+"/photos") if not override.is_empty() else ProjectSettings.globalize_path("user://photos")

func _capture(relative: String) -> bool:
	var path := ProjectSettings.globalize_path("res://"+relative)
	var directory_error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if directory_error!=OK and directory_error!=ERR_ALREADY_EXISTS:
		push_error("Screenshot directory creation failed: "+path.get_base_dir()+" "+str(directory_error))
		return false
	var error := get_viewport().get_texture().get_image().save_png(path)
	if error!=OK:
		push_error("Screenshot save failed: "+path+" "+str(error))
		return false
	return true

func _capture_or_abort(relative: String) -> bool:
	if _capture(relative): return true
	await _abort_capture("Capture sequence stopped after screenshot write failure")
	return false

func _abort_capture(reason: String) -> void:
	push_error(reason)
	world.blocked=true
	world.set_process(false)
	audio.shutdown()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit(1)
func _adapt_hud() -> void:
	if not is_instance_valid(hud): return
	var scale_factor := Paper.physical_scale(hud)
	Paper.adapt_menu(hud,scale_factor)
	var banner := hud.get_node("ParkKeepsakeBanner") as Control
	banner.position=(Vector2(24,20)/scale_factor).round()
	banner.size=Vector2.ZERO
	var ticket_extent := ticket_button.get_combined_minimum_size().max(Vector2(120,44)/scale_factor)
	ticket_button.offset_right=-24.0/scale_factor
	ticket_button.offset_left=ticket_button.offset_right-ticket_extent.x
	ticket_button.offset_top=20.0/scale_factor
	ticket_button.offset_bottom=ticket_button.offset_top+ticket_extent.y
	var stub_extent := premiere_stub.get_combined_minimum_size().max(Vector2(198,46)/scale_factor)
	premiere_stub.offset_right=ticket_button.offset_right
	premiere_stub.offset_left=premiere_stub.offset_right-stub_extent.x
	premiere_stub.offset_top=ticket_button.offset_bottom+10.0/scale_factor
	premiere_stub.offset_bottom=premiere_stub.offset_top+stub_extent.y
	quest_label.position=Vector2(banner.position.x,banner.position.y+banner.get_combined_minimum_size().y+6.0/scale_factor).round()
	quest_label.size=quest_label.get_combined_minimum_size()
	context_bar.offset_left=-200.0/scale_factor
	context_bar.offset_right=200.0/scale_factor
	context_bar.offset_top=-70.0/scale_factor
	context_bar.offset_bottom=-18.0/scale_factor
	context_bar.custom_minimum_size=Vector2(240,44)/scale_factor
	var context_extent := context_bar.get_combined_minimum_size().max(Vector2(240,44)/scale_factor)
	context_bar.offset_left=-context_extent.x*0.5
	context_bar.offset_right=context_extent.x*0.5
	context_bar.offset_top=context_bar.offset_bottom-context_extent.y
	if is_instance_valid(postcard_guide): postcard_guide._layout()
	toast.offset_left=-250.0/scale_factor
	toast.offset_right=250.0/scale_factor
	toast.offset_top=190.0/scale_factor
	toast.offset_bottom=toast.offset_top

func _menu_preferred_size(kind: String) -> Vector2:
	if kind=="pause": return Vector2(1120,640)
	if kind=="ticket": return Vector2(1060,560)
	if kind=="album": return Vector2(1200,660)
	# The pictures of the round take the whole page.
	if kind=="result" and overlay.find_child("ResultPhoto0",true,false)!=null: return Vector2(1240,680)
	if kind=="rift": return Vector2(908, 554)
	if kind=="job": return Vector2(860, 590)
	if kind=="retake_practice": return Vector2(860,400)
	if kind=="time": return Vector2(1000,590)
	if kind=="wardrobe": return Vector2(1080,650)
	if kind=="tasks": return Vector2(1040,650)
	if kind=="map": return Vector2(1200,650)
	if kind in ["quest","controls","marathon","gate","party_invitation"]: return Vector2(960,400)
	var tall_kinds := ["settings","achievements","map","wardrobe"]
	return Vector2(1040,600 if tall_kinds.has(kind) else 520)

func _adapt_open_menu() -> void:
	if not is_instance_valid(overlay) or not overlay.visible: return
	var scale_factor := Paper.physical_scale(overlay)
	_adapt_content_pagers(get_viewport().get_visible_rect().size.y*scale_factor<620.0)
	Paper.adapt_menu(overlay,scale_factor)
	var viewport_size := get_viewport().get_visible_rect().size
	var compact := viewport_size.y*scale_factor<620.0
	var tall_text := Paper.font().get_height(ceili(20.0*Paper.text_scale()/scale_factor))*scale_factor>44.0
	var header := overlay.find_child("AdaptiveMenuHeader",true,false) as Control
	var footer := overlay.find_child("AdaptiveMenuFooter",true,false) as Control
	if header!=null:
		header.custom_minimum_size.y=(40.0 if compact else 56.0)/scale_factor
		# The tabs and lines on the pages already say which part of the album this is.
		# Large text in a small window needs the line for the settings themselves.
		header.visible=not (_on_album_pages() or modal_kind=="settings" and compact)
	if footer!=null: footer.custom_minimum_size.y=0.0 if footer.get_child_count()==0 else (44.0 if compact else 64.0)/scale_factor
	var menu_margin := overlay.find_child("AdaptiveMenuMargin",true,false) as MarginContainer
	if menu_margin!=null:
		for side in ["top","bottom"]: menu_margin.add_theme_constant_override("margin_"+side,4 if compact else 10)
	var menu_shell := overlay.find_child("AdaptiveMenuShell",true,false) as VBoxContainer
	if menu_shell!=null: menu_shell.add_theme_constant_override("separation",4 if compact else 8)
	var eyebrow := overlay.find_child("AdaptiveMenuEyebrow",true,false) as Label
	if eyebrow!=null: eyebrow.visible=not (compact or tall_text)
	var title_label := overlay.find_child("AdaptiveMenuTitle",true,false) as Label
	if title_label!=null and compact:
		title_label.add_theme_font_size_override("font_size",ceili(22.0*Paper.text_scale()/scale_factor))
	var panel := overlay.find_child("AdaptiveMenuPanel",true,false) as Control
	if panel!=null: _layout_open_panel(panel)
	if modal_kind=="result" and panel!=null and footer!=null: ResultPage.fit_keys(footer,panel.custom_minimum_size.x-28.0,scale_factor)
	# Wrapped lines only know their height once the page has been laid out.
	if not get_tree().process_frame.is_connected(_fit_modal_viewport):
		get_tree().process_frame.connect(_fit_modal_viewport,CONNECT_ONE_SHOT)
	if modal_kind=="pause": _adapt_pause(scale_factor,compact,tall_text)
	var chart := overlay.find_child("IslandChartCanvas",true,false)
	if chart!=null and chart.get_parent().get_parent().has_method("_layout_map_buttons"):
		chart.get_parent().get_parent().call_deferred("_layout_map_buttons")

## Small windows put the big lines side by side and keep only the photo
## and the place on the page beside them; large text in one drops that page.
func _adapt_pause(scale_factor: float, compact: bool, tall_text: bool) -> void:
	var board := overlay.find_child("PauseCardBoard",true,false) as GridContainer
	var stack := overlay.find_child("PauseActionGrid",true,false) as GridContainer
	if board==null or stack==null: return
	# A tall script (Arabic) trades rows for columns.
	board.columns=(4 if compact else 2) if tall_text else (2 if compact else 1)
	# Large text already fills the plate; the air between the rows goes first.
	var tight := compact or tall_text or Paper.text_scale()>1.1
	(board.get_parent() as VBoxContainer).add_theme_constant_override("separation",8 if tight else 18)
	var pages := _on_album_pages()
	stack.columns=2 if (compact or pages) and not tall_text else 3
	var columns := overlay.find_child("PauseNavigation",true,false) as HBoxContainer
	columns.add_theme_constant_override("separation",roundi(Collage.Desk.spread(get_viewport().get_visible_rect().size).size.x*0.104) if pages else 32)
	var cover := overlay.find_child("PauseIslandStatus",true,false) as Control
	cover.size_flags_horizontal=Control.SIZE_EXPAND_FILL if pages else Control.SIZE_FILL
	stack.add_theme_constant_override("v_separation",2 if compact else 4 if tight else 8)
	for button in board.get_children():
		button.custom_minimum_size.y=(50.0 if tight else 56.0)/scale_factor
		button.add_theme_font_size_override("font_size",ceili((24.0 if compact or tall_text else 36.0)/scale_factor))
	var key_height := 0.0
	for button in stack.get_children():
		button.custom_minimum_size.y=(44.0 if compact else 46.0)/scale_factor
		key_height=maxf(key_height,button.get_combined_minimum_size().y)
	# Large text grows the small keys; the big lines stay at least as tall.
	for button in board.get_children(): button.custom_minimum_size.y=maxf(button.custom_minimum_size.y,key_height)
	(overlay.find_child("PauseIslandStatus",true,false) as Control).visible=not (compact and tall_text)
	(overlay.find_child("PauseCollectionStatus",true,false) as Control).visible=not (compact or tall_text)
	(overlay.find_child("PauseSavedStatus",true,false) as Control).visible=not (compact and tall_text)
	var portrait_height := 120.0 if compact else (170.0 if tall_text else 220.0)
	(overlay.find_child("PausePhotoSpace",true,false) as Control).custom_minimum_size=Vector2(portrait_height*0.8,portrait_height)/scale_factor

## True while the open menu is written onto the album's own pages. A small
## window has no room for two pages and gets one loose sheet instead.
func _on_album_pages() -> bool:
	return modal_kind in BOOK_MENUS and get_viewport().get_visible_rect().size.y*Paper.physical_scale(overlay)>=620.0

func _layout_open_panel(panel: Control) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var scale_factor := Paper.physical_scale(overlay)
	var pages := _on_album_pages()
	(overlay.get_node("MenuDesk") as Collage.Desk).book=pages
	(panel.get_node("CollageSheet") as Control).visible=not pages
	var center := panel.get_parent() as Control
	if pages:
		var spread := Collage.Desk.spread(viewport_size)
		center.set_anchors_preset(Control.PRESET_TOP_LEFT)
		center.position=spread.position
		center.size=spread.size
		panel.custom_minimum_size=spread.size
		return
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom=-HintLine.reserve()/scale_factor
	var preferred := _menu_preferred_size(modal_kind)
	var width := minf(preferred.x/scale_factor,viewport_size.x-36.0/scale_factor)
	# The hint line keeps the bottom of the screen.
	var room := viewport_size.y-(HintLine.reserve()+16.0)/scale_factor
	var height := minf(preferred.y/scale_factor,room)
	# Stamp pages need the available logical height, including fixed navigation.
	if modal_kind=="achievements": height=room
	# CenterContainer owns the panel geometry; its minimum is the desired shell
	# extent, while real content minima remain visible to Godot's layout system.
	panel.custom_minimum_size=Vector2(width,height)

func _show_ticket() -> void:
	var body := _open("員工證",_region_name(),"ticket")
	if world_region=="candy":
		body.add_child(Paper.label("現在開了 %d / 12 款。去溫度台可以看糖漿是冷是熱，不會算進度。" % Catalog.definitions("candy").size(),18,Paper.TEAL))
	elif world_region=="nightmarket":
		var note := Paper.label("先去入口找阿浪合照。攤街、雨棚和屋頂總共有 %d / 12 款。" % Catalog.definitions("nightmarket").size(),18,Paper.TEAL)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	elif world_region=="circus":
		var note := Paper.label("鏡廊在西邊，影子台在東邊，總共有 %d / 12 款。" % Catalog.definitions("circus").size(),18,Paper.TEAL)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	elif world_region=="toy":
		var note := Paper.label("去入口東邊找阿浪合照。西北邊的維修台可以重置列車。總共有 %d / 12 款。" % Catalog.definitions("toy").size(),18,Paper.TEAL)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	elif world_region=="garden":
		var note := Paper.label("去日照窗旁邊找票票合照。從東邊的坡道可以上葉台。總共有 %d / 12 款。" % Catalog.definitions("garden").size(),18,Paper.TEAL)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	var variety := HBoxContainer.new()
	variety.name="ParkVarietyRow"
	variety.add_theme_constant_override("separation",12)
	body.add_child(variety)
	var picks_line := _daily_picks_line()
	picks_line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	variety.add_child(picks_line)
	var best := int(Progress.field_records.get(ParkVariety.MARATHON_RECORD,{}).get("best",0))
	var marathon_button := Paper.button("連玩挑戰"+(" · 最佳 %d"%best if best>0 else ""),_start_marathon,variety)
	marathon_button.name="MarathonStartButton"
	marathon_button.tooltip_text="連續玩五款，比總分"
	Collage.dress(marathon_button,"stamp",1).primary=true
	marathon_button.visible=Progress.has_feature("marathon")
	var groups := GridContainer.new()
	groups.columns=2
	groups.add_theme_constant_override("h_separation",16)
	groups.add_theme_constant_override("v_separation",10)
	groups.name="TicketNavigation"
	groups.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	groups.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(groups)
	var lesson_label: String = {"candy":"工廠教學","nightmarket":"夜市教學","circus":"馬戲團教學","toy":"玩具城教學","garden":"溫室教學","hotel":"旅館教學","sky":"雲端教學","cinema":"影城教學","theatre":"劇場教學"}.get(world_region,"本區教學")
	var entries := [
		["島嶼地圖",_show_map,"看你在哪裡、各區要幾張","map"], ["工作",_show_tasks,"看目前的工作和進度","task"],
		["拍貼本",_show_album,"看已經拍到的照片","album"], ["成就",_show_achievements,"看你拿到的成就","star"],
		["衣櫃與服飾店",_show_wardrobe,"換外觀、用代幣買衣服","hat"], ["切換時段",_open_time_panel_from_ticket,"從清晨到晚上都可以換","clock"],
		["設定與輔助",_show_settings,"聲音、畫面和輔助","gear"], [lesson_label,_show_region_tutorial,"看每一款遊戲怎麼玩","book"],
	]
	var needs := {1:"tasks",2:"album",3:"achievements",4:"wardrobe",5:"time"}
	for index in range(entries.size()):
		if needs.has(index) and not Progress.has_feature(needs[index]): continue
		var entry: Array=entries[index]
		var button := Paper.button(str(entry[0]),_look_at.bind(needs[index],entry[1]) if needs.has(index) else entry[1],groups)
		button.name="TicketAction%d"%index
		button.tooltip_text=str(entry[2])
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.size_flags_vertical=Control.SIZE_EXPAND_FILL
		Collage.dress(button,"stub",index,str(entry[3]))
	var help := Paper.label("",16,Paper.TEAL)
	help.name="TicketQuickHelp"
	var camera := Progress.has_feature("camera")
	InputPrompts.tell(help,"WASD 移動　E 互動　"+("R 拍照　" if camera else "")+"Esc 暫停","左搖桿 移動　A 互動　"+("X 拍照　" if camera else "")+"Menu 暫停")
	body.add_child(help)
	_back(body)
	(groups.get_node("TicketAction0") as Button).grab_focus()

func _show_region_tutorial() -> void:
	var lessons: Dictionary = {"candy":["工廠教學","CandyTutorial"],"nightmarket":["夜市教學","NightmarketTutorial"],"circus":["馬戲團教學","CircusTutorial"],"toy":["玩具城教學","ToyTutorial"],"garden":["溫室教學","GardenTutorial"],"hotel":["旅館教學","HotelTutorial"],"sky":["雲端教學","SkyTutorial"],"cinema":["影城教學","CinemaTutorial"],"theatre":["劇場教學","TheatreTutorial"]}
	if not lessons.has(world_region):
		_open_tutorial("park","ticket")
		return
	var prefix: String = lessons[world_region][1]
	var body := _open(str(lessons[world_region][0]),"已開放的遊戲","region_tutorials")
	var choices := GridContainer.new()
	choices.name=prefix+"Choices"
	choices.columns=2
	choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_child(choices)
	for definition: Dictionary in Catalog.definitions(world_region):
		var action := Paper.button(str(definition.name),_open_tutorial.bind(str(definition.id),"ticket"),choices)
		action.name=prefix+"_"+str(definition.id)
		action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_back(body)

func _open_time_panel_from_ticket() -> void:
	if modal_kind != "ticket":
		return
	_close()
	_show_time_panel()

func _interact_nearest() -> void:
	if not world.nearest.is_empty():
		world.interact()

## One device at a time: both lists together do not fit a small window.
func _show_controls(pad := InputPrompts.pad) -> void:
	var body := _open("操作速查","鍵盤與手把","controls")
	var lines := [
		"移動：左搖桿　·　互動：A　·　返回：B"+("　·　舉起相機：X" if Progress.has_feature("camera") else "")+"　·　暫停：Menu",
		"拍照的時候：左搖桿轉方向　·　右搖桿調遠近　·　十字鍵換姿勢　·　A 或 RT 拍照",
		"小遊戲：左搖桿或十字鍵選方向　·　動作按 A，第二個動作按 X 或 Y",
		"戰鬥的時候：X 斬擊　·　Y 重擊　·　A 或 B 閃避　·　RB 快門",
	] if pad else [
		"移動：WASD／方向鍵　·　按住 Shift 慢走　·　互動：E　·　招呼：F"+("　·　舉起相機：R" if Progress.has_feature("camera") else ""),
		("衣櫃：C　·　" if Progress.has_feature("wardrobe") else "")+("時段：T　·　" if Progress.has_feature("time") else "")+("員工證：M" if Progress.has_feature("ticket") else "地圖：M")+"　·　暫停：Esc",
	]
	body.add_child(Paper.section_title("用手把玩" if pad else "用鍵盤玩"))
	for line: String in lines: body.add_child(Paper.label(line,20))
	var other := Paper.button("看鍵盤的按鍵" if pad else "看手把的按鍵",_show_controls.bind(not pad),modal_footer)
	other.name="ControlsOtherButton"
	other.tooltip_text="換成看另一種的按鍵"
	_back(body)
	var held := InputPrompts.pad
	InputPrompts.follow(body,func(): if InputPrompts.pad!=held and modal_kind=="controls": _show_controls.call_deferred())

func _append_photo_image(snapshot: Image) -> void:
	var original := _prepare_photo_original(snapshot)
	if original == null or original.is_empty():
		return
	RoundCamera.carry(snapshot,original)
	var thumbnail := _prepare_photo_thumbnail(original)
	if photo_frames.size() >= Progress.MAX_GAME_PHOTO_FRAMES:
		photo_frames.pop_front()
	if photo_original_frames.size() >= Progress.MAX_GAME_PHOTO_FRAMES:
		photo_original_frames.pop_front()
	photo_frames.append(thumbnail)
	photo_original_frames.append(original)

func _prepare_photo_original(snapshot: Image) -> Image:
	if snapshot == null or snapshot.is_empty():
		return null
	var original := snapshot.duplicate()
	var pixels: int = original.get_width() * original.get_height()
	if pixels > 4 * 1024 * 1024:
		var scale := sqrt(float(4 * 1024 * 1024) / float(pixels))
		original.resize(maxi(1, floori(float(original.get_width()) * scale)), maxi(1, floori(float(original.get_height()) * scale)), Image.INTERPOLATE_LANCZOS)
	original.convert(Image.FORMAT_RGBA8)
	return original

func _prepare_photo_thumbnail(original: Image) -> Image:
	if original == null or original.is_empty():
		return null
	var thumbnail := original.duplicate()
	thumbnail.resize(320,180,Image.INTERPOLATE_LANCZOS)
	thumbnail.convert(Image.FORMAT_RGBA8)
	return thumbnail

func _fit_modal_viewport() -> void:
	if not is_instance_valid(overlay) or not overlay.visible: return
	var center := overlay.find_child("AdaptiveMenuCenter",true,false) as CenterContainer
	if center!=null:
		# Control grows when a category briefly has a larger minimum. Refresh its
		# parent-sized extent after text/content adaptation so it can shrink again.
		var sheet := center.get_node("AdaptiveMenuPanel") as PanelContainer
		_layout_open_panel(sheet)
		# A line that wrapped for a moment can leave the page inside taller than its sheet.
		sheet.queue_sort()
		# The page settles into that extent first; only then does its drawing measure true.
		await get_tree().process_frame
		if not is_instance_valid(center) or not center.is_inside_tree(): return
		# Tall scripts at large text sizes can still outgrow a small window after
		# every compact rule; shrink the whole sheet around the screen centre as a
		# last resort. The centre is scaled, not the panel: containers reset their
		# children's scale on every sort.
		# Pinned cards can sit outside their panel, so measure what is actually drawn.
		# Only the pause sheet needs this; other pages keep their stable geometry.
		# At rest, too: half way through its entrance a tilted card measures wrong.
		var entering := center.scale
		center.scale=Vector2.ONE
		var to_local := center.get_global_transform().affine_inverse()
		var drawn := Rect2()
		for node in (center.find_children("*","Control",true,false) if modal_kind=="pause" else []):
			var control := node as Control
			if control.is_visible_in_tree() and control.size!=Vector2.ZERO:
				var rect := to_local*control.get_global_rect()
				drawn=rect if drawn.size==Vector2.ZERO else drawn.merge(rect)
		var margin := 6.0
		var room := get_viewport().get_visible_rect().size-Vector2(0,HintLine.reserve()/Paper.physical_scale(overlay))
		var limit := Rect2(-center.position,room)
		var fit := 1.0
		if drawn.size!=Vector2.ZERO and not limit.grow(1.0).encloses(drawn):
			fit=minf(0.99,minf((room.x-margin*2.0)/drawn.size.x,(room.y-margin*2.0)/drawn.size.y))
		var pivot := center.size*0.5
		center.scale=entering
		if fit<1.0:
			PaperMotion.settle(center)
			center.scale=Vector2.ONE*fit
			# Pick the pivot per axis so the scaled drawing lands inside the room, less the margin.
			for axis in 2:
				var low := (limit.position[axis]+margin-fit*drawn.position[axis])/(1.0-fit)
				var high := (limit.end[axis]-margin-fit*drawn.end[axis])/(1.0-fit)
				pivot[axis]=(low+high)*0.5
		center.pivot_offset=pivot
