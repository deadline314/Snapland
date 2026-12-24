extends RefCounted
## Everything in the Yoyo Hotel that never moves on its own. Four open rooms stand
## under a stack of rented capsules: the desk where hours are bought, the corridor
## between ward screens, the room where luggage outlives its owners, and the last
## room, with one capsule pulled out. Built once through the scenery kit; the staff
## and every machine that still runs are hotel_life.
##
## Hospital green and iron grey everywhere. One colour is lit: the ward's pale teal,
## in the tubes and behind the portholes.

const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
const POD := preload("res://game/world/hotel_pod.gdshader")
const IslandShape := preload("res://game/world/island_shape.gd")
const G := 0.20
const WALL_Z := -13.55
const WALL_DEPTH := 0.3
const WALL_HEIGHT := 4.2
## South face of the back wall and of the capsule stack above it.
const FACE := WALL_Z + WALL_DEPTH * 0.5
const DOOR_FROM := -10.8
const DOOR_TO := -7.2
const DOOR_HEIGHT := 2.9
## The stack over the back wall, west to east: from x, to x, top, capsule columns and
## rows. It stays low over the door, so a visitor at the gate is never hidden.
const STACKS := [[-16.9, -11.4, 10.9, 3, 4], [-6.5, 3.1, 9.4, 5, 3], [3.1, 10.1, 8.0, 4, 2], [10.1, 16.9, 6.5, 3, 1]]
const POD_ROW := 1.42
## Partitions between rooms (and the two end walls): x, front z.
const PARTITIONS := [[-16.8, -3.0], [-5.2, -3.0], [2.0, -3.4], [9.0, -3.4], [16.8, -2.4]]
## The two folding screens of the corridor: x of their centre line.
const PAGE_WALLS := [-4.45, 1.25]
const PAGE_FROM := -12.9
const PAGE_TO := -3.0
const PAGE_FOLDS := 12
const PAGE_AMPLITUDE := 0.32
## Terrace edge, west to east: the railing follows it.
const RAIL := [Vector2(-16.5, -3.0), Vector2(-16.5, 7.9), Vector2(-5.2, 7.9), Vector2(-5.2, 10.5), Vector2(2.0, 10.5), Vector2(2.0, 8.9),
	Vector2(9.0, 8.9), Vector2(9.0, 9.5), Vector2(16.5, 9.5), Vector2(16.5, -2.4)]
const LAMP_POSTS: Array[Vector2] = [Vector2(-16.0, 7.3), Vector2(1.5, 10.0), Vector2(8.5, 8.4), Vector2(16.0, 9.0)]
## Beds in the corridor: x, z, somebody in it.
const WARD_BEDS := [[-3.15, -10.7, true], [-3.15, -4.6, true], [0.0, -11.3, false], [0.0, -8.0, true], [0.0, -4.9, true]]
## Horizontal sleep tubes on the dream room's floor.
const FLOOR_TUBES: Array[Vector2] = [Vector2(10.35, -8.4), Vector2(10.35, -5.2)]
const CHIMNEY := Vector3(14.9, G, -14.4)
const CHIMNEY_TOP := 12.6
const DRUMS: Array[Vector3] = [Vector3(7.45, G + 0.82, -12.44), Vector3(8.45, G + 0.82, -12.44)]
const BELLOWS := Vector3(15.1, G + 0.95, -11.7)
const SHOE_DOOR := Vector3(3.94, G + 0.32, -4.32)
const LOCK := Vector3(-11.45, G + 1.32, -12.62)
const METER := Vector3(-5.85, G + 1.33, -5.02)
const VENDING := Vector3(-6.15, G, -12.85)
const TRACK := Rect2(3.0, -11.4, 5.0, 5.6)
const TRACK_Y := 3.55

const ACCENT := Color("#b8fff0")
const TILE := Color("#93a99b")
const PAINT_LOW := Color("#6d8a7b")
const PAINT_HIGH := Color("#9ba69d")
const IRON := Color("#39423f")
const STEEL := Color("#7f8c87")
const ENAMEL := Color("#a9b6ad")
const SHEET := Color("#b4beb6")
const SCREEN := Color("#6f8f80")
const RUBBER := Color("#191e1d")
const PAPER := Color("#cfd2c4")
const LIQUID := Color("#7fd9c6")

var world: Node3D
var kit: Kit
var cold: Cold
var pages: ShaderMaterial
var pods: ShaderMaterial
var hotel_sign: Label3D
var site_tags: Array[Label3D] = []
## The wall's own solid pieces; they step aside together when someone walks behind.
var _stack: Cold
## Capsule places collected while the stack is built, glazed after it is sealed.
var _panes: Array[Array] = []


func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	cold = Cold.new(kit)


func build() -> void:
	pages = kit.cloth_material("hotel-pages", 0.03)
	pods = ShaderMaterial.new()
	pods.shader = POD
	world.material_cache["hotel:pods"] = pods
	world.component_motion.register_shader(pods)
	_build_ground()
	await world.build_pause()
	_build_stack()
	await world.build_pause()
	_build_roofline()
	_build_partitions()
	_build_lobby()
	await world.build_pause()
	_build_corridor()
	await world.build_pause()
	_build_lost_room()
	_build_dream_room()
	await world.build_pause()
	_build_terrace()
	_build_sites()
	_build_yard()
	await world.build_pause()
	_glaze()


## Tubes and portholes never go out; after dark they are all there is.
func apply_time_of_day(lamp_level: float) -> void:
	cold.set_night(maxf(lamp_level, 0.30), 0.5)
	pods.set_shader_parameter("energy", lerpf(0.95, 1.75, clampf(lamp_level / 0.82, 0.0, 1.0)))


## A cold surface in this place's own paint.
func surface(kind: String, tint: Color, wear := 0.8) -> Material:
	var key := "hotel:%s:%s" % [kind, tint.to_html(false)]
	if world.material_cache.has(key): return world.material_cache[key]
	var shared := cold.material(kind)
	if not shared is ShaderMaterial: return shared
	var made := shared.duplicate() as ShaderMaterial
	made.set_shader_parameter("tint", tint)
	made.set_shader_parameter("wear", wear)
	world.material_cache[key] = made
	return made


# --- Ground ------------------------------------------------------------------

func _build_ground() -> void:
	if world.embedded_in == null:
		# Standing alone the hotel brings its own ground past anything the camera shows.
		var plane := PlaneMesh.new()
		plane.size = Vector2(240, 240)
		var ground: MeshInstance3D = world._mesh(plane, Vector3(0, world.LAWN_Y, 0), surface("asphalt", Color("#5b645f"), 1.0))
		ground.name = "HotelLawn"
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tints := {"lobby": Color("#bfd2c5"), "corridor": Color("#d2dfd4"), "lost": Color("#a3b1a9"), "dream": Color("#b9d3c9")}
	for area: Dictionary in world.AREAS:
		_floor(area.room, surface("concrete" if area.id == "lost" else "tile", tints[area.id], 0.9)).name = "HotelFloor_" + String(area.id)
		_floor(area.terrace, surface("concrete", Color("#a5b1aa"), 0.9)).name = "HotelVeranda_" + String(area.id)
	var path_rect: Rect2 = Rect2(-11.2, -25.0, 4.4, 11.8) if world.embedded_in == null else world._site.approach
	kit.mound(path_rect, 0.18, 0.06, 0.7, surface("plates", Color("#6f7c76"), 1.0), 1.3).name = "HotelFrontPath"
	# Guide lines: from the door to the desk, then on to the last room. Nothing leads back.
	var line := ACCENT.darkened(0.42)
	_stripe([Vector2(-9.55, -13.2), Vector2(-9.55, -8.75), Vector2(-12.4, -8.75)], 0.11, line)
	_stripe([Vector2(-8.45, -13.2), Vector2(-8.45, 0.45), Vector2(12.25, 0.45), Vector2(12.25, -5.4)], 0.11, line)
	_stripe([Vector2(-8.25, -13.2), Vector2(-8.25, 0.25), Vector2(5.0, 0.25), Vector2(5.0, -5.8)], 0.07, Cold.HAZARD.darkened(0.25))
	# Trolley lanes along the terrace, a drain down the middle of each room front.
	for z: float in [0.0, 2.15]:
		for dash in 21: _patch(Vector2(-16.0 + 1.55 * float(dash), z), Vector2(0.9, 0.07), Color("#a7afa6"))
	for area: Dictionary in world.AREAS:
		var room: Rect2 = area.room
		cold.slab("grate", Vector3(room.get_center().x, G + 0.008, room.end.y + 0.35), Vector3(room.size.x - 0.9, 0.02, 0.34), Color("#4b5652"))
		cold.slab("concrete", Vector3(room.get_center().x, G + 0.02, room.end.y), Vector3(room.size.x - 0.3, 0.05, 0.16), Color("#5c6862"))
	# Bed bays on the terrace, chalked out and numbered; every one is taken.
	for bay in 7:
		var at := Vector2(-15.2 + 1.45 * float(bay), -1.35)
		if at.x > -6.6: break
		_bay(at, Vector2(1.15, 2.1))
	for spot: Array in [["等候線", -11.0, 2.75, 0.42], ["請勿逗留", 5.4, 1.62, 0.36], ["退房由此", 11.4, -2.3, 0.34], ["12", -15.2, -0.05, 0.3], ["13", -13.75, -0.05, 0.3], ["14", -12.3, -0.05, 0.3]]:
		cold.stencil(spot[0], Vector3(float(spot[1]), G, float(spot[2])), float(spot[3]), PAPER)
	# Kerb where the terrace drops to the yard.
	for index in RAIL.size() - 1:
		var from: Vector2 = RAIL[index]
		var to: Vector2 = RAIL[index + 1]
		var middle := (from + to) * 0.5
		var length := from.distance_to(to) + 0.2
		cold.slab("concrete", Vector3(middle.x, 0.10, middle.y), Vector3(length, 0.32, 0.26) if absf(to.x - from.x) > absf(to.y - from.y) else Vector3(0.26, 0.32, length), Color("#69756f"))


