extends Node
const WorldScene = preload("res://game/world/park_world.gd")
const Programme = preload("res://game/core/theatre_programme.gd")
const RegionRoutes = preload("res://game/core/region_routes.gd")
const DistrictSites = preload("res://game/world/district_sites.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const CollageLife = preload("res://game/ui/collage_life.gd")
const FieldGameChip = preload("res://game/ui/field_game_chip.gd")
const RoamingThief = preload("res://game/world/roaming_thief.gd")
const IslandEvents = preload("res://game/world/island_events.gd")
const ArcadeMedal = preload("res://game/ui/arcade_medal.gd")
const ParkVariety = preload("res://game/core/park_variety.gd")
const RegionTransitionScript = preload("res://game/ui/region_transition.gd")
const ArrivalStampScript = preload("res://game/ui/arrival_stamp.gd")
const Story = preload("res://game/story/story_director.gd")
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
const AlbumMemory = preload("res://game/ui/album_memory.gd")
const PhotoViewer = preload("res://game/ui/photo_viewer.gd")
const RegionalVisitPhotoPanel = preload("res://game/ui/regional_visit_photo_panel.gd")
const DialoguePanelScript = preload("res://game/ui/dialogue_panel.gd")
const BoatPrologueStage = preload("res://game/story/boat_prologue_stage.gd")
const StageCues = preload("res://game/story/stage_cues.gd")
const ScriptPages = preload("res://game/story/script_pages.gd")
const STAGE_ACTOR_BY_SPEAKER := {"票票": "ticket", "小角": "imp", "阿浪": "announcer", "主角": "player", "怪盜": "thief"}
var world: Node3D
var world_region := "welcome"
var changing_region := false
var audio: Node
var story: RefCounted
var ui: Control
var hud: Control
var overlay: Control
var region_transition: Control
var arrival_stamp: Control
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
var field_chip: FieldGameChip
## The masked thief who roams the island world; null in a world of its own.
var thief: Node3D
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
var _rift_album_page := -1
## The finale's closing picture (curtain call or keepsake of a loss), grabbed while it is on screen.
var rift_shot: Image
## Which district's finale is playing or just ended.
var rift_zone := "welcome"
## Seconds after a fail beat starts before it is photographed, so the gag shows.
const FAIL_CAPTURE_DELAY := 0.5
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
var photo_original_frames: Array[Image] = []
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
## Last contextual conversation id chosen for an island character (review/tests).
var last_conversation_id := ""
## A quest result finished during a game is announced after returning to the park.
var pending_story_notice := ""
const STORY_CHARACTER_BY_POINT := {"guide": "ticket", "quest-001": "imp", "quest-002": "announcer"}
const STORY_CELEBRATION := {"quest-001": ["imp", "dance"], "quest-002": ["announcer", "special"]}

# Some input profiles only supply keyboard events for the built-in UI actions.
# Extend those actions once, leaving the game's existing walk and play bindings alone.
static func _menu_pad_bindings() -> void:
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


func _ready() -> void:
	_menu_pad_bindings()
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
	_bind_world()
	# A restored position decides the region the walker is really standing in.
	_on_district_changed(world.standing_region())
	Progress.changed.connect(_refresh)
	Localization.locale_changed.connect(_on_locale_changed)
	Progress.achievement_unlocked.connect(_achievement_toast)
	_refresh()
	_hud_seen=_collection_totals()
	audio.play_context(_island_audio_context())
	if capture_mode:
		world.player.position=Vector3(0,0.4,9)
		_capture_sequence.call_deferred()
	elif world_region=="welcome" and not Progress.intro_seen:
		if not Progress.prologue_seen: _show_boat_prologue(true)
		else: _show_arrival()
	var user_args := OS.get_cmdline_user_args()
	if user_args.has("--smoke-test"):
		if user_args.has("--smoke-art"):
			_smoke_art_test.call_deferred()
		else:
			_smoke_test.call_deferred()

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
	_stamp_arrival(region)
	_refresh_collection_labels()
	_hud_seen=_collection_totals()
	_refresh_quest_line()
	_sync_audio_environment()
	if session==null: audio.play_context(_island_audio_context())

func _on_gate_opened(region: String) -> void:
	audio.play_sfx("success")
	_notice("%s的閘門打開了，直接走進去吧。" % RegionRoutes.title(region))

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
	area_label.text=area
	_update_premiere_visibility()
	_update_breadcrumb(area)
	_sync_audio_environment()
	if session==null: audio.play_context(_island_audio_context())

func _island_audio_context() -> String:
	return "harbor" if is_instance_valid(world) and world.current_area=="海風碼頭" else world_region

func _travel_to_region(destination: String) -> bool:
	if quitting or changing_region or _transition_busy() or session!=null or capture_mode or is_instance_valid(boat_stage) or modal_kind not in ["","gate","map","tasks"]:
		return false
	if not Progress.SUPPORTED_REGIONS.has(destination) or destination==world_region: return false
	var threshold := RegionRoutes.threshold(destination)
	if Progress.normal_count() < threshold:
		_notice("還差 %d 張不同普通拍貼；收藏不消耗。" % (threshold-Progress.normal_count()))
		return false
	changing_region=true
	# Until the walker lands, the save points at the destination's arrival point.
	var saved_position: Vector3=Progress.player_position
	Progress.player_position=Vector3.INF
	if not Progress.set_current_region(destination):
		Progress.player_position=saved_position
		changing_region=false
		_notice("旅程尚未保存，請再試一次。")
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
	var market := destination=="nightmarket"
	region_transition.move_to_front()
	region_transition.cover(Color("#17132b") if market else Color("#08202b"),Color("#f7bd9d") if market else Paper.TEAL)
	await region_transition.covered
	if quitting or not is_instance_valid(region_transition): return
	_replace_region(destination,true)
	if is_instance_valid(region_transition): region_transition.reveal()

## First arrival in a district: press its passport stamp once (ART-66).
func _stamp_arrival(region: String, delay := 0.0) -> void:
	if is_instance_valid(arrival_stamp) and Progress.stamp_arrival(region):
		arrival_stamp.show_region(region,delay)

func _replace_region(destination: String, returning: bool = false) -> void:
	if quitting: return
	_close()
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
			_notice("%s暫停開放，請稍後再來。" % RegionRoutes.title(destination))
		else:
			world.place_player(spot)
			world.settle_avatar()
			# Let the cover open before the stamp lands.
			_stamp_arrival(destination,0.4 if _transition_busy() else 0.0)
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
	quitting=true
	_dispose_ensemble()
	_dispose_retake()
	_clear_boat_prologue()
	world.blocked=true
	Progress.save_progress()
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
	hud=Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	# One idle clock for the park overlays' keepsakes (ART-77): the same sway the
	# collage menus use; it rests while the HUD is hidden or motion is reduced.
	var hud_idle := Collage.Idle.new()
	hud_idle.name="CollageIdle"
	hud.set_meta(&"collage_idle",hud_idle)
	hud.add_child(hud_idle)
	var banner := PanelContainer.new()
	banner.name="ParkKeepsakeBanner"
	banner.position=Vector2(24,20)
	banner.custom_minimum_size=Vector2(320,48)
	banner.size=Vector2(320,48)
	# A torn note taped to the corner of the screen instead of a dark plate;
	# the margins match the old plate so the layout does not move.
	var banner_face := StyleBoxEmpty.new()
	var plate := Paper.nameplate()
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: banner_face.set_content_margin(side,plate.get_content_margin(side))
	banner.add_theme_stylebox_override("panel",banner_face)
	hud.add_child(banner)
	Collage.backing(banner,"note",3,Collage.CREAM,2.0)
	var banner_box := VBoxContainer.new()
	banner_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	banner_box.add_theme_constant_override("separation",4)
	banner.add_child(banner_box)
	var island_row := HBoxContainer.new()
	island_row.add_theme_constant_override("separation",8)
	banner_box.add_child(island_row)
	island_row.add_child(Paper.icon("pin",20,Paper.CORAL))
	area_label=Paper.label("海風碼頭",20)
	area_label.add_theme_color_override("font_color",Collage.INK)
	area_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	island_row.add_child(area_label)
	phase_label=Paper.label("",16,Paper.TEAL)
	phase_label.add_theme_color_override("font_color",Collage.INK_TEAL)
	phase_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	phase_label.custom_minimum_size.x=98
	island_row.add_child(phase_label)
	var keepsakes := HBoxContainer.new()
	keepsakes.name="ParkCollectionDetails"
	keepsakes.visible=false
	keepsakes.add_theme_constant_override("separation",6)
	banner_box.add_child(keepsakes)
	var album_mark := Paper.icon("album",18,Paper.TEAL)
	album_mark.tooltip_text="普通拍貼收藏"
	keepsakes.add_child(album_mark)
	normal_count_label=Paper.label("",18)
	normal_count_label.add_theme_color_override("font_color",Collage.INK)
	normal_count_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	normal_count_label.custom_minimum_size.x=88
	normal_count_label.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	keepsakes.add_child(normal_count_label)
	var devil_mark := Paper.icon("devil",18,Paper.CORAL)
	devil_mark.tooltip_text="小惡魔拍貼收藏"
	keepsakes.add_child(devil_mark)
	devil_count_label=Paper.label("",18,Paper.CORAL)
	devil_count_label.add_theme_color_override("font_color",Collage.INK_CORAL)
	devil_count_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	devil_count_label.custom_minimum_size.x=102
	devil_count_label.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	keepsakes.add_child(devil_count_label)
	coin_count_label=Paper.label("",18,Paper.GOLD)
	coin_count_label.add_theme_color_override("font_color",Collage.INK_BRASS)
	coin_count_label.autowrap_mode=TextServer.AUTOWRAP_OFF
	coin_count_label.custom_minimum_size.x=62
	coin_count_label.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	keepsakes.add_child(Paper.icon("ticket",18,Paper.GOLD))
	keepsakes.add_child(coin_count_label)
	ticket_button=Paper.button("航海旅券  ·  M",_show_ticket,hud)
	ticket_button.name="VoyageTicket"
	ticket_button.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	ticket_button.anchor_left=1.0
	ticket_button.anchor_right=1.0
	ticket_button.offset_left=-222.0
	ticket_button.offset_right=-24.0
	ticket_button.offset_top=24.0
	ticket_button.offset_bottom=72.0
	ticket_button.custom_minimum_size=Vector2(198,48)
	# A hanging voyage ticket stub; the button keeps its text and hit area.
	Collage.dress(ticket_button,"stub",4,"ticket",Color("#4f9fc4"),2.0)
	premiere_stub=Paper.button("",_show_album.bind(Programme.REGION),hud)
	premiere_stub.name="TheatreProgramme"
	premiere_stub.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	premiere_stub.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	premiere_stub.custom_minimum_size=Vector2(198,46)
	premiere_stub.hide()
	Collage.dress(premiere_stub,"stub",7,"album",Color("#98364a"),-1.0)
	quest_label=Paper.label("",18,Color("#fffaf0"))
	quest_label.position=Vector2(28,80)
	quest_label.size=Vector2(376,48)
	quest_label.add_theme_color_override("font_shadow_color",Color("#203e47"))
	quest_label.add_theme_constant_override("shadow_offset_x",1)
	quest_label.add_theme_constant_override("shadow_offset_y",1)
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
	# A coral key sticker with a hand on its band instead of a flat red bar (ART-78);
	# the button keeps its text, hit area and focus.
	Collage.dress(context_action,"stub",6,"grab",Paper.CORAL,-1.5)
	context_bar.visible=false
	postcard_guide = PostcardGuide.new()
	postcard_guide.requested.connect(_try_postcard)
	hud.add_child(postcard_guide)
	# Notices arrive as a cream voyage ticket so they read over any scene.
	toast=Paper.label("",21,Paper.TICKET_INK)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position=Vector2(-310,130)
	toast.size=Vector2(620,90)
	toast.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_color_override("font_color",Paper.TICKET_INK)
	# A torn note taped over the scene (ART-78); it slaps down with each notice.
	var toast_paper := StyleBoxEmpty.new()
	toast_paper.content_margin_left=28
	toast_paper.content_margin_right=28
	toast_paper.content_margin_top=12
	toast_paper.content_margin_bottom=14
	toast.add_theme_stylebox_override("normal",toast_paper)
	toast.visible=false
	hud.add_child(toast)
	Collage.backing(toast,"note",5,Collage.CREAM,2.0)
	field_chip=FieldGameChip.new()
	hud.add_child(field_chip)
	arrival_stamp=ArrivalStampScript.new()
	hud.add_child(arrival_stamp)
	overlay=Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(overlay)
	overlay.hide()
	region_transition=RegionTransitionScript.new()
	ui.add_child(region_transition)
	_update_breadcrumb("海風碼頭")
	get_tree().root.size_changed.connect(_adapt_hud)
	call_deferred("_adapt_hud")

func _update_breadcrumb(current: String) -> void:
	var active := 0 if current=="海風碼頭" else (2 if current=="迎賓大道" else 1)
	for i in range(breadcrumbs.size()):
		if not is_instance_valid(breadcrumbs[i]): continue
		breadcrumbs[i].add_theme_color_override("font_color",Paper.CORAL if i==active else Color("#80918a"))
		breadcrumbs[i].add_theme_font_size_override("font_size",14 if i==active else 12)

func _open(title: String, subtitle: String, kind: String) -> VBoxContainer:
	_discard_memory()
	var was_open := overlay.visible and modal_kind!=""
	# Re-rendering the panel that is already showing (paging, tabs) must not replay its entrance.
	var same_panel := was_open and modal_kind==kind
	_dispose_retake()
	# Between collage pages the old table is swept off above the new one.
	var swept: Control = null
	if was_open and not same_panel and Collage.KINDS.has(modal_kind) and Collage.KINDS.has(kind) and PaperMotion.enabled():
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
	var market_menu := world_region=="nightmarket"
	var collage := Collage.KINDS.has(kind)
	var dim := ColorRect.new()
	dim.color=Color(0.12,0.09,0.19,0.77) if market_menu else Color(0.06,0.14,0.19,0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	hud.hide()
	var center := CenterContainer.new()
	center.name="AdaptiveMenuCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.name="AdaptiveMenuPanel"
	panel.custom_minimum_size=Vector2.ZERO
	var menu_face := Paper.signboard()
	if market_menu:
		menu_face.bg_color=Color("#201b36")
		menu_face.border_color=Color("#725a88")
		menu_face.shadow_color=Color("#100e2099")
	panel.add_theme_stylebox_override("panel",menu_face)
	center.add_child(panel)
	if collage: Collage.sheet(panel,market_menu)
	if Collage.PAPER_KINDS.has(kind): Collage.paperize(panel)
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
	if not collage:
		var frame := Paper.PixelFrame.new()
		frame.name="PixelOrnamentFrame"
		if market_menu:
			frame.frame_color=Color("#6a4a75")
			frame.accent_color=Color("#eca58a")
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
		panel.add_child(frame)
	var ticket_heading := HBoxContainer.new()
	ticket_heading.name="AdaptiveMenuHeader"
	ticket_heading.add_theme_constant_override("separation",12)
	ticket_heading.custom_minimum_size.y=56
	shell.add_child(ticket_heading)
	var header_accent := Color("#f7bd9d") if market_menu else Paper.TEAL
	if not collage: ticket_heading.add_child(Paper.icon("shell",24,header_accent))
	var heading_stack := VBoxContainer.new()
	heading_stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading_stack.add_theme_constant_override("separation",1)
	ticket_heading.add_child(heading_stack)
	var eyebrow := Paper.label("SNAPLAND   /   "+subtitle,14,header_accent)
	eyebrow.name="AdaptiveMenuEyebrow"
	heading_stack.add_child(eyebrow)
	var title_label := Paper.label(title,25)
	title_label.name="AdaptiveMenuTitle"
	heading_stack.add_child(title_label)
	# The pause title hangs into a corner of the page the polaroid keeps clear.
	if collage: Collage.headline(title_label,eyebrow,market_menu,2.2 if kind=="pause" else 0.0)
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
		# The next collage page is dealt onto the table: the sheet slides in and
		# its keepsakes fly in one after another.
		if collage and was_open: PaperMotion.enter(center,Vector2(70.0,12.0),0.22)
		else: PaperMotion.enter(center)
		if not was_open: PaperMotion.fade_in(dim)
	return content

func _content_pager(parent: VBoxContainer, node_name: String, entries: Array, render: Callable, capacity: int, navigation_parent: Node = null) -> VBoxContainer:
	var pager := VBoxContainer.new()
	pager.name=node_name
	pager.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pager.size_flags_vertical=Control.SIZE_EXPAND_FILL
	pager.add_theme_constant_override("separation",8)
	parent.add_child(pager)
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
	if session==null and modal_kind=="" and not pending_story_notice.is_empty():
		_notice(pending_story_notice)
		pending_story_notice=""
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
	_update_premiere_visibility()

func _collection_totals() -> Dictionary:
	if world_region==Programme.REGION:
		return {"normal":Programme.count(Progress.photos),"devil":Programme.count(Progress.photos,true),"coins":Progress.coins}
	return {"normal":Progress.normal_count(),"devil":Progress.devil_count(world_region),"coins":Progress.coins}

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
	for entry in [["normal","+%d 拍貼  ·  共 %d 張",Paper.TEAL],["devil","+%d 小惡魔",Paper.CORAL],["coins","+%d 遊園幣",Paper.GOLD]]:
		var gained := int(gains.get(entry[0],0))
		if gained<=0: continue
		var text := str(entry[1])%[gained,Progress.normal_count()] if entry[0]=="normal" else str(entry[1])%gained
		if world_region == Programme.REGION and entry[0]=="normal":
			text = "+%d 首演拍貼  ·  %s" % [gained, Programme.number(Progress.photos)]
		var note := Paper.label(text,20,entry[2])
		note.name="CollectionGainNote"
		note.add_theme_color_override("font_shadow_color",Paper.DEEP)
		note.add_theme_constant_override("shadow_offset_y",2)
		note.position=banner.position+Vector2(banner.size.x+14.0,10.0+row*28.0)
		note.size=Vector2(320,28)
		hud.add_child(note)
		PaperMotion.pop(note,1.3)
		PaperMotion.rise_and_free(note,22.0)
		row+=1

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
	var button := Paper.button(Localization.text("button.back") if caption.is_empty() else caption,_close,modal_footer)
	button.name="MenuBackButton"
	button.custom_minimum_size=Vector2(190,44)
	if Collage.KINDS.has(modal_kind):
		# Roomy pages take a ticket stub; the busy result footer a slim stamp.
		if modal_kind=="result": Collage.dress(button,"stamp",9,"",Collage.CREAM)
		else: Collage.dress(button,"stub",9,"door",Color("#1d4f5b"))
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
	world.update_collection(Progress.photos)
	_mark_daily_picks()
	if world.has_method("set_story_progress"):
		world.set_story_progress(_story_snapshot())
	if world.has_method("set_avatar_look"):
		world.set_avatar_look(Progress.appearance,Progress.equipped)
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if Progress.settings.get("fullscreen",false) else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name()!="headless" and not capture_mode:
		DisplayServer.window_set_mode(mode)

## One goal line: this district's errand, else the welcome quests on the
## island, else an errand under way elsewhere (its game may be on the meadow).
func _refresh_quest_line() -> void:
	quest_label.text=""
	if world_region=="welcome":
		for id in ["quest-001","quest-002"]:
			var step := int(Progress.quests.get(id,0))
			if step>0 and step<3:
				var quest: Dictionary=story.quest_data(id)
				quest_label.text=quest.get("title",id)+"  %d / 3"%step
	for region: String in [world_region]+Errands.regions():
		var errand_line := Errands.hud_line(region,Progress.errand_step(region))
		if not errand_line.is_empty() and (region==world_region or quest_label.text.is_empty()):
			quest_label.text=errand_line
			break
	if quest_label.text.is_empty() and not Progress.photos.has(ClosingParty.ID) and ClosingParty.ready(Progress):
		quest_label.text = "員工大合照 · 月影劇台" if world_region == "welcome" else "員工大合照 · 回迎賓大道"
	if world_region == Programme.REGION and not Progress.photos.has(Finale.ID) and Finale.ready(Progress):
		quest_label.text = "名冊主機 · 舞台後的金星"
	quest_label.visible=not quest_label.text.is_empty()

func _process(delta: float) -> void:
	if quitting or changing_region: return
	if modal_kind=="wardrobe" and wardrobe_panel!=null: wardrobe_panel.prepare_clothes()
	if cue_hold_left>0.0:
		cue_hold_left-=delta
		if cue_hold_left<=0.0: _end_cue_hold()
	if is_instance_valid(world) and _on_island(world_region):
		Progress.player_position=world.player.global_position
		audio.hear_from(Progress.player_position)
	if session!=null and not session.paused and rift_shot==null and session.game_id.begins_with("rift-") and DisplayServer.get_name()!="headless" and bool(session._driver_state.get("photo_ready",false)):
		rift_shot=Image.new()
		_grab_rift_shot.call_deferred(session.get_instance_id())
	if session!=null and DisplayServer.get_name()!="headless" and session.elapsed>=next_snapshot and not session.ended:
		next_snapshot=session.elapsed+0.9
		_sample_photo.call_deferred()
	if is_instance_valid(world) and modal_kind=="" and session==null and not world.nearest.is_empty():
		_errand_event("reach",str(world.nearest.get("id","")))
	if is_instance_valid(world) and modal_kind=="" and session==null:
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
				context_action.tooltip_text = "F 可向站定的角色揮手。" if not world.is_riding() and STORY_CHARACTER_BY_POINT.has(str(world.nearest.get("id", ""))) else ""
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

func _context_prompt() -> String:
	if world.is_riding(): return "E   下來走走"
	var id := str(world.nearest.get("id",""))
	var play_prompt: String=world.coastal_play.prompt(id) if is_instance_valid(world.coastal_play) else ""
	if is_instance_valid(world.coastal_play) and is_instance_valid(world.coastal_play.discoveries) and world.coastal_play.discoveries.controlling: return play_prompt
	if not play_prompt.is_empty(): return "E   "+play_prompt
	var errand_prompt := _errand_prompt(id)
	if not errand_prompt.is_empty(): return "E   "+errand_prompt
	if id.begins_with("game-"): return "E   玩"+str(_definition(id).get("name","這個遊戲"))
	var actor_prompts := {"guide":"和票票說話","quest-001":"和小角說話","quest-002":"和阿浪說話","arrival":"重看上島導覽","ride-tide":"搭乘貝殼輪"}
	return "E   "+str(actor_prompts.get(id,world.nearest.get("label","附近設施")))

func _input(event: InputEvent) -> void:
	# Any key or click finishes a running celebration; the press still counts.
	if event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion: PaperMotion.skip()
	if quitting or changing_region or _transition_busy(): return
	if modal_kind in ["postcard", "party", "finale"]:
		return
	if is_instance_valid(album_memory) and modal_kind in ["dialogue", "visit_photo"] and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B)):
		if modal_kind == "dialogue": _cancel_dialogue()
		else: _exit_region_story_photo()
		get_viewport().set_input_as_handled()
		return
	var photo_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R
	var photo_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X
	if (photo_key or photo_pad) and _try_postcard():
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		if modal_kind == "time":
			_close()
		elif modal_kind == "":
			_show_time_panel()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P and modal_kind == "visit_photo":
		_take_region_story_photo()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M and modal_kind=="" and session==null:
		_show_ticket()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if quitting or changing_region or _transition_busy(): return
	if modal_kind in ["postcard", "party", "finale"]:
		return
	var back_from_show: bool = modal_kind in ["album", "rift", "bow"] and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B
	if event.is_action_pressed("pause") or back_from_show:
		if modal_kind=="" and session==null and is_instance_valid(world.field_games) and world.field_games.abort(): pass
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
			_show_wardrobe()
		elif modal_kind=="wardrobe":
			_close()
		get_viewport().set_input_as_handled()

