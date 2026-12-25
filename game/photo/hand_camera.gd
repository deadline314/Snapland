extends "res://game/rides/ride_hud.gd"
## The player's own camera, held up anywhere in the park. The world's lens comes
## down to eye level and turns round the player; whoever lives nearby looks up.
## What the frame shows is what the picture holds: a second lens at the same place
## renders just that part. Main decides when it may be raised and gets the shots.
signal finished(shots: Array)
signal cue(sound: String)

const LongLens := preload("res://game/world/long_lens.gd")
const Wishes := preload("res://game/photo/photo_wishes.gd")
const Heads := preload("res://game/photo/photo_heads.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const PageKeys := preload("res://game/ui/page_keys.gd")
const Tags := preload("res://game/photo/finder_tags.gd")
const SHOT_SIZE := Vector2i(720, 900)
const SHOTS := 4
## Metres between the lens and whoever is in the picture.
const REACH := 13.0
## Metres of height in the whole view, close and far.
const ZOOM := Vector2(2.7, 8.5)
const TILT := Vector2(0.05, 0.62)
## Radians to either side of where the park is normally seen from.
const SWING := 1.05
## How much of the screen's height the frame takes.
const FRAME := 0.84
## Someone this near stands in the picture on purpose.
const COMPANY := 4.5
const NEARBY := 9.0
const RAISE := 0.38
const DEVELOP := 0.55
## A board reaches this far past its lettering.
const BOARD_EDGE := 0.35
## Two people closer than this to one line of sight overlap in the picture.
const SHOULDERS := 1.1
## Bigger batches are grass and pebbles.
const BATCH_LIMIT := 400
## Seconds between two looks at what stands in the way.
const LOOK_AGAIN := 0.1

var world: Node3D
var manual := false
var turn := 0.0
var tilt := 0.17
var height := 4.0
var shots: Array = []

var _figure: Sprite3D
var _booth: SubViewport
var _lens: Camera3D
var _lamp: OmniLight3D
var _aim := Vector3.ZERO
var _share := 0.0
var _closing := false
var _busy := 0.0
var _still := false
var _names: Array[String] = []
## Who the picture is about; nothing may stand between them and the lens.
var _sitters: Array[Vector3] = []
var _solids: Dictionary = {}
## Upright lettering close enough to come between the lens and somebody.
var _signs: Array[Label3D] = []
var _batches: Dictionary = {}
var _since_look := 0.0
## Sharpest distance: between where the player stands and where they are drawn.
var _focus_at := REACH
var _zone := ""
## What somebody asked for and this picture already has.
var _wish := ""
var _framing := Transform3D.IDENTITY
var _size := 0.0
var _v_offset := 0.0
var _focus := 0.0
var _near := 0.5


func raise(owner_world: Node3D, zone: String, region_tint: Color) -> void:
	name = "HandCamera"
	world = owner_world
	_zone = zone
	begin({"name": "隨身相機", "tint": region_tint}, SHOTS)
	left = 2.0
	asks = ["按方向鍵擺姿勢", "按十字鍵擺姿勢"]
	leaves = ["", ""]
	pose = "plain"
	_still = bool(_save().settings.get("reduced_motion", false))
	var lens: Camera3D = world.camera
	_framing = lens.global_transform
	_size = lens.size
	_v_offset = lens.v_offset
	_focus = lens.focus_depth
	_near = lens.near
	world.holding_camera = true
	world.occlusion_controller.set_resting(true)
	world._set_interaction_marker(null)
	world.show_walker(false)
	_stand_in()
	_call_together()
	_signs = _signs_near()
	world.get_tree().call_group("wish_corners", "hush", true)
	_visitors("gather", [_figure.global_position, (world._view_basis as Basis).x])
	_open_shutter()
	_find_side()
	# The camera brings its own little lamp, brighter where the light is poor. It is on from the start, so frame and picture match.
	_lamp.light_energy = 1.5 if zone != "welcome" or str(world.active_time_phase) == "night" else 0.5
	_share = 1.0 if _still else 0.0
	_point()
	_clear_signs()


func _exit_tree() -> void:
	put_back()


## The walk goes on exactly as it was before the camera came up.
func put_back() -> void:
	if not is_instance_valid(world): return
	for place in _places(): place.residents.listen([])
	_visitors("release")
	for sprite in _people(): _step_forward(sprite, 1.0)
	_signs.clear()
	_solids.clear()
	_batches.clear()
	if is_instance_valid(_figure): _figure.queue_free()
	if is_instance_valid(_lamp): _lamp.queue_free()
	world.show_walker(true)
	world.holding_camera = false
	if is_instance_valid(world.occlusion_controller): world.occlusion_controller.set_resting(false)
	if world.is_inside_tree(): world.get_tree().call_group("wish_corners", "hush", false)
	var lens: Camera3D = world.camera
	if is_instance_valid(lens):
		lens.global_transform = _framing
		lens.size = _size
		lens.v_offset = _v_offset
		lens.focus_depth = _focus
		lens.near = _near
	world = null


# --- Who is in it -------------------------------------------------------------------

func _places() -> Array[Node3D]:
	var found: Array[Node3D] = [world]
	var host: Variant = world.get("district_host")
	if is_instance_valid(host):
		for region: String in host.districts: found.append(host.districts[region])
	return found.filter(func(place: Node3D) -> bool: return is_instance_valid(place) and is_instance_valid(place.get("residents")))


## The people who came back, where this world has them.
func _visitors(call: StringName, with: Array = []) -> void:
	if is_instance_valid(world.get("homecomers")): world.homecomers.callv(call, with)


## Everyone within `reach` metres of the player: [figure, distance], nearest first.
func _neighbours(reach: float) -> Array:
	var found := []
	for place in _places():
		for figure: Node3D in place.residents.figures:
			var gap := figure.global_position.distance_to(world.player.global_position)
			if gap < reach and figure.is_visible_in_tree(): found.append([figure, gap])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return found


## They put the work down and look over; the nearest one shares the middle.
func _call_together() -> void:
	var names := []
	for row: Array in _neighbours(NEARBY): names.append(row[0].shown_name)
	for place in _places(): place.residents.listen(names)
	_aim = _figure.global_position
	_sitters = [_figure.global_position]
	var close := _neighbours(COMPANY)
	if not close.is_empty():
		_aim = _aim.lerp(close[0][0].global_position, 0.5)
		_sitters.append(close[0][0].global_position)
		height = clampf(3.4 + float(close[0][1]) * 0.75, ZOOM.x, ZOOM.y)
	_aim.y = _figure.global_position.y + 0.95


## Whose face is inside the picture, by id: residents, and "back:..." for somebody
## who came back.
func company() -> Array[String]:
	var found: Array[String] = []
	_names.clear()
	for row: Array in _neighbours(NEARBY):
		if not _in_frame(row[0]): continue
		found.append(str(row[0].get_meta("person", "")))
		_names.append(row[0].shown_name)
	if is_instance_valid(world.get("homecomers")):
		for figure: Node3D in world.homecomers.figures:
			if found.size() >= 8 or not _in_frame(figure): continue
			found.append("back:" + str(figure.id))
			_names.append(figure.shown_name)
	return found


## Whose heads are in the picture, for stamps that are worn: the player's exactly,
## everybody else's well enough to keep other stamps off their faces.
func _heads() -> Array:
	var found := [Heads.through(_lens, Vector2(SHOT_SIZE), _figure, Heads.of_doll(_figure.texture, pose), true)]
	for sprite: Sprite3D in _people():
		if sprite != _figure and sprite.is_visible_in_tree() and sprite.texture != null: found.append(Heads.through(_lens, Vector2(SHOT_SIZE), sprite, Heads.about(sprite, sprite.get_parent().get("id") != null), true))
	return found.filter(func(head: Dictionary) -> bool: return not head.is_empty())


func _in_frame(figure: Node3D) -> bool:
	var face := figure.global_position + Vector3(0, 1.1, 0)
	if _lens.is_position_behind(face): return false
	return Rect2(0.04, 0.04, 0.92, 0.92).has_point(_lens.unproject_position(face) / Vector2(SHOT_SIZE))


func _stand_in() -> void:
	_figure = Sprite3D.new()
	_figure.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(_figure)
	var at: Vector3 = world.player.global_position
	at.y = world.ground_surface_y(at)
	_figure.global_position = at
	Poses.dress(_figure, pose, world.avatar_appearance, world.avatar_equipped)
	world._set_living_sprite_material(_figure, 1, 0.0, 0.5, 0, false)
	if world.material_cache.has("actor_contact"):
		var mark := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(0.86, 0.42)
		mark.mesh = plane
		mark.material_override = world.material_cache.actor_contact
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.position.y = 0.03
		_figure.add_child(mark)


func strike(id: String) -> void:
	pose = "plain" if pose == id else id
	posed(pose)
	Poses.dress(_figure, pose, world.avatar_appearance, world.avatar_equipped)
	var paint := _figure.material_override as ShaderMaterial
	paint.set_shader_parameter("texture_albedo", _figure.texture)
	_visitors("answer")
	cue.emit("select")


# --- The lens -----------------------------------------------------------------------

func _open_shutter() -> void:
	_booth = SubViewport.new()
	_booth.size = SHOT_SIZE
	_booth.own_world_3d = false
	_booth.world_3d = world.get_world_3d()
	_booth.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_booth.msaa_3d = Viewport.MSAA_2X
	add_child(_booth)
	_lens = Camera3D.new()
	_booth.add_child(_lens)
	_lens.current = true
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("#ffe9cf")
	_lamp.omni_range = 7.0
	_lamp.light_specular = 0.1
	world.add_child(_lamp)


## Start from the side where nothing covers a face and nobody hides behind the
## player. Straight ahead wins when it is as good as the others.
func _find_side() -> void:
	var scenario := world.get_world_3d().scenario
	var least := INF
	for angle: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9]:
		var from := _stand(angle)
		var across := _way(angle).cross(Vector3.UP)
		var cost := absf(angle) * 0.4
		if _sitters.size() > 1: cost += maxf(0.0, 0.85 - absf((_sitters[1] - _sitters[0]).dot(across))) * 5.0
		var start := from.move_toward(_aim, _clear_from(from))
		for at in _sitters:
			for up: float in [0.75, 1.35]:
				var face := at + Vector3(0, up, 0) + _way(angle) * 0.25
				for id: int in RenderingServer.instances_cull_ray(start, face, scenario):
					if _covers(instance_from_id(id) as MeshInstance3D, start, face): cost += 1.0
		if cost < least:
			least = cost
			turn = angle


