extends RefCounted
## Everything in the roster vault that never moves on its own.
## Above: a black rock in the bay with a service entrance cut into it. Racks
## that were never carried down stand in the shallows, cables as thick as an arm
## crawl out of the doorway, over the rock and along the bridge.
## Below: a theatre built round a computer. The stage's back wall is the roster
## mainframe, two tape reels for eyes and a row of card slots for a mouth; the
## orchestra pit takes its cables, the seats are numbered 209 to 312 and lit from
## behind, the curtain-call dais faces the wall of the 312 who are missing, and
## the backstage corridor is the film store and darkroom. The floor of the whole
## vault stands in coolant. Built once through two scenery kits, one per level;
## what moves is theatre_life, what answers to a touch is theatre_curios.
##
## Red is light here and almost never paint: safelights, lamps on racks, one slot.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/theatre_props.gd")
const DistrictSites := preload("res://game/world/district_sites.gd")
const POOL := preload("res://game/world/theatre_pool.gdshader")
const PIGEONHOLES := preload("res://game/world/theatre_roster.gdshader")
const PAINTED := preload("res://game/world/painted_finish.gdshader")
const SOOT := Props.SOOT
const IRON := Props.IRON
const ASH := Props.ASH
const STONE := Props.STONE
const BONE := Props.BONE
const PAPER := Props.PAPER
const BLOOD := Props.BLOOD
const VELVET := Props.VELVET
const SAFE := Props.SAFE
## Floors are drawn a little wider than they can be walked.
const LIP := 0.22
## Lamps on the vault's level: position, reach, colour, level, and whether it is
## a house light that dims with the house.
const LAMPS := [
	[Vector3(-9.3, 3.4, -6.0), 10.0, Color("#ff6a50"), 3.6, false],
	[Vector3(-15.6, 3.6, -4.6), 8.5, Color("#ff8a70"), 2.8, false],
	[Vector3(2.6, 4.2, -5.0), 8.0, Color("#ff7a62"), 3.2, false],
	[Vector3(-24.0, 3.0, -2.6), 9.5, Color("#ff735a"), 3.2, false],
	[Vector3(-24.2, 3.0, 9.4), 9.5, Color("#ff7a62"), 3.2, false],
	[Vector3(-9.4, 2.4, 2.2), 8.0, Color("#ff6a52"), 2.6, false],
	[Vector3(-18.8, 3.0, 9.0), 9.5, Color("#ff866c"), 3.0, true],
	[Vector3(-3.0, 3.0, 11.4), 9.5, Color("#ff866c"), 3.2, true],
]
## Area signs on the vault's level: area id, x, z.
const SIGNS := [["backstage", -23.2, 9.1], ["house", -19.6, 9.4], ["pit", -13.8, 3.6], ["stage", -17.4, -1.6], ["bow", 4.2, -3.9]]
## Seat blocks either side of the middle aisle: x from, x to; and the rows: floor id, z offset from its front.
const SEAT_BLOCKS := [[-19.4, -11.8], [-9.2, -1.6]]
const SEAT_ROWS := [["stalls", 1.7], ["stalls", 2.8], ["tier1", 0.42], ["tier2", 0.42]]
const SEAT_PITCH := 0.56
## The first seat's number; the last one is 312.
const SEAT_FIRST := 209
## The mainframe's face, from the middle of its foot at the back of the stage.
const EYE_HEIGHT := 2.15
const EYE_SPREAD := 2.05
const EYE_RADIUS := 1.12
## Developing trays along the corridor's east side: z.
const TRAYS := [-0.75, 0.35, 1.45]
## The wall of the 312: its middle (x) and the size of the lit part.
const ROSTER := Vector2(2.6, 1.88)
const ROSTER_SIZE := Vector2(4.42, 2.95)

var world: Node3D
var kit_up: Kit
var kit_down: Kit
var cold_up: ColdKit
var cold_down: ColdKit
var props_up: Props
var props_down: Props
var structure_up := Kit.Sculpt.new()
var structure_down := Kit.Sculpt.new()
var painted: ShaderMaterial
var site_tags: Array[Label3D] = []
## The notice at the island end of the bridge, which counts down the cards still missing.
var playbill: Label3D
var floor_body: StaticBody3D
## The back of every seat, where theatre_life hangs its number.
var seat_backs: Array[Vector3] = []
var roster: ShaderMaterial
var _pool := ShaderMaterial.new()


func _init(owner: Node3D, surface_kit: Kit, theatre_kit: Kit) -> void:
	world = owner
	kit_up = surface_kit
	kit_down = theatre_kit
	kit_up.share_body = true
	kit_down.share_body = true
	kit_up.tint_glow("theatre-up", SAFE)
	kit_down.tint_glow("theatre-down", SAFE)
	cold_up = ColdKit.new(kit_up)
	cold_down = ColdKit.new(kit_down)
	props_up = Props.new(owner, kit_up, cold_up)
	props_down = Props.new(owner, kit_down, cold_down)


## The entrance follows the island's evening; the vault burns the same at every hour.
func apply_time_of_day(lamp_level: float) -> void:
	kit_up.set_glow(0.5 + lamp_level * 2.2)
	cold_up.set_night(lamp_level, 0.4)
	kit_down.set_glow(2.2)
	cold_down.set_night(0.82, 1.0)
	if _pool.shader: _pool.set_shader_parameter("lamps", clampf(lamp_level, 0.0, 1.0))


func move_water(clock: float) -> void:
	_pool.set_shader_parameter("clock", clock)


func _painted() -> ShaderMaterial:
	if painted == null:
		painted = world.material_cache.get("theatre:painted")
		if painted == null:
			painted = ShaderMaterial.new()
			painted.shader = PAINTED
			painted.set_shader_parameter("vertex_tint", true)
			painted.set_shader_parameter("wear", 0.12)
			world.material_cache["theatre:painted"] = painted
	return painted


func _kit(below: bool) -> Kit:
	return kit_down if below else kit_up


func _cold(below: bool) -> ColdKit:
	return cold_down if below else cold_up


# =============================================================================
# The rock in the bay
# =============================================================================

func build_surface() -> void:
	floor_body = StaticBody3D.new()
	floor_body.name = "TheatreFloor"
	world.add_child(floor_body)
	_build_bay()
	_build_islet()
	_build_floors(false)
	_build_links(false)
	await world.build_pause()
	_build_stairwell()
	_build_portal()
	await world.build_pause()
	_build_booth()
	_build_bridge()
	_build_playbill()
	_dress_islet()
	world._mesh(structure_up.mesh(), Vector3.ZERO, _painted()).name = "TheatreIsletStructure"


## Standing alone the islet sits in open water past anything the camera shows;
## on the island the bay is the island's own sea.
func _build_bay() -> void:
	if world.embedded_in != null: return
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 260)
	var land: Array[Rect2] = [Rect2(-13.6, -11.2, 19.2, 14.8)]
	var none: Array[Rect2] = []
	var sea: MeshInstance3D = world._mesh(plane, Vector3(0, world.WATER_Y, 0), kit_up.shore_water(land, none))
	sea.name = "TheatreBay"
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The islet: burnt rock in high shelves round the sunken stair, a low shelf for
## the bridge's landing, and crags behind the doorway.
func _build_islet() -> void:
	var rock: Material = kit_up.shore_ground("theatre-rock", Color("#5c5254"), Color("#2e2729"), 1.6)
	var x: float = world.STAIR_X
	var high: float = world.ISLET_Y - 0.08
	var shelves := [
		[Rect2(-13.6, -11.2, x - 1.7 + 13.6, 14.8), high, 2.2, 0.4],
		[Rect2(x + 1.7, -11.2, -2.6 - x - 1.7, 14.8), high, 2.2, 0.4],
		[Rect2(x - 1.7, -2.4, 3.4, 6.0), high, 2.2, 0.35],
		[Rect2(-2.0, -2.6, 7.6, 5.4), world.ROCK_Y, 0.9, 1.2],
	]
	for index in shelves.size():
		var spec: Array = shelves[index]
		kit_up.mound(spec[0], spec[1], spec[2], spec[3], rock, float(index) * 1.9).name = "TheatreIslet%d" % index
	var stones := kit_up.batch("theatre-stones", kit_up.unit_boulder, world._stone_finish(Color("#4c4446")))
	for index in 26:
		var angle := TAU * float(index) / 26.0 + sin(float(index) * 2.1) * 0.1
		var at := Vector3(-4.6 + cos(angle) * 10.2, world.WATER_Y + 0.05, -3.8 + sin(angle) * 8.2)
		var size := 0.6 + fposmod(float(index) * 0.618, 1.0) * 0.8
		# Leave the bridge's landing clear.
		if at.x > 2.0 and absf(at.z) < 2.8: continue
		stones.add(at, Vector3(size * 1.2, size * 0.8, size), Basis(Vector3.UP, float(index) * 1.3))
	for spec: Vector4 in [Vector4(x - 3.9, -10.9, 1.6, 2.2), Vector4(x + 4.0, -10.8, 1.9, 2.6), Vector4(x + 5.8, -9.9, 1.4, 1.5), Vector4(-3.0, -7.4, 1.1, 1.0), Vector4(x, -12.2, 2.2, 3.6)]:
		var base := Vector3(spec.x, high, spec.y)
		structure_up.tube(base + Vector3(0, spec.w * 0.5, 0), spec.z, spec.z * 0.5, spec.w, Color("#453c3e"), 7, Basis(Vector3.UP, spec.x))
		structure_up.tube(base + Vector3(0.2, spec.w * 0.95, 0.1), spec.z * 0.56, spec.z * 0.16, spec.w * 0.5, Color("#332b2d"), 6, Basis(Vector3.UP, spec.y))


