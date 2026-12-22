extends RefCounted
## Everything in the wind-up works that moves apart from the train: the line of
## hanging bodies and the crusher that eats them, the presses and their belt, the
## welding arms, the giant head's eye, gears, the clock, the crane, and the things
## that notice the player (sentries who salute, the crate that pops, the bin of
## eyes, the ringing plates). Nothing here is saved or scored, and the
## reduced-motion pose is one still frame.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/toy_props.gd")
const Scenery := preload("res://game/world/toy_scenery.gd")
## Gear trains. "wall" trains face +Z and "floor" trains lie under the glass; every
## gear is [teeth, parent index, degrees from its parent's centre] and meshes with
## that parent, so one phase drives the whole train.
const TRAINS := [
	{"at": Vector3(-9.6, 2.1, -10.2), "plane": "wall", "size": 0.62, "gears": [[16, -1, 0], [12, 0, 18], [8, 1, -38], [12, 2, 24]]},
	{"at": Scenery.TOWER_AT + Vector3(-0.3, 2.75, 0.24), "plane": "wall", "size": 0.5, "gears": [[12, -1, 0], [8, 0, -30]]},
	{"at": Scenery.GLASS_AT + Vector3(-0.4, 0.06, -0.35), "plane": "floor", "size": 0.5, "gears": [[16, -1, 0], [12, 0, -20], [8, 0, -110], [12, 2, -35], [8, 1, -80]]},
]
const GEAR_SPEED := 0.42
const WIND_SECONDS := 4.0
## Sentries: post x and z, then how far a patrol marches either side (0 stands guard).
const SOLDIERS := [[-3.7, 10.2, 0.0], [3.7, 10.2, 0.0], [-2.75, 19.4, 0.0], [2.75, 19.4, 0.0], [-8.3, 10.6, 2.7], [8.3, 10.6, 2.7]]
const TinGuard = preload("res://game/world/tin_guard.gd")
const JACK_NEAR := 3.3
const JACK_FAR := 4.6
const JACK_REACH := 0.6
## Ringing plates: seven across the main walk; each plays one of the four notes.
const PIANO := Rect2(-2.45, 2.2, 4.9, 1.0)
const PIANO_NOTES := [0, 1, 2, 3, 2, 1, 0]
const EYE_ROLL_SPEED := 1.1
## The hook line moves one step between two blows of the press.
const BODIES := 15
const LINE_STEP := 0.9
const PRESS_BEAT := 3.2
const RAM_TRAVEL := 1.02
const BELT_ITEMS := 7
const EYES := 54
const NOTICE := 6.0
const SPARKS := 32
## Seconds that a curio keeps its machine busy.
const PRESS_HALT := 5.0
const WELD_BURST := 4.0
const EYE_SHUT := 3.0
const STARE := 4.0

var world: Node3D
var scenery: Scenery
var soldiers: TinGuard
var _phase := 0.0
var _wind := 0.0
var _gear_batches: Dictionary = {}
## Per gear: [multimesh, slot, plane basis, position, size, ratio, offset].
var _gears: Array[Array] = []
var _keys: MultiMesh
var _fans: MultiMesh
var _pendulum: MeshInstance3D
var _second_hand: MeshInstance3D
var _rotor: MeshInstance3D
var _rotor_lean := 0.0
var _carousel: MeshInstance3D
var _hooks: Array[MeshInstance3D] = []
var _rolling: MultiMesh
var _chute_lengths := PackedFloat32Array()
var _jack_lid: MeshInstance3D
var _jack_spring: MeshInstance3D
var _jack_head: MeshInstance3D
var _jack := 0.0
var _jack_velocity := 0.0
var _jack_out := false
var _piano: MultiMesh
var _piano_press := PackedFloat32Array()
var _piano_key := -1
var _posed_still := false
var _clock := 0.0
# Hook line
var _bodies: Array[MultiMesh] = []
var _line_lengths := PackedFloat32Array()
var _line_travel := 0.0
var _turned := PackedFloat32Array()
var _swing := 0.0
var _drums: MultiMesh
# Presses
var _rams: Array[MeshInstance3D] = []
var _shells: MultiMesh
var _faces: MultiMesh
var _press_clock := 0.0
var _halt := 0.0
var _blow := 0.0
# Eyes
var _eyes: MultiMesh
var _eye_rests := PackedVector3Array()
var _eye_look := PackedFloat32Array()
var _eye_facing := 0.0
var _stare := 0.0
var _great_iris: MeshInstance3D
var _great_lid: MeshInstance3D
var _gaze := Vector2.ZERO
var _shut := 0.0
var _lid := 0.0
# Welding
var _arms: Array[MeshInstance3D] = []
var _sparks: MultiMesh
var _arc: MeshInstance3D
var _burst := 0.0
var _cards := 0


