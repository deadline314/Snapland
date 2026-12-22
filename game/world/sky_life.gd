extends RefCounted
## Everything in the broken wheel park that moves: the jammed wheel rocking on
## its axle (a push makes it swing and jam again) with its cabins hanging level,
## the light of the top cabin on the deck and whoever stands in it, kites with
## filters on their lines, the sampling balloon, rags of smog blowing past, the
## boards of the cable bridge, the air plant's fan, the davit's basket, the puff
## that catches a step off a deck and the camera's flash. Built once; nothing
## here is saved, and the reduced-motion pose is one still frame.

const Scenery := preload("res://game/world/sky_scenery.gd")
const Props := preload("res://game/world/sky_props.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Kit := preload("res://game/world/scenery_kit.gd")
const GLOW_PAINT := preload("res://game/world/sky_glow_paint.gdshader")
const RAG := preload("res://game/world/sky_smog_rag.gdshader")
const WINDOW_LIGHT := preload("res://game/world/sky_window_light.gdshader")
## Cabins still on the wheel, by angle in degrees. The first is the highest: its
## light has been on for seven years.
const CABIN_ANGLES := [104.0, 134.0, 164.0, 194.0, 224.0, 254.0, 284.0, 314.0]
## Cabins still hanging from the fallen piece of rim, by angle in degrees.
const FALLEN_CABINS := [58.0, 117.0]
## The wind rocks the wheel by this much (radians); a push adds a swing.
const ROCK := 0.03
const PUSH_SWING := 0.17
const PUSH_SECONDS := 6.0
## Kites: how far downwind of its reel and how high each one flies.
const KITES := [[5.4, 5.6], [6.6, 6.8], [5.0, 4.8], [6.0, 6.2]]
const DRIFT_RAGS := 14
## Drifting rags travel this far downwind before they start again.
const DRIFT_SPAN := 58.0
## Banks of smog that stay put round the feet of the roofs: x, y, z, width, height.
const BANKS := [
	[-16.4, 0.45, -10.6, 9.5, 1.7], [-4.6, 0.35, -2.9, 6.5, 1.3], [19.6, 0.5, 5.9, 5.5, 1.8], [3.0, 0.4, 16.3, 5.5, 1.4], [20.0, 0.4, -10.7, 5.0, 1.4],
	[-1.4, 0.5, 0.5, 4.5, 1.6], [11.0, 0.5, 0.2, 4.5, 1.6], [-20.4, 0.6, 7.0, 4.5, 1.6], [8.6, 0.35, 3.2, 6.0, 1.2], [-19.6, 0.5, -5.2, 5.0, 1.5],
]
const CATCH_SECONDS := 0.7
const FLASH_SECONDS := 0.3
const PLANKS := 11
## A board gives this much under a foot, and starts to when the foot is this near.
const PLANK_GIVE := 0.07
const PLANK_REACH := 1.1
## Where the top cabin's light lands on the wheel deck.
const WINDOW_AT := Vector3(8.0, 0.0, -9.1)
const WINDOW_REACH := 1.9
const FAN_SPEED := 1.4

var world: Node3D
var scenery: Scenery
var glow_paint: ShaderMaterial
var window_light: ShaderMaterial
var wheel: MeshInstance3D
var balloon: MeshInstance3D
var catch_puff: MeshInstance3D
var flash_bulb: MeshInstance3D
var basket: MeshInstance3D
var fan: MeshInstance3D
var _vane: MeshInstance3D
var _top_light: MeshInstance3D
var _cabins: MultiMesh
var _kites: MultiMesh
var _lines: MultiMesh
var _ropes: MultiMesh
var _rags: MultiMesh
var _planks: MultiMesh
var _rag_specs: Array[Dictionary] = []
var _plank_rest: Array[Transform3D] = []
var _plank_dip := PackedFloat32Array()
## Where each cabin, kite and rag is now (multimesh data stays on the GPU).
var _cabin_spots: Array[Vector3] = []
var _kite_spots: Array[Vector3] = []
var _rag_spots: Array[Vector3] = []
var _angle := 0.0
var _push := 0.0
var _climb := 0.0
var _tug := 0.0
var _catch := 0.0
var _flash := 0.0
var _haul := 0.0
var _gust := 0.0
var _fan_turn := 0.0
var _noticed := 0.0
var _posed_still := false


func _init(owner: Node3D, sky_scenery: Scenery) -> void:
	world = owner
	scenery = sky_scenery


func build() -> void:
	glow_paint = world.material_cache.get("sky:glow-paint")
	if glow_paint == null:
		glow_paint = ShaderMaterial.new()
		glow_paint.shader = GLOW_PAINT
		glow_paint.set_shader_parameter("glow_color", Props.SUN)
		world.material_cache["sky:glow-paint"] = glow_paint
	var hub := _hub()
	wheel = _moving(_wheel_mesh(), hub, "SkyWheel", scenery.painted)
	wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var bulbs: MeshInstance3D = _moving(_bulb_mesh(), Vector3.ZERO, "SkyRimLamps", glow_paint)
	bulbs.reparent(wheel, false)
	_build_cabins(hub)
	_build_kites()
	_build_balloon()
	_build_rags()
	_build_planks()
	_build_machines()
	scenery.kit.lamp_light(world.WHEEL + Vector3(-1.0, 3.4, 3.0), 9.5, Color("#ffa05a"))


func _hub() -> Vector3:
	return world.WHEEL + Vector3(0, Scenery.HUB_HEIGHT, 0)


## A part that moves by itself: named, unmanaged by the see-through cutaway.
func _moving(mesh: Mesh, at: Vector3, title: String, material: Material) -> MeshInstance3D:
	var part: MeshInstance3D = world._mesh(mesh, at, material, false)
	part.name = title
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func _build_cabins(hub: Vector3) -> void:
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	for index in CABIN_ANGLES.size() + FALLEN_CABINS.size():
		transforms.append(Transform3D(Basis.IDENTITY, hub))
		# Sun, rust and seven winters: no two are the same orange any more.
		tints.append(Color.WHITE.darkened(0.32 * Props.scatter(index * 2.7)).srgb_to_linear())
	var cabins: MultiMeshInstance3D = world._multi_mesh(_cabin_mesh(), Vector3.ZERO, transforms, tints, scenery.painted)
	cabins.name = "SkyWheelCabins"
	_cabins = cabins.multimesh
	_cabins.custom_aabb = AABB(Vector3(-4, -2, -18), Vector3(22, 20, 22))
	_cabin_spots.resize(transforms.size())
	# The light in the top cabin: a warm body behind the glass.
	var lantern := Kit.Sculpt.new()
	lantern.box(Vector3(0, -0.76, 0), Vector3(Props.CABIN.x - 0.06, 0.44, Props.CABIN.z - 0.06), Color.WHITE)
	var burning: StandardMaterial3D = world.material_cache.get("sky:top-light")
	if burning == null:
		burning = ColdKit.light_material(Props.SUN, 3.2)
		world.material_cache["sky:top-light"] = burning
	_top_light = _moving(lantern.mesh(), hub, "SkyTopCabinLight", burning)
	# And where it falls on the deck.
	window_light = world.material_cache.get("sky:window-light")
	if window_light == null:
		window_light = ShaderMaterial.new()
		window_light.shader = WINDOW_LIGHT
		world.material_cache["sky:window-light"] = window_light
		world.component_motion.register_shader(window_light)
	var patch := PlaneMesh.new()
	patch.size = Vector2(2.7, 3.7)
	var lying := _moving(patch, WINDOW_AT + Vector3(0, world.GROUND_Y + 0.04, 0), "SkyWindowLight", window_light)
	lying.rotation.y = -0.18
	scenery.cold.light_cone(hub + Vector3(-1.8, 5.9, 0.6), WINDOW_AT + Vector3(0, 0.2, 0), 1.5, Props.SUN, 0.075)


func _build_kites() -> void:
	var paint: Material = world._vertex_color_material("scenery-detail")
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	var line_tints: Array[Color] = []
	for index in KITES.size():
		transforms.append(Transform3D.IDENTITY)
		tints.append(Color.WHITE.darkened(0.12 * index).srgb_to_linear())
		line_tints.append(Color("#8a9296").srgb_to_linear())
	var kites: MultiMeshInstance3D = world._multi_mesh(_kite_mesh(), Vector3.ZERO, transforms, tints, paint)
	kites.name = "SkyKites"
	kites.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kites = kites.multimesh
	_kites.custom_aabb = AABB(Vector3(-22, 0, 4), Vector3(36, 16, 26))
	var strings: MultiMeshInstance3D = world._multi_mesh(_line_mesh(), Vector3.ZERO, transforms, line_tints, paint)
	strings.name = "SkyKiteStrings"
	strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines = strings.multimesh
	_lines.custom_aabb = _kites.custom_aabb
	_kite_spots.resize(KITES.size())


func _build_balloon() -> void:
	balloon = _moving(_balloon_mesh(), world.BALLOON, "SkyBalloon", scenery.painted)
	balloon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var places: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY]
	var tints: Array[Color] = []
	for index in 3: tints.append(Props.DARK.srgb_to_linear())
	var ropes: MultiMeshInstance3D = world._multi_mesh(_line_mesh(), Vector3.ZERO, places, tints, world._vertex_color_material("scenery-detail"))
	ropes.name = "SkyBalloonRopes"
	_ropes = ropes.multimesh
	_ropes.custom_aabb = AABB(Vector3(-20, 0, -2), Vector3(26, 9, 9))