## The districts are built as a few big meshes, so their boxes say nothing: ask
## the triangles.
func _covers(thing: MeshInstance3D, from: Vector3, to: Vector3) -> bool:
	if thing == null or thing.mesh == null or not thing.is_visible_in_tree() or thing.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: return false
	var into := thing.global_transform.affine_inverse()
	var solid := _solid(thing.mesh)
	return solid != null and not solid.intersect_segment(into * from, into * to).is_empty()


## Every sign in reach. Lettering that turns to the lens has no board behind it.
func _signs_near() -> Array[Label3D]:
	var found: Array[Label3D] = []
	for place in _places():
		for label: Label3D in place.find_children("*", "Label3D", true, false):
			if label.billboard != BaseMaterial3D.BILLBOARD_DISABLED or label in found: continue
			if absf(label.global_basis.z.normalized().y) > 0.5: continue
			if label.global_position.distance_to(_figure.global_position) < REACH: found.append(label)
	return found


## The pictures of everybody who can be in the frame, the player's first.
func _people() -> Array[Sprite3D]:
	var found: Array[Sprite3D] = []
	if is_instance_valid(_figure): found.append(_figure)
	var figures := _neighbours(NEARBY).map(func(row: Array) -> Node3D: return row[0])
	if is_instance_valid(world.get("homecomers")): figures.append_array(world.homecomers.figures)
	for figure: Node3D in figures:
		for sprite: Node in figure.find_children("*", "Sprite3D", false, false): found.append(sprite)
	return found


