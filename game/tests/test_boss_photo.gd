extends Node
## A won boss fight leaves one photo: which moment it shows, where it is kept, that
## the next win replaces it, and that nothing else in the album notices.

const MAIN_SCENE := preload("res://game/main.tscn")
const FightCamera = preload("res://game/combat/fight_camera.gd")
const BossPhotos = preload("res://game/combat/data/boss_photos.gd")
const ResultShot = preload("res://game/combat/result_shot.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Model = preload("res://game/combat/combat_model.gd")
const BOSSES := ["ringmaster", "presser", "director", "registrar"]
const Moment := FightCamera.Moment

var failures: Array[String] = []
var checks := 0
var main: Node
var flow: Node
## What the autopilot does once the boss is on his knees; "" loses the fight.
var ending := "shutter"


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)


func _ready() -> void:
	assert(OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path())
	_run.call_deferred()


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.combat_intro = false
	Progress.photos["photo-circus-game-1"] = {}
	Progress.photos["photo-circus-devil-1"] = {}
	Progress.save_progress()
	_check_moments()
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	flow = main.encounters
	check(is_instance_valid(flow), "the island has a way into fights")
	if failures.is_empty():
		main.thief.set_physics_process(false)
		main.patrols.set_physics_process(false)
		flow.autopilot = _drive
		await _check_fights()
		await _check_album()
		_check_saves()
	main.audio.shutdown()
	await get_tree().create_timer(0.15).timeout
	main.queue_free()
	await get_tree().process_frame
	if failures.is_empty(): print("PASS: one photo of every beaten boss, kept, replaced and decorated (%d checks)" % checks)
	else:
		for message in failures: push_error("FAIL: " + message)
	get_tree().quit(0 if failures.is_empty() else 1)


# --- which moment ---------------------------------------------------------------------

func _check_moments() -> void:
	var camera: Node = FightCamera.new()
	var model := Model.new()
	model.setup(Encounters.get_encounter("boss_ringmaster"))
	var boss: Object = model.foes[0]
	var helper: Object = model.add_foe("usher", Vector3(2, 0, 0))
	var tell := func(kind: String, foe: Object, way := "") -> int:
		var events: Array[Dictionary] = [{"kind": kind, "id": foe.id, "at": foe.pos, "finisher": way}]
		if kind == "frozen": events.append({"kind": "shutter_perfect", "at": foe.pos})
		camera.watch(events, model.foes)
		return camera._wanted
	check(tell.call("hit", boss) == Moment.NONE and tell.call("shutter", boss) == Moment.NONE, "an ordinary blow or picture is nothing special")
	check(tell.call("critical", helper) == Moment.NONE and tell.call("finisher", helper, "evidence") == Moment.NONE, "neither is one of his helpers going down")
	check(tell.call("finisher", boss, "dismantle") == Moment.NONE, "a blow he survives is not the last one")
	model._go_critical(boss)
	check(tell.call("critical", boss) == Moment.FELLED, "the boss going down is a picture")
	check(tell.call("finisher", boss, "dismantle") == Moment.LAST_BLOW, "the last blow is a better one")
	check(tell.call("frozen", helper) == Moment.SHUTTER and tell.call("frozen", boss) == Moment.BOSS_SHUTTER, "a well-timed shutter beats the last blow")
	check(tell.call("critical", boss) == Moment.BOSS_SHUTTER and tell.call("finisher", boss, "dismantle") == Moment.BOSS_SHUTTER, "and is not given up for it")
	boss.state = boss.State.STAGGER
	check(tell.call("finisher", boss, "evidence") == Moment.WITNESS, "the boss in the photo is better still")
	boss.state = boss.State.CRITICAL
	check(tell.call("finisher", boss, "evidence") == Moment.CAUGHT, "and the one that saves somebody is the best")
	camera._eye = Camera3D.new()
	for side: float in [-1.0, 1.0]:
		camera._frame(Vector3(5.0 * side, 0, 0), Vector3(7.0 * side, 0, 0), model.half.x)
		check(Rect2(0, 0, 1280, 720).encloses(camera.focus) and (camera.focus.get_center().x - 640.0) * side > 0.0, "at the wall the two stand to one side, still inside the picture: %s" % camera.focus)
	camera._eye.free()
	camera.snap(model.hero, model.half.x)
	check(camera.moment == Moment.NONE and camera._wanted == Moment.NONE, "a picture that never came about is not claimed")
	camera.forget()
	check(camera.moment == Moment.NONE, "a new try starts without a picture")
	camera.free()
	model.dispose()