func _floor(rect: Rect2, finish: Material) -> MeshInstance3D:
	var center := rect.get_center()
	var slab: MeshInstance3D = world._box(Vector3(center.x, G - 0.15, center.y), Vector3(rect.size.x, 0.3, rect.size.y), Color.WHITE, true)
	world._set_registered_surface(slab, finish)
	return slab


func _stripe(points: Array[Vector2], width: float, color: Color) -> void:
	for index in points.size() - 1:
		var from := points[index]
		var to := points[index + 1]
		var size := (to - from).abs() + Vector2(width, width)
		_patch((from + to) * 0.5, size, color)


func _patch(at: Vector2, size: Vector2, color: Color) -> void:
	kit.detail.box(Vector3(at.x, G + 0.004, at.y), Vector3(size.x, 0.008, size.y), color)


func _bay(at: Vector2, size: Vector2) -> void:
	var chalk := Color("#8d978f")
	for side: float in [-0.5, 0.5]:
		_patch(at + Vector2(side * size.x, 0), Vector2(0.05, size.y), chalk)
	_patch(at + Vector2(0, -0.5 * size.y), Vector2(size.x, 0.05), chalk)


# --- The stack ---------------------------------------------------------------

func _build_stack() -> void:
	# Back wall, capsules and their galleries open together when the walker is behind them.
	world.occlusion_controller.begin_building()
	_stack = Cold.new(Kit.new(world))
	var top := G + WALL_HEIGHT
	var first: MeshInstance3D = null
	for area: Dictionary in world.AREAS:
		var room: Rect2 = area.room
		var from := room.position.x - (0.3 if area.id == "lobby" else 0.0)
		var to := room.end.x + (0.3 if area.id == "dream" else 0.0)
		var spans: Array[Vector2] = [Vector2(from, to)]
		if area.id == "lobby": spans = [Vector2(from, DOOR_FROM), Vector2(DOOR_TO, to)]
		for span: Vector2 in spans:
			var wall: MeshInstance3D = world._box(Vector3((span.x + span.y) * 0.5, G + WALL_HEIGHT * 0.5, WALL_Z), Vector3(span.y - span.x, WALL_HEIGHT, WALL_DEPTH), Color.WHITE, true)
			world._set_registered_surface(wall, surface("panel", Color("#aebcb1"), 0.3))
			wall.name = "HotelWall_" + String(area.id)
			if first == null: first = wall
			# Oil paint up to the shoulder, where the hands and trolleys reach.
			var middle := (span.x + span.y) * 0.5
			_stack.slab("tile", Vector3(middle, G + 0.72, FACE + 0.02), Vector3(span.y - span.x, 1.44, 0.05), PAINT_LOW)
			_stack.kit.detail.box(Vector3(middle, G + 1.47, FACE + 0.06), Vector3(span.y - span.x, 0.07, 0.07), IRON)
	_stack.slab("panel", Vector3(-9.0, (G + DOOR_HEIGHT + top) * 0.5, WALL_Z), Vector3(DOOR_TO - DOOR_FROM, WALL_HEIGHT - DOOR_HEIGHT, WALL_DEPTH), PAINT_HIGH)
	# The low link over the door carries the sign.
	_stack.slab("corrugated", Vector3(-8.95, top + 0.55, -14.0), Vector3(4.9, 1.1, 0.9), Color("#59655f"))
	for row: Array in STACKS:
		_tower(float(row[0]), float(row[1]), float(row[2]), int(row[3]), int(row[4]))
	_stack.kit.commit()
	world.get_node("SceneryDetail").name = "HotelStackTrim"
	world.occlusion_controller.finish_building(first.get_child(0))


## One block of the stack: iron frame, a gallery per floor and a grid of capsules.
func _tower(from: float, to: float, top: float, columns: int, rows: int) -> void:
	var trim := _stack.kit.detail
	var base := G + WALL_HEIGHT
	var width := to - from
	var middle := (from + to) * 0.5
	var back := -14.15
	_stack.slab("panel", Vector3(middle, (base + top) * 0.5, back), Vector3(width, top - base, 1.45), Color("#6f7f77"))
	_stack.slab("plates", Vector3(middle, top + 0.06, back), Vector3(width + 0.24, 0.16, 1.75), IRON)
	for x: float in [from + 0.08, to - 0.08]:
		trim.box(Vector3(x, (base + top) * 0.5, FACE + 0.10), Vector3(0.16, top - base, 0.18), IRON)
	var step := (width - 0.5) / float(columns)
	for row in rows:
		var y := base + 0.82 + POD_ROW * float(row)
		# Gallery: one plank wide, with a rail nobody has leaned on twice.
		_stack.slab("grate", Vector3(middle, y - 0.71, FACE + 0.33), Vector3(width, 0.05, 0.55), Color("#4d5954"))
		for x in columns + 1: trim.box(Vector3(from + 0.25 + step * float(x), y - 0.36, FACE + 0.57), Vector3(0.035, 0.66, 0.035), STEEL.darkened(0.3))
		trim.box(Vector3(middle, y - 0.04, FACE + 0.57), Vector3(width - 0.4, 0.035, 0.035), STEEL.darkened(0.2))
		for column in columns:
			_pod(_stack, Vector3(from + 0.25 + step * (float(column) + 0.5), y, FACE + 0.03), minf(1.24, step / 1.42))


## A capsule mouth: collar, hinge, number and a meter light. The pane comes later.
func _pod(into: Cold, at: Vector3, size := 1.0) -> void:
	var count := _panes.size()
	into.kit.batch("hotel-collar", _collar_mesh(), world._vertex_color_material("scenery-detail")).add(at, Vector3.ONE * size, Basis.IDENTITY, [Color("#c4cfc8"), Color("#aab7b0"), Color("#bfc6b8")][count % 3])
	# Whether the hour is paid. One in six has run out.
	var paid: float = [1.0, 1.0, 0.55, 1.0, 0.0, 1.0, 1.0, 0.8, 1.0, 1.0, 0.55, 1.0, 0.0][count % 13]
	_panes.append([at + Vector3(0, 0, 0.03), 1.06 * size, paid])


func _glaze() -> void:
	var pane := QuadMesh.new()
	pane.size = Vector2.ONE
	var glass := kit.batch("hotel-pods", pane, pods)
	for index in _panes.size():
		var row: Array = _panes[index]
		var size := float(row[1])
		var paid := float(row[2])
		glass.add(row[0], Vector3(size, size * 0.88, 1.0), Basis.IDENTITY, Color(fposmod(0.137 + 0.618 * float(index), 1.0), paid, 0.0).linear_to_srgb())
		var meter: Vector3 = row[0] + Vector3(0.66, 0.30, 0.03) * size
		if paid > 0.0: cold.led(meter, Vector3(0.05, 0.20 * paid, 0.02) * size, ACCENT, Basis.IDENTITY, 0.6 if paid < 0.6 else 1.0)


static var _collar: ArrayMesh

static func _collar_mesh() -> ArrayMesh:
	if _collar != null: return _collar
	var s := Kit.Sculpt.new()
	var shell := Color("#d9e2dc")
	# A moulded surround: four sides, then a ring that follows the porthole.
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(side * 0.64, 0, 0.02), Vector3(0.12, 1.16, 0.16), shell)
		s.box(Vector3(0, side * 0.55, 0.02), Vector3(1.40, 0.10, 0.16), shell.darkened(0.1))
	const PARTS := 20
	for part in PARTS:
		var a := _squircle(TAU * float(part) / PARTS)
		var b := _squircle(TAU * float(part + 1) / PARTS)
		var out := (a + b).normalized()
		var run := b - a
		s.box((a + b) * 0.5 + out * 0.05 + Vector3(0, 0, 0.07), Vector3(run.length() + 0.03, 0.10, 0.12), Color("#8b9993"), Basis(Vector3.BACK, atan2(run.y, run.x)))
	s.box(Vector3(-0.64, 0.24, 0.12), Vector3(0.09, 0.14, 0.08), Color("#59635f"))
	s.box(Vector3(-0.64, -0.24, 0.12), Vector3(0.09, 0.14, 0.08), Color("#59635f"))
	s.box(Vector3(0.63, -0.10, 0.13), Vector3(0.05, 0.22, 0.07), Color("#4a5450"))
	s.box(Vector3(0.63, 0.30, 0.10), Vector3(0.09, 0.26, 0.02), Color("#1b2220"))
	s.box(Vector3(-0.36, -0.55, 0.11), Vector3(0.30, 0.07, 0.02), Color("#efeee0"))
	# Rust that ran down from the sill.
	s.box(Vector3(0.30, -0.56, 0.105), Vector3(0.05, 0.10, 0.01), Color("#6e3a22"))
	_collar = s.mesh()
	return _collar