func _apply_time_phase() -> void:
	var phase_id := TimeOfDay.normalize(Progress.settings.get("time_phase", TimeOfDay.DEFAULT_PHASE))
	_sync_audio_environment()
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
	if token != time_capture_token or modal_kind != "time":
		return
	overlay.visible = overlay_visible
	hud.visible = hud_visible

func _show_time_panel() -> void:
	if modal_kind != "" or not is_instance_valid(world):
		return
	var body := _open("晨昏換景，收藏四時。", "ISLAND TIME", "time")
	time_panel = TimePanel.new()
	time_capture_token += 1
	var at_photo_station := session == null and str(world.nearest.get("id", "")) == "guide"
	var time_card := Paper.card(body,Color("#fffaf0"),8)
	time_card.size_flags_vertical=Control.SIZE_EXPAND_FILL
	(time_card.get_parent() as Control).size_flags_vertical=Control.SIZE_EXPAND_FILL
	time_panel.open(self, time_card, Progress.settings.get("time_phase", TimeOfDay.DEFAULT_PHASE), Progress.photos, at_photo_station, _select_time_phase, _collect_time_postcard)
	if session != null:
		session.process_mode = Node.PROCESS_MODE_DISABLED
		body.add_child(Paper.label("已暫停本局；關閉面板後會從同一局面繼續。", 18, Paper.TEAL))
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
		_notice("這份教學目前無法開啟，原畫面仍保留。")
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
			_notice("教學已看過，但暫時無法保存；下次仍會教學。")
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
	var body := _open("海風島 · 遊園選單","PAUSE","pause")
	var columns := HBoxContainer.new()
	columns.name="PauseNavigation"
	columns.size_flags_vertical=Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation",16)
	body.add_child(columns)
	# Left: the hero's polaroid, pinned below the corner the stamped title hangs in.
	var island_column := VBoxContainer.new()
	island_column.add_theme_constant_override("separation",0)
	columns.add_child(island_column)
	var title_clearance := Control.new()
	title_clearance.name="PauseTitleClearance"
	title_clearance.mouse_filter=Control.MOUSE_FILTER_IGNORE
	island_column.add_child(title_clearance)
	var island_panel := PanelContainer.new()
	island_panel.name="PauseIslandStatus"
	island_panel.custom_minimum_size.x=200
	var note_face := StyleBoxEmpty.new()
	note_face.set_content_margin_all(12)
	note_face.content_margin_bottom=18
	island_panel.add_theme_stylebox_override("panel",note_face)
	island_column.add_child(island_panel)
	Collage.backing(island_panel,"snapshot",0,Color("#fbf7ec"),6.0)
	var island := VBoxContainer.new()
	island.add_theme_constant_override("separation",6)
	island_panel.add_child(island)
	var portrait := TextureRect.new()
	portrait.name="PausePlayerPortrait"
	portrait.custom_minimum_size=Vector2(176,202)
	portrait.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if world.avatar_renderer!=null:
		portrait.texture=world.avatar_renderer.texture(Progress.appearance,Progress.equipped,"front",0,"idle")
	island.add_child(portrait)
	Collage.backing(portrait,"window",1)
	var place_row := HBoxContainer.new()
	place_row.add_theme_constant_override("separation",7)
	island.add_child(place_row)
	place_row.add_child(Paper.icon("pin",20,Collage.INK_CORAL))
	var place := Paper.label(str(world.current_area if not world.current_area.is_empty() else area_label.text),20,Paper.PAPER)
	place.add_theme_color_override("font_color",Collage.INK)
	place.name="PauseCurrentArea"
	place_row.add_child(place)
	var phase_data := TimeOfDay.phase_for_id(Progress.settings.get("time_phase",TimeOfDay.DEFAULT_PHASE))
	var phase := Paper.label("時間  "+str(phase_data.get("label","中午"))+"  "+str(phase_data.get("clock","12:00")),16,Paper.TEAL)
	phase.add_theme_color_override("font_color",Collage.INK_TEAL)
	phase.name="PauseCurrentPhase"
	island.add_child(phase)
	var collection := VBoxContainer.new()
	collection.name="PauseCollectionStatus"
	collection.add_theme_constant_override("separation",2)
	island.add_child(collection)
	var in_theatre := world_region == Programme.REGION
	var normal := Programme.number(Progress.photos) if in_theatre else "%d / 18" % Progress.normal_count_for_zone(world_region)
	var devil := Programme.number(Progress.photos, true) if in_theatre else "%d / 12" % Progress.devil_count(world_region)
	for stat in [["首演" if in_theatre else "拍貼",normal,Collage.INK_BRASS],["小惡魔",devil,Collage.INK_CORAL],["遊園幣","%d"%Progress.coins,Collage.INK_BRASS]]:
		var stat_row := HBoxContainer.new()
		stat_row.add_theme_constant_override("separation",8)
		collection.add_child(stat_row)
		var stat_label := Paper.label(str(stat[0]),14,Paper.PAPER)
		stat_label.add_theme_color_override("font_color",Collage.INK)
		stat_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		stat_row.add_child(stat_label)
		var stat_value := Paper.label(str(stat[1]),14,stat[2])
		stat_value.add_theme_color_override("font_color",stat[2])
		stat_value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		stat_value.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		stat_row.add_child(stat_value)
	var nav_panel := PanelContainer.new()
	nav_panel.name="PauseMenuPanel"
	nav_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	nav_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	nav_panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	columns.add_child(nav_panel)
	# Two columns: four big keepsake cards, then a small stack of luggage tags.
	var actions := GridContainer.new()
	actions.name="PauseActions"
	actions.columns=2
	actions.size_flags_vertical=Control.SIZE_EXPAND_FILL
	actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("h_separation",16)
	nav_panel.add_child(actions)
	var board := Collage.Board.new()
	board.name="PauseCardBoard"
	board.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	board.size_flags_vertical=Control.SIZE_EXPAND_FILL
	actions.add_child(board)
	var stack := GridContainer.new()
	stack.name="PauseActionGrid"
	stack.columns=1
	stack.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	actions.add_child(stack)
	# Sized by importance and tilted every which way; the map's slot starts low
	# so the title's corner stays clear. Reading order: map, album, coat, ticket.
	var cards := [
		["島嶼地圖",_show_map,"PauseMapButton","map",Rect2(0.0,0.15,0.6,0.45),-7.0],
		["拍貼收藏",_show_album,"PauseAlbumButton","album",Rect2(0.63,0.0,0.37,0.52),8.0],
		["衣櫃換裝",_show_wardrobe,"PauseWardrobeButton","hanger",Rect2(0.0,0.62,0.37,0.38),-5.0],
		["繼續遊園  ·  Esc",_close,"PauseResumeButton","ticket",Rect2(0.4,0.6,0.6,0.4),10.0],
	]
	for index in range(cards.size()):
		var card: Array=cards[index]
		var button := Paper.button(str(card[0]),card[1],board)
		button.name=str(card[2])
		if index<3: button.tooltip_text=str(card[0])
		Collage.pin(board,button,card[4])
		Collage.dress(button,str(card[3]),index,"",Color(0,0,0,0),float(card[5]))
	var links := [
		["今日任務",_show_tasks,"PauseTasksButton","task"],
		["更多旅券",_show_ticket,"PauseTicketButton","ticket"],
		["遊園成就",_show_achievements,"PauseAchievementsButton","star"],
		["操作速查",_show_controls,"PauseControlsButton","book"],
		["切換時段",_show_time_panel,"PauseTimeButton","clock"],
		["設定與輔助",_show_settings,"PauseSettingsButton","gear"],
	]
	for entry in links:
		var button := _pause_action(stack,str(entry[0]),entry[1],str(entry[2]),str(entry[3]))
		button.tooltip_text=str(entry[0])
	if session==null and world_region=="welcome":
		var replay := _pause_action(stack,"重看船上序章",_show_boat_prologue,"PauseBoatPrologueButton","play")
		replay.tooltip_text="重看晚風號船上片刻，結束後回到原地。"
	if session!=null:
		var tutorial := _pause_action(stack,"本局圖解教學",func(): _open_tutorial(session.game_id,"session",session.assisted),"PauseTutorialButton","book")
		tutorial.tooltip_text="本局圖解教學"
	modal_footer.alignment=BoxContainer.ALIGNMENT_BEGIN
	modal_footer.add_child(Paper.icon("gear",18,Collage.SEA))
	var saved := Paper.label("進度會自動保存",16,Paper.TEAL)
	saved.name="PauseSavedStatus"
	modal_footer.add_child(saved)
	var spacer := Control.new()
	spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	modal_footer.add_child(spacer)
	var leave := Paper.button("儲存並離開",_quit_game,modal_footer)
	leave.name="PauseQuitButton"
	leave.custom_minimum_size=Vector2(180,0)
	Collage.dress(leave,"stamp",9,"",Collage.CREAM)
	(board.get_node("PauseResumeButton") as Button).grab_focus()

