extends RefCounted
## Everything in the sweetener plant that still moves: the tablet press and its
## belt, gears, the channel paddle, froth on the vats, the scraper on the settling
## tank, the centrifuge, drums adrift, and the thing kept in the culture globe,
## which turns to follow whoever comes near. It also answers the six curios.
## Nothing here is saved or scored; the reduced-motion pose is one still frame.

const Kit := preload("res://game/world/scenery_kit.gd")
const Props := preload("res://game/world/candy_props.gd")
const Scenery := preload("res://game/world/candy_scenery.gd")
const Motes := preload("res://game/world/ambience_sprites.gd")
const BELT_SPEED := 0.55
const SLAT_SPACING := 0.42
const CHARGE_SPACING := 1.15
const SWEET_SPACING := 0.62
const PRESS_LIFT := 0.72
const PRESS_REACH := 0.24
const DISPENSER_REACH := 2.4
## The player has to step this far away before the dispenser pops again.
const DISPENSER_REARM := 3.4
const POP_SECONDS := 1.1
const POP_HEIGHT := 1.3
const TABLET_COUNT := 46
## Inside this range the head in the globe watches the walker.
const GLOBE_NOTICE := 6.5
## Gears: x, y, z, diameter, radians per second, tint, 1 when the dead packing line drives it.
const GEARS := [
	[-4.9, 2.92, Scenery.PRESS_Z + 0.66, 0.75, 1.3, "#aab2b6", 0], [-4.3, 2.74, Scenery.PRESS_Z + 0.66, 0.5, -1.95, "#8a5a41", 0],
	[-5.35, 0.98, -5.36, 0.62, 1.1, "#8a5a41", 0], [-4.76, 0.8, -5.36, 0.46, -1.48, "#aab2b6", 0],
	[-5.3, 1.1, 17.66, 0.66, -5.0, "#aab2b6", 1], [-4.72, 0.86, 17.66, 0.46, 7.0, "#8a5a41", 1],
]
## Drums drifting down the river: start z, lane across the stream (0 to 1), tint.
const RAFTS := [[-24.0, 0.3, "#7b858b"], [-13.0, 0.7, "#8f4c39"], [-2.0, 0.45, "#c9c5b8"], [8.0, 0.68, "#7b858b"], [19.0, 0.35, "#8f4c39"]]
const RAFT_SPEED := 0.3
const RAFT_FROM := -34.0
const RAFT_SPAN := 70.0
## Froth away from the vats: x, y, z, scatter radius. Three bubbles each.
const FROTH := [[-9.1, Scenery.TANK_TOP, 7.3, 1.1], [-10.4, Scenery.TANK_TOP, 9.6, 0.9], [-7.8, Scenery.TANK_TOP, 9.9, 0.8], [7.2, Scenery.SYRUP_Y, 3.6, 0.7], [11.7, Scenery.SYRUP_Y, 1.4, 0.8], [15.0, Scenery.SYRUP_Y, 7.0, 0.9]]
const SCRAPER_SPEED := 0.11
const PUFFS := 12
const PUFF_SECONDS := 2.6
const DROPS := 20
const SHOWER_SECONDS := 3.0
const KICK_SECONDS := 1.7
const KICK_TRAVEL := 0.5
const FLIP_SECONDS := 2.0
const CARD_SECONDS := 1.6

var world: Node3D
var scenery: Scenery
## How many times the dispenser has popped since the district was built.
var pops := 0
var press_head: MeshInstance3D
var paddle_wheel: MeshInstance3D
var sample: MeshInstance3D
var tablets: MultiMeshInstance3D
var head: MeshInstance3D
var scraper: MeshInstance3D
var basket: MeshInstance3D
var _glove: MeshInstance3D
var _card: MeshInstance3D
var _slats: MultiMesh
var _charges: MultiMesh
var _sweets: MultiMesh
var _gears: MultiMesh
var _bubbles: MultiMesh
var _rafts: MultiMesh
var _puffs: MultiMesh
var _drops: MultiMesh
var _bubble_spots: Array[Vector3] = []
var _press_slats := 0
var _charge_count := 0
var _powder := Color("#e9e5da").srgb_to_linear()
var _tablet := Color("#ff5a9e").srgb_to_linear()
var _press_rest := Vector3.ZERO
var _pop_elapsed := -1.0
var _armed := true
var _tumble := 0.0
var _tumble_speed := 0.0
var _gaze := 0.0
var _knock := 0.0
var _stir := 0.0
var _vent_left := 0.0
var _shower_left := 0.0
var _kick_left := 0.0
var _kicked := 0.0
var _flip_left := 0.0
var _card_left := 0.0
var _punched := 0
var _posed_still := false