func _build_rags() -> void:
	var bounds: Rect2 = world.BOUNDS
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	var across := Vector2(-Scenery.WIND.y, Scenery.WIND.x)
	for index in DRIFT_RAGS:
		var lane := (fposmod(float(index) * 0.618, 1.0) - 0.5) * 2.0
		# Most roll low over the drop; a few tear past at the height of the decks.
		var high := index % 3 == 0
		_rag_specs.append({
			"lane": bounds.get_center() + across * lane * 21.0,
			"offset": fposmod(float(index) * 0.377, 1.0) * DRIFT_SPAN,
			"speed": 0.55 + fposmod(float(index) * 0.29, 1.0) * 0.5,
			"height": (1.9 + fposmod(float(index) * 0.53, 1.0) * 1.4) if high else (0.35 + fposmod(float(index) * 0.71, 1.0) * 0.7),
			"size": Vector2(6.0 + 4.0 * Props.scatter(index), 1.6 + 0.8 * Props.scatter(index * 3.0)),
			"thick": 0.42 if high else 0.7,
		})
	for bank: Array in BANKS:
		_rag_specs.append({"spot": Vector3(bank[0], bank[1], bank[2]), "size": Vector2(bank[3], bank[4]), "thick": 0.8})
	for index in _rag_specs.size():
		transforms.append(Transform3D.IDENTITY)
		tints.append(Color(Props.scatter(index * 5.0), 0, 0, 0.0))
	var paint: ShaderMaterial = world.material_cache.get("sky:rag")
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = RAG
		world.material_cache["sky:rag"] = paint
		world.component_motion.register_shader(paint)
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var drift: MultiMeshInstance3D = world._multi_mesh(card, Vector3.ZERO, transforms, tints, paint)
	drift.name = "SkySmogRags"
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rags = drift.multimesh
	_rags.custom_aabb = AABB(Vector3(bounds.position.x - 12, 0, bounds.position.y - 12), Vector3(bounds.size.x + 24, 6, bounds.size.y + 24))
	_rag_spots.resize(DRIFT_RAGS)
	var puff := QuadMesh.new()
	puff.size = Vector2(2.4, 1.3)
	catch_puff = _moving(puff, Vector3.ZERO, "SkyCatchPuff", ColdKit.light_material(Color.WHITE, 0.0))
	var breath := ShaderMaterial.new()
	breath.shader = RAG
	world.material_cache["sky:catch-puff"] = breath
	catch_puff.material_override = breath
	catch_puff.basis = world._view_basis
	catch_puff.visible = false
	var bulb := SphereMesh.new()
	bulb.radius = 0.16
	bulb.height = 0.32
	bulb.radial_segments = 8
	bulb.rings = 4
	var flash_material: StandardMaterial3D = world.material_cache.get("sky:flash")
	if flash_material == null:
		flash_material = ColdKit.light_material(Color(1.0, 0.95, 0.85), 4.0)
		world.material_cache["sky:flash"] = flash_material
	flash_bulb = _moving(bulb, Vector3(8.0, world.pad("photo").y + 1.68, 8.75), "SkyCameraFlash", flash_material)
	flash_bulb.visible = false