# =============================================================================
# Floors and slopes (both levels)
# =============================================================================

## Surface of each floor and what its sides are made of: kind, paint.
const TOPS := {
	"paving": ["concrete", Color("#7b7071"), "concrete", Color("#574d4f")],
	"boards": ["tile", Color("#5b5051"), "concrete", Color("#3d3436")],
	"stage": ["planks", Color("#4a3e3e"), "racks", IRON],
	"bow": ["plates", Color("#5a4f50"), "racks", IRON],
	"pit": ["grate", Color("#57494a"), "concrete", Color("#3d3436")],
	"carpet": ["concrete", Color("#4f4445"), "concrete", Color("#352d2f")],
}

func _build_floors(below: bool) -> void:
	var cold := _cold(below)
	for entry: Dictionary in world.PADS:
		if world.is_below(entry.y) != below: continue
		var look: Array = TOPS[entry.top]
		var rect: Rect2 = (entry.rect as Rect2).grow(LIP)
		var middle := rect.get_center()
		var y: float = entry.y
		var foot: float = world.CAVERN_Y if below else y - 0.4
		cold.slab(look[0], Vector3(middle.x, y - 0.05, middle.y), Vector3(rect.size.x, 0.1, rect.size.y), look[1])
		var height: float = y - 0.1 - foot
		if height > 0.12:
			if look[2] == "racks": props_down.racks(Vector3(middle.x, foot, middle.y), Vector3(rect.size.x - 0.06, height, rect.size.y - 0.06), 0.9)
			else: cold.slab(look[2], Vector3(middle.x, (y - 0.1 + foot) * 0.5, middle.y), Vector3(rect.size.x - 0.06, height, rect.size.y - 0.06), look[3])
		_floor_body(entry.rect, y)
		if entry.top == "carpet":
			# A lit nosing along the step down at each tier's edge.
			kit_down.detail.box(Vector3(middle.x, y - 0.01, rect.end.y - 0.04), Vector3(rect.size.x, 0.06, 0.1), IRON)
			for index in 14: cold.led(Vector3(rect.position.x + (index + 0.5) * rect.size.x / 14.0, y + 0.022, rect.end.y - 0.04), Vector3(0.5, 0.012, 0.03), SAFE.darkened(1.0 - (0.45)))


func _floor_body(rect: Rect2, y: float) -> void:
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(rect.size.x, 0.3, rect.size.y)
	holder.shape = box
	holder.position = Vector3(rect.get_center().x, y - 0.15, rect.get_center().y)
	floor_body.add_child(holder)


func _build_links(below: bool) -> void:
	for link: Dictionary in world.links():
		if world.is_below(link.ya) != below: continue
		var a: Vector2 = link.a
		var b: Vector2 = link.b
		var from := Vector3(a.x, link.ya, a.y)
		var to := Vector3(b.x, link.yb, b.y)
		var along := (to - from).normalized()
		var across := Vector3(along.z, 0, -along.x).normalized()
		var up := along.cross(across)
		var width: float = link.width
		var holder := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(width, 0.3, from.distance_to(to))
		holder.shape = box
		holder.transform = Transform3D(Basis(across, up, along), (from + to) * 0.5 - up * 0.15)
		floor_body.add_child(holder)
		match String(link.kind):
			"descent": _steps(false, from, to, width, 0.36, "concrete", Color("#73686a"), to.y - 0.3)
			"climb":
				_steps(false, from, to, width, 0.34, "concrete", Color("#7b7071"), from.y - 0.4)
				_rails(false, from, to, across, width)
			"tiers": _steps(true, from, to, width, 0.4, "concrete", Color("#40373a"), world.CAVERN_Y)
			"door": cold_down.slab("plates", (from + to) * 0.5 - Vector3(0, 0.05, 0), Vector3(from.distance_to(to) + 0.1, 0.1, width), ASH)
			_:
				_steps(true, from, to, width, 0.36, "grate", Color("#5d5051"), world.CAVERN_Y)
				_rails(true, from, to, across, width)


## Steps drawn on a slope: each tread's middle lies on the walking surface; the
## flight is solid down to `foot`.
func _steps(below: bool, from: Vector3, to: Vector3, width: float, tread: float, kind: String, paint: Color, foot: float) -> void:
	var cold := _cold(below)
	var kit := _kit(below)
	var length := Vector2(to.x - from.x, to.z - from.z).length()
	var count := maxi(2, roundi(length / tread))
	var flat := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	var turn := atan2(flat.x, flat.z)
	var yaw := Basis(Vector3.UP, turn)
	var step_length := length / float(count)
	var rise := (to.y - from.y) / float(count)
	for index in count:
		var middle := from.lerp(to, (float(index) + 0.5) / float(count))
		cold.slab(kind, middle - Vector3(0, 0.1, 0), Vector3(width, 0.2, step_length + 0.02), paint.darkened(0.08 * (index % 2)), turn)
		var low_edge := middle - flat * step_length * 0.5 * signf(rise)
		kit.detail.box(low_edge + Vector3(0, -0.012, 0), Vector3(width - 0.04, 0.03, 0.05), BLOOD if index % 3 == 0 else IRON, yaw)
		var drop: float = middle.y - 0.2 - foot
		if drop > 0.05: cold.slab("concrete", Vector3(middle.x, foot + drop * 0.5, middle.z), Vector3(width - 0.02, drop, step_length + 0.02), Color("#3d3436"), turn)


func _rails(below: bool, from: Vector3, to: Vector3, across: Vector3, width: float) -> void:
	var kit := _kit(below)
	var span := to - from
	var count := maxi(1, int(from.distance_to(to) / 1.1))
	for side: float in [-1.0, 1.0]:
		var edge := across * side * (width * 0.5 - 0.06)
		for index in count + 1:
			kit.detail.tube(from.lerp(to, float(index) / float(count)) + edge + Vector3(0, 0.45, 0), 0.03, 0.03, 0.9, IRON, 6)
		for y: float in [0.48, 0.9]: kit.detail.box((from + to) * 0.5 + edge + Vector3(0, y, 0), Vector3(0.05, 0.05, span.length()), IRON if y < 0.5 else ASH, Basis.looking_at(span.normalized(), Vector3.UP))


# =============================================================================
# Entrance
# =============================================================================

## Concrete walls either side of the stair, ten staff photographs down them, one
## to a district, every face struck out.
func _build_stairwell() -> void:
	var low: float = world.WELL_Y - 0.25
	var high: float = world.ISLET_Y + 0.12
	var middle: float = world.STAIR_X
	for side: float in [-1.0, 1.0]:
		var x := middle + side * 1.55
		cold_up.slab("concrete", Vector3(x, (low + high) * 0.5, -5.6), Vector3(0.3, high - low, 7.4), Color("#6a5f61"))
		cold_up.slab("concrete", Vector3(x, high + 0.05, -5.6), Vector3(0.42, 0.12, 7.5), Color("#83787a"))
		cold_up.railing(Vector3(x, high + 0.1, -9.0), Vector3(x, high + 0.1, -2.3), 0.72, IRON, 0.1, false)
		for index in 5: cold_up.led(Vector3(middle + side * 1.38, lerpf(world.WELL_Y, world.ISLET_Y, index / 4.0) + 0.28, -7.6 + index * 1.35), Vector3(0.04, 0.05, 0.34), SAFE.darkened(1.0 - (0.8 if index != 2 else 0.25)))
	for index in 10:
		var side := -1.0 if index % 2 == 0 else 1.0
		var z := -2.7 - floorf(float(index) * 0.5) * 1.25
		var step_y: float = lerpf(world.ISLET_Y, world.WELL_Y, clampf((-z - 2.0) / 5.6, 0.0, 1.0))
		props_up.struck_photo(Vector3(middle + side * 1.385, step_y + 0.98, z), Basis(Vector3.UP, -side * PI * 0.5), 0.82, index != 9)


