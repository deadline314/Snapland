extends RefCounted
## Everything in the Starlight Cinema that never moves on its own. Seven years of
## the park's livestream were shot here, on concrete blocks in black water: a
## painted sky, a sun made of lamps, a premiere that is one sheet of plywood deep
## and a control room that watches all of it. Light only ever falls on the painted
## side; from anywhere else the set is timber and sandbags. cinema_life runs the
## screens, the lamps, the cameras and the flat that falls over.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/cinema_props.gd")
const Rig := preload("res://game/world/circus_props.gd")
const Pictures := preload("res://game/world/picture_batch.gd")
const Figures := preload("res://game/world/dummy_figures.gd")
const SetArt := preload("res://game/world/painted_set.gd")
const CHROMA := preload("res://game/world/cinema_chroma.gdshader")
const PAINTED := preload("res://game/world/painted_finish.gdshader")
const SKYCLOTH := preload("res://game/world/cinema_skycloth.gdshader")
## Floors are drawn a little wider than they can be walked, so feet never hang over water.
const LIP := 0.22
const CARPET_RED := Color("#7a2a2c")
## Where a light stands and which way it faces: x, z, yaw.
const FLOODS := [[-0.75, -12.25, 0.5], [-15.25, -9.2, 0.9], [-4.0, 0.8, -0.6], [4.8, 11.2, 2.7], [16.8, 10.0, -2.5], [4.95, -1.0, -1.2]]
const LAMP_POSTS: Array[Vector2] = [Vector2(-0.75, -12.25), Vector2(-15.25, -9.2), Vector2(-4.0, 0.8), Vector2(4.8, 11.2), Vector2(16.8, 10.0), Vector2(4.95, -1.0)]
## Area signposts: area id, x, z, and what the production calls the place.
const SIGNPOSTS := [["carpet", 8.0, -5.9, "鏡頭朝北"], ["cinema", -0.8, -8.9, "播出中 請安靜"], ["backlot", 5.0, 7.4, "背面不可入鏡"], ["stage", 9.4, 4.9, "藍色不要踩"]]
## The screen's picture: width, height and its bottom above the floor.
const SCREEN_WIDTH := 10.0
const SCREEN_HEIGHT := 4.4
const SCREEN_BOTTOM := 1.0
## Where the tape machine's lens is.
const LENS := Vector3(-9.6, 2.42, 1.86)
## Desk rows on the tiers, either side of the middle aisle: x from, x to.
const DESK_BLOCKS := [[-15.2, -10.2], [-8.6, -3.6]]
## Automatic flash rigs beside the carpet: x, z, facing yaw.
const FLASH_RIGS := [[4.6, -11.5, 0.5], [5.2, -7.3, 2.7], [16.8, -10.9, -0.6], [12.4, -6.6, 2.5]]
## Pedestal cameras that turn after a passer-by: x, z.
const CAMERAS: Array[Vector2] = [Vector2(-12.0, -10.7), Vector2(-6.6, -10.75), Vector2(12.95, -7.5), Vector2(0.9, -7.9), Vector2(14.5, 4.5)]
## The painted flats along the backlot street: x from, x to, height, look.
const FLATS := [[-13.3, -10.7, 3.8, "saloon"], [-10.6, -8.4, 3.6, "castle"], [-7.4, -3.8, 3.2, "gate"], [-3.6, 0.9, 4.2, "terrace"]]
const FLAT_Z := 6.55
## Where the stair from the control deck crosses the line of flats.
const STAIR_X := -5.6
## The sky behind the premiere: x from, x to, z, bottom and top.
const SKY_FROM := 7.4
const SKY_TO := 18.6
const SKY_Z := -14.5
const SKY_LOW := 0.1
const SKY_HIGH := 9.8
## The sun: seventeen lamps on a ring, and the tower that holds it.
const SUN := Vector3(10.0, 6.5, -13.1)
const SUN_RADIUS := 1.5
const MODEL := Vector3(12.3, 1.10, 9.3)
const LAUGH_BOX := Vector3(-4.7, 0.20, -12.15)

var world: Node3D
var kit: Kit
var cold: ColdKit
## Timber, steps and other large painted pieces.
var structure := Kit.Sculpt.new()
var painted: ShaderMaterial
var lot: SetArt
var castle: SetArt
var monitors: Pictures
var crowd: Figures
var sky: ShaderMaterial
var _blue: ShaderMaterial
var _blue_cloth: ShaderMaterial
var site_tags: Array[Label3D] = []
var floor_body: StaticBody3D
## Under the big screen: what is on air, and how many people are on file.
var caption: Label3D
var tally: Label3D
var flash_spots: Array[Vector3] = []
var camera_heads: Array[Vector3] = []
## What goes dark when someone throws the switch of the sun.
var sun_light: OmniLight3D
var sun_cone: MeshInstance3D
## The face of every studio lamp; the stage's own start at `stage_lamps_from`.
var lamp_faces: Array[Vector3] = []
var stage_lamps_from := 0


func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	kit.share_body = true
	cold = ColdKit.new(kit)
	lot = SetArt.new(kit, SetArt.CINEMA)
	castle = SetArt.new(kit, SetArt.CINEMA)
	monitors = Pictures.new(kit, "", Pictures.MONITOR)
	crowd = Figures.new(kit)


func build() -> void:
	painted = ShaderMaterial.new()
	painted.shader = PAINTED
	painted.set_shader_parameter("vertex_tint", true)
	world.material_cache["cinema:painted"] = painted
	# Chroma blue has to stay even whatever the light does, or the key fails.
	_blue = _flat_blue("cinema:blue-floor")
	_blue_cloth = _flat_blue("cinema:blue-cloth")
	floor_body = StaticBody3D.new()
	floor_body.name = "CinemaFloor"
	world.add_child(floor_body)
	for step: Callable in [_build_water, _build_blocks, _build_floors, _build_links, _build_carpet, _build_approach, _build_screen,
			_build_control_room, _build_deck, _build_sky, _build_sun, _build_premiere, _build_flash_rigs, _build_flats, _build_street,
			_build_stage, _build_floating, _build_signposts, _build_floods, _build_sites]:
		step.call()
		await world.build_pause()
	lot.finish()


func _flat_blue(key: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = CHROMA
	made.set_shader_parameter("folds", 1.0 if key.ends_with("cloth") else 0.0)
	world.material_cache[key] = made
	return made


## Draws the shared batches once life and curios have added theirs.
func commit() -> void:
	world._mesh(structure.mesh(), Vector3.ZERO, painted).name = "CinemaStructure"
	monitors.finish("CinemaMonitors")
	crowd.finish("CinemaExtras")


## The studio burns at every hour; after dark it is all there is to see by.
func apply_time_of_day(lamp_level: float) -> void:
	kit.set_glow(0.7 + lamp_level * 2.2)
	cold.set_night(lamp_level, 0.55)
	lot.set_lamps(0.35 + lamp_level * 0.65)
	castle.set_lamps(0.35 + lamp_level * 0.65)
	sky.set_shader_parameter("lamps", 0.26 + lamp_level * 0.16)
	for blue: ShaderMaterial in [_blue, _blue_cloth]: blue.set_shader_parameter("lamps", 0.30 + lamp_level * 0.22)


# --- Water and blocks -------------------------------------------------------------

## Standing alone the lot sits in open water past anything the camera shows; on
## the island the lagoon is the island's own sea.
func _build_water() -> void:
	if world.embedded_in != null: return
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 260)
	var empty: Array[Rect2] = []
	var sea: MeshInstance3D = world._mesh(plane, Vector3(0, world.WATER_Y, 0), kit.shore_water(empty, empty))
	sea.name = "CinemaLagoon"
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Cast concrete under every floor, with a tide mark and a kerb of old tyres.
func _build_blocks() -> void:
	var mud: Material = cold.painted("asphalt", Color("#4a4d4e"), 5.0)
	var banks: Array[Rect2] = [Rect2(-15.4, -14.0, 12.0, 1.8), Rect2(8.4, -14.6, 3.0, 1.9)]
	for entry: Dictionary in world.PADS: banks.append(entry.rect)
	for index in banks.size():
		# What the blocks were sunk into shows as a low skirt just under the surface.
		var silt: MeshInstance3D = kit.mound(banks[index].grow(0.1), world.SAND_Y - 0.36, 0.7, 0.9, mud, float(index) * 1.37)
		silt.name = "CinemaBlock%d" % index
		var rect := banks[index].grow(LIP * 0.6)
		cold.slab("concrete", Vector3(rect.get_center().x, -0.42, rect.get_center().y), Vector3(rect.size.x, 1.1, rect.size.y), Color("#6a6e70"))
		kit.detail.box(Vector3(rect.get_center().x, -0.30, rect.get_center().y), Vector3(rect.size.x + 0.03, 0.12, rect.size.y + 0.03), Color("#2a2f2c"))
		for tyre in int(rect.size.x / 2.6):
			var at := Vector3(rect.position.x + 1.3 + tyre * 2.6, -0.16, rect.end.y + 0.07)
			Rig.ring(kit.detail, Transform3D(Basis.IDENTITY, at), 0.26, Props.BLACK.lightened(0.05), 0.12, 10)