## One luggage tag on the pause menu's side stack; tags read after the cards.
func _pause_action(stack: GridContainer,label: String,callback: Callable,node_name: String,motif: String) -> Button:
	var button := Paper.button(label,callback,stack)
	button.name=node_name
	button.custom_minimum_size=Vector2(0,0)
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	Collage.dress(button,"tag",stack.get_child_count()+3,motif).set_band(40.0)
	return button

func _show_boat_prologue(first_run: bool = false) -> void:
	if session!=null or is_instance_valid(boat_stage) or quitting or changing_region or world_region!="welcome": return
	if modal_kind=="pause": _close()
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
	else:
		dialogue_panel.show()
		dialogue_panel.set_process_unhandled_key_input(true)
	overlay.hide()
	hud.hide()
	world.set_dialogue_hold(true)
	world.blocked=true
	if not partner.is_empty() and world_region == "welcome": encounter.arrange(world, partner)
	_render_dialogue()

func _render_dialogue() -> void:
	if dialogue_index>=dialogue.size():
		_finish_dialogue()
		return
	var line: Dictionary=dialogue[dialogue_index]
	if is_instance_valid(boat_stage):
		boat_stage.show_beat(dialogue_index,str(line.get("pose","idle")))
		dialogue_panel.cancel_button.text="直接下船"
		dialogue_panel.cancel_button.tooltip_text="不看了，直接下船" if boat_first_run else "不看了，回原地"
	elif not dialogue_skip_label.is_empty():
		dialogue_panel.cancel_button.text=dialogue_skip_label
		dialogue_panel.cancel_button.tooltip_text="回到這張照片" if is_instance_valid(album_memory) and dialogue_skip_label in ["略過", "回相簿"] else "跳過剩下的對話"
	else:
		dialogue_panel.cancel_button.text="結束對話"
		dialogue_panel.cancel_button.tooltip_text=""
	var speaker := str(line.get("speaker", "旁白"))
	var dialogue_text := str(line.get("text", ""))
	if line.has("text_key"):
		var text_args: Dictionary = line.get("text_args", {})
		dialogue_text=Localization.text(str(line.text_key), text_args)
	var actor_id := str(line.get("actor",STAGE_ACTOR_BY_SPEAKER.get(speaker,"")))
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
const MOOD_BY_EMOTE := {"!":"interact","!?":"interact","?":"interact","sweat":"interact","♪":"greet","♥":"greet"}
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
		world.blocked=session!=null
	if is_instance_valid(hud): hud.show()
	if cancelled:
		if cancel_callback.is_valid(): cancel_callback.call()
	elif callback.is_valid():
		callback.call()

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
	audio.play_sfx("interact")
	if is_instance_valid(world.field_games) and world.field_games.activate(id):
		if id.begins_with("toy:"): _errand_event("toy",id)
		return
	if is_instance_valid(thief) and thief.activate(id):
		return
	if is_instance_valid(island_events) and island_events.activate(id):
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
			"hotel:bell": _notice(place.ring_bell())
			"hotel:corridor": _notice(place.rustle_pages())
			"hotel:lost": _notice(place.browse_lost())
			"hotel:dream": _notice(place.fluff_dream())
		return
	if here=="sky":
		match id:
			"sky:wheel": _notice(place.push_wheel())
			"sky:balloon": _notice(place.tug_balloon())
			"sky:kites": _notice(place.fly_kites())
			"sky:photo": _notice(place.take_photo())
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
			"cinema:carpet": _notice(place.walk_carpet())
			"cinema:projector": _notice(place.change_reel())
			"cinema:flats": _notice(place.topple_flat())
			"cinema:crane": _notice(place.call_action())
		return
	if here=="garden":
		match id:
			"garden:louvers": _notice(place.switch_louvers())
			"garden:wetland": _notice("走木棧道穿過濕地床。北端接夜芽庭。")
			"garden:vine": _notice("沿原坡下葉臺。東側寬路也通往夜芽庭。")
			"garden:buds": _notice("夜晚能看到葉間的淡光。往南可返回日照窗。")
		return
	if here=="toy":
		match id:
			"toy:blocks": _notice("積木街北側通往維修台，往東可到車站岔道。")
			"toy:switch": _notice(place.switch_tracks())
			"toy:train": _notice(world.operate_train())
			"toy:repair": _notice(place.reset_train())
			"toy:tower": _notice(place.wind_tower())
		return
	if here=="circus":
		match id:
			"circus:mirrors": _notice("走近鏡子，會照出被拉長或壓扁的自己。兩端步道都可通行。")
			"circus:auditorium": _notice("沿中央通道向北可到砲彈安全墊。")
			"circus:shadow": _notice(place.switch_projection())
			"circus:mats": _notice("站進表演圈，聚光燈和鼓聲會跟著你。向南接觀眾席。")
		return
	if here=="nightmarket":
		if id.begins_with("game-") and Catalog.identity(id).get("zone", "") == here:
			_show_game_info(id)
		else:
			match id:
				"nightmarket:trade":
					place.cycle_market()
					_notice("攤街" + world.market_status() + "。通路照常開放。")
				"nightmarket:shelter":
					_notice("在雨棚下可以遮雨。從巷北的斜坡可到屋頂餐桌。")
				"nightmarket:rooftop":
					_notice("屋頂餐桌。順斜坡回去即可接回攤街環路。")
				"nightmarket:signs":
					_notice("招牌顯示" + world.market_status() + "。可在入口旁反覆切換。")
				"nightmarket:reset":
					place.reset_to_entry()
					_notice("已免費回到夜市入口。")
		return
	if here=="candy":
		if id.begins_with("game-") and Catalog.identity(id).get("zone","")=="candy":
			_show_game_info(id)
		elif id=="candy:temperature":
			place.cycle_temperature()
			_notice(place.temperature_label()+"；材料觀察不影響進度。")
		elif id=="candy:reset":
			place.reset_to_entry()
			_notice("已免費回到工廠入口。")
		elif id.begins_with("candy:info:"):
			_start_dialogue([{ "speaker":title, "text":"觀察冷、溫、熱三態的糖料形狀與黏度；觀察不授予拍貼或遊園幣。"+_candy_info_text()+"可隨時免費返回迎賓大道。" }],Callable())
		return
	if here=="harbor":
		if id.begins_with("game-"):
			_show_game_info(id)
		elif id=="harbor:tide":
			place.set_tide(not place.is_high_tide())
			_notice("漲潮：沙洲暫停通行，免費渡船照常。" if place.is_high_tide() else "退潮：沙洲開放，免費渡船照常。")
		elif id.begins_with("harbor:ferry:"):
			place.take_ferry(id)
		elif id.begins_with("harbor:info:"):
			_start_dialogue([{ "speaker":title, "text":_harbor_info_text() }],Callable())
		return
	if is_instance_valid(world.coastal_play) and world.coastal_play.activate(id):
		return
	if id.begins_with("game-"):
		_show_game_info(id)
	elif id=="arrival":
		_start_dialogue(story.intro_lines(),func(): Progress.intro_seen=true; Progress.save_progress(),func(): Progress.intro_seen=true; Progress.save_progress())
	elif id=="guide":
		if Progress.photos.has("photo-welcome-story-1"):
			_start_dialogue(_character_conversation("ticket"),Callable(),Callable(),"","ticket")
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
		_notice("夜晚亮起來了。" if world.night else "陽光回到島上了。")
	elif id.begins_with("coast:"):
		var discovery: Dictionary = world.coast_description(id)
		if not discovery.is_empty():
			_start_dialogue([{ "speaker":str(discovery.name), "text":str(discovery.text) }],Callable())
	elif id.begins_with("explore-"): _show_exploration(id)
	elif id==ClosingParty.POINT: _start_party()
	elif id.begins_with("gate:"):
		var data: Dictionary=world.park_data()
		for zone in data.zones:
			if zone.id==id.trim_prefix("gate:"):
				var body := _open(zone.name,"NEXT ADVENTURE","gate")
				body.add_child(Paper.label(zone.theme,25))
				if RegionRoutes.supports(zone.id):
					var threshold := RegionRoutes.threshold(zone.id)
					var remaining := maxi(threshold-Progress.normal_count(),0)
					body.add_child(Paper.label("入園資格：%d 張不同普通拍貼（不消耗）\n目前：%d 張\n%s" % [threshold,Progress.normal_count(),"已達資格，可前往%s。"%zone.name if remaining==0 else "還差 %d 張。"%remaining],22))
					if remaining==0:
						var travel := Paper.button("前往"+str(zone.name),_travel_to_region.bind(str(zone.id)),body)
						travel.name=RegionRoutes.travel_button(zone.id)
						travel.tooltip_text="%d 張不同普通拍貼即可前往；拍貼與遊園幣都不消耗，返回免費。" % threshold
				else:
					body.add_child(Paper.label("入園資格：%d 張不同普通拍貼（不消耗）\n目前：%d 張\n\n這座園區正在準備中。"%[zone.threshold,Progress.normal_count()],22))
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
		_notice("接下差事：%s　%s" % [Errands.title(region),Errands.step(region,0).goal])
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
			audio.play_sfx("success")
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
		var body := _open("公司通知", "AFTER HOURS", "party_invitation")
		var left := ClosingParty.missing(Progress)
		body.add_child(Paper.section_title("普通拍貼  %d / 60　　　十區報到  %d / 10" % [mini(60, Progress.normal_count()), 10 - left.size()]))
		body.add_child(Paper.label(ClosingParty.invitation(Progress), 21, Paper.TEAL))
		body.add_child(Paper.label("人數不足，相機不會動。拍貼不會扣。", 18))
		if not left.is_empty() and left[0] != "welcome" and Progress.normal_count() >= RegionRoutes.threshold(left[0]):
			Paper.button("前往" + RegionRoutes.title(left[0]), _travel_to_region.bind(left[0]), body)
		Paper.button("看看相簿", _show_album, body)
		_back(body)
		return
	_start_ensemble(ClosingPartyPanel.new(), "party")


