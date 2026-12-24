extends RefCounted
## Everything in the Starlight Cinema that moves: the tape on the big screen and
## the light thrown onto it, the tape machine's reels, seventeen lamps that pass
## for a sun, cameras that turn after whoever walks by, flash rigs firing along
## the carpet (a walk down it sets them all off and opens the doors onto a wall),
## the crane over the blue stage, the flat that falls and rewinds, a wind machine
## and a model wheel. Built once; nothing here is saved, and the reduced-motion
## pose is one still frame.

const Scenery := preload("res://game/world/cinema_scenery.gd")
const Kit := preload("res://game/world/scenery_kit.gd")
const Rig := preload("res://game/world/circus_props.gd")
const Props := preload("res://game/world/cinema_props.gd")
const FILM := preload("res://game/world/cinema_film.gdshader")
const BEAM := preload("res://game/world/cinema_beam.gdshader")
const SEARCHLIGHT_LENGTH := 26.0
const SWEEP_SECONDS := 9.0
const LEADER_SECONDS := 1.2
const FLASH_SECONDS := 0.14
const TOPPLE_SECONDS := 2.2
const ACTION_SECONDS := 3.2
const CARPET_SECONDS := 3.0
const CATCH_SECONDS := 0.7
const CRANE_REACH := 3.4
## How close the cameras notice someone, and how fast they turn (radians a second).
const CAMERA_REACH := 8.5
const CAMERA_TURN := 1.9
const SUN_ON := Color(1.0, 0.80, 0.52)
const SUN_OFF := Color(0.10, 0.09, 0.09)
## Under the screen while each tape plays: what it claims, and who it counts.
const CAPTIONS := [["直播　12:00　晴", "在冊 全員"], ["直播　12:00　晴", "接縫 第 3 秒"], ["請稍候", "訊號測試"], ["七年前　23:07", "除名 312"]]

var world: Node3D
var scenery: Scenery
var film: ShaderMaterial
var beam_material: ShaderMaterial
var search_material: ShaderMaterial
var screen: MeshInstance3D
var beam: MeshInstance3D
var searchlights: Array[MeshInstance3D] = []
var reels: Array[MeshInstance3D] = []
var crane: Node3D
var rewind_flat: Node3D
var doors: Array[Node3D] = []
var splash: MeshInstance3D
var wheel: MeshInstance3D
var fan: MeshInstance3D
var _sun: MultiMesh
var _sun_poses: Array[Transform3D] = []
var _sun_dark := 0.0
var _sun_lit := -1
var _cameras: MultiMesh
var _camera_rest := PackedFloat32Array()
var _camera_yaw := PackedFloat32Array()
var _gust := 0.0
var _fan_speed := 0.0
var _alone := 0.0
var _counted := false
var _reel := 0
var _flashes: MultiMesh
## Every bulb the flashes can pop: the rigs by the carpet, then the two studio lamps.
var _flash_spots: Array[Vector3] = []
var _flash_left := PackedFloat32Array()
var _flash_wait := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _leader := 0.0
var _topple := 0.0
var _action := 0.0
var _carpet := 0.0
var _catch := 0.0
var _crane_yaw := 0.0
var _posed_still := false

func _init(owner: Node3D, cinema_scenery: Scenery) -> void:
	world = owner
	scenery = cinema_scenery

func build() -> void:
	_rng.seed = 6801
	_build_screen()
	_build_beams()
	_build_projector_reels()
	_build_crane()
	_build_rewind_flat()
	_build_doors()
	_build_flashes()
	_build_splash()
	_build_sun()
	_build_cameras()
	_build_small_motors()

# --- Screen and beams ---------------------------------------------------------------