## The service entrance: poured pillars and lintel, a shutter stuck two thirds
## up, racks blinking in the dark behind it, and the theatre's old letter board
## over the door with a pair of dead reels on top that look like eyes.
func _build_portal() -> void:
	var at := Vector3(world.STAIR_X, world.WELL_Y, -9.4)
	for side: float in [-1.0, 1.0]:
		cold_up.slab("concrete", at + Vector3(side * 2.0, 1.7, 0.05), Vector3(0.72, 3.4, 0.8), Color("#716668"))
		for stripe in 5: kit_up.detail.box(at + Vector3(side * 2.0, 0.35 + stripe * 0.2, 0.46), Vector3(0.7, 0.1, 0.015), BLOOD if stripe % 2 == 0 else SOOT, Basis(Vector3.BACK, 0.0))
	cold_up.slab("concrete", at + Vector3(0, 3.2, 0.05), Vector3(4.72, 0.56, 0.84), Color("#7b7071"))
	kit_up.detail.box(at + Vector3(0, 1.45, -0.36), Vector3(3.3, 2.9, 0.06), Color("#070405"))
	for index in 4: props_up.racks(at + Vector3(-1.13 + index * 0.75, -0.05, -0.22), Vector3(0.7, 2.2 - 0.18 * (index % 2), 0.2), 0.7)
	cold_up.slab("corrugated", at + Vector3(0, 2.62, 0.12), Vector3(3.3, 0.72, 0.1), Color("#5b4d4f"))
	kit_up.detail.box(at + Vector3(0, 2.24, 0.14), Vector3(3.3, 0.08, 0.16), BLOOD)
	cold_up.led(at + Vector3(0, 2.12, 0.16), Vector3(2.9, 0.04, 0.05), SAFE)
	# The letter board: the theatre's own name, half its frame still lit.
	var board := at + Vector3(0, 3.98, 0.52)
	var title := cold_up.sign_board(board, "地底惡魔劇場", Vector2(4.4, 0.98), SOOT, PAPER)
	title.name = "TheatreMarquee"
	cold_up.neon([board + Vector3(-2.24, 0.54, 0.05), board + Vector3(2.24, 0.54, 0.05)], SAFE, 0.035, 0.55)
	cold_up.neon([board + Vector3(-2.24, -0.54, 0.05), board + Vector3(1.1, -0.54, 0.05)], SAFE, 0.035, 1.0)
	cold_up.sign_board(at + Vector3(0, 3.24, 0.52), "員工止步 往下走", Vector2(2.5, 0.36), BLOOD.darkened(0.2), PAPER)
	for side: float in [-1.0, 1.0]:
		var reel := board + Vector3(side * 0.95, 1.12, -0.1)
		structure_up.frame = Transform3D(Basis(Vector3.BACK, side * 0.4), reel)
		structure_up.tube(Vector3.ZERO, 0.6, 0.6, 0.1, IRON, 20, Basis(Vector3.RIGHT, PI * 0.5))
		for hole in 3:
			var spoke := Vector3(cos(TAU * hole / 3.0), sin(TAU * hole / 3.0), 0) * 0.34
			structure_up.tube(spoke + Vector3(0, 0, 0.055), 0.17, 0.17, 0.02, SOOT, 10, Basis(Vector3.RIGHT, PI * 0.5))
		structure_up.frame = Transform3D.IDENTITY
		cold_up.led(reel + Vector3(0, 0, 0.09), Vector3(0.15, 0.15, 0.03), SAFE, Basis.IDENTITY, 1.0 if side < 0.0 else 0.3)
	var light: OmniLight3D = kit_up.lamp_light(at + Vector3(0, 2.0, 1.7), 7.5, Color("#ff4a34"))
	light.name = "TheatreMarqueeLamp"
	cold_up.pool(Vector3(at.x, world.WELL_Y + 0.03, -8.3), 1.5, SAFE, 0.5)
	cold_up.haze(at + Vector3(0, 1.0, 0.7), Vector2(3.2, 1.7), Color("#c23a2c"), 0.16)
	kit_up.blocker(at + Vector3(0, 1.0, -0.4), Vector3(4.6, 2.0, 0.6))
	# Trunk cables: out of the door, over the rock and into the sea.
	var y: float = world.ISLET_Y
	for index in 4:
		var side := -1.0 if index < 2 else 1.0
		var spread := 1.9 + 0.28 * (index % 2)
		var run: Array[Vector3] = [at + Vector3(side * spread, 3.52, 0.2), at + Vector3(side * (spread + 0.7), 3.3, 0.1), at + Vector3(side * (spread + 0.9), 1.5, 0.35 + 0.24 * (index % 2)),
			Vector3(at.x + side * (spread + 1.1), y + 0.09, -5.0 + index * 0.5), Vector3(at.x + side * (3.4 + 0.3 * (index % 2)), y + 0.09, -3.4)]
		if side > 0.0:
			run.append(Vector3(-3.0, y + 0.06, -2.7 - 0.24 * (index % 2)))
			run.append(Vector3(-1.4, 0.5, -2.3 - 0.24 * (index % 2)))
			run.append(Vector3(3.0, 0.24, -1.95 - 0.24 * (index % 2)))
			run.append(Vector3(6.0, 0.02, -1.95 - 0.24 * (index % 2)))
		else:
			run.append(Vector3(-13.2, y + 0.02, -2.6 + 0.3 * (index % 2)))
			run.append(Vector3(-14.6, -0.8, -2.2 + 0.3 * (index % 2)))
		cold_up.pipe(run, 0.1, SOOT.lightened(0.05), false)


## The ticket office is a guard box now: a screen of names, a clip for the
## programme, a lamp.
func _build_booth() -> void:
	var at: Vector3 = world.TICKET_BOOTH
	cold_up.slab("concrete", at + Vector3(0, 0.08, 0), Vector3(1.7, 0.16, 1.6), Color("#655a5c"))
	cold_up.slab("corrugated", at + Vector3(0, 1.08, -0.05), Vector3(1.45, 1.9, 1.3), Color("#594c4e"))
	cold_up.slab("plates", at + Vector3(0, 2.1, 0.08), Vector3(1.75, 0.12, 1.7), IRON)
	cold_up.screen(at + Vector3(0.1, 1.42, 0.62), Vector2(0.86, 0.5), SAFE, 0.0, 0.2)
	kit_up.detail.box(at + Vector3(0.1, 1.04, 0.72), Vector3(1.1, 0.06, 0.3), ASH)
	kit_up.detail.box(at + Vector3(0.34, 1.08, 0.74), Vector3(0.22, 0.02, 0.18), PAPER, Basis(Vector3.UP, 0.2))
	cold_up.sign_board(at + Vector3(0, 2.36, 0.72), "售票亭", Vector2(1.05, 0.38), SOOT, PAPER)
	cold_up.led(at + Vector3(0, 2.62, 0.6), Vector3(0.16, 0.12, 0.16), SAFE.darkened(1.0 - (0.5)))
	kit_up.contact(at, 2.3, 2.25)
	kit_up.blocker(at + Vector3(0, 1.0, 0), Vector3(1.5, 2.0, 1.5), 0.0, "paper")


## The bridge from the island's gate: plates on concrete piles, the trunk cable
## clipped along its north side, a lamp every third post.
func _build_bridge() -> void:
	var site: Dictionary = DistrictSites.SITES["theatre"]
	var strip: Rect2 = site.approach
	var top_y: float = float(site.approach_y)
	var deck := Rect2(strip.position + Vector2(0.2, 0.1), strip.size - Vector2(0.4, 0.2))
	var middle := deck.get_center()
	cold_up.slab("plates", Vector3(middle.x, top_y - 0.06, middle.y), Vector3(deck.size.x, 0.12, deck.size.y), Color("#6b6061"))
	for index in 6: cold_up.slab(["grate", "planks", "concrete"][index % 3], Vector3(deck.position.x + 2.0 + index * 3.1, top_y + 0.004, middle.y + 0.5 * sin(index * 2.0)), Vector3(1.7, 0.03, 1.5), Color("#63585a"), 0.05 * sin(index * 5.0))
	var count := int(deck.size.x / 1.6)
	for side: float in [-1.0, 1.0]:
		var z := middle.y + side * (deck.size.y * 0.5 - 0.08)
		cold_up.railing(Vector3(deck.position.x + 0.3, top_y, z), Vector3(deck.end.x - 0.3, top_y, z), 0.92, IRON.lightened(0.08), 0.08, false)
		for index in count + 1:
			var x := deck.position.x + 0.3 + float(index) * (deck.size.x - 0.6) / float(count)
			var bottom: float = world.WATER_Y - 0.6
			if index % 2 == 0: cold_up.slab("concrete", Vector3(x, (top_y - 0.1 + bottom) * 0.5, z), Vector3(0.34, top_y - 0.1 - bottom, 0.34), Color("#574d4f"))
			if index % 3 == 1:
				cold_up.led(Vector3(x, top_y + 1.0, z), Vector3(0.12, 0.09, 0.12), SAFE, Basis.IDENTITY, 0.4 if index % 2 else 1.0)
				cold_up.reflection(Vector3(x, world.WATER_Y + 0.03, z + side * 0.3), 1.2, SAFE, 0.3, 0.3)
	var trunk: Array[Vector3] = [Vector3(5.6, 0.1, -1.9), Vector3(12.0, 0.02, -1.95), Vector3(strip.end.x - 1.0, 0.12, -1.95)]
	cold_up.pipe(trunk, 0.13, SOOT.lightened(0.05), true)
	# The frame where the bridge lands: one hooded lamp, nothing written on it.
	var foot := Vector3(deck.position.x + 0.5, top_y, middle.y)
	for side: float in [-1.0, 1.0]: cold_up.slab("concrete", foot + Vector3(0, 1.25, side * (deck.size.y * 0.5 + 0.14)), Vector3(0.4, 2.5, 0.4), Color("#6a5f61"))
	cold_up.slab("plates", foot + Vector3(0, 2.55, 0), Vector3(0.34, 0.24, deck.size.y + 0.7), IRON)
	kit_up.detail.tube(foot + Vector3(0, 2.32, 0), 0.26, 0.1, 0.2, IRON, 12)
	cold_up.led(foot + Vector3(0, 2.21, 0), Vector3(0.36, 0.05, 0.36), SAFE)
	cold_up.pool(foot + Vector3(0, 0.02, 0), 1.5, SAFE, 0.45)