## Whoever a sign would cover is drawn in front of it, along the same line of
## sight, so size and place in the picture stay as they are. The sign itself, its
## light and its shadow are left alone. The player came to be seen, so for them any
## solid thing counts; whoever minds a stall stays behind its counter.
func _clear_signs() -> void:
	var from := _stand(turn)
	var facing := Basis.looking_at(_aim - from)
	var near := _clear_from(from)
	var people := _people()
	var hidden: Array[Sprite3D] = []
	for sprite in people:
		var at := sprite.global_position
		if (at - from).dot(-facing.z) <= near: continue
		if _under_sign(at, from, facing) or (sprite == _figure and _covered(at, from, facing)): hidden.append(sprite)
	for sprite in people:
		var way := sprite.global_position - from
		var depth := way.dot(-facing.z)
		var forward := sprite in hidden
		# Anyone standing before them comes along, so nobody changes places.
		for other in hidden:
			var gap := sprite.global_position - other.global_position
			if gap.dot(-facing.z) < 0.0 and absf(gap.dot(facing.x)) < SHOULDERS: forward = true
		# Just behind the plane where the lens begins to see, nearest first.
		var drawn := near + 0.0005 + (depth - near) * 0.0001
		_step_forward(sprite, share_for(near, depth, drawn) if forward and drawn < depth else 1.0)
	_focus_at = REACH if _figure not in hidden else (near + REACH) * 0.5


