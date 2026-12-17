extends Node
## Isolated approaches from front, behind, beside and inside the talk radius.
const Main := preload("res://game/main.tscn")
const Guard := preload("res://game/core/test_save_guard.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
const SPOTS := {"ticket": "guide", "imp": "quest-001", "announcer": "quest-002"}
const FROM := {"front": Vector3(0, 0.1, 1.6), "back": Vector3(0, 0.1, -1.4),
	"side": Vector3(1.4, 0.1, 0), "join": Vector3(0, 0.1, 0.15)}
var main: Node
var failure: Array[String] = []
var out := ""


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	if not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		get_tree().quit(2)
		return
	if DisplayServer.get_name() != "headless": out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var small := OS.get_environment("SNAPLAND_REVIEW_SMALL") == "1"
	var extent := Vector2i(800, 600) if small else Vector2i(1280, 720)
	get_window().content_scale_size = extent
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	get_window().size = extent
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	Progress.settings.fullscreen = false
	Progress.settings.island_events = false
	Progress.settings.roaming_thief = false
	Progress.settings.ui_scale = 1.25 if small else 1.0
	Progress.save_progress()
	main = Main.instantiate()
	get_tree().root.add_child(main)
	await _frames(6)
	for approach: String in FROM:
		if approach == "side":
			Progress.owned_clothes.append_array(["outfit-coral", "hat-straw"])
			Progress.equipped = {"outfit":"outfit-coral", "hat":"hat-straw"}
			Progress.appearance.hair = "bob"
			Progress.appearance.skin = "bronze"
		Progress.settings.time_phase = "night" if approach == "back" else "noon"
		Progress.settings.reduced_motion = approach in ["back", "join"]
		main._refresh()
		await _frames(3)
		for role: String in SPOTS:
			await _meet(role, approach)
	# A remote conversation, such as an album replay, must not move the player.
	main.world.player.position = main.world._player_spawn_position()
	await _frames(3)
	main._interact("guide", "票票")
	if not main.encounter.role.is_empty(): failure.append("a distant guide took over the walker")
	main._cancel_dialogue()
	var voices := Release.capture(main.audio)
	main.audio.shutdown()
	main.queue_free()
	await get_tree().process_frame
	if not await Release.wait_for_release(get_tree(), voices): failure.append("voices still live")
	for reason in failure: push_error(reason)
	if failure.is_empty(): print("PASS: three actors, four approaches, close framing, restore, reduced motion and distant dialogue")
	get_tree().quit(int(not failure.is_empty()))


func _meet(role: String, approach: String) -> void:
	var key := role + "-" + approach
	var world: Node3D = main.world
	var anchor := world._npc_record_for_role(role).activity_root as Node3D
	var actor := world.story_actor(role) as Sprite3D
	var me := world.avatar as Sprite3D
	world.player.global_position = anchor.global_position + FROM[approach]
	world.player.velocity = Vector3.ZERO
	# Interactions are sampled in physics. Five fast GPU frames may all
	# present the previous partner if a close-up has just been dismissed.
	for tick in 2: await get_tree().physics_frame
	await _frames(3)
	if world.nearest.get("id", "") != SPOTS[role]:
		failure.append("proximity " + key + " got " + str(world.nearest.get("id", "")))
		return
	var source_pos: Vector3 = world.player.global_position
	var npc_pos := anchor.global_position
	var before: Vector3 = world.avatar_ground_anchor.position
	var shade: Vector3 = world.avatar_contact_shadow.position
	var npc_before: Vector3 = actor.get_parent_node_3d().position
	var staged_controls: String = world.facing
	world.interact()
	var lens := get_viewport().get_camera_3d()
	if main.encounter.role != role or main.modal_kind != "dialogue" or lens == world.camera:
		failure.append("missing close-up " + key)
		main._cancel_dialogue()
		return
	if Progress.settings.reduced_motion and not is_equal_approx(lens.size, 5.6): failure.append("motion during cut " + key)
	await get_tree().create_timer(0.62).timeout
	main.dialogue_panel.reveal_all()
	await _frames(3)
	var view := get_viewport().get_visible_rect().size
	var a := lens.unproject_position(actor.global_position)
	var b := lens.unproject_position(me.global_position)
	var baseline: float = world.AvatarRenderer.FEET_BASELINE + world.SPRITE_FOOT_GUARD_PIXELS
	var sole: Vector3 = me.global_position - lens.global_basis.y * (baseline - world.AvatarRenderer.CANVAS_SIZE.y * 0.5) * me.pixel_size
	var actual_mark := lens.unproject_position(world.avatar_contact_shadow.global_position)
	if lens.unproject_position(sole).distance_to(actual_mark) > 1.5: failure.append("feet left mark " + key)
	var gap := absf(a.x - b.x) / view.y
	var plaque := main.dialogue_panel.find_child("DialoguePlaque", true, false) as Control
	for part in ["DialoguePlaque","DialoguePortrait","DialogueAdvance","DialogueCancel","DialogueSubtitle"]:
		var piece := main.dialogue_panel.find_child(part, true, false) as Control
		if piece == null or not get_viewport().get_visible_rect().encloses(piece.get_global_rect()):
			failure.append("clipped " + key + " " + part)
	if world.last_avatar_direction != ("front_right" if role == "announcer" else "front_left"):
		failure.append("looking away from speaker " + key)
	var bottom := maxf(a.y, b.y) + 1.23 / lens.size * view.y
	if gap < 0.32 or minf(a.x,b.x) <= 0.0 or maxf(a.x,b.x) >= view.x: failure.append("overlap " + key)
	if bottom > plaque.get_global_rect().position.y + 1.0: failure.append("boots behind text " + key)
	if world.player.global_position.distance_to(source_pos) > 0.03 or anchor.global_position.distance_to(npc_pos) > 0.05:
		failure.append("moved world actor " + key)
	print("Review ", key, " gap ", snappedf(gap, 0.001), " clearance ", roundi(plaque.get_global_rect().position.y - bottom), " hidden ", main.encounter._hidden.size())
	if out.is_absolute_path():
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().save_png(out.path_join(key + ".png")) != OK:
			failure.append("write " + key)
	var hidden: Array = main.encounter._hidden.duplicate()
	if approach == "join":
		main._finish_dialogue()
		if main.modal_kind != "": main._close()
	else:
		main._cancel_dialogue()
	await _frames(3)
	for item in hidden:
		if not is_instance_valid(item) or not item.visible: failure.append("kept scenery hidden " + key)
	if not main.encounter.role.is_empty() or not world.meeting_direction.is_empty() or get_viewport().get_camera_3d() != world.camera:
		failure.append("camera restore " + key)
	for figure: Sprite3D in [actor, me]:
		if not is_zero_approx(figure.material_override.get_shader_parameter("portrait_fill")): failure.append("fill restore " + key)
	if not (world.avatar_ground_anchor.position - before).slide(Vector3.UP).is_zero_approx(): failure.append("anchor restore " + key)
	if not (world.avatar_contact_shadow.position - shade).slide(Vector3.UP).is_zero_approx(): failure.append("shadow restore " + key)
	if not (actor.get_parent_node_3d().position - npc_before).slide(Vector3.UP).is_zero_approx(): failure.append("npc mark restore " + key)
	if world.facing != staged_controls: failure.append("walker controls changed " + key)


func _frames(count: int) -> void:
	for i in count: await get_tree().process_frame