func _init(owner: Node3D, candy_scenery: Scenery) -> void:
	world = owner
	scenery = candy_scenery


func build() -> void:
	var paint: Material = world._vertex_color_material("scenery-detail")
	var gloss: Material = world._vertex_color_material("candy-gloss", 0.3)
	var pressing: Array = Scenery.PRESS_LINE
	var packing: Array = Scenery.PACKING_LINE
	_press_slats = roundi((float(pressing[3]) - float(pressing[2])) / SLAT_SPACING)
	var packing_slats := roundi((float(packing[3]) - float(packing[2])) / SLAT_SPACING)
	_slats = _batch(Props.slat_mesh(1.0), _plain(_press_slats + packing_slats), paint, "ConveyorSlats").multimesh
	_charge_count = roundi((float(pressing[3]) - float(pressing[2])) / CHARGE_SPACING)
	_charges = _batch(Props.charge_mesh(), _plain(_charge_count), paint, "PressCharges").multimesh
	var wrappers: Array[Color] = []
	for index in roundi((float(packing[3]) - float(packing[2])) / SWEET_SPACING):
		wrappers.append(Props.FADED[(index * 3) % Props.FADED.size()])
	_sweets = _batch(Props.half_wrapped_mesh(), wrappers, paint, "HalfWrappedSweets").multimesh
	var gear_tints: Array[Color] = []
	for gear: Array in GEARS: gear_tints.append(Color(str(gear[5])))
	_gears = _batch(Props.gear_mesh(), gear_tints, paint, "FactoryGears").multimesh
	_press_rest = Vector3(Scenery.CONVEYOR_X, Scenery.BELT_Y + 0.2, Scenery.PRESS_Z)
	press_head = world._mesh(Props.press_head_mesh(), _press_rest, paint)
	press_head.name = "TabletPressHead"
	paddle_wheel = world._mesh(Props.paddle_mesh(), Scenery.PADDLE_AT + Vector3(0, 0.62, 0), paint)
	paddle_wheel.name = "ChannelPaddle"
	scraper = world._mesh(Props.scraper_mesh(Scenery.TANK_RADIUS + 0.12), Scenery.TANK_AT + Vector3(0, 0.62, 0), paint)
	scraper.name = "TankScraper"
	basket = world._mesh(Props.centrifuge_basket_mesh(), Scenery.CENTRIFUGE_AT + Vector3(0, 0.76, 0), paint)
	basket.name = "CentrifugeBasket"
	_build_froth(gloss)
	_build_globe(gloss)
	var raft_tints: Array[Color] = []
	for raft: Array in RAFTS: raft_tints.append(Color(str(raft[2])))
	_rafts = _batch(Props.raft_mesh(), raft_tints, paint, "RiverDrums").multimesh
	sample = world._mesh(Props.tablet_mesh(), scenery.sample_cup, gloss)
	sample.scale = Vector3.ONE * 1.35
	sample.name = "DispenserSample"
	var card := Kit.Sculpt.new()
	card.box(Vector3.ZERO, Vector3(0.26, 0.36, 0.015), Props.CHALK)
	card.box(Vector3(0, 0.12, 0.012), Vector3(0.2, 0.05, 0.004), Props.STAIN)
	for line in 3: card.box(Vector3(0, 0.02 - 0.07 * line, 0.012), Vector3(0.2, 0.012, 0.004), Props.STEEL)
	_card = world._mesh(card.mesh(), Scenery.PUNCH_AT + Vector3(0, -0.2, 0.14), paint)
	_card.name = "PunchCard"
	_build_bursts()


