extends Node
## Real island, no substituted actors. Use --fixed-fps 30 and pass either
## 'heroes' or 'staff'. Only camera position and scripted input are directed.
## Stream JPEG frames to one append-only file for an external video encoder.
const Park := preload("res://game/world/park_world.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const Guard := preload("res://game/core/test_save_guard.gd")
const DIRECTIONS := ["front","front_right","right","back_right","back","back_left","left","front_left"]
const CAPTIONS := ["正面","右前","往右","右後","背面","左後","往左","左前"]
const STAFF := {"ticket":"票票", "imp":"小角", "announcer":"阿浪"}
const POSITION := Vector3(0, 0.25, -26)
var world: Park
var film: FileAccess
var title: Label
var current := ""
var aim := POSITION
var failed := false
var count := 0
var sizes: Dictionary = {}
var profile: Dictionary = {}
var sequence: Array[String] = []
var start_position := POSITION


func _make_world() -> Park:
	return Park.new()


func _ready() -> void:
	if DisplayServer.get_name() == "headless" or not Guard.validate_save_path(OS.get_environment("SNAPLAND_SAVE_PATH"), OS.get_user_data_dir()).is_empty():
		_abort("Use the isolated native runner")
		return
	var target := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if not target.is_absolute_path():
		_abort("No output directory")
		return
	film = FileAccess.open(target.path_join("stride.mjpeg"), FileAccess.WRITE)
	if film == null:
		_abort("Cannot open review film")
		return
	var args := OS.get_cmdline_user_args()
	if "arch" in args: start_position.z = -15.0
	get_window().content_scale_size = get_window().size
	world = _make_world()
	add_child(world)
	world.allow_follow_interpolation = false
	world.camera.size = 5.7
	var ui := CanvasLayer.new()
	add_child(ui)
	title = Paper.label("", 20, Color("#fff4d2"))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.add_theme_color_override("font_shadow_color", Color("#231527"))
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.position = Vector2(22,16)
	title.size = Vector2(420,42)
	ui.add_child(title)
	process_priority = -10
	world.place_player(start_position)
	if "wardrobe" in args:
		var look := world.avatar_appearance.duplicate()
		look.hair = "curly"
		look.skin = "deep"
		world.set_avatar_look(look, {"outfit":"outfit-rainvest", "hat":"hat-sailor"})
	if "dyes" in args:
		world.set_avatar_look({"skin":"deep","hair":"windswept"}, {"outfit":"outfit-gold"})
	for i in 10: await get_tree().process_frame
	await _scene(args)
	if film.get_error() != OK: failed = true
	film.close()
	print("Review motion frames ", count)
	if not profile.is_empty(): print("Review art heights ", JSON.stringify(profile))
	print("Review cues ", ", ".join(sequence))
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if count == 0 or failed: _abort("Incomplete motion evidence")
	else:
		print("PASS: continuous island performance with a fixed lens")
		get_tree().quit()


func _scene(args: PackedStringArray) -> void:
	if "heroes" in args or "wardrobe" in args or "arch" in args or "dyes" in args:
		await _promenade()
	if "staff" in args:
		for role: String in STAFF:
			await _stand_beside(role)
			if "return" in args: await _stand_beside(role)


func _abort(message: String) -> void:
	push_error(message)
	get_tree().quit(2)


func _process(_delta: float) -> void:
	if world == null or not is_instance_valid(world): return
	var camera := world.camera
	var mark: Vector3 = world.player.global_position if current == "" else aim
	camera.position = mark + Park.CAMERA_OFFSET
	camera.look_at(mark + Vector3.UP * 1.1)
	world._update_sprite_grounding()


func _promenade() -> void:
	current = ""
	for index in 8:
		_mark(CAPTIONS[index])
		world.place_player(start_position)
		world.facing = DIRECTIONS[index]
		world.settle_avatar()
		var heading := Vector2.DOWN.rotated(-index * PI / 4).snapped(Vector2(0.01, 0.01))
		var keys := []
		if heading.x != 0: keys.append("move_right" if heading.x > 0 else "move_left")
		if heading.y != 0: keys.append("move_down" if heading.y > 0 else "move_up")
		await _shoot(7)
		for key in keys: Input.action_press(key)
		await _shoot(36)
		for key in keys: Input.action_release(key)
		await _shoot(12)
	_mark("慢走　·　加速　·　折返")
	world.place_player(start_position)
	_shift(true)
	Input.action_press("move_right")
	await _shoot(62)
	_shift(false)
	await _shoot(28)
	Input.action_release("move_right")
	Input.action_press("move_left")
	await _shoot(52)
	Input.action_release("move_left")
	await _shoot(20)


func _shift(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_SHIFT
	event.physical_keycode = KEY_SHIFT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _stand_beside(role: String) -> void:
	current = role
	var actor: Dictionary = world._npc_record_for_role(role)
	var anchor: Node3D = actor.activity_root
	var sprite: Sprite3D = actor.sprite
	var at := anchor.global_position
	# Frame the whole route, even when the actor has already turned around.
	for data in world.npc_activity._records:
		if data.target.get_ref() == sprite:
			at = anchor.get_parent_node_3d().to_global(data.baseline_anchor_position)
			break
	# Keep the actual patrol and do not normalise any Sprite for the recording.
	var side := 1.0 if role in ["imp", "ticket"] else -1.0
	var place := at + Vector3((2.65 if role == "ticket" else 2.1) * side,0.05,0.0)
	place.y = world.ground_surface_y(place) + 0.16
	world.place_player(place)
	world.facing = "front"
	world.settle_avatar()
	aim = (at + place) * 0.5 + Vector3.RIGHT * (0.35 if role == "ticket" else 0.0)
	aim.y = world.ground_surface_y(at)
	var recent: Array[PackedByteArray] = []
	var waiting_for_rest := true
	var walking := false
	var rest := 0
	var settled := false
	var start := count
	var heading := ""
	_mark(STAFF[role] + "　·　同鏡頭")
	for i in 660:
		await RenderingServer.frame_post_draw
		var cues: Dictionary = {}
		for data in world.npc_activity._records:
			if str(data.role) == role and data.target.get_ref() == sprite:
				cues = data
				break
		if cues.is_empty(): break
		var cue: String = cues.action
		if waiting_for_rest:
			if cue not in ["stand", "idle"]: continue
			waiting_for_rest = false
		_measure(sprite, role + "/" + cue)
		_measure(world.avatar, "traveller/stand")
		if not walking:
			if cue != "walk":
				if i > 5:
					if recent.size() >= 20: recent.pop_front()
					recent.append(_image())
				continue
			for prior in recent: _append(prior)
			walking = true
			heading = cues.direction
		_append(_image())
		if cue != "walk" and cue != "depart" and cue != "settle":
			rest += 1
			if rest >= 18:
				settled = true
				break
		else: rest = 0
	print("Review ",role," ",heading," ",start,"–",count," restored=",settled)
	if not walking or not settled: failed = true


func _measure(actor: Sprite3D, tag: String) -> void:
	var source := actor.texture
	if source == null or not source is ImageTexture: return
	var key := source.get_instance_id()
	if not sizes.has(key):
		var pixels := source.get_image()
		if pixels == null: return
		# The transparent bleed of the original art is not a visible shoe.
		var data := pixels.get_data()
		var first := pixels.get_height()
		var last := -1
		for i in range(3, data.size(), 4):
			if data[i] < 128: continue
			var row := i / (4 * pixels.get_width())
			first = mini(first, row)
			last = maxi(last, row)
		sizes[key] = last - first + 1
	var h := snappedf(sizes[key] * actor.pixel_size * actor.global_basis.y.length(), 0.001)
	var bounds: Array = profile.get(tag,[h,h])
	profile[tag] = [minf(h,bounds[0]),maxf(h,bounds[1])]


func _mark(label: String) -> void:
	sequence.append("%s %d" % [label,count])
	title.text = label


func _shoot(length: int) -> void:
	for i in length:
		await RenderingServer.frame_post_draw
		_append(_image())


func _image() -> PackedByteArray:
	return get_viewport().get_texture().get_image().save_jpg_to_buffer(0.92)


func _append(frame: PackedByteArray) -> void:
	if frame.is_empty() or not film.store_buffer(frame): failed = true
	count += 1
