extends RefCounted
## Everything in the greenhouse that moves on its own or because of the player: lab
## toads that leap off their dishes when someone walks up, the paddle wheel, the
## intake and roof fans, the bud that opens when it is watched, dripping sap, and the
## six things to poke at. Wind, water and the strands' pulse move in shaders.
## Nothing here is saved or scored, and the reduced-motion pose is one still frame.

const Kit := preload("res://game/world/scenery_kit.gd")
const Props := preload("res://game/world/garden_props.gd")
const Scenery := preload("res://game/world/garden_scenery.gd")
## Toads: home x, z and the offset (x, z) of the leap into open culture. The first
## two sit beside the catwalk stop; the rest are out of its reach.
const FROGS := [
	[-9.55, 0.4, 0.2, -1.0], [-5.2, -0.4, 0.2, -1.1], [-9.5, -3.4, -0.9, 0.5],
	[-5.05, 2.9, 0.2, -1.0], [-9.7, 2.9, -0.9, -0.6], [-5.1, -3.3, 0.2, 1.1],
]
const FROG_ALARM := 2.6
const FROG_CALM := 4.2
const LEAP_SECONDS := 0.5
const AWAY_SECONDS := 3.5
const RISE_SECONDS := 0.6
enum Frog { SITTING, LEAPING, AWAY, RISING }
## Drips: where they let go and the height they land at.
const DRIPS := [
	[Vector3(-1.55, 3.0, -2.65), 0.36], [Vector3(1.75, 3.1, -2.95), 0.36], [Vector3(-0.75, 2.95, -1.95), 0.36],
	[Vector3(-4.0, 1.95, -10.7), 0.21], [Vector3(-1.7, 2.45, -10.8), 0.21], [Vector3(-5.2, 2.5, -11.0), 0.21],
]
const PETALS := 6
const BUD_NOTICE := 3.4
const LINES := {
	"tank": ["裡面有東西敲了兩下回你。", "有十一道抓痕，都在玻璃裡面那一側。", "水位比昨天低四公分，可是地上是乾的。", "你敲到第三次，它轉過來了。"],
	"pots": ["總共有 312 盆，會發光的有 288 盆。", "第 88 盆只有土，土是濕的。", "今天已經有人澆過了。旁邊有七個澆水壺。", "你數到 312，後面又多了一盆。"],
	"filter": ["第 39 格只夾著一張借條，上面寫阿苔。", "第 38 顆有三百克重。新的只有八十克。", "背面印著：一人一顆，限用三十日。"],
	"valve": ["藻池亮了九秒，又暗下去了。", "流量計倒退了一格。", "養分只剩四天。訂貨單都沒有人簽。"],
	"drip": ["一分鐘滴二十滴，是給花苞喝的。", "袋子的標籤上寫著：907 室退回。", "你捏一下，花苞就縮一下。"],
	"gauge": ["上面寫著：供氧上限 892 人。", "指針跳到 893，又退回來了。", "紀錄紙印到 00:20 就停了。"],
}

var world: Node3D
var scenery: Scenery
var vane: MeshInstance3D
var paddle: MeshInstance3D
var fan: MeshInstance3D
var _frogs: MultiMesh
var _frog_state := PackedInt32Array()
var _frog_clock := PackedFloat32Array()
var _drips: MultiMesh
var _splashes := PackedVector4Array()
var _next_splash := 0
var _splashing := false
var _petals: MultiMesh
var _bud_open := -1.0
var _bags: MeshInstance3D
var _needle: MeshInstance3D
var _slip: MeshInstance3D
var _turns := {}
## Seconds left of each curio's answer.
var _knock := 0.0
var _count := 0.0
var _feed := 0.0
var _squeeze := 0.0
var _jolt := 0.0
var _reach := 0.0
var _posed_still := false


func _init(owner: Node3D, garden_scenery: Scenery) -> void:
	world = owner
	scenery = garden_scenery