func _init(owner: Node3D, toy_scenery: Scenery) -> void:
	world = owner
	scenery = toy_scenery


func build() -> void:
	var paint: Material = world._vertex_color_material("scenery-detail")
	_build_gears(paint)
	_keys = _crowd(Props.key_mesh(), scenery.keys.size(), paint, "ToyWindUpKeys").multimesh
	_fans = _crowd(Props.fan_mesh(), scenery.fans.size(), paint, "ToyFans").multimesh
	_pendulum = _part(Props.pendulum_mesh(1.35), scenery.pendulum_at, paint, "ToyClockPendulum")
	_second_hand = _part(Props.hand_mesh(0.7, 0.025, Props.RUST), scenery.clock_face_at + Vector3(0, 0, 0.165), paint, "ToyClockSecondHand")
	_second_hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rotor = _part(Props.top_mesh(), Scenery.TOP_AT, paint, "ToySpinningTop")
	_carousel = _part(Props.rotor_mesh(), Scenery.CAROUSEL_AT + Vector3(0, 0.32, 0), paint, "ToyCarousel")
	for hook: Array in Scenery.CRANE_HOOKS:
		_hooks.append(_part(Props.crane_hook_mesh(hook[1], hook[2]), Vector3(hook[0], Scenery.CRANE_TOP, Scenery.CRANE_Z), paint, "ToyCraneHook"))
	soldiers = TinGuard.new(SOLDIERS, Scenery.DIRT_Y, scenery.kit, _crowd, paint)
	_build_line(paint)
	_build_presses(paint)
	_build_eyes(paint)
	_build_welders(paint)
	var box_top := Scenery.JACK_AT + Vector3(0, Scenery.JACK_SIZE, 0)
	_jack_lid = _part(Props.jack_lid_mesh(Scenery.JACK_SIZE), box_top + Vector3(0, 0, -Scenery.JACK_SIZE * 0.5), paint, "ToyJackLid")
	_jack_spring = _part(Props.jack_spring_mesh(), box_top + Vector3(0, -0.1, 0), paint, "ToyJackSpring")
	_jack_head = _part(Props.jack_head_mesh(), box_top, paint, "ToyJackHead")
	_piano = _crowd(BoxMesh.new(), PIANO_NOTES.size(), paint, "ToyFloorPiano").multimesh
	_piano_press.resize(PIANO_NOTES.size())
	for side: float in [-0.5, 0.5]:
		Props.hazard_bar(scenery.kit.detail, Vector3(PIANO.get_center().x, Scenery.GLASS_AT.y, PIANO.get_center().y + side * 1.2), PIANO.size.x, true, 0.14)
	_pose(true)


func _build_line(paint: Material) -> void:
	_line_lengths = _measure(PackedVector3Array(Scenery.HOOK_LINE))
	_turned.resize(BODIES)
	for kind in 3: _bodies.append(_crowd(Props.hanging_mesh(kind), BODIES / 3, paint, "ToyBodies%d" % kind).multimesh)
	_drums = _crowd(Props.crusher_drum_mesh(), 2, paint, "ToyCrusherDrums").multimesh


func _build_presses(paint: Material) -> void:
	for rest in scenery.ram_rests: _rams.append(_part(Props.press_ram_mesh(), rest, paint, "ToyPressRam"))
	_shells = _crowd(Props.blank_mesh(false), BELT_ITEMS, paint, "ToyShells").multimesh
	_faces = _crowd(Props.blank_mesh(true), BELT_ITEMS, paint, "ToyFaces").multimesh