func _open_bow() -> void:
	if world_region != Programme.REGION or modal_kind != "" or session != null: return
	if not Finale.ready(Progress):
		_practise_bow()
		return
	var body := _open("謝幕台", "REGISTER 312", "bow")
	var replay := Progress.photos.has(Finale.ID)
	body.add_child(Paper.section_title("名冊主機"))
	body.add_child(Paper.label("可以換背景重走，第一張不會被蓋掉。" if replay else "金星底下有風扇聲。它叫了你的員工編號。", 21, Paper.TEAL))
	var button := Paper.button("再走一次" if replay else "跟主機對帳", _start_finale, body)
	button.name = "StartCurtainCall"
	button.tooltip_text = "看紀錄，拍最後一張"
	var practise := Paper.button("只鞠個躬", _practise_bow, body)
	practise.name = "PractiseBow"
	practise.tooltip_text = "練習謝幕"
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
	ui.add_child(panel)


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
	audio.play_sfx("shutter")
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
		_notice("先去%s，再跟箭頭找%s。" % [RegionRoutes.title(stop.region), stop.spot])


func _try_postcard() -> bool:
	if quitting or changing_region or modal_kind != "" or session != null or _transition_busy():
		return false
	var stop := PostcardGuide.nearby(world, world_region)
	if stop.is_empty():
		return false
	var needed := RegionRoutes.threshold(world_region) - Progress.normal_count()
	if needed > 0:
		_notice("還差 %d 張拍貼才能合照。" % needed)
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
	audio.play_sfx("shutter")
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
	var notice := RegionalVisit.saved_notice(world_region) if stop.kind == "story" else "「%s」入冊。" % stop.title
	owner.show_print("重拍完成。第一張還在。" if replay else notice)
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
		_start_dialogue(lines, back_to_album, back_to_album, "回相簿")
		return
	if not from_album and Progress.normal_count() < RegionRoutes.threshold(region):
		_notice("拍滿 %d 張，才能在這裡合照。" % RegionRoutes.threshold(region))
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
			_notice("相機沒開。再找%s說一次。" % RegionalVisit.host_name(region))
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

func _take_region_story_photo() -> void:
	if quitting or modal_kind != "visit_photo" or not is_instance_valid(visit_photo_panel) or not visit_photo_panel.visible:
		return
	if visit_photo_from_album:
		audio.play_sfx("shutter")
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
	audio.play_sfx("shutter")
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
	_notice("重拍完成。第一張還在。" if replay else (Errands.saved_notice(region) if errand else RegionalVisit.saved_notice(region)))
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
	_notice("報到照入冊。拍滿六張，票票替你送件。")

func _character_conversation(character_id: String) -> Array:
	var conversation: Dictionary=story.conversation_for(character_id,_story_snapshot())
	last_conversation_id=str(conversation.get("id",""))
	return conversation.get("lines",[])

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
		"time_phase":TimeOfDay.normalize(Progress.settings.get("time_phase",TimeOfDay.DEFAULT_PHASE)),
	}

func _definition(id: String) -> Dictionary:
	return Catalog.find(id)


## Lighthouse sign: counts what the catalog actually delivers in the harbor.
func _harbor_info_text() -> String:
	var open := Catalog.definitions("harbor").size()
	var total := 12 # game-013..024 in the design catalogue
	var games := "碼頭%d款遊戲都已開放。" % open if open >= total else "已開放%d款遊戲，其餘%d款準備中。" % [open, total - open]
	return "沿環岸步道或搭免費渡船前往燈塔。潮汐鐘可預覽漲退潮；" + games

func _candy_info_text() -> String:
	var delivered := Catalog.definitions("candy").size()
	return "工廠遊戲已開放 %d / 12 款，其餘 %d 款準備中。" % [delivered,12-delivered]
func _show_game_info(id: String) -> void:
	_dispose_retake()
	var definition := _definition(id)
	if definition.is_empty():
		_notice("這個設施暫時休息中，先逛逛其他地方吧。")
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
	overlay.add_child(invitation)
	PaperMotion.fade_in(invitation,0.14)