## The boards of the cable bridge, one gone, each on its own so it can give.
func _build_planks() -> void:
	var tints: Array[Color] = []
	for link: Dictionary in world.links():
		if link.kind != "bridge": continue
		var from := Vector3(link.a.x, link.ya, link.a.y)
		var to := Vector3(link.b.x, link.yb, link.b.y)
		var along := (to - from).normalized()
		var yaw := Basis(Vector3.UP, atan2(along.x, along.z))
		var length := from.distance_to(to) + 0.5
		for index in PLANKS:
			if index == 4: continue
			var at := from - along * 0.25 + along * length * (index + 0.5) / PLANKS - Vector3(0, 0.045, 0)
			var chance := Props.scatter(index * 4.1)
			_plank_rest.append(Transform3D(yaw * Basis(Vector3.UP, (chance - 0.5) * 0.12) * Basis.from_scale(Vector3(float(link.width) - 0.1 - 0.2 * chance, 0.08, length / PLANKS - 0.09)), at))
			tints.append(Color("#9c8c76").darkened(0.25 * chance).srgb_to_linear())
	_plank_dip.resize(_plank_rest.size())
	var boards: MultiMeshInstance3D = world._multi_mesh(scenery.kit.unit_box, Vector3.ZERO, _plank_rest, tints, scenery.cold.material("planks"))
	boards.name = "SkyBridgeBoards"
	_planks = boards.multimesh