static func _squircle(angle: float) -> Vector3:
	var x := cos(angle)
	var y := sin(angle)
	var reach := pow(pow(absf(x), 3.2) + pow(absf(y), 3.2), -1.0 / 3.2)
	return Vector3(x * reach * 0.53, y * reach * 0.47, 0)


func _build_roofline() -> void:
	var trim := kit.detail
	# Name over the door. Below it, the only number that matters.
	trim.box(Vector3(-9.0, 5.06, -13.48), Vector3(4.3, 1.02, 0.14), Color("#141a19"))
	hotel_sign = world._label("幽幽旅館", Vector3(-9.0, 5.08, -13.36), 44, Color("#e6fff9"))
	hotel_sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	hotel_sign.pixel_size = 0.0185
	hotel_sign.outline_size = 0
	hotel_sign.visibility_range_end = 0.0
	hotel_sign.name = "HotelSign"
	cold.neon([Vector3(-11.0, 4.60, -13.38), Vector3(-7.0, 4.60, -13.38)], ACCENT, 0.03)
	cold.neon([Vector3(-11.0, 5.54, -13.38), Vector3(-7.7, 5.54, -13.38)], ACCENT, 0.03, 0.62)
	# Blade sign down the tower's edge: billed by the hour.
	trim.box(Vector3(-11.05, 8.1, -13.30), Vector3(0.86, 4.3, 0.24), IRON)
	for letter in 4:
		var mark: Label3D = world._label("計時入住"[letter], Vector3(-11.05, 9.62 - 1.02 * float(letter), -13.16), 44, ACCENT if letter < 2 else Color("#5f7a73"))
		mark.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		mark.pixel_size = 0.0165
		mark.outline_size = 0
		mark.visibility_range_end = 0.0
	for y: float in [6.2, 10.1]: trim.box(Vector3(-11.3, y, -13.6), Vector3(0.7, 0.08, 0.08), STEEL)
	# Occupancy board on the third block: more guests than capsules.
	for post: float in [3.9, 7.3]: trim.box(Vector3(post, 8.8, -14.2), Vector3(0.12, 1.7, 0.12), IRON)
	cold.screen(Vector3(5.6, 9.35, -14.05), Vector2(3.7, 1.25), Color("#8fe6d6"), 0.0, 0.35)
	cold.sign_board(Vector3(5.6, 8.50, -14.0), "住客 63　床位 54", Vector2(3.5, 0.34), Color("#141a19"), PAPER)
	# Roof plant: tank, extractors, aerials, the pipework that feeds every row.
	cold.drum("plates", Vector3(-1.6, 10.35, -14.2), 1.7, 1.7, Color("#6b7771"))
	cold.dome("plates", Vector3(-1.6, 11.2, -14.2), 1.7, 0.4, Color("#5d6963"))
	for leg: float in [-0.6, 0.6]: trim.box(Vector3(-1.6 + leg, 9.5, -13.6), Vector3(0.09, 0.4, 0.09), IRON)
	for spot: Vector3 in [Vector3(-5.2, 9.55, -14.1), Vector3(1.6, 9.55, -14.1), Vector3(11.6, 6.65, -14.1), Vector3(-15.6, 11.05, -14.1)]: cold.vent(spot, 0.0, 0.9, Color("#76837c"))
	for mast: Vector3 in [Vector3(-12.3, 11.0, -14.3), Vector3(2.6, 9.5, -14.4)]:
		trim.tube(mast + Vector3(0, 1.1, 0), 0.035, 0.02, 2.2, IRON, 5)
		for bar in 3: trim.box(mast + Vector3(0, 1.3 + 0.32 * float(bar), 0), Vector3(0.9 - 0.2 * float(bar), 0.03, 0.03), IRON)
	cold.cable(Vector3(-12.3, 12.6, -14.3), Vector3(2.6, 11.2, -14.4), 1.3)
	cold.cable(Vector3(2.6, 11.0, -14.4), Vector3(14.6, 10.2, -14.4), 1.1)
	cold.pipe([Vector3(3.35, 4.5, -13.15), Vector3(3.35, 7.9, -13.15), Vector3(1.0, 9.62, -13.5)], 0.10, Color("#6f8278"))
	cold.pipe([Vector3(-6.75, 4.4, -13.2), Vector3(-6.75, 9.2, -13.2)], 0.12, Color("#5b6b63"))
	cold.ladder(Vector3(9.85, 4.4, -12.95), 3.6, 0.0, STEEL.darkened(0.2))
	cold.ladder(Vector3(-16.45, 4.4, -12.95), 6.4, 0.0, STEEL.darkened(0.2))
	# The chimney at the far end. The laundry does not need one this size.
	cold.taper("brick", CHIMNEY, 2.0, CHIMNEY_TOP, Color("#6b6660"))
	for band: float in [5.2, 7.6, 10.0]: trim.tube(CHIMNEY + Vector3(0, band, 0), 1.02 - 0.03 * band, 1.01 - 0.03 * band, 0.12, IRON, 18)
	cold.led(CHIMNEY + Vector3(0.1, CHIMNEY_TOP - 1.4, 0.74), Vector3(0.10, 0.10, 0.06), ACCENT, Basis.IDENTITY, 0.7)
	# The door: two sliding leaves, stuck open.
	for side: float in [-1.0, 1.0]:
		trim.box(Vector3(-9.0 + side * 1.88, G + 1.45, FACE + 0.06), Vector3(0.18, 2.9, 0.20), IRON)
		cold.slab("panel", Vector3(-9.0 + side * 2.5, G + 1.38, FACE + 0.14), Vector3(1.15, 2.7, 0.07), Color("#6e8579"))
		trim.box(Vector3(-9.0 + side * 2.5, G + 1.75, FACE + 0.185), Vector3(0.44, 1.1, 0.02), Color("#1c2624"))
	trim.box(Vector3(-9.0, G + 2.95, FACE + 0.10), Vector3(5.8, 0.16, 0.22), IRON)
	cold.led(Vector3(-9.0, G + 2.82, FACE + 0.18), Vector3(3.4, 0.05, 0.05), ACCENT)


# --- Rooms -------------------------------------------------------------------

## Cut-away walls: they step down toward the terrace, tiled below, stripped above.
func _build_partitions() -> void:
	for spec: Array in PARTITIONS:
		var x := float(spec[0])
		var front := float(spec[1])
		var run := front - FACE
		var heights := [4.2, 3.1, 2.1, 1.35]
		for part in heights.size():
			var z := FACE + run * (float(part) + 0.5) / 4.0
			var height := float(heights[part])
			cold.slab("tile", Vector3(x, G + minf(height, 1.44) * 0.5, z), Vector3(0.30, minf(height, 1.44), run / 4.0), PAINT_LOW)
			if height > 1.5: cold.slab("concrete", Vector3(x, G + 0.72 + height * 0.5, z), Vector3(0.24, height - 1.44, run / 4.0), PAINT_HIGH)
			kit.detail.box(Vector3(x, G + height + 0.03, z), Vector3(0.36, 0.07, run / 4.0 + 0.05), IRON)
		kit.detail.box(Vector3(x, G + 1.9, front), Vector3(0.16, 3.8, 0.16), IRON)
		kit.blocker(Vector3(x, 1.2, (FACE + front) * 0.5), Vector3(0.34, 2.4, run + 0.1))
	# One beam across every room; the tubes hang from it.
	kit.detail.box(Vector3(0, G + 3.86, -8.2), Vector3(33.8, 0.14, 0.14), IRON)
	for x: float in [-16.8, -5.2, 2.0, 9.0, 16.8]: kit.detail.box(Vector3(x, G + 3.3, -8.2), Vector3(0.14, 1.1, 0.14), IRON)


## A fluorescent batten on two chains, its light and its streak on the floor.
func _tube(at: Vector3, length: float, buzz := 1.0, lit := true, strength := 1.0) -> void:
	kit.detail.box(at + Vector3(0, 0.07, 0), Vector3(length + 0.12, 0.07, 0.24), ENAMEL.darkened(0.2))
	cold.lit_panel(at, Vector3(length, 0.055, 0.10), ACCENT, Basis.IDENTITY, buzz)
	for side: float in [-0.4, 0.4]: kit.detail.box(at + Vector3(side * length, 0.24, 0), Vector3(0.015, 0.36, 0.015), IRON)
	if lit: kit.lamp_light(at - Vector3(0, 0.35, 0), 11.0, Color("#cffff4"), strength * 1.9)


