extends RefCounted
## Everything in the mirror circus that moves: tracking spots that sweep the ring
## and settle on whoever steps into it, the ringmaster leaning over it, cameras on
## masts that turn after a passer-by, dummies hanging in harness, the gate that
## scans everyone, and the walker the mirrors show. Nothing here is saved or
## scored, and the reduced-motion pose is one still frame.

const Kit := preload("res://game/world/scenery_kit.gd")
const Props := preload("res://game/world/circus_props.gd")
const Scenery := preload("res://game/world/circus_scenery.gd")
const Figures := preload("res://game/world/dummy_figures.gd")
const Ringmaster := preload("res://game/world/circus_ringmaster.gd")
const LIGHT_BEAM := preload("res://game/world/light_beam.gdshader")
const SPOT_POOL := preload("res://game/world/spot_pool.gdshader")
const BEAM_LENGTH := 11.0
const SPOT_COUNT := 3
const SPOT_HEIGHT := 7.3
const SPOT_COLOR := Color("#e6f1ff")
## Camera masts: ground, height. The first two flank the way in; the west one stands
## far enough from the name tower that its cameras hide none of the five plates.
const CAMERAS := [
	[Vector3(-3.2, 0.17, 12.2), 3.0], [Vector3(4.4, 0.17, 11.2), 2.8], [Vector3(12.8, 0.17, 4.6), 3.5], [Vector3(-13.6, 0.17, 3.45), 3.4],
	[Vector3(-9.6, 0.17, -6.4), 3.6], [Vector3(9.4, 0.17, -8.4), 3.8], [Vector3(-12.6, 0.17, 7.6), 3.2],
]
const CAMERA_REACH := 9.0
const CAMERA_SPEED := 1.6
## Dummies in harness: where the rope is tied, rope length, clothes.
const HUNG := [[Vector3(-5.25, 6.7, -9.3), 1.5, "#6d3a35"], [Vector3(5.25, 6.7, -9.6), 1.9, "#4d565c"], [Vector3(5.45, 6.65, -7.3), 1.2, "#6f6a5c"]]
## How long the slow mirror hesitates, and how long after someone waves at it.
const LATE_SECONDS := 0.6
const LATE_WAVED := 1.7
const LATE_STEP := 0.05
const LATE_SLOTS := 48
const GATE_REACH := Vector2(1.9, 1.1)

var world: Node3D
var scenery: Scenery
var ringmaster: Ringmaster
var in_ring := false
var gate_state := "idle"
var _rotors: Array[Node3D] = []
var _pools: Array[MeshInstance3D] = []
var _beams: Array[ShaderMaterial] = []
var _pool_materials: Array[ShaderMaterial] = []
var _targets: Array[Vector3] = []
var _heads: MultiMesh
var _eyes: MultiMesh
var _yaws := PackedFloat32Array()
var _head_at: Array[Vector3] = []
var _hung: MultiMesh
var _sways := PackedFloat32Array()
var _plate: MeshInstance3D
var _bar: MeshInstance3D
var _bar_material: StandardMaterial3D
var _gate_clock := 0.0
var _alarm := 0.0
var _startled := 0.0
var _walker := Vector3.INF
var _walker_sprite: Texture2D
var _trail: Array[Vector3] = []
var _trail_sprites: Array[Texture2D] = []
var _trail_head := 0
var _trail_clock := 0.0
var _late := LATE_SECONDS
var _posed_still := false


func _init(owner: Node3D, circus_scenery: Scenery) -> void:
	world = owner
	scenery = circus_scenery


func build() -> void:
	ringmaster = Ringmaster.new(world)
	ringmaster.build(scenery.kit, scenery.cold)
	_build_spots()
	_build_cameras()
	_build_hung()
	_build_plate()
	_build_gate_bar()


