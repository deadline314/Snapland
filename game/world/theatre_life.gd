extends RefCounted
## Everything in the roster vault that moves. On the stage: the mainframe's two
## tape reels, which turn, and the lamps inside them, which keep watching the
## walker; the red curtain that draws open as the walker comes near; the follow
## spot nobody works. In the house: the seat numbers that light as the walker
## passes and go out behind. In the corridor: negatives that swing aside, prints
## that come up when somebody leans over the tray, the costumes on their rail.
## In the pit, one chair. On the dais, the wall of photographs that brightens
## round whoever stands at it, and blank cards that fall after a bow. Also the
## short fade between the two levels. Built once; nothing here is saved, and the
## reduced-motion pose is one still frame.

const Scenery := preload("res://game/world/theatre_scenery.gd")
const Props := preload("res://game/world/theatre_props.gd")
const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const BEAM := preload("res://game/world/cinema_beam.gdshader")
const POOL := preload("res://game/world/spot_pool.gdshader")
const FILM := preload("res://game/world/theatre_film.gdshader")
const PRINT := preload("res://game/world/theatre_print.gdshader")
const NUMBER := preload("res://game/world/theatre_number.gdshader")
const CURTAIN_SECONDS := 1.3
const SPOT_HEIGHT := 12.4
const SPOT_REACH := 15.0
const FLARE_SECONDS := 1.6
const SWING_SECONDS := 2.4
## The chair moves, waits to see whether anybody noticed, and is put back.
const STRIKE_SECONDS := 5.0
const CARD_SECONDS := 4.2
const CARDS := 34
const MARQUEE_SECONDS := 2.0
const ROUSE_SECONDS := 1.8
## The light that runs through the seats, 209 to 312, when the key is pressed.
const ROLL_SECONDS := 2.6
const SEAT_REACH := 1.9
const TRAY_REACH := 1.5
## The costumes on the rail, one per region, all of them washed grey by the years.
const COSTUME_COLORS := [Color("#7d5a4e"), Color("#4a5d6c"), Color("#7f5a62"), Color("#8a3d33"), Color("#6e3a36"),
	Color("#4c6072"), Color("#56604a"), Color("#5f5566"), Color("#6f7f86"), Color("#5a1b22")]
const CHAIR := Vector3(-5.5, 0.0, 2.35)
const SPOT_WARM := Color(1.0, 0.80, 0.68)

var world: Node3D
var scenery: Scenery
var curtains: Array[Node3D] = []
var reels: Array[Node3D] = []
var pupils: Array[Node3D] = []
var spot_rig: Node3D
var spot_beam: MeshInstance3D
var spot_light: SpotLight3D
var spot_pool: MeshInstance3D
var beam_material: ShaderMaterial
var pool_material: ShaderMaterial
var film_material: ShaderMaterial
var print_materials: Array[ShaderMaterial] = []
var costumes: Array[Node3D] = []
var chair: Node3D
var cards: MultiMeshInstance3D
var seats: MultiMeshInstance3D
var fade_layer: CanvasLayer
var fade_rect: ColorRect
var _open := 0.0
var _aim := Vector3.ZERO
var _flare := 0.0
var _swing := 0.0
var _swung := -1
var _strike := 0.0
var _cards := 0.0
var _marquee := 0.0
var _rouse := 0.0
var _roll := 0.0
var _evening := 0.0
var _time := 0.0
var _card_seeds := PackedVector3Array()
var _seat_glow := PackedFloat32Array()
var _developed := PackedFloat32Array([0.0, 0.0, 0.0])


func _init(owner: Node3D, theatre_scenery: Scenery) -> void:
	world = owner
	scenery = theatre_scenery


func build() -> void:
	_build_reels()
	_build_curtains()
	_build_spotlight()
	_build_costumes()
	_build_band()
	_build_cards()
	_build_seat_numbers()
	_build_darkroom()
	_aim = world.STAGE_CENTRE


func _cached(key: String, shader: Shader, moving := true) -> ShaderMaterial:
	var made := world.material_cache.get(key) as ShaderMaterial
	if made == null:
		made = ShaderMaterial.new()
		made.shader = shader
		world.material_cache[key] = made
		if moving: world.component_motion.register_shader(made)
	return made