func build() -> void:
	vane = _part(Props.turbine_mesh(), Scenery.RIDGE_END + Vector3(0, 0.28, 0), "GardenRoofTurbine")
	scenery.vane = vane
	paddle = _part(Props.paddle_mesh(0.92, 2.0), Scenery.PADDLE, "GardenPaddle")
	fan = _part(Props.fan_mesh(1.2), Scenery.FAN + Vector3(0, 0, 0.1), "GardenIntakeFan")
	_frogs = _flock(Props.toad_mesh(), FROGS.size(), scenery.plant("toads", 0.0), "GardenFrogs")
	_frog_state.resize(FROGS.size())
	_frog_clock.resize(FROGS.size())
	for index in FROGS.size():
		scenery.dishes.add(frog_home(index) - Vector3(0, 0.05, 0), Vector3(1.3, 1.0, 1.3), Basis(Vector3.UP, 1.3 * float(index)))
	var drop := Kit.Sculpt.new()
	drop.tube(Vector3.ZERO, 0.035, 0.012, 0.14, Props.LIT_PALE, 5)
	_drips = _flock(drop.mesh(), DRIPS.size(), scenery.plant("drips", 0.0), "GardenDrips")
	_petals = _flock(Props.petal_mesh(), PETALS, scenery.plant("bud", 0.0, 0.0, 4.0), "GardenBud")
	var core := Kit.Sculpt.new()
	# What the bud closed round: a staff badge on its lanyard, lit from below.
	core.ball(Vector3(0, 0.62, 0), 0.30, Color("#7dffd0"), Color.TRANSPARENT, 9, 6, 1.5)
	core.box(Vector3(0.02, 0.98, 0.30), Vector3(0.20, 0.27, 0.02), Color("#d8ece0"), Basis(Vector3.BACK, 0.14))
	core.box(Vector3(0.015, 1.03, 0.315), Vector3(0.09, 0.09, 0.01), Color("#2a3a34"), Basis(Vector3.BACK, 0.14))
	var heart: MeshInstance3D = world._mesh(core.mesh(), Scenery.BUD, world._buds, false)
	heart.name = "GardenNightGlow"
	heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bags := Kit.Sculpt.new()
	for bag in 2:
		var x := -0.2 + 0.4 * float(bag)
		bags.box(Vector3(x, -0.18, 0), Vector3(0.22, 0.32, 0.07), Color(0.24, 0.72, 0.53, 0.9))
		bags.box(Vector3(x, -0.13, 0.04), Vector3(0.12, 0.08, 0.005), Props.PAPER)
		bags.box(Vector3(x, -0.55, 0), Vector3(0.018, 0.45, 0.018), Props.LIT)
	_bags = world._mesh(bags.mesh(), scenery.bag_hook, scenery.plant("bags", 0.0), false)
	_bags.name = "GardenDripBags"
	var needle := Kit.Sculpt.new()
	needle.box(Vector3(0, 0.11, 0), Vector3(0.028, 0.30, 0.012), Color("#8a2f24"))
	needle.tube(Vector3.ZERO, 0.04, 0.04, 0.03, Props.IRON, 7, Basis(Vector3.RIGHT, PI * 0.5))
	_needle = _part(needle.mesh(), scenery.gauge_pivot + Vector3(0, 0, 0.045), "GardenOxygenNeedle")
	var slip := Kit.Sculpt.new()
	slip.box(Vector3.ZERO, Vector3(0.20, 0.27, 0.012), Props.PAPER)
	for row in 3: slip.box(Vector3(0, 0.07 - 0.06 * float(row), -0.01), Vector3(0.13, 0.016, 0.004), Props.RUBBER)
	_slip = _part(slip.mesh(), _slip_home(), "GardenFilterSlip")
	_splashes.resize(4)
	_splashes.fill(Vector4(0, 0, -1, 0))
	hold_still()


## Where a toad rests (world space).
func frog_home(index: int) -> Vector3:
	return Vector3(float(FROGS[index][0]), Scenery.WATER_Y + 0.07, float(FROGS[index][1]))


## True while the toad is sitting on its dish.
func frog_is_out(index: int) -> bool:
	return _frog_state[index] == Frog.SITTING


## How far the bud has opened, 0 closed to 1.
func bud_open() -> float:
	return maxf(0.0, _bud_open)


## Reduced motion: pose once, then change only what a curio changes.
func hold_still() -> void:
	if not _posed_still:
		_posed_still = true
		vane.rotation.y = 0.6
		paddle.rotation.x = 0.2
		fan.rotation.z = 0.3
		for index in FROGS.size():
			_frog_state[index] = Frog.SITTING
			_frog_clock[index] = 0.0
			_place_frog(index, frog_home(index), 1.0, 0.0)
		for index in DRIPS.size():
			_drips.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), DRIPS[index][0]))
		_splashes.fill(Vector4(0, 0, -1, 0))
		scenery.wetland_water.set_shader_parameter("splashes", _splashes)
		_splashing = false
		_pose_bud(0.35)
	_settle_curios()


