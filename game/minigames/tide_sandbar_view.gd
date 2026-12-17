extends Control
class_name TideSandbarView

## HD-2D sandbar: a small 3D diorama whose water plane rises over the sand corridors,
## with whole authored traveller frames as billboards. The model is the only simulation.
signal command_requested(command: String, pressed: bool, source: String)
const Paper = preload("res://game/ui/paper_ui.gd")
const FontProfiles = preload("res://game/ui/font_profiles.gd")
const Model = preload("res://game/minigames/tide_sandbar_model.gd")
const AvatarRendererScript = preload("res://game/world/avatar_renderer.gd")
const Props = preload("res://game/ui/pixel_props.gd")
const StageProps = preload("res://game/minigames/stage_props.gd")
const Scenery = preload("res://game/world/scenery_kit.gd")
const DESIGN_SIZE := Vector2(1280, 720)
const STAGE := Rect2(24, 208, 1232, 364)
const GAUGE := Rect2(1058, 222, 186, 336)
const COMMANDS := ["left", "up", "down", "right", "run", "mark", "tide_pause"]
const BUTTON_LABELS := ["A / ← 左", "W / ↑ 上", "S / ↓ 下", "D / → 右", "Shift 跑步", "空白／E 路標", "T 水位暫停"]
const BUTTON_ICONS := ["left", "up", "down", "right", "power", "sail", "wait"]
const STATUS_PLATE := Rect2(24, 140, 1232, 62)
const HELP_TEXT := "按住方向走、Shift 跑；在沙丘或礁石中央插路標。紅框沙路即將淹沒，金圈是下一個安全高點。"
const OCTANTS := ["right", "front_right", "front", "front_left", "left", "back_left", "back", "back_right"]
const Stride = preload("res://game/minigames/visitor_stride.gd")
const Contact := preload("res://game/world/ambience_sprites.gd")
const LANDING_LENGTH := 0.9
const SPRITE_HEIGHT := 1.50
const SCALE := SPRITE_HEIGHT / AvatarRendererScript.CANVAS_SIZE.y
const ANCHOR_Y := AvatarRendererScript.FEET_BASELINE - AvatarRendererScript.CANVAS_SIZE.y * 0.5
const HELPER_APPEARANCE := {"skin": "bronze", "hair": "curly", "hair_color": "chestnut", "face": "cheerful"}
const HELPER_EQUIPPED := {"outfit": "outfit-tide", "hat": "hat-none"}
var _snapshot: Dictionary = {}
var _time_phase := "noon"
var _reduced_motion := false
var _pointer_owners: Dictionary = {}
var _viewport: SubViewport
var _world: Node3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _environment: Environment
var _water: MeshInstance3D
var _water_material: ShaderMaterial
var _anchor_nodes: Dictionary = {}
var _flags: Dictionary = {}
var _anchor_labels: Dictionary = {}
var _corridor_nodes: Dictionary = {}
var _warnings: Dictionary = {}
var _corridor_labels: Dictionary = {}
var _safe_ring: MeshInstance3D
var _player: Sprite3D
var _helper: Sprite3D
var _rope: Line2D
var _materials: Dictionary = {}
var _renderer: AvatarRendererScript
var _appearance: Dictionary = AvatarRendererScript.DEFAULT_APPEARANCE
var _equipped: Dictionary = {"outfit": "outfit-tide", "hat": "hat-none"}
var _stride := Stride.new(SCALE, Model.RUN_SPEED)
var _last_step := -2
var _last_direction := ""
var _wardrobe_bound := false
var _raft: MeshInstance3D
var _contact: MeshInstance3D
var _layout_variant := -1

static func button_rect(command: String) -> Rect2:
	return Rect2(28 + COMMANDS.find(command) * 176, 590, 168, 56)

static func command_at(point: Vector2) -> String:
	for command in COMMANDS:
		if button_rect(command).has_point(point):
			return command
	return ""

static func pointer_source(event: InputEvent) -> String:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		return "mouse"
	if event is InputEventScreenTouch:
		return "touch:%d" % event.index
	return ""

static func direction_name(facing: Vector2) -> String:
	if not facing.is_finite() or facing.is_zero_approx():
		return "front"
	return OCTANTS[posmod(roundi(facing.angle() / (PI / 4.0)), 8)]