func _build_eyes(paint: Material) -> void:
	_eyes = _crowd(Props.glass_eye_mesh(), EYES, paint, "ToyEyes").multimesh
	var size := Scenery.EYE_BIN_SIZE
	for index in EYES:
		var reach := sqrt((index + 0.5) / EYES)
		var angle := index * 2.39996
		# A disc squeezed to the bin's corners, heaped in the middle.
		var out := Vector2(cos(angle), sin(angle)) * reach
		_eye_rests.append(Scenery.EYE_BIN_AT + Vector3(out.x * (size.x * 0.5 - 0.18) * 1.06, size.y - 0.1 + 0.3 * (1.0 - reach * reach), out.y * (size.z * 0.5 - 0.18) * 1.06))
		_eye_look.append(1.5 * sin(index * 1.7))
	_rolling = _crowd(Props.glass_eye_mesh(), 3, paint, "ToyRollingEyes").multimesh
	_chute_lengths = _measure(scenery.eye_chute)
	# The great eye: a lit ball glass with a hole that follows you, and a steel lid.
	var iris := Kit.Sculpt.new()
	iris.tube(Vector3(0, 0, 0.0), 0.27, 0.25, 0.05, Props.INK, 14, Props.FACING)
	iris.tube(Vector3(0.09, 0.09, 0.035), 0.05, 0.05, 0.02, Props.CONCRETE.lightened(0.5), 8, Props.FACING)
	var glass := SphereMesh.new()
	glass.radius = 0.62
	glass.height = 0.44
	glass.radial_segments = 20
	glass.rings = 8
	var ball: MeshInstance3D = world._mesh(glass, scenery.great_eye.origin - scenery.great_eye.basis.z * 0.16, scenery.eye_glass, false)
	ball.basis = scenery.great_eye.basis * Basis(Vector3.RIGHT, PI * 0.5)
	ball.name = "ColossusEye"
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_great_iris = _part(iris.mesh(), scenery.great_eye.origin, paint, "ColossusIris")
	var lid := Kit.Sculpt.new()
	lid.box(Vector3(0, -0.6, 0), Vector3(1.32, 1.2, 0.07), Props.CONCRETE.darkened(0.15))
	lid.box(Vector3(0, -1.17, 0.02), Vector3(1.32, 0.1, 0.1), Props.INK)
	for slat in 4: lid.box(Vector3(0, -0.2 - 0.25 * slat, 0.04), Vector3(1.3, 0.03, 0.03), Props.GREASE)
	_great_lid = _part(lid.mesh(), scenery.great_eye * Vector3(0, 0.62, 0.1), paint, "ColossusLid")