# --- fights ------------------------------------------------------------------------------

func _drive(model: Object) -> void:
	if ending.is_empty():
		if model.tick == 5: model.hero.hp = 0.5
		if model.tick > 5 and model.hero.hp > 0.0: model.strike_hero(5.0, 1.0, 1, true)
		return
	if model.foes.is_empty(): return
	var foe: Object = model.foes[0]
	if model.tick == 1: foe.pos = model.hero.pos + Vector3(2.2, 0, 0)
	if model.tick == 10: model._go_critical(foe)
	if model.tick == 24: model.press(ending)


func _until(what: Callable, frames := 6000) -> bool:
	for index in range(frames):
		if what.call(): return true
		await get_tree().process_frame
	return what.call()


func _fight(id: String, way: String) -> Control:
	ending = way
	check(flow.begin(id), "%s starts" % id)
	check(await _until(func() -> bool: return is_instance_valid(flow.results)), "%s reaches its result" % id)
	return flow.results


func _files() -> Array:
	return Array(DirAccess.get_files_at(main._photo_directory())).filter(func(file: String) -> bool: return "boss" in file)


func _paint(color: Color) -> Image:
	var picture := Image.create_empty(1280, 720, false, Image.FORMAT_RGBA8)
	picture.fill(color)
	return picture


func _counts() -> Array:
	return [Progress.normal_count(), Progress.normal_count_for_zone("circus"), Progress.devil_count("circus"), Progress.photo_counts(), Progress.prints.size()]


func _check_fights() -> void:
	var counts := _counts()
	for boss: String in BOSSES:
		var id: String = BossPhotos.id_of(boss)
		var page: Control = await _fight("boss_" + boss, "shutter")
		if page == null: return
		check(flow.fight.camera.moment == Moment.CAUGHT, "%s: the picture is the one that caught him" % boss)
		check(not page.shot.is_empty() and page.shot.kept and page._photo is ResultShot, "%s: the page shows the photo" % boss)
		check(str(page.shot.caption).ends_with("回來了"), "%s: it says who came back: %s" % [boss, page.shot.get("caption", "")])
		check(page._photo.grade == str(page.outcome.rank) and not page._photo.grade.is_empty(), "%s: the grade is stamped on it" % boss)
		check(Progress.photos.has(id) and FileAccess.file_exists(Progress.photos[id].frames[0]) and FileAccess.file_exists(Progress.photos[id].original_frames[0]), "%s: the photo is in the album" % boss)
		page.leave.emit()
		await get_tree().process_frame
	check(_files().size() == BOSSES.size() * 2, "a small and a large file each, nothing left lying about: %s" % [_files()])
	check(_counts() == counts, "no total has moved: %s" % [_counts()])

	var page: Control = await _fight("boss_ringmaster", "heavy")
	check(flow.fight.camera.moment == Moment.LAST_BLOW and str(page.shot.caption).ends_with("打贏團長了"), "taking him apart is the last blow")
	page.leave.emit()
	await get_tree().process_frame
	check(_files().size() == BOSSES.size() * 2, "the same boss still has one photo")

	# The picture of another win, in a colour that can be told apart.
	var id: String = BossPhotos.id_of("ringmaster")
	ending = "shutter"
	flow.begin("boss_ringmaster")
	await _until(func() -> bool: return flow._writing >= 0)
	flow._developed(_paint(Color.RED))
	await _until(func() -> bool: return is_instance_valid(flow.results))
	check(Image.load_from_file(Progress.photos[id].original_frames[0]).get_pixel(640, 360).is_equal_approx(Color.RED) and Image.load_from_file(Progress.photos[id].frames[0]).get_pixel(160, 90).is_equal_approx(Color.RED), "the next win puts its picture in the old one's place")
	flow.results.leave.emit()
	await get_tree().process_frame

	# A disk without room: the old photo stays, and the page says so.
	flow.begin("boss_ringmaster")
	await _until(func() -> bool: return flow._writing >= 0)
	flow._developed(_paint(Color.BLUE))
	WorkerThreadPool.wait_for_task_completion(flow._writing)
	flow._writing = WorkerThreadPool.add_task(func() -> void: flow._staged = false)
	await _until(func() -> bool: return is_instance_valid(flow.results))
	check(not flow.results.shot.kept and flow.results._notes().any(func(note: Array) -> bool: return "沒有存到" in note[0]), "a photo that was not written is not promised")
	check(Image.load_from_file(Progress.photos[id].original_frames[0]).get_pixel(640, 360).is_equal_approx(Color.RED) and _files().size() == BOSSES.size() * 2, "and the old one is still there")
	flow.results.leave.emit()
	await get_tree().process_frame

	page = await _fight("boss_ringmaster", "")
	check(not page.outcome.cleared and page.shot.is_empty() and page._photo == null, "a lost fight has no photo")
	check(not page._notes().any(func(note: Array) -> bool: return "照片" in note[0]), "and does not mention one")
	page.leave.emit()
	await get_tree().process_frame
	check(Progress.photos.has(id), "the one from before is not lost with it")

	page = await _fight("road_1", "shutter")
	check(flow.fight.camera == null and page.shot.is_empty() and page._photo == null, "an ordinary fight is as it was")
	page.leave.emit()
	await get_tree().process_frame