func _build_screen() -> void:
	film = world.material_cache.get("cinema:film")
	if film == null:
		film = ShaderMaterial.new()
		film.shader = FILM
		film.set_shader_parameter("feeds", load("res://assets/world/broadcast-feeds.png"))
		world.material_cache["cinema:film"] = film
		world.component_motion.register_shader(film)
	var quad := QuadMesh.new()
	quad.size = Vector2(Scenery.SCREEN_WIDTH, Scenery.SCREEN_HEIGHT)
	var base: Vector3 = world.SCREEN
	screen = world._mesh(quad, base + Vector3(0, Scenery.SCREEN_BOTTOM + Scenery.SCREEN_HEIGHT * 0.5, 0.0), film)
	screen.name = "CinemaScreen"
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The machine's throw, from its lens to the picture, and two searchlight cones
## on the back of the palace.
func _build_beams() -> void:
	beam_material = _beam_material("cinema:beam", Color(0.78, 0.88, 1.0), 0.8)
	var base: Vector3 = world.SCREEN
	var half := Scenery.SCREEN_WIDTH * 0.5
	var low := base.y + Scenery.SCREEN_BOTTOM
	var high := low + Scenery.SCREEN_HEIGHT
	var near := PackedVector3Array()
	var far := PackedVector3Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		near.append(Scenery.LENS + Vector3(corner.x * 0.08, corner.y * 0.06, -0.05))
		far.append(Vector3(base.x + corner.x * half, low if corner.y < 0.0 else high, base.z + 0.05))
	beam = world._mesh(_beam_mesh(near, far), Vector3.ZERO, beam_material)
	beam.name = "CinemaProjectorBeam"
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	search_material = _beam_material("cinema:search", Color(1.0, 0.86, 0.66), 0.55)
	var ring_near := PackedVector3Array()
	var ring_far := PackedVector3Array()
	for index in 12:
		var angle := TAU * float(index) / 12.0
		ring_near.append(Vector3(cos(angle) * 0.22, 0.0, sin(angle) * 0.22))
		ring_far.append(Vector3(cos(angle) * 2.2, SEARCHLIGHT_LENGTH, sin(angle) * 2.2))
	var cone := _beam_mesh(ring_near, ring_far)
	var doors_at: Vector3 = world.DOORS
	for side: float in [-1.0, 1.0]:
		var light: MeshInstance3D = world._mesh(cone, Vector3(doors_at.x + side * 2.3, doors_at.y + 5.25, doors_at.z - 0.65), search_material)
		light.name = "CinemaSearchlight%d" % searchlights.size()
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		searchlights.append(light)
		var head := Kit.Sculpt.new()
		head.tube(Vector3(0, 0.1, 0), 0.34, 0.28, 0.5, Props.BLACK, 10)
		head.tube(Vector3(0, 0.37, 0), 0.3, 0.3, 0.05, Color(1.0, 0.96, 0.84, 0.5), 10)
		_child_mesh(light, head.mesh(), world._vertex_color_material("scenery-detail")).name = "SearchlightHead"

func _beam_material(key: String, tint: Color, fade: float) -> ShaderMaterial:
	var material: ShaderMaterial = world.material_cache.get(key)
	if material != null: return material
	material = ShaderMaterial.new()
	material.shader = BEAM
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("fade_power", fade)
	world.material_cache[key] = material
	world.component_motion.register_shader(material)
	return material