func _build_machines() -> void:
	var blades := Kit.Sculpt.new()
	for blade in 6: blades.box(Basis(Vector3.BACK, TAU * blade / 6.0) * Vector3(0, 0.4, 0), Vector3(0.24, 0.66, 0.03), Props.PALE.darkened(0.2 + 0.1 * (blade % 2)), Basis(Vector3.BACK, TAU * blade / 6.0) * Basis(Vector3.UP, 0.5))
	blades.tube(Vector3.ZERO, 0.15, 0.15, 0.12, Props.ORANGE, 10, Basis(Vector3.RIGHT, PI * 0.5))
	fan = _moving(blades.mesh(), world.FILTER + Vector3(0, 0.98, 0.3), "SkyFilterFan", scenery.painted)
	# The davit's basket on its chain, over the drop.
	var hung := Kit.Sculpt.new()
	hung.box(Vector3(0, -0.45, 0), Vector3(0.03, 0.9, 0.03), Props.DARK)
	for side: float in [-1.0, 1.0]:
		hung.box(Vector3(side * 0.17, -1.02, 0), Vector3(0.025, 0.42, 0.025), Props.DARK, Basis(Vector3.BACK, side * 0.75))
		hung.box(Vector3(side * 0.36, -1.32, 0), Vector3(0.05, 0.34, 0.56), Props.STEEL)
		hung.box(Vector3(0, -1.32, side * 0.27), Vector3(0.72, 0.34, 0.05), Props.STEEL.darkened(0.15))
	hung.box(Vector3(0, -1.47, 0), Vector3(0.7, 0.05, 0.54), Props.DARK)
	hung.box(Vector3(0.05, -1.3, 0.03), Vector3(0.13, 0.12, 0.28), Color("#6b5a4c"), Basis(Vector3.UP, 0.6))
	basket = _moving(hung.mesh(), world.WINCH + Vector3(1.32, 1.74, -0.68), "SkyBasket", scenery.painted)
	# Three cups on the survey mast.
	var cups := Kit.Sculpt.new()
	for arm in 3:
		var turn := Basis(Vector3.UP, TAU * arm / 3.0)
		cups.box(turn * Vector3(0.24, 0, 0), Vector3(0.48, 0.03, 0.03), Props.DARK, turn)
		cups.ball(turn * Vector3(0.5, 0, 0), 0.11, Props.ORANGE, Color.TRANSPARENT, 8, 4)
	_vane = _moving(cups.mesh(), world.MAST + Vector3(0, 4.3, 0), "SkyWindCups", scenery.painted)


