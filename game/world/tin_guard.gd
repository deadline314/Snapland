extends RefCounted
## Distance-driven march. A painted foot stays on one world mark until the
## other has landed. At an endpoint the guard plants both feet before turning.
const Parts = preload("res://game/world/tin_guard_mesh.gd")
const Kit = preload("res://game/world/scenery_kit.gd")
const STEP := 0.27
const SPEED := 0.7
const TURN_SECONDS := 0.68
const SALUTE_RANGE := 4.8
const POST_HEIGHT := 0.056
const HIP := 0.529
const SHOULDER := 0.398
const RAD := PI * 0.5

var coats: MultiMesh
var boots: MultiMesh
var thighs: MultiMesh
var calves: MultiMesh
var sleeves: MultiMesh
var gloves: MultiMesh
var contacts: MultiMesh
var salute := PackedFloat32Array()
var _posts: Array
var _ground: float
var _clock := PackedFloat64Array()
var _angle := PackedFloat32Array()
var _returning := PackedByteArray()
var _blend := PackedFloat32Array()
var _dirty := PackedByteArray()


func _init(posts: Array, ground: float, kit: Kit, batch: Callable, paint: Material) -> void:
	_posts = posts
	_ground = ground
	var n := posts.size()
	salute.resize(n)
	_clock.resize(n)
	_angle.resize(n)
	_returning.resize(n)
	_blend.resize(n)
	_dirty.resize(n)
	coats = batch.call(Parts.coat(), n, paint, "ToySoldiers").multimesh
	sleeves = batch.call(Parts.upper_arm(), n * 2, paint, "ToySoldierArms").multimesh
	gloves = batch.call(Parts.forearm(), n * 2, paint, "ToySoldierGloves").multimesh
	thighs = batch.call(Parts.leg(true), n * 2, paint, "ToySoldierThighs").multimesh
	calves = batch.call(Parts.leg(false), n * 2, paint, "ToySoldierShins").multimesh
	boots = batch.call(Parts.boot(), n * 2, paint, "ToySoldierBoots").multimesh
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.89, 0.69)
	var shadow: MultiMeshInstance3D = batch.call(plane, n, kit.world.contact_shadow_material, "ToySoldierFooting")
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contacts = shadow.multimesh
	for index in n:
		if posts[index][2] > 0: continue
		var base := position(index)
		kit.detail.tube(base + Vector3.UP * 0.022, 0.408, 0.38, 0.044, Parts.TEAL, 14)
		kit.detail.tube(base + Vector3.UP * 0.049, 0.38, 0.373, 0.014, Parts.GOLD, 14)
	reset()


func reset() -> void:
	salute.fill(0.0)
	_clock.fill(0.0)
	_angle.fill(0.0)
	_returning.fill(0)
	_blend.fill(1.0)
	_dirty.fill(1)
	for index in _posts.size():
		if _posts[index][2] > 0: _angle[index] = -RAD


func position(index: int) -> Vector3:
	var post: Array = _posts[index]
	var reach := float(post[2])
	if reach <= 0: return Vector3(post[0], _ground, post[1])
	var half := 2 * reach / SPEED + TURN_SECONDS
	var t := _clock[index]
	var x := reach - minf(fmod(t, half) * SPEED, 2 * reach)
	return Vector3(float(post[0]) + (x if t < half else -x), _ground, post[1])


func advance(at: Vector2, delta: float) -> void:
	if not is_finite(delta) or delta <= 0: return
	for index in _posts.size():
		var here := position(index)
		var offset := at - Vector2(here.x, here.z)
		var near := offset.length_squared() < SALUTE_RANGE * SALUTE_RANGE
		var reach := float(_posts[index][2])
		if reach <= 0 and not near and salute[index] <= 0 and absf(_angle[index]) < 0.0001:
			continue
		_dirty[index] = 1
		salute[index] = move_toward(salute[index], 1.0 if near else 0.0, delta * (5.0 if near else 2.5))
		var rest := salute[index] > 0.02 or _returning[index] != 0
		_blend[index] = move_toward(_blend[index], 0.0 if rest else 1.0, delta * 8.0)
		if salute[index] > 0.02:
			_angle[index] = lerp_angle(_angle[index], atan2(offset.x, offset.y), minf(1.0, delta * 9.0))
			_returning[index] = 1
		elif reach <= 0:
			_angle[index] = lerp_angle(_angle[index], 0.0, minf(1.0, delta * 8.0))
		else:
			var crossing := 2 * reach / SPEED
			var half := crossing + TURN_SECONDS
			if not _returning[index]:
				_clock[index] = fposmod(_clock[index] + delta, 2 * half)
			var t := _clock[index]
			var turn := smoothstep(crossing, half, fmod(t, half))
			var heading := lerpf(-RAD, RAD, turn) * (1 if t < half else -1)
			if _returning[index] and absf(angle_difference(_angle[index], heading)) > 0.03:
				_angle[index] = rotate_toward(_angle[index], heading, delta * 7.5)
			else:
				_angle[index] = heading
				_returning[index] = 0


