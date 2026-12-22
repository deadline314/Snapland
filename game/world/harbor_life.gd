extends RefCounted
## Everything in the drowned port that moves: hulls and markers riding the tide,
## the ferry at its berth, flotsam, the load on the broken crane, the siren, the
## searchlight that stops on people, and rats that run from them. Gulls come
## from the shared world ambience. Nothing here is saved or scored, and the
## reduced-motion pose is one still frame.

const Props := preload("res://game/world/harbor_props.gd")
const Scenery := preload("res://game/world/harbor_scenery.gd")
const SPOT_POOL := preload("res://game/world/spot_pool.gdshader")
const PATROL_ART := "res://assets/world/harbor/patrol-boat.png"
const AFLOAT := -9.0
## Ferry berths as x, z, yaw; index 0 is the shore side.
const FERRY_BERTHS := [[-7.5, 5.4, 0.0], [-2.0, 5.8, PI * 0.5]]
## The company launch keeps station west of the quay, bow toward the causeway.
const PATROL_AT := Vector2(-19.6, -1.4)
## Skiffs: x, z, yaw, tint.
const SKIFFS := [
	[17.6, 4.75, 1.45, "#a9b0ae"], [-16.7, 8.9, 0.25, "#8a7a66"], [4.8, 12.95, 1.62, "#9aa6a4"], [2.4, -6.2, 0.9, "#7f8886"], [-3.2, -6.9, 2.5, "#8f8370"],
]
## Channel markers: x, z.
const BUOYS := [[5.0, 1.2], [19.5, -9.5], [-21.0, 5.0], [3.5, 17.6], [-11.5, -18.0], [22.5, 11.0], [11.5, 16.8], [-17.4, -3.6]]
## Rats: home x, surface height, home z, and the patch of ground they stay on.
const RATS := [
	[-12.0, 0.2, -5.9, 0], [-11.6, 0.2, -8.6, 0], [12.9, 0.2, 7.2, 1], [13.2, 0.2, 9.0, 1],
	[-6.2, 0.2, 1.0, 2], [-7.5, 0.2, -0.9, 2], [-5.9, 0.2, 10.9, 3], [-2.4, 0.2, 11.2, 3], [6.9, 0.2, -11.2, 4], [-0.6, 0.2, 2.6, 5],
]
## Container yard, steel pier corner, the silt bank, the plank deck, under the crane, the tower's footing.
const RAT_PATCHES: Array[Rect2] = [
	Rect2(-12.3, -11.4, 3.0, 8.0), Rect2(9.6, 6.4, 4.8, 5.0), Rect2(-8.8, -1.3, 4.6, 2.6), Rect2(-8.6, 9.3, 8.0, 2.4), Rect2(5.2, -11.6, 3.6, 3.0), Rect2(-3.5, 0.6, 5.0, 2.9),
]
const SANDBAR_PATCH := 2
const RAT_ALARM_DISTANCE := 2.6
const RAT_FLIGHT := 1.9
## Flotsam circling in the basin: centre x, z, radius x, z, radians per second, phase, tint.
const FLOTSAM := [
	[5.3, -0.6, 0.6, 2.4, 0.05, 0.0, "#8a4a2c"], [5.4, -1.0, 0.5, 2.0, 0.05, 2.6, "#5d6b66"], [7.9, 3.6, 0.5, 1.6, -0.04, 1.1, "#77653f"],
	[1.6, 6.5, 0.7, 0.5, 0.07, 0.0, "#5d6b66"], [-7.4, 3.0, 0.5, 0.6, -0.06, 2.9, "#8a4a2c"], [-2.6, -5.2, 0.9, 0.5, 0.05, 1.7, "#6a6d63"], [6.4, -4.6, 1.0, 0.8, 0.04, 0.4, "#77653f"],
]
## The searchlight walks an ellipse over quays and water, then stops on anyone it meets.
const SWEEP_CENTER := Vector2(1.5, 0.5)
const SWEEP_REACH := Vector2(11.5, 8.0)
const SWEEP_SPEED := 0.22
const NOTICE_DISTANCE := 2.6
const STARE_SECONDS := 3.2
const LOOK_AWAY_SECONDS := 9.0
const POOL_RADIUS := 1.75