# --- Floors -----------------------------------------------------------------------

func _build_floors() -> void:
	var tops := {
		"marble": cold.painted("tile", Color("#848b92"), 3.0),
		"boards": cold.painted("plates", Color("#7f8a94"), 4.0),
		"tier": cold.painted("grate", Color("#7d8790"), 2.4),
		"street": cold.painted("asphalt", Color("#8b8e92"), 5.0),
		"planks": cold.painted("planks", Color("#857a6d"), 3.0),
		"stage": cold.painted("planks", Color("#5d646c"), 3.6),
	}
	for entry: Dictionary in world.PADS:
		var rect: Rect2 = (entry.rect as Rect2).grow(LIP)
		var y: float = entry.y
		kit.surface(tops[entry.top]).add(Vector3(rect.get_center().x, y - 0.05, rect.get_center().y), Vector3(rect.size.x, 0.1, rect.size.y))
		var body_height: float = y - 0.1 - world.SAND_Y + 0.15
		if body_height > 0.12:
			cold.slab("panel" if entry.top != "stage" else "corrugated", Vector3(rect.get_center().x, (y - 0.1 + world.SAND_Y - 0.15) * 0.5, rect.get_center().y),
				Vector3(rect.size.x - 0.06, body_height, rect.size.y - 0.06), Color("#3a4147"))
		_floor_body(entry.rect, y)
		# A steel angle all round, and yellow teeth where people step off.
		for side: float in [-1.0, 1.0]:
			kit.detail.box(Vector3(rect.get_center().x, y - 0.03, rect.get_center().y + side * rect.size.y * 0.5), Vector3(rect.size.x + 0.05, 0.1, 0.08), Props.IRON)
			kit.detail.box(Vector3(rect.get_center().x + side * rect.size.x * 0.5, y - 0.03, rect.get_center().y), Vector3(0.08, 0.1, rect.size.y + 0.05), Props.IRON)
	_paint_floors()


## One box per floor, matching the walkable rectangle.
func _floor_body(rect: Rect2, y: float) -> void:
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(rect.size.x, 0.3, rect.size.y)
	holder.shape = box
	holder.position = Vector3(rect.get_center().x, y - 0.15, rect.get_center().y)
	floor_body.add_child(holder)


## What the crew drew on the floors: marks, frame lines and the edge of the shot.
func _paint_floors() -> void:
	var trim := kit.detail
	var white := Color("#a7aeb1")
	var tape := Color("#c99a3a")
	# Plaza: the frame of the camera, and the stars that were glued on for the shot.
	var y: float = world.GROUND_Y
	for corner: Vector2 in [Vector2(-0.6, -6.3), Vector2(8.2, -6.3)]:
		var way := signf(3.8 - corner.x)
		Rig.paint_bar(trim, Vector3(corner.x + way * 0.45, y, corner.y), Vector2(0.9, 0.08), tape)
		Rig.paint_bar(trim, Vector3(corner.x, y, corner.y - 0.45), Vector2(0.08, 0.9), tape)
	Rig.paint_line(trim, Vector3(-0.6, y, -6.05), Vector3(8.2, y, -6.05), 0.05, tape, 0.35)
	for mark: Vector2 in [Vector2(1.2, -7.6), Vector2(3.4, -7.1), Vector2(7.6, -9.0), Vector2(0.4, -8.4), Vector2(4.3, -10.6)]: _cross(Vector3(mark.x, y, mark.y), tape, 0.2)
	# Front floor: a blue field taped down before the wall of light.
	kit.surface(_blue).add(Vector3(-9.0, y + 0.004, -11.6), Vector3(5.8, 0.012, 1.7))
	for step in 9: Rig.paint_bar(trim, Vector3(-14.6 + step * 1.6, y, -9.1), Vector2(0.7, 0.07), white.darkened(0.2))
	# Street: the paving is painted on for exactly as far as the shot reaches.
	var fake: Material = world._coastal_surface(4, 1.6, Color("#cbb58a"))
	for column in 19:
		var chance := ColdKit._chance(Vector3(column, 0, 3))
		var depth := 1.7 + 0.9 * chance
		kit.surface(fake).add(Vector3(-12.6 + column * 0.98, y + 0.005, 7.0 + depth * 0.5), Vector3(0.99, 0.014, depth))
	Rig.paint_line(trim, Vector3(-12.8, y, 9.95), Vector3(5.4, y, 9.95), 0.07, tape, 0.25)
	# Stage: tape marks for people who are added later.
	var stage: Dictionary = world.pad("stage")
	# Dolly track bends across the south half: two rails on sleepers, flush enough to step over.
	for index in 11:
		var turn := 0.95 - index * 0.19
		var out := Vector3(sin(turn), 0, cos(turn))
		var heart := Vector3(13.2, float(stage.y), 3.4) + out * 4.55
		if heart.x > 16.9 or heart.x < 9.3: continue
		trim.box(heart + Vector3(0, 0.02, 0), Vector3(0.16, 0.035, 0.86), Props.TIMBER, Basis(Vector3.UP, turn))
		if index == 10: continue
		for gauge: float in [-0.3, 0.3]:
			var next := turn - 0.19
			Rig.line(trim, heart + out * gauge + Vector3(0, 0.05, 0), Vector3(13.2, float(stage.y) + 0.05, 3.4) + Vector3(sin(next), 0, cos(next)) * (4.55 + gauge), Props.STEEL.lightened(0.15), 0.045)
	for index in 6:
		_cross(Vector3(9.9 + fposmod(index * 2.7, 6.0), float(stage.y), 3.0 + fposmod(index * 3.3, 6.6)), [tape, white, Props.TALLY.darkened(0.2)][index % 3], 0.18)
	Rig.paint_line(trim, Vector3(9.3, float(stage.y), 4.55), Vector3(14.0, float(stage.y), 4.55), 0.06, white, 0.3)
	# Cables that everyone steps over.
	for run: Array in [[Vector3(4.2, y, 6.4), Vector3(4.9, y, -5.6)], [Vector3(-3.4, y, -8.95), Vector3(8.3, y, -6.7)], [Vector3(-12.6, y, 11.3), Vector3(4.2, y, 10.9)]]:
		Rig.line(trim, run[0] + Vector3(0, 0.02, 0), run[1] + Vector3(0, 0.02, 0), Props.BLACK, 0.06)


func _cross(at: Vector3, paint: Color, size: float) -> void:
	Rig.paint_bar(kit.detail, at, Vector2(size * 2.0, 0.07), paint, 0.78)
	Rig.paint_bar(kit.detail, at, Vector2(size * 2.0, 0.07), paint, -0.78)


# --- Slopes -----------------------------------------------------------------------

func _build_links() -> void:
	for link: Dictionary in world.links():
		var a: Vector2 = link.a
		var b: Vector2 = link.b
		var from := Vector3(a.x, link.ya, a.y)
		var to := Vector3(b.x, link.yb, b.y)
		var along := (to - from).normalized()
		var across := Vector3(along.z, 0, -along.x).normalized()
		var up := along.cross(across)
		var length := from.distance_to(to)
		var width: float = link.width
		# The walker rides a smooth slope; the treads drawn on it read as steps.
		var holder := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(width, 0.3, length)
		holder.shape = box
		holder.transform = Transform3D(Basis(across, up, along), (from + to) * 0.5 - up * 0.15)
		floor_body.add_child(holder)
		match String(link.kind):
			"carpet": _carpet_ramp(from, to, across, width)
			"tiers": _steps(from, to, across, width, 0.4, [Color("#5b646a"), Color("#525a60")], Props.IRON, false)
			"gantry": _gantry(from, to, across, width)
			_:
				_steps(from, to, across, width, 0.45, [Color("#6a7278"), Color("#60686e")], Props.IRON, true)
				_rails(from, to, across, width)