func _build_froth(gloss: Material) -> void:
	for surface in scenery.vat_surfaces:
		for bubble in 3: _bubble_spots.append(surface + Basis(Vector3.UP, 2.1 * bubble + surface.x) * Vector3(0.55, 0, 0))
	for pool: Array in FROTH:
		for bubble in 3: _bubble_spots.append(Vector3(float(pool[0]), float(pool[1]), float(pool[2])) + Basis(Vector3.UP, 2.3 * bubble + float(pool[0])) * Vector3(float(pool[3]) * (0.4 + 0.3 * bubble), 0, 0))
	var tints: Array[Color] = []
	for index in _bubble_spots.size(): tints.append(Props.TOXIC.darkened(0.04 + 0.1 * float(index % 3)))
	var dome := Kit.Sculpt.new()
	dome.ball(Vector3.ZERO, 0.5, Color.WHITE, Color.TRANSPARENT, 9, 3, 0.9, true)
	_bubbles = _batch(dome.mesh(), tints, scenery.stock_material, "VatFroth").multimesh


## The old mascot's head hangs in the stock, tablets stirring round it.
func _build_globe(gloss: Material) -> void:
	var radius := scenery.globe_radius
	var soaked := scenery.soaked_material
	head = world._mesh(Props.mascot_head_mesh(1.06), scenery.globe_centre + Vector3(0, -0.1, 0), soaked)
	head.name = "CultureHead"
	_glove = world._mesh(Props.glove_mesh(), scenery.globe_centre + Vector3(1.05, 0.2, 0.5), soaked)
	_glove.name = "CultureGlove"
	var pill := Kit.Sculpt.new()
	pill.tube(Vector3.ZERO, 0.12, 0.12, 0.09, Color.WHITE, 9)
	var tints: Array[Color] = []
	var spots: Array[Transform3D] = []
	var inner := radius - 0.2
	for index in TABLET_COUNT:
		var height := lerpf(-0.92, 0.0, pow(float(index) / float(TABLET_COUNT - 1), 1.6)) * inner
		var reach := sqrt(inner * inner - height * height) * lerpf(0.62, 0.97, _scatter(float(index) * 3.7))
		spots.append(Transform3D(Basis.from_euler(Vector3(index * 1.1, index * 0.7, index * 0.4)), Basis(Vector3.UP, 2.4 * float(index)) * Vector3(reach, height, 0)))
		tints.append((Props.CHALK if index % 4 else Props.STAIN.lightened(0.3)).srgb_to_linear())
	tablets = world._multi_mesh(pill.mesh(), scenery.globe_centre, spots, tints, gloss)
	tablets.name = "TabletTumble"
	var shell := SphereMesh.new()
	shell.radius = radius
	shell.height = radius * 2.0
	shell.radial_segments = 32
	shell.rings = 16
	var glass: MeshInstance3D = world._mesh(shell, scenery.globe_centre, scenery.glass_material, false)
	glass.name = "CultureGlobe"
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Steam from the relief stack and water from the drench shower. Both batches wait
## at zero size until a curio calls them.
func _build_bursts() -> void:
	var cloud := StandardMaterial3D.new()
	cloud.albedo_texture = Motes.mote("puff")
	cloud.albedo_color = Color(0.92, 0.94, 0.96, 0.62)
	cloud.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cloud.vertex_color_use_as_albedo = true
	cloud.roughness = 1.0
	world.material_cache["candy-steam"] = cloud
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var puffs := _batch(quad, _plain(PUFFS), cloud, "ReliefSteam")
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_puffs = puffs.multimesh
	var streak := Kit.Sculpt.new()
	streak.box(Vector3.ZERO, Vector3(0.022, 0.26, 0.022), Color("#c8d2d2"))
	var drops := _batch(streak.mesh(), _plain(DROPS), world._vertex_color_material("scenery-detail"), "DrenchWater")
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops = drops.multimesh
	_hide(_puffs)
	_hide(_drops)


# --- Curios ---------------------------------------------------------------------------
# Each returns one dry line; the plant answers in the scene as well.

func open_relief() -> String:
	_vent_left = PUFF_SECONDS
	return "指針掉了一格，又自己爬回紅色那區。"


func kick_belt() -> String:
	if not _posed_still: _kick_left = KICK_SECONDS
	return "輸送帶走了 50 公分，又停了。"


func punch_in() -> String:
	_card_left = CARD_SECONDS
	_punched += 1
	return "打卡成功。你遲到了，扣 40 元。" if _punched % 2 == 1 else "你重複打卡，再扣 40 元。"


func wave_at_globe() -> String:
	_knock = 1.0
	return "它轉過來了。玻璃裡面有手印。"


func flip_accidents() -> String:
	_flip_left = FLIP_SECONDS
	scenery.accident_label.text = "001"
	return "你翻到 1，過兩秒它又跳回 0。"


