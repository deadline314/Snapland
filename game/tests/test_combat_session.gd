extends SceneTree
## The fight as the island sees it: prepares, starts, takes real key events,
## pauses, can be left at any moment and always reports back exactly once.

const Session = preload("res://game/combat/combat_session.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const Bot = preload("res://game/combat/combat_bot.gd")
const ArenaSet = preload("res://game/combat/stage/arena_set.gd")

var failures: Array[String] = []
var checks := 0
var outcomes: Array[Dictionary] = []


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)


func _init() -> void:
	_run.call_deferred()


func _open(id: String, options: Dictionary = {}) -> Session:
	var fight := Session.new()
	root.add_child(fight)
	fight.ended.connect(func(outcome: Dictionary) -> void: outcomes.append(outcome))
	fight.prepare(Encounters.get_encounter(id), options)
	for index in range(600):
		if fight.ready_to_start(): break
		await process_frame
	check(fight.ready_to_start(), "%s gets ready" % id)
	return fight


func _key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _run() -> void:
	await process_frame
	for id: String in Encounters.TABLE:
		check(Arenas.TABLE.has(Encounters.TABLE[id].arena), "%s has an arena" % id)
	for arena: String in Arenas.TABLE:
		for path: String in ArenaSet.files(arena): check(ResourceLoader.exists(path), "%s ships %s" % [arena, path.get_file()])
	await _check_fight_to_the_end()
	await _check_keys_and_pause()
	if failures.is_empty(): print("COMBAT SESSION PASS (%d checks)" % checks)
	else:
		for message in failures: push_error(message)
	quit(0 if failures.is_empty() else 1)


func _check_fight_to_the_end() -> void:
	var fight: Session = await _open("road_1", {"names_known": 3})
	fight.start()
	var bot := Bot.new(fight.model, 1.0, 1)
	fight.autopilot = func(_model: Object) -> void: bot.act()
	for index in range(60 * 60):
		if not outcomes.is_empty(): break
		await process_frame
	check(outcomes.size() == 1, "a fight reports exactly once")
	if not outcomes.is_empty():
		var outcome := outcomes[0]
		check(outcome.cleared and str(outcome.rank) in ["S", "A", "B", "C"], "a won fight has a rank")
		check(outcome.encounter == "road_1", "the result names its encounter")
		check(outcome.names.size() == outcome.evidence and outcome.names_known == 3 + outcome.evidence, "evidence gives names back in order")
	fight.queue_free()
	outcomes.clear()
	await process_frame


func _check_keys_and_pause() -> void:
	var fight: Session = await _open("road_2")
	fight.start()
	await process_frame
	_key(KEY_J)
	_key(KEY_J, false)
	for index in range(30): await process_frame
	check(fight.model.verbs.has("light1"), "J swings")
	_key(KEY_ESCAPE)
	await process_frame
	await process_frame
	check(fight.paused, "Esc pauses")
	var held := fight.model.tick
	for index in range(10): await process_frame
	check(fight.model.tick == held, "a paused fight stands still")
	_key(KEY_ESCAPE, false)
	fight.unpause()
	for index in range(10): await process_frame
	check(fight.model.tick > held, "and goes on after")
	fight.again()
	await process_frame
	check(fight.model.tick < 20, "a restart begins at zero")
	fight.quit()
	fight.quit()
	check(outcomes.size() == 1 and outcomes[0].get("quit", false) and not outcomes[0].cleared, "leaving reports once and is no win")
	fight.queue_free()
	outcomes.clear()
	await process_frame