func _show_game_rules(id: String) -> void:
	var definition := _definition(id)
	if definition.is_empty():
		_notice("這個設施暫時休息中，先逛逛其他地方吧。")
		return
	id=str(definition.id)
	var body := _open(str(definition.get("name",id)),RegionRoutes.title(Catalog.identity(id).get("zone","welcome"))+"  /  玩法與選項","game_rules")
	var entry_stamp := HBoxContainer.new()
	entry_stamp.add_theme_constant_override("separation",8)
	body.add_child(entry_stamp)
	entry_stamp.add_child(Paper.icon("ticket",23,Paper.CORAL))
	entry_stamp.add_child(Paper.label("免費重玩   ·   收藏不消耗",18,Paper.TEAL))
	var objective_card := Paper.card(body,Color("#fffaf0"),8)
	objective_card.name="GameRulesDetails"
	var notes := [
		{"kind":"goal","definition":definition},
		{"kind":"instructions","text":str(definition.get("instructions","依畫面提示操作。"))},
		{"text":"小惡魔："+str(definition.get("devil_hint","完成特殊互動。")),"color":Paper.TEAL},
		{"text":("參與操作後正常結算即可收藏普通拍貼，不限勝負；未操作或中途取消不收藏。" if definition.mode in ["sugar_bridge","cookie_mold","syrup_flood","jelly_trampoline","chocolate_etching"] else "正式遊玩自然結束即可收藏普通拍貼，不限勝負；中途取消不收藏。")+"小惡魔實際技巧以上方條件為準，也可免費補拍收藏。","color":Paper.INK},
		{"text":"輔助遊玩會放寬時間或判定，仍可收藏普通拍貼；小惡魔是否要求未開輔助，以上方條件為準。練習不記錄分數與收藏。","color":Paper.TEAL},
	]
	if bool(definition.get("arcade",false)):
		notes[3].text = "拿到銅牌就能收藏普通拍貼；沒拿到牌不收藏，可以馬上再玩。練習與中途離開不計。"
		notes[4].text = "輔助會放慢速度、放寬時機，仍可拿普通拍貼；小惡魔拍貼要未開輔助拿到金牌。"
	elif definition.mode == "cotton_wind":
		notes[3].text = "親自收絲至少 1 單位、移棒至少 6 單位、轉棒至少 0.5 弧度後，正式回合自然結算可收藏普通拍貼，包含逾時。練習或中途取消不發卡。也可免費補拍。"
		notes[4].text = "輔助降低熱風，放寬均勻與接絲判定。R 切換的 AI 只用另一支棒收自己的絲。仍要親手移棒、轉棒，挑戰小惡魔也要親自接回。"
		notes.append({"text":"轉棒補薄角，CV 越低表示繞棒越勻。左右移棒補薄段，讓三段重量接近。一般各段至少 12、8 格，CV ≤ 0.65、段重比 ≤ 1.35。輔助則為 12、7 格、0.8、1.5。","color":Paper.INK})
		notes.append({"text":"暫停、失焦或手指取消會停下移動及鎖定轉動，已收的絲保留。每個達標段 100 分，確認均勻加 100 分。有接回且通關再加 100 分，失誤扣 20 分。","color":Paper.TEAL})
	elif definition.mode == "bean_seesaw":
		notes[3].text = "移過踏板並開過兩邊料斗，正式回合自然結算即可取普通卡，包含逾時。練習與取消不發卡。完成雙盤同步才可按 F 提早結算。"
		notes[4].text = "同步窗為 0.43 秒。輔助加寬秤盤與側槽，並放寬至 0.64 秒。R 切換的 AI 只扶穩板端，放豆與回彈仍由玩家控制。"
	elif definition.mode == "ice_slide":
		notes[3].text = "冰糖確實滑過一格後，正式回合自然結算即可取普通卡，包含逾時。練習與取消不發卡。"
		notes[4].text = "輔助取消融化、延長回合並可撤銷上一步。R 切換 AI 停點預覽。兩種拍貼都能使用輔助取得。"
	elif definition.mode == "filling_press":
		notes[3].text = "確實壓住雙側模具後，正式回合自然結算可取普通拍貼。完成三層便通關，練習與取消不發卡。"
		notes[4].text = "輔助放寬合模與放開時間，點一下壓住，再點一次放開。AI 在封口拍隨左模補壓右模，回彈時仍由你點單側。"
	elif definition.mode == "paper_glide":
		notes[3].text = "投出紙機並飛離試飛台後，正式回合自然結算可取普通拍貼。通關需穿過兩窗及落籃。"
		notes[4].text = "輔助顯示首段軌跡、放寬窗籃判定並可飛行中收回。R 讓 AI 沿選定折線摺另一翼。"
	elif definition.mode == "bubble_lift":
		notes[3].text = "讓泡籃離台運行後，正式回合自然結算可取普通拍貼。完成三桶才通關。"
		notes[4].text = "輔助讓失效的泡籃緩降回收並放寬接收高度。R 在確認載重後，跟隨你的踩泵補力。"
	elif definition.mode == "stall_loadout":
		notes[3].text = "放妥過攤具，自然結算可收藏普通卡。五件固定且雙帶貼合後才能交車。"
		notes[4].text = "輔助不計時，仍須由玩家旋轉、承托、扣帶與清出湯鍋的滑行路線。"
	elif definition.mode == "sugar_lantern":
		notes[3].text = "實際接過糖線，自然結算可收藏普通卡。穩定提起完整燈獸才通關。"
		notes[4].text = "裂線可回熱補接。輔助回熱還可補糖，提燈仍須連齊、凝固並承重。"
	elif definition.mode == "cart_passing":
		notes[3].text = "正式回合有合法移車，自然結算可收藏普通卡。三車各自卸貨才通關。"
		notes[4].text = "輔助不限時並可撤回前一步；點側袋只向目標合法移一格。"
	elif definition.mode == "soup_tray":
		notes[3].text = "實際運送後自然結算可收藏普通卡。三碗都安全交到才通關。"
		notes[4].text = "輔助讓湯面更快安定。灑壞可按 R 重試這一碗，先前已交成果保留。"
	elif definition.mode == "umbrella_lights":
		notes[3].text = "實際轉傘接過光後，正式回合自然結算可收藏普通卡。四片亮起才通關。"
		notes[4].text = "輔助允許較寬角度。F 可選逐格轉傘，留白仍要轉動後煞停。"
	elif definition.mode == "pancake_fold":
		notes[3].text = "實際倒糊後，正式回合自然結算可收藏普通卡。完整包餡才通關。"
		notes[4].text = "輔助用斜紋標出薄區並防止焦化，仍要移勺補糊、凝固再包餡。"
	elif definition.mode == "banner_cart":
		notes[3].text = "實際推車前進後，正式回合自然結算可收藏普通卡。送達三幅才通關。"
		notes[4].text = "輔助會標出過檐淨空，仍須調整架高與側傾。遇到行人先煞車。"
	elif definition.mode == "scent_trail":
		notes[3].text = "取到香樣後，正式回合自然結算可收藏普通卡。找齊三攤才通關。"
		notes[4].text = "輔助擴大採樣角度。取到弱香後，R 可標出下一個上游路口。"
	elif definition.mode == "coin_bank_shot":
		notes[3].text = "實際投幣滑行後，自然結算可收藏普通卡。三孔都投進才通關。"
		notes[4].text = "輔助顯示首段走向，失手可補幣。R 只在你選中的斜板放下時調角。"
	elif definition.mode == "lantern_crossing":
		notes[3].text = "實際運燈後自然結算可收藏普通卡，指定四盞全掛上才通關。練習或中途離場不計。"
		notes[4].text = "輔助降低多餘擺幅並放寬低速對鉤。H 固定對端，仍可用燈擺避開牌角。"
	elif definition.mode == "skewer_grill":
		notes[3].text = "實際受熱後，正式回合自然結算可收藏普通卡。三串四面熟透上桌才通關。"
		notes[4].text = "輔助放寬焦前時間並暫停提示一次。R 的幫手只翻指定串，仍可用餘溫收火取小惡魔。"
	elif definition.mode == "rain_courier":
		notes[3].text = "實際送餐行走後，正式回合自然結算可收藏普通卡。送達三份才通關，練習或中途取消不計。"
		notes[4].text = "輔助延時、保溫並放寬滑遞時機。經過雨棚缺口時自動遮雨；挑戰小惡魔需親手撐傘護住滑過積水的餐盒。"
	elif definition.mode == "sugar_draw":
		notes[3].text = "實際拉出糖絲後，正式回合自然結算可取普通拍貼。完成三段才通關。"
		notes[4].text = "輔助放寬絲徑容差，斷絲時保留已完成段落。R 切換安全溫區加熱。"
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
		var button := Paper.button(("免費補拍" if attempted else "先練習再補拍")+("小惡魔" if devil else "普通卡"),action.bind(canonical,devil),retakes)
		button.name="KioskRetakeDevil" if devil else "KioskRetakeOrdinary"
	Paper.button("圖解教學",func(): _open_tutorial(id,"game_info",bool(Progress.settings.get("assist",false))),row)
	Paper.button("練習操作",func(): _launch_game(id,bool(Progress.settings.get("assist",false)),true),row)
	Paper.button("開始遊玩",func(): _request_game_start(id,bool(Progress.settings.get("assist",false))),row).grab_focus()
	Paper.button("輔助挑戰",func(): _request_game_start(id,true),row)
	_back(body)
	modal_footer.get_node("MenuBackButton").reparent(row)

func _render_game_rules_page(parent: VBoxContainer, entry: Dictionary, index: int) -> void:
	if entry.get("kind","")=="instructions":
		parent.add_child(Paper.section_title("操作方式",Paper.DEEP_TEAL))
		parent.add_child(Paper.label(str(entry.text),20))
	elif entry.get("kind","")=="goal":
		var definition: Dictionary=entry.definition
		parent.add_child(Paper.section_title("本局目標"))
		parent.add_child(Paper.label(str(definition.get("goal","完成挑戰")),22))
	else:
		_render_rules_note(parent,entry,index-2)

func _request_game_start(id: String, assist: bool) -> void:
	# Arcade games teach with their opening countdown; the lesson stays optional.
	if not bool(_definition(id).get("arcade",false)) and not Progress.has_seen_tutorial(id):
		_open_tutorial(id,"first_entry",assist)
		return
	_launch_game(id,assist)

func _launch_game(id: String, assist: bool, practice: bool = false) -> void:
	if quitting or changing_region: return
	var definition := _definition(id)
	if definition.is_empty():
		_notice("這個設施暫時無法開啟，請先逛逛其他地方。")
		return
	id=str(definition.id)
	if not _can_access_game(id): return
	if session != null: return
	if not practice or retake_practice_target.get("id","") != id:
		retake_practice_target.clear()
	_dispose_retake()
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
	session.help_requested.connect(func(game_id: String): _open_tutorial(game_id,"session",assist))
	session.note_played.connect(audio.play_note)
	session.feedback.connect(audio.play_gameplay_feedback)
	session.pause_changed.connect(audio.set_paused)
	if session.has_method("set_time_of_day"):
		session.set_time_of_day(TimeOfDay.normalize(Progress.settings.get("time_phase", TimeOfDay.DEFAULT_PHASE)))
	session.start(id,assist)
	if session == null or session.game_id != id or session.ended:
		_cancel_game(false)
		_notice("遊戲尚未開啟，請重新進入設施。")
		return
	if practice and session.has_method("set_practice_mode"):
		session.set_practice_mode(true)
	if not Progress.mark_game_attempted(id):
		if practice and retake_practice_target.get("id","") == id:
			_cancel_game(false)
			retake_practice_target.clear()
			_notice("嘗試紀錄尚未保存；免費補拍尚未開啟，請重新進入練習後重試。")
			return
		var message := "嘗試資格尚未保存；本局可繼續。補拍未開啟，下次進入可重試。"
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
	var body := _open(title.trim_prefix("查看"), "LITTLE DEVILS", "rift")
	var enter := RiftPass.mount(body, RiftCatalog.SHOWS[zone], Progress, _launch_rift)
	_back(body, "返回相簿  ·  Esc" if album_page >= 0 else "")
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
		_notice(str(rift.place)+"暫時打不開，請稍後再試。")
		return
	audio.play_context("game",str(rift.music))

func _grab_rift_shot(owner_id: int) -> void:
	await RenderingServer.frame_post_draw
	if session == null or session.get_instance_id() != owner_id: return
	if session.paused or not bool(session._driver_state.get("photo_ready", false)):
		rift_shot = null
		return
	rift_shot = get_viewport().get_texture().get_image()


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
		body.add_child(Paper.label("練習回合不保存。",20))
	elif cleared and bool(reward.get("first",false)):
		body.add_child(Paper.label(str(rift.kept)+"遊園幣 +%d"%int(reward.get("coins",0)),20,Paper.TEAL))
	elif cleared:
		body.add_child(Paper.label(str(rift.again)+"遊園幣 +%d"%int(reward.get("coins",0)),20,Paper.TEAL))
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
	_notice("連玩挑戰已放棄；隨時可以再來一趟。")

