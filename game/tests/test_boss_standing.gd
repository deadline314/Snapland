extends Node
## A lost boss fight tells how close it was: the bar, the part of the fight, what he
## says, and progress only where there was some. Everything else ends as before.

const MAIN_SCENE := preload("res://game/main.tscn")
const BossStanding = preload("res://game/combat/boss_standing.gd")
const BossWords = preload("res://game/combat/data/boss_words.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Ledger = preload("res://game/combat/refit_ledger.gd")
const BOSSES := ["ringmaster", "presser", "director", "registrar"]

var failures: Array[String] = []
var checks := 0
var main: Node
var flow: Node
## Share of his health at which the hero goes down; below 0 the hero wins, above 1
## nobody touches the boss.
var goal := 0.5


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
	Progress.save_progress()
	_check_words()
	_check_ledger()
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	flow = main.encounters
	main.thief.set_physics_process(false)
	main.patrols.set_physics_process(false)
	flow.autopilot = _drive
	await _check_fights()
	main.audio.shutdown()
	await get_tree().create_timer(0.15).timeout
	main.queue_free()
	await get_tree().process_frame
	if failures.is_empty(): print("PASS: a lost boss fight tells how close it was (%d checks)" % checks)
	else:
		for message in failures: push_error("FAIL: " + message)
	get_tree().quit(0 if failures.is_empty() else 1)


func _check_words() -> void:
	var said := {}
	for boss: String in BOSSES:
		check(BossWords.LOST[boss].size() == Enemies.body(boss).phases.size() + 1, "%s has a line for every part of his fight" % boss)
		for line: String in BossWords.LOST[boss]: said[line] = true
		check(BossWords.lost(boss, 99) == BossWords.LOST[boss][-1] and BossWords.lost(boss, -1) == BossWords.LOST[boss][0], "%s is never without words" % boss)
	check(said.size() == 13, "nobody repeats anybody: %d" % said.size())
	check(BossWords.lost("usher", 0).is_empty(), "the others say nothing")


func _check_ledger() -> void:
	var old := Ledger.fresh()
	old.erase("closest")
	var ledger := Ledger.validated(old)
	check(ledger.closest == {}, "a save from before opens without a record")
	var id := "boss_presser"
	check(not Ledger.come_closer(ledger, id, 0.8).farther, "the first loss is not compared with anything")
	check(not Ledger.come_closer(ledger, id, 0.79).farther, "a scratch more is not called progress")
	var row := Ledger.come_closer(ledger, id, 0.5)
	check(row.farther and is_equal_approx(row.before, 0.79), "a good piece more is, from where it stood: %s" % [row])
	check(not Ledger.come_closer(ledger, id, 0.6).farther and is_equal_approx(ledger.closest[id], 0.5), "a worse try changes nothing")
	check(Ledger.validated(JSON.parse_string(JSON.stringify(ledger))).closest == {id: 0.5}, "it is still there after saving")
	ledger.best[id] = {"rank": "B", "seconds": 60.0, "combo": 5, "clears": 1}
	check(not Ledger.come_closer(ledger, id, 0.1).farther, "nobody who has beaten him is told he got farther than ever")
	for odd: Variant in [null, 4, "x", [], {"boss_presser": "x", "road_1": 0.5, "nobody": 0.1, 3: 0.2, "boss_director": NAN}]:
		check(Ledger.validated({"closest": odd}).closest == {}, "a damaged record is dropped: %s" % [odd])
	check(Ledger.validated({"closest": {"boss_director": 7}}).closest == {"boss_director": 1.0}, "and never more than all of him")


# --- fights ------------------------------------------------------------------------------

func _drive(model: Object) -> void:
	if model.foes.is_empty(): return
	var foe: Object = model.foes[0]
	if model.tick == 1: foe.pos = model.hero.pos + Vector3(2.2, 0, 0)
	if goal < 0.0:
		if model.tick == 10: model._go_critical(foe)
		if model.tick == 24: model.press("shutter")
		return
	if model.tick < 6 or model.hero.hp <= 0.0: return
	if goal <= 1.0:
		foe.hp = foe.hp_max * goal
		var gates: Array = foe.body.get("phases", [])
		if goal == 0.0:
			if foe.state != foe.State.CRITICAL: model._go_critical(foe)
		elif foe.phase < gates.filter(func(gate: float) -> bool: return goal <= gate).size():
			model.hero.hp = model.hero.hp_max
			return
	model.hero.hp = minf(model.hero.hp, 0.5)
	model.strike_hero(5.0, 1.0, 1, true)


func _until(what: Callable, frames := 6000) -> bool:
	for index in range(frames):
		if what.call(): return true
		await get_tree().process_frame
	return what.call()


func _fight(id: String, share: float) -> Control:
	goal = share
	check(flow.begin(id), "%s starts" % id)
	check(await _until(func() -> bool: return is_instance_valid(flow.results)), "%s reaches its result" % id)
	return flow.results


func _leave() -> void:
	flow.results.leave.emit()
	check(await _until(func() -> bool: return not flow.active and flow.fight == null), "back on the island")


func _check_fights() -> void:
	for boss: String in BOSSES:
		var gates: Array = Enemies.body(boss).phases
		var page := await _fight("boss_" + boss, 0.9)
		var card: BossStanding = page._standing
		check(card != null and card.boss == boss and card._face != null, "%s: his picture is on the page" % boss)
		if card == null: return
		check(card.phase == 0 and is_equal_approx(card.left, 0.9) and "90%" in card.health_line() and "第 1 個" in card.phase_line(), "%s: %s %s" % [boss, card.health_line(), card.phase_line()])
		check(not card.farther, "%s: the first loss is only a loss" % boss)
		check(flow.fight.hud.boss_told, "%s: his bar is not there twice" % boss)
		await _leave()
		page = await _fight("boss_" + boss, gates[-1] - 0.05)
		card = page._standing
		check(card.phase == gates.size() and card.farther and is_equal_approx(card.before, 0.9), "%s: the last part of the fight is farther than before: %d %s" % [boss, card.phase, card.farther])
		await _leave()
	check(Progress.save_progress(), "saved")
	Progress.load_progress()
	check(Progress.refit.closest.size() == 4, "the island remembers all four: %s" % [Progress.refit.closest])
	await _check_retry()
	await _check_others()


func _check_retry() -> void:
	var page := await _fight("boss_presser", 0.5)
	check(not page._standing.farther and page._standing.phase == 1, "a try that went worse is not praised")
	for way: String in ["key", "pad", "mouse"]:
		await get_tree().process_frame
		await get_tree().process_frame
		var retry: Button = flow.results._bar.get_child(1)
		check(retry.text == "再打一次" and retry.has_focus(), "%s: one press away" % way)
		for down: bool in [true, false]:
			var event: InputEvent
			match way:
				"key":
					event = InputEventKey.new()
					event.keycode = KEY_ENTER
					event.physical_keycode = KEY_ENTER
				"pad":
					event = InputEventJoypadButton.new()
					event.button_index = JOY_BUTTON_A
				"mouse":
					event = InputEventMouseButton.new()
					event.button_index = MOUSE_BUTTON_LEFT
					event.position = retry.get_global_transform_with_canvas() * (retry.size * 0.5)
					event.global_position = event.position
			event.pressed = down
			get_viewport().push_input(event, true)
			await get_tree().process_frame
		check(not is_instance_valid(flow.results) or flow.results.is_queued_for_deletion(), "%s: the fight starts over" % way)
		check(not flow.fight.hud.boss_told, "%s: and his bar is back" % way)
		await get_tree().process_frame
		check(await _until(func() -> bool: return is_instance_valid(flow.results)), "%s: and ends again" % way)
	await _leave()
	page = await _fight("boss_presser", 0.0)
	check(page._standing.phase == 2, "and that is the last part, however fast it went")
	check(page._standing.left == 0.0 and "就差最後一下" in page._standing.health_line(), "on his knees: " + page._standing.health_line())
	await _leave()


func _check_others() -> void:
	var before: Dictionary = Progress.refit.closest.duplicate()
	var page := await _fight("road_1", 2.0)
	check(not page.outcome.cleared and page.standing.is_empty() and page._standing == null and not flow.fight.hud.boss_told, "an ordinary lost fight is as it was")
	check(is_equal_approx(page._ease.position.y, 412.0 * page.size.y / 720.0), "down to its switch")
	await _leave()
	page = await _fight("boss_presser", -1.0)
	check(page.outcome.cleared and page.standing.is_empty() and page._standing == null and page._photo != null, "a won one has its photo")
	await _leave()
	check(Progress.refit.closest == before, "neither changes the record")
	page = await _fight("boss_presser", 0.4)
	check(page._standing != null and not page._standing.farther, "after a win a loss still shows the bar, without praise")
	await _leave()