func pull_shower() -> String:
	_shower_left = SHOWER_SECONDS
	return "沖了三秒，你的帳單多了 30 元。"


# --- Reading the state ------------------------------------------------------------------

## Reduced motion: pose once, then leave everything alone.
func hold_still() -> void:
	_pop_elapsed = -1.0
	_kick_left = 0.0
	if not _posed_still: _pose(true)
	_settle_curios()


func animate(delta: float) -> void:
	_pose(false)
	_react(delta)
	_run_curios(delta)


## How far the dispenser's sample is above its cup right now.
func sample_height() -> float:
	return sample.position.y - scenery.sample_cup.y


## Where charge `index` is along the press line and whether the press has made a tablet of it.
func charge_state(index: int) -> Dictionary:
	var z := _along(Scenery.PRESS_LINE, index, _charge_count, (0.0 if _posed_still else float(world.time)) * BELT_SPEED)
	return {"z": z, "pressed": z > Scenery.PRESS_Z}


## How far the press head has come down from its raised position.
func press_drop() -> float:
	return _press_rest.y + PRESS_LIFT - press_head.position.y


## How far the dead packing line has been kicked along, in metres.
func belt_travel() -> float:
	return _kicked


## True while the relief stack blows off, or while the drench shower runs.
func venting() -> bool:
	return _vent_left > 0.0


func showering() -> bool:
	return _shower_left > 0.0


func _plain(count: int) -> Array[Color]:
	var colors: Array[Color] = []
	colors.resize(count)
	colors.fill(Color.WHITE)
	return colors


func _hide(batch: MultiMesh) -> void:
	for index in batch.instance_count: batch.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -3, 0)))


## One multimesh whose instances are posed every frame; tints are sRGB swatches.
func _batch(mesh: Mesh, tints: Array[Color], material: Material, node_name: String) -> MultiMeshInstance3D:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for tint in tints:
		transforms.append(Transform3D.IDENTITY)
		colors.append(tint.srgb_to_linear())
	var instance: MultiMeshInstance3D = world._multi_mesh(mesh, Vector3.ZERO, transforms, colors, material)
	instance.name = node_name
	# Instances are posed far from where the batch was created.
	instance.custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 16, 80))
	return instance


## Position along a line for item `index` of `count`; items wrap from the far hood to the near one.
func _along(line: Array, index: int, count: int, travel: float) -> float:
	var span := float(line[3]) - float(line[2])
	return float(line[2]) + fposmod(travel + span * float(index) / float(count), span)


# --- Motion ----------------------------------------------------------------------------

func _pose(still: bool) -> void:
	_posed_still = still
	var time: float = 0.0 if still else float(world.time)
	_pose_press(time, still)
	_pose_packing()
	for index in GEARS.size():
		var gear: Array = GEARS[index]
		var size := float(gear[3])
		var turned := _kicked if int(gear[6]) == 1 else time
		_gears.set_instance_transform(index, Transform3D(Basis(Vector3.BACK, turned * float(gear[4]) + float(index)).scaled(Vector3(size, size, 1.0)), Vector3(float(gear[0]), float(gear[1]), float(gear[2]))))
	paddle_wheel.rotation.z = -time * 0.55
	scraper.rotation.y = 0.5 + time * SCRAPER_SPEED
	basket.rotation.y = time * 5.2
	# The load is off balance, so the whole basket shudders.
	basket.position = Scenery.CENTRIFUGE_AT + Vector3(0.012 * sin(time * 21.0), 0.76, 0.012 * cos(time * 21.0))
	for index in _bubbles.instance_count:
		var life := 0.45 if still else fposmod(time * (0.34 + 0.07 * float(index % 4)) + 0.37 * float(index), 1.0)
		var size := (0.10 + 0.26 * smoothstep(0.0, 0.8, life)) * (1.0 if life < 0.84 else 0.0)
		_bubbles.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size * 2.0, 0.0001)), _bubble_spots[index]))
	for index in RAFTS.size():
		var raft: Array = RAFTS[index]
		var z := RAFT_FROM + fposmod(float(raft[0]) - RAFT_FROM + time * RAFT_SPEED, RAFT_SPAN)
		var lane := float(raft[1]) + 0.08 * sin(time * 0.4 + float(index))
		_rafts.set_instance_transform(index, Transform3D(Basis(Vector3.UP, 0.2 * sin(time * 0.3 + index) + 0.9 * index), Vector3(lerpf(Scenery.river_left(z), Scenery.river_right(z), lane), Scenery.SYRUP_Y + 0.02 * sin(time * 1.4 + 2.0 * index), z)))
	head.position.y = scenery.globe_centre.y - 0.1 + 0.05 * sin(time * 0.7)
	# It hangs tipped back, so its face points up at whoever leans over the rail.
	head.rotation.x = -0.42
	head.rotation.z = 0.12 * sin(time * 0.43 + 0.8)
	_glove.position = scenery.globe_centre + Vector3(1.12, 0.12 + 0.12 * sin(time * 0.5), 0.55)
	_glove.rotation = Vector3(1.0 + 0.3 * sin(time * 0.6), 0.5 * sin(time * 0.35), -0.4)
	if not still: return
	_tumble = 0.0
	_tumble_speed = 0.0
	tablets.rotation.y = 0.0
	_gaze = 0.0
	head.rotation.y = 0.0
	sample.position = scenery.sample_cup
	sample.rotation = Vector3.ZERO