## Steps drawn on a slope: each tread's middle lies on the walking surface.
## `stilts` stands the flight on posts down into the water.
func _steps(from: Vector3, to: Vector3, across: Vector3, width: float, tread: float, tones: Array, riser: Color, stilts: bool) -> void:
	var length := Vector2(to.x - from.x, to.z - from.z).length()
	var count := maxi(2, roundi(length / tread))
	var flat := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	var yaw := Basis(Vector3.UP, atan2(flat.x, flat.z))
	var step_length := length / float(count)
	var rise := (to.y - from.y) / float(count)
	for index in count:
		var middle := from.lerp(to, (float(index) + 0.5) / float(count))
		structure.box(middle - Vector3(0, 0.1, 0), Vector3(width, 0.2, step_length + 0.02), tones[index % tones.size()], yaw)
		var low_edge := middle - flat * step_length * 0.5 * signf(rise)
		structure.box(low_edge + Vector3(0, -absf(rise) * 0.5 - 0.02, 0), Vector3(width - 0.04, absf(rise) + 0.04, 0.05), riser, yaw)
		kit.detail.box(low_edge + Vector3(0, 0.0, 0), Vector3(width - 0.1, 0.03, 0.06), ColdKit.HAZARD.darkened(0.35) if index % 2 == 0 else Props.BLACK, yaw)
		if stilts: continue
		var drop: float = middle.y - 0.2 - world.SAND_Y + 0.1
		if drop > 0.05: structure.box(Vector3(middle.x, world.SAND_Y - 0.1 + drop * 0.5, middle.z), Vector3(width, drop, step_length + 0.02), Color("#4a5055"), yaw)
	if not stilts: return
	for side: float in [-1.0, 1.0]:
		var edge := across * side * (width * 0.5 + 0.04)
		Rig.line(kit.detail, from + edge - Vector3(0, 0.16, 0), to + edge - Vector3(0, 0.16, 0), Props.IRON, 0.2)
		for post in maxi(2, int(length / 1.8) + 1):
			var at := from.lerp(to, float(post) / float(maxi(1, int(length / 1.8)))) + edge
			_pile(Vector3(at.x, at.y - 0.25, at.z))


## A steel post from just under a walkway down into the water.
func _pile(top: Vector3) -> void:
	var bottom: float = world.WATER_Y - 0.5
	var height: float = top.y - bottom
	if height > 0.1: kit.posts().add(Vector3(top.x, bottom + height * 0.5, top.z), Vector3(0.14, height, 0.14), Basis.IDENTITY, Props.IRON)


func _rails(from: Vector3, to: Vector3, across: Vector3, width: float) -> void:
	var length := from.distance_to(to)
	var count := maxi(1, int(length / 1.2))
	for side: float in [-1.0, 1.0]:
		var edge := across * side * (width * 0.5 - 0.06)
		for index in count + 1:
			kit.posts().add(from.lerp(to, float(index) / float(count)) + edge + Vector3(0, 0.45, 0), Vector3(0.06, 0.9, 0.06), Basis.IDENTITY, Props.STEEL)
		for height: float in [0.9, 0.48]: Rig.line(kit.detail, from + edge + Vector3(0, height, 0), to + edge + Vector3(0, height, 0), Props.STEEL.lightened(0.08), 0.05)


## The premiere ramp. The runner is chroma blue: red is put in afterwards.
func _carpet_ramp(from: Vector3, to: Vector3, across: Vector3, width: float) -> void:
	var span := to - from
	var look := Basis.looking_at(span.normalized(), Vector3.UP)
	var middle := (from + to) * 0.5
	structure.box(middle - look.y * 0.12, Vector3(width, 0.24, span.length() + 0.12), Color("#5a6066"), look)
	kit.surface(_blue).add(middle + look.y * 0.012, Vector3(width * 0.62, 0.03, span.length() + 0.08), look)
	for side: float in [-1.0, 1.0]:
		structure.box(middle + across * side * 0.84 + look.y * 0.014, Vector3(0.05, 0.03, span.length() + 0.10), Color("#c9c4b4"), look)
		for t: float in [0.16, 0.84]: _pile(from.lerp(to, t) + across * side * (width * 0.5 - 0.19) - Vector3.UP * 0.15)
	# Crowd barriers of black pipe, with one plastic rope left.
	_rails(from, to, across, width)


## The lighting gantry: a grated walkway with lamps hung off its west rail.
func _gantry(from: Vector3, to: Vector3, across: Vector3, width: float) -> void:
	var span := to - from
	var look := Basis.looking_at(span.normalized(), Vector3.UP)
	kit.surface(cold.painted("grate", Color("#7d8790"), 2.4)).add((from + to) * 0.5 - Vector3(0, 0.05, 0), Vector3(width, 0.1, span.length() + 0.2), look)
	for side: float in [-1.0, 1.0]:
		var edge := across * side * (width * 0.5)
		structure.box((from + to) * 0.5 + edge - Vector3(0, 0.28, 0), Vector3(0.08, 0.36, span.length()), Props.IRON, look)
	_rails(from, to, across, width + 0.1)
	for leg in int(span.length() / 2.4) + 1:
		for side: float in [-1.0, 1.0]:
			_pile(from.lerp(to, float(leg) / floorf(span.length() / 2.4)) + across * side * (width * 0.5 - 0.1) - Vector3(0, 0.15, 0))
	for index in 5: Props.par_can(cold, from.lerp(to, 0.14 + float(index) * 0.18) - across * (width * 0.5 + 0.2) + Vector3(0, 0.75, 0), Vector3(-1.0, -0.8, 0.15), 0.26)


## The runner across the plaza and the terrace. Only the last metre before the
## doors has been painted red, as a colour sample.
func _build_carpet() -> void:
	var plaza_y: float = world.GROUND_Y + 0.008
	var terrace_y: float = float(world.pad("premiere").y) + 0.008
	var blue: Kit.Batch = kit.surface(_blue)
	for run: Array in [[Vector3(1.8, plaza_y, -9.3), Vector3(8.7, plaza_y, -9.3)], [Vector3(11.5, terrace_y, -9.3), Vector3(15.2, terrace_y, -9.3)], [Vector3(14.4, terrace_y, -10.1), Vector3(14.4, terrace_y, -11.5)]]:
		var from: Vector3 = run[0]
		var to: Vector3 = run[1]
		var span := to - from
		var look := Basis.looking_at(span.normalized(), Vector3.UP)
		var across := Vector3(span.z, 0, -span.x).normalized()
		blue.add((from + to) * 0.5, Vector3(1.6, 0.018, span.length()), look)
		for side: float in [-1.0, 1.0]: structure.box((from + to) * 0.5 + across * side * 0.82, Vector3(0.05, 0.022, span.length()), Color("#c9c4b4"), look)
	structure.box(Vector3(14.4, terrace_y, -12.0), Vector3(1.6, 0.02, 1.0), CARPET_RED)
	# From the pier people walk in on bare tile, past the arrow for the talent.
	for arrow in 3: Rig.paint_bar(kit.detail, Vector3(2.6, world.GROUND_Y, -12.0 + arrow * 0.7), Vector2(0.14, 0.45), Color("#a7aeb1"))


# --- Approach ---------------------------------------------------------------------

