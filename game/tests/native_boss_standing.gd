extends Node
## Pictures of the page after a lost boss fight, one per boss, plus an ordinary
## loss. Run by tools/run_native_capture.py.

const TRIES := [["ringmaster", 0.8, 0.55], ["presser", 0.5, 0.17], ["director", 1.0, 0.86], ["registrar", 0.9, 0.09], ["presser", 0.1, 0.0]]

var goal := 1.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.combat_intro = false
	Progress.save_progress()
	var main: Node = load("res://game/main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	main.patrols.set_physics_process(false)
	var flow: Node = main.encounters
	flow.autopilot = _drive
	for index in TRIES.size():
		var row: Array = TRIES[index]
		if row[1] < 1.0: Progress.refit.closest["boss_" + row[0]] = row[1]
		await _lose(flow, "boss_" + row[0], row[2], "%d_%s" % [index, row[0]], index == 1)
	await _lose(flow, "circus_1", 2.0, "5_ordinary", false)
	main.audio.shutdown()
	await _frames(4)
	get_tree().quit()


func _lose(flow: Node, id: String, share: float, file: String, early: bool) -> void:
	goal = share
	flow.begin(id)
	for tick in range(6000):
		await get_tree().process_frame
		if is_instance_valid(flow.results): break
	if early:
		await _frames(20)
		await _save(file + "_early")
	await _frames(100)
	await _save(file)
	flow.results.leave.emit()
	await _frames(80)


func _drive(model: Object) -> void:
	if model.foes.is_empty() or model.tick < 60 or model.hero.hp <= 0.0: return
	var foe: Object = model.foes[0]
	if goal <= 1.0:
		foe.hp = foe.hp_max * goal
		if goal == 0.0:
			if foe.state != foe.State.CRITICAL: model._go_critical(foe)
		elif foe.phase < foe.body.phases.filter(func(gate: float) -> bool: return goal <= gate).size():
			model.hero.hp = model.hero.hp_max
			return
	model.hero.hp = minf(model.hero.hp, 0.5)
	model.strike_hero(5.0, 1.0, 1, true)


func _frames(count: int) -> void:
	for index in range(count): await get_tree().process_frame


func _save(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SNAPLAND_CAPTURE_DIR"), file])