func _build_lobby() -> void:
	var trim := kit.detail
	var desk: Vector3 = world.DESK
	# The counter: steel, waist-high tile, bars to the ceiling and one slot.
	cold.slab("concrete", desk + Vector3(0, 0.08, 0), Vector3(3.9, 0.16, 1.0), Color("#59645f"))
	cold.slab("tile", desk + Vector3(0, 0.6, 0), Vector3(3.7, 0.92, 0.84), Color("#6f8f80"))
	cold.slab("panel", desk + Vector3(0, 1.1, 0.02), Vector3(3.9, 0.08, 1.02), STEEL)
	for bar in 19:
		if bar in [8, 9, 10]: continue
		trim.box(desk + Vector3(-1.8 + 0.2 * float(bar), 1.72, 0.30), Vector3(0.03, 1.16, 0.03), STEEL.darkened(0.25))
	trim.box(desk + Vector3(0, 2.32, 0.30), Vector3(3.84, 0.08, 0.10), IRON)
	for post: float in [-1.88, 1.88]: trim.box(desk + Vector3(post, 1.72, 0.30), Vector3(0.09, 1.22, 0.09), IRON)
	trim.box(desk + Vector3(-1.0, 1.17, 0.18), Vector3(0.42, 0.05, 0.32), PAPER)
	trim.box(desk + Vector3(-1.0, 1.20, 0.18), Vector3(0.30, 0.015, 0.03), RUBBER)
	cold.screen(desk + Vector3(-1.35, 1.52, -0.28), Vector2(0.72, 0.46), Color("#8fe6d6"), 0.0, 0.15)
	cold.sign_board(desk + Vector3(0, 0.62, 0.45), "每小時 40　先付", Vector2(1.9, 0.36), Color("#141a19"), PAPER)
	kit.blocker(desk + Vector3(0, 1.0, 0), Vector3(3.9, 2.0, 1.0), 0.0, "bell")
	# The meter wall: one clock per capsule. Dark ones are waiting for the porter.
	var wall := Vector3(-13.6, G + 2.45, FACE + 0.10)
	cold.slab("plates", wall, Vector3(4.6, 1.9, 0.12), Color("#46524d"))
	for row in 5:
		for column in 11:
			var at := wall + Vector3(-2.02 + 0.404 * float(column), 0.72 - 0.36 * float(row), 0.08)
			trim.box(at, Vector3(0.34, 0.28, 0.05), Color("#1b2321"))
			var left := fposmod(0.37 * float(row * 11 + column) + 0.21 * float(row), 1.0)
			if left > 0.16: cold.led(at + Vector3(-0.13 * (1.0 - left), 0.05, 0.03), Vector3(0.26 * left, 0.05, 0.02), ACCENT, Basis.IDENTITY, 0.6 if left < 0.32 else 1.0)
			trim.box(at + Vector3(0, -0.06, 0.03), Vector3(0.12, 0.05, 0.01), PAPER.darkened(0.2))
	# Chairs in rows, bolted down. People were still in them last winter.
	for row in 2:
		for seat in 5:
			var at := Vector3(-15.6 + 0.78 * float(seat), G, -5.9 + 1.55 * float(row))
			_chair(at, 7 * row + seat)
		trim.box(Vector3(-14.04, G + 0.30, -6.0 + 1.55 * float(row)), Vector3(3.9, 0.07, 0.07), IRON)
		kit.blocker(Vector3(-14.04, 1.0, -5.95 + 1.55 * float(row)), Vector3(4.0, 1.6, 0.62), 0.0, "linen")
	_drip_stand(Vector3(-11.75, G, -5.6))
	_drip_stand(Vector3(-16.15, G, -4.0))
	# The palm lock by the door and the coin meter by the corridor.
	trim.box(LOCK + Vector3(0, -0.66, 0), Vector3(0.12, 1.32, 0.12), IRON)
	trim.box(LOCK, Vector3(0.44, 0.56, 0.12), ENAMEL)
	kit.blocker(LOCK * Vector3(1, 0, 1) + Vector3(0, 1.0, 0), Vector3(0.4, 1.8, 0.4), 0.0, "metal")
	trim.box(METER + Vector3(0, -0.68, 0), Vector3(0.16, 1.3, 0.16), IRON)
	trim.box(METER, Vector3(0.62, 0.74, 0.26), PAINT_LOW.lightened(0.08))
	trim.box(METER + Vector3(0, 0.13, 0.135), Vector3(0.50, 0.24, 0.02), RUBBER)
	trim.box(METER + Vector3(0.16, -0.16, 0.14), Vector3(0.03, 0.12, 0.03), PAPER)
	trim.box(METER + Vector3(-0.12, -0.24, 0.16), Vector3(0.22, 0.10, 0.08), STEEL)
	kit.blocker(METER * Vector3(1, 0, 1) + Vector3(0, 1.0, 0), Vector3(0.6, 1.8, 0.4), 0.0, "metal")
	# Porridge machine beside the door.
	cold.slab("panel", VENDING + Vector3(0, 0.98, 0), Vector3(1.2, 1.96, 0.72), Color("#5f7a6c"))
	trim.box(VENDING + Vector3(-0.14, 1.28, 0.365), Vector3(0.78, 1.04, 0.02), Color("#0f1614"))
	for shelf in 3:
		cold.led(VENDING + Vector3(-0.14, 1.72 - 0.34 * float(shelf), 0.385), Vector3(0.70, 0.025, 0.02), ACCENT, Basis.IDENTITY, 0.7 if shelf == 1 else 1.0)
		for cup in 5:
			if (cup + shelf * 2) % 4 == 0: continue
			trim.tube(VENDING + Vector3(-0.42 + 0.14 * float(cup), 1.52 - 0.34 * float(shelf), 0.40), 0.04, 0.052, 0.13, [PAPER, SCREEN, Color("#8d8f7a")][(cup + shelf) % 3], 7)
	trim.box(VENDING + Vector3(0.44, 1.35, 0.37), Vector3(0.18, 0.5, 0.03), STEEL)
	trim.box(VENDING + Vector3(-0.1, 0.36, 0.365), Vector3(0.62, 0.24, 0.02), RUBBER)
	kit.blocker(VENDING + Vector3(0, 1.0, 0), Vector3(1.2, 2.0, 0.76), 0.0, "glow")
	_tube(Vector3(-13.2, G + 3.35, -8.2), 2.6)
	_tube(Vector3(-8.2, G + 3.35, -8.2), 1.8, 0.63, false)
	cold.reflection(Vector3(-13.2, G + 0.01, -7.6), 2.6, ACCENT, 1.8, 0.35, false)
	# What the last hour left on the floor: slippers, cups, tickets.
	_slippers(Vector3(-10.4, G, -4.3), 0.5)
	_slippers(Vector3(-12.6, G, -3.5), 2.2)
	_litter(Vector2(-10.6, -6.6), 1.5, 14)


func _chair(at: Vector3, count: int) -> void:
	var trim := kit.detail
	var shell: Color = [SCREEN, Color("#7d9488"), Color("#5f7d70")][count % 3]
	trim.box(at + Vector3(0, 0.46, 0), Vector3(0.62, 0.07, 0.54), shell)
	trim.box(at + Vector3(0, 0.80, -0.27), Vector3(0.62, 0.58, 0.07), shell, Basis(Vector3.RIGHT, -0.16))
	trim.box(at + Vector3(0, 0.2, 0), Vector3(0.07, 0.4, 0.07), IRON)
	match count % 7:
		1: # A blanket still in the shape of someone.
			trim.ball(at + Vector3(0, 0.48, 0.02), 0.31, SHEET, SHEET.darkened(0.12), 9, 4, 0.75, true)
			trim.box(at + Vector3(0, 0.30, 0.28), Vector3(0.52, 0.40, 0.05), SHEET.darkened(0.08))
		3:
			trim.box(at + Vector3(0.05, 0.54, 0.05), Vector3(0.36, 0.10, 0.28), PAPER.darkened(0.15), Basis(Vector3.UP, 0.4))
		5:
			trim.box(at + Vector3(0, 0.62, 0.02), Vector3(0.30, 0.26, 0.20), Color("#6d5a48"))
			trim.box(at + Vector3(0, 0.79, 0.02), Vector3(0.14, 0.05, 0.04), IRON)


func _slippers(at: Vector3, yaw: float) -> void:
	for side: float in [-0.09, 0.09]:
		var turn := Basis(Vector3.UP, yaw + side * 2.0)
		kit.detail.box(at + turn * Vector3(side, 0.025, side * 0.8), Vector3(0.12, 0.04, 0.29), SCREEN.lightened(0.15), turn)
		kit.detail.box(at + turn * Vector3(side, 0.06, side * 0.8 + 0.07), Vector3(0.13, 0.05, 0.12), PAPER.darkened(0.1), turn)


func _litter(center: Vector2, spread: float, pieces: int) -> void:
	for piece in pieces:
		var turn := 2.4 * float(piece)
		var out := spread * sqrt(float(piece) / float(pieces))
		var at := Vector3(center.x + cos(turn) * out, G + 0.012, center.y + sin(turn) * out)
		kit.detail.box(at, Vector3(0.11 + 0.06 * float(piece % 3), 0.01, 0.08), PAPER.darkened(0.06 * float(piece % 4)), Basis(Vector3.UP, turn))