## The sides of a beam between two loops of the same size; UV.y runs 0 at
## `near` to 1 at `far`, UV.x round the loop.
static func _beam_mesh(near: PackedVector3Array, far: PackedVector3Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := near.size()
	var centre := Vector3.ZERO
	for point in near + far: centre += point
	centre /= float(count * 2)
	for index in count:
		var next := (index + 1) % count
		var u0 := float(index) / float(count)
		var u1 := float(index + 1) / float(count)
		var outward := ((near[index] + near[next] + far[index] + far[next]) * 0.25 - centre)
		var normal := (far[next] - near[index]).cross(far[index] - near[next]).normalized()
		if normal.dot(outward) < 0.0: normal = -normal
		for corner: Array in [[near[index], Vector2(u0, 0)], [far[index], Vector2(u0, 1)], [far[next], Vector2(u1, 1)],
				[near[index], Vector2(u0, 0)], [far[next], Vector2(u1, 1)], [near[next], Vector2(u1, 0)]]:
			tool.set_normal(normal)
			tool.set_uv(corner[1])
			tool.add_vertex(corner[0])
	return tool.commit()

## Two reels on top of the projector, turning in film-strip time.
func _build_projector_reels() -> void:
	var reel := Kit.Sculpt.new()
	reel.tube(Vector3.ZERO, 0.34, 0.34, 0.05, Color("#8b949a"), 16, Basis(Vector3.RIGHT, PI * 0.5))
	for hole in 4:
		var angle := TAU * float(hole) / 4.0
		reel.box(Vector3(cos(angle), sin(angle), 0) * 0.17 + Vector3(0, 0, 0.03), Vector3(0.1, 0.24, 0.02), Props.BLACK, Basis(Vector3.BACK, angle + PI * 0.5))
	reel.tube(Vector3(0, 0, 0.03), 0.06, 0.06, 0.04, Props.TALLY, 8, Basis(Vector3.RIGHT, PI * 0.5))
	var shape := reel.mesh()
	var at: Vector3 = world.PROJECTOR
	for offset: Vector3 in [Vector3(-0.35, 1.66, 0.05), Vector3(0.35, 1.66, 0.05)]:
		var spinning: MeshInstance3D = world._mesh(shape, at + offset, world._vertex_color_material("scenery-detail"))
		spinning.name = "CinemaProjectorReel%d" % reels.size()
		reels.append(spinning)

# --- Crane, flat and doors ---------------------------------------------------------

## The camera crane's arm: counterweights at the back, a lattice boom and the
## camera with its hood at the tip, on a pivot that turns and dips.
func _build_crane() -> void:
	crane = Node3D.new()
	crane.name = "CinemaCraneArm"
	crane.position = world.CRANE + Vector3(0, 1.7, 0)
	world.add_child(crane)
	var s := Kit.Sculpt.new()
	s.box(Vector3(CRANE_REACH * 0.5 - 0.6, 0, 0), Vector3(CRANE_REACH + 1.2, 0.12, 0.14), Props.IRON)
	s.box(Vector3(CRANE_REACH * 0.5 - 0.6, 0.22, 0), Vector3(CRANE_REACH + 0.9, 0.06, 0.08), Props.STEEL)
	for strut in 8:
		var x := -0.4 + float(strut) * (CRANE_REACH + 0.2) / 7.0
		s.box(Vector3(x, 0.11, 0), Vector3(0.04, 0.26, 0.06), Props.STEEL, Basis(Vector3.BACK, 0.6 if strut % 2 == 0 else -0.6))
	for weight in 3:
		s.box(Vector3(-0.95 - float(weight) * 0.16, -0.12, 0), Vector3(0.14, 0.42, 0.36), Color("#a87f2c") if weight == 1 else Color("#24292d"))
	var tip := Vector3(CRANE_REACH, -0.2, 0)
	s.box(tip + Vector3(0, -0.08, 0), Vector3(0.08, 0.3, 0.08), Props.BLACK)
	s.box(tip + Vector3(0, -0.36, 0), Vector3(0.52, 0.34, 0.3), Props.BLACK)
	s.tube(tip + Vector3(0.36, -0.36, 0), 0.12, 0.15, 0.24, Props.CHROMA_DIM, 8, Basis(Vector3.BACK, PI * 0.5))
	for reel: float in [-0.1, 0.16]:
		s.tube(tip + Vector3(reel, -0.06, 0), 0.13, 0.13, 0.05, Props.STEEL, 12, Basis(Vector3.RIGHT, PI * 0.5))
	s.ball(tip + Vector3(-0.12, -0.24, 0.17), 0.04, Color(1.0, 0.25, 0.2, 0.5), Color.TRANSPARENT, 6, 3)
	_child_mesh(crane, s.mesh(), world.material_cache["cinema:painted"]).name = "CraneBoom"

## The castle tower flat: painted stone, an arched window cut through it,
## crenellations and a pennant. It hinges on its foot so it can fall on its
## face and rewind.
func _build_rewind_flat() -> void:
	rewind_flat = Node3D.new()
	rewind_flat.name = "CinemaRewindFlat"
	var at: Vector3 = world.REWIND_FLAT
	rewind_flat.position = Vector3(at.x, at.y, Scenery.FLAT_Z)
	world.add_child(rewind_flat)
	scenery.castle.place("castle", Vector3.ZERO, 4.7, 3.0, 0.0, false, false)
	scenery.castle.finish(rewind_flat, "CastleFace")

## The palace's double doors: painted plywood, hinged at their outer edges.
func _build_doors() -> void:
	var at: Vector3 = world.DOORS
	var s := Kit.Sculpt.new()
	s.box(Vector3(0.43, 1.22, 0), Vector3(0.86, 2.44, 0.08), Props.PLY.darkened(0.25))
	for panel in 3:
		s.box(Vector3(0.43, 0.45 + float(panel) * 0.75, 0.05), Vector3(0.6, 0.55, 0.02), Color("#7a2a2c"))
	s.box(Vector3(0.79, 1.25, 0.075), Vector3(0.035, 2.35, 0.02), Color("#a98a4c"))
	s.ball(Vector3(0.74, 1.2, 0.08), 0.05, Color("#cfc9b8"), Color.TRANSPARENT, 6, 3)
	var leaf := s.mesh()
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.name = "CinemaDoor%d" % doors.size()
		hinge.position = Vector3(at.x + side * 0.88, at.y + 0.04, at.z - 0.1)
		# The right leaf is the left one mirrored, so both show their panels.
		hinge.scale.x = side * -1.0
		world.add_child(hinge)
		_child_mesh(hinge, leaf, world.material_cache["cinema:painted"])
		doors.append(hinge)

## A mesh that moves with a pivot of its own.
func _child_mesh(parent: Node3D, shape: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	parent.add_child(instance)
	return instance

# --- Flashes and splash ------------------------------------------------------------

## One batch of bright bulbs that pop: the flash rigs and the
## studio lamps' faces.
func _build_flashes() -> void:
	_flash_spots.assign(scenery.flash_spots)
	for index in range(scenery.stage_lamps_from, scenery.lamp_faces.size()):
		_flash_spots.append(scenery.lamp_faces[index])
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	bulb.radial_segments = 8
	bulb.rings = 4
	var material: StandardMaterial3D = world.material_cache.get("cinema:flash")
	if material == null:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(1.0, 0.98, 0.9)
		world.material_cache["cinema:flash"] = material
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	for spot in _flash_spots:
		transforms.append(Transform3D(Basis.from_scale(Vector3.ZERO), spot))
		tints.append(Color.WHITE)
	var batch: MultiMeshInstance3D = world._multi_mesh(bulb, Vector3.ZERO, transforms, tints, material)
	batch.name = "CinemaFlashes"
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flashes = batch.multimesh
	_flashes.custom_aabb = AABB(Vector3(-2, -1, -16), Vector3(22, 6, 30))
	_flash_left.resize(_flash_spots.size())
	_flash_wait.resize(_flash_spots.size())
	for index in _flash_spots.size():
		_flash_wait[index] = 0.8 + _rng.randf() * 4.0 if index < scenery.flash_spots.size() else INF

## A ring of white water where a step off a block is caught.
func _build_splash() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.32
	ring.outer_radius = 0.5
	ring.rings = 16
	ring.ring_segments = 4
	var material: StandardMaterial3D = world.material_cache.get("cinema:splash")
	if material == null:
		material = StandardMaterial3D.new()
		material.albedo_color = Color(0.93, 0.97, 1.0, 0.8)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		world.material_cache["cinema:splash"] = material
	splash = world._mesh(ring, Vector3.ZERO, material)
	splash.name = "CinemaSplash"
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splash.visible = false

# --- Sun, cameras and motors ----------------------------------------------------------

## The lenses of the sun, one instance each, so they can fail and strike one by one.
func _build_sun() -> void:
	_sun_poses = Scenery.sun_lens_poses()
	var lens := CylinderMesh.new()
	lens.top_radius = 0.29
	lens.bottom_radius = 0.29
	lens.height = 0.05
	lens.radial_segments = 14
	lens.rings = 1
	var material: StandardMaterial3D = world.material_cache.get("cinema:sun")
	if material == null:
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.vertex_color_use_as_albedo = true
		material.albedo_color = Color(1.5, 1.5, 1.5)
		world.material_cache["cinema:sun"] = material
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	for pose in _sun_poses:
		transforms.append(Transform3D(pose.basis * Basis(Vector3.RIGHT, PI * 0.5), pose.origin))
		tints.append(SUN_ON)
	var batch: MultiMeshInstance3D = world._multi_mesh(lens, Vector3.ZERO, transforms, tints, material)
	batch.name = "CinemaSun"
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sun = batch.multimesh
	_light_sun(_sun_poses.size())


## The first `count` lamps burn; the rest are dark.
func _light_sun(count: int) -> void:
	if count == _sun_lit: return
	_sun_lit = count
	for index in _sun_poses.size(): _sun.set_instance_color(index, SUN_ON if index < count else SUN_OFF)
	var share := float(count) / _sun_poses.size()
	scenery.sky.set_shader_parameter("sun_level", share)
	scenery.sun_light.visible = share > 0.5
	scenery.sun_cone.visible = share > 0.5


## Cuts the sun for `seconds`; it strikes again lamp by lamp.
func cut_sun(seconds: float) -> void:
	_sun_dark = seconds
	_light_sun(0)
	if world.reduced_motion: scenery.sun_cone.create_tween().tween_callback(_light_sun.bind(_sun_poses.size())).set_delay(seconds)


func sun_lamps_lit() -> int:
	return _sun_lit


func _build_cameras() -> void:
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	for at in scenery.camera_heads:
		# At rest the ones by the wall film the wall, the others film the premiere.
		var goal: Vector3 = world.SCREEN if at.x < -3.0 else world.DOORS
		if at.z > 0.0: goal = Vector3(11.5, 0, 0)
		var yaw := atan2(goal.x - at.x, goal.z - at.z)
		_camera_rest.append(yaw)
		_camera_yaw.append(yaw)
		transforms.append(Transform3D(Basis(Vector3.UP, yaw), at))
		tints.append(Color.WHITE)
	var batch: MultiMeshInstance3D = world._multi_mesh(Props.camera_mesh(), Vector3.ZERO, transforms, tints, world._vertex_color_material("scenery-detail"))
	batch.name = "CinemaCameras"
	_cameras = batch.multimesh


func camera_yaw(index: int) -> float:
	return _camera_yaw[index]


func _build_small_motors() -> void:
	var paint: Material = world._vertex_color_material("scenery-detail")
	wheel = world._mesh(Props.model_wheel_mesh(), Scenery.MODEL + Vector3(0.56, 1.24, -0.3), paint)
	wheel.name = "CinemaModelWheel"
	Rig.line(scenery.kit.detail, wheel.position + Vector3(-0.2, -0.4, -0.05), wheel.position + Vector3(0, 0, -0.05), Props.STEEL, 0.03)
	Rig.line(scenery.kit.detail, wheel.position + Vector3(0.2, -0.4, -0.05), wheel.position + Vector3(0, 0, -0.05), Props.STEEL, 0.03)
	var hub := Props.wind_machine(scenery.cold, Vector3(-7.85, world.GROUND_Y, 10.98), PI)
	fan = world._mesh(Props.fan_mesh(), hub.origin, paint)
	fan.basis = hub.basis
	fan.name = "CinemaWindBlades"
	scenery.kit.blocker(Vector3(-7.85, world.GROUND_Y + 1.0, 11.0), Vector3(1.4, 2.0, 0.8), 0.0, "film")


## The wind machine runs up, and slows down by itself.
func blow(seconds: float) -> void:
	_gust = seconds


## Turns the cameras toward the walker and lets the wall look for them.
func _watch(delta: float) -> void:
	if not is_instance_valid(world.player): return
	var feet: Vector3 = world.player_spot()
	for index in _camera_yaw.size():
		var at := scenery.camera_heads[index]
		var away := Vector2(feet.x - at.x, feet.z - at.z)
		var goal := atan2(away.x, away.y) if away.length() < CAMERA_REACH else _camera_rest[index]
		var turned := rotate_toward(_camera_yaw[index], goal, CAMERA_TURN * delta)
		if is_equal_approx(turned, _camera_yaw[index]): continue
		_camera_yaw[index] = turned
		_cameras.set_instance_transform(index, Transform3D(Basis(Vector3.UP, turned), at))
	var front := feet.z < -8.6 and feet.x < -3.6 and feet.x > -15.4
	var seen := move_toward(_alone, float(front), delta * 2.0)
	if seen != _alone:
		_alone = seen
		film.set_shader_parameter("alone", _alone)
	if front != _counted:
		_counted = front
		_write_caption()


func _write_caption() -> void:
	scenery.caption.text = CAPTIONS[_reel][0]
	scenery.tally.text = "不在冊 1" if _counted else CAPTIONS[_reel][1]
	scenery.tally.modulate = Props.TALLY if _counted else Color("#ffd9a0")


# --- Running the show --------------------------------------------------------------

## Reduced motion: pose once, then leave everything alone.
func hold_still() -> void:
	if _posed_still: return
	_leader = 0.0
	_topple = 0.0
	_action = 0.0
	_carpet = 0.0
	_catch = 0.0
	_flash_left.fill(0.0)
	splash.visible = false
	film.set_shader_parameter("leader", 0.0)
	if _sun_dark > 0.0: _light_sun(_sun_poses.size())
	_sun_dark = 0.0
	_gust = 0.0
	_fan_speed = 0.0
	_pose(0.0, true)
	_posed_still = true

func animate(delta: float) -> void:
	_posed_still = false
	_leader = maxf(_leader - delta / LEADER_SECONDS, 0.0)
	film.set_shader_parameter("leader", smoothstep(0.0, 0.3, _leader))
	_topple = maxf(_topple - delta / TOPPLE_SECONDS, 0.0)
	_action = maxf(_action - delta / ACTION_SECONDS, 0.0)
	_carpet = maxf(_carpet - delta / CARPET_SECONDS, 0.0)
	for index in _flash_spots.size():
		_flash_left[index] = maxf(_flash_left[index] - delta, 0.0)
		_flash_wait[index] -= delta
		if _flash_wait[index] <= 0.0:
			_flash_left[index] = FLASH_SECONDS
			var busy := 0.25 if _carpet > 0.0 else 1.0
			_flash_wait[index] = (1.5 + _rng.randf() * 4.5) * busy if index < scenery.flash_spots.size() else INF
	if _catch > 0.0:
		_catch = maxf(_catch - delta / CATCH_SECONDS, 0.0)
		var age := 1.0 - _catch
		splash.scale = Vector3(0.5 + age * 1.6, 1.0, 0.5 + age * 1.6)
		splash.visible = _catch > 0.0
	if _sun_dark > 0.0:
		_sun_dark = maxf(_sun_dark - delta, 0.0)
		# The last second and a half: ballasts strike in turn.
		_light_sun(clampi(int((1.0 - _sun_dark / 1.5) * _sun_poses.size()), 0, _sun_poses.size()) if _sun_dark > 0.0 else _sun_poses.size())
	_gust = maxf(_gust - delta, 0.0)
	_fan_speed = move_toward(_fan_speed, 26.0 if _gust > 0.0 else 1.1, delta * 14.0)
	fan.rotate_object_local(Vector3.BACK, _fan_speed * delta)
	wheel.rotate_z(-0.5 * delta)
	_watch(delta)
	_pose(world.time, false)

func change_reel(index: int) -> void:
	film.set_shader_parameter("reel", index)
	_reel = index
	_write_caption()
	_leader = 0.0 if world.reduced_motion else 1.0

func flash_carpet() -> void:
	_carpet = 1.0
	for index in scenery.flash_spots.size():
		_flash_wait[index] = 0.06 + float(index) * 0.07

func topple_flat() -> void:
	if not world.reduced_motion: _topple = 1.0

func call_action() -> void:
	if world.reduced_motion: return
	_action = 1.0
	for index in range(scenery.flash_spots.size(), _flash_spots.size()):
		_flash_left[index] = 0.5

## A step over a block's edge: a ring of white water where the foot was caught.
func catch_step(at: Vector3) -> void:
	if _catch > 0.3 or world.reduced_motion: return
	_catch = 1.0
	splash.position = Vector3(at.x, world.WATER_Y + 0.03, at.z)
	splash.scale = Vector3(0.5, 1.0, 0.5)
	splash.visible = true

## The screen glows brighter, and the beams show, as the light goes.
func apply_time_of_day(lamp_level: float, _phase: String) -> void:
	film.set_shader_parameter("brightness", lerpf(0.78, 1.22, lamp_level))
	beam_material.set_shader_parameter("strength", lerpf(0.02, 0.12, lamp_level))
	search_material.set_shader_parameter("strength", lamp_level * 0.32)
	for light in searchlights:
		light.visible = lamp_level > 0.05

func catching() -> bool:
	return splash.visible

func crane_yaw() -> float:
	return crane.rotation.y

func flat_tilt() -> float:
	return rewind_flat.rotation.x

func searchlight_tilt(index: int) -> Vector3:
	return searchlights[index].rotation

func reel_angle() -> float:
	return reels[0].rotation.z

func door_angle() -> float:
	return absf(doors[0].rotation.y)

func flashes_lit() -> int:
	var lit := 0
	for left in _flash_left: lit += int(left > 0.0)
	return lit

func _pose(time: float, still: bool) -> void:
	# Projector reels.
	for index in reels.size():
		reels[index].rotation.z = 0.0 if still else -time * (2.6 + 0.4 * float(index))
	# Searchlights lean out and sweep in slow figure-eights, never in step.
	for index in searchlights.size():
		var side := -1.0 if index == 0 else 1.0
		var phase := time * TAU / SWEEP_SECONDS + float(index) * 1.9
		var lean := 0.42 + (0.0 if still else 0.16 * sin(phase * 0.7))
		var turn := side * 0.5 + (0.0 if still else sin(phase) * 1.1)
		searchlights[index].rotation = Vector3(-lean, turn, 0.0)
	# The crane drifts; called to action it swoops over the stage and back.
	var swoop := sin((1.0 - _action) * PI) if _action > 0.0 else 0.0
	_crane_yaw = -2.2 + (0.0 if still else 0.5 * sin(time * 0.23)) + swoop * 1.2
	crane.rotation = Vector3(0, _crane_yaw, 0.0 if still else 0.12 * sin(time * 0.37) - swoop * 0.35)
	# The flat: falls on its face, lies a moment, then rewinds upright.
	var fall := 0.0
	if _topple > 0.0:
		var age := (1.0 - _topple) * TOPPLE_SECONDS
		if age < 0.55: fall = pow(age / 0.55, 2.0)
		elif age < 0.95: fall = 1.0 - 0.04 * sin((age - 0.55) * 24.0) * (0.95 - age)
		elif age < 1.7: fall = 1.0 - smoothstep(0.95, 1.7, age) + 0.02 * sin(age * 90.0)
		else: fall = -0.05 * sin((age - 1.7) * 18.0) * (TOPPLE_SECONDS - age)
	rewind_flat.rotation.x = fall * PI * 0.5
	# The doors swing open while the carpet is walked.
	var open := 0.0 if still else smoothstep(0.0, 0.15, _carpet) * 1.4
	for index in doors.size():
		doors[index].rotation.y = open if index == 0 else -open
	# Flash bulbs: a quick bright pop, then nothing.
	for index in _flash_spots.size():
		var left: float = _flash_left[index]
		var size := 0.0
		if not still and left > 0.0:
			size = (0.22 + left * 1.6) if index < scenery.flash_spots.size() else 0.5
		_flashes.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * size), _flash_spots[index]))