func _drawn(parent: Node3D, mesh: Mesh, material: Material, title: String) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = title
	made.mesh = mesh
	made.material_override = material
	parent.add_child(made)
	world.mesh_count += 1
	return made


# --- The mainframe's eyes ----------------------------------------------------------

## Two reels of tape on the face of the machine, and behind each hub a lamp on a
## bracket that swings toward whoever is in the room.
func _build_reels() -> void:
	var mesh := Props.reel_mesh(Scenery.EYE_RADIUS)
	var lamp := Kit.Sculpt.new()
	lamp.tube(Vector3.ZERO, 0.2, 0.2, 0.06, Color.WHITE, 16, Basis(Vector3.RIGHT, PI * 0.5))
	var lamp_mesh := lamp.mesh()
	var light := world.material_cache.get("theatre:eye") as StandardMaterial3D
	if light == null:
		light = ColdKit.light_material(Color("#ff4a30"), 3.2)
		world.material_cache["theatre:eye"] = light
	for side: float in [-1.0, 1.0]:
		var at := Vector3(world.STAGE_CENTRE.x + side * Scenery.EYE_SPREAD, world.pad("stage").y + Scenery.EYE_HEIGHT, -8.98)
		var reel := Node3D.new()
		reel.name = "TheatreReel%d" % reels.size()
		reel.position = at
		world.add_child(reel)
		_drawn(reel, mesh, world._vertex_color_material("scenery-detail"), "Tape")
		reels.append(reel)
		var pupil := Node3D.new()
		pupil.name = "TheatrePupil%d" % pupils.size()
		pupil.position = at + Vector3(0, 0, 0.14)
		pupil.set_meta(&"rest", pupil.position)
		world.add_child(pupil)
		_drawn(pupil, lamp_mesh, light, "Lamp").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pupils.append(pupil)


## How far each pupil has turned toward the walker, for the test and the still pose.
func gaze() -> Vector3:
	return pupils[0].position - (pupils[0].get_meta(&"rest") as Vector3)


func _look(walker: Vector3, weight: float) -> void:
	for index in pupils.size():
		var rest: Vector3 = pupils[index].get_meta(&"rest")
		var toward := walker + Vector3(0, 0.9, 0) - rest
		var aim := rest + Vector3(clampf(toward.x * 0.07, -0.42, 0.42), clampf(toward.y * 0.16 - toward.z * 0.012, -0.36, 0.2), 0.0)
		pupils[index].position = pupils[index].position.lerp(aim, weight)


# --- Curtains -------------------------------------------------------------------

## Each half is a heavy drape of rounded folds hung from a pipe, its foot black
## with damp; it slides to its side of the opening and gathers its folds.
func _build_curtains() -> void:
	var y: float = world.pad("stage").y
	var height := 5.9
	var half: float = (world.CURTAIN_TO - world.CURTAIN_FROM) * 0.5
	var drape := Kit.Sculpt.new()
	var folds := 9
	for fold in folds:
		var x := (float(fold) + 0.5) / float(folds) * half
		var tone := Scenery.BLOOD.lightened(0.05).darkened(0.24 * float(fold % 2))
		drape.tube(Vector3(x, height * 0.5, 0.06 * float(fold % 2)), half / float(folds) * 0.62, half / float(folds) * 0.58, height, tone, 8)
		drape.tube(Vector3(x, 0.22, 0.06 * float(fold % 2)), half / float(folds) * 0.64, half / float(folds) * 0.63, 0.44 + 0.1 * (fold % 3), Scenery.SOOT, 8)
	drape.box(Vector3(half * 0.5, height + 0.04, 0), Vector3(half + 0.1, 0.08, 0.08), Scenery.IRON)
	var mesh := drape.mesh()
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "TheatreCurtain%d" % curtains.size()
		# Each half hangs from the outer edge of the opening; scaling its x gathers it there.
		pivot.position = Vector3(world.CURTAIN_FROM if side < 0.0 else world.CURTAIN_TO, y, world.CURTAIN_Z)
		pivot.scale.x = 1.0 if side < 0.0 else -1.0
		world.add_child(pivot)
		_drawn(pivot, mesh, scenery._painted(), "Drape")
		curtains.append(pivot)