func _game_finished(result: Dictionary, saved_frames: Array[String] = [], saved_original_frames: Array[String] = [], story_notified: bool = false) -> void:
	if not marathon.is_empty():
		_marathon_round_finished(result)
		return
	var id := str(result.get("game_id",""))
	var practice := bool(result.get("practice",false))
	var success := bool(result.get("success",false))
	var ordinary_eligible := bool(result.get("ordinary_eligible",success)) and not practice
	var reward_saved := false
	var photos_saved := true
	if ordinary_eligible and DisplayServer.get_name()!="headless" and (saved_frames.is_empty() or saved_frames.size()<photo_frames.size() or saved_original_frames.size()<photo_original_frames.size()):
		# The completed session will draw its end overlay on the next frame. Keep
		# the most recent rendered gameplay image instead of photographing that UI.
		_append_photo_snapshot()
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
	var daily_coins := 0
	if not practice and _daily_picks().has(id):
		daily_coins=int(Progress.record_daily_pick_medal(id,ParkVariety.medal_of(result),ParkVariety.today()).coins)
	if success and not practice and reward_saved and not story_notified:
		story_notified=true
		_record_story_mission_event({"type":"minigame_result","id":id,"success":true,"practice":false})
	_cancel_game(false)
	audio.play_sfx("success" if result.get("success",false) else "miss")
	var definition := _definition(id)
	var result_title := "練習結束" if practice else ("過關，照片歸你" if result.get("success",false) else "沒過，攤子還開著")
	var body := _open(result_title,"本局紀錄  /  "+str(definition.get("name",id)),"result")
	var result_summary := HBoxContainer.new()
	result_summary.add_theme_constant_override("separation",8)
	body.add_child(result_summary)
	result_summary.add_child(Paper.icon("album",23,Paper.CORAL if practice else Paper.TEAL))
	var arcade_result := bool(result.get("score_summary",{}).get("arcade",false))
	var score_line := "練習分數 %d（不保存）"%int(result.get("score",0)) if practice else "本次成績 %d   ·   %s"%[int(result.get("score",0)),"輔助遊玩" if result.get("assisted",false) else "標準遊玩"]
	# An arcade result shows its one score on the medal card below.
	if arcade_result: score_line="練習回合（不保存）" if practice else ("輔助遊玩" if result.get("assisted",false) else "標準遊玩")
	var score_record := Paper.label(score_line,20)
	result_summary.add_child(score_record)
	# The record keeps its full text from the first frame (readers and checks
	# see the real score); it pops once instead of rolling (ART-76).
	if not arcade_result: PaperMotion.pop(score_record,1.12,0.32)
	if ordinary_eligible and reward_saved:
		var award := HBoxContainer.new()
		award.add_theme_constant_override("separation",8)
		body.add_child(award)
		award.add_child(Paper.icon("album",24,Paper.TEAL))
		award.add_child(Paper.label("普通拍貼已收藏",20,Paper.TEAL))
		if success and result.get("devil",false):
			award.add_child(Paper.icon("devil",24,Paper.CORAL))
			award.add_child(Paper.label("小惡魔也入鏡了",20,Paper.CORAL))
	elif ordinary_eligible:
		body.add_child(Paper.label("收藏尚未保存；請重試保存本局紀錄。",20,Paper.CORAL))
	if fresh_fail_sticker==id:
		var fail_note := Paper.label("失敗拍貼入冊！到收藏冊的「失敗拍貼」重播。",18,Paper.CORAL)
		fail_note.name="FailStickerSaved"
		body.add_child(fail_note)
	fresh_fail_sticker=""
	if daily_coins>0:
		var bonus := Paper.label("★ 今日推薦攤位：獎牌遊園幣加倍 +%d"%daily_coins,20,Paper.GOLD)
		bonus.name="DailyPickBonus"
		body.add_child(bonus)
	elif practice:
		body.add_child(Paper.label("練習不記分，也不給照片。",20,Paper.DEEP_TEAL))
	elif not arcade_result:
		var comment := Paper.label(Catalog.verdict_of(id,ParkVariety.medal_of(result) if success else 0),22)
		comment.name="ResultVerdict"
		body.add_child(comment)
	if ordinary_eligible and reward_saved and not photos_saved:
		body.add_child(Paper.label("拍貼已收藏，但本局照片尚未保存；請重試保存照片。",18,Paper.CORAL))
	if ordinary_eligible and (not reward_saved or not photos_saved):
		var retry := Paper.button("重試保存",_game_finished.bind(result,saved_frames,saved_original_frames,story_notified),modal_footer)
		retry.name="RetryGameSave"
	var qualification_text:=str(result.get("score_summary",{}).get("qualification_text",""))
	if not qualification_text.is_empty():
		var qualification:=Paper.label(qualification_text,17,Paper.TEAL)
		qualification.name="ResultQualification"
		qualification.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		qualification.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		body.add_child(qualification)
	var result_columns := HBoxContainer.new()
	result_columns.name="ResultColumns"
	result_columns.size_flags_vertical=Control.SIZE_EXPAND_FILL
	result_columns.add_theme_constant_override("separation",16)
	body.add_child(result_columns)
	var detail := VBoxContainer.new()
	detail.name="ResultScoreDetail"
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio=0.65
	result_columns.add_child(detail)
	var score_summary: Dictionary=result.get("score_summary",{})
	if arcade_result:
		_render_arcade_result(detail,score_summary)
	else:
		detail.add_child(Paper.section_title("得分明細"))
		var score_rows: Array=score_summary.get("rows",[])
		var rows: Array=[]
		for score_row in score_rows:
			if score_row is Dictionary: rows.append(score_row)
		if rows.is_empty(): rows.append({"label":"本局分數已顯示於上方。","empty":true})
		_content_pager(detail,"ResultScorePages",rows,_render_score_row,1)
	if not practice:
		var frames := GridContainer.new()
		frames.name="ResultPhotoFrames"
		frames.columns=2
		frames.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		frames.size_flags_vertical=Control.SIZE_EXPAND_FILL
		frames.add_theme_constant_override("h_separation",8)
		frames.add_theme_constant_override("v_separation",8)
		result_columns.add_child(frames)
		for i in range(4):
			var content := VBoxContainer.new()
			content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			content.size_flags_vertical=Control.SIZE_EXPAND_FILL
			frames.add_child(content)
			var thumbnail := TextureRect.new()
			thumbnail.name="ResultPhoto%d"%i
			thumbnail.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			thumbnail.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			thumbnail.size_flags_vertical=Control.SIZE_EXPAND_FILL
			if not saved_frames.is_empty(): thumbnail.texture=_photo_texture(saved_frames[mini(i,saved_frames.size()-1)])
			content.add_child(thumbnail)
			content.add_child(Paper.label("第 %d 格%s"%[i+1," · 未拍攝" if saved_frames.is_empty() else ""],16,Paper.TEAL))
	var again := Paper.button("再練一次" if practice else "再玩一次",func(): _launch_game(id,bool(result.get("assisted",false)),practice),modal_footer)
	var again_art := Collage.dress(again,"stamp",0,"play",Paper.CORAL)
	again.grab_focus()
	if not practice:
		# Stamp and confetti by medal; without one, a shrug and a swinging stamp.
		var medal_node := overlay.find_child("ArcadeResultMedal",true,false) as Control
		var tier := ParkVariety.medal_of(result) if success else 0
		if tier>0: CollageLife.celebrate(medal_node if medal_node!=null else overlay.find_child("AdaptiveMenuTitle",true,false) as Control,tier,medal_node)
		else: CollageLife.flop(overlay.find_child("CollageHeadline",true,false) as Control,again_art,medal_node)
	if practice and retake_practice_target.get("id","") == id:
		Paper.button("返回所選補拍",_request_retake.bind(id,bool(retake_practice_target.devil)),modal_footer).name="PracticeReturnRetake"
	if not practice:
		Paper.button("練習操作",func(): _launch_game(id,bool(result.get("assisted",false)),true),modal_footer)
		Paper.button("輔助重試",func(): _launch_game(id,true),modal_footer)
	# Every remaining result action is a cream stamp beside the coral one.
	for index in range(modal_footer.get_child_count()):
		var action := modal_footer.get_child(index) as Button
		if action!=null and not action.has_node("CollageArt"): Collage.dress(action,"stamp",index+1,"",Collage.CREAM)
	_back(body)

func _sync_finished_photo_thumbnails(result: Dictionary, saved_frames: Array[String], saved_original_frames: Array[String] = []) -> bool:
	if not bool(result.get("ordinary_eligible",result.get("success",false))) or bool(result.get("practice",false)):
		return false
	return Progress.attach_game_photo_frames(str(result.get("game_id","")),saved_frames,bool(result.get("success",false)) and bool(result.get("devil",false)),saved_original_frames)

func _show_album(album_region := "", devil_page := -1) -> void:
	_rift_album_page = -1
	var body := _open("一張照片，一點小事。","PHOTO COLLECTION","album")
	var book_script = load("res://game/ui/collection_book_panel.gd")
	var book = book_script.new()
	book.setup(Progress,definitions,TimeOfDay.PHASES,Callable(self,"_photo_texture"),world_region if album_region.is_empty() else album_region, devil_page)
	book.rift_requested.connect(_preview_album_rift)
	var door: Button = book.add_rift_door(modal_footer)
	book.postcard_pinned.connect(_pin_postcard)
	book.story_replay_requested.connect(_start_region_story_visit.bind(true))
	book.errand_replay_requested.connect(_start_region_story_visit.bind(true,true))
	book.retake_requested.connect(_request_retake)
	book.practice_requested.connect(_practice_for_retake)
	book.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	book.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(book)
	_back(body)
	if devil_page >= 0 and door.visible: door.grab_focus()

func _can_access_game(id: String) -> bool:
	var identity := Catalog.identity(id)
	if identity.is_empty(): return false
	var threshold := RegionRoutes.threshold(identity.zone)
	if Progress.normal_count() < threshold and Progress.current_region != identity.zone:
		_notice("%s還差 %d 張不同普通拍貼；先收藏迎賓大道，收藏不消耗。" % [RegionRoutes.title(identity.zone),threshold-Progress.normal_count()])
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
		_notice("這張卡已收藏，可到相簿查看原圖。")
		return
	if not Progress.has_attempted_game(id):
		var body := _open("先試一次，再留下這張照片。",photo_id,"retake_practice")
		body.add_child(Paper.label("先進入練習，隨時退出也能回來免費補拍。練習不自動發卡。",20))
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
		owner.set_capture_result(false,"照片不完整，請重新按下快門。")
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
		owner.set_capture_result(saved,"所選卡已收藏：補拍布景，未記為實際挑戰成績。" if saved else "照片或收藏尚未保存，請重試快門；不會重複發獎。")

func _show_tasks() -> void:
	if world_region!="welcome":
		var harbor_body := _open(_region_name()+"的差事",world_region.to_upper()+" QUESTS","tasks")
		if Errands.has(world_region):
			var errand_card := Paper.label(_errand_status(world_region),22)
			errand_card.name="ErrandStatus"
			harbor_body.add_child(errand_card)
		if world_region == Programme.REGION:
			harbor_body.add_child(Paper.label("主機鎖著八道。到後台看節目單，或回地面辦差事。", 22))
		else:
			harbor_body.add_child(Paper.label("選一個地點跟著箭頭走。到站按 R 或手把 X 開始。", 19, Paper.TEAL))
			for stop in PostcardStops.for_region(world_region):
				if stop.kind != "quest":
					continue
				var kept := Progress.photos.has(stop.id)
				var button := Paper.button("%s  ·  %s" % [stop.title, stop.spot], _pin_postcard.bind(stop.id), harbor_body)
				button.name = "Errand_" + str(stop.id)
				button.tooltip_text = "重看差事" if kept else "顯示方向"
				if kept:
					button.text += "  已收藏"
		Paper.button("免費返回迎賓大道",func(): _travel_to_region("welcome"),harbor_body)
		_back(harbor_body)
		return
	var body := _open("誰在找你","ISLAND QUESTS","tasks")
	body.add_child(Paper.label("差事辦到一半也會記著。",18,Paper.DEEP_TEAL))
	_content_pager(body,"TaskPages",["quest-001","quest-002"],_render_task_card,1)
	body.add_child(Paper.label("小角、阿浪在迎賓大道兩側。",18,Paper.TEAL))
	_back(body)

func _errand_status(region: String) -> String:
	var host := RegionalVisit.host_name(region)
	var step := Progress.errand_step(region)
	if Progress.photos.has(Errands.photo_id(region)): return "%s · 結案，合照在相簿。" % Errands.title(region)
	if not Progress.photos.has(RegionalVisit.photo_id(region)): return "先找%s報到。%s還有事沒說。" % [host,host]
	if step<0: return "%s在躲人。去找%s問清楚。" % [host,host]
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
	var card := Paper.card(parent,Color("#fffaf0"),6)
	card.name="Task_"+id
	card.add_child(Paper.section_title(str(quest.get("title",id))))
	card.add_child(Paper.label("%s  ·  進度 %d / 3"%["已完成" if step>=3 else "進行中" if step>0 else "尚未開始",step],18,Paper.DEEP_TEAL))
	Paper.button("%s差事"%["查看" if step>=3 else "接續" if step>0 else "開始"],func(): _show_quest(id),card)

func _render_rules_note(parent: VBoxContainer, note: Dictionary, index: int) -> void:
	var label := Paper.label(str(note.text),18,note.color)
	label.name="RulesNote%d"%index
	parent.add_child(label)

func _daily_picks() -> Array[String]:
	return ParkVariety.daily_picks(ParkVariety.today(),ParkVariety.opened_games(Progress.normal_count()))

func _mark_daily_picks() -> void:
	if is_instance_valid(world) and world.has_method("mark_daily_picks"): world.mark_daily_picks(_daily_picks())

func _daily_picks_line() -> Label:
	var names: Array[String]=[]
	for id in _daily_picks(): names.append(str(_definition(id).get("name",id)))
	var line := Paper.label("★ 今日推薦：%s　在這三攤拿獎牌，遊園幣加倍。"%"、".join(names),17,Paper.GOLD)
	line.name="DailyPicksLine"
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.tooltip_text="每級獎牌每天加倍一次。"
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
		await RenderingServer.frame_post_draw
		if not is_instance_valid(source) or source!=session or session.paused: return
		var thumbnail := _prepare_photo_thumbnail(_prepare_photo_original(get_viewport().get_texture().get_image()))
		var directory := _photo_directory()
		DirAccess.make_dir_recursive_absolute(directory)
		var path := directory+"/fail-%s.png"%game_id
		if thumbnail!=null and _save_bounded_photo_image(thumbnail,path): frame=path
	if Progress.record_fail_sticker(game_id,frame,state): fresh_fail_sticker=game_id

func _start_marathon() -> void:
	if session!=null: return
	var opened := ParkVariety.opened_games(Progress.normal_count(),true)
	if opened.is_empty():
		_notice("開放有街機小遊戲的園區後，就能挑戰連玩。")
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
	var body := _open("連玩挑戰 %d / %d"%[marathon.index,count],"MARATHON","marathon")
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
		var line := Paper.label("%d"%int(marathon.lines[tier]),18,ArcadeMedal.FACES[tier+1])
		line.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		line.autowrap_mode=TextServer.AUTOWRAP_OFF
		line.custom_minimum_size.x=72
		goals.add_child(line)
	if reached<3:
		var chase := Paper.label("再 %d 分拿%s"%[int(marathon.lines[reached])-int(marathon.total),ArcadeMedal.NAMES[reached+1]],18,Paper.TEAL)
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
	var body := _open("連玩挑戰完成","MARATHON","marathon_result")
	var detail := VBoxContainer.new()
	detail.name="MarathonResult"
	body.add_child(detail)
	_render_arcade_result(detail,{"medal":earned,"total":total,"verdict":["五攤跑完，口袋是空的。","五攤跑完，夠付晚餐。","有兩攤不准你再來。","五攤的老闆都認得你了。"][earned]})
	var best := Paper.label("最佳紀錄 %d 分%s　·　銅 %d　銀 %d　金 %d"%[int(record.best)," · 新紀錄！" if bool(record.new_best) else "",int(lines[0]),int(lines[1]),int(lines[2])],18,Paper.TEAL)
	best.name="MarathonBest"
	body.add_child(best)
	if int(record.coins)>0:
		var coins := Paper.label("首次獎牌 +%d 遊園幣"%int(record.coins),20,Paper.GOLD)
		coins.name="MarathonCoins"
		body.add_child(coins)
	elif not bool(record.saved):
		body.add_child(Paper.label("紀錄尚未保存；下次挑戰會再試一次。",18,Paper.CORAL))
	Paper.button("再挑戰一趟",_start_marathon,modal_footer).name="MarathonAgain"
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
	medal.custom_minimum_size=Vector2(112,160)
	card.add_child(medal)
	var words := VBoxContainer.new()
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	card.add_child(words)
	var rank := Paper.label(ArcadeMedal.NAMES[earned],26,ArcadeMedal.FACES[earned].lightened(0.25))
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