## The engine blends the depth it stores, not the distance: 1 is where the figure
## stands and 0 is the plane where the lens begins to see.
static func share_for(near: float, depth: float, drawn: float) -> float:
	return (1.0 - near / drawn) / (1.0 - near / depth)


func _step_forward(sprite: Sprite3D, share: float) -> void:
	var paint := sprite.material_override as ShaderMaterial
	if paint != null: paint.set_shader_parameter("lens_share", share)


## True when the board round some lettering lies over a face. `at` is the spot
## between the soles.
func _under_sign(at: Vector3, from: Vector3, facing: Basis) -> bool:
	for label in _signs:
		if not is_instance_valid(label) or not (label.get_parent() as Node3D).is_visible_in_tree(): continue
		var onto := label.global_transform.affine_inverse()
		var board := label.get_aabb()
		var room := Rect2(board.position.x, board.position.y, board.size.x, board.size.y).grow(BOARD_EDGE)
		for point in _face(at, facing):
			var start := onto * from
			var end := onto * point
			if start.z * end.z >= 0.0: continue
			var on_way := start.z / (start.z - end.z)
			if room.has_point(Vector2(lerpf(start.x, end.x, on_way), lerpf(start.y, end.y, on_way))): return true
	return false


## The same for everything else the lens does not already leave out. Butterflies
## and drifting ash only pass by.
func _covered(at: Vector3, from: Vector3, facing: Basis) -> bool:
	var scenario := world.get_world_3d().scenario
	for point in _face(at, facing):
		var start := from.move_toward(point, _clear_from(from))
		for id: int in RenderingServer.instances_cull_ray(start, point, scenario):
			var thing := instance_from_id(id) as GeometryInstance3D
			if thing == null or thing == world.lens_finish or thing.find_parent("WorldAmbience") != null: continue
			if _meets(thing, start, point, facing): return true
	return false


func _face(at: Vector3, facing: Basis) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for up: float in [1.8, 1.4, 1.0]:
		for across: float in [-0.35, 0.0, 0.35]: points.append(at + Vector3(0, up, 0) + facing.x * across)
	return points


func _meets(thing: GeometryInstance3D, from: Vector3, to: Vector3, facing: Basis) -> bool:
	if thing is MeshInstance3D: return _covers(thing, from, to)
	if not thing.is_visible_in_tree() or thing.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: return false
	if thing is Sprite3D: return _picture_covers(thing, from, to, facing)
	var batch := thing as MultiMeshInstance3D
	if batch == null or batch.multimesh == null or batch.multimesh.mesh == null or batch.multimesh.instance_count > BATCH_LIMIT: return false
	if not _batches.has(batch):
		var places: Array[Transform3D] = []
		for index in batch.multimesh.instance_count:
			var place := batch.global_transform * batch.multimesh.get_instance_transform(index)
			if absf(place.basis.determinant()) > 0.000001: places.append(place.affine_inverse())
		_batches[batch] = places
	var body := batch.multimesh.mesh.get_aabb()
	for onto: Transform3D in _batches[batch]:
		var start := onto * from
		if body.has_point(start) or body.intersects_segment(start, onto * to) != null: return true
	return false


## Lamp posts and trees are pictures that turn to the lens. People are too, but
## somebody standing before somebody else is what a group photo is.
func _picture_covers(thing: Sprite3D, from: Vector3, to: Vector3, facing: Basis) -> bool:
	var paint := thing.material_override as ShaderMaterial
	if thing.texture == null or paint == null or int(paint.get_shader_parameter("motion_kind")) != 0: return false
	var depth := (thing.global_position - from).dot(-facing.z)
	var whole := (to - from).dot(-facing.z)
	if depth <= 0.0 or depth >= whole: return false
	var spot := from.lerp(to, depth / whole) - thing.global_position
	var size := thing.global_basis.get_scale() * thing.pixel_size
	return thing.get_item_rect().has_point(Vector2(spot.dot(facing.x) / size.x, -spot.dot(facing.y) / size.y))