## 0 shut, 1 drawn fully aside.
func curtain_open() -> float:
	return _open


## The curtain is open while the walker is on the stage, the dais or in the
## pit, or anywhere in the house within reach of the stage's front.
func wants_curtain_open(walker: Vector3) -> bool:
	if not world.is_below(walker.y): return false
	if world._area_id(walker) in ["stage", "bow", "pit"]: return true
	return Vector2(walker.x - world.STAGE_CENTRE.x, walker.z - (world.STAGE_CENTRE.z + 2.0)).length() < world.CURTAIN_REACH


func _pose_curtains() -> void:
	var gathered := lerpf(1.0, 0.13, _open)
	for index in curtains.size():
		curtains[index].scale.x = gathered * (1.0 if index == 0 else -1.0)


# --- Spotlight ---------------------------------------------------------------------

## A follow spot hung high over the front of the house: a dusty cone of light,
## the bright pool it throws and a real spot lamp in the theatre's lamp budget.
func _build_spotlight() -> void:
	spot_rig = Node3D.new()
	spot_rig.name = "TheatreSpotlight"
	spot_rig.position = Vector3(-9.3, world.FLOOR + SPOT_HEIGHT, 4.6)
	world.add_child(spot_rig)
	beam_material = _cached("theatre:beam", BEAM, false)
	beam_material.set_shader_parameter("tint", SPOT_WARM)
	beam_material.set_shader_parameter("strength", 0.10)
	beam_material.set_shader_parameter("fade_power", 0.6)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.14
	cone.bottom_radius = 1.25
	cone.height = SPOT_REACH
	cone.radial_segments = 14
	cone.cap_top = false
	cone.cap_bottom = false
	spot_beam = _drawn(spot_rig, cone, beam_material, "Beam")
	spot_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The cone's narrow end sits on the lamp and its axis follows the rig's aim.
	spot_beam.rotation.x = PI * 0.5
	spot_beam.position.z = -SPOT_REACH * 0.5
	var head := Kit.Sculpt.new()
	head.tube(Vector3(0, 0, 0.24), 0.2, 0.17, 0.6, Scenery.SOOT, 10, Basis(Vector3.RIGHT, PI * 0.5))
	head.tube(Vector3(0, 0, -0.08), 0.18, 0.18, 0.04, SPOT_WARM, 10, Basis(Vector3.RIGHT, PI * 0.5))
	head.box(Vector3(0, 0.42, 0.3), Vector3(0.08, 0.5, 0.08), Scenery.IRON)
	_drawn(spot_rig, head.mesh(), world._vertex_color_material("scenery-detail"), "Head")
	spot_light = SpotLight3D.new()
	spot_light.name = "Lamp"
	spot_light.light_color = SPOT_WARM
	spot_light.spot_range = SPOT_REACH + 7.0
	spot_light.spot_angle = 10.0
	spot_light.spot_attenuation = 0.35
	spot_light.light_energy = 0.0
	spot_light.set_meta(&"level", 6.6)
	spot_light.set_meta(&"always_shadow", true)
	spot_rig.add_child(spot_light)
	world.lamps.append(spot_light)
	pool_material = _cached("theatre:pool", POOL, false)
	pool_material.set_shader_parameter("pool_color", Color(1.0, 0.68, 0.52))
	pool_material.set_shader_parameter("intensity", 0.5)
	var disc := QuadMesh.new()
	disc.size = Vector2(3.0, 3.0)
	disc.orientation = PlaneMesh.FACE_Y
	spot_pool = world._mesh(disc, Vector3.ZERO, pool_material)
	spot_pool.name = "TheatreSpotPool"
	spot_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where the spot points: the walker on the stage or the dais, else the stage's middle.
func spot_target() -> Vector3:
	return _aim