# --- the album and the machine -------------------------------------------------------------

func _check_album() -> void:
	var id: String = BossPhotos.id_of("ringmaster")
	check(BossPhotos.boss_of(id) == "ringmaster" and BossPhotos.boss_of("photo-circus-game-1").is_empty() and BossPhotos.id_of("usher").is_empty(), "only the four bosses have such a photo")
	check(BossPhotos.entries("circus", {}).is_empty() and BossPhotos.entries("harbor", Progress.photos).is_empty(), "nothing is listed as missing")
	for boss: String in BOSSES:
		var region: String = BossPhotos.region_of(boss)
		main._show_album(region)
		await get_tree().process_frame
		var tile: Button = main.album_book.find_child("AlbumPhoto_" + BossPhotos.id_of(boss), true, false)
		check(tile != null and tile.get_index() == 0, "%s comes first on the page of %s" % [boss, region])
		main._close()
		await get_tree().process_frame
	main._show_album("circus")
	await get_tree().process_frame
	var book: Control = main.album_book
	check(book._normal_button.text.contains("1 / 18"), "the page still counts one card: " + book._normal_button.text)
	var tile: Button = book.find_child("AlbumPhoto_" + id, true, false)
	tile.pressed.emit()
	await get_tree().process_frame
	var viewer: Node = main.overlay.find_child("PhotoViewer", true, false)
	check(viewer != null, "the photo opens large")
	if viewer == null: return
	var button: Button = viewer.find_child("PhotoViewerDecorate", true, false)
	check(button != null, "and can go to the sticker machine")
	if button == null: return
	button.pressed.emit()
	await get_tree().process_frame
	var machine: Control = main.photo_park.machine
	check(is_instance_valid(machine) and machine.phase == "deco" and machine.shots.size() == 1 and machine.zone == "circus", "the machine starts with this photo on the glass")
	if not is_instance_valid(machine): return
	check(machine.work.picture != null and machine.work.caption == "打贏團長的那一刻", "with its name under it")
	check(machine.work.picture.get_size() == Vector2(576, 720), "cut to the size of a sticker")
	var strip := _paint(Color.BLACK)
	strip.fill_rect(Rect2i(900, 0, 100, 720), Color.WHITE)
	check(BossPhotos.sticker(strip, 950.0 / 1280.0).get_pixel(288, 300) == Color.WHITE, "around the two of them, wherever they stood")
	for odd: Variant in [null, "x", NAN, -4, 7.0]: check(BossPhotos.sticker(strip, odd).get_size() == Vector2i(576, 720), "whatever the save says: %s" % [odd])
	var prints: int = Progress.prints.size()
	machine._step_back()
	await get_tree().process_frame
	check(main.modal_kind.is_empty() and main.photo_park.machine == null and Progress.prints.size() == prints, "stepping back leaves the machine, not a choice of one")


func _check_saves() -> void:
	var id: String = BossPhotos.id_of("registrar")
	var before: Dictionary = Progress.photos.duplicate(true)
	check(Progress.save_progress(), "saved")
	Progress.load_progress()
	check(Progress.photos.has(id) and Progress.photos.size() == before.size(), "the photos are there the next day")
	for boss: String in BOSSES: Progress.photos.erase(BossPhotos.id_of(boss))
	Progress.save_progress()
	Progress.load_progress()
	check(Progress.photos.size() == before.size() - BOSSES.size() and Progress.photos.has("photo-circus-game-1") and Progress.photos.has("photo-circus-devil-1"), "a save from before opens as it was")