## A grated service pier. At its foot a lamp truss crosses overhead from the big
## screen to the sun, and carries the name.
func _build_approach() -> void:
	var path_rect: Rect2 = Rect2(0.6, -22.0, 4.0, 10.2) if world.embedded_in == null else world._site.approach
	var top_y: float = float(world._site.get("approach_y", 0.19)) if world.embedded_in != null else 0.19
	var deck := Rect2(path_rect.position + Vector2(0.15, 0.4), path_rect.size - Vector2(0.3, 0.6))
	kit.surface(cold.painted("grate", Color("#7d8790"), 2.4)).add(Vector3(deck.get_center().x, top_y - 0.06, deck.get_center().y), Vector3(deck.size.x, 0.12, deck.size.y))
	var count := int(deck.size.y / 1.6)
	for side: float in [-1.0, 1.0]:
		var x := deck.get_center().x + side * (deck.size.x * 0.5 - 0.08)
		for index in count + 1: _pile(Vector3(x, top_y - 0.1, deck.position.y + 0.3 + float(index) * (deck.size.y - 0.6) / float(count)))
		for index in count + 1:
			var z := deck.position.y + 0.3 + float(index) * (deck.size.y - 0.6) / float(count)
			kit.posts().add(Vector3(x, top_y + 0.46, z), Vector3(0.07, 0.92, 0.07), Basis.IDENTITY, Props.STEEL)
			if index % 2 == 0: cold.led(Vector3(x, top_y + 0.99, z), Vector3(0.09, 0.09, 0.09), Props.TALLY if index % 4 == 0 else Props.TUNGSTEN)
		for height: float in [0.9, 0.46]: kit.detail.box(Vector3(x, top_y + height, deck.get_center().y), Vector3(0.05, 0.05, deck.size.y - 0.6), Props.STEEL)
	# The long truss: three towers, seven lamps, one name.
	var beam_z := -13.35
	var beam_y := 5.7
	for x: float in [-0.55, 5.7]:
		cold.slab("concrete", Vector3(x, -0.1, beam_z), Vector3(1.0, 0.9, 1.0), Color("#6a6e70"))
		Rig.truss(kit.detail, Vector3(x, 0.3, beam_z), Vector3(x, beam_y, beam_z), 0.42, Props.IRON.lightened(0.05))
	Rig.truss(kit.detail, Vector3(-4.0, beam_y, beam_z), Vector3(9.4, beam_y, beam_z), 0.5, Props.IRON.lightened(0.05))
	for lamp in 8:
		if lamp in [3, 4]: continue
		Props.par_can(cold, Vector3(-3.0 + lamp * 1.62, beam_y - 0.42, beam_z + 0.1), Vector3(0.1 * (4 - lamp), -1.0, 0.75), 0.42)
	var board := Vector3(2.6, beam_y - 0.95, beam_z + 0.2)
	kit.detail.box(board, Vector3(3.7, 0.98, 0.12), Props.BLACK)
	for side: float in [-1.0, 1.0]: Rig.line(kit.detail, board + Vector3(side * 1.5, 0.4, 0), board + Vector3(side * 1.5, 1.0, 0), Props.STEEL, 0.05)
	cold.led(board + Vector3(0, -0.42, 0.07), Vector3(3.4, 0.04, 0.02), Props.CHROMA.lightened(0.3))
	_sign("星光影城", board + Vector3(0, 0.1, 0.075), 44, 0.0125, Color("#ffd9a0")).name = "CinemaPierSign"
	_sign("第 2 攝影棚　拍攝中", board + Vector3(0, -0.29, 0.075), 26, 0.0072, Color("#c9d3da"))
	# The crowd that waves at every arrival stands on three risers beside the pier.
	for row in 3:
		cold.slab("planks", Vector3(7.1, 0.12 + row * 0.18, -13.25 - row * 0.52), Vector3(2.5, 0.5 + row * 0.36, 0.5), Props.TIMBER)
		for person in 5: crowd.standee(Vector3(6.05 + person * 0.5 + 0.22 * (row % 2), 0.38 + row * 0.36, -13.2 - row * 0.52), 0.92 + 0.08 * ColdKit._chance(Vector3(person, row, 2)), 0.0, person + row * 3)


## Lettering that lies in the plane of its board.
func _sign(text: String, at: Vector3, size: int, pixel: float, ink: Color, yaw := 0.0) -> Label3D:
	var label: Label3D = world._label(text, at, size, ink)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.basis = Basis(Vector3.UP, yaw)
	label.pixel_size = pixel
	label.outline_size = 0
	label.visibility_range_end = 0.0
	return label


# --- Control room -----------------------------------------------------------------

## The wall of light: what the outside world sees of the park, live from a tape.
func _build_screen() -> void:
	var base: Vector3 = world.SCREEN
	var half := SCREEN_WIDTH * 0.5
	var top := SCREEN_BOTTOM + SCREEN_HEIGHT
	var trim := kit.detail
	for side: float in [-1.0, 1.0]:
		var tower := base + Vector3(side * (half + 0.55), 0, -0.1)
		trim.box(tower + Vector3(0, 0.2, 0), Vector3(1.0, 0.4, 0.9), Props.IRON)
		for depth: float in [-0.22, 0.22]: Rig.truss(trim, tower + Vector3(0, 0.3, depth), tower + Vector3(0, top + 1.5, depth), 0.6, Props.IRON.lightened(0.06))
		# Line arrays: the applause comes from here.
		for box in 5: trim.box(tower + Vector3(side * 0.05, top + 0.7 - box * 0.42, 0.5), Vector3(0.62, 0.36, 0.36), Props.BLACK.lightened(0.03 * (box % 2)), Basis(Vector3.RIGHT, 0.07 * box))
		kit.blocker(tower + Vector3(0, 1.0, 0.2), Vector3(1.2, 2.0, 1.2), 0.0, "flash")
	Rig.truss(trim, base + Vector3(-half - 0.6, top + 1.2, 0), base + Vector3(half + 0.6, top + 1.2, 0), 0.5, Props.IRON.lightened(0.06))
	var middle := base + Vector3(0, SCREEN_BOTTOM + SCREEN_HEIGHT * 0.5, 0)
	trim.box(middle + Vector3(0, 0, -0.16), Vector3(SCREEN_WIDTH + 0.36, SCREEN_HEIGHT + 0.36, 0.24), Props.BLACK)
	for edge: float in [-1.0, 1.0]:
		trim.box(middle + Vector3(0, edge * (SCREEN_HEIGHT * 0.5 + 0.09), 0.0), Vector3(SCREEN_WIDTH + 0.36, 0.18, 0.1), Props.IRON)
		trim.box(middle + Vector3(edge * (half + 0.09), 0, 0.0), Vector3(0.18, SCREEN_HEIGHT + 0.36, 0.1), Props.IRON)
	# Raking steel holds it up from behind.
	for brace in 4: Rig.line(trim, base + Vector3(-half + 1.2 + brace * (SCREEN_WIDTH - 2.4) / 3.0, 0.1, -0.85), base + Vector3(-half + 1.2 + brace * (SCREEN_WIDTH - 2.4) / 3.0, top, -0.25), Props.STEEL, 0.12)
	# The strip below: what is on air and who is in it.
	trim.box(base + Vector3(0, 0.62, 0.02), Vector3(SCREEN_WIDTH + 0.36, 0.5, 0.14), Props.BLACK)
	cold.led(base + Vector3(-half + 0.16, 0.62, 0.1), Vector3(0.18, 0.18, 0.02), Props.TALLY, Basis.IDENTITY, 0.75)
	caption = _sign("直播　12:00　晴", base + Vector3(-half + 2.0, 0.62, 0.1), 30, 0.0118, Color("#ffd9a0"))
	tally = _sign("在冊 全員", base + Vector3(half - 2.3, 0.62, 0.1), 30, 0.0118, Color("#ffd9a0"))
	_sign("第 2557 版", base + Vector3(-0.1, 0.62, 0.1), 30, 0.0118, Color("#8fa3b0"))
	# Preview monitors stacked on either tower leg.
	for side: float in [-1.0, 1.0]:
		for row in 3:
			var at := base + Vector3(side * (half + 0.62), 1.15 + row * 0.86, 0.56)
			trim.box(at - Vector3(0, 0, 0.07), Vector3(1.08, 0.76, 0.14), Props.BLACK)
			monitors.pane(at + Vector3(0, 0, 0.01), Vector2(0.94, 0.62), Basis.IDENTITY, Props.PHOSPHOR if row != 1 else Props.TUNGSTEN, [0.3, 0.7, 0.05][(row + int(side + 1.0)) % 3])
	kit.blocker(base + Vector3(0, 1.0, -0.2), Vector3(SCREEN_WIDTH + 2.2, 2.0, 0.6), 0.0, "film")
	for lamp in 5: Props.par_can(cold, base + Vector3(-4.0 + lamp * 2.0, top + 0.72, 0.32), Vector3(0, -1.0, 1.3), 0.4, Props.TUNGSTEN)