# --- What moves -------------------------------------------------------------------

## Reduced motion: pose once, then leave everything alone.
func hold_still() -> void:
	if _posed_still: return
	_push = 0.0
	_climb = 0.0
	_tug = 0.0
	_catch = 0.0
	_flash = 0.0
	_haul = 0.0
	_gust = 0.0
	_angle = 0.0
	catch_puff.visible = false
	flash_bulb.visible = false
	_pose(0.0, true, 0.0)
	_posed_still = true


func animate(delta: float) -> void:
	_posed_still = false
	_push = move_toward(_push, 0.0, delta / PUSH_SECONDS)
	_climb = move_toward(_climb, 0.0, delta / 9.0)
	_tug = move_toward(_tug, 0.0, delta / 2.4)
	_haul = move_toward(_haul, 0.0, delta / 5.0)
	_gust = move_toward(_gust, 0.0, delta / 5.0)
	# The rim leans on its jam in the wind; a push swings it hard until it bites again.
	_angle = sin(world.time * 0.7) * ROCK + sin((1.0 - _push) * PUSH_SECONDS * 2.6) * PUSH_SWING * _push * _push
	_fan_turn = fposmod(_fan_turn + delta * FAN_SPEED * (1.0 + _gust * 9.0), TAU)
	if _catch > 0.0:
		_catch = maxf(_catch - delta / CATCH_SECONDS, 0.0)
		var age := 1.0 - _catch
		catch_puff.scale = Vector3.ONE * (0.4 + sin(age * PI) * 0.9)
		catch_puff.visible = _catch > 0.0
	if _flash > 0.0:
		_flash = maxf(_flash - delta / FLASH_SECONDS, 0.0)
		flash_bulb.scale = Vector3.ONE * (0.5 + _flash * 1.6)
		flash_bulb.visible = _flash > 0.0
	_pose(world.time, false, delta)


func push_wheel() -> void:
	_push = 1.0


func fly_kites() -> void:
	_climb = 1.0


func tug_balloon() -> void:
	_tug = 1.0


func haul_basket() -> void:
	_haul = 1.0


func beat_filter() -> void:
	_gust = 1.0


func flash() -> void:
	_flash = 1.0
	flash_bulb.visible = not world.reduced_motion


## A step over a deck's edge: a burst of smog where the foot was caught.
func catch_step(at: Vector3) -> void:
	if _catch > 0.3 or world.reduced_motion: return
	_catch = 1.0
	catch_puff.position = Vector3(at.x, world.ground_surface_y(at) + 0.25, at.z) + world._view_basis.z * 0.4
	catch_puff.scale = Vector3.ONE * 0.4
	catch_puff.visible = true


func apply_time_of_day(lamp_level: float) -> void:
	glow_paint.set_shader_parameter("glow", lamp_level * 3.2)
	window_light.set_shader_parameter("energy", lerpf(0.34, 0.62, clampf(lamp_level / 0.82, 0.0, 1.0)))


func wheel_angle() -> float:
	return _angle


func kite_position(index: int) -> Vector3:
	return _kite_spots[index]


func rag_position(index: int) -> Vector3:
	return _rag_spots[index]


func balloon_position() -> Vector3:
	return balloon.position


func cabin_position(index: int) -> Vector3:
	return _cabin_spots[index]


func catching() -> bool:
	return catch_puff.visible


## 0 while nobody stands in the top cabin's light, 1 once its owner has seen the walker.
func noticed() -> float:
	return _noticed


## How far the deepest board of the bridge gives now, in metres.
func plank_dip() -> float:
	var deepest := 0.0
	for dip in _plank_dip: deepest = maxf(deepest, dip)
	return deepest


