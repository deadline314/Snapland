extends RefCounted
## Everything in the Yoyo Hotel that still runs: the staff machines on their rounds
## (some turn aside to check whoever walks up), the porter's overhead rail, the
## machine that breathes for the last room, the washing drums, the ward screens that
## stir as someone passes, and the six things to poke at. Nothing here is saved; the
## reduced-motion pose is one still frame.

const Scenery := preload("res://game/world/hotel_scenery.gd")
const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
## A curious machine comes over to the walker inside this range.
const REACH := 3.4
## body, path ("hover", "line" or "orbit"), centre, sway (x, z), cycles a second, curious.
const STAFF := [
	{"name": "Clerk", "body": "clerk", "path": "hover", "at": Vector3(-13.0, 0, -11.15), "sway": Vector2(0.75, 0.0), "speed": 0.05, "curious": false},
	{"name": "WardNurse", "body": "nurse", "path": "line", "at": Vector3(-1.6, 0, -7.2), "sway": Vector2(0.25, 3.2), "speed": 0.045, "curious": true},
	{"name": "Porter", "body": "porter", "path": "orbit", "at": Vector3(5.9, 0, -8.0), "sway": Vector2(1.7, 0.5), "speed": 0.05, "curious": false},
	{"name": "NightNurse", "body": "nurse", "path": "line", "at": Vector3(12.6, 0, -7.7), "sway": Vector2(0.9, 0.35), "speed": 0.05, "curious": false},
	{"name": "Greeter", "body": "nurse", "path": "line", "at": Vector3(0.0, 0, 2.05), "sway": Vector2(13.5, 0.3), "speed": 0.022, "curious": true},
	{"name": "LooseStand", "body": "stand", "path": "line", "at": Vector3(12.8, 0, 5.5), "sway": Vector2(2.2, 0.35), "speed": 0.03, "curious": true},
]
const CASES := 9
const BAGS := 3
const RAIL_SPEED := 0.012
const SHEET_SIZE := Vector2(1.34, 1.9)
const LINES := {
	"pod": ["裡面的人敲了三下回你。", "玻璃裡面那一側有十個指印。", "門上寫著：欠費中，暫不叫醒。", "你敲第二次，裡面的手放下來了。"],
	"meter": ["你續了十五分鐘，不過這不是你的艙。", "投幣口卡著一顆鈕扣。", "餘額用完之前會響三聲。已經響過了。"],
	"lock": ["掌紋板亮了。這扇門本來就是開的。", "紀錄上寫你進來過六次。", "上一次登入是 00:20。"],
	"shoes": ["鞋子有 41 雙，房客有 63 位。", "有一雙鞋還是溫的。", "最小的一雙是 15 號，沒有人來領。"],
	"washer": ["床單洗到第三次了，水還是灰的。", "有一件衣服的領口繡著 907。", "投一枚硬幣洗一張，烘乾要另外算。"],
	"vending": ["粥賣完了，止痛藥還有四包。", "紙杯掉下來了，可是水沒有來。", "找錢的時候掉出一顆牙齒，不是你的。"],
}

var world: Node3D
var scenery: Scenery
var staff: Array[Dictionary] = []
var bell: MeshInstance3D
var sheet: MeshInstance3D
var bellows: MeshInstance3D
var drums: Array[MeshInstance3D] = []
var _cases: MultiMesh
var _bags: MultiMesh
var _meter: MeshInstance3D
var _palm: MeshInstance3D
var _door: MeshInstance3D
var _cup: MeshInstance3D
var _ring := 0.0
var _spin := 0.0
var _dream := 0.0
var _rustle := 0.0
var _turn := 0.0
var _wash := 0.0
var _breath := 0.0
var _page_strength := -1.0
var _posed_still := false
## Seconds-scaled answers of the curios, 1 fading to 0.
var _poked := {"pod": 0.0, "meter": 0.0, "lock": 0.0, "shoes": 0.0, "washer": 0.0, "vending": 0.0}
var _said := {}


func _init(owner: Node3D, hotel_scenery: Scenery) -> void:
	world = owner
	scenery = hotel_scenery


