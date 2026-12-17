extends Node
## Visit actual interaction points and let the active line run in Main.
const Main := preload("res://game/main.tscn")
const Take := preload("res://game/review/mix_take.gd")
const Guard := preload("res://game/core/test_save_guard.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
const SPEAKERS := {"ticket":"票票", "imp":"小角", "announcer":"阿浪", "walker":"主角"}
const POINTS := {"ticket":"guide", "imp":"quest-001", "announcer":"quest-002"}
var main: Node
var take := Take.new()
var failed := false


func _ready() -> void:
	if not preload("res://game/review/silent_output.gd").prepare():
		get_tree().quit(2)
		return
	call_deferred("_run")


func _run() -> void:
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	main = Main.instantiate()
	get_tree().root.add_child(main)
	await _wait(1.1)
	if not take.start(get_viewport(), "voices"):
		push_error("Could not start dialogue capture")
		get_tree().quit(2)
		return
	take.mark("harbor")
	await _wait(0.65)
	var previous: int = main.audio.dialogue_beeps_started()
	main._show_arrival()
	await _read("ticket", previous, "arrival")
	previous = main.audio.dialogue_beeps_started()
	if not failed:
		main._next_dialogue()
		await _read("walker", previous, "walker")
	await _dismiss()
	for role: String in POINTS:
		if failed: break
		await _approach(role)
		if failed: break
		previous = main.audio.dialogue_beeps_started()
		main.world.interact()
		await _read(role, previous, role)
		await _dismiss()
	if not failed:
		Progress.set_setting("sfx_volume", 0.0)
		await _approach("ticket")
		previous = main.audio.dialogue_beeps_started()
		main.world.interact()
		await _read("ticket", previous, "silent", true)
		await _dismiss()
		Progress.set_setting("sfx_volume", 0.8)
	_check(take.finish(), "dialogue clip and Master agree")
	var voices := Release.capture(main.audio)
	main.audio.shutdown()
	main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "voice playback released")
	if not failed: print("PASS: four voices, three actual encounters, arrival reply, mute and resume exploration")
	get_tree().quit(int(failed))


func _approach(role: String) -> void:
	var actor: Dictionary = main.world._npc_record_for_role(role)
	var anchor := actor.get("activity_root") as Node3D
	if not _check(is_instance_valid(anchor), "missing island actor " + role): return
	main.world.player.global_position = anchor.global_position + Vector3(0, 0.1, 1.6)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	await _wait(0.25)
	_check(main.world.nearest.get("id", "") == POINTS[role], "proximity " + role + " found " + str(main.world.nearest.get("id", "")))


func _read(role: String, prior: int, key: String, muted := false) -> void:
	if not _check(main.modal_kind == "dialogue" and main.world.npc_dialogue_hold, "talk holds the island " + key): return
	var panel: Node = main.dialogue_panel
	var speaker: String = panel.speaker_label.text
	_check(speaker == SPEAKERS[role], "%s found %s" % [role, speaker])
	take.mark(key + "-start")
	var deadline := 0.0
	while panel.text_label.visible_characters >= 0 and panel.text_label.visible_characters < panel.text_label.text.length() and deadline < 6.0:
		await get_tree().process_frame
		deadline += get_process_delta_time()
	_check(deadline < 6.0 and not panel.text_label.text.is_empty(), "line reached its end " + key)
	var started: int = main.audio.dialogue_beeps_started() - prior
	_check(started == 0 if muted else started >= 2, "speaker beep count " + key + " " + str(started))
	if not muted:
		_check(main.audio._dialogue_beep_player.stream == main.audio._dialogue_beep_streams.get(speaker), "speaker tone " + key)
	print("Review ", key, " ", speaker, " glyphs ", panel.text_label.text.length(), " beeps ", started)
	await _wait(0.24)
	take.mark(key, true)
	await _wait(0.64)


func _dismiss() -> void:
	if main.modal_kind == "dialogue": main._cancel_dialogue()
	await _wait(0.55)
	_check(not main.world.npc_dialogue_hold and not main.world.blocked and not main.audio.is_dialogue_active(), "exploration recovered")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(ok: bool, reason: String) -> bool:
	if not ok:
		failed = true
		push_error(reason)
	return ok