func _render_score_row(parent: VBoxContainer, row: Dictionary, index: int) -> void:
	var text := str(row.get("label","得分"))
	if bool(row.get("progress_only",false)):
		text+="  ·  %d 次"%int(row.get("count",0))
	elif not bool(row.get("empty",false)):
		text+="  ·  %d 分"%int(row.get("amount",0))
	var label := Paper.label(text,18)
	label.name="ResultScoreRow%d"%index
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label)

func _show_quest(id: String) -> void:
	var quest: Dictionary=story.quest_data(id)
	var step := int(Progress.quests.get(id,0))
	var quest_title := str(quest.get("title","")).strip_edges()
	if quest_title.is_empty(): quest_title="任務目標"
	var subtitle := "差事 · 結案" if step>=3 else "差事 · 第%d步 / 3"%(step+1)
	var body := _open(quest_title,subtitle,"quest")
	var mission: Dictionary=story.quest_mission_data(id)
	if step>=3:
		var outcome := str(mission.get("outcome","")).strip_edges()
		if not outcome.is_empty():
			body.add_child(Paper.label(outcome,22,Paper.DEEP_TEAL))
		body.add_child(Paper.label("結案。照片在相簿，帳在保人名下。",24))
		_back(body)
		return
	var steps: Array=mission.get("steps",[])
	if step < 0 or step >= steps.size():
		push_error("Story mission '%s' has no step at saved cursor %d." % [id, step])
		body.add_child(Paper.label("這件差事讀不到進度。先回園區。",20,Paper.CORAL))
		_back(body)
		return
	var data: Dictionary=steps[step]
	var prompt_card := Paper.card(body,Color("#fffaf0"),8)
	var step_title := str(data.get("title","")).strip_edges()
	if step_title.is_empty(): step_title="任務目標"
	prompt_card.add_child(Paper.section_title("第 %d 步  ·  %s"%[step+1,step_title]))
	prompt_card.add_child(Paper.label(str(data.get("goal","照上面寫的做。")),22))
	match str(data.get("kind","")):
		"photo": prompt_card.add_child(Paper.label("拍完指定合照，自動記一步。",18,Paper.TEAL))
		"observation": prompt_card.add_child(Paper.label("去看展示燈，或拍下對準的歡迎牆。",18,Paper.TEAL))
		"minigame_result": prompt_card.add_child(Paper.label("正式過關才算，練習不算。",18,Paper.TEAL))
		_: prompt_card.add_child(Paper.label("找他本人，按 E。",18,Paper.TEAL))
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
	if session==null and modal_kind=="":
		_notice(outcome)
	else:
		pending_story_notice=outcome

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
	var prompts := ["花壇的感應器跟著你轉。它在等你擺表情。","影子歪在框外面。轉燈座，看箭頭指哪裡。","長椅空一個位子。借用架上是小角的立牌，押金兩千。"]
	var choices := [["假笑，等它眨眼","翻白眼，等它眨眼"],["向左轉  ·  對準空框","向右轉  ·  看看影子"],["借一個小角立牌","給立牌戴帽子"]]
	var body := _open(titles[index-1],"DISCOVERY / 自由探索","explore")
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
			_notice("先擺表情。它一直在看。")
			return
		if index==2 and absf(stage.offset)>15:
			_notice("影子還沒進框，再轉。")
			return
		if index==3 and not stage.borrowed:
			_notice("先去借用架拿小角的立牌。")
			return
		if world.has_method("play_action"): world.play_action("photo")
		var photo_id := "photo-welcome-explore-%d" % index
		Progress.grant_photo(photo_id,{"pose":stage.pose})
		_record_story_mission_event({"type":"photo_collected","id":photo_id})
		audio.play_sfx("success")
		_close()
		_notice("拍貼入冊："+titles[index-1])
	,controls)
	_back(body)

func _show_achievements() -> void:
	var body := _open("那些「我做到了」的小瞬間。",world_region.to_upper()+"  /  "+_region_name()+"成就","achievements")
	var stamp_script = load("res://game/ui/achievement_stamp_book.gd")
	var stamp_book = stamp_script.new()
	stamp_book.setup(Progress,Catalog.definitions(world_region),world_region)
	stamp_book.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stamp_book.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(stamp_book)
	_back(body)

func _show_map() -> void:
	if world_region!="welcome":
		var harbor_body := _open(RegionRoutes.map_title(world_region),world_region.to_upper()+" MAP","map")
		var harbor_map = load("res://game/ui/harbor_map_panel.gd").new()
		var region_snapshot: Dictionary=region_world().map_snapshot()
		region_snapshot["daily_picks"]=_daily_picks()
		var errand_at := _errand_target(world_region)
		if errand_at.is_finite():
			region_snapshot["errand"]={"position":region_world().to_local(errand_at),"goal":str(Errands.step(world_region,Progress.errand_step(world_region)).goal)}
		harbor_map.setup(region_snapshot)
		harbor_body.add_child(harbor_map)
		if not Catalog.definitions(world_region).is_empty():
			var games_button := Paper.button("遊戲入口",_show_region_games,modal_footer)
			games_button.name="RegionGamesButton"
		if world_region in ["candy", "nightmarket", "circus", "toy", "garden", "hotel", "sky", "cinema", "theatre"]:
			var return_button := Paper.button("免費返回迎賓大道",_travel_to_region.bind("welcome"),modal_footer)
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
			return_button.tooltip_text="永久免費返回；不需要拍貼或遊園幣。"
		_back(harbor_body)
		return
	_show_island_map()

## The whole island with every district, its gates and where the walker stands.
func _show_island_map() -> void:
	var body := _open("迎賓大道地圖","ISLAND MAP","map")
	var map_script = load("res://game/ui/island_map_panel.gd")
	var map_panel = map_script.new()
	var park_data: Dictionary=world.park_data()
	map_panel.setup(park_data.get("zones",[]),definitions,Progress.normal_count(),world.points,world.player.global_position)
	map_panel.daily_picks=_daily_picks()
	if is_instance_valid(thief): map_panel.thief_area=thief.map_area()
	for region: String in Errands.regions():
		if _errand_target(region).is_finite(): map_panel.errand_marks.append(_errand_target(region))
	if is_instance_valid(island_events): map_panel.event_area=island_events.map_area()
	map_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(map_panel)
	var party_button := Paper.button("找閉園派對", _pin_party, modal_footer)
	party_button.name = "PinClosingParty"
	party_button.tooltip_text = "標記月影劇台的相機"
	_back(body)

func _show_region_games() -> void:
	var body := _open(_region_name()+" · 遊戲入口",world_region.to_upper()+" GAMES","region_games")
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
	var back := Paper.button("返回地圖 · Esc",_show_map,modal_footer)
	back.name="MenuBackButton"
	back.custom_minimum_size=Vector2(190,44)
	back.grab_focus()

func _show_settings() -> void:
	var body := _open("把這趟遊園，調成你的步調。","SETTINGS","settings")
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
	var body := _open("把海風穿在身上。","WARDROBE  /  裁縫店","wardrobe")
	wardrobe_panel=WardrobePanel.new()
	wardrobe_panel.open(self,body)

func _notice(message: String) -> void:
	toast.text=message
	toast.visible=not message.is_empty()
	# Shrink the ticket to the wrapped message instead of a fixed slab.
	toast.size.y=0.0
	if not message.is_empty():
		PaperMotion.pop(toast,1.08)
		PaperMotion.flash(toast,PaperMotion.GAIN_TINT,0.5)
		var note: Node = toast.get_node_or_null("CollageBacking")
		if note != null: note.fly_in(0.0)
	var timer := get_tree().create_timer(3.5)
	timer.timeout.connect(func(): if is_instance_valid(toast) and toast.text==message: toast.text=""; toast.visible=false)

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
		{"speaker":"怪盜","text":"……三次。你那年也追了我三次。","cue":{"emote":"…"}},
		{"speaker":"怪盜","text":"東西還你。氣球、帽子、魚、招牌，裡面各有一顆鏡頭。","cue":{"frame":"two","zoom":0.7}},
		{"speaker":"怪盜","text":"面具你拿去。戴著，門口那個很有禮貌的就認不出你。","mood":"interact","cue":{"emote":"!","hold":0.4}},
		{"speaker":"主角","text":"那你戴什麼？","cue":{"emote":"?","emote_on":"player"}},
		{"speaker":"怪盜","text":"","pantomime":true,"cue":{"emote":"sweat","hold":0.9}},
		{"speaker":"旁白","text":"「我的臉早就有人在用了。」他說完就不見了。面具收進成就頁，背面有字。","cue":{"frame":"wide"}},
	],Callable())

func _achievement_toast(id: String) -> void:
	var label := ""
	if id.begins_with("ACH_GAME_"):
		label=str(_definition("game-%03d"%int(id.trim_prefix("ACH_GAME_"))).get("name","小遊戲"))+"的第一張照片"
	else:
		label={"ACH_WELCOME_CLEAR":"迎賓普通遊戲拍貼全收藏","ACH_WELCOME_DEVILS":"迎賓小惡魔全收藏","ACH_ALL_DEVILS":"全島小惡魔全收藏",TimeOfDay.ACHIEVEMENT_ALL_POSTCARDS:"四時留影",Progress.THIEF_ACHIEVEMENT:"怪盜的面具"}.get(id,"新的旅途紀念")
	_notice("成就解鎖  ✦  "+label)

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
	_launch_game("game-011",false)
	await get_tree().create_timer(1.2).timeout
	for key in [KEY_1,KEY_2,KEY_2,KEY_3,KEY_2,KEY_4]:
		var pressed := InputEventKey.new()
		pressed.keycode=key
		pressed.pressed=true
		Input.parse_input_event(pressed)
		await get_tree().process_frame
		pressed=InputEventKey.new()
		pressed.keycode=key
		pressed.pressed=false
		Input.parse_input_event(pressed)
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	if modal_kind!="result" or not Progress.photos.has("photo-welcome-game-11"):
		await _abort_capture("Native photo result verification failed")
		return
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-result.png"): return
	_show_album()
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	if not await _capture_or_abort("pm/Snapland-art/images/ART-6-album-earned.png"): return
	_close()
	print("CAPTURE PASS: native GPU views saved")
	await _quit_game()


