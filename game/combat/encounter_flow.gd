extends Node
## Runs one fight from the island and back: freeze the frame, put the island to
## sleep, burn into the arena, fight, bank the result, wake the island exactly
## as it was. Every way out (win, loss, leaving, an error) ends in `_wake`.

const Session = preload("res://game/combat/combat_session.gd")
const Cut = preload("res://game/combat/encounter_cut.gd")
const Results = preload("res://game/combat/combat_results.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Contracts = preload("res://game/combat/data/contracts.gd")
const Ledger = preload("res://game/combat/refit_ledger.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const BossPhotos = preload("res://game/combat/data/boss_photos.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const Bench = preload("res://game/combat/bench/refit_bench.gd")
const StaffDorm = preload("res://game/combat/bench/staff_dorm.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const RegionRoutes = preload("res://game/core/region_routes.gd")
const MODAL := "combat"
## An arena that is not ready by now is given up instead of holding the screen.
const LOAD_LIMIT := 12.0

signal finished(outcome: Dictionary)

var main: Node
var director: Node3D
var cut: Cut
var fight: Session
var results: Results
var bench: Bench
var active := false
## Runs fights without a person (tests and captures): callable(model).
var autopilot := Callable()

var _id := ""
var _contract := ""
var _board := false
var _at := Vector3.INF
var _waited := 0.0
var _slept := false
var _income := Vector2i.ZERO
## The best moment of the boss fight that was just won, and the task that writes it
## beside the kept one while the last blow is still ringing out.
var _picture: Image
var _writing := -1
var _staged := false


static func attach(owner_main: Node, encounter_director: Node3D) -> Node:
	var flow: Node = new()
	flow.name = "EncounterFlow"
	flow.main = owner_main
	owner_main.add_child(flow)
	flow.bind(encounter_director)
	Progress.changed.connect(flow._look_for_income, CONNECT_DEFERRED)
	return flow


func bind(encounter_director: Node3D) -> void:
	director = encounter_director
	StaffDorm.attach(main.world, open_bench)
	if is_instance_valid(director): director.encounter_requested.connect(func(id: String, opening: String, at: Vector3) -> void: begin(id, opening, at))


## Medals and devil shots pay in film and parts. Shown once the player is back
## on his feet, so it never covers a game's own result.
func _look_for_income() -> void:
	var earned: Vector2i = Progress.claim_refit_income()
	if earned == Vector2i.ZERO: return
	_income += earned
	# The numbers were written before this was counted.
	main._refresh_collection_labels()


func _process(delta: float) -> void:
	if _income != Vector2i.ZERO and not active and main.modal_kind == "" and main.session == null and main.hud.visible:
		var gains := PackedStringArray()
		if _income.y > 0: gains.append("底片 +%d" % _income.y)
		if _income.x > 0: gains.append("零件 +%d" % _income.x)
		# Counted all the same; it is only not mentioned before there is a use for it.
		if Progress.has_feature("film"): main._tell(_film_words("　".join(gains)))
		_income = Vector2i.ZERO
	if not active or not is_instance_valid(fight) or not is_instance_valid(cut): return
	# Once the card is up the room is quiet again; the score only leaves with the player.
	main.audio.set_fight(fight.heat(), fight.has_boss())
	if cut.mode == Cut.Mode.FREEZE and not cut.arena_ready:
		_waited += delta
		if _waited > LOAD_LIMIT:
			push_warning("The arena for '%s' did not load; returning to the island." % _id)
			_wake()


## What film is for, until the player has spent some on a stamp.
func _film_words(gains: String) -> String:
	var film := int(Progress.refit.film)
	if _income.y <= 0 or not Progress.refit.stamps.is_empty(): return gains
	if film >= Ledger.STAMP_FILM: return gains + "。底片有 %d 格了，可以在拍貼機換一個印章。" % film if film - _income.y < Ledger.STAMP_FILM else gains
	return gains + "。存到 %d 格，就可以在拍貼機換一個印章。" % Ledger.STAMP_FILM if film == _income.y else gains


## `contract` or `board` marks a fight chosen from the wall: it can be retried
## and never costs anything on the island.
func begin(id: String, opening := "", at := Vector3.INF, contract := "", board := false) -> bool:
	var encounter := Encounters.get_encounter(id)
	if active or encounter.is_empty() or not is_instance_valid(main) or not is_instance_valid(main.world): return false
	if main.quitting or main.changing_region or main.session != null or (main.modal_kind != "" and not board): return false
	active = true
	_id = id
	_contract = contract
	_board = board
	_at = at
	_waited = 0.0
	if not opening.is_empty(): encounter["opening"] = opening
	if Contracts.TABLE.has(contract): encounter["twists"] = Contracts.TABLE[contract].twists
	encounter["name"] = _title()
	encounter["seed"] = randi()
	if not is_instance_valid(cut):
		cut = Cut.new()
		cut.opened.connect(_start)
	if cut.get_parent() == null: main.ui.add_child(cut)
	main.audio.play_sfx("encounter_snap")
	if board or DisplayServer.get_name() == "headless": _cross(encounter)
	else: _snap(encounter)
	return true


## The photo that burns away shows the park, not the signs and hints over it.
## They leave the screen one frame early and the photo covers their place, so
## nothing comes back in between and the park is not drawn twice.
func _snap(encounter: Dictionary) -> void:
	main.world.blocked = true
	main.ui.hide()
	await RenderingServer.frame_post_draw
	if not is_instance_valid(main) or not is_inside_tree(): return
	main.ui.show()
	_cross(encounter)


func _cross(encounter: Dictionary) -> void:
	cut.freeze(_screen(), _walker_on_screen(), _quick())
	_sleep()
	_open(encounter)


func _title() -> String:
	if Contracts.TABLE.has(_contract): return str(Contracts.TABLE[_contract].name)
	var row: Dictionary = Encounters.TABLE[_id]
	if row.has("boss"): return str(Enemies.body(row.boss).name)
	return str(Arenas.row(str(row.arena)).name)


func _quick() -> bool:
	return bool(Progress.settings.get("reduced_motion", false)) or not bool(Progress.settings.get("combat_intro", true))


func _screen() -> Image:
	if DisplayServer.get_name() == "headless": return Image.create_empty(16, 9, false, Image.FORMAT_RGBA8)
	return main.get_viewport().get_texture().get_image()


func _walker_on_screen() -> Vector2:
	var camera: Camera3D = main.world.camera
	if not is_instance_valid(camera) or not is_instance_valid(main.world.player): return Vector2(0.5, 0.5)
	var size: Vector2 = Vector2(camera.get_viewport().get_visible_rect().size)
	return (camera.unproject_position(main.world.player.global_position + Vector3(0, 0.9, 0)) / size).clamp(Vector2.ZERO, Vector2.ONE)


func options() -> Dictionary:
	var settings: Dictionary = Progress.settings
	return {
		"teach": Progress.refit.best.is_empty(),
		"modules": Progress.refit.worn.duplicate(), "names_known": int(Progress.refit.names),
		"half_damage": bool(settings.get("combat_half_damage", false)), "long_warning": bool(settings.get("combat_long_warning", false)),
		"auto_combo": bool(settings.get("combat_auto_combo", false)), "calm": bool(settings.get("reduced_motion", false)), "quality": str(settings.get("graphics_quality", "high")),
		"hour": str(settings.get("time_phase", "noon")),
	}


func _open(encounter: Dictionary) -> void:
	fight = Session.new()
	fight.theme = Paper.theme()
	main.ui.add_child(fight)
	fight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cut.move_to_front()
	fight.autopilot = autopilot
	fight.warmed.connect(func() -> void: cut.arena_ready = true)
	fight.ended.connect(_ended)
	fight.developed.connect(_developed)
	fight.prepare(encounter, options())


func _start() -> void:
	if is_instance_valid(fight): fight.start()


# --- the island sleeps -------------------------------------------------------------

func _sleep() -> void:
	if _slept: return
	_slept = true
	main.overlay.hide()
	main.modal_kind = MODAL
	main.hud.hide()
	main.world.blocked = true
	main.world.hide()
	main.world.set_process(false)
	main.world.process_mode = Node.PROCESS_MODE_DISABLED
	main.get_viewport().disable_3d = true


func _wake() -> void:
	if is_instance_valid(bench): bench.queue_free()
	bench = null
	if is_instance_valid(results): results.queue_free()
	results = null
	if is_instance_valid(fight):
		main.ui.remove_child(fight)
		fight.queue_free()
	fight = null
	if _slept:
		_slept = false
		main.get_viewport().disable_3d = false
		main.world.process_mode = Node.PROCESS_MODE_INHERIT
		main.world.set_process(true)
		main.world.show()
		main.world.blocked = false
		main.hud.show()
		if main.modal_kind == MODAL: main.modal_kind = ""
		main.audio.set_paused(false)
		main._sync_audio_environment()
	main.audio.end_fight()
	active = false


# --- how it ended --------------------------------------------------------------------

func _ended(outcome: Dictionary) -> void:
	if bool(outcome.get("quit", false)):
		_keep_names(outcome)
		_leave(outcome)
		return
	var contract := _contract
	var standing: Dictionary = {} if outcome.cleared or _boss().is_empty() else outcome.get("boss", {}).duplicate()
	var report: Variant = Progress.update_refit(func(ledger: Dictionary) -> Dictionary:
		if Encounters.TABLE[_id].has("boss"): Ledger.meet(ledger, _id)
		if not standing.is_empty(): standing.merge(Ledger.come_closer(ledger, _id, float(standing.left)))
		if not outcome.cleared and _at.is_finite() and not _board: Ledger.drop(ledger, int(outcome.dropped_parts), _at)
		return Ledger.bank(ledger, outcome, contract))
	if report == null:
		main._notice("剛剛沒有存到，這一場不算。")
		report = {}
		standing.erase("farther")
	if _board or not _at.is_finite(): outcome["dropped_parts"] = 0
	results = Results.new()
	results.calm = _quick()
	main.ui.add_child(results)
	var lost := not bool(outcome.cleared)
	if not lost and _picture != null: results.shot = _keep_picture(outcome)
	results.standing = standing
	fight.hud.boss_told = not standing.is_empty()
	results.build(outcome, report, Progress.refit, _title(), _board or lost, lost and not Progress.settings.get("combat_half_damage", false))
	results.eased.connect(func(on: bool) -> void: Progress.set_setting("combat_half_damage", on))
	results.leave.connect(_leave.bind(outcome))
	results.again.connect(_again)


# --- the picture of a won boss fight ---------------------------------------------------

func _boss() -> String:
	return str(Encounters.TABLE.get(_id, {}).get("boss", ""))


func _picture_path(ending: String) -> String:
	return main._photo_directory().path_join(BossPhotos.id_of(_boss()) + ending)


## Packing a picture takes longer than a frame, so another thread does it.
func _developed(picture: Image) -> void:
	_drop_picture()
	_picture = picture
	DirAccess.make_dir_recursive_absolute(main._photo_directory())
	_writing = WorkerThreadPool.add_task(_stage_picture.bind(picture, _picture_path("-new.png"), _picture_path("-new-original.png")))


func _stage_picture(picture: Image, thumbnail: String, original: String) -> void:
	_staged = main._save_bounded_photo_image(picture, original) and main._save_bounded_photo_image(main._prepare_photo_thumbnail(picture), thumbnail)


## Both files are whole before either takes the place of the old picture, and they
## keep their names, so an older save still finds a picture there.
func _keep_picture(outcome: Dictionary) -> Dictionary:
	var boss := _boss()
	var line := "打贏%s了" % Enemies.body(boss).name
	if fight.camera.moment == fight.camera.Moment.CAUGHT and not outcome.names.is_empty(): line = "%s回來了" % outcome.names[-1].name
	var focus: Rect2 = fight.camera.focus
	var shot := {"picture": _picture, "focus": focus, "caption": "%s　%s" % [Arenas.row(str(Encounters.TABLE[_id].arena)).name, line], "page": RegionRoutes.title(BossPhotos.region_of(boss)), "kept": false}
	WorkerThreadPool.wait_for_task_completion(_writing)
	_writing = -1
	var known: bool = Progress.photos.has(BossPhotos.id_of(boss))
	var kept := [_picture_path(".png"), _picture_path("-original.png")]
	if _staged and DirAccess.rename_absolute(_picture_path("-new-original.png"), kept[1]) == OK and DirAccess.rename_absolute(_picture_path("-new.png"), kept[0]) == OK:
		shot.kept = Progress.record_boss_photo(boss, kept[0], kept[1], focus.get_center().x / _picture.get_width())
	if not shot.kept:
		push_warning("The picture of '%s' could not be kept." % _id)
		if not known: main._remove_photo_paths(kept)
	_drop_picture()
	return shot


func _drop_picture() -> void:
	if _writing >= 0: WorkerThreadPool.wait_for_task_completion(_writing)
	_writing = -1
	if _picture != null: main._remove_photo_paths([_picture_path("-new.png"), _picture_path("-new-original.png")])
	_picture = null
	_staged = false


## Names already given back stay given back, even when the player walks away.
func _keep_names(outcome: Dictionary) -> void:
	if int(outcome.get("film", 0)) <= 0: return
	Progress.update_refit(func(ledger: Dictionary) -> Dictionary: return Ledger.bank(ledger, outcome))


func _again() -> void:
	if is_instance_valid(results): results.queue_free()
	results = null
	fight.loadout = options()
	fight.again()


func _leave(outcome: Dictionary) -> void:
	var won := bool(outcome.get("cleared", false))
	var picture := _screen() if not is_instance_valid(results) else _arena_picture()
	if _board and is_instance_valid(bench):
		_back_to_bench(picture, won)
		finished.emit(outcome)
		return
	_wake()
	if not won and not bool(outcome.get("quit", false)) and not _board: _walk_home(outcome)
	if not outcome.get("names", []).is_empty() and is_instance_valid(main.world.get("homecomers")): main.world.homecomers.wait_outside(int(outcome.names_known) - 1)
	if is_instance_valid(director): director.after_fight(_id, won)
	cut.go_home(picture, won, _quick())
	finished.emit(outcome)


# --- the workbench ----------------------------------------------------------------------

func open_bench(tab := 0) -> bool:
	if active or is_instance_valid(bench) or main.quitting or main.changing_region or main.session != null or main.modal_kind != "": return false
	active = true
	_sleep()
	bench = Bench.new()
	bench.theme = Paper.theme()
	bench.calm = bool(Progress.settings.get("reduced_motion", false))
	bench.quality = str(Progress.settings.get("graphics_quality", "high"))
	bench.ledger = Progress.refit
	bench.change = func(change: Callable) -> Variant:
		var done: Variant = Progress.update_refit(change)
		if is_instance_valid(bench): bench.refresh(Progress.refit)
		return done
	main.ui.add_child(bench)
	if tab != 0: bench.show_tab(tab)
	bench.closed.connect(_close_bench)
	bench.fight_requested.connect(_from_board)
	return true


func _close_bench() -> void:
	if is_instance_valid(bench): bench.queue_free()
	bench = null
	_wake()


func _from_board(encounter: String, contract: String) -> void:
	active = false
	if begin(encounter, "", Vector3.INF, contract, true): _rest_bench(true)
	else: active = true


## The bench stops drawing and simulating while a fight from its wall runs.
func _rest_bench(resting: bool) -> void:
	bench.visible = not resting
	bench.process_mode = Node.PROCESS_MODE_DISABLED if resting else Node.PROCESS_MODE_INHERIT


func _back_to_bench(picture: Image, won: bool) -> void:
	if is_instance_valid(results): results.queue_free()
	results = null
	main.ui.remove_child(fight)
	fight.queue_free()
	fight = null
	main.audio.end_fight()
	bench.refresh(Progress.refit)
	_rest_bench(false)
	bench.grab_focus()
	cut.go_home(picture, won, _quick())


func _arena_picture() -> Image:
	var picture := fight.snapshot() if is_instance_valid(fight) and DisplayServer.get_name() != "headless" else null
	return picture if picture != null and not picture.is_empty() else _screen()


## A lost fight ends at the district's entrance; nothing collected is touched.
func _walk_home(outcome: Dictionary) -> void:
	var spot: Vector3 = main.world.arrival_point(main.world_region)
	if spot.is_finite(): main.world.place_player(spot)
	var parts := int(outcome.get("dropped_parts", 0))
	main._notice("你被拖回入口了，有 %d 個零件還留在原地。" % parts if parts > 0 else "你被拖回入口了。")


func _exit_tree() -> void:
	if _writing >= 0: WorkerThreadPool.wait_for_task_completion(_writing)
	_writing = -1
	if is_instance_valid(main) and is_instance_valid(main.audio): main.audio.end_fight()
	if is_instance_valid(cut) and cut.get_parent() == null: cut.free()