## Two tiers of desks where the seats used to be. Nobody has clocked out.
func _build_control_room() -> void:
	var chairs := kit.batch("cinema-chairs", Props.chair_mesh(), world._vertex_color_material("scenery-detail"))
	var row := 0
	for tier_id: String in ["tier1", "tier2"]:
		var tier: Dictionary = world.pad(tier_id)
		var y: float = tier.y
		var z := (tier.rect as Rect2).position.y + 0.42
		for block: Array in DESK_BLOCKS:
			var from: float = block[0]
			var to: float = block[1]
			Props.desk(cold, monitors, Vector3((from + to) * 0.5, y, z), to - from - 0.1, row)
			for seat in 4:
				var x := from + (seat + 0.5) * (to - from) / 4.0
				var chance := ColdKit._chance(Vector3(x, 0, z))
				if chance < 0.16: continue
				chairs.add(Vector3(x + (chance - 0.5) * 0.3, y, z + 0.5), Vector3.ONE, Basis(Vector3.UP, (chance - 0.5) * 1.5), Color.WHITE)
				if chance > 0.72: crowd.bust(Vector3(x + (chance - 0.5) * 0.3, y + 0.46, z + 0.42), 0.86, PI, seat + row * 2)
				# A cup, a script, a lit cigarette nobody holds.
				kit.detail.tube(Vector3(x + 0.3, y + 0.86, z + 0.18), 0.045, 0.035, 0.11, Props.PAPER, 7)
				kit.detail.box(Vector3(x - 0.18, y + 0.815, z + 0.22), Vector3(0.22, 0.02, 0.28), Props.PAPER.darkened(0.1), Basis(Vector3.UP, chance))
			kit.blocker(Vector3((from + to) * 0.5, y + 1.0, z + 0.02), Vector3(to - from + 0.1, 2.0, 1.0), 0.0, "screen")
			row += 1
	# Studio cameras watch the wall instead of the park.
	for spot: Vector2 in CAMERAS:
		var ground := Vector3(spot.x, world.floor_height(spot), spot.y)
		camera_heads.append(Props.pedestal(kit.detail, ground))
		kit.contact(ground, 1.1, 1.0)
		kit.blocker(ground + Vector3(0, 1.0, 0), Vector3(0.76, 2.0, 0.76), 0.0, "cable")
	# The box that laughs and claps, with its sign.
	var trim := kit.detail
	cold.slab("panel", LAUGH_BOX + Vector3(0, 0.62, 0), Vector3(1.15, 1.24, 0.6), Color("#5b5348"))
	trim.box(LAUGH_BOX + Vector3(0, 1.3, 0), Vector3(1.22, 0.1, 0.66), Props.IRON)
	for index in 2: trim.tube(LAUGH_BOX + Vector3(-0.3 + index * 0.34, 0.88, 0.31), 0.14, 0.14, 0.04, Props.BLACK, 12, Basis(Vector3.RIGHT, PI * 0.5))
	for slot in 5: trim.box(LAUGH_BOX + Vector3(0, 0.26 + slot * 0.07, 0.31), Vector3(0.8, 0.03, 0.02), Props.BLACK)
	for side: float in [-1.0, 1.0]: trim.box(LAUGH_BOX + Vector3(side * 0.5, 1.72, 0), Vector3(0.06, 0.8, 0.06), Props.STEEL)
	trim.box(LAUGH_BOX + Vector3(0, 2.18, 0), Vector3(1.5, 0.46, 0.16), Props.BLACK)
	kit.contact(LAUGH_BOX, 1.6, 1.1)
	kit.blocker(LAUGH_BOX + Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 0.66), 0.0, "bell")


## The deck over the desks: the tape machine under its canopy, racks and a dish.
func _build_deck() -> void:
	var at: Vector3 = world.PROJECTOR
	var trim := kit.detail
	kit.contact(at, 2.68, 1.98)
	Props.flight_case(cold, at, Vector3(1.3, 0.72, 0.9), 0.0, Props.IRON.lightened(0.05))
	trim.box(at + Vector3(0, 1.12, 0), Vector3(1.1, 0.56, 0.62), Color("#47535b"))
	trim.box(at + Vector3(0, 1.42, 0), Vector3(1.14, 0.06, 0.66), Props.BLACK)
	trim.box(at + Vector3(0, 1.62, -0.05), Vector3(1.3, 0.62, 0.12), Props.BLACK.lightened(0.05))
	trim.tube(LENS + Vector3(0, 0, 0.22), 0.13, 0.17, 0.34, Props.BLACK, 11, Basis(Vector3.RIGHT, PI * 0.5))
	cold.led(LENS, Vector3(0.18, 0.18, 0.03), Color("#e4efff"))
	for key in 6: cold.led(at + Vector3(-0.4 + key * 0.16, 1.0, 0.32), Vector3(0.09, 0.05, 0.02), Props.TALLY if key == 0 else Props.PHOSPHOR.darkened(0.2 * float(key % 3)))
	# Canopy: four pipes and a sheet of corrugated iron.
	for corner: Vector2 in [Vector2(-0.95, -0.75), Vector2(0.95, -0.75), Vector2(-0.95, 0.85), Vector2(0.95, 0.85)]:
		kit.posts().add(at + Vector3(corner.x, 1.4, corner.y), Vector3(0.07, 2.8, 0.07), Basis.IDENTITY, Props.STEEL)
	cold.slab("corrugated", at + Vector3(0, 2.86, 0.05), Vector3(2.3, 0.08, 2.0), Color("#565f66"))
	kit.blocker(at + Vector3(0, 1.0, 0), Vector3(1.4, 2.0, 1.0), 0.0, "film")
	# Seven years of the same day, boxed by month.
	for stack: Array in [[-14.05, 2.7, 0.0], [-13.2, 2.85, 0.12]]:
		var rack := Vector3(float(stack[0]), at.y, float(stack[1]))
		var turn := Basis(Vector3.UP, float(stack[2]))
		trim.box(rack + Vector3(0, 0.8, 0), Vector3(0.78, 1.6, 0.42), Props.BLACK, turn)
		for shelf in 4:
			for tape in 7: trim.box(rack + turn * Vector3(-0.3 + tape * 0.1, 0.28 + shelf * 0.38, 0.2), Vector3(0.075, 0.27, 0.05), Props.CHROMA_DIM if (tape * 3 + shelf) % 5 == 0 else Props.PAPER.darkened(0.1 * float((tape + shelf) % 4)), turn)
		kit.blocker(rack + Vector3(0, 0.9, 0), Vector3(0.8, 1.8, 0.46), 0.0, "film")
		kit.contact(rack, 1.1, 0.8)
	Props.dish(cold, Vector3(-17.0, -0.3, 0.6), 1.7, 0.7)
	cold.container(Vector3(-17.3, -0.05, -5.6), 4.4, Props.CHROMA_DIM.darkened(0.25), PI * 0.5, false)
	cold.slab("concrete", Vector3(-17.3, -0.5, -5.6), Vector3(2.8, 0.9, 5.0), Color("#6a6e70"))
	cold.neon_frame(Vector3(-16.1, 1.5, -5.6), Vector2(1.6, 0.6), Props.TALLY, PI * 0.5, 0.7)
	cold.cable(Vector3(-17.0, 2.0, 0.6), Vector3(-15.4, 6.6, -13.1), 1.0)


# --- Sky, sun and premiere ----------------------------------------------------------

## Four drops of painted canvas laced side by side, taller than the building.
func _build_sky() -> void:
	const DROPS := 5
	const COLUMNS := 6
	sky = ShaderMaterial.new()
	sky.shader = SKYCLOTH
	sky.set_shader_parameter("sun", Vector3(SUN.x, SUN.y, SKY_Z))
	world.material_cache["cinema:sky"] = sky
	world.component_motion.register_shader(sky)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(across: float, down: float) -> void:
		# The ends wrap toward the camera a little, so the cloth reads as hung.
		var x := lerpf(SKY_FROM, SKY_TO, across / DROPS)
		var curl := pow(absf(across / DROPS - 0.5) * 2.0, 3.0) * 0.9
		tool.set_color(Color(1.0 - smoothstep(0.25, 1.0, down), 0, 0))
		tool.set_uv(Vector2(across, down))
		tool.set_normal(Vector3(0, 0, 1))
		tool.add_vertex(Vector3(x, lerpf(SKY_HIGH, SKY_LOW, down) - 0.12 * sin(fposmod(across, 1.0) * PI) * (1.0 - down), SKY_Z + curl))
	for column in DROPS * COLUMNS:
		for row in 6:
			var a := float(column) / COLUMNS
			var b := float(column + 1) / COLUMNS
			var c := row / 6.0
			var d := (row + 1) / 6.0
			for corner: Vector2 in [Vector2(a, c), Vector2(b, c), Vector2(b, d), Vector2(a, c), Vector2(b, d), Vector2(a, d)]: point.call(corner.x, corner.y)
	var cloth: MeshInstance3D = world._mesh(tool.commit(), Vector3.ZERO, sky)
	cloth.name = "CinemaSkyCloth"
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	# The pipe it hangs from, on three towers.
	Rig.truss(kit.detail, Vector3(SKY_FROM - 0.2, SKY_HIGH + 0.3, SKY_Z), Vector3(SKY_TO + 0.2, SKY_HIGH + 0.3, SKY_Z), 0.46, Props.IRON.lightened(0.05))
	for x: float in [SKY_FROM - 0.2, SKY_TO + 0.1]: Rig.truss(kit.detail, Vector3(x, 0.0, SKY_Z), Vector3(x, SKY_HIGH + 0.3, SKY_Z), 0.46, Props.IRON)
	for hook in 21: kit.detail.box(Vector3(lerpf(SKY_FROM, SKY_TO, hook / 20.0), SKY_HIGH + 0.03, SKY_Z), Vector3(0.05, 0.22, 0.05), Props.STEEL)