func _drip_stand(at: Vector3, empty := false) -> void:
	kit.batch("hotel-drips", drip_mesh(), world._vertex_color_material("scenery-detail")).add(at, Vector3.ONE, Basis(Vector3.UP, at.x * 3.1 + at.z))
	if not empty: cold.led(at + Basis(Vector3.UP, at.x * 3.1 + at.z) * Vector3(0.17, 1.52, 0), Vector3(0.13, 0.20, 0.07), LIQUID.darkened(0.35))


## A stand with its bag, on five castors.
static func drip_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	s.tube(Vector3(0, 0.95, 0), 0.02, 0.016, 1.8, STEEL.lightened(0.1), 6)
	for foot in 5:
		var out := Basis(Vector3.UP, TAU * float(foot) / 5.0)
		s.box(out * Vector3(0.14, 0.08, 0), Vector3(0.28, 0.035, 0.04), STEEL, out)
		s.ball(out * Vector3(0.28, 0.035, 0), 0.035, RUBBER, Color.TRANSPARENT, 5, 3)
	s.box(Vector3(0, 1.84, 0), Vector3(0.40, 0.025, 0.025), STEEL)
	s.box(Vector3(0.17, 1.62, 0), Vector3(0.17, 0.34, 0.05), Color("#a7c4bb"))
	s.box(Vector3(0.17, 1.62, 0.028), Vector3(0.11, 0.10, 0.005), PAPER)
	s.box(Vector3(0.17, 1.18, 0), Vector3(0.012, 0.56, 0.012), LIQUID)
	s.box(Vector3(0, 1.08, 0.04), Vector3(0.14, 0.18, 0.10), ENAMEL)
	return s.mesh()


## A trolley bed. `someone` under the sheet, or the sheet folded for the next.
static func bed_mesh(someone: bool) -> ArrayMesh:
	var s := Kit.Sculpt.new()
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.88, 0.88]:
			s.box(Vector3(x, 0.30, z), Vector3(0.05, 0.52, 0.05), STEEL)
			s.tube(Vector3(x, 0.06, z), 0.06, 0.06, 0.05, RUBBER, 7, Basis(Vector3.BACK, PI * 0.5))
		s.box(Vector3(x * 1.12, 0.72, 0.1), Vector3(0.03, 0.03, 1.2), STEEL.lightened(0.1))
		for post: float in [-0.45, 0.1, 0.65]: s.box(Vector3(x * 1.12, 0.62, post), Vector3(0.025, 0.2, 0.025), STEEL)
	s.box(Vector3(0, 0.50, 0), Vector3(0.80, 0.07, 2.0), STEEL.darkened(0.2))
	s.box(Vector3(0, 0.60, 0), Vector3(0.76, 0.14, 1.94), Color("#7c9a8c"))
	s.box(Vector3(0, 0.80, -0.99), Vector3(0.80, 0.42, 0.04), ENAMEL)
	s.box(Vector3(0, 0.71, -0.68), Vector3(0.52, 0.10, 0.36), PAPER)
	if someone:
		# The sheet itself is a smooth mesh of its own; this is where it hangs.
		for side: float in [-1.0, 1.0]: s.box(Vector3(side * 0.40, 0.57, 0.12), Vector3(0.03, 0.30, 1.66), SHEET.darkened(0.12))
		s.box(Vector3(0.0, 0.62, 1.0), Vector3(0.10, 0.07, 0.02), PAPER)
	else:
		s.box(Vector3(0, 0.74, 0.55), Vector3(0.56, 0.14, 0.40), SHEET)
	return s.mesh()


## A sheet drawn over all of someone, head included. Smooth, so it reads as cloth.
static func covered_mesh() -> ArrayMesh:
	return draped_mesh(Vector2(0.84, 1.92), 0.0, SHEET, func(across: float, along: float) -> float:
		var head := 0.20 * exp(-pow((along - 0.09) / 0.055, 2.0)) * exp(-pow(across / 0.24, 2.0))
		var chest := 0.27 * exp(-pow((along - 0.29) / 0.13, 2.0)) * exp(-pow(across / 0.52, 2.0))
		var hips := 0.21 * exp(-pow((along - 0.53) / 0.13, 2.0)) * exp(-pow(across / 0.42, 2.0))
		var legs := 0.15 * exp(-pow((along - 0.76) / 0.16, 2.0)) * exp(-pow((absf(across) - 0.16) / 0.16, 2.0))
		var feet := 0.21 * exp(-pow((along - 0.945) / 0.035, 2.0)) * exp(-pow((absf(across) - 0.14) / 0.13, 2.0))
		return 0.02 + maxf(head, 0.0) + chest + hips + legs + feet - 0.10 * smoothstep(0.84, 1.0, absf(across)))


## Cloth lying over a height profile (across -1..1, along 0..1); `loose` is how far
## the cloth shader may stir it.
static func draped_mesh(size: Vector2, loose: float, tone: Color, height: Callable) -> ArrayMesh:
	const COLUMNS := 12
	const ROWS := 22
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for row in ROWS:
		for column in COLUMNS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
				var u := float(column + corner.x) / float(COLUMNS)
				var v := float(row + corner.y) / float(ROWS)
				tool.set_color((tone.darkened(0.09) if row % 6 == 5 else tone).srgb_to_linear())
				tool.set_uv(Vector2(u, v))
				tool.set_uv2(Vector2(loose, 0.0))
				tool.add_vertex(Vector3((u - 0.5) * size.x, float(height.call(u * 2.0 - 1.0, v)), (v - 0.5) * size.y))
	tool.generate_normals()
	return tool.commit()


func _bed(at: Vector3, yaw: float, someone: bool, solid := true) -> void:
	kit.batch("hotel-beds:%s" % someone, bed_mesh(someone), world._vertex_color_material("scenery-detail")).add(at, Vector3.ONE, Basis(Vector3.UP, yaw))
	if someone: kit.batch("hotel-covered", covered_mesh(), world._vertex_color_material("scenery-detail")).add(at + Vector3(0, 0.67, 0.02), Vector3.ONE, Basis(Vector3.UP, yaw))
	kit.contact(at, 1.2, 2.3, Basis(Vector3.UP, yaw))
	if solid: kit.blocker(at + Vector3(0, 0.8, 0), Vector3(0.9, 1.6, 2.1), yaw, "linen")


func _build_corridor() -> void:
	# Two ward screens on castors, folded down the whole corridor; the cloth shader lets
	# their tops stir, and hotel_life rustles them as the walker passes.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for wall in PAGE_WALLS.size():
		var x := float(PAGE_WALLS[wall])
		var corners: Array[Vector3] = []
		for fold in PAGE_FOLDS + 1:
			var t := float(fold) / float(PAGE_FOLDS)
			corners.append(Vector3(x + PAGE_AMPLITUDE * (1.0 if fold % 2 == 0 else -1.0), lerpf(2.5, 1.7, t), lerpf(PAGE_FROM, PAGE_TO, t)))
		for fold in PAGE_FOLDS: _page(tool, corners[fold], corners[fold + 1], fold + wall)
		kit.blocker(Vector3(x, 1.2, (PAGE_FROM + PAGE_TO) * 0.5), Vector3(PAGE_AMPLITUDE * 2.0 + 0.2, 2.4, PAGE_TO - PAGE_FROM))
		for corner: Vector3 in corners:
			kit.detail.box(Vector3(corner.x, G + corner.y * 0.5, corner.z), Vector3(0.045, corner.y + 0.08, 0.045), ENAMEL)
			kit.detail.ball(Vector3(corner.x, G + 0.05, corner.z), 0.055, RUBBER, Color.TRANSPARENT, 6, 3)
	tool.generate_normals()
	var walls: MeshInstance3D = world._mesh(tool.commit(), Vector3.ZERO, pages)
	walls.name = "HotelPageWalls"
	# The ground-floor capsules, at a height where you can look in.
	_wall_pods(-3.75, 3, 1.42, 2)
	for row: Array in WARD_BEDS:
		_bed(Vector3(float(row[0]), G, float(row[1])), 0.04 * float(row[1]), bool(row[2]))
		_drip_stand(Vector3(float(row[0]) + (0.62 if float(row[0]) < -1.6 else -0.62), G, float(row[1]) - 0.75), not bool(row[2]))
	_tube(Vector3(-1.6, G + 3.35, -8.2), 2.4, 1.0)
	# The tube nobody has replaced.
	_tube(Vector3(-1.6, G + 2.75, -4.4), 1.9, 0.55, false)
	kit.detail.box(Vector3(-1.6, G + 3.12, -4.4), Vector3(6.9, 0.07, 0.07), IRON)
	cold.pool(Vector3(-1.6, G + 0.012, -8.0), 2.6, ACCENT, 0.32)
	cold.reflection(Vector3(-1.6, G + 0.01, -6.4), 2.4, ACCENT, 1.4, 0.4, false)
	_slippers(Vector3(-2.35, G, -4.3), 1.4)
	_slippers(Vector3(-0.85, G, -7.6), -1.3)
	_litter(Vector2(-1.6, -5.4), 1.3, 9)