var world: Node3D
var scenery: Scenery
var ferry: MeshInstance3D
var _ferry_berth := 0
var _patrol: MeshInstance3D
var _skiffs: MultiMesh
var _buoys: MultiMesh
var _rats: MultiMesh
var _rat_offsets := PackedVector2Array()
var _flotsam: MultiMesh
var _foam_rings := PackedFloat32Array()
var _water_y := 0.0
var _bell_ringing := 0.0
var _load_kick := 0.0
var _posed_still := false
var _pool: MeshInstance3D
var _pool_paint: ShaderMaterial
var _sweep := 2.4
var _aim := Vector2.ZERO
var _stare := 0.0
var _look_away := 4.0

func _init(owner: Node3D, harbor_scenery: Scenery) -> void:
	world = owner
	scenery = harbor_scenery

func build() -> void:
	var paint: Material = world._vertex_color_material("scenery-detail")
	ferry = world._mesh(Props.ferry_mesh(), Vector3.ZERO, paint)
	ferry.name = "HarborFerry"
	if ResourceLoader.exists(PATROL_ART):
		_patrol = scenery.cold.card(PATROL_ART, Vector3(PATROL_AT.x, 0, PATROL_AT.y), 4.6, 0.0, {"fill": 0.14, "tint": Color("#b6bfbd")})
	_skiffs = _fleet(Props.skiff_mesh(), SKIFFS, 3, paint).multimesh
	_buoys = _fleet(Props.buoy_mesh(), BUOYS, -1, paint).multimesh
	_rats = _fleet(Props.rat_mesh(), RATS, -1, paint).multimesh
	_rat_offsets.resize(RATS.size())
	_flotsam = _fleet(Props.flotsam_mesh(), FLOTSAM, 6, paint).multimesh
	# Hulls gather scum where they sit in the basin: the ferry first, then the skiffs.
	_foam_rings.resize(72)
	var next := 3
	for boat: Array in SKIFFS:
		next = _hull_rings(next, boat[0], boat[1], boat[2], 2.5, 1.05, 2)
	world.sea_material.set_shader_parameter("ring_count", next)
	_build_pool()
	moor_ferry(0)

func _build_pool() -> void:
	_pool_paint = ShaderMaterial.new()
	_pool_paint.shader = SPOT_POOL
	_pool_paint.set_shader_parameter("pool_color", Color("#ffeecb"))
	world.material_cache["harbor:searchlight-pool"] = _pool_paint
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * POOL_RADIUS * 2.0
	disc.orientation = PlaneMesh.FACE_Y
	_pool = world._mesh(disc, Vector3.ZERO, _pool_paint, false)
	_pool.name = "HarborSearchlightPool"
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim = _sweep_point()

## The ferry waits wherever the player last landed.
func moor_ferry(berth: int) -> void:
	_ferry_berth = berth
	var at: Array = FERRY_BERTHS[berth]
	_hull_rings(0, at[0], at[1], at[2], 4.4, 1.8, 3)
	world.sea_material.set_shader_parameter("foam_rings", _foam_rings)
	_posed_still = false

func ring_bell() -> void:
	_bell_ringing = 2.0

## Someone pulled the crane's lever: the load drops a hand's width and swings.
func kick_load() -> void:
	_load_kick = 1.0

## Turns the searchlight on the walker for a while; the console on the islet does this.
func call_searchlight(seconds := 6.0) -> void:
	_stare = seconds
	_look_away = 0.0

func is_watching_player() -> bool:
	return _stare > 0.0

func set_water_level(water_y: float) -> void:
	_water_y = water_y
	_posed_still = false

## How strongly the searchlight burns at this hour; dim but never off.
func set_searchlight(lamp_level: float) -> void:
	_pool_paint.set_shader_parameter("intensity", 0.13 + lamp_level * 0.30)
	_posed_still = false