## A notice at the island end of the bridge, facing the path: the theatre's name
## and, while the gate is shut, how many cards are missing.
func _build_playbill() -> void:
	var strip: Rect2 = DistrictSites.SITES["theatre"].approach
	var at := Vector3(strip.end.x - 4.8, float(DistrictSites.SITES["theatre"].approach_y), strip.end.y - 0.1)
	for side: float in [-1.0, 1.0]: kit_up.detail.box(at + Vector3(side * 1.0, 1.0, -0.12), Vector3(0.08, 2.0, 0.08), IRON)
	cold_up.slab("panel", at + Vector3(0, 1.5, -0.02), Vector3(2.4, 1.3, 0.08), Color("#4a3d3f"))
	kit_up.detail.box(at + Vector3(0, 1.5, 0.035), Vector3(2.2, 1.12, 0.02), SOOT)
	cold_up.led(at + Vector3(0, 2.2, 0.06), Vector3(2.0, 0.05, 0.06), SAFE)
	playbill = world._local_label("地底惡魔劇場", at + Vector3(0, 1.5, 0.06), 30, PAPER)
	playbill.outline_size = 0
	playbill.pixel_size = 0.0095
	playbill.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	playbill.name = "TheatrePlaybill"
	kit_up.blocker(at + Vector3(0, 1.0, -0.1), Vector3(2.2, 2.0, 0.3), 0.0, "paper")


## The notice's words for a sticker count (-1 when the count is not known).
static func playbill_text(count: int, needed: int) -> String:
	if count >= needed: return "地底惡魔劇場\n今晚客滿 · 請進"
	if count < 0: return "地底惡魔劇場\n%d 張普通拍貼開演" % needed
	return "地底惡魔劇場\n還差 %d 張普通拍貼" % (needed - count)


## What never made it down the stairs: racks in the shallows, film cans, a mast
## with its lamp still on, vents breathing warm air out of the rock.
func _dress_islet() -> void:
	var y: float = world.ISLET_Y
	for spec: Array in [[Vector3(-12.0, y, -1.45), 1.5, 1.7], [Vector3(-3.5, y, 2.45), 0.75, 1.3]]:
		props_up.racks(spec[0], Vector3(spec[1], spec[2], 0.7))
		kit_up.blocker((spec[0] as Vector3) + Vector3(0, 1.0, 0), Vector3(maxf(0.9, spec[1]), 2.0, 0.9), 0.0, "ember")
		kit_up.contact(spec[0], spec[1] + 0.7, 1.4)
	for spec: Array in [[Vector3(6.6, -0.75, -5.6), 1.7, 0.16], [Vector3(8.6, -0.9, -7.2), 1.4, -0.24], [Vector3(-15.6, -0.8, -5.4), 1.9, 0.1], [Vector3(10.2, -0.95, 4.6), 1.1, 0.3], [Vector3(-16.8, -0.9, -8.2), 1.5, -0.12]]:
		var turn := Basis(Vector3.UP, spec[2]) * Basis(Vector3.BACK, spec[2])
		kit_up.batch("theatre-racks", kit_up.unit_box, Props.rack_material(world)).add((spec[0] as Vector3) + turn.y * float(spec[1]) * 0.5, Vector3(1.5, spec[1], 0.75), turn, IRON.darkened(0.5))
		cold_up.reflection(Vector3(spec[0].x, world.WATER_Y + 0.03, spec[0].z + 0.45), 1.0, SAFE, 1.0, 0.24)
	for index in 4: props_up.can_stack(Vector3(-4.1 + 0.55 * (index % 2), y, 1.75 - 0.5 * (index / 2)), 2 + index, index * 17.0)
	# The mast on the shoulder of the rock: the one thing of the theatre's that shows from the island.
	var mast := Vector3(-11.9, y, -8.6)
	for corner: Vector2 in [Vector2(-0.34, -0.34), Vector2(0.34, -0.34), Vector2(-0.34, 0.34), Vector2(0.34, 0.34)]: kit_up.detail.box(mast + Vector3(corner.x * 0.75, 3.2, corner.y * 0.75), Vector3(0.07, 6.4, 0.07), IRON)
	for level in 7:
		kit_up.detail.box(mast + Vector3(0, 0.5 + level * 0.9, 0.25), Vector3(0.5, 0.05, 0.05), IRON)
		kit_up.detail.box(mast + Vector3(0, 0.95 + level * 0.9, 0.25), Vector3(0.05, 1.02, 0.04), IRON, Basis(Vector3.BACK, 0.5 if level % 2 else -0.5))
	cold_up.led(mast + Vector3(0, 6.6, 0), Vector3(0.3, 0.3, 0.3), SAFE.darkened(1.0 - (0.35)))
	kit_up.detail.tube(mast + Vector3(0.1, 4.3, 0.42), 0.5, 0.12, 0.24, ASH, 14, Basis(Vector3.RIGHT, 1.2))
	cold_up.vent(Vector3(-4.0, y + 0.45, -5.4), 0.0, 0.9, Color("#5b5052"))
	cold_up.vent(Vector3(-4.0, y + 0.45, -4.3), 0.0, 0.9, Color("#5b5052"))
	for post: Vector3 in [Vector3(world.STAIR_X + 2.2, y, -1.5), Vector3(2.6, world.LANDING_Y, 1.5)]:
		kit_up.detail.tube(post + Vector3(0, 0.08, 0), 0.2, 0.17, 0.16, SOOT, 10)
		kit_up.detail.tube(post + Vector3(0, 1.35, 0), 0.045, 0.045, 2.5, IRON, 6)
		kit_up.detail.box(post + Vector3(0, 2.6, 0.2), Vector3(0.06, 0.06, 0.5), IRON)
		kit_up.detail.tube(post + Vector3(0, 2.5, 0.42), 0.24, 0.08, 0.2, IRON, 12)
		cold_up.led(post + Vector3(0, 2.39, 0.42), Vector3(0.34, 0.05, 0.34), SAFE)
		cold_up.pool(post + Vector3(0, 0.02, 0.42), 1.7, SAFE, 0.45)
		kit_up.lamp_light(post + Vector3(0, 2.2, 0.5), 6.5, Color("#ff5a44"))
		kit_up.blocker(post + Vector3(0, 1.0, 0), Vector3(0.4, 2.0, 0.4), 0.0, "ember")


# =============================================================================
# The vault
# =============================================================================

func build_underground() -> void:
	_build_cavern()
	_build_floors(true)
	_build_links(true)
	await world.build_pause()
	_build_machine()
	_build_stage()
	await world.build_pause()
	_build_pit()
	_build_seats()
	await world.build_pause()
	_build_corridor()
	await world.build_pause()
	_build_walls()
	_build_roster_wall()
	_build_signs()
	_build_sites()
	_build_lamps()
	world._mesh(structure_down.mesh(), Vector3.ZERO, _painted()).name = "TheatreStructure"