func _solid(shape: Mesh) -> TriangleMesh:
	if shape == null: return null
	if not _solids.has(shape): _solids[shape] = shape.generate_triangle_mesh()
	return _solids[shape]


func _way(angle: float) -> Vector3:
	var home: Vector3 = world.CAMERA_OFFSET
	return Vector3(home.x, 0, home.z).normalized().rotated(Vector3.UP, angle)


func _stand(angle: float) -> Vector3:
	return _aim + (_way(angle) * cos(tilt) + Vector3.UP * sin(tilt)) * REACH


## Everything the two lenses do follows from turn, tilt and height.
func _point() -> void:
	var lens: Camera3D = world.camera
	var from := _stand(turn)
	var there := Transform3D(Basis.looking_at(_aim - from), from)
	var ease := smoothstep(0.0, 1.0, _share)
	lens.global_transform = _framing.interpolate_with(there, ease)
	lens.size = lerpf(_size, height, ease)
	lens.v_offset = lerpf(_v_offset, 0.0, ease)
	lens.focus_depth = lerpf(_focus, REACH, ease)
	lens.near = lerpf(_near, _clear_from(from), ease)
	lens.refresh()
	_lens.global_transform = there
	_lens.fov = LongLens.fov_for(height * FRAME, REACH)
	_lens.near = _clear_from(from)
	_lens.far = lens.far
	_lamp.global_position = _aim + _way(turn) * 3.2 + Vector3.UP * 1.6


## A post or a wall between the lens and the people is left out, but never the
## ground in front of their feet.
func _clear_from(from: Vector3) -> float:
	var half := atan(height * 0.5 / REACH)
	var ground := (from.y - _figure.global_position.y) / maxf(0.05, sin(tilt + half)) * cos(half)
	var front := REACH
	var toward := (from - _aim).normalized()
	for at in _sitters: front = minf(front, REACH - (at + Vector3(0, 0.95, 0) - _aim).dot(toward))
	return clampf(minf(front - 0.7, ground - 0.4), 0.5, REACH)


func _process(delta: float) -> void:
	super(delta)
	if world == null: return
	if not manual: _steer(delta)
	advance(delta)


func advance(delta: float) -> void:
	if world == null: return
	_share = move_toward(_share, 0.0 if _closing else 1.0, delta / RAISE)
	if _closing and (_share <= 0.0 or _still or not shots.is_empty()):
		var taken := shots
		put_back()
		finished.emit(taken)
		return
	_point()
	_since_look += delta
	if _since_look >= LOOK_AGAIN:
		_since_look = 0.0
		_clear_signs()
	_wish = Wishes.line(Wishes.closest(_save().wishes, {"who": company(), "zone": _zone, "phase": str(world.active_time_phase), "pose": pose, "source": "walk:" + _zone}))
	if _busy > 0.0:
		_busy -= delta
		if _busy <= 0.0 and shots.size() >= SHOTS: _closing = true


func _steer(delta: float) -> void:
	if _closing: return
	# The pad used last holds the camera, whatever its number is.
	var pad := maxi(Prompts.device, 0)
	var push := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
	if push.length() < 0.25: push = Vector2.ZERO
	push += Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var closer := float(Input.is_physical_key_pressed(KEY_E) or Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_SHOULDER)) - float(Input.is_physical_key_pressed(KEY_Q) or Input.is_joy_button_pressed(pad, JOY_BUTTON_LEFT_SHOULDER))
	var pulled := Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y)
	if absf(pulled) >= 0.25: closer = clampf(closer - pulled, -1.0, 1.0)
	look(push * delta * Vector2(0.9, -0.5))
	zoom(-closer * delta * 3.2)


func look(by: Vector2) -> void:
	turn = clampf(turn + by.x, -SWING, SWING)
	tilt = clampf(tilt + by.y, TILT.x, TILT.y)


func zoom(by: float) -> void:
	height = clampf(height + by, ZOOM.x, ZOOM.y)


# --- Hands --------------------------------------------------------------------------