## The noon sun. It has stood at the same height for seven years.
func _build_sun() -> void:
	var trim := kit.detail
	var aim := Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, 0.42)
	for depth: float in [-0.3, 0.3]: Rig.truss(trim, Vector3(SUN.x + depth, 0.0, SUN.z - 0.5), Vector3(SUN.x + depth, SUN.y + 0.2, SUN.z - 0.5), 0.5, Props.IRON.lightened(0.04))
	cold.slab("concrete", Vector3(SUN.x, 0.1, SUN.z - 0.4), Vector3(1.8, 0.7, 1.5), Color("#6a6e70"))
	Rig.ring(trim, Transform3D(aim, SUN - aim.z * 0.12), SUN_RADIUS, Props.STEEL, 0.12, 20)
	Rig.ring(trim, Transform3D(aim, SUN - aim.z * 0.12), SUN_RADIUS * 0.55, Props.STEEL, 0.09, 14)
	for spoke in 4: Rig.line(trim, SUN - aim.z * 0.14 + aim * (Basis(Vector3.BACK, PI * spoke / 4.0) * Vector3(-SUN_RADIUS, 0, 0)), SUN - aim.z * 0.14 + aim * (Basis(Vector3.BACK, PI * spoke / 4.0) * Vector3(SUN_RADIUS, 0, 0)), Props.STEEL.darkened(0.2), 0.07)
	for pair: Array in [[1, 0.0], [6, 0.55], [10, 1.0]]:
		for lamp in int(pair[0]):
			var spot := SUN + aim * (Basis(Vector3.BACK, TAU * lamp / float(pair[0])) * Vector3(SUN_RADIUS * float(pair[1]), 0, 0))
			trim.tube(spot, 0.34, 0.24, 0.34, Props.BLACK, 10, aim * Basis(Vector3.RIGHT, PI * 0.5))
	# Its light really does fall on the terrace, and nowhere else.
	sun_light = kit.lamp_light(SUN + Vector3(2.6, -1.0, 2.6), 9.5, Color("#ffc27a"), 1.7)
	sun_cone = cold.light_cone(SUN + aim.z * 0.3, Vector3(14.6, 1.0, -8.4), 3.4, Props.TUNGSTEN, 0.13)


## Sun faces for cinema_life: one lens per lamp, dark when it is off.
static func sun_lens_poses() -> Array[Transform3D]:
	var aim := Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, 0.42)
	var poses: Array[Transform3D] = []
	for pair: Array in [[1, 0.0], [6, 0.55], [10, 1.0]]:
		for lamp in int(pair[0]):
			poses.append(Transform3D(aim, SUN + aim * (Basis(Vector3.BACK, TAU * lamp / float(pair[0])) * Vector3(SUN_RADIUS * float(pair[1]), 0, 0)) + aim.z * 0.19))
	return poses


## The premiere palace: a painted sheet, its doors, a wall of light bulbs, and all
## the timber that keeps it from blowing over.
func _build_premiere() -> void:
	var door: Vector3 = world.DOORS
	var face_z := door.z - 0.25
	var y: float = door.y
	var frame := Transform3D(Basis.IDENTITY, Vector3(door.x, y - 0.9, face_z - 0.1))
	Props.braces(structure, frame, 6.9, 7.6)
	# Raw board shows past the painted edge where the sheet was never trimmed.
	for side: float in [-1.0, 1.0]:
		structure.box(Vector3(door.x + side * 2.75, y + 2.3, face_z - 0.02), Vector3(1.25, 4.7, 0.04), Props.PLY.darkened(0.12))
		structure.box(Vector3(door.x + side * 1.55, y + 5.35, face_z - 0.02), Vector3(1.3, 1.9, 0.04), Props.PLY.darkened(0.2))
	cold.slab("concrete", Vector3(door.x, (y + world.SAND_Y - 0.2) * 0.5, face_z - 0.55), Vector3(7.0, y - world.SAND_Y + 0.2, 1.3), Color("#6a6e70"))
	lot.place("palace", Vector3(door.x, y, face_z + 0.025), 7.45, 6.6)
	var marquee := Vector3(door.x, y + 3.42, face_z + 0.55)
	kit.detail.box(marquee, Vector3(4.2, 0.9, 0.4), Props.BLACK)
	for edge: float in [-0.48, 0.48]: kit.detail.box(marquee + Vector3(0, edge, 0.02), Vector3(4.34, 0.08, 0.5), Props.STEEL)
	for index in 24:
		# One bulb in seven has died, and nobody replaces what the lens cannot see.
		if index % 7 == 5: continue
		for edge: float in [-0.36, 0.36]: kit.glow.ball(marquee + Vector3(-2.05 + float(index) * 4.1 / 23.0, edge, 0.21), 0.05, Props.TUNGSTEN, Color.TRANSPARENT, 6, 3)
	var title := _sign("星光影城", marquee + Vector3(0, 0, 0.23), 46, 0.011, Color("#ffe0a6"))
	title.name = "CinemaMarquee"
	# Behind the doors: blue cloth, then brick.
	kit.detail.box(Vector3(door.x, y + 1.35, face_z + 0.05), Vector3(2.3, 2.7, 0.2), Color("#6b5a33"))
	kit.detail.box(Vector3(door.x, y + 1.3, face_z + 0.11), Vector3(1.9, 2.5, 0.06), Props.CHROMA)
	kit.detail.box(Vector3(door.x + 0.25, y + 1.2, face_z + 0.145), Vector3(0.5, 0.3, 0.01), Props.PAPER)
	_sign("到此為止", Vector3(door.x + 0.25, y + 1.2, face_z + 0.155), 26, 0.0042, Props.BLACK)
	for side: float in [-1.0, 1.0]:
		var pot := Vector3(door.x + side * 1.95, y, face_z + 0.75)
		kit.detail.tube(pot + Vector3(0, 0.25, 0), 0.32, 0.24, 0.5, Color("#7a6a45"), 10)
		kit.billboard("palm", pot, 2.6)
		kit.blocker(pot + Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 0.8), 0.0, "shrub")
		kit.detail.box(Vector3(door.x + side * 2.3, y + 4.9, face_z - 0.4), Vector3(0.7, 0.1, 0.7), Props.BLACK)
		kit.detail.tube(Vector3(door.x + side * 2.3, y + 5.15, face_z - 0.4), 0.06, 0.06, 0.4, Props.STEEL, 6)
	kit.blocker(Vector3(door.x, y + 1.0, face_z - 0.3), Vector3(6.4, 2.0, 1.2), 0.0, "ribbon")
	# Footlights along the terrace's front edge, under the shot.
	for lamp in 5:
		var at := Vector3(12.2 + lamp * 0.85, y, -12.2)
		if absf(at.x - door.x) < 1.2 or lamp == 0: continue
		kit.detail.box(at + Vector3(0, 0.08, 0), Vector3(0.5, 0.16, 0.24), Props.BLACK)
		cold.led(at + Vector3(0, 0.17, -0.02), Vector3(0.42, 0.03, 0.14), Props.TUNGSTEN)


## Automatic flash rigs where the photographers' cut-outs stood.
func _build_flash_rigs() -> void:
	var trim := kit.detail
	for spec: Array in FLASH_RIGS:
		var at := Vector3(float(spec[0]), 0, float(spec[1]))
		at.y = world.floor_height(Vector2(at.x, at.z))
		var turn := Basis(Vector3.UP, float(spec[2]))
		for leg in 3: Rig.line(trim, at + Basis(Vector3.UP, TAU * leg / 3.0) * Vector3(0.34, 0, 0), at + Vector3(0, 0.95, 0), Props.STEEL, 0.045)
		trim.tube(at + Vector3(0, 1.15, 0), 0.03, 0.03, 0.6, Props.STEEL, 6)
		trim.box(at + Vector3(0, 1.48, 0), Vector3(0.34, 0.26, 0.24), Props.BLACK.lightened(0.05), turn)
		trim.tube(at + turn * Vector3(0, 1.48, 0.2), 0.09, 0.1, 0.18, Props.BLACK, 9, turn * Basis(Vector3.RIGHT, PI * 0.5))
		trim.box(at + turn * Vector3(0, 1.78, 0), Vector3(0.44, 0.28, 0.14), Props.STEEL, turn)
		trim.box(at + turn * Vector3(0, 1.78, 0.075), Vector3(0.38, 0.22, 0.012), Color("#dfe8ee"), turn)
		cold.led(at + turn * Vector3(-0.12, 1.56, 0.125), Vector3(0.05, 0.05, 0.02), Props.TALLY, turn)
		flash_spots.append(at + turn * Vector3(0, 1.78, 0.16))
		kit.blocker(at + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 0.5), 0.0, "flash")
		kit.contact(at, 0.9, 0.8)


# --- Backlot ----------------------------------------------------------------------