func build() -> void:
	for spec: Dictionary in STAFF: _hire(spec)
	bell = _part(_bell_mesh(), world.DESK + Vector3(0.95, 1.15, 0.2), "HotelDeskBell")
	sheet = world._mesh(_sheet_mesh(), world.BED + Vector3(0, 0.58, 0.44), scenery.kit.cloth_material("hotel-sheet", 0.012), false)
	sheet.name = "HotelBreathingSheet"
	bellows = _part(_bellows_mesh(), Scenery.BELLOWS, "HotelBellows")
	for index in Scenery.DRUMS.size():
		drums.append(_part(_drum_mesh(), Scenery.DRUMS[index] + Vector3(0, 0, 0.02), "HotelWasherDrum%d" % index))
	_cases = _flock(Scenery.suitcase_mesh(), CASES, "HotelRailCases")
	_bags = _flock(_bag_mesh(), BAGS, "HotelRailBags")
	_meter = _light(Vector3(0.44, 0.10, 0.02), Scenery.METER + Vector3(0, 0.13, 0.15), "HotelMeterBar")
	_palm = _light(Vector3(0.24, 0.30, 0.02), Scenery.LOCK + Vector3(0, 0.02, 0.07), "HotelPalmLock")
	var door := Kit.Sculpt.new()
	door.box(Vector3(0.19, 0, 0), Vector3(0.38, 0.41, 0.025), Scenery.ENAMEL)
	door.box(Vector3(0.32, 0, 0.02), Vector3(0.04, 0.07, 0.03), Scenery.IRON)
	door.box(Vector3(0.12, 0.12, 0.015), Vector3(0.13, 0.05, 0.01), Scenery.PAPER)
	_door = _part(door.mesh(), Scenery.SHOE_DOOR, "HotelShoeDoor")
	var cup := Kit.Sculpt.new()
	cup.tube(Vector3.ZERO, 0.045, 0.06, 0.14, Scenery.PAPER, 8)
	_cup = _part(cup.mesh(), _cup_home(), "HotelPaperCup")
	hold_still()


## Reduced motion: pose once, then change only what a curio changes.
func hold_still() -> void:
	if not _posed_still:
		_ring = 0.0
		_spin = 0.0
		_dream = 0.0
		_rustle = 0.0
		_set_page_strength(0.03)
		for one: Dictionary in staff:
			one.at = _path(one.spec, 0.0)
			one.checking = false
		for kind: String in _poked: _poked[kind] = 0.0
		_pose(0.0, true)
		_posed_still = true


func animate(delta: float) -> void:
	_posed_still = false
	var time: float = world.time
	var walker: Vector3 = world.player_spot() if is_instance_valid(world.player) else Vector3.INF
	_ring = move_toward(_ring, 0.0, delta / 1.6)
	_spin = move_toward(_spin, 0.0, delta / 3.0)
	_dream = move_toward(_dream, 0.0, delta / 5.0)
	_rustle = move_toward(_rustle, 0.0, delta / 1.6)
	for kind: String in _poked: _poked[kind] = move_toward(_poked[kind], 0.0, delta / 2.6)
	_turn = fposmod(_turn + delta * (RAIL_SPEED + _spin * 0.09), 1.0)
	_wash += delta * (2.4 + 9.0 * float(_poked.washer))
	_breath += delta * (1.35 + 1.6 * _dream)
	var follow := 1.0 - exp(-delta * 1.8)
	for index in staff.size():
		var one: Dictionary = staff[index]
		var spec: Dictionary = one.spec
		var wanted := _path(spec, time)
		var near := walker.is_finite() and bool(spec.curious) and Vector2(wanted.x - walker.x, wanted.z - walker.z).length() < REACH
		if near:
			# It pulls up at arm's length and looks for a wristband.
			var side := signf(wanted.x - walker.x) if not is_zero_approx(wanted.x - walker.x) else 1.0
			wanted = Vector3(walker.x + side * 1.15, wanted.y, walker.z - 0.35)
		one.at = (one.at as Vector3).lerp(wanted, follow)
		one.checking = near or (index == 0 and _ring > 0.05)
		one.reach = move_toward(float(one.reach), 1.0 if one.checking else 0.0, delta * 2.6)
	_set_page_strength(0.03 + 0.1 * maxf(_page_closeness(walker), _rustle))
	_pose(time, false)