func animate(delta: float) -> void:
	_posed_still = false
	var time: float = world.time
	vane.rotation.y = fposmod(time * 0.7 + sin(time * 0.31) * 0.8, TAU)
	# The wheel catches once a turn, on the bent blade.
	var turn := fposmod(time * 0.075, 1.0)
	paddle.rotation.x = TAU * (turn + 0.018 * sin(TAU * turn * 2.0))
	# The intake runs on whatever is left of the supply: it labours, then drops.
	fan.rotation.z = -(time * 1.5 + 0.7 * sin(time * 0.6))
	for index in DRIPS.size():
		var drip: Array = DRIPS[index]
		var from: Vector3 = drip[0]
		var fall := fposmod(time * (0.55 + 0.05 * float(index)) + 0.37 * float(index), 1.0)
		_drips.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(from.x, lerpf(from.y, float(drip[1]), fall * fall), from.z)))
	_update_frogs(delta)
	_update_bud(delta)
	_run_curios(delta)
	if _splashing:
		_splashing = false
		for index in _splashes.size():
			var ring := _splashes[index]
			if ring.z < 0.0: continue
			ring.z = ring.z + delta if ring.z < 1.6 else -1.0
			_splashes[index] = ring
			_splashing = _splashing or ring.z >= 0.0
		scenery.wetland_water.set_shader_parameter("splashes", _splashes)


# --- The bud ------------------------------------------------------------------------------

func _update_bud(delta: float) -> void:
	if not is_instance_valid(world.player): return
	var spot: Vector3 = world.player_spot()
	var far := Vector2(spot.x - Scenery.BUD.x, spot.z - Scenery.BUD.z).length()
	var target := clampf(1.0 - (far - 1.6) / (BUD_NOTICE - 1.6), 0.0, 1.0)
	# It breathes when nobody is near, and flinches when its drip is squeezed.
	target = maxf(target, 0.10 + 0.05 * sin(float(world.time) * 0.9)) * (1.0 - _squeeze)
	var next := move_toward(_bud_open, target, delta * (0.55 if _squeeze <= 0.0 else 3.0))
	if absf(next - _bud_open) > 0.0005: _pose_bud(next)


func _pose_bud(open: float) -> void:
	_bud_open = open
	for petal in PETALS:
		var around := Basis(Vector3.UP, TAU * float(petal) / float(PETALS) + 0.26)
		var lean := Basis(Vector3.RIGHT, -0.13 + (0.92 + 0.12 * float(petal % 2)) * open)
		var swell := 0.96 + 0.05 * float(petal % 2)
		_petals.set_instance_transform(petal, Transform3D(around * lean * Basis.from_scale(Vector3.ONE * swell), Scenery.BUD))


# --- Toads -----------------------------------------------------------------------------------

func _update_frogs(delta: float) -> void:
	var player: Node3D = world.player
	if not is_instance_valid(player): return
	var spot: Vector3 = world.player_spot()
	var walker := Vector2(spot.x, spot.z)
	for index in FROGS.size():
		var home := frog_home(index)
		var distance := walker.distance_to(Vector2(home.x, home.z))
		var dive := home + Vector3(float(FROGS[index][2]), 0, float(FROGS[index][3]))
		_frog_clock[index] += delta
		match _frog_state[index]:
			Frog.SITTING:
				if distance < FROG_ALARM:
					_frog_state[index] = Frog.LEAPING
					_frog_clock[index] = 0.0
				else:
					# A slow breath now and then shows it is alive.
					_place_frog(index, home, 1.0 + 0.06 * maxf(0.0, sin(world.time * 2.2 + 1.7 * float(index))), 0.0)
			Frog.LEAPING:
				var leap := minf(1.0, _frog_clock[index] / LEAP_SECONDS)
				_place_frog(index, home.lerp(dive, leap) + Vector3(0, sin(leap * PI) * 0.55, 0), 1.0, leap)
				if leap >= 1.0:
					_frog_state[index] = Frog.AWAY
					_frog_clock[index] = 0.0
					_place_frog(index, dive, 0.0, 1.0)
					_splash(dive)
			Frog.AWAY:
				if _frog_clock[index] > AWAY_SECONDS and distance > FROG_CALM:
					_frog_state[index] = Frog.RISING
					_frog_clock[index] = 0.0
			Frog.RISING:
				var rise := minf(1.0, _frog_clock[index] / RISE_SECONDS)
				_place_frog(index, home + Vector3(0, -0.12 * (1.0 - rise), 0), rise, 0.0)
				if rise >= 1.0: _frog_state[index] = Frog.SITTING


## Toads face the catwalk at rest and their leap while they jump.
func _place_frog(index: int, at: Vector3, size: float, leap: float) -> void:
	var home := frog_home(index)
	var boardwalk: Rect2 = world.BOARDWALK
	var facing := Vector2(boardwalk.get_center().x - home.x, 0.0)
	if leap > 0.0: facing = Vector2(float(FROGS[index][2]), float(FROGS[index][3]))
	var basis := Basis(Vector3.UP, atan2(facing.x, facing.y)) * Basis(Vector3.RIGHT, -sin(leap * PI) * 0.6)
	_frogs.set_instance_transform(index, Transform3D(basis.scaled(Vector3.ONE * maxf(size, 0.0001) * 1.7), at))