func pose(still: bool) -> void:
	for index in _posts.size():
		if not _dirty[index]: continue
		_dirty[index] = 0
		var base := position(index)
		var basis := Basis(Vector3.UP, _angle[index])
		var reach := float(_posts[index][2])
		var raised := smoothstep(0.0, 1.0, salute[index])
		var planted := still or reach <= 0 or _blend[index] <= 0.0
		var pace := 0
		var phase := 0.0
		var motion := 0.0
		var turn := 0.0
		var step_length := STEP
		var steps := 0
		if reach <= 0: base.y += POST_HEIGHT
		if not planted:
			steps = maxi(2, roundi(reach / STEP) * 2)
			step_length = 2 * reach / steps
			var t := fmod(_clock[index], 2 * reach / SPEED + TURN_SECONDS)
			var along := t * SPEED / step_length
			turn = clampf((t - 2 * reach / SPEED) / TURN_SECONDS, 0, 1)
			pace = mini(steps - 1, floori(along))
			phase = minf(1, along - pace)
			motion = sin(PI * along) if turn <= 0 else sin(TAU * turn)
		var floor_pose := Transform3D(basis, base)
		var hip := HIP - 0.013 * (1.0 - absf(motion)) * _blend[index] if not planted else HIP
		var root := floor_pose.translated_local(Vector3.UP * hip)
		coats.set_instance_transform(index, root)
		contacts.set_instance_transform(index, floor_pose.translated_local(Vector3.UP * 0.009))
		for leg in 2:
			var foot := Vector2.ZERO
			if turn > 0 and not still:
				foot.y = maxf(0, motion if leg == 0 else -motion) * 0.085
			elif not planted:
				foot = step_offset(leg, pace, phase, step_length, steps)
			foot *= _blend[index]
			var slot := index * 2 + leg
			var side := -1.0 if leg == 0 else 1.0
			_legs(slot, floor_pose, side * 0.118, hip, foot)
			var swing := clampf(foot.x / STEP, -0.65, 0.65)
			_arm(slot, root, side, swing, raised if leg == 0 else 0.0)


static func step_offset(leg: int, pace: int, phase: float, stride: float, count: int) -> Vector2:
	var at := pace + phase
	if leg == pace % 2:
		# Support position is constant in world space. End marks bring the
		# two boots together at the two ends of the parade ground.
		return Vector2((_mark(pace, count) - at) * stride, 0)
	var lift := sin(PI * phase)
	var target := lerpf(_mark(pace - 1, count), _mark(pace + 1, count), smoothstep(0.0, 1.0, phase))
	return Vector2((target - at) * stride, 0.113 * lift * lift)


static func _mark(pace: int, count: int) -> float:
	if pace <= 0: return 0
	if pace >= count - 1: return count
	return pace + 0.5


func _legs(slot: int, floor_pose: Transform3D, x: float, hip: float, foot: Vector2) -> void:
	var ankle := Vector3(x, Parts.ANKLE + foot.y, foot.x)
	var pivot := Vector3(x, hip, 0)
	var down := ankle - pivot
	# Equal wooden links meet at the forward solution of a two-link chain.
	var height := sqrt(maxf(0, Parts.JOINT * Parts.JOINT - down.length_squared() * 0.25))
	var knee := (pivot + ankle) * 0.5 + Vector3(0, down.z, -down.y).normalized() * height
	thighs.set_instance_transform(slot, floor_pose * _link(pivot, knee))
	calves.set_instance_transform(slot, floor_pose * _link(knee, ankle))
	boots.set_instance_transform(slot, floor_pose.translated_local(ankle))


static func _link(top: Vector3, bottom: Vector3) -> Transform3D:
	var axis := bottom - top
	return Transform3D(Basis(Vector3.RIGHT, atan2(-axis.z, -axis.y)), top)


func _arm(slot: int, root: Transform3D, side: float, swing: float, salute_amount: float) -> void:
	var curl := sin(PI * salute_amount)
	var swing_angle := swing * (1.0 - salute_amount)
	var shoulder := Vector3(0.278 * side, SHOULDER, 0)
	var upper := Basis(Vector3.BACK, side * (0.10 + 1.90 * salute_amount)) * Basis(Vector3.RIGHT, swing_angle - 0.4 * salute_amount)
	var fore := Basis(Vector3.RIGHT, swing_angle - 0.24 - curl * 1.25) * Basis(Vector3.BACK, -side * (0.07 + 2.36 * salute_amount))
	sleeves.set_instance_transform(slot, root * Transform3D(upper, shoulder))
	gloves.set_instance_transform(slot, root * Transform3D(fore, shoulder + upper * Vector3.DOWN * 0.208))