# --- What the walker sets off ----------------------------------------------------------

func ring_bell() -> void:
	_ring = 1.0


func rustle_pages() -> void:
	_rustle = 1.0


func spin_luggage() -> void:
	_spin = 1.0


func fluff_dream() -> void:
	_dream = 1.0


func knock_pod() -> String:
	return _poke("pod")


func feed_meter() -> String:
	return _poke("meter")


func press_lock() -> String:
	return _poke("lock")


func open_locker() -> String:
	return _poke("shoes")


func start_washer() -> String:
	return _poke("washer")


func press_vending() -> String:
	return _poke("vending")


func _poke(kind: String) -> String:
	_poked[kind] = 1.0
	var turn := int(_said.get(kind, 0))
	_said[kind] = turn + 1
	return LINES[kind][turn % LINES[kind].size()]


func staff_position(index: int) -> Vector3:
	return (staff[index].root as Node3D).position + (staff[index].body as Node3D).position


func is_checking(index: int) -> bool:
	return bool(staff[index].checking)


func page_strength() -> float:
	return _page_strength


## Where a machine's own round puts it at `time`, in district metres.
static func _path(spec: Dictionary, time: float) -> Vector3:
	var at: Vector3 = spec.at
	var sway: Vector2 = spec.sway
	var cycle := time * float(spec.speed) * TAU + float(String(spec.name).length())
	match String(spec.path):
		"orbit": return at + Vector3(cos(cycle) * sway.x, 0, sin(cycle) * sway.y)
		"line": return at + Vector3(sin(cycle) * sway.x, 0, sin(cycle * 0.63 + 1.1) * sway.y)
	return at + Vector3(sin(cycle) * sway.x, 0, cos(cycle * 1.3) * sway.y)


## How close the walker is to the ward screens, 0..1, inside the corridor.
func _page_closeness(walker: Vector3) -> float:
	if not walker.is_finite() or walker.z < Scenery.PAGE_FROM or walker.z > Scenery.PAGE_TO + 1.0: return 0.0
	var gap := INF
	for x: float in Scenery.PAGE_WALLS: gap = minf(gap, absf(walker.x - x))
	return 1.0 - smoothstep(0.6, 2.6, gap)


func _set_page_strength(value: float) -> void:
	if is_equal_approx(value, _page_strength): return
	_page_strength = value
	scenery.pages.set_shader_parameter("strength", value)


func _pose(time: float, still: bool) -> void:
	for index in staff.size():
		var one: Dictionary = staff[index]
		var at: Vector3 = one.at
		var root: Node3D = one.root
		var before := root.position
		root.position = Vector3(at.x, world.ground_surface_y(at), at.z)
		var body: Node3D = one.body
		# Machines turn the way they travel, a little at a time, and face the lens at rest.
		var move := Vector2(root.position.x - before.x, root.position.z - before.z)
		var heading := 0.0
		if not still and not bool(one.checking) and move.length() > 0.0005: heading = clampf(atan2(move.x, 0.6 * move.length() + maxf(move.y, 0.0)), -0.9, 0.9)
		body.rotation.y = 0.0 if still else lerp_angle(body.rotation.y, heading, 0.06)
		body.position.y = (0.55 * smoothstep(0.0, 0.5, _ring) if index == 0 else 0.0) + (0.0 if still else 0.006 * sin(time * 17.0 + float(index)))
		(one.arm as Node3D).rotation = Vector3(-0.25 - 1.25 * float(one.reach), 0, 0)
	bell.rotation = Vector3(0, 0, 0.0 if still else sin(time * 32.0) * 0.32 * _ring)
	# The bellows fall quickly and climb slowly; the sheet is half a beat behind.
	var pump := 0.5 if still else pow(0.5 + 0.5 * sin(_breath), 1.6)
	bellows.scale = Vector3(1, 0.42 + 0.58 * pump, 1)
	sheet.scale = Vector3(1, 0.82 + (0.25 + 0.30 * _dream) * (0.5 if still else 0.5 + 0.5 * sin(_breath - 0.9)), 1)
	for index in drums.size(): drums[index].rotation.z = 0.4 * float(index) if still else -_wash * (1.0 if index == 0 else 0.0) + 0.05 * sin(time * 2.0) * float(index)
	for index in CASES + BAGS:
		var along := fposmod(_turn + float(index) / float(CASES + BAGS), 1.0)
		var spot := Scenery.track_point(along)
		var ahead := Scenery.track_point(along + 0.01) - spot
		var swing := 0.0 if still else sin(time * 1.6 + float(index) * 1.3) * (0.05 + 0.14 * _spin)
		var turn := Basis(Vector3.UP, atan2(ahead.x, ahead.z) + PI * 0.5) * Basis(Vector3.BACK, swing)
		# Every fourth hook carries something longer than a suitcase.
		if index % 4 == 3: _bags.set_instance_transform(index / 4, Transform3D(turn, spot))
		else: _cases.set_instance_transform(index - index / 4, Transform3D(turn, spot + turn * Vector3(0, -0.42, 0)))
	_pose_curios(time, still)