## Coolant past anything the camera shows, the back wall of racks, and aisles of
## more racks standing in the dark on both sides.
func _build_cavern() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	_pool.shader = POOL
	move_water(0.0)
	var ground: MeshInstance3D = world._mesh(plane, Vector3(-11, world.CAVERN_Y, 4), _pool)
	ground.name = "TheatreCavern"
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var y: float = world.CAVERN_Y
	for index in 13:
		var x := -46.0 + index * 6.0
		props_down.racks(Vector3(x, y, -12.2 - 0.7 * (index % 2)), Vector3(5.4, 6.2 + 1.5 * Props.scatter(index), 1.0), 0.75)
	# Aisles: long low runs, dropping away from the lens so none of them stands in front of the walker.
	for index in 5:
		for row in 7:
			for side: float in [-1.0, 1.0]:
				var x := -31.0 - index * 3.2 if side < 0.0 else 7.6 + index * 3.2
				var z := -8.6 + row * 4.4
				var chance := Props.scatter(index * 7.0 + row * 3.0 + side)
				if chance < 0.12: continue
				props_down.racks(Vector3(x, y, z), Vector3(0.9, clampf(3.1 - row * 0.32 + chance * 0.7, 0.8, 3.8), 3.0), 0.7)
	for index in 14:
		var at := Vector3(-28.0 + index * 2.9, y, 20.6 + 2.4 * Props.scatter(index * 2.0))
		props_down.racks(at, Vector3(1.5, 0.5 + 0.5 * Props.scatter(index), 0.8), 0.7)
	# Trunk lines across the water, a can or two gone over the side.
	for index in 3:
		var line: Array[Vector3] = [Vector3(-46.0, y + 0.12, 18.6 + index * 0.34), Vector3(2.0, y + 0.12, 18.6 + index * 0.34), Vector3(4.0 + index * 0.3, y + 0.12, 16.0), Vector3(4.0 + index * 0.3, y + 0.12, -1.0)]
		cold_down.pipe(line, 0.12, SOOT.lightened(0.05), index == 1)
	for index in 9: props_down.can(Vector3(-20.0 + index * 2.7, y + 0.02, 18.0 + Props.scatter(index) * 0.5), 0.26, 0.07, STONE.darkened(0.3 * Props.scatter(index * 3.0)))


## The roster mainframe. It was built to look like a cabinet; from the stage it
## looks like something else. The reels and what looks out of them are in
## theatre_life.
func _build_machine() -> void:
	var y: float = world.pad("stage").y
	var foot := Vector3(world.STAGE_CENTRE.x, y, -9.35)
	props_down.racks(foot + Vector3(0, 0, -0.35), Vector3(9.4, 5.4, 0.9), 1.1)
	# A bevelled brow, cheeks and jaw round the two eyes and the mouth.
	cold_down.slab("panel", foot + Vector3(0, 3.72, 0.2), Vector3(7.6, 0.6, 0.5), Color("#4a3d3f"))
	for side: float in [-1.0, 1.0]:
		var eye := foot + Vector3(side * EYE_SPREAD, EYE_HEIGHT, 0.12)
		structure_down.box(foot + Vector3(side * 2.1, 3.5, 0.44), Vector3(3.3, 0.34, 0.34), IRON, Basis(Vector3.BACK, side * 0.2))
		structure_down.tube(eye, EYE_RADIUS + 0.26, EYE_RADIUS + 0.2, 0.34, IRON, 28, Basis(Vector3.RIGHT, PI * 0.5))
		structure_down.tube(eye + Vector3(0, 0, 0.16), EYE_RADIUS + 0.1, EYE_RADIUS + 0.1, 0.05, SOOT, 28, Basis(Vector3.RIGHT, PI * 0.5))
		cold_down.led(eye + Vector3(0, 0, 0.205), Vector3(EYE_RADIUS * 1.62, EYE_RADIUS * 1.62, 0.03), Color("#7c0f0a"))
		cold_down.slab("panel", foot + Vector3(side * 4.1, 1.7, 0.16), Vector3(1.1, 3.4, 0.4), Color("#43373a"))
		for index in 5: cold_down.led(foot + Vector3(side * 4.1, 0.7 + index * 0.42, 0.38), Vector3(0.62, 0.05, 0.03), SAFE.darkened(1.0 - (0.35 + 0.15 * index)))
		# Trunk cables come off the brow like horns.
		for strand in 3:
			var horn: Array[Vector3] = [foot + Vector3(side * (2.4 + strand * 0.24), 3.9, 0.2), foot + Vector3(side * (3.3 + strand * 0.3), 4.5, 0.4), foot + Vector3(side * (4.7 + strand * 0.3), 4.7, 0.3), foot + Vector3(side * (5.6 + strand * 0.2), 5.9, 0.0)]
			cold_down.pipe(horn, 0.11 - strand * 0.02, SOOT.lightened(0.06), false)
	# The mouth: card slots, each with a card hanging out of it.
	cold_down.slab("panel", foot + Vector3(0, 0.62, 0.22), Vector3(6.4, 0.86, 0.44), Color("#3d3235"))
	kit_down.detail.box(foot + Vector3(0, 0.66, 0.45), Vector3(5.7, 0.44, 0.03), Color("#0a0506"))
	cold_down.led(foot + Vector3(0, 0.86, 0.46), Vector3(5.5, 0.05, 0.03), SAFE)
	for tooth in 15:
		var long := 0.2 + 0.16 * Props.scatter(tooth * 3.7)
		kit_down.detail.box(foot + Vector3(-2.6 + tooth * 0.372, 0.84 - long * 0.5, 0.49), Vector3(0.26, long, 0.015), PAPER.darkened(0.1 + 0.2 * Props.scatter(tooth)), Basis(Vector3.RIGHT, -0.12))
	# Between the eyes, the slot the tape runs through.
	cold_down.slab("panel", foot + Vector3(0, 2.0, 0.2), Vector3(0.9, 1.5, 0.4), Color("#4a3d3f"))
	cold_down.led(foot + Vector3(0, 1.85, 0.42), Vector3(0.07, 0.9, 0.03), SAFE.darkened(1.0 - (0.8)))
	cold_down.sign_board(foot + Vector3(0, 0.12, 0.5), "名冊主機 請保持安靜", Vector2(2.9, 0.3), SOOT, PAPER)
	kit_down.blocker(Vector3((world.CURTAIN_FROM + world.CURTAIN_TO) * 0.5, y + 1.0, -8.55), Vector3(world.CURTAIN_TO - world.CURTAIN_FROM + 0.4, 2.0, 1.9), 0.0, "metal")
	for side: float in [-1.0, 1.0]: cold_down.reflection(Vector3(foot.x + side * EYE_SPREAD, y, -7.9), 1.6, SAFE, 1.7, 0.4)
	cold_down.reflection(Vector3(foot.x, y, -8.2), 0.8, SAFE, 4.6, 0.28)


## The stage: boards painted black, hooded lamps along the front, the machine's
## trunk cable laid straight across it into the pit.
func _build_stage() -> void:
	var stage: Dictionary = world.pad("stage")
	var rect: Rect2 = stage.rect
	var y: float = stage.y
	kit_down.detail.box(Vector3(rect.get_center().x, y - 0.05, rect.end.y + LIP + 0.02), Vector3(rect.size.x + 0.4, 0.12, 0.06), ASH)
	for lamp in 11:
		var x := rect.position.x + 1.6 + float(lamp) * (rect.size.x - 3.2) / 10.0
		var at := Vector3(x, y, rect.end.y - 0.12)
		kit_down.detail.box(at + Vector3(0, 0.08, 0.02), Vector3(0.44, 0.16, 0.18), SOOT)
		cold_down.led(at + Vector3(0, 0.09, -0.08), Vector3(0.34, 0.08, 0.03), SAFE.darkened(1.0 - (0.3 if lamp % 5 == 3 else 1.0)))
		cold_down.pool(at + Vector3(0, 0.02, -0.5), 0.75, SAFE, 0.3)
	# Racks in the wings, behind the two pairs of stands.
	for spec: Array in [[-16.4, 3.0, 2.7], [-2.6, 3.0, 2.4]]: props_down.racks(Vector3(spec[0], y, -10.1), Vector3(spec[1], spec[2], 0.9))
	# Worn boards, plates over the cable run, tape marks for a cast that never came.
	for index in 9: cold_down.slab("planks", Vector3(-16.4 + index * 1.75, y + 0.004 + 0.002 * (index % 3), -4.4 + 1.3 * sin(index * 1.9)), Vector3(1.6, 0.03, 1.1), Color("#574849").darkened(0.25 * Props.scatter(index)), 0.0)
	for line in 5:
		var x := -11.1 + line * 0.9
		var run: Array[Vector3] = [Vector3(x, y + 0.045, -8.3), Vector3(x + 0.12 * sin(line * 2.0), y + 0.045, -5.6), Vector3(-10.2 + line * 0.2, y + 0.045, -3.0), Vector3(-10.2 + line * 0.2, y + 0.04, -1.74), Vector3(-10.2 + line * 0.2, world.FLOOR - 0.2, -1.62)]
		cold_down.pipe(run, 0.04, SOOT.lightened(0.08) if line != 2 else BLOOD, false)
	cold_down.slab("grate", Vector3(-9.8, y + 0.075, -4.3), Vector3(1.3, 0.03, 1.2), ASH)
	for mark: Array in [[-13.6, -4.2, 0.2], [-8.1, -6.1, -0.1], [-5.6, -6.4, 0.4], [-12.4, -2.8, 0.7]]:
		for bar: float in [0.785, -0.785]: kit_down.detail.box(Vector3(mark[0], y + 0.026, mark[1]), Vector3(0.36, 0.01, 0.06), PAPER.darkened(0.3), Basis(Vector3.UP, float(mark[2]) + bar))
	cold_down.stencil("燈下請站好", world.SPOTLIGHT_POINT + Vector3(2.0, 0.03, 0.75), 0.34, PAPER)