func _pose(time: float, still: bool, delta: float) -> void:
	var walker: Vector3 = world.player_spot() if is_instance_valid(world.player) else Vector3.INF
	var wind := Vector3(Scenery.WIND.x, 0, Scenery.WIND.y)
	_pose_wheel(time, still)
	var side := Vector3(-Scenery.WIND.y, 0, Scenery.WIND.x)
	for index in KITES.size():
		var reel: Vector3 = scenery.kite_reels[index]
		var spec: Array = KITES[index]
		var sway := 0.0 if still else sin(time * (0.5 + 0.13 * float(index)) + float(index) * 1.7)
		var bob := 0.0 if still else sin(time * 0.9 + float(index) * 2.3) * 0.35
		var reach := float(spec[0]) * (1.0 + 0.25 * _climb)
		var kite := reel + wind * reach + side * sway * 1.1 + Vector3(0, float(spec[1]) * (1.0 + 0.35 * _climb) + bob, 0)
		_kites.set_instance_transform(index, Transform3D(Basis(Vector3.UP, 0.14) * Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, sway * 0.35), kite))
		_kite_spots[index] = kite
		_lines.set_instance_transform(index, _span(reel, kite))
	var stake: Vector3 = world.BALLOON
	var lift := 0.0 if still else sin(time * 0.6) * 0.25 - sin(_tug * PI) * 0.9
	balloon.position = stake + Vector3(0.7, lift, 0.4) + (Vector3.ZERO if still else wind * sin(time * 0.35) * 0.3)
	balloon.rotation = Vector3(0, 0.0 if still else sin(time * 0.25) * 0.2, 0.0 if still else sin(time * 0.5) * 0.04)
	var ring := balloon.position + Vector3(0, 2.5, 0)
	for rope in 2: _ropes.set_instance_transform(rope, _span(stake + Vector3(-0.12 + rope * 0.24, 0.6, 0), ring + Vector3(-0.2 + rope * 0.4, 0, 0)))
	fan.rotation.z = -_fan_turn
	_vane.rotation.y = 0.0 if still else time * 2.6
	var swing := 0.0 if still else sin(time * 0.9) * 0.07 + sin(time * 2.3) * 0.1 * _haul
	basket.rotation = Vector3(swing * 0.6, 0.3, swing)
	# Hauled up over the rail, held a moment, let down again.
	basket.position.y = world.WINCH.y + 1.74 - 0.9 * (1.0 - smoothstep(0.0, 0.35, minf(_haul, 1.0 - _haul))) - 0.2
	_ropes.set_instance_transform(2, _span(world.WINCH + Vector3(1.32, 1.76, -0.68), basket.position))
	_pose_rags(time, still, walker, wind)
	_pose_planks(walker, delta, still)
	var near := walker.is_finite() and Vector2(walker.x - WINDOW_AT.x, walker.z - WINDOW_AT.z).length() < WINDOW_REACH
	_noticed = float(near) if still else move_toward(_noticed, float(near), delta * 1.6)
	window_light.set_shader_parameter("noticed", _noticed)
	window_light.set_shader_parameter("sway", _angle * 2.0)


func _pose_wheel(time: float, still: bool) -> void:
	var hub := _hub()
	wheel.rotation = Vector3(0, 0, _angle)
	for index in _cabin_spots.size():
		var pivot: Vector3
		if index < CABIN_ANGLES.size():
			var around := _angle + deg_to_rad(CABIN_ANGLES[index])
			pivot = hub + Vector3(cos(around), sin(around), 0) * Scenery.WHEEL_RADIUS
		else:
			pivot = Scenery.fallen_point(deg_to_rad(FALLEN_CABINS[index - CABIN_ANGLES.size()]))
		var swing := 0.0 if still else sin(time * 1.6 + float(index) * 0.9) * (0.035 + 0.24 * _push)
		var pose := Transform3D(Basis(Vector3.BACK, swing), pivot)
		_cabins.set_instance_transform(index, pose)
		_cabin_spots[index] = pivot
		if index == 0: _top_light.transform = pose