func _pose_curios(time: float, still: bool) -> void:
	scenery.pods.set_shader_parameter("knock", 0.0 if still else smoothstep(0.0, 0.35, float(_poked.pod)))
	var hour := 0.18 + 0.82 * float(_poked.meter)
	_meter.scale.x = hour
	_meter.position.x = Scenery.METER.x - 0.22 * (1.0 - hour)
	var press := float(_poked.lock)
	_palm.scale = Vector3.ONE * (1.0 + (0.0 if still else 0.22 * press * absf(sin(time * 9.0))))
	_door.rotation.y = -1.5 * smoothstep(0.0, 0.3, float(_poked.shoes))
	var drop := float(_poked.vending)
	_cup.visible = drop > 0.0
	_cup.position = _cup_home() - Vector3(0, 0.62 * minf(1.0, (1.0 - drop) * 5.0), 0)


func _cup_home() -> Vector3:
	return Scenery.VENDING + Vector3(-0.1, 0.98, 0.42)


# --- Machines and parts -------------------------------------------------------------------

func _hire(spec: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "HotelStaff_" + String(spec.name)
	world.add_child(root)
	var shell := Kit.Sculpt.new()
	var lamps := Kit.Sculpt.new()
	var arm := Kit.Sculpt.new()
	var shoulder := Vector3(0.27, 1.12, 0.05)
	match String(spec.body):
		"nurse": _nurse(shell, lamps, arm)
		"clerk":
			_clerk(shell, lamps, arm)
			shoulder = Vector3(0.30, 1.30, 0.08)
		"porter":
			_porter(shell, lamps, arm)
			shoulder = Vector3(0.0, 1.20, 0.30)
		"stand":
			lamps.box(Vector3(0, 1.10, 0.095), Vector3(0.09, 0.05, 0.01), Scenery.ACCENT)
			lamps.box(Vector3(0.17, 1.50, 0.0), Vector3(0.14, 0.12, 0.055), Scenery.LIQUID.darkened(0.3))
			arm.box(Vector3(0, -0.12, 0.02), Vector3(0.012, 0.26, 0.012), Scenery.LIQUID)
			shoulder = Vector3(0.17, 0.92, 0.0)
	var paint: Material = world._vertex_color_material("scenery-detail")
	var body: MeshInstance3D = world._mesh(Scenery.drip_mesh() if spec.body == "stand" else shell.mesh(), Vector3.ZERO, paint, false)
	body.name = "Body"
	body.reparent(root, false)
	var glow := MeshInstance3D.new()
	glow.name = "Lamps"
	glow.mesh = lamps.mesh()
	glow.material_override = Cold.neon_material(world)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(glow)
	var limb := MeshInstance3D.new()
	limb.name = "Arm"
	limb.mesh = arm.mesh()
	limb.material_override = paint
	limb.position = shoulder
	body.add_child(limb)
	world.mesh_count += 2
	staff.append({"spec": spec, "root": root, "body": body, "arm": limb, "at": _path(spec, 0.0), "checking": false, "reach": 0.0})


## A ward unit: skirt, enamel column, one screen where a face was not worth the money.
static func _nurse(s: Kit.Sculpt, lamps: Kit.Sculpt, arm: Kit.Sculpt) -> void:
	s.tube(Vector3(0, 0.12, 0), 0.34, 0.31, 0.18, Scenery.RUBBER, 12)
	s.tube(Vector3(0, 0.62, 0), 0.31, 0.20, 0.82, Color("#bcc8c0"), 12)
	s.tube(Vector3(0, 0.27, 0), 0.325, 0.315, 0.07, Scenery.PAINT_LOW, 12)
	s.box(Vector3(0, 0.72, 0.235), Vector3(0.20, 0.26, 0.04), Scenery.ENAMEL.darkened(0.15))
	s.tube(Vector3(0, 1.10, 0), 0.23, 0.25, 0.16, Color("#c9d3cc"), 12)
	s.tube(Vector3(0, 1.24, 0), 0.05, 0.05, 0.14, Scenery.IRON, 7)
	s.box(Vector3(0, 1.45, 0), Vector3(0.42, 0.30, 0.26), Color("#c9d3cc"))
	s.box(Vector3(0, 1.45, 0.135), Vector3(0.36, 0.23, 0.02), Color("#0d1413"))
	# The cap is part of the casting.
	s.box(Vector3(0, 1.63, -0.01), Vector3(0.30, 0.09, 0.18), Color("#dfe6df"))
	s.box(Vector3(-0.31, 0.92, 0.02), Vector3(0.08, 0.50, 0.10), Color("#aebab2"))
	s.box(Vector3(0.05, 0.40, 0.30), Vector3(0.05, 0.20, 0.01), Color("#6e3a22"))
	lamps.box(Vector3(0, 1.46, 0.15), Vector3(0.26, 0.030, 0.01), Scenery.ACCENT)
	lamps.box(Vector3(-0.07, 1.46, 0.15), Vector3(0.035, 0.10, 0.012), Scenery.ACCENT)
	lamps.box(Vector3(0.05, 0.78, 0.26), Vector3(0.06, 0.03, 0.01), Scenery.ACCENT)
	arm.box(Vector3(0, -0.24, 0), Vector3(0.08, 0.48, 0.09), Color("#aebab2"))
	arm.box(Vector3(0, -0.52, 0.02), Vector3(0.11, 0.12, 0.14), Scenery.IRON)
	arm.tube(Vector3(0, -0.66, 0.02), 0.006, 0.02, 0.18, Scenery.STEEL.lightened(0.3), 6)


## The desk unit rides a post behind the bars; the bell sends it up.
static func _clerk(s: Kit.Sculpt, lamps: Kit.Sculpt, arm: Kit.Sculpt) -> void:
	s.box(Vector3(0, 0.06, 0), Vector3(0.6, 0.12, 0.44), Scenery.IRON)
	s.tube(Vector3(0, 0.50, 0), 0.07, 0.06, 0.95, Scenery.STEEL, 8)
	s.box(Vector3(0, 1.18, 0), Vector3(0.54, 0.46, 0.30), Scenery.PAINT_LOW)
	s.box(Vector3(0, 1.20, 0.16), Vector3(0.10, 0.34, 0.02), Scenery.IRON)
	s.tube(Vector3(0, 1.46, 0), 0.05, 0.05, 0.12, Scenery.IRON, 7)
	s.box(Vector3(0, 1.68, 0), Vector3(0.50, 0.34, 0.28), Color("#b8c3bb"))
	s.box(Vector3(0, 1.68, 0.145), Vector3(0.43, 0.27, 0.02), Color("#0d1413"))
	s.box(Vector3(0, 1.87, 0), Vector3(0.40, 0.07, 0.30), Scenery.IRON)
	s.box(Vector3(-0.32, 1.06, 0.06), Vector3(0.09, 0.42, 0.10), Scenery.STEEL)
	for eye: float in [-0.10, 0.10]: lamps.box(Vector3(eye, 1.70, 0.16), Vector3(0.05, 0.10, 0.01), Scenery.ACCENT)
	lamps.box(Vector3(0, 1.59, 0.16), Vector3(0.22, 0.025, 0.01), Scenery.ACCENT)
	arm.box(Vector3(0, -0.20, 0), Vector3(0.09, 0.42, 0.10), Scenery.STEEL)
	arm.box(Vector3(0, -0.44, 0.03), Vector3(0.16, 0.10, 0.16), Scenery.IRON)


## A tracked cart with a boom. It does not tell luggage from guests.
static func _porter(s: Kit.Sculpt, lamps: Kit.Sculpt, arm: Kit.Sculpt) -> void:
	for side: float in [-0.36, 0.36]:
		s.box(Vector3(side, 0.14, 0), Vector3(0.18, 0.26, 0.86), Scenery.RUBBER)
		for wheel: float in [-0.28, 0.0, 0.28]: s.tube(Vector3(side * 1.27, 0.14, wheel), 0.09, 0.09, 0.02, Scenery.STEEL, 9, Basis(Vector3.BACK, PI * 0.5))
	s.box(Vector3(0, 0.36, 0), Vector3(0.80, 0.20, 0.84), Color("#8a7a3c"))
	for stripe in 4: s.box(Vector3(-0.3 + 0.2 * float(stripe), 0.36, 0.425), Vector3(0.09, 0.19, 0.01), Scenery.IRON)
	s.box(Vector3(0, 0.74, -0.24), Vector3(0.44, 0.58, 0.34), Scenery.ENAMEL)
	s.box(Vector3(0, 1.10, -0.06), Vector3(0.34, 0.20, 0.42), Scenery.IRON)
	# Tonight's load, belted at three points.
	s.ball(Vector3(0, 0.52, 0.16), 0.25, Color("#46514d"), Color("#515d58"), 9, 5, 0.8)
	s.box(Vector3(0, 0.54, 0.16), Vector3(1.05, 0.22, 0.30), Color("#46514d"))
	for belt: float in [-0.34, 0.0, 0.34]: s.box(Vector3(belt, 0.55, 0.16), Vector3(0.05, 0.24, 0.32), Scenery.PAPER.darkened(0.25))
	lamps.box(Vector3(0, 1.12, 0.155), Vector3(0.24, 0.05, 0.01), Scenery.ACCENT)
	arm.box(Vector3(0, -0.12, 0.10), Vector3(0.09, 0.09, 0.44), Scenery.STEEL)
	for finger: float in [-0.10, 0.10]: arm.box(Vector3(finger, -0.24, 0.30), Vector3(0.04, 0.26, 0.05), Scenery.IRON)


func _part(mesh: Mesh, at: Vector3, label: String) -> MeshInstance3D:
	var made: MeshInstance3D = world._mesh(mesh, at, world._vertex_color_material("scenery-detail"), false)
	made.name = label
	return made


func _light(size: Vector3, at: Vector3, label: String) -> MeshInstance3D:
	var s := Kit.Sculpt.new()
	if label == "HotelPalmLock":
		# A palm and five fingers, the wrong size for most guests.
		s.box(Vector3(0, -0.05, 0), Vector3(size.x * 0.62, size.y * 0.46, size.z), Scenery.ACCENT)
		for finger in 4: s.box(Vector3(-0.066 + 0.044 * float(finger), 0.085 - 0.012 * absf(float(finger) - 1.4), 0), Vector3(0.028, 0.12, size.z), Scenery.ACCENT)
		s.box(Vector3(0.105, -0.02, 0), Vector3(0.028, 0.10, size.z), Scenery.ACCENT, Basis(Vector3.BACK, -0.6))
	else:
		s.box(Vector3.ZERO, size, Scenery.ACCENT)
	var made: MeshInstance3D = world._mesh(s.mesh(), at, Cold.neon_material(world), false)
	made.name = label
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


func _flock(mesh: Mesh, count: int, label: String) -> MultiMesh:
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	for index in count:
		transforms.append(Transform3D(Basis.IDENTITY, Scenery.track_point(float(index) / float(count))))
		tints.append(Scenery.CASES[index % Scenery.CASES.size()].srgb_to_linear())
	var made: MultiMeshInstance3D = world._multi_mesh(mesh, Vector3.ZERO, transforms, tints, world._vertex_color_material("scenery-detail"))
	made.name = label
	made.multimesh.custom_aabb = AABB(Vector3(Scenery.TRACK.position.x - 1.0, 1.0, Scenery.TRACK.position.y - 1.0), Vector3(Scenery.TRACK.size.x + 2.0, 3.0, Scenery.TRACK.size.y + 2.0))
	return made.multimesh


static func _bell_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	s.tube(Vector3(0, 0.02, 0), 0.16, 0.16, 0.04, Scenery.IRON, 12)
	s.ball(Vector3(0, 0.04, 0), 0.13, Scenery.STEEL, Scenery.STEEL.lightened(0.15), 10, 4, 0.85, true)
	s.tube(Vector3(0, 0.17, 0), 0.025, 0.02, 0.05, Scenery.IRON, 6)
	s.ball(Vector3(0, 0.21, 0), 0.03, Scenery.STEEL.lightened(0.3), Color.TRANSPARENT, 6, 3)
	return s.mesh()


## Folds of rubber on a base plate; it scales from its foot.
static func _bellows_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	for fold in 7:
		var y := 0.05 + 0.10 * float(fold)
		s.tube(Vector3(0, y, 0), 0.20, 0.27, 0.05, Color("#2b3734"), 14)
		s.tube(Vector3(0, y + 0.05, 0), 0.27, 0.20, 0.05, Color("#374541"), 14)
	s.tube(Vector3(0, 0.77, 0), 0.24, 0.24, 0.05, Scenery.STEEL, 14)
	return s.mesh()


static func _drum_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	var face := Basis(Vector3.RIGHT, PI * 0.5)
	s.tube(Vector3(0, 0, 0.022), 0.29, 0.29, 0.02, Color("#141c1a"), 18, face)
	# Grey washing, thrown to one side, so the turn can be seen.
	for lump: Array in [[-0.10, -0.12, 0.13, 0], [0.07, -0.15, 0.11, 1], [0.15, -0.02, 0.09, 0], [-0.17, 0.03, 0.08, 1]]:
		s.ball(Vector3(float(lump[0]), float(lump[1]), 0.03), float(lump[2]), Scenery.SHEET.darkened(0.1 * float(lump[3])), Color.TRANSPARENT, 8, 4, 0.9)
	for fin in 3:
		var turn := Basis(Vector3.BACK, TAU * float(fin) / 3.0)
		s.box(turn * Vector3(0, 0.24, 0.05), Vector3(0.05, 0.09, 0.05), Scenery.STEEL, turn)
	return s.mesh()


## A garment bag as long as a person, hung from two hooks.
static func _bag_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	var cloth := Color("#8f9b95")
	s.box(Vector3(0, -0.07, 0), Vector3(0.05, 0.16, 0.05), Color("#6a746f"))
	s.ball(Vector3(0, -0.32, 0), 0.17, cloth, Color.TRANSPARENT, 9, 5, 1.1)
	s.ball(Vector3(0, -0.62, 0), 0.26, cloth, cloth.darkened(0.08), 9, 5, 1.1)
	s.tube(Vector3(0, -1.10, 0), 0.15, 0.25, 0.86, cloth.darkened(0.06), 9)
	s.tube(Vector3(0, -1.60, 0), 0.10, 0.15, 0.20, cloth.darkened(0.14), 9)
	for belt: float in [-0.66, -1.12]: s.tube(Vector3(0, belt, 0), 0.27 if belt > -1.0 else 0.215, 0.27 if belt > -1.0 else 0.215, 0.05, Color("#4a524e"), 9)
	s.box(Vector3(0.0, -0.86, 0.25), Vector3(0.14, 0.10, 0.01), Color("#f2f0e2"))
	return s.mesh()


## The guest's sheet; its origin is the mattress, so breath lifts the middle.
static func _sheet_mesh() -> ArrayMesh:
	return Scenery.draped_mesh(SHEET_SIZE, 0.15, Scenery.SHEET.lightened(0.06), _lying)


static func _lying(across: float, along: float) -> float:
	var chest := 0.34 * exp(-pow((along - 0.14) / 0.20, 2.0)) * exp(-pow(across / 0.42, 2.0))
	var hips := 0.26 * exp(-pow((along - 0.46) / 0.18, 2.0)) * exp(-pow(across / 0.38, 2.0))
	var legs := 0.18 * exp(-pow((along - 0.78) / 0.22, 2.0)) * exp(-pow((absf(across) - 0.17) / 0.15, 2.0))
	return 0.02 + chest + hips + legs - 0.10 * smoothstep(0.82, 1.0, absf(across))