## The pit: a parapet of pipe rail, instruments nobody has put away, and the
## mainframe's cable coming down through the music.
func _build_pit() -> void:
	var pit: Dictionary = world.pad("pit")
	var rect: Rect2 = pit.rect
	var y: float = pit.y
	var gap := Vector2(-11.4, -9.6)
	for piece: Vector2 in [Vector2(rect.position.x - 0.3, gap.x), Vector2(gap.y, rect.end.x + 0.3)]:
		cold_down.slab("concrete", Vector3((piece.x + piece.y) * 0.5, (y + world.FLOOR + 0.35) * 0.5, rect.end.y + 0.45), Vector3(piece.y - piece.x, world.FLOOR + 0.35 - y, 0.5), Color("#4b4042"))
		cold_down.railing(Vector3(piece.x + 0.05, world.FLOOR + 0.3, rect.end.y + 0.45), Vector3(piece.y - 0.05, world.FLOOR + 0.3, rect.end.y + 0.45), 0.6, IRON.lightened(0.05), 0.12, false)
	cold_down.slab("concrete", Vector3(rect.get_center().x, (world.CAVERN_Y + world.FLOOR + 0.2) * 0.5, -1.0), Vector3(rect.size.x + 0.6, world.FLOOR + 0.2 - world.CAVERN_Y, 1.6), Color("#403638"))
	for side: float in [-1.0, 1.0]:
		cold_down.slab("concrete", Vector3(rect.get_center().x + side * (rect.size.x * 0.5 + 0.3), (world.CAVERN_Y + world.FLOOR + 0.35) * 0.5, rect.get_center().y + 0.2), Vector3(0.6, world.FLOOR + 0.35 - world.CAVERN_Y, rect.size.y + 0.6), Color("#4b4042"))
	# Beside the pit and the stage stairs, channels at floor level full of cable.
	for piece: Rect2 in [Rect2(-21.2, -1.8, 3.4, 6.4), Rect2(-15.8, -1.8, 0.9, 6.4), Rect2(-4.3, -1.8, 0.5, 6.4), Rect2(-1.8, -1.8, 2.4, 6.4), Rect2(-14.9, 3.7, 10.6, 0.9)]:
		cold_down.slab("concrete", Vector3(piece.get_center().x, (world.CAVERN_Y + world.FLOOR - 0.4) * 0.5, piece.get_center().y), Vector3(piece.size.x, world.FLOOR - 0.4 - world.CAVERN_Y, piece.size.y), Color("#2f2729"))
	for index in 6:
		var x := -20.7 + index * 0.44
		var run: Array[Vector3] = [Vector3(x, world.FLOOR - 0.32, 4.5), Vector3(x + 0.1 * sin(index * 2.0), world.FLOOR - 0.32, 1.0), Vector3(x, world.FLOOR - 0.3, -1.7)]
		cold_down.pipe(run, 0.06 + 0.02 * (index % 3), SOOT.lightened(0.04 * (index % 3)), index % 2 == 0)
	props_down.racks(Vector3(-0.6, world.FLOOR - 0.45, 0.6), Vector3(1.6, 1.5, 0.8))
	props_down.racks(Vector3(-0.6, world.FLOOR - 0.45, 2.9), Vector3(1.6, 1.0, 0.8))
	# The cable that came down off the stage, along the pit's back ledge and out.
	for line in 4:
		var run: Array[Vector3] = [Vector3(-10.0 + line * 0.18, world.FLOOR + 0.26, -1.5), Vector3(-10.0 + line * 0.18, world.FLOOR + 0.26, -0.7 + line * 0.14), Vector3(-14.2, world.FLOOR + 0.26, -0.7 + line * 0.14)]
		cold_down.pipe(run, 0.05, SOOT.lightened(0.06) if line else BLOOD, line == 1)
	# Stands with the same page on every one of them.
	for index in 6:
		var at := Vector3(rect.position.x + 1.0 + float(index) * 1.6, y, rect.position.y + 0.9 + 0.3 * float(index % 2))
		if absf(at.x - world.PIT_POINT.x) < 0.9: continue
		kit_down.detail.box(at + Vector3(0, 0.45, 0), Vector3(0.04, 0.9, 0.04), IRON)
		kit_down.detail.box(at + Vector3(0, 0.95, 0.02), Vector3(0.42, 0.3, 0.03), SOOT.lightened(0.08), Basis(Vector3.RIGHT, -0.5))
		kit_down.detail.box(at + Vector3(0, 0.965, 0.045), Vector3(0.34, 0.24, 0.012), PAPER, Basis(Vector3.RIGHT, -0.5))
		cold_down.led(at + Vector3(0, 1.12, -0.02), Vector3(0.22, 0.03, 0.05), SAFE.darkened(1.0 - (0.5 + 0.1 * index)))
	var podium := Vector3(-12.6, y, 2.3)
	kit_down.contact(podium, 1.44, 1.26)
	cold_down.slab("planks", podium + Vector3(0, 0.12, 0), Vector3(0.9, 0.24, 0.7), Color("#54464a"))
	kit_down.detail.box(podium + Vector3(0, 0.72, -0.26), Vector3(0.05, 1.0, 0.05), IRON)
	kit_down.detail.box(podium + Vector3(0, 1.1, -0.24), Vector3(0.56, 0.36, 0.04), SOOT.lightened(0.08), Basis(Vector3.RIGHT, -0.5))
	kit_down.blocker(podium + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.7), 0.0, "paper")


## 104 seats, numbered; theatre_life hangs the numbers and lights them.
func _build_seats() -> void:
	var seats := props_down.seat_batch()
	for row_index in SEAT_ROWS.size():
		var row: Array = SEAT_ROWS[row_index]
		var floor: Dictionary = world.pad(row[0])
		var z: float = (floor.rect as Rect2).position.y + float(row[1])
		for block: Array in SEAT_BLOCKS:
			var from: float = block[0]
			var to: float = block[1]
			var count := int((to - from) / SEAT_PITCH)
			for index in count:
				var x := from + (float(index) + 0.5) * (to - from) / float(count)
				var worn := Props.scatter(x * 3.0 + z)
				seats.add(Vector3(x, floor.y, z), Vector3.ONE, Basis(Vector3.UP, (worn - 0.5) * 0.05), Color.WHITE.darkened(0.3 * worn))
				seat_backs.append(Vector3(x, floor.y + 0.6, z + 0.256))
			if row[0] == "stalls" and row[1] > 2.0: continue
			var depth := 2.1 if row[0] == "stalls" else 1.0
			var centre_z := z + (0.55 if row[0] == "stalls" else 0.02)
			kit_down.blocker(Vector3((from + to) * 0.5, floor.y + 1.0, centre_z), Vector3(to - from + 0.1, 2.0, depth), 0.0, "bench")
	# The aisle: a runner worn through to the concrete, and where to queue.
	for id: String in ["stalls", "tier1", "tier2"]:
		var floor: Dictionary = world.pad(id)
		var rect: Rect2 = floor.rect
		for index in int(rect.size.y / 1.1):
			if Props.scatter(rect.position.y + index) < 0.2: continue
			cold_down.slab("planks", Vector3(-10.5, floor.y + 0.006, rect.position.y + 0.55 + index * 1.1), Vector3(1.9, 0.02, 1.02), Color("#5d1518").darkened(0.35 * Props.scatter(index * 2.0 + rect.position.y)))
		for x: float in [-20.2, -0.8]: cold_down.slab("tile", Vector3(x, floor.y + 0.005, rect.get_center().y), Vector3(1.4, 0.02, rect.size.y - 0.3), Color("#5a4e50"))
	cold_down.stencil("209 - 260", Vector3(-10.5, world.pad("stalls").y + 0.03, 5.0), 0.3, PAPER)
	cold_down.stencil("261 - 286", Vector3(-10.5, world.pad("tier1").y + 0.03, 12.1), 0.3, PAPER)
	cold_down.stencil("287 - 312", Vector3(-10.5, world.pad("tier2").y + 0.03, 15.8), 0.3, PAPER)
	# The one seat somebody keeps a lamp over.
	var last := seat_backs[seat_backs.size() - 1]
	props_down.safelight(last + Vector3(0, 1.9, -0.2), world.pad("tier2").y, 0.9, 0.3)
	kit_down.detail.box(last + Vector3(0.0, -0.24, -0.26), Vector3(0.3, 0.02, 0.2), PAPER)
	# Film dropped in the aisles, a coat over a seat, one shoe.
	for index in 7: props_down.can(Vector3(-19.0 + index * 2.9, world.pad("tier2").y, 15.9 + 0.2 * sin(index * 3.0)), 0.2, 0.06, STONE.darkened(0.2 * (index % 3)))
	for spec: Array in [[17, Color("#39434a")], [70, Color("#4b3f37")]]:
		var over: Vector3 = seat_backs[spec[0]] + Vector3(0.02, 0.2, -0.05)
		kit_down.detail.box(over, Vector3(0.5, 0.09, 0.22), spec[1])
		for sleeve: float in [-1.0, 1.0]: kit_down.detail.box(over + Vector3(sleeve * 0.22, -0.2, 0.12), Vector3(0.1, 0.42, 0.05), (spec[1] as Color).darkened(0.15), Basis(Vector3.BACK, sleeve * 0.1))
	for shoe in 2: kit_down.detail.box(Vector3(-20.4 + shoe * 0.2, world.FLOOR + 0.05, 8.2), Vector3(0.12, 0.1, 0.28), SOOT.lightened(0.12), Basis(Vector3.UP, 0.2 * shoe))