func _pose_press(time: float, still: bool) -> void:
	var line: Array = Scenery.PRESS_LINE
	for index in _press_slats:
		_slats.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(Scenery.CONVEYOR_X, Scenery.BELT_Y - 0.01, _along(line, index, _press_slats, time * BELT_SPEED))))
	var nearest := INF
	for index in _charge_count:
		var z := _along(line, index, _charge_count, time * BELT_SPEED)
		var pressed := z > Scenery.PRESS_Z
		nearest = minf(nearest, absf(z - Scenery.PRESS_Z))
		_charges.set_instance_transform(index, Transform3D(Basis(Vector3.UP, 1.3 * index).scaled(Vector3(1.4, 0.32, 1.4) if pressed else Vector3.ONE), Vector3(Scenery.CONVEYOR_X, Scenery.BELT_Y + 0.02, z)))
		_charges.set_instance_color(index, _tablet if pressed else _powder)
	# The head comes down as each charge passes under it.
	var drop := 0.0 if still else 1.0 - smoothstep(0.0, PRESS_REACH, nearest)
	press_head.position.y = _press_rest.y + PRESS_LIFT * (1.0 - drop)


## The packing line only ever moves when somebody kicks it.
func _pose_packing() -> void:
	var line: Array = Scenery.PACKING_LINE
	for index in _slats.instance_count - _press_slats:
		_slats.set_instance_transform(_press_slats + index, Transform3D(Basis.IDENTITY, Vector3(Scenery.CONVEYOR_X, Scenery.BELT_Y - 0.01, _along(line, index, _slats.instance_count - _press_slats, _kicked))))
	for index in _sweets.instance_count:
		var z := _along(line, index, _sweets.instance_count, _kicked)
		_sweets.set_instance_transform(index, Transform3D(Basis.from_euler(Vector3(0, 2.4 * index + 0.4, 0.2 * (index % 3 - 1))), Vector3(Scenery.CONVEYOR_X + 0.24 * sin(index * 2.1), Scenery.BELT_Y + 0.14, z)))


## What notices the walker: the drain under the grating, the head in the globe and
## the sample post.
func _react(delta: float) -> void:
	if not is_instance_valid(world.player): return
	var spot: Vector3 = world.player_spot()
	var here := Vector2(spot.x, spot.z)
	var globe := Vector2(scenery.globe_centre.x, scenery.globe_centre.z)
	var watched := here.distance_to(globe) < GLOBE_NOTICE
	_tumble_speed = move_toward(_tumble_speed, 1.1 if watched else 0.12, delta * 1.2)
	_tumble += _tumble_speed * delta
	tablets.rotation.y = _tumble
	_gaze = lerp_angle(_gaze, atan2(here.x - globe.x, here.y - globe.y) if watched else 0.35 * sin(float(world.time) * 0.11), minf(1.0, delta * 1.6))
	head.rotation.y = _gaze
	var over := absf(here.x) < 1.6 and absf(here.y) < 12.0
	_stir = move_toward(_stir, 1.0 if over else 0.0, delta * 2.0)
	scenery.gutter_material.set_shader_parameter("walker", scenery.world.to_global(spot))
	scenery.gutter_material.set_shader_parameter("stir", _stir)
	var distance := here.distance_to(Vector2(Scenery.DISPENSER_AT.x, Scenery.DISPENSER_AT.z))
	if _pop_elapsed < 0.0:
		if distance > DISPENSER_REARM:
			_armed = true
		elif _armed and distance < DISPENSER_REACH:
			_armed = false
			_pop_elapsed = 0.0
			pops += 1
		return
	_pop_elapsed += delta
	var flight := minf(_pop_elapsed / POP_SECONDS, 1.0)
	sample.position = scenery.sample_cup + Vector3(0, POP_HEIGHT * 4.0 * flight * (1.0 - flight), 0)
	sample.rotation = Vector3(flight * TAU * 2.0, flight * TAU, 0)
	if flight >= 1.0:
		_pop_elapsed = -1.0
		sample.rotation = Vector3.ZERO