func _build_spots() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 0.95
	cone.height = BEAM_LENGTH
	cone.radial_segments = 14
	cone.cap_top = false
	cone.cap_bottom = false
	var disc := QuadMesh.new()
	disc.size = Vector2(2.3, 2.3)
	disc.orientation = PlaneMesh.FACE_Y
	for index in SPOT_COUNT:
		var mast: Vector3 = Scenery.MASTS[index]
		var rotor := Node3D.new()
		rotor.name = "CircusSpot%d" % index
		rotor.position = Vector3(mast.x, SPOT_HEIGHT, mast.z)
		world.add_child(rotor)
		var beam_material := ShaderMaterial.new()
		beam_material.shader = LIGHT_BEAM
		beam_material.set_shader_parameter("beam_length", BEAM_LENGTH)
		beam_material.set_shader_parameter("beam_color", SPOT_COLOR)
		world.material_cache["circus:beam%d" % index] = beam_material
		# The cone's narrow end sits on the lamp and its axis follows the rotor's aim.
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		beam.material_override = beam_material
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.rotation.x = PI * 0.5
		beam.position.z = -BEAM_LENGTH * 0.5
		rotor.add_child(beam)
		world.mesh_count += 1
		var light := SpotLight3D.new()
		light.light_color = SPOT_COLOR
		light.spot_range = 15.0
		light.spot_angle = 12.0
		light.spot_attenuation = 0.5
		light.light_energy = 0.0
		light.set_meta(&"strength", 1.5)
		rotor.add_child(light)
		world.lamps.append(light)
		var pool_material := ShaderMaterial.new()
		pool_material.shader = SPOT_POOL
		pool_material.set_shader_parameter("pool_color", SPOT_COLOR)
		world.material_cache["circus:pool%d" % index] = pool_material
		var pool: MeshInstance3D = world._mesh(disc, Vector3.ZERO, pool_material)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scenery.kit.detail.box(rotor.position, Vector3(0.42, 0.36, 0.42), Props.CHAR)
		scenery.cold.led(rotor.position - Vector3(0, 0.2, 0), Vector3(0.28, 0.06, 0.28), SPOT_COLOR)
		_rotors.append(rotor)
		_pools.append(pool)
		_beams.append(beam_material)
		_pool_materials.append(pool_material)
		_targets.append(rest_target(index))


func _build_cameras() -> void:
	var poses: Array[Transform3D] = []
	var paints: Array[Color] = []
	var reds: Array[Color] = []
	for row: Array in CAMERAS:
		_head_at.append(Props.camera_mast(scenery.kit.detail, row[0], float(row[1])))
		scenery.kit.contact(row[0], 0.9, 0.9)
		poses.append(Transform3D(Basis.IDENTITY, _head_at[-1]))
		paints.append(Color.WHITE)
		reds.append(Props.ALARM.srgb_to_linear())
	_yaws.resize(CAMERAS.size())
	var heads: MultiMeshInstance3D = world._multi_mesh(Props.camera_head_mesh(), Vector3.ZERO, poses, paints, world._vertex_color_material("scenery-detail"))
	heads.name = "CircusCameras"
	_heads = heads.multimesh
	var eye := BoxMesh.new()
	eye.size = Vector3(0.07, 0.07, 0.03)
	var eyes: MultiMeshInstance3D = world._multi_mesh(eye, Vector3.ZERO, poses, reds, world.material_cache["cold:neon"])
	eyes.name = "CircusCameraEyes"
	eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_eyes = eyes.multimesh
	for batch: MultiMesh in [_heads, _eyes]: batch.custom_aabb = AABB(Vector3(-16, 0, -12), Vector3(32, 6, 26))


func _build_hung() -> void:
	var poses: Array[Transform3D] = []
	var paints: Array[Color] = []
	var customs: Array[Color] = []
	for row: Array in HUNG:
		poses.append(Transform3D.IDENTITY)
		paints.append(Color.WHITE)
		customs.append(Color(Color(str(row[2])).srgb_to_linear(), 0.0))
	var hung: MultiMeshInstance3D = Scenery.Pictures.multi(world, Figures.hung_mesh(), poses, paints, customs, scenery.crowd.material, "CircusHungDummies")
	_hung = hung.multimesh
	_sways.resize(HUNG.size())
	_hung.custom_aabb = AABB(Vector3(-8, 0, -13), Vector3(16, 8, 9))


## The turntable in the middle of the ring, where subjects are photographed.
func _build_plate() -> void:
	var disc := Kit.Sculpt.new()
	disc.tube(Vector3(0, 0.0, 0), 1.46, 1.42, 0.06, Props.STEEL.darkened(0.15), 28)
	disc.tube(Vector3(0, 0.034, 0), 1.2, 1.2, 0.008, Props.CHAR, 28)
	for tick in 24:
		var out := Basis(Vector3.UP, TAU * tick / 24.0)
		disc.box(out * Vector3(0, 0.036, 1.32), Vector3(0.05, 0.012, 0.2 if tick % 6 == 0 else 0.1), Props.COLD if tick % 6 == 0 else Props.COLD_DIM, out)
	disc.box(Vector3(0, 0.042, 0.7), Vector3(0.07, 0.01, 0.9), Props.RED.lightened(0.2))
	for foot: float in [-0.17, 0.17]: disc.box(Vector3(foot, 0.042, -0.1), Vector3(0.15, 0.01, 0.36), Props.COLD_DIM)
	_plate = world._mesh(disc.mesh(), Scenery.RING + Vector3(0, 0.05, 0), world._vertex_color_material("scenery-detail"))
	_plate.name = "CircusTurntable"