func _aim_spot(target: Vector3) -> void:
	_aim = target
	var on := target + Vector3(0, 0.9, 0)
	spot_rig.look_at(world.to_global(on), Vector3.UP)
	# The cone ends where it lands: on the walker, or a little past the stage's middle.
	var reach := spot_rig.position.distance_to(on) + 0.7
	spot_beam.scale = Vector3(1.0, reach / SPOT_REACH, 1.0)
	spot_beam.position.z = -reach * 0.5
	spot_pool.position = target + Vector3(0, 0.05, 0)


# --- Costumes ----------------------------------------------------------------------

## Ten costumes on hangers along the rail, one per region, each on its own
## hook so the rummaged one can swing out, and one hanger with nothing on it.
func _build_costumes() -> void:
	var rail: Vector3 = world.COSTUME_RAIL
	for index in COSTUME_COLORS.size() + 1:
		var hook := Node3D.new()
		hook.name = "TheatreCostume%d" % index
		hook.position = rail + Vector3(0.02, 1.86, -1.13 + float(index) * 0.226)
		world.add_child(hook)
		var cloth := Kit.Sculpt.new()
		cloth.box(Vector3(0, -0.04, 0), Vector3(0.03, 0.12, 0.03), Scenery.ASH)
		cloth.box(Vector3(0, -0.12, 0), Vector3(0.05, 0.04, 0.42), Scenery.ASH)
		if index < COSTUME_COLORS.size():
			var tone: Color = COSTUME_COLORS[index]
			cloth.tube(Vector3(0, -0.6, 0), 0.2, 0.16, 0.9, tone, 8, Basis.from_scale(Vector3(0.45, 1.0, 1.0)))
			cloth.tube(Vector3(0, -1.2, 0), 0.32, 0.2, 0.4, tone.darkened(0.25), 8, Basis.from_scale(Vector3(0.45, 1.0, 1.0)))
			cloth.box(Vector3(0.1, -0.46, 0.04), Vector3(0.02, 0.1, 0.13), Scenery.PAPER)
		else:
			cloth.box(Vector3(0.03, -0.22, 0), Vector3(0.02, 0.14, 0.2), Scenery.PAPER)
		_drawn(hook, cloth.mesh(), scenery._painted(), "Cloth")
		costumes.append(hook)


func costume_swing() -> float:
	return costumes[maxi(_swung, 0)].rotation.z


# --- The pit --------------------------------------------------------------------------