## Two rows of capsules set into the back wall at floor level.
func _wall_pods(from: float, columns: int, step: float, rows: int) -> void:
	for row in rows:
		for column in columns:
			_pod(cold, Vector3(from + step * (float(column) + 0.5), G + 0.78 + 1.42 * float(row), FACE + 0.10), 1.0)
	cold.slab("panel", Vector3(from + step * columns * 0.5, G + 0.06 + 0.71 * rows, FACE + 0.03), Vector3(step * columns + 0.2, 1.42 * rows + 0.12, 0.1), Color("#5a6761"))


## One leaf of a screen between two fold corners, in four rows so its top can stir.
func _page(tool: SurfaceTool, a: Vector3, b: Vector3, salt: int) -> void:
	const ROWS := 4
	var cloth := SCREEN if salt % 2 == 0 else Color("#88a596")
	for row in ROWS:
		var low := 0.10 + 0.90 * float(row) / float(ROWS)
		var high := 0.10 + 0.90 * float(row + 1) / float(ROWS)
		var colour := cloth.darkened(0.16 if row == 0 else 0.05 * float(row % 2))
		var corners := [[a, low], [b, low], [b, high], [a, low], [b, high], [a, high]]
		for corner: Array in corners:
			var top: Vector3 = corner[0]
			var h := float(corner[1])
			tool.set_color(colour.srgb_to_linear())
			tool.set_uv(Vector2(h, 0.0))
			tool.set_uv2(Vector2(h * h, 0.0))
			tool.add_vertex(Vector3(top.x, G + top.y * h, top.z))


func _build_lost_room() -> void:
	var trim := kit.detail
	# Shelves of tagged trays. The trays outnumber the capsules.
	var shelf_z := -12.85
	for x: float in [2.45, 4.45, 6.45]: trim.box(Vector3(x, G + 1.45, shelf_z), Vector3(0.09, 2.9, 0.62), IRON)
	for level in 4:
		var y := G + 0.24 + 0.72 * float(level)
		trim.box(Vector3(4.45, y, shelf_z), Vector3(4.1, 0.05, 0.64), STEEL.darkened(0.2))
		for tray in 9:
			var salt := level * 9 + tray
			if salt % 8 == 5: continue
			var at := Vector3(2.72 + 0.432 * float(tray), y + 0.20, shelf_z + 0.04)
			trim.box(at, Vector3(0.38, 0.32 + 0.10 * float(salt % 3) * 0.6, 0.50), [Color("#5f7a6c"), Color("#6d7772"), Color("#7b8878"), Color("#4f625a")][salt % 4])
			trim.box(at + Vector3(0, -0.03, 0.256), Vector3(0.18, 0.10, 0.01), PAPER)
	kit.blocker(Vector3(4.45, 1.2, shelf_z), Vector3(4.2, 2.4, 0.7), 0.0, "cases")
	# Two washing machines; the drums are hotel_life's.
	for drum: Vector3 in DRUMS:
		cold.slab("panel", Vector3(drum.x, G + 0.78, -12.88), Vector3(0.92, 1.56, 0.84), ENAMEL)
		trim.tube(drum + Vector3(0, 0, 0.0), 0.37, 0.37, 0.07, STEEL, 18, Basis(Vector3.RIGHT, PI * 0.5))
		trim.box(Vector3(drum.x, G + 1.40, -12.45), Vector3(0.80, 0.18, 0.02), IRON)
		cold.led(Vector3(drum.x - 0.24, G + 1.40, -12.43), Vector3(0.16, 0.06, 0.02), ACCENT, Basis.IDENTITY, 0.7)
		trim.box(Vector3(drum.x + 0.2, G + 1.40, -12.43), Vector3(0.08, 0.08, 0.03), PAPER)
	kit.blocker(Vector3(7.95, 1.0, -12.88), Vector3(2.0, 2.0, 0.9), 0.0, "cases")
	trim.box(Vector3(8.45, G + 1.70, -12.85), Vector3(0.62, 0.26, 0.46), SHEET)
	# The heap under the rail: cases nobody came back for.
	var heap: Vector3 = world.LOST_TOWER
	var cases := kit.batch("hotel-cases", suitcase_mesh(), world._vertex_color_material("scenery-detail"))
	for piece in 16:
		var ring := 0.0 if piece > 12 else (0.55 if piece > 7 else 0.95)
		var turn := 2.4 * float(piece)
		var tier := 0 if piece <= 7 else (1 if piece <= 12 else 2)
		var at := heap + Vector3(cos(turn) * ring, 0.17 + 0.32 * float(tier), sin(turn) * ring * 0.85)
		cases.add(at, Vector3.ONE * (1.25 - 0.1 * float(piece % 3)), Basis(Vector3.UP, turn * 1.3) * Basis(Vector3.RIGHT, PI * 0.5 - 0.12 * float(piece % 3)), CASES[piece % CASES.size()])
	kit.contact(heap, 2.9, 2.5)
	kit.blocker(heap + Vector3(0, 1.0, 0), Vector3(2.0, 2.0, 1.8), 0.0, "cases")
	# The overhead rail the porter runs: up, round and back over the same heap.
	var corners: Array[Vector3] = []
	for step in 25: corners.append(track_point(float(step) / 24.0) + Vector3(0, 0.10, 0))
	for step in 24:
		var run := corners[step + 1] - corners[step]
		trim.box((corners[step] + corners[step + 1]) * 0.5, Vector3(0.09, 0.13, run.length() + 0.04), STEEL, Basis(Vector3.UP, atan2(run.x, run.z)))
	for post: Vector2 in [Vector2(2.6, -6.2), Vector2(8.4, -6.2)]:
		trim.box(Vector3(post.x, G + 1.85, post.y), Vector3(0.12, 3.7, 0.12), IRON)
		trim.box(Vector3(lerpf(post.x, 5.5, 0.12), TRACK_Y + 0.24, post.y), Vector3(0.9, 0.08, 0.08), IRON)
		kit.blocker(Vector3(post.x, 1.2, post.y), Vector3(0.3, 2.4, 0.3), 0.0, "metal")
	for hang: float in [3.6, 7.4]: trim.box(Vector3(hang, TRACK_Y + 0.22, -12.4), Vector3(0.08, 0.08, 2.1), IRON)
	# Shoe lockers by the exit: pairs in, singles out.
	var rack := Vector3(3.3, G, -4.6)
	cold.slab("panel", rack + Vector3(0, 0.56, 0), Vector3(1.95, 1.12, 0.46), Color("#667a70"))
	for column in 4:
		for row in 2:
			var at := rack + Vector3(-0.70 + 0.465 * float(column), 0.30 + 0.50 * float(row), 0.235)
			trim.box(at, Vector3(0.41, 0.44, 0.015), RUBBER)
			var salt := column + row * 3
			if salt % 3 != 1 and not (column == 3 and row == 0):
				trim.box(at + Vector3(0, 0, 0.015), Vector3(0.38, 0.41, 0.02), [ENAMEL, SCREEN, Color("#8d9a92")][salt % 3])
				trim.box(at + Vector3(0.12, 0, 0.03), Vector3(0.04, 0.07, 0.02), IRON)
			else:
				trim.box(at + Vector3(-0.05, -0.15, 0.03), Vector3(0.11, 0.07, 0.10), Color("#6d5a48"))
	for shoe in 7:
		var at := rack + Vector3(-0.8 + 0.27 * float(shoe), 1.16, 0.02 * float(shoe % 3))
		trim.box(at, Vector3(0.10, 0.09, 0.27), [Color("#6d5a48"), RUBBER.lightened(0.15), SCREEN, PAPER.darkened(0.2)][shoe % 4], Basis(Vector3.UP, 0.3 * float(shoe % 3)))
	kit.blocker(rack + Vector3(0, 0.8, 0), Vector3(1.95, 1.6, 0.5), 0.0, "linen")
	_tube(Vector3(5.5, G + 3.0, -8.2), 2.0, 1.0)
	kit.detail.box(Vector3(5.5, G + 3.5, -8.2), Vector3(0.05, 0.7, 0.05), IRON)
	_litter(Vector2(6.8, -7.4), 1.2, 8)


const CASES: Array[Color] = [Color("#6f7f78"), Color("#8a7a66"), Color("#4f6660"), Color("#77706a"), Color("#93a096"), Color("#5a5450"), Color("#6b8377")]


## A point on the overhead rail, 0..1 round.
static func track_point(along: float) -> Vector3:
	var angle := TAU * along
	var c := cos(angle)
	var s := sin(angle)
	var reach := pow(pow(absf(c), 4.0) + pow(absf(s), 4.0), -0.25)
	var middle := TRACK.get_center()
	return Vector3(middle.x + c * reach * TRACK.size.x * 0.5, TRACK_Y, middle.y + s * reach * TRACK.size.y * 0.5)