func _build_gate_bar() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(3.6, 0.05, 0.05)
	_bar_material = StandardMaterial3D.new()
	_bar_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bar_material.albedo_color = Props.COLD
	world.material_cache["circus:gate-bar"] = _bar_material
	_bar = world._mesh(box, Scenery.SCAN_GATE + Vector3(0, 0.6, 0.1), _bar_material, false)
	_bar.name = "CircusGateBar"
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Beams are faint by day and bright at night; the ground discs follow them.
func apply_time_of_day(lamp_level: float) -> void:
	for index in _beams.size():
		_beams[index].set_shader_parameter("intensity", 0.13 + lamp_level * 0.34)
		_pool_materials[index].set_shader_parameter("intensity", 0.2 + lamp_level * 0.3)
	ringmaster.face.set_shader_parameter("daylight", 1.0 - clampf(lamp_level / 0.82, 0.0, 1.0))


## The mirrors reflect the walker's own sprite, so they need to know where the
## walker is and which frame is showing. This is not animation: it runs under
## reduced motion too.
func track_walker(delta: float) -> void:
	var player: Node3D = world.player
	var avatar: Sprite3D = world.avatar
	if not is_instance_valid(player) or not is_instance_valid(avatar): return
	var mirror := scenery.mirror_material
	var feet := player.global_position
	if not feet.is_equal_approx(_walker):
		_walker = feet
		mirror.set_shader_parameter("walker", feet)
		scenery.crowd.material.set_shader_parameter("walker", feet)
	if avatar.texture != _walker_sprite and avatar.texture != null:
		_walker_sprite = avatar.texture
		mirror.set_shader_parameter("walker_sprite", _walker_sprite)
		ringmaster.show_sprite(_walker_sprite)
		var size := Vector2(_walker_sprite.get_size()) * avatar.pixel_size
		mirror.set_shader_parameter("walker_canvas", Vector3(size.x, size.y, float(world.AvatarRenderer.FEET_BASELINE) / float(world.AvatarRenderer.CANVAS_SIZE.y)))
	_remember(delta, feet)


## Keeps the last couple of seconds of the walk for the mirror that lags.
func _remember(delta: float, feet: Vector3) -> void:
	if _walker_sprite == null: return
	if _trail.is_empty():
		_trail.resize(LATE_SLOTS)
		_trail_sprites.resize(LATE_SLOTS)
		_trail.fill(feet)
		_trail_sprites.fill(_walker_sprite)
	_late = move_toward(_late, LATE_SECONDS, delta * 0.35)
	_trail_clock += delta
	if _trail_clock < LATE_STEP: return
	_trail_clock = 0.0
	_trail_head = (_trail_head + 1) % LATE_SLOTS
	_trail[_trail_head] = feet
	_trail_sprites[_trail_head] = _walker_sprite
	var then := posmod(_trail_head - (0 if world.reduced_motion else int(_late / LATE_STEP)), LATE_SLOTS)
	scenery.mirror_material.set_shader_parameter("late_walker", _trail[then])
	scenery.mirror_material.set_shader_parameter("late_sprite", _trail_sprites[then])


## Reduced motion: pose once, then leave everything alone.
func hold_still() -> void:
	if _posed_still: return
	in_ring = false
	_alarm = 0.0
	_startled = 0.0
	for index in _rotors.size(): _aim(index, rest_target(index))
	for index in _yaws.size(): _yaws[index] = _rest_yaw(index)
	ringmaster.pose(0.0, 0.0, Vector3.ZERO, false, true)
	_plate.rotation.y = 0.0
	_set_gate("idle")
	_pose(0.0, true)
	_posed_still = true