func _build_welders(paint: Material) -> void:
	for shoulder in scenery.weld_shoulders: _arms.append(_part(Props.weld_arm_mesh(), shoulder.origin, paint, "ToyWeldArm"))
	var spark := BoxMesh.new()
	spark.size = Vector3(0.028, 0.11, 0.028)
	var hot := ColdKit.light_material(Color("#ffd98a"), 5.0)
	_sparks = _crowd(spark, SPARKS, hot, "ToySparks").multimesh
	var point := SphereMesh.new()
	point.radius = 0.1
	point.height = 0.2
	point.radial_segments = 8
	point.rings = 4
	_arc = _part(point, Vector3.ZERO, ColdKit.light_material(Color("#e8f2ff"), 7.0), "ToyArc")
	for quiet: Node in [_arc, world.get_node("ToySparks")]: (quiet as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The player cranked the clockwork: everything geared runs fast for a few seconds.
func wind() -> void:
	_wind = 1.0


## Reduced motion: pose once, then leave everything alone.
func hold_still() -> void:
	if not _posed_still: _pose(true)


func animate(delta: float) -> void:
	_clock += delta
	_wind = maxf(0.0, _wind - delta / WIND_SECONDS)
	_phase += delta * GEAR_SPEED * (1.0 + 3.0 * _wind)
	_react(delta)
	_run_line(delta)
	_pose(false)


## The plates ring even when motion is reduced; only the steel stays put.
func step_piano() -> void:
	var player: Node3D = world.player
	if not is_instance_valid(player): return
	var spot: Vector3 = world.player_spot()
	var at := Vector2(spot.x, spot.z)
	var key := int((at.x - PIANO.position.x) / PIANO.size.x * PIANO_NOTES.size()) if PIANO.has_point(at) else -1
	if key == _piano_key: return
	_piano_key = key
	if key < 0: return
	_piano_press[key] = 1.0
	_posed_still = false
	world.note_requested.emit(PIANO_NOTES[key])


# --- What the curios do. Each answers with the line the toast shows. -----------------

func halt_press() -> String:
	_halt = PRESS_HALT
	return "壓床停了 5 秒，扣你 1 小時的時薪。"


func shake_line() -> String:
	_swing = 1.0
	return "15 個全部跟著晃，沒有一個出聲。"


func take_eye() -> String:
	_stare = STARE
	return "你拿走一顆，剩下的 311 顆都看著你。"


func shut_great_eye() -> String:
	_shut = EYE_SHUT
	return "它閉上眼睛 3 秒，電費還是照算。"


func strike_arc() -> String:
	_burst = WELD_BURST
	return "焊臂轉過來，先認了一下你的臉。"


func punch_card() -> String:
	_cards += 1
	scenery.punch_label.text = str(312 + _cards)
	return "%d 號，你遲到 7 年 4 個月了。" % (312 + _cards)


# --- State the world and the tests can read ------------------------------------------

## How far sentry `index` has raised his salute, 0 to 1.
func salute(index: int) -> float:
	return soldiers.salute[index]


## How far the head in the crate is out; about 1 when fully popped.
func jack_pop() -> float:
	return _jack


## The angle the gear trains have turned through.
func gear_phase() -> float:
	return _phase


## Where sentry `index` stands right now.
func soldier_position(index: int) -> Vector3:
	return soldiers.position(index)


## Metres the hook line has carried its bodies.
func line_travel() -> float:
	return _line_travel


## How far the rams are down: 0 up, 1 on the die.
func press_depth() -> float:
	return _blow


## How far the bin of eyes has turned to the walker, 0 to 1.
func eyes_on_you() -> float:
	return _eye_facing


## Where the great pupil points, in units of its travel.
func gaze() -> Vector2:
	return _gaze


## 0 open to 1 shut.
func great_lid() -> float:
	return _lid


func welding() -> bool:
	return _burst > 0.0


func line_swing() -> float:
	return _swing


# --- Building blocks -------------------------------------------------------------------

func _part(mesh: Mesh, at: Vector3, material: Material, label: String) -> MeshInstance3D:
	var part: MeshInstance3D = world._mesh(mesh, at, material)
	part.name = label
	return part


## One multimesh whose instances are posed every frame.
func _crowd(mesh: Mesh, count: int, material: Material, label: String, tints: Array[Color] = []) -> MultiMeshInstance3D:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for index in count:
		transforms.append(Transform3D.IDENTITY)
		colors.append(tints[index % tints.size()].srgb_to_linear() if not tints.is_empty() else Color.WHITE)
	var crowd: MultiMeshInstance3D = world._multi_mesh(mesh, Vector3.ZERO, transforms, colors, material)
	crowd.name = label
	return crowd


func _measure(path: PackedVector3Array) -> PackedFloat32Array:
	var lengths := PackedFloat32Array([0.0])
	for index in range(1, path.size()): lengths.append(lengths[index - 1] + path[index - 1].distance_to(path[index]))
	return lengths


func _build_gears(paint: Material) -> void:
	var metals: Array[Color] = [Props.STEEL.lightened(0.1), Color("#8a6a3e"), Props.IRON.lightened(0.25), Color("#7a4a30")]
	var planned: Array[Array] = []
	var counts := {}
	for train: Dictionary in TRAINS:
		var plane := Basis.IDENTITY if train.plane == "wall" else Basis(Vector3.RIGHT, -PI * 0.5)
		var size: float = train.size
		var centers: Array[Vector2] = []
		var ratios: Array[float] = []
		var offsets: Array[float] = []
		for gear: Array in train.gears:
			var teeth := int(gear[0])
			var parent := int(gear[1])
			var center := Vector2.ZERO
			var ratio := 1.0
			var offset := 0.0
			if parent >= 0:
				var parent_teeth := int(train.gears[parent][0])
				var bearing := deg_to_rad(float(gear[2]))
				center = centers[parent] + Vector2(cos(bearing), sin(bearing)) * float(teeth + parent_teeth) * Props.GEAR_MODULE * 0.5 * size
				ratio = -ratios[parent] * float(parent_teeth) / float(teeth)
				offset = bearing + PI - PI / float(teeth) + (bearing - offsets[parent]) * float(parent_teeth) / float(teeth)
			centers.append(center)
			ratios.append(ratio)
			offsets.append(offset)
			var slot := int(counts.get(teeth, 0))
			counts[teeth] = slot + 1
			planned.append([teeth, slot, plane, train.at + plane * Vector3(center.x, center.y, 0), size, ratio, offset])
	for teeth: int in counts:
		var tints: Array[Color] = []
		for index in int(counts[teeth]): tints.append(metals[(index + teeth) % metals.size()])
		_gear_batches[teeth] = _crowd(Props.gear_mesh(teeth), int(counts[teeth]), paint, "ToyGears%d" % teeth, tints).multimesh
	for gear in planned: _gears.append([_gear_batches[gear[0]], gear[1], gear[2], gear[3], gear[4], gear[5], gear[6]])


# --- Every frame -------------------------------------------------------------------------

## Sentries, the crate, the plates, the eyes and the great head answer the player.
func _react(delta: float) -> void:
	var player: Node3D = world.player
	if not is_instance_valid(player): return
	var spot: Vector3 = world.player_spot()
	var at := Vector2(spot.x, spot.z)
	soldiers.advance(at, delta)
	var jack_distance := Vector2(Scenery.JACK_AT.x, Scenery.JACK_AT.z).distance_to(at)
	if not _jack_out and jack_distance < JACK_NEAR:
		_jack_out = true
		world.note_requested.emit(3)
	elif _jack_out and jack_distance > JACK_FAR:
		_jack_out = false
	# A soft spring: it overshoots on the way out and settles with a wobble.
	_jack_velocity += ((1.0 if _jack_out else 0.0) - _jack) * 70.0 * delta - _jack_velocity * 6.5 * delta
	_jack = maxf(0.0, _jack + _jack_velocity * delta)
	if _jack == 0.0: _jack_velocity = maxf(0.0, _jack_velocity)
	_rotor_lean = move_toward(_rotor_lean, 1.0 if Vector2(Scenery.TOP_AT.x, Scenery.TOP_AT.z).distance_to(at) < 2.2 else 0.0, delta * 1.5)
	for key in _piano_press.size(): _piano_press[key] = maxf(0.0, _piano_press[key] - delta * 2.5)
	# Every eye in the bin turns to whoever comes close, a little after each other.
	_stare = maxf(0.0, _stare - delta)
	var near := Vector2(Scenery.EYE_BIN_AT.x, Scenery.EYE_BIN_AT.z).distance_to(at) < NOTICE
	_eye_facing = move_toward(_eye_facing, 1.0 if near or _stare > 0.0 else 0.0, delta * (0.9 if near else 0.5))
	# The great pupil slides toward the walker; the lid drops when it is told to.
	var toward: Vector3 = scenery.great_eye.basis.inverse() * (spot + Vector3(0, 0.9, 0) - scenery.great_eye.origin).normalized()
	var wanted := Vector2(clampf(toward.x * 1.7, -1.0, 1.0), clampf(toward.y * 1.4, -1.0, 1.0))
	_gaze = _gaze.lerp(wanted, 1.0 - exp(-delta * 2.2))
	_shut = maxf(0.0, _shut - delta)
	var blink := 1.0 if fposmod(_clock, 9.5) < 0.18 else 0.0
	_lid = move_toward(_lid, 1.0 if _shut > 0.0 else blink, delta * (9.0 if blink > 0.0 or _shut > 0.0 else 5.0))
	# Bodies swing round on their hooks as you pass under them.
	for index in BODIES:
		var hang := _line_point(_body_travel(index))
		var offset := at - Vector2(hang.x, hang.z)
		_turned[index] = move_toward(_turned[index], 1.0 if offset.length() < NOTICE else 0.0, delta * 0.8)


## The press sets the pace: the line and the belt move only while the rams are up.
func _run_line(delta: float) -> void:
	_halt = maxf(0.0, _halt - delta)
	_burst = maxf(0.0, _burst - delta)
	_swing = maxf(0.0, _swing - delta * 0.35)
	if _halt > 0.0:
		_blow = move_toward(_blow, 0.0, delta * 0.8)
		return
	_press_clock += delta
	var beat := fposmod(_press_clock, PRESS_BEAT) / PRESS_BEAT
	# Up for most of the beat, then a fall, a hold and a slow lift.
	if beat < 0.62: _blow = 0.0
	elif beat < 0.67: _blow = pow((beat - 0.62) / 0.05, 2.0)
	elif beat < 0.76: _blow = 1.0
	else: _blow = 1.0 - smoothstep(0.76, 1.0, beat)
	_line_travel = (floorf(_press_clock / PRESS_BEAT) + smoothstep(0.05, 0.55, beat)) * LINE_STEP


func _body_travel(index: int) -> float:
	return fposmod(_line_travel + index * _line_total() / BODIES, _line_total())


func _line_total() -> float:
	return _line_lengths[_line_lengths.size() - 1] + 3.0


## Hook position after `travel` metres; past the end of the rail it drops.
func _line_point(travel: float) -> Vector3:
	var last := _line_lengths.size() - 1
	if travel >= _line_lengths[last]: return Scenery.HOOK_LINE[last] - Vector3(0, minf(travel - _line_lengths[last], 3.0), 0)
	var leg := 1
	while _line_lengths[leg] < travel: leg += 1
	return Scenery.HOOK_LINE[leg - 1].lerp(Scenery.HOOK_LINE[leg], inverse_lerp(_line_lengths[leg - 1], _line_lengths[leg], travel))


func _pose(still: bool) -> void:
	_posed_still = still
	if still: _settle()
	var time: float = 0.0 if still else world.time
	for gear in _gears:
		var batch: MultiMesh = gear[0]
		var plane: Basis = gear[2]
		batch.set_instance_transform(gear[1], Transform3D(plane * Basis(Vector3.BACK, float(gear[6]) + float(gear[5]) * _phase).scaled(Vector3.ONE * float(gear[4])), gear[3]))
	for index in scenery.keys.size():
		# A key turns, rests a moment, then turns again, each on its own beat.
		var beat := _phase * 1.6 + float(index) * 1.7
		var turned := floorf(beat / TAU) * TAU + minf(fposmod(beat, TAU) * 1.4, TAU)
		var pose := scenery.keys[index]
		_keys.set_instance_transform(index, Transform3D(pose.basis * Basis(Vector3.BACK, -turned).scaled(Vector3.ONE * scenery.key_sizes[index]), pose.origin))
	for index in scenery.fans.size():
		var fan := scenery.fans[index]
		_fans.set_instance_transform(index, Transform3D(Basis(Vector3.BACK, time * (2.4 + 1.7 * (index % 3)) + index).scaled(Vector3.ONE * float(fan[1])), fan[0]))
	_pendulum.rotation.z = 0.34 * sin(_phase * 5.2)
	# The second hand ticks once per pendulum swing.
	_second_hand.rotation.z = -TAU * floorf(_phase * 5.2 / PI) / 60.0
	_rotor.basis = Basis(Vector3.UP, time * 1.3) * Basis(Vector3.RIGHT, 0.08 + 0.2 * _rotor_lean + 0.03 * sin(time * 2.1)) * Basis(Vector3.UP, time * 9.0)
	_carousel.rotation.y = time * 0.35
	for index in _hooks.size():
		_hooks[index].basis = Basis(Vector3.BACK, 0.06 * sin(time * 0.8 + index * 2.0)) * Basis(Vector3.RIGHT, 0.04 * sin(time * 0.61 + index)) * Basis(Vector3.UP, 0.7 * sin(time * 0.23 + index * 3.0))
	_pose_line(time)
	_pose_press()
	_pose_eyes(time)
	_pose_welders(time, still)
	soldiers.pose(still)
	var box_top := Scenery.JACK_AT.y + Scenery.JACK_SIZE
	_jack_lid.rotation.x = -2.1 * clampf(_jack * 1.6, 0.0, 1.0)
	_jack_head.position.y = lerpf(box_top - 0.75, box_top + JACK_REACH, _jack)
	_jack_head.scale = Vector3.ONE * lerpf(0.5, 1.0, clampf(_jack, 0.0, 1.0))
	_jack_head.rotation.z = 0.22 * sin(time * 7.0) * clampf(absf(_jack_velocity), 0.0, 1.0)
	_jack_spring.scale.y = maxf(0.02, _jack_head.position.y - _jack_spring.position.y)
	for key in _piano_press.size():
		var x := PIANO.position.x + (key + 0.5) * PIANO.size.x / _piano_press.size()
		_piano.set_instance_transform(key, Transform3D(Basis.from_scale(Vector3(0.62, 0.06, 0.94)), Vector3(x, Scenery.GLASS_AT.y + 0.04 - 0.025 * _piano_press[key], PIANO.get_center().y)))
		_piano.set_instance_color(key, (Props.STEEL if key % 2 == 0 else Props.ASH).lerp(Props.HAZARD, _piano_press[key]).srgb_to_linear())


func _settle() -> void:
	_phase = 0.0
	_wind = 0.0
	_jack = 0.0
	_jack_velocity = 0.0
	_jack_out = false
	_rotor_lean = 0.0
	soldiers.reset()
	_piano_press.fill(0.0)
	_turned.fill(0.0)
	_swing = 0.0
	_press_clock = 0.0
	_line_travel = 0.0
	_blow = 0.0
	_halt = 0.0
	_burst = 0.0
	_stare = 0.0
	_eye_facing = 0.0
	_gaze = Vector2.ZERO
	_shut = 0.0
	_lid = 0.0


func _pose_line(time: float) -> void:
	var player: Vector3 = world.player_spot() if is_instance_valid(world.player) else Vector3.ZERO
	for index in BODIES:
		var hang := _line_point(_body_travel(index))
		# Facing out over the yard, unless somebody is walking past.
		var resting := PI * 0.5 if hang.z > -11.8 else 0.0
		var facing := atan2(player.x - hang.x, player.z - hang.z)
		var yaw := lerp_angle(resting + 0.25 * sin(index * 2.3), facing, smoothstep(0.0, 1.0, _turned[index]))
		var sway := 0.035 * sin(time * 1.3 + index * 1.9) + 0.3 * _swing * sin(time * 5.0 + index * 0.7)
		_bodies[index % 3].set_instance_transform(index / 3, Transform3D(Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, 0.6 * sway) * Basis(Vector3.UP, yaw), hang))
	for drum in 2:
		var spin := time * (1.5 if drum == 0 else -1.5)
		_drums.set_instance_transform(drum, Transform3D(Basis(Vector3.RIGHT, spin), Scenery.CRUSHER_AT + Vector3(0, 1.55, -0.38 + 0.76 * drum)))