static func suitcase_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	s.box(Vector3.ZERO, Vector3(0.62, 0.42, 0.22), Color("#e6e6e6"))
	s.box(Vector3.ZERO, Vector3(0.64, 0.34, 0.24), Color("#cfcfcf"))
	for strap: float in [-0.17, 0.17]: s.box(Vector3(strap, 0, 0), Vector3(0.05, 0.44, 0.25), Color("#5d5348"))
	s.box(Vector3(0, 0.25, 0), Vector3(0.18, 0.05, 0.05), Color("#5d5348"))
	s.box(Vector3(0.22, -0.05, 0.12), Vector3(0.13, 0.15, 0.01), Color("#f2f0e2"))
	return s.mesh()


func _build_dream_room() -> void:
	var trim := kit.detail
	var bed: Vector3 = world.BED
	_wall_pods(9.55, 5, 1.42, 2)
	# One capsule pulled out on its rails, all the way, like a drawer.
	cold.slab("plates", bed + Vector3(0, 0.36, 0.1), Vector3(1.5, 0.12, 3.0), Color("#59645f"))
	for side: float in [-1.0, 1.0]:
		trim.box(bed + Vector3(side * 0.74, 0.50, 0.1), Vector3(0.06, 0.22, 3.0), ENAMEL)
		trim.box(bed + Vector3(side * 0.5, 0.15, 1.3), Vector3(0.10, 0.32, 0.10), IRON)
		trim.box(bed + Vector3(side * 0.5, 0.15, -0.6), Vector3(0.10, 0.32, 0.10), IRON)
	trim.box(bed + Vector3(0, 0.62, 1.62), Vector3(1.56, 0.62, 0.08), ENAMEL.darkened(0.1))
	trim.box(bed + Vector3(0, 0.74, 1.67), Vector3(0.5, 0.06, 0.05), IRON)
	trim.box(bed + Vector3(0, 0.50, 0.1), Vector3(1.36, 0.16, 2.8), Color("#7c9a8c"))
	# The guest: a pillow, a head, the mask. The sheet that rises is hotel_life's.
	trim.box(bed + Vector3(0, 0.64, -0.92), Vector3(0.78, 0.13, 0.46), PAPER)
	trim.ball(bed + Vector3(0, 0.72, -0.86), 0.17, Color("#8f8a80"), Color("#3a3d3b"), 10, 6, 1.0)
	trim.box(bed + Vector3(0, 0.88, -0.80), Vector3(0.16, 0.06, 0.18), SCREEN)
	trim.box(bed + Vector3(0.46, 0.50, 1.67), Vector3(0.3, 0.14, 0.02), PAPER)
	cold.neon([bed + Vector3(-0.72, 0.64, 1.5), bed + Vector3(-0.72, 0.64, -1.3)], ACCENT, 0.022)
	cold.neon([bed + Vector3(0.72, 0.64, 1.5), bed + Vector3(0.72, 0.64, -1.3)], ACCENT, 0.022, 0.58)
	kit.contact(bed, 2.4, 3.6)
	kit.blocker(bed + Vector3(0, 1.0, 0.1), Vector3(1.8, 2.0, 3.2), 0.0, "linen")
	# The machine that breathes for it, its hose and its screen.
	cold.slab("panel", Vector3(BELLOWS.x, G + 0.46, BELLOWS.z), Vector3(0.95, 0.92, 0.72), ENAMEL)
	trim.box(Vector3(BELLOWS.x, G + 0.5, BELLOWS.z + 0.37), Vector3(0.7, 0.4, 0.02), IRON)
	for dial in 3: trim.tube(Vector3(BELLOWS.x - 0.22 + 0.22 * float(dial), G + 0.56, BELLOWS.z + 0.39), 0.07, 0.07, 0.03, PAPER, 10, Basis(Vector3.RIGHT, PI * 0.5))
	for post: float in [-0.36, 0.36]: trim.box(Vector3(BELLOWS.x + post, G + 1.35, BELLOWS.z - 0.2), Vector3(0.05, 0.9, 0.05), STEEL)
	trim.box(Vector3(BELLOWS.x, G + 1.82, BELLOWS.z - 0.2), Vector3(0.8, 0.06, 0.1), STEEL)
	cold.pipe([BELLOWS + Vector3(-0.3, 0.05, 0.1), BELLOWS + Vector3(-0.9, 0.25, 0.3), bed + Vector3(0.45, 0.95, -0.7)], 0.05, Color("#8ea69a"), false)
	kit.blocker(Vector3(BELLOWS.x, 1.0, BELLOWS.z), Vector3(1.0, 2.0, 0.8), 0.0, "steam")
	cold.screen(Vector3(10.7, G + 1.62, -11.85), Vector2(0.86, 0.60), Color("#9ff0e0"), 0.25, 0.08)
	trim.box(Vector3(10.7, G + 0.66, -11.95), Vector3(0.07, 1.32, 0.07), STEEL)
	trim.box(Vector3(10.7, G + 0.05, -11.95), Vector3(0.6, 0.08, 0.5), IRON)
	kit.blocker(Vector3(10.7, 1.0, -11.9), Vector3(0.7, 2.0, 0.5), 0.0, "metal")
	# Two sleep tubes on the floor, for guests the wall has no room for.
	for spot: Vector2 in FLOOR_TUBES: _floor_tube(Vector3(spot.x, G, spot.y))
	_drip_stand(Vector3(11.55, G, -10.0))
	_drip_stand(Vector3(14.2, G, -9.4))
	_tube(Vector3(12.8, G + 3.35, -8.2), 2.6, 1.0)
	cold.pool(Vector3(12.8, G + 0.012, -8.6), 2.8, ACCENT, 0.34)
	cold.reflection(Vector3(12.8, G + 0.01, -7.8), 2.6, ACCENT, 1.8, 0.4, false)


func _floor_tube(at: Vector3) -> void:
	var trim := kit.detail
	var lie := Basis(Vector3.RIGHT, PI * 0.5)
	for z: float in [-0.8, 0.8]: trim.box(at + Vector3(0, 0.17, z), Vector3(0.9, 0.34, 0.16), IRON)
	trim.tube(at + Vector3(0, 0.66, 0), 0.48, 0.48, 2.3, ENAMEL, 18, lie)
	for z: float in [-1.12, -0.45, 0.45, 1.12]: trim.tube(at + Vector3(0, 0.66, z), 0.51, 0.51, 0.08, STEEL, 18, lie)
	# A window along the top, and the head that rests under it.
	trim.box(at + Vector3(0, 1.11, 0), Vector3(0.50, 0.08, 0.78), IRON)
	cold.led(at + Vector3(0, 1.155, 0), Vector3(0.38, 0.02, 0.64), ACCENT.darkened(0.45))
	trim.ball(at + Vector3(0, 1.15, -0.10), 0.12, RUBBER, Color.TRANSPARENT, 9, 4, 0.35, true)
	trim.box(at + Vector3(0, 1.165, 0.17), Vector3(0.30, 0.015, 0.26), SHEET.darkened(0.2))
	trim.tube(at + Vector3(0, 0.66, 1.18), 0.36, 0.36, 0.06, PAINT_LOW, 16, lie)
	trim.box(at + Vector3(0, 0.66, 1.22), Vector3(0.34, 0.06, 0.05), STEEL, Basis(Vector3.BACK, 0.7))
	kit.contact(at, 1.4, 2.8)
	kit.blocker(at + Vector3(0, 0.9, 0), Vector3(1.1, 1.8, 2.45), 0.0, "steam")


# --- Terrace -----------------------------------------------------------------