func handle_pointer(event: InputEvent, point: Vector2) -> bool:
	var source := pointer_source(event)
	if source.is_empty():
		return false
	if not event.pressed:
		if not _pointer_owners.has(source):
			return false
		var command: String = _pointer_owners[source]
		_pointer_owners.erase(source)
		command_requested.emit(command, false, source)
		queue_redraw()
		return true
	if not point.is_finite():
		return false
	var command := command_at(point)
	if command.is_empty():
		return false
	if not _pointer_owners.has(source):
		_pointer_owners[source] = command
		command_requested.emit(command, true, source)
		queue_redraw()
	return true

func clear_pointer_input(emit_releases: bool = true) -> void:
	if emit_releases:
		for source in _pointer_owners:
			command_requested.emit(_pointer_owners[source], false, source)
	_pointer_owners.clear()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_pointer_input()
		command_requested.emit("clear", false, "lifecycle")

func _gui_input(event: InputEvent) -> void:
	var point := Vector2.ZERO
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		point = event.position
	if handle_pointer(event, point):
		accept_event()

func bind_visitor(look: Dictionary, gear: Dictionary, source: AvatarRendererScript = null) -> void:
	_appearance = look.duplicate()
	_equipped = gear.duplicate()
	_wardrobe_bound = true
	_last_direction = ""
	if source != null: _renderer = source

func _ready() -> void:
	custom_minimum_size = DESIGN_SIZE
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS
	var progress := get_node_or_null("/root/Progress")
	if not _wardrobe_bound and progress != null and progress.get("appearance") is Dictionary and progress.get("equipped") is Dictionary:
		_appearance = progress.appearance
		_equipped = progress.equipped
	if not _snapshot.is_empty():
		_create_stage()
		_apply_snapshot()

func present(state: Dictionary, time_phase: String, reduced_motion: bool) -> void:
	_snapshot = state
	_time_phase = time_phase
	_reduced_motion = reduced_motion
	if _world == null and is_inside_tree() and not state.is_empty():
		_create_stage()
	if _world != null:
		_apply_snapshot()
	queue_redraw()

func _material(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, alpha)
	material.roughness = 0.9
	if alpha < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material