func _pose_press() -> void:
	for index in _rams.size():
		_rams[index].position.y = scenery.ram_rests[index].y - RAM_TRAVEL * _blow
	var length := Scenery.BELT_FROM - Scenery.BELT_TO
	var spacing := length / BELT_ITEMS
	for index in BELT_ITEMS:
		# Two pitches per blow of the line, so a shell always stops under a ram.
		var travel := fposmod(_line_travel / LINE_STEP * spacing + index * spacing, length)
		var z := Scenery.BELT_FROM - travel
		var size := smoothstep(0.0, 0.35, travel) * (1.0 - smoothstep(length - 0.35, length, travel))
		var stamped := z < float(Scenery.PRESSES[0]) - 0.1
		var pose := Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), Vector3(Scenery.STREET_X, 0.2 + Scenery.BELT_TOP, z))
		var gone := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), pose.origin)
		_shells.set_instance_transform(index, gone if stamped else pose)
		_faces.set_instance_transform(index, pose if stamped else gone)


func _pose_eyes(time: float) -> void:
	var player: Vector3 = (world.player_spot() if is_instance_valid(world.player) else Vector3.ZERO) + Vector3(0, 1.0, 0)
	for index in EYES:
		var at := _eye_rests[index]
		var seed_value := _eye_look[index]
		# Aimed over the walker's hat, or the raised camera would see only the whites.
		var look := player + Vector3(0, 1.7, 1.1) - at
		var turned := smoothstep(0.0, 1.0, clampf(_eye_facing * 1.6 - 0.6 * fposmod(index * 0.618, 1.0), 0.0, 1.0))
		var yaw := lerp_angle(seed_value, atan2(look.x, look.z), turned)
		var pitch := lerpf(-0.9 + 0.7 * sin(seed_value * 1.3), -atan2(look.y, Vector2(look.x, look.z).length()), turned)
		_eyes.set_instance_transform(index, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), at))
	# Loose ones roll down the chute one after another.
	var total := _chute_lengths[_chute_lengths.size() - 1]
	var lap := total + 2.4
	for index in 3:
		var travelled := fposmod(time * EYE_ROLL_SPEED + lap * index / 3.0, lap)
		var pose := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), scenery.eye_chute[0])
		if travelled < total:
			var leg := 1
			while _chute_lengths[leg] < travelled: leg += 1
			var at := scenery.eye_chute[leg - 1].lerp(scenery.eye_chute[leg], inverse_lerp(_chute_lengths[leg - 1], _chute_lengths[leg], travelled))
			pose = Transform3D(Basis(Vector3(0.8, 0, 0.6), travelled / 0.16), at)
		_rolling.set_instance_transform(index, pose)
	var eye := scenery.great_eye
	_great_iris.transform = Transform3D(eye.basis, eye * Vector3(_gaze.x * 0.27, _gaze.y * 0.2, 0.09))
	_great_lid.transform = Transform3D(eye.basis * Basis.from_scale(Vector3(1.0, maxf(_lid, 0.12), 1.0)), eye * Vector3(0, 0.62, 0.13))