## The corridor behind the stage: the film store down one side, the darkroom
## down the other. Negatives hang across it; theatre_life stirs them.
func _build_corridor() -> void:
	var corridor: Dictionary = world.pad("corridor")
	var rect: Rect2 = corridor.rect
	var y: float = corridor.y
	var x := rect.position.x - 0.72
	cold_down.slab("brick", Vector3(x - 0.2, y + 1.7, rect.get_center().y), Vector3(0.3, 4.9, rect.size.y + 1.0), Color("#4e4143"))
	for spec: Vector2 in [Vector2(-9.4, -1.6), Vector2(-1.2, 8.3), Vector2(11.6, 17.4)]: props_down.film_shelf(Vector3(x + 0.22, y, (spec.x + spec.y) * 0.5), spec.y - spec.x, PI * 0.5)
	for line in 3:
		var pipe: Array[Vector3] = [Vector3(x + 0.12, y + 3.1 + line * 0.24, rect.position.y), Vector3(x + 0.12, y + 3.1 + line * 0.24, rect.end.y)]
		cold_down.pipe(pipe, 0.07, [IRON, BLOOD, ASH][line], true)
	# The north end: a sealed door with the number of what is behind it.
	cold_down.slab("concrete", Vector3(rect.get_center().x, y + 1.6, rect.position.y - 0.45), Vector3(rect.size.x + 1.4, 3.2, 0.4), Color("#5a4e50"))
	cold_down.slab("panel", Vector3(rect.get_center().x + 0.3, y + 1.15, rect.position.y - 0.2), Vector3(1.9, 2.3, 0.16), Color("#6b5c5e"))
	cold_down.sign_board(Vector3(rect.get_center().x + 0.3, y + 2.55, rect.position.y - 0.12), "片庫 1204 捲", Vector2(1.9, 0.38), SOOT, PAPER)
	cold_down.neon_frame(Vector3(rect.get_center().x + 0.3, y + 1.15, rect.position.y - 0.1), Vector2(1.9, 2.3), SAFE, 0.0, 0.45)
	# Floor: tiles gone, plates over them, the line to the exit.
	for index in 11:
		var z := rect.position.y + 1.4 + index * 2.4
		var chance := Props.scatter(index * 5.1)
		cold_down.slab(["plates", "concrete", "grate"][index % 3], Vector3(-24.9 + 0.8 * sin(index * 2.3), y + 0.005 + 0.002 * (index % 3), z), Vector3(1.5 + chance, 0.025, 1.1 + 0.5 * chance), Color("#63575a").darkened(0.3 * chance), 0.06 * (chance - 0.5))
	for index in 22: kit_down.detail.box(Vector3(-23.15, y + 0.02, rect.position.y + 0.8 + index * 1.2), Vector3(0.07, 0.012, 0.6), BLOOD.lightened(0.08) if index % 4 else PAPER.darkened(0.3))
	cold_down.stencil("請勿開白燈", Vector3(-24.6, y + 0.03, 4.3), 0.42, PAPER)
	cold_down.stencil("出口", Vector3(-24.8, y + 0.03, 14.6), 0.5, PAPER)
	# Costume rail frame (its costumes swing in theatre_life).
	var rail: Vector3 = world.COSTUME_RAIL
	for end: float in [-1.0, 1.0]:
		kit_down.detail.tube(rail + Vector3(0, 0.95, end * 1.25), 0.035, 0.035, 1.9, ASH, 7)
		kit_down.detail.box(rail + Vector3(0, 0.05, end * 1.25), Vector3(0.5, 0.1, 0.1), IRON)
	kit_down.detail.box(rail + Vector3(0, 1.88, 0), Vector3(0.05, 0.05, 2.6), ASH)
	kit_down.contact(rail, 1.17, 3.38)
	kit_down.blocker(rail + Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 2.7), 0.0, "velvet")
	# The developing bench: three trays, a tap, a clock stopped on the hour it happened.
	var bench := Vector3(-22.72, y, 0.35)
	cold_down.slab("plates", bench + Vector3(0, 0.72, 0), Vector3(0.72, 0.07, 3.5), ASH)
	for leg: float in [-1.65, 0.0, 1.65]: kit_down.detail.box(bench + Vector3(-0.28, 0.35, leg), Vector3(0.06, 0.7, 0.06), IRON)
	for index in 4: kit_down.detail.tube(bench + Vector3(0.1, 0.2, -1.3 + index * 0.8), 0.14, 0.14, 0.38, [BONE, IRON, VELVET, ASH][index], 9)
	for z: float in TRAYS:
		kit_down.detail.box(Vector3(bench.x, y + 0.80, z), Vector3(0.62, 0.1, 0.92), SOOT.lightened(0.05))
	kit_down.blocker(bench + Vector3(0.05, 1.0, 0), Vector3(0.75, 2.0, 3.5), 0.0, "velvet")
	# The night desk: a log, a lamp, a chair pushed back.
	var desk := Vector3(-22.75, y, 13.0)
	cold_down.slab("planks", desk + Vector3(0, 0.74, 0), Vector3(0.8, 0.07, 1.5), Color("#5e4d4c"))
	for leg: Vector2 in [Vector2(-0.33, -0.68), Vector2(-0.33, 0.68), Vector2(0.33, -0.68), Vector2(0.33, 0.68)]: kit_down.detail.box(desk + Vector3(leg.x, 0.36, leg.y), Vector3(0.06, 0.72, 0.06), IRON)
	kit_down.detail.box(desk + Vector3(-0.08, 0.80, 0.1), Vector3(0.44, 0.04, 0.62), PAPER, Basis(Vector3.UP, 0.08))
	kit_down.detail.box(desk + Vector3(-0.08, 0.825, 0.1), Vector3(0.44, 0.012, 0.02), IRON, Basis(Vector3.UP, 0.08))
	for line in 7: kit_down.detail.box(desk + Vector3(-0.08, 0.823, -0.14 + line * 0.075 + (0.03 if line > 3 else 0.0)), Vector3(0.32, 0.006, 0.014), ASH, Basis(Vector3.UP, 0.08))
	kit_down.detail.tube(desk + Vector3(0.18, 1.02, -0.52), 0.15, 0.06, 0.14, IRON, 10)
	cold_down.led(desk + Vector3(0.18, 0.945, -0.52), Vector3(0.2, 0.03, 0.2), SAFE)
	kit_down.detail.tube(desk + Vector3(0.24, 0.88, -0.52), 0.02, 0.02, 0.24, IRON, 5)
	kit_down.blocker(desk + Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 1.5), 0.0, "paper")
	kit_down.contact(desk, 1.4, 2.1)
	# Crates of film between the stand sites.
	for spec: Vector3 in [Vector3(-26.4, -6.4, 1.0), Vector3(-26.5, 15.9, 2.0), Vector3(-26.4, -1.0, 0.0)]:
		cold_down.crate(Vector3(spec.x, y, spec.y), 0.8, Color("#5b4c4b"), 0.2 + spec.y)
		props_down.can_stack(Vector3(spec.x, y + 0.8, spec.y), 3 + int(spec.z) * 2, spec.y * 3.0)
		kit_down.blocker(Vector3(spec.x, y + 1.0, spec.y), Vector3(0.9, 2.0, 0.9), 0.0, "velvet")
	# The way out at the south end, kept low: it stands between the lens and the walker.
	var door := Vector3(rect.get_center().x, y, rect.end.y + 0.3)
	for step in 3: cold_down.slab("concrete", door + Vector3(0, 0.08 + float(step) * 0.16, 0.2 + float(step) * 0.28), Vector3(2.6, 0.16, 0.3), Color("#655a5c").darkened(0.06 * float(step)))
	for side: float in [-1.0, 1.0]:
		cold_down.slab("concrete", door + Vector3(side * 1.5, 0.5, 0.75), Vector3(0.24, 1.0, 0.24), Color("#5a4e50"))
		cold_down.led(door + Vector3(side * 1.5, 1.05, 0.75), Vector3(0.12, 0.07, 0.12), Color("#ffd9cf"))
	cold_down.pool(door + Vector3(0, 0.02, -0.5), 1.4, Color("#ffb9a8"), 0.5)
	var exit := cold_down.sign_board(door + Vector3(0, 1.3, 0.8), "出口 · 回到地面", Vector2(1.9, 0.36), SOOT, Color("#ffd9cf"))
	exit.name = "TheatreExit"
	kit_down.blocker(door + Vector3(0, 1.0, 1.1), Vector3(3.4, 2.0, 0.5), 0.0, "velvet")