## Painted fronts along the street, and the timber behind every one of them.
func _build_flats() -> void:
	for spec: Array in FLATS:
		var from: float = spec[0]
		var to: float = spec[1]
		var height: float = spec[2]
		var look: String = spec[3]
		var middle := Vector3((from + to) * 0.5, world.GROUND_Y, FLAT_Z)
		if look == "gate": _gate(middle, to - from, height)
		elif look != "castle":
			lot.place(look, middle, height, to - from + 0.1)
			kit.blocker(middle + Vector3(0, 1.0, 0), Vector3(to - from, 2.0, 0.18), 0.0, "board")
		Props.braces(structure, Transform3D(Basis.IDENTITY, middle), to - from, height * 0.86, Vector2(STAIR_X - middle.x, 1.25) if look == "gate" else Vector2.INF)
	# A spare, turned round: this is what all of them look like from behind.
	var spare := Transform3D(Basis(Vector3.UP, 1.25), Vector3(-13.6, world.GROUND_Y, 8.4))
	structure.box(spare * Vector3(0, 1.4, 0), Vector3(1.9, 2.7, 0.05), Props.PLY, spare.basis)
	for x: float in [-0.9, 0.0, 0.9]: structure.box(spare * Vector3(x, 1.4, 0.05), Vector3(0.08, 2.7, 0.07), Props.TIMBER, spare.basis)
	for rail: float in [0.12, 1.4, 2.68]: structure.box(spare * Vector3(0, rail, 0.05), Vector3(1.9, 0.09, 0.07), Props.TIMBER, spare.basis)
	_sign("背面", spare * Vector3(0.45, 2.0, 0.09), 40, 0.012, Color("#3a2f22"), 1.25)
	Rig.line(structure, spare * Vector3(0.0, 2.2, -0.05), spare * Vector3(0.0, 0.0, -1.0), Props.TIMBER, 0.08)
	kit.blocker(spare.origin + Vector3(0, 1.0, 0), Vector3(1.4, 2.0, 1.4), 0.0, "board")


## The way down from the deck: an arch of bare ply with one side painted.
func _gate(base: Vector3, width: float, height: float) -> void:
	const OPENING := Vector2(2.2, 2.6)
	var pier := (width - OPENING.x) * 0.5
	for side: float in [-1.0, 1.0]:
		var at := base + Vector3(side * (OPENING.x + pier) * 0.5, height * 0.5, 0)
		structure.box(at, Vector3(pier, height, 0.06), Color("#c8b892") if side > 0.0 else Props.PLY)
		if side > 0.0:
			for course in 6: structure.box(at + Vector3(0, -height * 0.5 + 0.3 + course * 0.5, 0.035), Vector3(pier - 0.06, 0.03, 0.01), Color("#8f8267"))
		structure.box(at + Vector3(-side * pier * 0.5, 0, 0.02), Vector3(0.09, height, 0.12), Props.TIMBER)
	structure.box(base + Vector3(0, (height + OPENING.y) * 0.5, 0), Vector3(width, height - OPENING.y, 0.06), Color("#c8b892"))
	structure.box(base + Vector3(0, OPENING.y, 0.02), Vector3(width, 0.09, 0.12), Props.TIMBER)
	_sign("歡迎光臨", base + Vector3(0, (height + OPENING.y) * 0.5, 0.045), 34, 0.0105, Color("#7a3a30"))


## Lamps, cases and what the crew left along the south kerb.
func _build_street() -> void:
	var y: float = world.GROUND_Y
	lamp_faces.append(Props.fresnel(cold, Vector3(-4.0, y, 11.15), PI + 0.35, 1.55, -0.05))
	lamp_faces.append(Props.fresnel(cold, Vector3(-1.95, y, 11.15), PI - 0.2, 1.55, -0.05))
	kit.blocker(Vector3(-4.0, y + 1.0, 11.1), Vector3(0.9, 2.0, 0.9), 0.0, "crate")
	kit.blocker(Vector3(-1.95, y + 1.0, 11.1), Vector3(0.9, 2.0, 0.9), 0.0, "crate")
	Props.flight_case(cold, Vector3(-0.7, y, 11.1), Vector3(1.1, 0.62, 0.66), 0.1)
	Props.flight_case(cold, Vector3(-9.4, y, 11.2), Vector3(0.9, 0.5, 0.6), -0.2, Props.CHROMA_DIM)
	kit.blocker(Vector3(-0.7, y + 1.0, 11.2), Vector3(1.2, 2.0, 0.7), 0.0, "film")
	kit.blocker(Vector3(-9.4, y + 1.0, 11.25), Vector3(1.0, 2.0, 0.6), 0.0, "film")
	for spot: Vector2 in [Vector2(-5.4, 11.2), Vector2(4.8, 5.6), Vector2(1.6, 2.6), Vector2(4.9, -3.6)]: Props.coil(kit.detail, Vector3(spot.x, y, spot.y))
	# Footlights the length of the fronts.
	for lamp in 9:
		var x := -12.8 + lamp * 1.62
		if absf(x - STAIR_X) < 1.6: continue
		kit.detail.box(Vector3(x, y + 0.07, 7.28), Vector3(0.6, 0.14, 0.2), Props.BLACK)
		cold.led(Vector3(x, y + 0.15, 7.24), Vector3(0.5, 0.03, 0.12), Props.TUNGSTEN)
		cold.pool(Vector3(x, y + 0.012, 7.5), 0.9, Props.TUNGSTEN, 0.22)
	# Off-pad: more fronts waiting on a raft, only their edges showing.
	for index in 5: structure.box(Vector3(-15.2 + index * 0.24, 0.9, 10.2 + index * 0.16), Vector3(0.05, 2.3 - 0.2 * float(index % 3), 2.6), Props.PLY.darkened(0.08 * index), Basis(Vector3.BACK, 0.16))
	cold.slab("planks", Vector3(-14.9, -0.24, 10.4), Vector3(1.7, 0.2, 3.2), Props.TIMBER)


# --- Sound stage ------------------------------------------------------------------

## A sweep of chroma blue with nothing in front of it, a model of the plaza and the
## crane that flies over it.
func _build_stage() -> void:
	var stage: Dictionary = world.pad("stage")
	var y: float = stage.y
	var rect: Rect2 = stage.rect
	var trim := kit.detail
	# Wall, curve and floor in one sheet, so no corner shows.
	const LEFT := 9.05
	const RIGHT := 14.0
	const TOP := 3.7
	var profile: Array[Vector2] = [Vector2(-0.14, TOP), Vector2(-0.14, 0.75)]
	for bend in 6: profile.append(Vector2(-0.14 + 0.75 * (1.0 - cos(PI * 0.5 * (bend + 1) / 6.0)), 0.75 - 0.75 * sin(PI * 0.5 * (bend + 1) / 6.0) + 0.008))
	profile.append(Vector2(4.4, 0.008))
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in profile.size() - 1:
		var a := profile[index]
		var b := profile[index + 1]
		var normal := Vector3(0, b.x - a.x, a.y - b.y).normalized()
		for corner: Array in [[LEFT, a], [RIGHT, a], [RIGHT, b], [LEFT, a], [RIGHT, b], [LEFT, b]]:
			sheet.set_normal(normal)
			sheet.set_color(Color.WHITE)
			sheet.add_vertex(Vector3(float(corner[0]), y + (corner[1] as Vector2).y, (corner[1] as Vector2).x))
	var sweep: MeshInstance3D = world._mesh(sheet.commit(), Vector3.ZERO, _blue_cloth)
	sweep.name = "CinemaBlueSweep"
	Props.braces(structure, Transform3D(Basis.IDENTITY, Vector3((LEFT + RIGHT) * 0.5, y - 0.6, -0.2)), RIGHT - LEFT, TOP + 0.6)
	Rig.truss(trim, Vector3(LEFT - 0.2, y + TOP + 0.3, -0.2), Vector3(RIGHT + 0.2, y + TOP + 0.3, -0.2), 0.4, Props.IRON.lightened(0.05))
	for lamp in 4: Props.par_can(cold, Vector3(LEFT + 0.7 + lamp * 1.2, y + TOP + 0.05, 0.1), Vector3(0, -1.0, 0.55), 0.34)
	kit.blocker(Vector3((LEFT + RIGHT) * 0.5, y + 1.0, -0.2), Vector3(RIGHT - LEFT, 2.0, 0.4), 0.0, "board")
	var on_air := Vector3((LEFT + RIGHT) * 0.5, y + TOP + 0.75, -0.1)
	trim.box(on_air, Vector3(1.7, 0.52, 0.16), Props.BLACK)
	cold.led(on_air + Vector3(0, 0, 0.085), Vector3(1.54, 0.38, 0.01), Props.TALLY.darkened(0.2), Basis.IDENTITY, 0.85)
	_sign("播出中", on_air + Vector3(0, 0, 0.1), 30, 0.0098, Color("#fff0e6"))
	# Studio lamps at the south corners, aimed in at the middle.
	stage_lamps_from = lamp_faces.size()
	lamp_faces.append(Props.fresnel(cold, Vector3(rect.position.x + 0.7, y, rect.end.y - 0.4), 2.5, 1.9, 0.05))
	lamp_faces.append(Props.fresnel(cold, Vector3(rect.end.x - 0.6, y, rect.end.y - 2.2), -2.2, 1.9, 0.05))
	kit.blocker(Vector3(rect.position.x + 0.7, y + 1.0, rect.end.y - 0.4), Vector3(0.9, 2.0, 0.8), 0.0, "film")
	kit.blocker(Vector3(rect.end.x - 0.6, y + 1.0, rect.end.y - 2.2), Vector3(1.0, 2.0, 1.0), 0.0, "film")
	kit.lamp_light(Vector3(rect.get_center().x - 0.6, y + 2.6, 2.4), 7.5, Color("#ffd8a8"), 1.2)
	cold.light_cone(Vector3(MODEL.x, y + 3.6, MODEL.z + 0.2), MODEL + Vector3(0, 0.85, 0), 1.0, Props.TUNGSTEN, 0.16)
	Props.model_plaza(cold, MODEL)
	kit.blocker(MODEL + Vector3(0, 1.0, 0), Vector3(1.9, 2.0, 1.3), 0.0, "blocks")
	# The crane's turntable and post.
	var crane: Vector3 = world.CRANE
	kit.contact(crane, 2.2, 2.0)
	trim.tube(crane + Vector3(0, 0.1, 0), 0.7, 0.75, 0.2, Props.BLACK, 14)
	trim.tube(crane + Vector3(0, 0.24, 0), 0.5, 0.5, 0.08, Props.STEEL, 14)
	trim.tube(crane + Vector3(0, 0.95, 0), 0.14, 0.18, 1.4, Props.IRON, 10)
	kit.blocker(crane + Vector3(0, 1.0, 0), Vector3(1.4, 2.0, 1.4), 0.0, "metal")
	Props.coil(trim, Vector3(16.5, y, 6.3), 0.36)
	Props.coil(trim, Vector3(10.6, y, 9.7), 0.3, Props.CHROMA_DIM)