func _pose_rags(time: float, still: bool, walker: Vector3, wind: Vector3) -> void:
	for index in _rag_specs.size():
		var spec: Dictionary = _rag_specs[index]
		var thick: float = spec.thick
		var at: Vector3
		if spec.has("spot"):
			at = spec.spot
		else:
			var travelled := fposmod(float(spec.offset) + (0.0 if still else time * float(spec.speed)), DRIFT_SPAN)
			var lane: Vector2 = spec.lane
			at = Vector3(lane.x, float(spec.height), lane.y) + wind * (travelled - DRIFT_SPAN * 0.5)
			# Rags thicken at the start of their run and thin away at its end.
			thick *= smoothstep(0.0, 6.0, travelled) * (1.0 - smoothstep(DRIFT_SPAN - 6.0, DRIFT_SPAN, travelled))
			_rag_spots[index] = at
		# One that comes past the walker thins out, so it never hides them.
		if walker.is_finite(): thick *= smoothstep(2.2, 5.5, Vector2(at.x - walker.x, (at.z - walker.z) * 0.8).length())
		var size: Vector2 = spec.size
		_rags.set_instance_transform(index, Transform3D(world._view_basis * Basis.from_scale(Vector3(size.x, size.y, 1.0)), at))
		_rags.set_instance_color(index, Color(Props.scatter(index * 5.0), 0, 0, thick))


## A board gives under the walker and springs back after.
func _pose_planks(walker: Vector3, delta: float, still: bool) -> void:
	for index in _plank_rest.size():
		var rest := _plank_rest[index]
		var near := 1.0 - smoothstep(0.1, PLANK_REACH, rest.origin.distance_to(walker)) if walker.is_finite() and not still else 0.0
		var dip := lerpf(_plank_dip[index], near * PLANK_GIVE, clampf(delta * 10.0, 0.0, 1.0)) if not still else 0.0
		if absf(dip - _plank_dip[index]) < 0.0002: continue
		_plank_dip[index] = dip
		_planks.set_instance_transform(index, Transform3D(rest.basis, rest.origin - Vector3(0, dip, 0)))


## A thin line from `from` to `to`, as a transform of the unit line mesh.
static func _span(from: Vector3, to: Vector3) -> Transform3D:
	var span := to - from
	var length := maxf(span.length(), 0.001)
	return Transform3D(Basis.looking_at(span / length, Vector3.UP if absf(span.y / length) < 0.99 else Vector3.BACK) * Basis.from_scale(Vector3(1, 1, length)), (from + to) * 0.5)


# --- Meshes ----------------------------------------------------------------------

## The two rims that are left, their spokes and the hub, about the axle.
func _wheel_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	Props.draw_rim(s, Scenery.WHEEL_RADIUS, Scenery.RIM_FROM, Scenery.RIM_TO, true)
	var facing := Basis(Vector3.RIGHT, PI * 0.5)
	s.tube(Vector3.ZERO, 0.3, 0.3, 2.3, Props.STEEL.darkened(0.2), 12, facing)
	s.tube(Vector3(0, 0, 0.55), 0.95, 0.95, 0.12, Props.ORANGE, 18, facing)
	s.tube(Vector3(0, 0, 0.62), 0.55, 0.55, 0.1, Props.DARK, 18, facing)
	return s.mesh()


## Bulbs along the front rim; two in three are dead. Alpha marks them to glow after dark.
func _bulb_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	for index in 30:
		var angle := lerpf(Scenery.RIM_FROM, Scenery.RIM_TO, (index + 0.5) / 30.0)
		var alive := Props.scatter(index * 6.1) > 0.62
		s.ball(Vector3(cos(angle), sin(angle), 0) * Scenery.WHEEL_RADIUS + Vector3(0, 0, 0.6), 0.085, Color(Props.SUN, 0.5) if alive else Props.DARK, Color.TRANSPARENT, 6, 3)
	return s.mesh()


## A cabin hanging below its pivot.
func _cabin_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	for x: float in [-0.24, 0.24]: s.box(Vector3(x, -0.14, 0), Vector3(0.05, 0.36, 0.05), Props.DARK, Basis(Vector3.BACK, signf(x) * -0.9))
	s.tube(Vector3.ZERO, 0.09, 0.09, 1.1, Props.DARK, 8, Basis(Vector3.RIGHT, PI * 0.5))
	s.frame = Transform3D(Basis.IDENTITY, Vector3(0, -1.58, 0))
	Props.draw_cabin(s, Props.ENAMEL)
	s.frame = Transform3D.IDENTITY
	return s.mesh()