## Reduced motion: pose once, then leave everything alone.
func hold_still() -> void:
	if not _posed_still: _pose(true)

func animate(delta: float) -> void:
	_bell_ringing = maxf(0.0, _bell_ringing - delta)
	_load_kick = move_toward(_load_kick, 0.0, delta * 0.35)
	_turn_searchlight(delta)
	_pose(false)
	_scatter_rats(delta)

## Where a rat is on the ground right now (x, z).
func rat_position(index: int) -> Vector2:
	return Vector2(float(RATS[index][0]), float(RATS[index][2])) + _rat_offsets[index]

## One multimesh whose instances are posed every frame; `tint_column` picks the tint.
func _fleet(mesh: Mesh, table: Array, tint_column: int, material: Material) -> MultiMeshInstance3D:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for row: Array in table:
		transforms.append(Transform3D.IDENTITY)
		colors.append(Color(str(row[tint_column])).srgb_to_linear() if tint_column >= 0 else Color.WHITE)
	return world._multi_mesh(mesh, Vector3.ZERO, transforms, colors, material)

## Writes scum circles along a hull into the basin's ring list; returns the next free slot.
func _hull_rings(slot: int, x: float, z: float, yaw: float, length: float, beam: float, count: int) -> int:
	for index in range(count):
		var along := (float(index) / float(count - 1) - 0.5) * (length - beam)
		_foam_rings[slot * 3] = x + sin(yaw) * along
		_foam_rings[slot * 3 + 1] = z + cos(yaw) * along
		_foam_rings[slot * 3 + 2] = beam * 0.5
		slot += 1
	return slot

func _sweep_point() -> Vector2:
	return SWEEP_CENTER + Vector2(cos(_sweep), sin(_sweep) * 0.8 + sin(_sweep * 2.3) * 0.2) * SWEEP_REACH

func _turn_searchlight(delta: float) -> void:
	var spot: Vector3 = world.player_spot()
	var walker := Vector2(spot.x, spot.z)
	var inside := (world.BOUNDS as Rect2).has_point(walker)
	if _stare > 0.0:
		_stare -= delta
		if _stare <= 0.0 or not inside:
			_stare = 0.0
			_look_away = LOOK_AWAY_SECONDS
	elif _look_away > 0.0:
		_look_away -= delta
	elif inside and _aim.distance_to(walker) < NOTICE_DISTANCE:
		_stare = STARE_SECONDS
	if _stare > 0.0:
		_aim = _aim.lerp(walker, 1.0 - exp(-delta * 3.2))
		return
	_sweep += delta * SWEEP_SPEED
	_aim = _aim.move_toward(_sweep_point(), delta * 5.0)

func _aim_searchlight() -> void:
	var head: Node3D = scenery.searchlight.head
	var target := Vector3(_aim.x, world.GROUND_Y + 0.045, _aim.y)
	head.basis = Basis.looking_at(target - head.position)
	(scenery.searchlight.reach as Node3D).scale = Vector3(1, 1, head.position.distance_to(target))
	_pool.position = target
	world.sea_material.set_shader_parameter("searchlight", Vector4(_aim.x, _aim.y, POOL_RADIUS * 1.15, 1.0))