func handle(event: InputEvent) -> bool:
	if world == null or _closing: return true
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT: look(event.relative * Vector2(-0.004, 0.003))
		return false
	# One picture for one pull, however long the trigger stays down.
	if event is InputEventJoypadMotion:
		if PageKeys.shelf(event) == 1: snap()
		return event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
	if not event.is_pressed() or event.is_echo(): return event is InputEventKey
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT: snap()
			MOUSE_BUTTON_WHEEL_UP: zoom(-0.4)
			MOUSE_BUTTON_WHEEL_DOWN: zoom(0.4)
			_: return false
		return true
	if event is InputEventKey:
		match event.keycode:
			KEY_UP: strike("cheer")
			KEY_LEFT: strike("wave")
			KEY_RIGHT: strike("camera")
			KEY_DOWN: strike("duck")
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: snap()
			KEY_ESCAPE, KEY_R: lower()
		return true
	if event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_DPAD_UP: strike("cheer")
			JOY_BUTTON_DPAD_LEFT: strike("wave")
			JOY_BUTTON_DPAD_RIGHT: strike("camera")
			JOY_BUTTON_DPAD_DOWN: strike("duck")
			JOY_BUTTON_A, JOY_BUTTON_X: snap()
			JOY_BUTTON_B, JOY_BUTTON_START: lower()
		return true
	return false


## Down again. Pictures already taken go on to the sticker machine.
func lower() -> void:
	if _busy > 0.0: return
	_closing = true
	if shots.is_empty(): cue.emit("back")


func snap() -> void:
	if _busy > 0.0 or _closing or _share < 1.0 or shots.size() >= SHOTS: return
	_busy = DEVELOP
	_point()
	_clear_signs()
	var number := shots.size()
	var row := {"image": null, "pose": pose, "guest": false, "who": company(), "phase": str(world.active_time_phase), "heads": _heads()}
	shots.append(row)
	flash(number)
	cue.emit("shutter")
	if DisplayServer.get_name() == "headless": return
	if is_instance_valid(world.lens_finish): world.lens_finish.pull_focus(_focus_at)
	_booth.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_booth): return
	row.image = _booth.get_texture().get_image()
	develop(number, ImageTexture.create_from_image(row.image), false)


# --- What the screen shows ------------------------------------------------------------

func frame_rect() -> Rect2:
	var tall := size.y * FRAME
	var wide := tall * SHOT_SIZE.x / SHOT_SIZE.y
	return Rect2((size - Vector2(wide, tall)) * 0.5, Vector2(wide, tall))


## Left of the frame and above the four poses.
func tag_room() -> Rect2:
	var frame := frame_rect()
	return Rect2(18.0, frame.position.y, maxf(1.0, frame.position.x - 18.0 - 24.0), maxf(1.0, size.y - 306.0 - frame.position.y))


func _draw() -> void:
	var font := Paper.font()
	var enter := smoothstep(0.0, 1.0, _share)
	var frame := frame_rect()
	var shade := Color(0.03, 0.03, 0.06, 0.5 * enter)
	draw_rect(Rect2(0, 0, size.x, frame.position.y), shade)
	draw_rect(Rect2(0, frame.end.y, size.x, size.y - frame.end.y), shade)
	draw_rect(Rect2(0, frame.position.y, frame.position.x, frame.size.y), shade)
	draw_rect(Rect2(frame.end.x, frame.position.y, size.x - frame.end.x, frame.size.y), shade)
	_corners(frame.grow(10.0 * (1.0 - enter)), Color(CREAM, enter))
	if not _names.is_empty(): _shadowed(font, frame.position + Vector2(18, 36), "入鏡：" + "、".join(_names), 19, Color(CREAM, enter))
	if not _wish.is_empty():
		var wide := font.get_string_size(_wish, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		_shadowed(font, Vector2((size.x - wide) * 0.5, frame.end.y + 36), _wish, 19, Color("#ffd87a", enter))
	_strip(font, enter)
	_poses(font, enter)
	Tags.draw(self, tag_room(), font, Paper.physical_scale(self), enter, "snap" if _busy > 0.0 else "")
	if _flash > 0.0: draw_rect(frame, Color(1, 0.98, 0.94, _flash * _flash))


func _corners(frame: Rect2, tone: Color) -> void:
	const ARM := 34.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE]:
		var at := frame.position + frame.size * corner
		var inward := Vector2.ONE - corner * 2.0
		for shade: Array in [[Color(0, 0, 0, 0.45 * tone.a), 7.0], [tone, 3.5]]:
			draw_polyline(PackedVector2Array([at + Vector2(ARM * inward.x, 0), at, at + Vector2(0, ARM * inward.y)]), shade[0], shade[1], true)