func _splash(at: Vector3) -> void:
	_splashes[_next_splash] = Vector4(at.x, at.z, 0.0, 0.0)
	var there: Vector3 = world.to_global(at)
	_splashes[_next_splash].x = there.x
	_splashes[_next_splash].y = there.z
	_next_splash = (_next_splash + 1) % _splashes.size()
	_splashing = true


# --- Curios ------------------------------------------------------------------------------------

func _say(kind: String) -> String:
	var turn := int(_turns.get(kind, 0))
	_turns[kind] = turn + 1
	return LINES[kind][turn % LINES[kind].size()]


## The knock rings the glass and runs out along every strand in the floor.
func knock_tank() -> String:
	_knock = 1.0
	return _say("tank")


## All the seedlings flare once, the way a room looks up.
func count_pots() -> String:
	_count = 1.0
	return _say("pots")


## The loan slip lifts off hook 39 and drops back.
func take_filter() -> String:
	_reach = 1.0
	return _say("filter")


## A dose of feed: the raceway burns for nine seconds.
func open_feed() -> String:
	_feed = 1.0
	return _say("valve")


func squeeze_bag() -> String:
	_squeeze = 1.0
	return _say("drip")


func tap_gauge() -> String:
	_jolt = 1.0
	return _say("gauge")


func _run_curios(delta: float) -> void:
	if _knock > 0.0: _set_knock(move_toward(_knock, 0.0, delta * 0.5))
	if _count > 0.0: _set_count(move_toward(_count, 0.0, delta * 0.45))
	if _feed > 0.0: _set_feed(move_toward(_feed, 0.0, delta / 9.0))
	if _squeeze > 0.0:
		_squeeze = move_toward(_squeeze, 0.0, delta * 0.7)
		_bags.scale = Vector3(1.0 + 0.12 * _squeeze, 1.0 - 0.10 * _squeeze, 1.0 - 0.4 * _squeeze)
		_bags.rotation.z = 0.10 * _squeeze * sin(float(world.time) * 9.0)
	if _reach > 0.0:
		_reach = move_toward(_reach, 0.0, delta * 0.55)
		var lift := sin(PI * _reach)
		_slip.position = _slip_home() + Vector3(0, 0.14 * lift, -0.30 * lift)
		_slip.rotation = Vector3(0.7 * lift, 0, 0.25 * sin(_reach * 9.0) * lift)
	_jolt = move_toward(_jolt, 0.0, delta * 0.6)
	var tremble := 0.012 * sin(float(world.time) * 7.0) + 0.02 * sin(float(world.time) * 1.3)
	_needle.rotation.z = -0.98 + tremble - 0.42 * _jolt * absf(sin(_jolt * 11.0))


## Curios still answer with reduced motion: the light changes, nothing travels.
func _settle_curios() -> void:
	if _knock > 0.0: _set_knock(move_toward(_knock, 0.0, 0.02))
	if _count > 0.0: _set_count(move_toward(_count, 0.0, 0.02))
	if _feed > 0.0: _set_feed(move_toward(_feed, 0.0, 0.002))
	if _squeeze > 0.0 or _reach > 0.0 or _jolt > 0.0 or _slip.position != _slip_home() or _needle.rotation.z != -0.98:
		_squeeze = 0.0
		_reach = 0.0
		_jolt = 0.0
		_bags.transform = Transform3D(Basis.IDENTITY, scenery.bag_hook)
		_slip.transform = Transform3D(Basis.IDENTITY, _slip_home())
		_needle.rotation.z = -0.98


func _set_knock(level: float) -> void:
	_knock = level
	scenery.tank_glass.set_shader_parameter("knock", level)
	for floor_material in scenery.floors: floor_material.set_shader_parameter("surge", level)


func _set_count(level: float) -> void:
	_count = level
	scenery.plant("seedlings", 0.35).set_shader_parameter("shed", level)


func _set_feed(level: float) -> void:
	_feed = level
	scenery.wetland_water.set_shader_parameter("surge", level)
	scenery.plant("dishes", 0.0).set_shader_parameter("shed", level)


# --- Helpers --------------------------------------------------------------------------------------

func _slip_home() -> Vector3:
	return Scenery.LOCKER + Vector3(-1.08 + 0.24 * 8.0, 1.62 - 1.2 - 0.02, -0.045)


func _part(mesh: Mesh, at: Vector3, label: String) -> MeshInstance3D:
	var made: MeshInstance3D = world._mesh(mesh, at, world._vertex_color_material("scenery-detail"), false)
	made.name = label
	return made


func _flock(mesh: Mesh, count: int, material: Material, label: String) -> MultiMesh:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for index in count:
		transforms.append(Transform3D.IDENTITY)
		colors.append(Color.WHITE)
	var instance: MultiMeshInstance3D = world._multi_mesh(mesh, Vector3.ZERO, transforms, colors, material)
	instance.name = label
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance.multimesh