func _pose(still: bool) -> void:
	_posed_still = still
	var time: float = world.time
	var berth: Array = FERRY_BERTHS[_ferry_berth]
	ferry.transform = _float_pose(berth[0], AFLOAT, berth[1], berth[2], 0.4, still)
	if _patrol != null: _patrol.position.y = _water_y - 0.75 + (0.0 if still else sin(time * 0.8) * 0.06)
	for index in range(SKIFFS.size()):
		var boat: Array = SKIFFS[index]
		_skiffs.set_instance_transform(index, _float_pose(boat[0], AFLOAT, boat[1], boat[2], 1.7 * float(index), still))
	for index in range(BUOYS.size()):
		_buoys.set_instance_transform(index, _float_pose(BUOYS[index][0], AFLOAT, BUOYS[index][1], 0.0, 2.3 * float(index), still, 2.4))
	for index in range(FLOTSAM.size()):
		var piece: Array = FLOTSAM[index]
		var angle := float(piece[5]) + (0.0 if still else time * float(piece[4]))
		var roll := 0.2 if still else sin(time * 0.9 + float(index)) * 0.25
		_flotsam.set_instance_transform(index, Transform3D(Basis(Vector3.UP, angle * 1.6 + float(index)) * Basis(Vector3.BACK, roll), Vector3(float(piece[0]) + cos(angle) * float(piece[2]), _water_y + 0.02, float(piece[1]) + sin(angle) * float(piece[3]))))
	_aim_searchlight()
	var pivot: Node3D = scenery.crane.load_pivot
	pivot.rotation = Vector3.ZERO if still else Vector3(sin(time * 0.62) * 0.035 + sin(time * 5.2) * 0.12 * _load_kick, time * 0.05, cos(time * 0.55) * 0.045 + cos(time * 4.6) * 0.10 * _load_kick)
	scenery.tide_bell.rotation.z = 0.0 if still else sin(_bell_ringing * 11.0) * 0.25 * _bell_ringing
	if still:
		for index in range(RATS.size()):
			_rat_offsets[index] = Vector2.ZERO
			_place_rat(index, 0.0)

## A hull at rest on the water, or leaning on the silt when the tide has left it aground.
func _float_pose(x: float, rest_y: float, z: float, yaw: float, phase: float, still: bool, liveliness := 1.0) -> Transform3D:
	var time: float = world.time
	var basis := Basis(Vector3.UP, yaw)
	var y := maxf(rest_y, _water_y)
	if _water_y <= rest_y:
		basis *= Basis(Vector3.BACK, 0.14)
	elif not still:
		y += sin(time * 1.3 + phase) * 0.04 * liveliness
		basis *= Basis(Vector3.BACK, sin(time * 0.9 + phase * 2.0) * 0.05 * liveliness) * Basis(Vector3.RIGHT, cos(time * 1.1 + phase) * 0.03 * liveliness)
	return Transform3D(basis, Vector3(x, y, z))

func _scatter_rats(delta: float) -> void:
	var player: Node3D = world.player
	if not is_instance_valid(player): return
	var time: float = world.time
	var spot: Vector3 = world.player_spot()
	var player_at := Vector2(spot.x, spot.z)
	for index in range(RATS.size()):
		var rat: Array = RATS[index]
		var home := Vector2(float(rat[0]), float(rat[2]))
		var offset := _rat_offsets[index]
		var away := home + offset - player_at
		var alarmed := away.length_squared() < RAT_ALARM_DISTANCE * RAT_ALARM_DISTANCE
		# A rat cornered at the edge of its patch slips along it.
		var escape := away.normalized()
		var target := (escape + escape.orthogonal() * (0.7 if index % 2 == 0 else -0.7)) * RAT_FLIGHT if alarmed else Vector2(sin(time * 0.5 + 2.1 * float(index)), cos(time * 0.37 + float(index))) * 0.3
		var patch := RAT_PATCHES[int(rat[3])]
		_rat_offsets[index] = (home + offset.move_toward(target, (3.8 if alarmed else 0.35) * delta)).clamp(patch.position, patch.end) - home
		_place_rat(index, sin(time * 16.0 + float(index)) * 0.12 if alarmed else 0.0)

func _place_rat(index: int, wobble: float) -> void:
	var rat: Array = RATS[index]
	var offset := _rat_offsets[index]
	var surface: float = scenery.sandbar_bank.position.y if int(rat[3]) == SANDBAR_PATCH else float(rat[1])
	# A rat the tide has reached is simply gone until the water drops again.
	var size := 0.0 if _water_y > surface + 0.02 else 1.0
	_rats.set_instance_transform(index, Transform3D(Basis(Vector3.UP, 0.9 * float(index) + offset.x * 2.0 + wobble).scaled(Vector3.ONE * size), Vector3(float(rat[0]) + offset.x, surface, float(rat[2]) + offset.y)))