func _run_curios(delta: float) -> void:
	if _knock > 0.0:
		_knock = move_toward(_knock, 0.0, delta * 0.45)
		scenery.glass_material.set_shader_parameter("knock", _knock)
	if _kick_left > 0.0:
		_kick_left = maxf(0.0, _kick_left - delta)
		# Two lurches and a stop.
		var share := 1.0 - _kick_left / KICK_SECONDS
		_kicked += delta * KICK_TRAVEL / KICK_SECONDS * (2.0 if fposmod(share * 2.0, 1.0) < 0.5 else 0.0)
	if _flip_left > 0.0:
		_flip_left -= delta
		if _flip_left <= 0.0: scenery.accident_label.text = "000"
	if _card_left > 0.0:
		_card_left = maxf(0.0, _card_left - delta)
		var out := sin(PI * (1.0 - _card_left / CARD_SECONDS))
		_card.position = Scenery.PUNCH_AT + Vector3(0, -0.2 + 0.05 * out, 0.14 + 0.3 * out)
	if _vent_left > 0.0:
		_vent_left -= delta
		if _vent_left <= 0.0: _hide(_puffs)
		else: _blow(PUFF_SECONDS - _vent_left)
	if _shower_left > 0.0:
		_shower_left -= delta
		if _shower_left <= 0.0: _hide(_drops)
		else: _pour(SHOWER_SECONDS - _shower_left)


func _blow(elapsed: float) -> void:
	for index in PUFFS:
		var life := (elapsed - 0.07 * index) / 1.7
		if life <= 0.0 or life >= 1.0:
			_puffs.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Scenery.VENT_AT))
			continue
		var lean := Vector3(sin(index * 2.4) * 0.5, 0, cos(index * 1.9) * 0.3) * life
		var size := 0.5 + 1.6 * life
		_puffs.set_instance_transform(index, Transform3D(scenery.kit.view_basis * Basis.from_scale(Vector3.ONE * size), Scenery.VENT_AT + Vector3(0, 1.75 + 2.4 * sqrt(life), 0) + lean))
		_puffs.set_instance_color(index, Color(1, 1, 1, 1.0 - life))


func _pour(elapsed: float) -> void:
	for index in DROPS:
		var fall := fposmod(elapsed * 1.9 + _scatter(index * 1.7), 1.0)
		var angle := 2.4 * index
		var reach := 0.2 * sqrt(_scatter(index * 3.1)) * (0.7 + 0.7 * fall)
		_drops.set_instance_transform(index, Transform3D(Basis.IDENTITY, scenery.shower_head + Vector3(cos(angle) * reach, -2.35 * fall * fall, sin(angle) * reach)))


## Curios still answer with reduced motion, but only by changing state, never by moving.
func _settle_curios() -> void:
	if _knock > 0.0:
		_knock = 0.0
		scenery.glass_material.set_shader_parameter("knock", 0.0)
	if _vent_left > 0.0:
		_vent_left = 0.0
		_hide(_puffs)
	if _shower_left > 0.0:
		_shower_left = 0.0
		_hide(_drops)
	if _card_left > 0.0:
		_card_left = 0.0
		_card.position = Scenery.PUNCH_AT + Vector3(0, -0.2, 0.14)
	if _stir > 0.0:
		_stir = 0.0
		scenery.gutter_material.set_shader_parameter("stir", 0.0)
	if _flip_left > 0.0:
		_flip_left -= 1.0 / 60.0
		if _flip_left <= 0.0: scenery.accident_label.text = "000"


func _scatter(seed_value: float) -> float:
	return fposmod(sin(seed_value * 12.9898) * 43758.5453, 1.0)