## A kite sewn from old filter cloth, with a filter can on its bridle.
func _kite_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	var top := Vector3(0, 0.72, 0)
	var bottom := Vector3(0, -0.96, 0)
	var left := Vector3(-0.6, 0.14, 0)
	var right := Vector3(0.6, 0.14, 0)
	var middle := Vector3(0, 0.14, 0.02)
	s.sheet(top, middle, left, Props.PALE)
	s.sheet(top, right, middle, Props.PALE.darkened(0.15))
	s.sheet(middle, bottom, left, Props.ORANGE)
	s.sheet(middle, right, bottom, Props.PALE.darkened(0.05))
	s.box(Vector3(0, -0.12, 0.03), Vector3(0.03, 1.66, 0.03), Props.DARK)
	s.box(Vector3(0, 0.14, 0.03), Vector3(1.2, 0.03, 0.03), Props.DARK)
	s.tube(Vector3(0, -0.2, 0.16), 0.12, 0.12, 0.2, Props.STEEL, 9)
	var tail := bottom
	for bow in 5:
		var next := tail + Vector3(0.12 * sin(float(bow) * 1.4), -0.32, 0.03)
		s.box((tail + next) * 0.5, Vector3(0.02, 0.33, 0.02), Props.DARK)
		for wing: float in [-1.0, 1.0]:
			s.sheet(next, next + Vector3(wing * 0.16, 0.07, 0), next + Vector3(wing * 0.16, -0.07, 0), Props.ORANGE if bow % 2 == 0 else Props.BONE)
		tail = next
	return s.mesh()


## A unit line along -Z for strings and ropes (scaled to length when placed).
func _line_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	s.box(Vector3.ZERO, Vector3(0.025, 0.025, 1.0), Color.WHITE)
	return s.mesh()


## The sampling balloon: a patched grey envelope with fins and a rack of bottles.
## Its origin is at the tether's drum.
func _balloon_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	var centre := Vector3(0, 4.4, 0)
	s.ball(centre, 1.5, Props.PALE, Props.PALE.darkened(0.1), 16, 9, 0.92)
	for band in 16:
		var angle := TAU * band / 16.0
		s.box(centre + Vector3(cos(angle) * 1.47, -0.1, sin(angle) * 1.47), Vector3(0.6, 0.34, 0.05), Props.ORANGE.darkened(0.12 * (band % 2)), Basis(Vector3.UP, -angle + PI * 0.5))
	for patch in 5:
		var angle := 0.5 + patch * 1.3
		s.box(centre + Vector3(cos(angle) * 1.18, 0.72 - 0.2 * (patch % 2), sin(angle) * 1.18), Vector3(0.5, 0.36, 0.05), [Props.BONE.darkened(0.2), Props.FADED][patch % 2], Basis(Vector3.UP, -angle + PI * 0.5) * Basis(Vector3.RIGHT, -0.6))
	for rope in 6:
		var angle := TAU * rope / 6.0
		var from := centre + Vector3(cos(angle) * 1.2, -0.75, sin(angle) * 1.2)
		var to := Vector3(cos(angle) * 0.26, 2.75, sin(angle) * 0.26)
		s.box((from + to) * 0.5, Vector3(0.025, from.distance_to(to), 0.025), Props.DARK, ColdKit._along(to - from))
	s.tube(Vector3(0, 2.72, 0), 0.34, 0.34, 0.08, Props.STEEL, 12)
	for jar in 6:
		var angle := TAU * jar / 6.0
		s.tube(Vector3(cos(angle) * 0.27, 2.48, sin(angle) * 0.27), 0.075, 0.075, 0.34, Color("#59656a") if jar % 2 else Color("#96a2a4"), 8)
	s.box(Vector3(0, 2.5, 0), Vector3(0.3, 0.5, 0.3), Props.DARK)
	return s.mesh()