## The arms pick, dip and burn in turn; sparks fall from whichever is burning.
func _pose_welders(time: float, still: bool) -> void:
	var active := 1 if _burst > 0.0 else int(floorf(time / 4.0)) % 2
	var share := fposmod(time, 4.0) / 4.0
	var burning := not still and (_burst > 0.0 or (share > 0.3 and share < 0.72))
	for index in _arms.size():
		var shoulder := scenery.weld_shoulders[index]
		var dip := 0.0
		if index == active: dip = 1.0 if _burst > 0.0 else smoothstep(0.1, 0.3, share) * (1.0 - smoothstep(0.74, 0.9, share))
		var yaw := (0.75 * sin(time * 0.31 + index * 2.0)) * (1.0 - dip) + 0.06 * sin(time * 2.3)
		_arms[index].basis = shoulder.basis * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lerpf(-0.42, 0.06, dip))
	var tip: Vector3 = _arms[active].transform * Vector3(0, -0.47, 1.23)
	var flash := burning and sin(time * 47.0) + sin(time * 31.0) > -0.6
	_arc.transform = Transform3D(Basis.from_scale(Vector3.ONE * (0.7 + 0.5 * absf(sin(time * 53.0)) if flash else 0.001)), tip)
	for index in SPARKS:
		if not burning:
			_sparks.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), tip))
			continue
		var cycle := time * 1.9 + index * 0.618
		var age := fposmod(cycle, 1.0)
		var roll := floorf(cycle) * 7.3 + index * 2.4
		var speed := Vector3(cos(roll) * (0.7 + 0.8 * fposmod(roll * 0.37, 1.0)), 1.4 * fposmod(roll * 0.71, 1.0), sin(roll) * (0.7 + 0.8 * fposmod(roll * 0.53, 1.0)))
		var fall := age * 0.62
		var at := tip + speed * fall - Vector3(0, 4.6 * fall * fall, 0)
		var moving := speed - Vector3(0, 9.2 * fall, 0)
		at.y = maxf(at.y, Scenery.DIRT_Y + 0.05)
		_sparks.set_instance_transform(index, Transform3D(ColdKit._along(moving) * Basis.from_scale(Vector3.ONE * (1.0 - 0.8 * age)), at))