func _sample_photo() -> void:
	if DisplayServer.get_name()=="headless": return
	var source_session := session
	await RenderingServer.frame_post_draw
	if not is_instance_valid(source_session) or session!=source_session or session.ended or session.paused or is_instance_valid(tutorial_panel): return
	_append_photo_snapshot()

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
	staged.store_buffer(encoded)
	staged.flush()
	var error := staged.get_error()
	staged.close()
	var file_size := -1
	if FileAccess.file_exists(temporary):
		var saved_file := FileAccess.open(temporary, FileAccess.READ)
		if saved_file != null:
			file_size = saved_file.get_length()
			saved_file.close()
	if error == OK and file_size >= 45 and file_size <= 16 * 1024 * 1024:
		error=DirAccess.rename_absolute(temporary,path)
	if error != OK or file_size < 45 or file_size > 16 * 1024 * 1024:
		if FileAccess.file_exists(temporary):
			DirAccess.remove_absolute(temporary)
		push_warning("Cannot save bounded original photo: " + path)
		return false
	return true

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
	banner.position=Vector2(24,20)/scale_factor
	banner.custom_minimum_size=Vector2(320,48)/scale_factor
	banner.size=banner.get_combined_minimum_size().max(banner.custom_minimum_size)
	ticket_button.offset_left=-222.0/scale_factor
	ticket_button.offset_right=-24.0/scale_factor
	ticket_button.offset_top=24.0/scale_factor
	ticket_button.offset_bottom=72.0/scale_factor
	ticket_button.custom_minimum_size=Vector2(198,48)/scale_factor
	var ticket_extent := ticket_button.get_combined_minimum_size().max(Vector2(198,48)/scale_factor)
	ticket_button.offset_left=ticket_button.offset_right-ticket_extent.x
	ticket_button.offset_bottom=ticket_button.offset_top+ticket_extent.y
	var stub_extent := premiere_stub.get_combined_minimum_size().max(Vector2(198,46)/scale_factor)
	premiere_stub.offset_right=ticket_button.offset_right
	premiere_stub.offset_left=premiere_stub.offset_right-stub_extent.x
	premiere_stub.offset_top=ticket_button.offset_bottom+10.0/scale_factor
	premiere_stub.offset_bottom=premiere_stub.offset_top+stub_extent.y
	quest_label.position=Vector2(28,80)/scale_factor
	quest_label.size=Vector2(376,48)/scale_factor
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
	if kind=="pause": return Vector2(1040,620)
	if kind=="ticket": return Vector2(1060,560)
	# Shorter than the window so the album's stamped title has room above it.
	if kind=="album": return Vector2(1200,660)
	if kind=="rift": return Vector2(908, 554)
	if kind=="time": return Vector2(1000,650)
	if kind=="wardrobe": return Vector2(1080,650)
	if kind=="tasks": return Vector2(1040,650)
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
	if header!=null: header.custom_minimum_size.y=(40.0 if compact else 56.0)/scale_factor
	if footer!=null: footer.custom_minimum_size.y=0.0 if footer.get_child_count()==0 else (44.0 if compact else 64.0)/scale_factor
	var menu_margin := overlay.find_child("AdaptiveMenuMargin",true,false) as MarginContainer
	if menu_margin!=null:
		for side in ["top","bottom"]: menu_margin.add_theme_constant_override("margin_"+side,4 if compact else 10)
	var menu_shell := overlay.find_child("AdaptiveMenuShell",true,false) as VBoxContainer
	if menu_shell!=null: menu_shell.add_theme_constant_override("separation",4 if compact else 8)
	var eyebrow := overlay.find_child("AdaptiveMenuEyebrow",true,false) as Label
	if eyebrow!=null: eyebrow.visible=not compact
	var title_label := overlay.find_child("AdaptiveMenuTitle",true,false) as Label
	if title_label!=null and compact and modal_kind=="pause":
		title_label.add_theme_font_size_override("font_size",ceili(18.0*Paper.text_scale()/scale_factor))
	var panel := overlay.find_child("AdaptiveMenuPanel",true,false) as Control
	if panel!=null: _layout_open_panel(panel)
	call_deferred("_fit_modal_viewport")
	var pause_actions := overlay.find_child("PauseActions",true,false) as GridContainer
	if pause_actions!=null:
		pause_actions.columns=2
		var stack := pause_actions.find_child("PauseActionGrid",true,false) as GridContainer
		if stack!=null:
			# Tags overlap a little on paper; their hit areas keep a hairline gap so a
			# fitted (scaled) menu cannot round them into each other.
			stack.add_theme_constant_override("v_separation",1 if compact else 2)
			for button in stack.get_children():
				if button is Button: button.custom_minimum_size.y=(44.0 if compact else 64.0)/scale_factor
	var title_clearance := overlay.find_child("PauseTitleClearance",true,false) as Control
	if title_clearance!=null: title_clearance.custom_minimum_size.y=(34.0 if compact else 60.0)/scale_factor
	var pause_status := overlay.find_child("PauseIslandStatus",true,false) as Control
	if pause_status!=null: pause_status.visible=not (compact and tall_text)
	var portrait := overlay.find_child("PausePlayerPortrait",true,false) as TextureRect
	if portrait!=null:
		var portrait_height := 82.0 if compact or tall_text else 150.0
		portrait.custom_minimum_size=Vector2(portrait_height*0.82,portrait_height)
	var pause_area := overlay.find_child("PauseCurrentArea",true,false) as Label
	if pause_area!=null and compact:
		pause_area.add_theme_font_size_override("font_size",ceili(14.0*Paper.text_scale()/scale_factor))
	var pause_phase := overlay.find_child("PauseCurrentPhase",true,false) as Label
	if pause_phase!=null and compact:
		pause_phase.add_theme_font_size_override("font_size",ceili(14.0*Paper.text_scale()/scale_factor))
	var pause_collection := overlay.find_child("PauseCollectionStatus",true,false) as Control
	if pause_collection!=null: pause_collection.visible=not compact and not tall_text
	var pause_saved := overlay.find_child("PauseSavedStatus",true,false) as Control
	if pause_saved!=null: pause_saved.visible=not (compact and tall_text)
	var chart := overlay.find_child("IslandChartCanvas",true,false)
	if chart!=null and chart.get_parent().get_parent().has_method("_layout_map_buttons"):
		chart.get_parent().get_parent().call_deferred("_layout_map_buttons")

func _layout_open_panel(panel: Control) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var scale_factor := Paper.physical_scale(overlay)
	var preferred := _menu_preferred_size(modal_kind)
	var width := minf(preferred.x/scale_factor,viewport_size.x-36.0/scale_factor)
	var height := minf(preferred.y/scale_factor,viewport_size.y-36.0/scale_factor)
	# Stamp pages need the available logical height, including fixed navigation.
	if modal_kind=="achievements": height=viewport_size.y-36.0/scale_factor
	# CenterContainer owns the panel geometry; its minimum is the desired shell
	# extent, while real content minima remain visible to Godot's layout system.
	panel.custom_minimum_size=Vector2(width,height)

const TICKET_SLOTS := [Rect2(0.0,0.0,0.38,0.34),Rect2(0.4,0.04,0.27,0.28),Rect2(0.69,0.0,0.31,0.31),Rect2(0.02,0.37,0.27,0.28),Rect2(0.31,0.35,0.38,0.31),Rect2(0.71,0.38,0.27,0.28),Rect2(0.03,0.7,0.44,0.3),Rect2(0.5,0.69,0.48,0.31)]
const TICKET_TILTS := [-4.0,3.0,-2.0,2.5,-3.5,4.0,-2.5,3.0]

func _show_ticket() -> void:
	var body := _open("航海旅券",world_region.to_upper()+"  /  "+_region_name()+"遊園指南","ticket")
	if world_region=="candy":
		body.add_child(Paper.label(_candy_info_text()+"溫度台可觀察材料三態，不影響進度。",18,Paper.TEAL))
	elif world_region=="nightmarket":
		var note := Paper.label("入口可和阿浪合照。攤街、雨棚和屋頂都有遊戲，共開放 %d / 12 款。" % Catalog.definitions("nightmarket").size(),18,Paper.TEAL)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	elif world_region=="circus":
		var note := Paper.label("西側是鏡廊，東側是影子台。入口旁有大頭貼機，共開放 %d / 12 款遊戲。" % Catalog.definitions("circus").size(),18,Paper.TEAL)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	elif world_region=="toy":
		var note := Paper.label("入口東側找阿浪合照。車站可換岔道，西北側維修台可重置列車。共開放 %d / 12 款遊戲。" % Catalog.definitions("toy").size(),18,Paper.TEAL)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	elif world_region=="garden":
		var note := Paper.label("日照窗旁可和票票合照，也能先轉百葉選光。東側坡道上葉臺，外側寬路可繞行。共開放 %d / 12 款遊戲。" % Catalog.definitions("garden").size(),18,Paper.TEAL)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
	var variety := HBoxContainer.new()
	variety.name="ParkVarietyRow"
	variety.add_theme_constant_override("separation",12)
	body.add_child(variety)
	var picks_line := _daily_picks_line()
	picks_line.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	variety.add_child(picks_line)
	picks_line.add_theme_color_override("font_color",Collage.INK)
	Collage.backing(picks_line,"note",2,Color("#ecd5a4"),6.0)
	var best := int(Progress.field_records.get(ParkVariety.MARATHON_RECORD,{}).get("best",0))
	var marathon_button := Paper.button("連玩挑戰"+(" · 最佳 %d"%best if best>0 else ""),_start_marathon,variety)
	marathon_button.name="MarathonStartButton"
	marathon_button.tooltip_text="隨機五款街機，回合減半，比總分。"
	Collage.dress(marathon_button,"stamp",1,"star",Paper.BRASS)
	# Destination stubs of different sizes in three loose rows, in reading order.
	var groups := Collage.Board.new()
	groups.name="TicketNavigation"
	groups.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	groups.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(groups)
	var lesson_label: String = {"candy":"工廠圖解教學","nightmarket":"夜市圖解教學","circus":"馬戲團圖解教學","toy":"玩具城圖解教學","garden":"溫室圖解教學","hotel":"旅館圖解教學","sky":"雲端圖解教學","cinema":"影城圖解教學","theatre":"劇場圖解教學"}.get(world_region,"園區圖解教學")
	var entries := [
		["島嶼地圖",_show_map,"探索島嶼","map"], ["今日任務",_show_tasks,"探索島嶼","task"],
		["拍貼收藏本",_show_album,"收藏記錄","album"], ["遊園成就",_show_achievements,"收藏記錄","star"],
		["衣櫃與服飾店",_show_wardrobe,"整裝出發","hat"], ["切換時段",_open_time_panel_from_ticket,"遊園安排","clock"],
		["設定與輔助",_show_settings,"遊園安排","gear"], [lesson_label,_show_region_tutorial,"操作速查","book"],
	]
	for index in range(entries.size()):
		var entry: Array=entries[index]
		var button := Paper.button(str(entry[0]),entry[1],groups)
		button.name="TicketAction%d"%index
		button.tooltip_text=str(entry[2])
		Collage.pin(groups,button,TICKET_SLOTS[index])
		Collage.dress(button,"stub",index+2,str(entry[3]),Color(0,0,0,0),TICKET_TILTS[index])
	var help := Paper.label("WASD 移動　E 互動　P 拍照　Esc 暫停",16,Paper.TEAL)
	help.name="TicketQuickHelp"
	body.add_child(help)
	_back(body)

func _show_region_tutorial() -> void:
	var lessons: Dictionary = {"candy":["工廠圖解教學","CandyTutorial"],"nightmarket":["夜市圖解教學","NightmarketTutorial"],"circus":["馬戲團圖解教學","CircusTutorial"],"toy":["玩具城圖解教學","ToyTutorial"],"garden":["溫室圖解教學","GardenTutorial"],"hotel":["旅館圖解教學","HotelTutorial"],"sky":["雲端圖解教學","SkyTutorial"],"cinema":["影城圖解教學","CinemaTutorial"],"theatre":["劇場圖解教學","TheatreTutorial"]}
	if not lessons.has(world_region):
		_open_tutorial("park","ticket")
		return
	var prefix: String = lessons[world_region][1]
	var body := _open(str(lessons[world_region][0]),world_region.to_upper()+" / 已開放遊戲","region_tutorials")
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

func _show_controls() -> void:
	var body := _open("操作速查","PARK CONTROLS","controls")
	body.add_child(Paper.section_title("移動與互動"))
	body.add_child(Paper.label("移動：WASD／方向鍵　·　按住 Shift 慢走　·　互動：E　·　招呼：F　·　拍照：P",20))
	body.add_child(Paper.label("衣櫃：C　·　時段：T　·　旅券：M　·　暫停：Esc",20))
	_back(body)

func _append_photo_snapshot() -> void:
	if DisplayServer.get_name()=="headless" or session==null: return
	var snapshot := get_viewport().get_texture().get_image()
	if snapshot==null or snapshot.is_empty():
		push_warning("Could not capture gameplay photo for "+str(session.game_id))
		return
	_append_photo_image(snapshot)

func _append_photo_image(snapshot: Image) -> void:
	var original := _prepare_photo_original(snapshot)
	if original == null or original.is_empty():
		return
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
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Tall scripts at large text sizes can still outgrow a small window after
		# every compact rule; shrink the whole sheet around the screen centre as a
		# last resort. The centre is scaled, not the panel: containers reset their
		# children's scale on every sort.
		# Pinned cards can sit outside their panel, so measure what is actually drawn.
		# Only the pause sheet needs this; other pages keep their stable geometry.
		var to_local := center.get_global_transform().affine_inverse()
		var drawn := Rect2()
		for node in (center.find_children("*","Control",true,false) if modal_kind=="pause" else []):
			var control := node as Control
			if control.is_visible_in_tree() and control.size!=Vector2.ZERO:
				var rect := to_local*control.get_global_rect()
				drawn=rect if drawn.size==Vector2.ZERO else drawn.merge(rect)
		var margin := 6.0
		var limit := center.size
		var fit := 1.0
		if drawn.size!=Vector2.ZERO and not Rect2(Vector2.ZERO,limit).grow(1.0).encloses(drawn):
			fit=minf(0.99,minf((limit.x-margin*2.0)/drawn.size.x,(limit.y-margin*2.0)/drawn.size.y))
		var pivot := center.size*0.5
		if fit<1.0:
			# Pick the pivot per axis so the scaled drawing lands inside [margin, limit-margin].
			for axis in 2:
				var low := (margin-fit*drawn.position[axis])/(1.0-fit)
				var high := (limit[axis]-margin-fit*drawn.end[axis])/(1.0-fit)
				pivot[axis]=(low+high)*0.5
		center.pivot_offset=pivot
		center.scale=Vector2.ONE*fit