## What the band left: a grand piano with its lid up and no strings, a drum kit
## under a sheet, a double bass. The chair in the corner is on its own.
func _build_band() -> void:
	var pit: Dictionary = world.pad("pit")
	var y: float = pit.y
	var kit := Kit.Sculpt.new()
	var piano := Vector3(-6.0, 0, 1.0)
	kit.box(piano + Vector3(0, 0.75, 0), Vector3(1.4, 0.3, 1.1), Scenery.SOOT)
	kit.tube(piano + Vector3(0.5, 0.75, -0.25), 0.62, 0.62, 0.3, Scenery.SOOT, 12)
	kit.box(piano + Vector3(-0.1, 1.25, -0.2), Vector3(1.3, 0.04, 1.0), Scenery.IRON, Basis(Vector3.BACK, 0.12) * Basis(Vector3.RIGHT, -0.6))
	for key in 12: kit.box(piano + Vector3(-0.66 + key * 0.083, 0.89, 0.5), Vector3(0.07, 0.04, 0.16), Scenery.PAPER if key not in [3, 4, 9] else Scenery.SOOT)
	for leg: Vector2 in [Vector2(-0.6, 0.45), Vector2(0.6, 0.45), Vector2(0.4, -0.6)]:
		kit.box(piano + Vector3(leg.x, 0.3, leg.y), Vector3(0.1, 0.6, 0.1), Scenery.SOOT)
	var drums := Vector3(-13.4, 0, 0.9)
	kit.tube(drums + Vector3(0, 0.36, 0), 0.38, 0.38, 0.5, Scenery.BONE.darkened(0.35), 12, Basis(Vector3.RIGHT, PI * 0.5))
	kit.tube(drums + Vector3(0, 0.36, 0.27), 0.3, 0.3, 0.02, Scenery.BLOOD, 12, Basis(Vector3.RIGHT, PI * 0.5))
	for tom: Vector3 in [Vector3(-0.5, 0.72, 0.1), Vector3(0.5, 0.7, 0.1), Vector3(0.0, 0.9, -0.1)]:
		kit.tube(drums + tom, 0.18, 0.18, 0.2, Scenery.BONE.darkened(0.45), 10)
	kit.tube(drums + Vector3(0.75, 1.1, -0.1), 0.26, 0.26, 0.02, Scenery.ASH, 10)
	kit.box(drums + Vector3(0.75, 0.55, -0.1), Vector3(0.03, 1.1, 0.03), Scenery.IRON)
	var bass := Vector3(-11.6, 0, 0.7)
	kit.tube(bass + Vector3(0, 0.75, 0), 0.32, 0.24, 1.0, Color("#4f332b"), 10, Basis.from_scale(Vector3(1.0, 1.0, 0.45)))
	kit.box(bass + Vector3(0, 1.6, 0.05), Vector3(0.08, 0.9, 0.06), Scenery.SOOT)
	kit.ball(bass + Vector3(0, 2.05, 0.05), 0.07, Color("#4f332b"), Color.TRANSPARENT, 6, 3)
	kit.box(bass + Vector3(0, 0.1, 0), Vector3(0.03, 0.2, 0.03), Scenery.IRON)
	var band := Node3D.new()
	band.name = "TheatreBand"
	band.position = Vector3(0, y, 0)
	world.add_child(band)
	_drawn(band, kit.mesh(), scenery._painted(), "Instruments")
	for spot: Vector3 in [piano, drums, bass]:
		world._kit_down.blocker(Vector3(spot.x, y + 1.0, spot.z), Vector3(1.4 if spot == piano else 0.9, 2.0, 1.2 if spot == piano else 0.8), 0.0, "bell")
	var made := Kit.Sculpt.new()
	made.box(Vector3(0, 0.44, 0), Vector3(0.44, 0.06, 0.42), Scenery.VELVET)
	made.box(Vector3(0.2, 0.78, 0), Vector3(0.05, 0.3, 0.42), Scenery.VELVET.darkened(0.15))
	for leg: Vector2 in [Vector2(-0.19, -0.18), Vector2(-0.19, 0.18), Vector2(0.2, -0.18), Vector2(0.2, 0.18)]:
		made.box(Vector3(leg.x, 0.22 if leg.x < 0.0 else 0.46, leg.y), Vector3(0.04, 0.44 if leg.x < 0.0 else 0.92, 0.04), Scenery.ASH)
	chair = Node3D.new()
	chair.name = "TheatreChair"
	chair.position = CHAIR + Vector3(0, y, 0)
	world.add_child(chair)
	_drawn(chair, made.mesh(), world._vertex_color_material("scenery-detail"), "Frame")


## How far the chair has moved from where it was left.
func chair_shift() -> float:
	return chair.position.x - CHAIR.x


## Out in one scrape, a long wait, then slowly back when nobody is looking at it.
func _pose_chair() -> void:
	var t := 1.0 - _strike / STRIKE_SECONDS
	var out := smoothstep(0.02, 0.12, t) * (1.0 - smoothstep(0.7, 1.0, t)) if _strike > 0.0 else 0.0
	chair.position.x = CHAIR.x + out * 0.52
	chair.rotation.y = out * -0.22


# --- Cards ------------------------------------------------------------------------------

func _build_cards() -> void:
	var card := Kit.Sculpt.new()
	card.sheet(Vector3(-0.085, 0, -0.11), Vector3(0.085, 0, -0.11), Vector3(0.085, 0, 0.11), Color.WHITE)
	card.sheet(Vector3(-0.085, 0, -0.11), Vector3(0.085, 0, 0.11), Vector3(-0.085, 0, 0.11), Color.WHITE)
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7103
	for index in CARDS:
		transforms.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		tints.append((Scenery.PAPER if index % 5 != 0 else Color("#b5231c")).srgb_to_linear())
		_card_seeds.append(Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(0.0, 1.0), rng.randf_range(-1.3, 1.6)))
	cards = world._multi_mesh(card.mesh(), world.PHOTO_SPOT, transforms, tints, world._vertex_color_material("theatre-cards"))
	cards.name = "TheatreCards"
	cards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cards.multimesh.custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 6, 4.4))
	cards.visible = false