func _build_terrace() -> void:
	var trim := kit.detail
	for index in RAIL.size() - 1:
		var from: Vector2 = RAIL[index]
		var to: Vector2 = RAIL[index + 1]
		cold.railing(Vector3(from.x, G, from.y), Vector3(to.x, G, to.y), 0.85, STEEL.darkened(0.15), 0.12, false)
	# Room numbers on steel posts, lit from inside.
	for index in world.AREAS.size():
		var area: Dictionary = world.AREAS[index]
		var at: Vector3 = world.SIGNPOSTS[index]
		cold.slab("concrete", at + Vector3(0, 0.08, 0), Vector3(0.42, 0.16, 0.42), Color("#66726c"))
		trim.box(at + Vector3(0, 0.95, 0), Vector3(0.09, 1.7, 0.09), IRON)
		trim.box(at + Vector3(0, 1.98, 0), Vector3(0.96, 0.52, 0.16), IRON)
		cold.led(at + Vector3(0, 1.74, 0.085), Vector3(0.84, 0.03, 0.02), ACCENT, Basis.IDENTITY, 0.6 if index == 2 else 1.0)
		var number: Label3D = world._label(String(area.number), at + Vector3(0, 2.02, 0.10), 38, Color("#e6fff9"))
		number.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		number.pixel_size = 0.0095
		number.outline_size = 0
		number.visibility_range_end = 0.0
		number.name = "HotelRoomNumber_" + String(area.number)
		kit.blocker(at + Vector3(0, 1.0, 0), Vector3(0.45, 2.0, 0.45), 0.0, "metal")
	for spot: Vector2 in LAMP_POSTS:
		cold.work_lamp(Vector3(spot.x, G, spot.y), 2.9, Color("#cffff4"), PI if spot.y > 8.0 else 2.4, 9.5).set_meta(&"strength", 1.8)
		kit.blocker(Vector3(spot.x, 1.0, spot.y), Vector3(0.4, 2.0, 0.4), 0.0, "lamp")
	# Overflow beds in the chalked bays outside the lobby.
	for bay in 3: _bed(Vector3(-15.2 + 1.45 * float(bay), G, -1.4), 0.03 * float(bay - 1), bay != 1)
	_drip_stand(Vector3(-14.48, G, -2.1))
	_drip_stand(Vector3(-11.55, G, -2.1), true)
	# Wheelchairs folded against the rail, bottles for the ward, a trolley of trays.
	for spot: Array in [[-15.7, 6.3, 0.5], [-9.2, 7.3, 2.9], [-5.9, 7.2, -2.6], [3.0, 8.2, 2.7], [15.7, 7.0, -1.2]]: _wheelchair(Vector3(float(spot[0]), G, float(spot[1])), float(spot[2]))
	for bottle in 5:
		var at := Vector3(2.45 + 0.30 * float(bottle), G, -2.55 + 0.10 * float(bottle % 2))
		trim.tube(at + Vector3(0, 0.52, 0), 0.12, 0.12, 1.04, SCREEN if bottle % 2 == 0 else ENAMEL, 10)
		trim.ball(at + Vector3(0, 1.02, 0), 0.12, STEEL, Color.TRANSPARENT, 8, 4)
		trim.tube(at + Vector3(0, 1.17, 0), 0.035, 0.035, 0.12, IRON, 6)
	kit.blocker(Vector3(3.05, 0.8, -2.5), Vector3(1.6, 1.6, 0.45), 0.0, "bench")
	var trolley := Vector3(10.2, G, -1.5)
	for level in 3:
		trim.box(trolley + Vector3(0, 0.28 + 0.36 * float(level), 0), Vector3(1.0, 0.04, 0.56), STEEL)
		for bowl in 3: trim.tube(trolley + Vector3(-0.3 + 0.3 * float(bowl), 0.34 + 0.36 * float(level), 0.02), 0.07, 0.11, 0.07, PAPER if (bowl + level) % 3 > 0 else SCREEN, 9)
	for x: float in [-0.48, 0.48]:
		for z: float in [-0.26, 0.26]: trim.box(trolley + Vector3(x, 0.58, z), Vector3(0.035, 1.14, 0.035), STEEL.darkened(0.2))
	kit.blocker(trolley + Vector3(0, 0.8, 0), Vector3(1.1, 1.6, 0.6), 0.0, "linen")
	# Bags for collection, tied and tagged.
	for bag in 6:
		var at := Vector3(13.95 + 0.50 * float(bag % 3), G + 0.22 * float(bag / 3), -2.1 + 0.34 * float(bag % 2))
		trim.ball(at + Vector3(0, 0.02, 0), 0.32, Color("#2c3532"), Color("#38433f"), 9, 5, 0.9, true)
		trim.tube(at + Vector3(0, 0.33, 0), 0.05, 0.02, 0.12, Color("#38433f"), 6)
	kit.blocker(Vector3(14.45, 0.7, -2.0), Vector3(1.6, 1.4, 0.9), 0.0, "cases")
	_litter(Vector2(-1.4, 2.7), 1.6, 12)
	_litter(Vector2(9.6, 6.6), 1.2, 9)
	_slippers(Vector3(-9.0, G, 3.3), 0.2)
	_slippers(Vector3(6.2, G, 2.6), 2.9)


func _wheelchair(at: Vector3, yaw: float) -> void:
	kit.batch("hotel-wheelchairs", _wheelchair_mesh(), world._vertex_color_material("scenery-detail")).add(at, Vector3.ONE, Basis(Vector3.UP, yaw))
	kit.contact(at, 0.9, 0.9)
	kit.blocker(at + Vector3(0, 0.7, 0), Vector3(0.62, 1.4, 0.62), yaw, "metal")


static func _wheelchair_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	for side: float in [-0.30, 0.30]:
		# Spoked wheels: a ring of short bars, open in the middle.
		for part in 14:
			var a := TAU * float(part) / 14.0
			s.box(Vector3(side, 0.30 + sin(a) * 0.28, -0.05 + cos(a) * 0.28), Vector3(0.04, 0.05, 0.135), RUBBER, Basis(Vector3.RIGHT, -a + PI * 0.5))
		for spoke in 3: s.box(Vector3(side, 0.30, -0.05), Vector3(0.015, 0.54, 0.02), STEEL, Basis(Vector3.RIGHT, PI * float(spoke) / 3.0))
		s.tube(Vector3(side, 0.08, 0.36), 0.08, 0.08, 0.04, RUBBER, 8, Basis(Vector3.BACK, PI * 0.5))
		s.box(Vector3(side * 0.9, 0.70, -0.02), Vector3(0.05, 0.04, 0.42), IRON)
		s.box(Vector3(side * 0.9, 0.80, -0.28), Vector3(0.03, 0.62, 0.03), STEEL)
		s.box(Vector3(side * 0.9, 1.10, -0.36), Vector3(0.04, 0.04, 0.16), RUBBER)
	s.box(Vector3(0, 0.46, 0.02), Vector3(0.50, 0.05, 0.46), PAINT_LOW)
	s.box(Vector3(0, 0.76, -0.26), Vector3(0.50, 0.50, 0.04), PAINT_LOW)
	s.box(Vector3(0, 0.14, 0.42), Vector3(0.44, 0.03, 0.16), STEEL)
	return s.mesh()


## Kept stand sites: a taped-off crate with a "準備中" tag.
func _build_sites() -> void:
	for site: Dictionary in world.open_sites():
		var at: Vector3 = site.stand
		cold.crate(at, 0.9, ENAMEL, 0.2)
		var tag := at + Vector3(0.45, 0, 0.62)
		kit.detail.box(tag + Vector3(0, 0.36, 0), Vector3(0.05, 0.72, 0.05), IRON)
		kit.detail.box(tag + Vector3(0, 0.78, 0), Vector3(0.6, 0.3, 0.05), PAPER)
		site_tags.append(world.StandSites.tag(world, tag + Vector3(0, 0.78, 0.08), IRON, PAPER))
		kit.blocker(at + Vector3(0, 1.0, 0), world.ArcadeStands.FOOTPRINT)


# --- The yard ----------------------------------------------------------------

## South of the rail: empty beds in rows, waiting to be hosed down. All low, so
## nothing stands between the camera and the terrace.
func _build_yard() -> void:
	for row in 3:
		for column in 11:
			var at := Vector2(-15.6 + 1.12 * float(column), 10.0 + 2.35 * float(row))
			if at.x > -6.0 and at.y < 11.9: continue
			if (row * 11 + column) % 9 == 4 or not _planted(at): continue
			_bed(Vector3(at.x, world.LAWN_Y, at.y), 0.10 * sin(float(column) * 2.1 + float(row)), false, false)
	for stack in 5:
		var at := Vector2(3.4 + 2.5 * float(stack), 11.4 + 0.5 * float(stack % 2))
		if not _planted(at): continue
		for layer in 2 + stack % 3:
			kit.detail.box(Vector3(at.x + 0.05 * float(layer % 2), world.LAWN_Y + 0.09 + 0.16 * float(layer), at.y), Vector3(0.84, 0.14, 1.9), [Color("#7c9a8c"), SHEET.darkened(0.1), Color("#6d8579")][(stack + layer) % 3], Basis(Vector3.UP, 0.08 * float(layer) - 0.1))
		kit.contact(Vector3(at.x, world.LAWN_Y, at.y), 1.4, 2.4)
	for spot: Array in [[4.6, 13.6], [8.9, 13.2], [13.6, 13.4], [-0.6, 12.2]]:
		var at := Vector2(float(spot[0]), float(spot[1]))
		if _planted(at): cold.barrel(Vector3(at.x, world.LAWN_Y, at.y), Color("#5f7a6c"), int(at.x) % 2 == 0, at.x)
	# Lights and a rail lead in from the gate.
	var approach: Rect2 = Rect2(-11.2, -25.0, 4.4, 11.8) if world.embedded_in == null else world._site.approach
	for step in 5:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(approach.get_center().x + side * (approach.size.x * 0.5 - 0.12), 0.18, approach.end.y - 1.2 - 2.1 * float(step))
			kit.detail.box(at + Vector3(0, 0.22, 0), Vector3(0.12, 0.44, 0.12), IRON)
			cold.led(at + Vector3(0, 0.40, 0), Vector3(0.13, 0.05, 0.13), ACCENT, Basis.IDENTITY, 0.6 if step == 2 and side > 0.0 else 1.0)
	cold.stencil("單程", Vector3(-9.0, 0.19, -17.4), 0.8, PAPER)


## Yard things stay inside the claim and, on the island, well clear of the water.
func _planted(at: Vector2) -> bool:
	if not world.in_dress_reach(at): return false
	return world.embedded_in == null or IslandShape.on_lawn(at + Vector2(world.position.x, world.position.z), 1.5)