func animate(delta: float) -> void:
	_posed_still = false
	var time: float = world.time
	var walker: Vector3 = world.player_spot() if is_instance_valid(world.player) else Vector3.INF
	in_ring = Vector2(walker.x - Scenery.RING.x, walker.z - Scenery.RING.z).length() < Scenery.RING_RADIUS
	_alarm = maxf(0.0, _alarm - delta)
	_startled = maxf(0.0, _startled - delta)
	for index in _rotors.size():
		# In the ring every spot swings onto the walker; otherwise they wander.
		var wanted := Vector3(walker.x, Scenery.RING.y, walker.z) if in_ring else Scenery.RING + Vector3(cos(time * 0.37 + 2.1 * index) * 2.0, 0, sin(time * 0.29 + 1.3 * index) * 1.7)
		if _alarm > 0.0 and not in_ring: wanted = Scenery.RING + Vector3(cos(time * 3.1 + 2.1 * index), 0, sin(time * 3.1 + 2.1 * index)) * 3.4
		_aim(index, _targets[index].lerp(wanted, 1.0 - exp(-delta * (5.0 if in_ring or _alarm > 0.0 else 1.5))))
	for index in _yaws.size():
		var away := walker - _head_at[index]
		var seen := Vector2(away.x, away.z).length() < CAMERA_REACH
		var wanted := atan2(away.x, away.z) if seen else _rest_yaw(index) + sin(time * 0.4 + index * 1.7) * 0.7
		_yaws[index] = rotate_toward(_yaws[index], wanted, delta * (CAMERA_SPEED if seen else 0.5))
	ringmaster.pose(delta, time, walker, in_ring or _startled > 0.0, false)
	_plate.rotation.y += delta * (0.9 if in_ring else 0.16)
	_run_gate(delta, walker)
	_pose(time, false)


# --- What the rest of the region may ask -------------------------------------------

func spot_target(index: int) -> Vector3:
	return _targets[index]


func camera_yaw(index: int) -> float:
	return _yaws[index]


func hung_angle(index := 0) -> float:
	return _sways[index]


func rest_target(index: int) -> Vector3:
	return Scenery.RING + Vector3(cos(2.1 * index) * 2.0, 0, sin(1.3 * index) * 1.7)


func lag_mirror() -> void:
	_late = LATE_WAVED


func raise_alarm(seconds: float) -> void:
	_alarm = seconds


func startle_ringmaster() -> void:
	_startled = 2.4


# --- Posing --------------------------------------------------------------------------

func _aim(index: int, target: Vector3) -> void:
	_targets[index] = target
	_rotors[index].basis = Basis.looking_at(target - _rotors[index].position, Vector3.BACK)
	_pools[index].position = target + Vector3(0, 0.095 + 0.004 * index, 0)


## At rest a camera looks at the ring.
func _rest_yaw(index: int) -> float:
	var way := Scenery.RING - _head_at[index]
	return atan2(way.x, way.z)


func _pose(time: float, still: bool) -> void:
	for index in _yaws.size():
		var pose := Transform3D(Basis(Vector3.UP, _yaws[index]) * Basis(Vector3.RIGHT, 0.32), _head_at[index])
		_heads.set_instance_transform(index, pose)
		_eyes.set_instance_transform(index, pose * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.42)))
	for index in HUNG.size():
		var row: Array = HUNG[index]
		var sway := 0.0 if still else (sin(time * 0.95 + index * 1.9) * 0.075 + sin(time * 1.63 + index) * 0.03) * (1.0 + _alarm)
		_sways[index] = sway
		var spin := 0.35 * index - 0.3 if still else 0.35 * index - 0.3 + sin(time * 0.31 + index * 2.0) * 0.7
		var turn := Basis(Vector3.BACK, sway) * Basis(Vector3.UP, spin)
		var hook := (row[0] as Vector3) - Basis(Vector3.BACK, sway).y * float(row[1])
		_hung.set_instance_transform(index, Transform3D(turn, hook))


func _run_gate(delta: float, walker: Vector3) -> void:
	var inside := absf(walker.x - Scenery.SCAN_GATE.x) < GATE_REACH.x and absf(walker.z - Scenery.SCAN_GATE.z) < GATE_REACH.y
	_gate_clock += delta
	match gate_state:
		"idle":
			_bar.position.y = Scenery.SCAN_GATE.y + 0.35 + absf(fmod(_gate_clock * 0.28, 2.0) - 1.0) * 1.8
			if inside: _set_gate("scan")
		"scan":
			_bar.position.y = Scenery.SCAN_GATE.y + 0.35 + absf(fmod(_gate_clock * 2.6, 2.0) - 1.0) * 1.8
			if _gate_clock > 0.9: _set_gate("miss")
		"miss":
			_bar.position.y = Scenery.SCAN_GATE.y + 1.25
			if _gate_clock > 2.6 and not inside: _set_gate("idle")


func _set_gate(state: String) -> void:
	gate_state = state
	_gate_clock = 0.0
	var red := state == "miss"
	scenery.gate_label.text = {"idle": "出示照片", "scan": "比對中", "miss": "查無此人"}[state]
	scenery.gate_label.modulate = Props.ALARM if red else Props.COLD
	_bar_material.albedo_color = Color("#ff4a3a") if red else Color("#d8ecff")
	_bar.position.y = Scenery.SCAN_GATE.y + 1.25