func cards_falling() -> bool:
	return cards.visible


func _pose_cards() -> void:
	var t := 1.0 - _cards / CARD_SECONDS
	for index in CARDS:
		var seed := _card_seeds[index]
		var fall := clampf(t * 1.7 - seed.y * 0.5, 0.0, 1.0)
		var loose := 1.0 - fall
		var at := Vector3(seed.x + sin(t * 9.0 + seed.y * 6.0) * 0.25 * loose, 5.0 * loose + 0.03 + 0.002 * index, seed.z + cos(t * 7.0 + seed.x) * 0.2 * loose)
		var turn := Basis(Vector3.UP, fall * 6.0 + seed.x * 3.0) * Basis(Vector3.RIGHT, sin(t * 11.0 + seed.z) * 0.9 * minf(1.0, loose * 6.0))
		cards.multimesh.set_instance_transform(index, Transform3D(turn, at))


# --- Seats --------------------------------------------------------------------------------

## A number on the back of every seat, lit by whoever is walking past.
func _build_seat_numbers() -> void:
	var plate := QuadMesh.new()
	plate.size = Vector2(0.36, 0.216)
	var transforms: Array[Transform3D] = []
	var data: Array[Color] = []
	for index in scenery.seat_backs.size():
		transforms.append(Transform3D(Basis(Vector3.RIGHT, -0.12), scenery.seat_backs[index] + Vector3(0, 0.0, 0.012)))
		data.append(_seat_data(index, 0.0))
	_seat_glow.resize(scenery.seat_backs.size())
	seats = world._multi_mesh(plate, Vector3.ZERO, transforms, data, _cached("theatre:numbers", NUMBER, false))
	seats.name = "TheatreSeatNumbers"
	seats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _seat_data(index: int, glow: float) -> Color:
	var number := Scenery.SEAT_FIRST + index
	return Color(glow, float(number / 100) / 255.0, float(number % 100) / 255.0, 1.0)


## How brightly a seat's number burns; the last seat's never goes out.
func seat_glow(index: int) -> float:
	return _seat_glow[index]


func _light_seats(walker: Vector3, delta: float) -> void:
	var last := _seat_glow.size() - 1
	var front := (1.0 - _roll / ROLL_SECONDS) * float(last + 12) if _roll > 0.0 else -100.0
	for index in last + 1:
		var back := scenery.seat_backs[index]
		var goal := clampf(1.35 - Vector2(back.x - walker.x, back.z - walker.z).length() / SEAT_REACH, 0.0, 1.0)
		goal = maxf(goal, clampf(1.0 - absf(front - float(index)) / 6.0, 0.0, 1.0))
		if index == last: goal = 1.0
		var was := _seat_glow[index]
		if absf(goal - was) < 0.004: continue
		_seat_glow[index] = move_toward(was, goal, delta * (5.0 if goal > was else 0.7))
		seats.multimesh.set_instance_color(index, _seat_data(index, _seat_glow[index]))


# --- Darkroom -------------------------------------------------------------------------------