## The house's side walls are cabinets, low enough to see over, with a doorway
## from the corridor; hooded lamps where the sconces used to be.
func _build_walls() -> void:
	var y: float = world.CAVERN_Y
	for piece: Vector2 in [Vector2(-1.6, 4.4), Vector2(7.8, 17.6)]:
		props_down.racks(Vector3(-21.75, y, (piece.x + piece.y) * 0.5), Vector3(0.6, world.FLOOR + 2.7 - y, piece.y - piece.x))
	props_down.racks(Vector3(0.75, y, 10.5), Vector3(0.6, world.FLOOR + 2.5 - y, 13.0))
	for spec: Array in [[-20.5, 7.0], [-0.7, 11.6], [-20.4, 14.9]]: props_down.safelight(Vector3(spec[0], world.FLOOR + 2.9, spec[1]), world.floor_height(Vector2(spec[0], spec[1]), true), 1.1, 0.2)
	for spec: Array in [[-24.8, -4.4], [-24.9, 5.4], [-24.6, 12.4]]: props_down.safelight(Vector3(spec[0], world.FLOOR + 3.0, spec[1]), world.FLOOR, 1.4, 0.2)
	props_down.safelight(Vector3(-14.4, world.FLOOR + 4.2, -5.6), world.pad("stage").y, 1.3, 0.16)


## The curtain-call dais faces the wall of the missing: 312 pigeonholes, a
## photograph in 311 of them, a camera set up for whoever comes to stand here.
func _build_roster_wall() -> void:
	var bow: Dictionary = world.pad("bow")
	var rect: Rect2 = bow.rect
	var y: float = bow.y
	var spot: Vector3 = world.PHOTO_SPOT
	var wall := Vector3(ROSTER.x, y, rect.position.y - 0.05)
	cold_down.slab("concrete", wall + Vector3(0, 1.9, -0.3), Vector3(5.1, 4.1, 0.4), Color("#4b4042"))
	cold_down.slab("panel", wall + Vector3(0, 0.12, -0.02), Vector3(4.9, 0.24, 0.24), Color("#5a4c4e"))
	roster = world.material_cache.get("theatre:roster")
	if roster == null:
		roster = ShaderMaterial.new()
		roster.shader = PIGEONHOLES
		world.material_cache["theatre:roster"] = roster
		world.component_motion.register_shader(roster)
	var holes := QuadMesh.new()
	holes.size = ROSTER_SIZE
	var lit: MeshInstance3D = world._mesh(holes, wall + Vector3(0, ROSTER.y, -0.08), roster, false)
	lit.name = "TheatreRosterWall"
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]: kit_down.detail.box(wall + Vector3(side * 2.32, 1.9, -0.02), Vector3(0.18, 3.3, 0.2), IRON)
	cold_down.sign_board(wall + Vector3(-0.3, 3.62, 0.02), "未歸 312 人 感謝配合", Vector2(3.6, 0.4), SOOT, PAPER)
	cold_down.reflection(Vector3(wall.x, y, wall.z + 0.15), 1.5, SAFE, 4.0, 0.34)
	kit_down.blocker(wall + Vector3(0, 1.0, 0.0), Vector3(4.9, 2.0, 0.4), 0.0, "paper")
	# Floor: a cross to stand on, the words round it, a rail that stops at the drop.
	for bar: float in [0.785, -0.785]: kit_down.detail.box(spot + Vector3(0, 0.02, 0), Vector3(0.9, 0.012, 0.13), PAPER, Basis(Vector3.UP, bar))
	var label := cold_down.stencil("合照位置", spot + Vector3(0, 0.03, 0.85), 0.34, PAPER)
	label.name = "TheatrePhotoSpot"
	cold_down.railing(Vector3(rect.end.x + 0.1, y, rect.position.y + 0.4), Vector3(rect.end.x + 0.1, y, rect.end.y), 0.9, IRON.lightened(0.05), 0.1, false)
	for index in 5: cold_down.slab(["planks", "grate", "tile"][index % 3], Vector3(1.7 + 0.55 * index, y + 0.005 + 0.002 * (index % 2), -4.2 - 0.6 * (index % 3)), Vector3(1.0, 0.02, 0.9), Color("#54484a"), 0.0)
	var camera := Vector3(rect.end.x - 0.4, y, rect.end.y - 0.5)
	for leg in 3:
		var angle := TAU * float(leg) / 3.0 + 0.4
		var foot := camera + Vector3(cos(angle) * 0.3, 0, sin(angle) * 0.3)
		var head := camera + Vector3(0, 1.15, 0)
		kit_down.detail.tube((foot + head) * 0.5, 0.025, 0.025, foot.distance_to(head), ASH, 5, ColdKit._along(head - foot))
	kit_down.detail.box(camera + Vector3(0, 1.3, 0), Vector3(0.36, 0.28, 0.3), SOOT.lightened(0.08), Basis(Vector3.UP, 0.5))
	kit_down.detail.tube(camera + Vector3(-0.1, 1.3, -0.2), 0.1, 0.08, 0.2, IRON, 9, Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, PI * 0.5))
	cold_down.led(camera + Vector3(0.05, 1.47, 0), Vector3(0.06, 0.05, 0.06), SAFE.darkened(1.0 - (0.35)))
	kit_down.blocker(camera + Vector3(0, 1.0, 0), Vector3(0.7, 2.0, 0.7), 0.0, "flash")


func _build_signs() -> void:
	for spec: Array in SIGNS:
		var at := Vector3(float(spec[1]), 0, float(spec[2]))
		at.y = world.floor_height(Vector2(at.x, at.z), true)
		if is_nan(at.y): at.y = world.FLOOR
		for x: float in [-0.5, 0.5]: kit_down.detail.box(at + Vector3(x, 3.1, 0), Vector3(0.03, 1.1, 0.03), IRON)
		var title := cold_down.sign_board(at + Vector3(0, 2.4, 0), world._area_label(String(spec[0])), Vector2(1.5, 0.44), SOOT, PAPER)
		cold_down.led(at + Vector3(0, 2.14, 0.05), Vector3(1.3, 0.035, 0.03), SAFE.darkened(1.0 - (0.7)))
		title.name = "TheatreSign_" + String(spec[0])


## Kept stand sites: a cabinet still in its transport wrap, and a "準備中" tag.
func _build_sites() -> void:
	var index := 0
	for site: Dictionary in world.open_sites():
		var at: Vector3 = site.stand
		var turn := (fposmod(float(index) * 0.618, 1.0) - 0.5) * 0.3
		cold_down.slab("planks", at + Vector3(0, 0.06, 0), Vector3(1.4, 0.12, 0.9), Color("#54464a"), turn)
		props_down.racks(at + Vector3(0, 0.12, 0), Vector3(1.26, 1.0, 0.8))
		var tag := at + Basis(Vector3.UP, turn) * Vector3(-0.45, 0, 0.62)
		kit_down.detail.box(tag + Vector3(0, 0.36, 0), Vector3(0.05, 0.72, 0.05), IRON)
		kit_down.detail.box(tag + Vector3(0, 0.78, 0), Vector3(0.6, 0.3, 0.05), PAPER)
		site_tags.append(world.StandSites.tag(world, tag + Vector3(0, 0.78, 0.08), SOOT, PAPER))
		kit_down.blocker(at + Vector3(0, 1.0, 0), world.ArcadeStands.FOOTPRINT)
		index += 1


## The vault's lamps: they join the shared lamp budget but burn whatever the
## hour above; the two house lights dim as the house goes dark.
func _build_lamps() -> void:
	for spec: Array in LAMPS:
		var light: OmniLight3D = kit_down.lamp_light((spec[0] as Vector3) + Vector3(0, world.FLOOR, 0), float(spec[1]), spec[2])
		light.set_meta(&"level", float(spec[3]))
		if bool(spec[4]): light.set_meta(&"house", true)
