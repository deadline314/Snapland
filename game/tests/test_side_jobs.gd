extends Node
## The eight side jobs outside their rounds: data, the corners on the island,
## the slip, the round, the pay and what a reload keeps. None of it may count
## towards the 128 or open a gate.

const MAIN_SCENE := preload("res://game/main.tscn")
const SideJobs = preload("res://game/core/side_jobs.gd")
const Corners = preload("res://game/world/job_corners.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const ArcadeScripts := preload("res://game/core/arcade_scripts.gd")
const IslandLayout = preload("res://game/world/island_layout.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")


## A wallet as MAIN-102 describes it, to prove the pay line without it.
class Wallet extends Node:
	var field_records := {}
	var paid := Vector2i.ZERO

	func record_field_result(id: String, score: int, medal: int, _scale := 1) -> Dictionary:
		var old: Dictionary = field_records.get(id, {"best": 0, "medal": 0})
		field_records[id] = {"best": maxi(old.best, score), "medal": maxi(old.medal, medal)}
		return {"saved": true, "coins": 0, "best": field_records[id].best, "medal": field_records[id].medal, "new_best": score > old.best}

	func claim_refit_income() -> Vector2i:
		var owed := Vector2i.ZERO
		for row: Dictionary in field_records.values(): owed += Vector2i(int(row.medal >= 3), int(row.medal >= 1))
		var gain := owed - paid
		paid = owed
		return gain


var failures: Array[String] = []
var progress: Node
var main: Node


func _ready() -> void:
	assert(OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path())
	_run.call_deferred()


func _run() -> void:
	progress = get_tree().root.get_node("Progress")
	progress.reset_progress()
	progress.intro_seen = true
	progress.settings["unlock_all"] = true
	progress.save_progress()
	_data()
	_pay()
	main = MAIN_SCENE.instantiate()
	add_child(main)
	for frame in 4: await get_tree().process_frame
	_corners()
	await _flow()
	var playbacks := Release.capture(main.audio)
	main.audio.shutdown()
	_check(await Release.wait_for_release(get_tree(), playbacks), "the job audio releases")
	main.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	for failure in failures: push_error("FAIL: " + failure)
	if failures.is_empty(): print("PASS: eight side jobs, corners, slip, pay and saves")
	get_tree().quit(0 if failures.is_empty() else 1)


func _data() -> void:
	var jobs := SideJobs.all()
	_check(jobs.size() == 8, "eight jobs are on offer")
	var modes := {}
	for job in jobs:
		modes[job.mode] = true
		_check(ArcadeScripts.resolve(str(job.mode)) != null, "%s has rules" % job.id)
		_check(Catalog.find(str(job.id)).is_empty() and Catalog.identity(str(job.mode)).is_empty(), "%s stays outside the 128" % job.id)
		_check(ResourceLoader.exists("res://assets/minigames/jobs/%s.png" % job.cover), "%s has a cover" % job.id)
		_check(str(job.instructions).length() <= 24 and str(job.goal).length() <= 24, "%s explains itself in short lines" % job.id)
		var game: RefCounted = ArcadeScripts.resolve(str(job.mode)).new()
		_check(game.round_seconds <= 60.0 and game.variants.size() >= 2 and game.verdicts.size() == 4, "%s is short and varied" % job.id)
	_check(modes.size() == 8, "no verb is offered twice")


func _pay() -> void:
	var wallet := Wallet.new()
	var first := SideJobs.settle(wallet, "job-01", 700, 1)
	_check(first.first and first.film == 1 and first.parts == 0 and not first.waiting, "the first medal pays film")
	_check(SideJobs.settle(wallet, "job-01", 900, 2).film == 0, "silver pays nothing more")
	var gold := SideJobs.settle(wallet, "job-01", 2500, 3)
	_check(gold.gold and gold.parts == 1 and gold.film == 0, "the first gold pays parts")
	_check(SideJobs.settle(wallet, "job-01", 2600, 3).parts == 0, "a second gold does not")
	for pay: Dictionary in [first, gold, {}]: _check(not SideJobs.pay_line(pay).is_empty(), "every outcome has a pay line")
	wallet.free()


func _corners() -> void:
	var seen := {}
	for row: Array in Corners.PLACES:
		var point: Dictionary = main.world._point_by_id(str(row[0]))
		_check(not point.is_empty(), "%s has a corner on the island" % row[0])
		if point.is_empty(): continue
		seen[row[0]] = true
		_check(not SideJobs.find(str(row[0])).is_empty(), "%s leads to a job" % row[0])
		_check(str(point.label).length() <= 16, "%s keeps its hint short" % row[0])
		var spot := Vector2(point.position.x, point.position.z)
		_check(IslandLayout.on_path(spot, 2.0), "%s can be reached from its road" % row[0])
	_check(seen.size() == 8, "all eight stand on the island (%d)" % seen.size())


func _flow() -> void:
	var stickers: int = progress.photos.size()
	main._interact("job-08", "坐上牌桌")
	_check(main.modal_kind == "job", "pressing a corner opens its slip")
	var start := main.overlay.find_child("JobStart", true, false) as Button
	_check(start != null and start.has_focus() and main.overlay.find_child("JobStartAssisted", true, false) != null, "the slip offers the round and an easier one")
	start.pressed.emit()
	await get_tree().process_frame
	_check(main.session != null and main.session.game_id == "job-08" and not main.world.visible, "the round opens over the park")
	if main.session == null: return
	main.session.set_paused(true)
	await get_tree().process_frame
	var shown: Array = main.session.minigame_hud.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.is_visible_in_tree()).map(func(button: Button) -> String: return button.text)
	_check(shown.has("分數明細") and not shown.has("查看教學"), "a paused job shows its score but no dead lesson button %s" % str(shown))
	main.session.set_paused(false)
	var game: RefCounted = main.session.active_driver
	while game.stage != "play": game.step(0.05)
	game.touched = true
	game.score = game.thresholds[2]
	game.play_time = game.round_seconds
	for frame in 240:
		if main.session == null: break
		main.session._process(0.05)
	_check(main.session == null and main.modal_kind == "job_result", "the round ends on its result")
	var line := main.overlay.find_child("JobPay", true, false) as Label
	_check(line != null and not line.text.is_empty(), "the result says what it paid")
	_check(SideJobs.medal_of(progress, "job-08") == 3, "the gold is on record")
	_check(progress.photos.size() == stickers, "no sticker is handed out")
	progress.load_progress()
	_check(SideJobs.medal_of(progress, "job-08") == 3, "and survives a reload")
	(main.modal_footer.find_child("JobAgain", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	_check(main.session != null and main.session.game_id == "job-08", "once more starts another round")
	main._session_cancelled()
	await get_tree().process_frame
	_check(main.session == null and main.world.visible and not main.world.blocked, "leaving goes back to the park")


func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