## What drifts between the blocks: a moon on a raft, drums and struck letters.
func _build_floating() -> void:
	var raft := Vector3(-1.2, world.WATER_Y + 0.06, 3.6)
	cold.slab("planks", raft, Vector3(2.7, 0.16, 1.5), Props.TIMBER, 0.12)
	var moon := raft + Vector3(0, 1.35, 0)
	structure.tube(moon, 1.18, 1.18, 0.08, Color("#cfcab4"), 26, Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, PI * 0.5))
	for crater: Array in [[-0.4, 0.35, 0.26], [0.42, -0.1, 0.32], [-0.2, -0.5, 0.18], [0.3, 0.6, 0.14]]:
		structure.tube(moon + Basis(Vector3.UP, 0.12) * Vector3(float(crater[0]), float(crater[1]), 0.045), float(crater[2]), float(crater[2]), 0.02, Color("#aaa592"), 14, Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, PI * 0.5))
	Rig.line(structure, moon + Vector3(0.1, 0.4, -0.05), raft + Vector3(0.1, 0.05, -0.7), Props.TIMBER, 0.08)
	Props.par_can(cold, raft + Vector3(0.7, 0.28, 0.6), Vector3(-0.45, 0.75, -0.5), 0.3)
	for barrel: Array in [[7.2, -3.8, 0.4], [7.5, 6.2, 1.2], [-1.9, -1.6, 2.1]]:
		cold.barrel(Vector3(float(barrel[0]), world.WATER_Y - 0.12, float(barrel[1])), Props.CHROMA_DIM if float(barrel[2]) > 1.0 else ColdKit.RUST, true, float(barrel[2]))
	# Pontoon between the plaza and the stage with a row of dead gulls on wire.
	cold.slab("planks", Vector3(7.3, world.WATER_Y + 0.1, 1.0), Vector3(1.8, 0.2, 2.6), Props.TIMBER, -0.06)
	for gull in 4:
		var at := Vector3(6.8 + 0.34 * gull, world.WATER_Y + 1.05 + 0.18 * float(gull % 2), 0.4 + gull * 0.4)
		structure.box(at, Vector3(0.36, 0.1, 0.05), Color("#c9ccc8"), Basis(Vector3.UP, 0.3))
		for wing: float in [-1.0, 1.0]: structure.box(at + Vector3(wing * 0.16, 0.12, 0), Vector3(0.36, 0.09, 0.03), Color("#b4b9b8"), Basis(Vector3.BACK, wing * 0.55))
		Rig.line(structure, at, Vector3(at.x, world.WATER_Y + 0.15, at.z), Props.STEEL, 0.03)
	cold.cable(Vector3(5.7, 5.6, -13.3), Vector3(9.6, 5.2, -0.2), 1.3, 0.035)


# --- Signposts, lamps and sites ----------------------------------------------------

## A board on a pole for each area, with the rule that applies there.
func _build_signposts() -> void:
	for spec: Array in SIGNPOSTS:
		var at := Vector3(float(spec[1]), 0, float(spec[2]))
		at.y = world.floor_height(Vector2(at.x, at.z))
		kit.detail.box(at + Vector3(0, 0.07, 0), Vector3(0.4, 0.14, 0.4), Props.IRON)
		kit.detail.tube(at + Vector3(0, 0.95, 0), 0.045, 0.045, 1.7, Props.STEEL, 6)
		kit.detail.box(at + Vector3(0, 1.98, 0.04), Vector3(1.5, 0.78, 0.07), Props.BLACK)
		kit.detail.box(at + Vector3(0, 1.72, 0.08), Vector3(1.42, 0.22, 0.012), Props.CHROMA_DIM)
		var title := _sign(world._area_label(String(spec[0])), at + Vector3(0, 2.1, 0.085), 28, 0.0125, Color("#f0ead8"))
		title.name = "CinemaSignpost_" + String(spec[0])
		_sign(String(spec[3]), at + Vector3(0, 1.72, 0.092), 24, 0.0068, Color("#cfdcf2"))
		kit.blocker(at + Vector3(0, 1.0, 0), Vector3(0.45, 2.0, 0.45), 0.0, "sign")


func _build_floods() -> void:
	for spec: Array in FLOODS:
		var at := Vector3(float(spec[0]), 0, float(spec[1]))
		at.y = world.floor_height(Vector2(at.x, at.z))
		var yaw := float(spec[2])
		var trim := kit.detail
		trim.box(at + Vector3(0, 0.1, 0), Vector3(0.44, 0.2, 0.44), Props.IRON)
		trim.tube(at + Vector3(0, 1.5, 0), 0.05, 0.04, 3.0, Props.STEEL, 7)
		var lens := Props.par_can(cold, at + Vector3(0, 3.05, 0), Basis(Vector3.UP, yaw) * Vector3(0, -1.0, 0.7), 0.4)
		var foot := at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.6)
		cold.light_cone(lens, foot, 1.5, Props.TUNGSTEN, 0.11)
		if not is_nan(world.floor_height(Vector2(foot.x, foot.z))): cold.pool(Vector3(foot.x, world.floor_height(Vector2(foot.x, foot.z)) + 0.012, foot.z), 1.7, Props.TUNGSTEN, 0.3)
		kit.contact(at, 0.8, 0.8)
		kit.blocker(at + Vector3(0, 1.0, 0), Vector3(0.3, 2.0, 0.3), 0.0, "flash")
		kit.lamp_light(at + Basis(Vector3.UP, yaw) * Vector3(0, 2.4, 0.9), 6.5, Color("#ffbf80"))


## Kept stand sites wait under a dust sheet with a tag.
func _build_sites() -> void:
	for site: Dictionary in world.open_sites():
		var at: Vector3 = site.stand
		structure.box(at + Vector3(0, 0.06, 0), Vector3(1.4, 0.12, 0.9), Props.IRON)
		structure.box(at + Vector3(0, 0.52, 0), Vector3(1.28, 0.8, 0.84), Color("#8b8b84"))
		structure.ball(at + Vector3(0, 0.9, 0), 0.66, Color("#8b8b84"), Color("#a3a39b"), 12, 3, 0.3, true)
		var tag := at + Vector3(-0.45, 0, 0.62)
		structure.box(tag + Vector3(0, 0.78, 0), Vector3(0.6, 0.3, 0.05), Props.PAPER)
		site_tags.append(world.StandSites.tag(world, tag + Vector3(0, 0.78, 0.08), Props.BLACK, Props.PAPER))
		kit.contact(at, 2.1, 1.45)
		kit.blocker(at + Vector3(0, 1.0, 0), world.ArcadeStands.FOOTPRINT)