## Negatives pegged along the lines, and the two sheets in each developing tray.
func _build_darkroom() -> void:
	film_material = _cached("theatre:film", FILM)
	var strip := QuadMesh.new()
	strip.size = Vector2(0.15, 1.0)
	strip.subdivide_depth = 7
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	var y: float = world.FLOOR + 2.55
	# One line over the bench, two across the corridor where the way is wide.
	var lines := [[Vector3(-22.74, y, -1.7), Vector3(-22.74, y, 2.3), 15], [Vector3(-26.9, y, -8.5), Vector3(-22.6, y, -8.7), 14], [Vector3(-26.9, y, 4.7), Vector3(-22.6, y, 4.5), 13]]
	for line: Array in lines:
		var from: Vector3 = line[0]
		var to: Vector3 = line[1]
		world._kit_down.detail.box((from + to) * 0.5, Vector3(0.02, 0.02, from.distance_to(to)), Scenery.ASH, Basis.looking_at((to - from).normalized(), Vector3.UP))
		for index in int(line[2]):
			var number := tints.size()
			var long := 0.8 + 0.5 * Props.scatter(number * 1.9)
			var at := from.lerp(to, (index + 0.5) / float(line[2]))
			world._kit_down.detail.box(at + Vector3(0, -0.02, 0), Vector3(0.05, 0.09, 0.05), Scenery.PAPER)
			transforms.append(Transform3D(Basis(Vector3.UP, (Props.scatter(number) - 0.5) * 0.9) * Basis.from_scale(Vector3(1.0, long, 1.0)), at - Vector3(0, long * 0.5, 0)))
			tints.append(Color(float(number + 1) / 255.0, 0, 0, 1))
	var film: MultiMeshInstance3D = world._multi_mesh(strip, Vector3.ZERO, transforms, tints, film_material)
	film.name = "TheatreNegatives"
	film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	film.multimesh.custom_aabb = AABB(Vector3(-28, world.FLOOR + 0.8, -10), Vector3(7, 2.4, 16))
	for index in Scenery.TRAYS.size():
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.84, 0.54)
		sheet.orientation = PlaneMesh.FACE_Y
		var material := _cached("theatre:print%d" % index, PRINT)
		material.set_shader_parameter("tray", float(index))
		print_materials.append(material)
		var tray: MeshInstance3D = world._mesh(sheet, Vector3(-22.72, world.FLOOR + 0.855, Scenery.TRAYS[index]), material, false)
		tray.rotation.y = PI * 0.5
		tray.name = "TheatreTray%d" % index
		tray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func developed(index: int) -> float:
	return _developed[index]


func _develop(walker: Vector3, delta: float) -> void:
	for index in print_materials.size():
		var near := Vector2(walker.x + 22.72, walker.z - float(Scenery.TRAYS[index])).length() < TRAY_REACH
		var goal := 1.0 if near else 0.0
		if is_equal_approx(_developed[index], goal): continue
		_developed[index] = move_toward(_developed[index], goal, delta * (0.8 if near else 0.25))
		print_materials[index].set_shader_parameter("develop", _developed[index])


# --- Fade between the levels ---------------------------------------------------------

## A screen-wide black card the passage between the levels fades through.
func build_fade() -> void:
	fade_layer = CanvasLayer.new()
	fade_layer.name = "TheatreFade"
	fade_layer.layer = 40
	world.add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.03, 0.005, 0.01, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(fade_rect)
	fade_layer.visible = false


func set_fade(amount: float) -> void:
	fade_rect.color.a = amount
	fade_layer.visible = amount > 0.001


func fade_amount() -> float:
	return fade_rect.color.a if fade_layer.visible else 0.0


# --- Reactions ------------------------------------------------------------------------

func flash_marquee() -> void:
	_marquee = MARQUEE_SECONDS


func swing_costumes(index: int) -> void:
	_swung = index % COSTUME_COLORS.size()
	_swing = SWING_SECONDS


func strike_up() -> void:
	_strike = STRIKE_SECONDS


func flare_spotlight() -> void:
	_flare = FLARE_SECONDS


func shower_cards() -> void:
	_cards = CARD_SECONDS
	cards.visible = true


## Every lamp in the hall at once, and a light that runs along the seats.
func rouse() -> void:
	if world.reduced_motion: return
	_rouse = ROUSE_SECONDS
	_roll = ROLL_SECONDS


# --- Time -----------------------------------------------------------------------------

func apply_time_of_day(lamp_level: float) -> void:
	_evening = lamp_level
	_apply_flare()


func _apply_flare() -> void:
	beam_material.set_shader_parameter("strength", 0.10 + 0.26 * (_flare / FLARE_SECONDS))
	pool_material.set_shader_parameter("intensity", 0.5 + 0.5 * (_flare / FLARE_SECONDS))