func _mesh_node(node_name: String, mesh: Mesh, at: Vector3, parent: Node3D, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node

func _box(node_name: String, dimensions: Vector3, at: Vector3, parent: Node3D, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return _mesh_node(node_name, mesh, at, parent, material)

func _label3d(text: String, at: Vector3, parent: Node3D, font_size: int = 40) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = FontProfiles.current_font()
	label.font_size = font_size
	label.pixel_size = 0.011
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 2
	label.outline_render_priority = 1
	label.modulate = Paper.PAPER
	label.outline_modulate = Paper.DEEP
	label.outline_size = 8
	label.position = at
	parent.add_child(label)
	return label

func _sprite(node_name: String) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = node_name
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	# These two board tokens must remain legible beside the tall flags. Depth
	# against the water is represented by the rescue ring during a rope pull.
	sprite.no_depth_test = true
	sprite.render_priority = 4
	sprite.shaded = false
	sprite.pixel_size = SCALE
	_world.add_child(sprite)
	return sprite

func _create_stage() -> void:
	var container := SubViewportContainer.new()
	container.name = "SpatialStage"
	container.position = STAGE.position
	container.size = STAGE.size
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.show_behind_parent = true
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.name = "SandbarViewport"
	_viewport.size = Vector2i(STAGE.size)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.gui_disable_input = true
	_viewport.world_3d = World3D.new()
	container.add_child(_viewport)
	_world = Node3D.new()
	_world.name = "Sandbar"
	_viewport.add_child(_world)
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("#d6e2d6")
	_environment.ambient_light_energy = 0.55
	var environment_node := WorldEnvironment.new()
	environment_node.environment = _environment
	_world.add_child(environment_node)
	_sun = DirectionalLight3D.new()
	_sun.name = "SandbarSun"
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40
	_world.add_child(_sun)
	StageProps.dress_lighting(_environment, _sun)
	_camera = Camera3D.new()
	_camera.name = "SandbarCamera"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	# Frames the whole sandbar left of the water gauge at a 35 degree HD-2D pitch.
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.size = 8.0
	var center := Vector3(1.40, 1.05, 0)
	_camera.position = center + Vector3(0, sin(deg_to_rad(35.0)), cos(deg_to_rad(35.0))) * 30.0
	_world.add_child(_camera)
	_camera.look_at(center)
	_camera.current = true
	for item in [["wet", "#b19669"], ["dry", "#e7d09b"], ["flag", "#e8735a"], ["camp_flag", "#f2c45e"], ["warning", "#ff7b5c"], ["safe", "#ffd36a"]]:
		_materials[item[0]] = _material(Color(item[1]))
	_materials.seabed = StageProps.stone(Color("#6f7f6a"), 1.0)
	_materials.reef = StageProps.stone(Color("#8a948a"), 1.0, Model.ANCHOR_HEIGHT * 0.45)
	_materials.grass = StageProps.painted(Color("#8fb27a"))
	_materials.camp = StageProps.painted(Color("#d9b783"))
	_materials.tent = StageProps.painted(Color("#e8735a"))
	_materials.pole = StageProps.wood(Color("#6d5236"), 0.08)
	_materials.sculpt = StageProps.sculpt_material()
	_water_material = StageProps.water(Color("#3d8ea3"), true)
	_water_material.set_shader_parameter("opacity", 0.62)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(44, 32)
	_mesh_node("SeaFloor", floor_mesh, Vector3(-1.5, -0.02, 0), _world, _materials.seabed)
	# Stones on the seabed read through the water as depth, not one flat colour.
	for at: Vector3 in [Vector3(-4.6, -0.02, 2.6), Vector3(5.8, -0.02, 3.1), Vector3(-2.2, -0.02, -3.4), Vector3(7.4, -0.02, -2.2), Vector3(0.9, -0.02, 3.6)]:
		StageProps.add(_world, "SeabedRock", StageProps.rock_mesh(0.32 + fposmod(at.x, 0.3), 0.22, Color("#7d8a80")), _materials.sculpt, at)
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(44, 32)
	_water = _mesh_node("Water", water_mesh, Vector3(-1.5, 0.1, 0), _world, _water_material)
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := TorusMesh.new()
	ring.inner_radius = 1.05
	ring.outer_radius = 1.22
	_safe_ring = _mesh_node("NextSafeRing", ring, Vector3.ZERO, _world, _materials.safe)
	_safe_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rope = Line2D.new()
	_rope.name = "Rope"
	_rope.width = 5.5
	_rope.antialiased = true
	_rope.default_color = Paper.DEEP
	_rope.show_behind_parent = true
	add_child(_rope)
	_rope.visible = false
	_player = _sprite("Traveller")
	_helper = _sprite("Helper")
	_raft = StageProps.add(_world, "RescueSkiff", _skiff(), _materials.sculpt)
	var contact := PlaneMesh.new()
	contact.size = Vector2(0.79, 0.54)
	var soft := _material(Color.WHITE, 0.96)
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soft.albedo_texture = Contact.shadow_blob()
	_contact = _mesh_node("Footfall", contact, Vector3.ZERO, _world, soft)
	_contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var support := _mesh_node("CompanionFootfall", contact, Vector3(0, 0.01, 0), _raft, soft)
	support.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _renderer == null: _renderer = AvatarRendererScript.new()
	_helper.texture = _renderer.texture(HELPER_APPEARANCE, HELPER_EQUIPPED, "front", 0, "idle")
	_build_layout()

## Anchors move between variants, so terrain is rebuilt only when the layout changes.
## The oak deck, rails, bollards and life ring of the companion's tender
## share a single mesh across all six berths.
func _skiff() -> ArrayMesh:
	var parts := Scenery.Sculpt.new()
	var teak := Color("#986137")
	var cream := Color("#fff0c6")
	var red := Color("#cd483b")
	parts.tube(Vector3(0, -0.28, 0), 0.46, 0.67, 0.44, Color("#37616b"), 12)
	parts.tube(Vector3(0, -0.14, 0), 0.65, 0.68, 0.13, red, 12)
	parts.tube(Vector3(0, -0.05, 0), 0.68, 0.68, 0.07, cream, 12)
	for index in 5:
		var z := (index - 2) * 0.23
		parts.box(Vector3(0, -0.018, z), Vector3(1.27 - z * z * 2.32, 0.036, 0.22), teak.lightened(0.08 * (index % 2)))
	for side in [-1, 1]:
		parts.box(Vector3(side * 0.53, 0.06, 0), Vector3(0.10, 0.14, 0.65), Color("#80452e"))
		parts.tube(Vector3(side * 0.5, 0.15, -0.26), 0.065, 0.07, 0.38, cream)
		parts.tube(Vector3(side * 0.5, 0.31, -0.26), 0.09, 0.09, 0.06, red)
	for index in 12:
		var angle := TAU * index / 12.0
		parts.box(Vector3(sin(angle) * 0.17, 0.02 + cos(angle) * 0.17, 0.63), Vector3(0.102, 0.10, 0.09), cream if index % 3 == 0 else red, Basis(Vector3.BACK, -angle))
	return parts.mesh()

func _berth() -> Vector2:
	match str(_snapshot.helper_anchor):
		"camp", "highland": return Vector2(-1.69, 0.20)
		"dune": return Vector2(-1.72, -2.32 if _layout_variant == 0 else 2.32)
		"reef_north": return Vector2(1.73, -0.32)
		"reef_south": return Vector2(1.73, 0.32)
	return Vector2(1.69, 0.20)

func _build_layout() -> void:
	_stride.reset()
	_layout_variant = int(_snapshot.get("variant", 0))
	for group in [_anchor_nodes, _corridor_nodes]:
		for node: Node in group.values():
			# Detach now so rebuilt anchors keep their exact names.
			node.get_parent().remove_child(node)
			node.queue_free()
		group.clear()
	_flags.clear()
	_anchor_labels.clear()
	_warnings.clear()
	_corridor_labels.clear()
	for row: Dictionary in _snapshot.get("corridors", []):
		var from: Vector2 = row.from
		var to: Vector2 = row.to
		var node := Node3D.new()
		node.name = "Corridor_%s" % row.id
		node.position = Vector3((from.x + to.x) * 0.5, 0, (from.y + to.y) * 0.5)
		node.rotation.y = -(to - from).angle()
		_world.add_child(node)
		var length := from.distance_to(to)
		var elevation: float = row.elevation
		var sand := StageProps.painted(_materials.wet.albedo_color.lerp(_materials.dry.albedo_color, clampf(elevation, 0.0, 1.0)))
		_box("Sand", Vector3(length, elevation, Model.CORRIDOR_HALF_WIDTH * 2.0), Vector3(0, elevation * 0.5, 0), node, sand)
		StageProps.add(node, "Ripples", _ripple_mesh(length, elevation, sand.get_shader_parameter("tint")), _materials.sculpt)
		var outline := Node3D.new()
		outline.name = "FloodOutline"
		node.add_child(outline)
		for side in [-1, 1]:
			_box("Edge", Vector3(length, 0.06, 0.09), Vector3(0, elevation + 0.03, side * Model.CORRIDOR_HALF_WIDTH), outline, _materials.warning)
		_warnings[row.id] = outline
		_corridor_nodes[row.id] = node
		_corridor_labels[row.id] = _label3d("", Vector3(-length * 0.1, elevation + 0.3, 0), node, 30)
	for anchor: Dictionary in _snapshot.get("anchors", []):
		var node := Node3D.new()
		node.name = "Anchor_%s" % anchor.id
		node.position = Vector3(anchor.position.x, 0, anchor.position.y)
		_world.add_child(node)
		_anchor_nodes[anchor.id] = node
		var top := CylinderMesh.new()
		top.top_radius = Model.ANCHOR_RADIUS
		top.bottom_radius = Model.ANCHOR_RADIUS + 0.15
		top.height = Model.ANCHOR_HEIGHT
		top.radial_segments = 20
		var material: Material = {"reef": _materials.reef, "highland": _materials.grass, "camp": _materials.camp}.get(anchor.kind, StageProps.painted(_materials.dry.albedo_color))
		_mesh_node("Ground", top, Vector3(0, Model.ANCHOR_HEIGHT * 0.5, 0), node, material)
		_dress_anchor(node, str(anchor.kind))
		if anchor.kind == "camp":
			var tent := PrismMesh.new()
			tent.size = Vector3(0.9, 0.7, 0.8)
			_mesh_node("Tent", tent, Vector3(-0.35, Model.ANCHOR_HEIGHT + 0.35, -0.35), node, _materials.tent)
		var flag := Node3D.new()
		flag.name = "RouteFlag"
		flag.position = Vector3(0.45, Model.ANCHOR_HEIGHT, -0.25)
		node.add_child(flag)
		_box("Pole", Vector3(0.06, 1.0, 0.06), Vector3(0, 0.5, 0), flag, _materials.pole)
		_box("Cloth", Vector3(0.42, 0.26, 0.03), Vector3(0.22, 0.85, 0), flag, _materials.camp_flag if anchor.kind == "camp" else _materials.flag)
		_flags[anchor.id] = flag
		var tag := Vector3(0, Model.ANCHOR_HEIGHT + 1.40, -0.63)
		if anchor.position.y > 2.0:
			tag = Vector3(0, 0.54, 1.03)
		elif anchor.position.y < -2.0:
			tag = Vector3(-1.69, Model.ANCHOR_HEIGHT + 0.83, -0.60)
		_anchor_labels[anchor.id] = _label3d("", tag, node, 36)

## Rocks at a reef's foot, tufts on the highland, a fire ring at camp: each high
## point reads as a place, not a coloured drum. One merged mesh per anchor.
func _dress_anchor(node: Node3D, kind: String) -> void:
	var sculpt := Scenery.Sculpt.new()
	var top := Model.ANCHOR_HEIGHT
	for index in 7:
		var around := TAU * index / 7.0 + 0.4
		var rim := Vector3(cos(around), 0, sin(around)) * (Model.ANCHOR_RADIUS + 0.12)
		match kind:
			"reef":
				sculpt.ball(rim + Vector3(0, 0.12 + 0.06 * (index % 2), 0), 0.16 + 0.05 * (index % 3), Color("#6f7a72").lightened(0.06 * (index % 2)), Color("#4f5a54"), 6, 3, 0.7)
			"highland":
				if index % 2 == 0:
					sculpt.ball(rim * 0.62 + Vector3(0, top + 0.1, 0), 0.16, Color("#6f9a5c"), Color("#5a8048"), 6, 3, 0.8)
			_:
				if index % 3 == 0:
					sculpt.ball(rim + Vector3(0, 0.06, 0), 0.1, Color("#c9b48a"), Color("#a8916a"), 6, 3, 0.6)
	if kind == "camp":
		for stone in 6:
			var around := TAU * stone / 6.0
			sculpt.ball(Vector3(0.3 + cos(around) * 0.16, top + 0.04, 0.3 + sin(around) * 0.16), 0.06, Color("#8a8278"), Color.TRANSPARENT, 5, 2)
		sculpt.box(Vector3(0.3, top + 0.05, 0.3), Vector3(0.18, 0.04, 0.05), Color("#6d5236"), Basis(Vector3.UP, 0.6))
	StageProps.add(node, "Dressing", sculpt.mesh(), _materials.sculpt)

## Wind ripples across a sand path and a darker wet lip along both edges.
func _ripple_mesh(length: float, elevation: float, tone: Color) -> ArrayMesh:
	var sculpt := Scenery.Sculpt.new()
	var width := Model.CORRIDOR_HALF_WIDTH * 2.0
	var count := int(length / 0.32)
	for index in count:
		var along := -length * 0.5 + (index + 0.5) * length / count
		sculpt.box(Vector3(along, elevation + 0.006, 0.04 * sin(index * 1.7)), Vector3(0.07, 0.012, width * (0.7 + 0.2 * sin(index * 2.3))), tone.lightened(0.1))
		sculpt.box(Vector3(along + 0.06, elevation + 0.004, 0), Vector3(0.05, 0.008, width * 0.8), tone.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		# Short sand steps echo the visible slope sampled by the shoes below.
		var width_step := LANDING_LENGTH / 6
		for tread in 6:
			var rise := (Model.ANCHOR_HEIGHT - elevation) * (1.0 - (tread + 0.5) / 6.0)
			var offset := length * 0.5 - Model.ANCHOR_RADIUS - (tread + 0.5) * width_step
			sculpt.box(Vector3(side * offset, elevation + rise * 0.5, 0),
					Vector3(width_step + 0.01, rise, width * 0.90), tone.lightened(0.04 + 0.06 * (tread % 2)))
		sculpt.box(Vector3(0, elevation * 0.18, side * (width * 0.5 + 0.005)), Vector3(length, elevation * 0.36, 0.012), tone.darkened(0.28))
	return sculpt.mesh()

func _apply_snapshot() -> void:
	if _snapshot.is_empty():
		return
	if int(_snapshot.get("variant", 0)) != _layout_variant:
		_build_layout()
	var level: float = _snapshot.tide
	var shimmer := 0.0 if _reduced_motion else sin(float(_snapshot.elapsed) * 1.7) * 0.012
	_water.position.y = level + shimmer
	StageProps.set_motion(_water_material, _reduced_motion)
	var marked: Array = _snapshot.marked
	for anchor: Dictionary in _snapshot.anchors:
		_flags[anchor.id].visible = marked.has(anchor.id)
		var suffix := " ✓" if marked.has(anchor.id) else (" ★" if anchor.kind == "reef" else "")
		_anchor_labels[anchor.id].text = str(anchor.name) + suffix
	for row: Dictionary in _snapshot.corridors:
		var outline: Node3D = _warnings[row.id]
		outline.visible = bool(row.warning) and (_reduced_motion or fposmod(float(_snapshot.elapsed), 0.8) < 0.55)
		var label: Label3D = _corridor_labels[row.id]
		if row.warning or not row.dry:
			# Put the remaining time on the water, clear of the crossing.
			label.position.z = (1.12 if row.id in ["shortcut", "south_bar", "south_link", "far_shallow"] else -1.12)
		if row.warning:
			label.text = "%.1f 秒後淹沒" % row.flood_in
			label.modulate = Color("#ffb39e")
		elif not row.dry:
			label.text = "淹沒 · %s" % ("%.0f 秒後露出" % row.dry_in if row.dry_in >= 0.0 else "暫停中")
			label.modulate = Color("#bfe6f0")
		else:
			label.text = ""
	var safe: Dictionary = _snapshot.next_safe
	for anchor: Dictionary in _snapshot.anchors:
		if anchor.id == safe.id:
			var pulse := 1.0 if _reduced_motion else 1.0 + sin(float(_snapshot.elapsed) * 4.0) * 0.05
			_safe_ring.position = Vector3(anchor.position.x, Model.ANCHOR_HEIGHT + 0.03, anchor.position.y)
			_safe_ring.scale = Vector3(pulse, 1, pulse)
	var position_2d: Vector2 = _snapshot.position
	var ground := Model.ANCHOR_HEIGHT if _on_anchor(position_2d) else _corridor_height(position_2d)
	_update_traveller(position_2d, maxf(ground, level) if _snapshot.rescuing else ground)
	var helper_at: Vector2 = Vector2(_snapshot.helper_position) + _berth()
	_raft.position = Vector3(helper_at.x, maxf(0.50, level + 0.28), helper_at.y)
	_place(_helper, helper_at, _raft.position.y)
	var rope: Dictionary = _snapshot.rope
	_rope.visible = not rope.is_empty()
	if _rope.visible: _throw_line(rope)
	var night := _time_phase == "night"
	var acting_light: Color = {"dawn": Color("#ffebd0"), "dusk": Color("#ffe1cc"), "night": Color("#b8cced")}.get(_time_phase, Color.WHITE)
	_player.modulate = acting_light
	_helper.modulate = acting_light
	_environment.background_color = Color("#1b3042") if night else Color("#b8cdc8")
	_sun.light_color = {"dawn": Color("#f2caad"), "noon": Color("#f8efcf"), "dusk": Color("#e2b19c"), "night": Color("#a5c2d8")}.get(_time_phase, Color("#f8efcf"))
	_sun.light_energy = 0.8 if night else 1.15
	_sun.rotation_degrees = Vector3(-42, {"dawn": -70.0, "noon": -35.0, "dusk": 40.0, "night": 70.0}.get(_time_phase, -35.0), 0)

func _on_anchor(point: Vector2) -> bool:
	for anchor: Dictionary in _snapshot.anchors:
		if point.distance_to(anchor.position) <= Model.ANCHOR_RADIUS:
			return true
	return false

func _corridor_height(point: Vector2) -> float:
	var height := 0.0
	for row: Dictionary in _snapshot.corridors:
		var projection := Geometry2D.get_closest_point_to_segment(point, row.from, row.to)
		if point.distance_to(projection) <= Model.CORRIDOR_HALF_WIDTH:
			var landing := minf(projection.distance_to(row.from), projection.distance_to(row.to))
			var t := clampf((landing - Model.ANCHOR_RADIUS) / LANDING_LENGTH, 0.0, 1.0)
			height = maxf(height, lerpf(Model.ANCHOR_HEIGHT, row.elevation, t))
	return height

func _place(sprite: Sprite3D, at: Vector2, ground: float, shift := Vector2.ZERO) -> void:
	# Register the projected foot point, keeping both axes at their original ratio.
	sprite.position = Vector3(at.x, ground, at.y)
	sprite.offset = Vector2(shift.x, ANCHOR_Y - shift.y)

func _update_traveller(at: Vector2, ground: float) -> void:
	var direction := direction_name(_snapshot.facing)
	_stride.sample(at, float(_snapshot.elapsed), _reduced_motion or _snapshot.rescuing)
	var step := _stride.exposure() if _stride.active and _snapshot.moving else -1
	var shift := Stride.Steps.balance(direction, step)
	if step >= 0: shift.y -= _stride.lift / SCALE
	_place(_player, at, ground, shift)
	_contact.position = _player.position + Vector3(0, 0.027, 0)
	_contact.visible = ground > float(_snapshot.tide) and not _snapshot.rescuing
	if step != _last_step or direction != _last_direction:
		_player.texture = Stride.drawing(_renderer, _appearance, _equipped, direction, step)
		_last_direction = direction
		_last_step = step

func status_text() -> String:
	if _snapshot.is_empty():
		return ""
	var trend := "水位暫停" if _snapshot.tide_paused else ("漲潮中" if _snapshot.tide_rising else "退潮中")
	var safe: Dictionary = _snapshot.next_safe
	var reach := "站在高點上" if safe.seconds <= 0.0 else "跑 %.1f 秒%s" % [safe.seconds, "" if safe.safe else "（路會先淹）"]
	return "水位 %d%% %s · 下次低潮 %.0f 秒   |   下一安全高點：%s（%s）   |   礁 %d / 3" % [roundi(_snapshot.tide * 100), trend, _snapshot.next_low_in, safe.name, reach, _snapshot.reefs_marked]

func route_text() -> String:
	if _snapshot.is_empty():
		return ""
	var names: Array[String] = ["營地"]
	for marker: Dictionary in _snapshot.markers:
		for anchor: Dictionary in _snapshot.anchors:
			if anchor.id == marker.anchor_id:
				names.append(str(anchor.name))
	var helper := ""
	for anchor: Dictionary in _snapshot.anchors:
		if anchor.id == _snapshot.helper_anchor:
			helper = str(anchor.name)
	return "路標：%s　夥伴守在%s　回路%s　%s" % ["→".join(names), helper, "已留好" if _snapshot.return_prepared else ("未留" if _snapshot.first_reef_at >= 0.0 else "待標高地與沙丘"), "輔助：T 暫停水位" if _snapshot.assisted else ""]

func _text(at: Vector2, text: String, width: float, font_size: int = 18, color: Color = Paper.PAPER) -> void:
	draw_string(Paper.font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, width, roundi(font_size * Paper.text_scale()), color)

## The route and the how-to stay one hover away instead of filling the screen.
func _get_tooltip(at_position: Vector2) -> String:
	if _snapshot.is_empty() or not STATUS_PLATE.has_point(at_position):
		return ""
	return route_text() + "\n" + HELP_TEXT

func _draw() -> void:
	Props.wood_panel(self, STATUS_PLATE, Props.SIGN_TEAL, true)
	if not _snapshot.is_empty():
		_text(Vector2(46, 166), status_text(), 1190, 17)
		_text(Vector2(46, 193), str(_snapshot.get("feedback", "")), 1190, 18, Paper.GOLD)
		_draw_gauge()
		_draw_lifebuoy()
	for i in COMMANDS.size():
		var command: String = COMMANDS[i]
		var unavailable: bool = command == "tide_pause" and not _snapshot.get("assisted", false)
		Props.control_key(self, button_rect(command), _pointer_owners.values().has(command), BUTTON_ICONS[i], BUTTON_LABELS[i] + ("（輔助）" if unavailable else ""), Paper.font(), roundi(16 * Paper.text_scale()), not unavailable)

## Project both ends from the actual actors. This line must remain visible
## over tall banks, even when the helper is on the far side of the dune.
func _throw_line(rope: Dictionary) -> void:
	var hand := STAGE.position + _camera.unproject_position(_raft.position + Vector3(0, 0.65, 0))
	var end := STAGE.position + _camera.unproject_position(_player.position + Vector3(0, 0.28, 0))
	var t := clampf(float(rope.progress), 0.0, 1.0)
	var lift := 0.0 if _reduced_motion else -128.0 * t * (1.0 - t)
	var target := hand.lerp(end, t) + Vector2(0, lift)
	var slack := 0.0 if _reduced_motion else minf(hand.distance_to(target) * 0.05, 16.0)
	var line := PackedVector2Array()
	for point in 9:
		var fraction := point / 8.0
		line.append(hand.lerp(target, fraction) + Vector2(0, 4 * slack * fraction * (1.0 - fraction)))
	_rope.points = line

## A thrown ring tracks the rope end, then wraps around the boots.
func _draw_lifebuoy() -> void:
	if _rope == null or not _rope.visible or _rope.get_point_count() == 0: return
	var rope: Dictionary = _snapshot.rope
	draw_polyline(_rope.points, Color("#ffe0a1"), 2.7, true)
	draw_set_transform(_rope.get_point_position(_rope.get_point_count() - 1), 0.0, Vector2(1.0, 0.62))
	var sections := 4 if rope.pulling else 8
	draw_arc(Vector2.ZERO, 17.0, 0, sections * PI / 4, 24, Paper.DEEP, 11.0, true)
	for index in sections:
		draw_arc(Vector2.ZERO, 17.0, index * PI / 4, (index + 1) * PI / 4, 4, Color("#fa6145") if index % 2 else Color("#fff0c7"), 7.5, true)
	draw_set_transform(Vector2.ZERO)

## Water gauge: every corridor elevation is a labelled tick, so the flood order reads without sound or color.
func _draw_gauge() -> void:
	Props.wood_panel(self, GAUGE, Props.SIGN_TEAL, true)
	_text(GAUGE.position + Vector2(10, 22), "水位刻度", 160, 16, Paper.GOLD)
	var bar := Rect2(GAUGE.position.x + 14, GAUGE.position.y + 36, 22, GAUGE.size.y - 50)
	var to_y := func(height: float) -> float: return bar.end.y - clampf(height / Model.ANCHOR_HEIGHT, 0.0, 1.0) * bar.size.y
	var water_y: float = to_y.call(_snapshot.tide)
	Props.gauge(self, bar, (bar.end.y - water_y) / bar.size.y, Color("#4fa6bb"))
	draw_line(Vector2(bar.position.x - 6, water_y), Vector2(bar.end.x + 6, water_y), Paper.PAPER, 3)
	var arrow := "▲" if _snapshot.tide_rising else "▼"
	if _snapshot.tide_paused:
		arrow = "Ⅱ"
	_text(Vector2(bar.position.x - 2, water_y - 6), arrow, 30, 14, Paper.PAPER)
	# Ticks sit at true heights; labels stack downward so close elevations stay legible.
	var groups: Dictionary = {}
	for row: Dictionary in _snapshot.corridors:
		var group: Dictionary = groups.get(row.gauge, {"name": row.gauge, "elevation": row.elevation, "dry": true, "warning": false})
		group.dry = group.dry and row.dry
		group.warning = group.warning or row.warning
		groups[row.gauge] = group
	var rows: Array = groups.values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.elevation > b.elevation)
	var spacing: float = 15.0 * Paper.text_scale()
	var label_y := -INF
	for group: Dictionary in rows:
		var y: float = to_y.call(group.elevation)
		label_y = maxf(y, label_y + spacing)
		var state := "淹" if not group.dry else ("危" if group.warning else "通")
		var color: Color = Color("#bfe6f0") if not group.dry else (Color("#ffb39e") if group.warning else Paper.PAPER)
		draw_line(Vector2(bar.end.x, y), Vector2(bar.end.x + 8, label_y), color, 2)
		_text(Vector2(bar.end.x + 12, label_y + 5), "%s %s" % [state, group.name], 128, 13, color)