func _apply_rouse() -> void:
	Props.rack_material(world).set_shader_parameter("roused", 1.0 if _rouse > 0.0 and fmod(_rouse, 0.6) > 0.18 else 0.0)


func animate(delta: float, walker: Vector3) -> void:
	_time += delta
	if _marquee > 0.0:
		_marquee = maxf(0.0, _marquee - delta)
		# The lamps outside blaze, stutter, then settle back to the hour's light.
		scenery.cold_up.set_night(maxf(_evening, 0.82 * _marquee / MARQUEE_SECONDS * (0.6 + 0.4 * sin(_time * 18.0))), 0.4)
	if not world.is_underground():
		_open = move_toward(_open, 0.0, delta / CURTAIN_SECONDS)
		return
	scenery.move_water(_time)
	beam_material.set_shader_parameter("motion", 1.0)
	# Curtains: open while the walker is near the front of the stage.
	_open = move_toward(_open, 1.0 if wants_curtain_open(walker) else 0.0, delta / CURTAIN_SECONDS)
	_pose_curtains()
	for index in reels.size(): reels[index].rotation.z = -_time * (0.55 if index == 0 else 0.42)
	_look(walker, minf(1.0, delta * 3.0))
	# The follow spot picks the walker up on the stage and the dais.
	var area: String = world._area_id(walker)
	_aim_spot(_aim.lerp(walker if area in ["stage", "bow"] else world.STAGE_CENTRE, minf(1.0, delta * 3.5)))
	if _flare > 0.0:
		_flare = maxf(0.0, _flare - delta)
		_apply_flare()
	if _rouse > 0.0:
		_rouse = maxf(0.0, _rouse - delta)
		_apply_rouse()
	_roll = maxf(0.0, _roll - delta)
	_light_seats(walker, delta)
	_develop(walker, delta)
	film_material.set_shader_parameter("walker", world.to_global(walker))
	_light_roster(walker)
	# Costumes sway a little on their own; the rummaged one swings out and settles.
	_swing = maxf(0.0, _swing - delta)
	for index in costumes.size():
		var sway := sin(_time * 1.3 + float(index) * 0.9) * 0.03
		if index == _swung and _swing > 0.0: sway += sin(_swing * 7.0) * 0.6 * (_swing / SWING_SECONDS)
		costumes[index].rotation.z = sway
	if _strike > 0.0:
		_strike = maxf(0.0, _strike - delta)
		_pose_chair()
	if _cards > 0.0:
		_cards = maxf(0.0, _cards - delta)
		_pose_cards()
		cards.visible = _cards > 0.0


## The photographs nearest the walker are the brightest.
func _light_roster(walker: Vector3) -> void:
	var from := Vector2(walker.x - Scenery.ROSTER.x, walker.z + 8.5)
	var near := clampf(1.6 - from.length() / 2.6, 0.0, 1.0) if world._area_id(walker) == "bow" else 0.0
	scenery.roster.set_shader_parameter("near", near)
	scenery.roster.set_shader_parameter("where", from.x / Scenery.ROSTER_SIZE.x + 0.5)


## One still frame: curtains where they belong, the spot on the stage's middle,
## reels, costumes and chair at rest, no cards, the dust in the beam held.
func hold_still() -> void:
	beam_material.set_shader_parameter("motion", 0.0)
	var walker: Vector3 = world.player_spot() if is_instance_valid(world.player) else world.ENTRY
	_open = 1.0 if wants_curtain_open(walker) else 0.0
	_pose_curtains()
	_aim_spot(world.STAGE_CENTRE)
	for index in pupils.size(): pupils[index].position = pupils[index].get_meta(&"rest")
	_flare = 0.0
	_apply_flare()
	_rouse = 0.0
	_roll = 0.0
	_apply_rouse()
	_swing = 0.0
	for hook in costumes: hook.rotation.z = 0.0
	_strike = 0.0
	_pose_chair()
	_cards = 0.0
	cards.visible = false
	_marquee = 0.0
	# Light that answers the walker is not motion: seats, prints and photographs still do.
	_light_seats(walker, 1.0)
	_develop(walker, 2.0)
	_light_roster(walker)
