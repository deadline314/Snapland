extends RefCounted
## The broken wheel park as it stands: maintenance platforms on lattice legs over
## a drop full of smog, gangways between them, the wheel with a third of its rim
## gone, the missing third lying where it fell, and the roofs of the city that
## reach this high. Built once through the scenery kits; sky_life rocks, swings
## and drifts what moves.
##
## Orange belongs to the wheel: its cabins, its lamps, the tape round what fell
## off it. Everything else is steel, concrete or bone.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/sky_props.gd")
const PAINTED := preload("res://game/world/painted_finish.gdshader")
const SMOG_SEA := preload("res://game/world/sky_smog_sea.gdshader")
const FLAG := preload("res://game/world/sky_flag.gdshader")
const IslandShape := preload("res://game/world/island_shape.gd")
## The island shares one wind (see wind.gdshaderinc): flags and kites fly downwind.
const WIND := Vector2(0.86, 0.51)
const SEGMENTS := 72
const STEEL := Props.STEEL
const DARK := Props.DARK
const PALE := Props.PALE
const BONE := Props.BONE
const RUST := Props.RUST
const ORANGE := Props.ORANGE
const SUN := Props.SUN
## Deck surfaces: cold material and paint.
const TOPS := {
	"yard": ["plates", Color("#a4aeb1")], "pad": ["concrete", Color("#b4b6b1")], "grid": ["plates", Color("#8b979c")],
	"boards": ["planks", Color("#a89c8a")], "view": ["plates", Color("#b7bfc0")],
}
## Work lamps: x, z on a deck, and which way the arm points.
const LAMP_POSTS: Array[Vector2] = [Vector2(-0.6, -14.2), Vector2(11.8, -7.0), Vector2(-15.0, -4.6), Vector2(-5.4, 3.0), Vector2(-17.6, 13.8), Vector2(8.4, 14.4)]
const LAMP_YAWS := [-0.7, 0.5, 0.9, -0.8, 0.7, 0.4]
## Area signposts: area id, x, z.
const SIGNPOSTS := [["wheel", 0.8, -10.6], ["isles", -9.8, -4.4], ["kites", -14.6, 9.8], ["photo", 16.2, 11.0]]
## The wheel's hub above its ground, and the radius the cabins hang from.
const HUB_HEIGHT := 8.8
const WHEEL_RADIUS := 7.0
## What is left of the rim (radians); the gap is upper right.
const RIM_FROM := deg_to_rad(82.0)
const RIM_TO := deg_to_rad(345.0)
## The fallen piece stands on end in the smog between the platforms.
const FALLEN := Vector3(4.7, -3.5, -0.4)
const FALLEN_FROM := deg_to_rad(24.0)
const FALLEN_TO := deg_to_rad(156.0)
## Kite reels along the terrace's south rail: x.
const REELS := [-17.0, -14.6, -9.6, -7.2]
## Roofs that stand out of the smog: centre x, z, size x, z, height, share of lit windows.
const ROOFS := [[-16.4, -13.2, 7.0, 4.6, 1.15, 0.5], [-4.7, -4.6, 4.4, 3.0, 0.62, 0.6], [20.0, 3.0, 2.8, 5.2, 1.9, 0.4], [3.0, 14.3, 3.4, 3.4, 1.0, 0.5], [20.2, -12.8, 2.6, 3.6, 0.8, 0.5]]
## Lattice legs under the platforms: x, z, half width.
const LEGS := [[-6.6, -10.9, 0.9], [-1.6, -11.0, 0.9], [4.6, -8.6, 1.0], [12.4, -8.6, 1.0], [-12.2, -4.4, 0.9], [-16.6, 3.2, 0.9], [-7.4, 4.4, 0.9], [0.8, 7.3, 0.8], [-15.4, 14.4, 0.9], [-8.6, 14.4, 0.9], [8.2, 12.8, 0.9], [14.4, 12.8, 0.9]]

var world: Node3D
var kit: Kit
var cold: ColdKit
var props: Props
var structure := Kit.Sculpt.new()
var painted: ShaderMaterial
var smog_sea: ShaderMaterial
var flag_material: ShaderMaterial
var site_tags: Array[Label3D] = []
var floor_body: StaticBody3D
## Where the life layer hangs the kites' strings: one reel per kite.
var kite_reels: Array[Vector3] = []


func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	kit.share_body = true
	kit.tint_glow("sky", SUN)
	cold = ColdKit.new(kit)
	props = Props.new(owner, kit, cold, structure)


func build() -> void:
	painted = world.material_cache.get("sky:painted")
	if painted == null:
		painted = ShaderMaterial.new()
		painted.shader = PAINTED
		painted.set_shader_parameter("vertex_tint", true)
		painted.set_shader_parameter("wear", 0.4)
		world.material_cache["sky:painted"] = painted
	flag_material = world.material_cache.get("sky:flag")
	if flag_material == null:
		flag_material = ShaderMaterial.new()
		flag_material.shader = FLAG
		world.material_cache["sky:flag"] = flag_material
		world.component_motion.register_shader(flag_material)
	floor_body = StaticBody3D.new()
	floor_body.name = "SkyFloor"
	world.add_child(floor_body)
	_build_drop()
	await world.build_pause()
	_build_decks()
	await world.build_pause()
	_build_links()
	_build_approach()
	await world.build_pause()
	_build_wheel_base()
	_build_fallen_rim()
	await world.build_pause()
	_dress_plaza()
	_dress_wheel_deck()
	await world.build_pause()
	_dress_isles()
	_build_roofs()
	await world.build_pause()
	_dress_kite_terrace()
	_dress_photo_point()
	await world.build_pause()
	_build_signposts()
	_build_sites()
	_build_shore()
	world._mesh(structure.mesh(), Vector3.ZERO, painted).name = "SkyStructure"


## Lamps, lit windows and the cones under them follow the hour.
func apply_time_of_day(lamp_level: float) -> void:
	kit.set_glow(0.35 + lamp_level * 2.4)
	cold.set_night(lamp_level)
	smog_sea.set_shader_parameter("night", clampf(lamp_level / 0.82, 0.0, 1.0))


# --- The drop -------------------------------------------------------------------

func _build_drop() -> void:
	smog_sea = world.material_cache.get("sky:smog-sea")
	if smog_sea == null:
		smog_sea = ShaderMaterial.new()
		smog_sea.shader = SMOG_SEA
		var wall := cold.material("concrete") as ShaderMaterial
		if wall != null: smog_sea.set_shader_parameter("wall_art", wall.get_shader_parameter("surface_art"))
		world.material_cache["sky:smog-sea"] = smog_sea
		world.component_motion.register_shader(smog_sea)
	var legs := PackedVector4Array()
	for leg: Array in LEGS: legs.append(Vector4(leg[0], leg[1], leg[2], leg[2]))
	smog_sea.set_shader_parameter("legs", legs)
	smog_sea.set_shader_parameter("leg_count", legs.size())
	# The sheet's own coordinates start at the middle of the park, which is the origin.
	var bounds: Rect2 = world.BOUNDS
	var plane := PlaneMesh.new()
	var standalone: bool = world.embedded_in == null
	# Standing alone the park hangs over smog past anything the camera shows.
	plane.size = Vector2(260, 260) if standalone else bounds.size + Vector2(2, 2)
	smog_sea.set_shader_parameter("bounded", not standalone)
	smog_sea.set_shader_parameter("bounds", Vector4(bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y))
	var sea: MeshInstance3D = world._mesh(plane, Vector3(0, world.SMOG_Y, 0), smog_sea, false)
	sea.name = "SkySmogSea"
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_lip(bounds)


## The ground stops here: broken slabs all along the claim's edge, bars sticking
## out of them, and on the island's side a fence that says so.
func _build_lip(bounds: Rect2) -> void:
	var edge := bounds.grow(0.1)
	var perimeter := 2.0 * (edge.size.x + edge.size.y)
	var along := 0.0
	var index := 0
	while along < perimeter:
		var chance := Props.scatter(index * 3.1)
		var spot := _on_rect(edge, along)
		var level := is_equal_approx(spot.z, edge.position.y) or is_equal_approx(spot.z, edge.end.y)
		along += 1.0 + chance * 0.9
		index += 1
		if not _clear_of_approach(Vector2(spot.x, spot.z), 0.9): continue
		var turn := Basis(Vector3.UP, (0.0 if level else PI * 0.5) + (chance - 0.5) * 0.5) * Basis(Vector3.RIGHT, (Props.scatter(index * 7.7) - 0.6) * 0.22)
		var kind := "asphalt" if index % 3 == 0 else "concrete"
		kit.surface(cold.material(kind)).add(spot + Vector3(0, 0.09 + 0.05 * chance, 0), Vector3(1.5 + chance * 1.1, 0.24, 1.3 + Props.scatter(index * 1.3) * 0.7), turn, BONE.darkened(0.12 + 0.18 * chance))
		if index % 2 == 0:
			var inward := (bounds.get_center() - Vector2(spot.x, spot.z)).normalized()
			var out := Vector3(0.15, 0.1, inward.y).normalized() if level else Vector3(inward.x, 0.1, 0.15).normalized()
			for bar in 3: kit.detail.tube(spot + out * 0.9 + turn * Vector3(-0.4 + bar * 0.35, 0.02, 0), 0.02, 0.02, 0.7 + 0.3 * chance, RUST, 4, ColdKit._along(out + Vector3(0, -0.18 * bar, 0)))
	# The fence on the island's side, with a gap where somebody went through.
	for panel: Vector2 in [Vector2(-20.6, -16.4), Vector2(-16.4, -12.2), Vector2(-1.0, 2.6), Vector2(4.4, 8.4), Vector2(8.4, 12.4), Vector2(15.2, 19.6)]:
		cold.fence(Vector3(panel.x, 0.12, -18.6), Vector3(panel.y, 0.12, -18.75), 1.5, STEEL.darkened(0.15), false)
	cold.tape(Vector3(2.6, 0.12, -18.6), Vector3(4.4, 0.12, -18.6))
	cold.sign_board(Vector3(0.9, 1.05, -18.5), "前方無地面", Vector2(1.9, 0.46), ORANGE.darkened(0.25), PALE)


func _on_rect(rect: Rect2, along: float) -> Vector3:
	var top := rect.size.x
	var right := top + rect.size.y
	var bottom := right + rect.size.x
	if along < top: return Vector3(rect.position.x + along, 0, rect.position.y)
	if along < right: return Vector3(rect.end.x, 0, rect.position.y + along - top)
	if along < bottom: return Vector3(rect.end.x - (along - right), 0, rect.end.y)
	return Vector3(rect.position.x, 0, rect.end.y - (along - bottom))


func _clear_of_approach(spot: Vector2, margin: float) -> bool:
	var approach: Rect2 = world._site.approach if world.embedded_in != null else Rect2(-6.2, -30.4, 4.4, 14.8)
	return not approach.grow(margin).has_point(spot)


# --- Decks ----------------------------------------------------------------------

## A platform's outline: a rectangle with cut corners round the walkable ellipse,
## drawn in to the ellipse wherever a gangway lands. The corners outside the
## ellipse hold the clutter, so nobody has to walk round it.
func _outline(entry: Dictionary) -> PackedVector2Array:
	var centre: Vector2 = entry.centre
	var reach: Vector2 = entry.radius
	var landings: Array[Vector3] = []
	for link: Dictionary in world.links():
		if link.from == entry.id: landings.append(Vector3(link.a.x, link.a.y, link.width))
		if link.to == entry.id: landings.append(Vector3(link.b.x, link.b.y, link.width))
	var ring := PackedVector2Array()
	for index in SEGMENTS:
		var angle := TAU * float(index) / float(SEGMENTS)
		var out := Vector2(cos(angle), sin(angle))
		var corner := minf(1.02 / maxf(absf(out.x), absf(out.y)), 1.60 / (absf(out.x) + absf(out.y)))
		var rim := centre + out * reach
		for landing in landings:
			corner = lerpf(corner, 1.0, smoothstep(landing.z * 0.5 + 0.9, landing.z * 0.5 + 0.35, rim.distance_to(Vector2(landing.x, landing.y))))
		ring.append(centre + out * reach * corner + out * 0.12)
	return ring


## True where the edge must stay open: a gangway, or the plaza running into the wheel deck.
func _is_open_edge(entry: Dictionary, spot: Vector2) -> bool:
	for link: Dictionary in world.links():
		for end: Array in [[link.from, link.a], [link.to, link.b]]:
			if end[0] == entry.id and spot.distance_to(end[1]) < float(link.width) * 0.5 + 0.55: return true
	return _runs_on(entry, spot, 1.05) or not _clear_of_approach(spot, 0.1)


## True inside another platform of the same height.
func _runs_on(entry: Dictionary, spot: Vector2, reach: float) -> bool:
	for other: Dictionary in world.PADS:
		if other.id == entry.id or not is_equal_approx(other.y, entry.y): continue
		var beyond: Vector2 = (spot - (other.centre as Vector2)) / (other.radius as Vector2)
		if maxf(absf(beyond.x), absf(beyond.y)) < reach and absf(beyond.x) + absf(beyond.y) < reach * 1.55: return true
	return false


func _build_decks() -> void:
	for index in world.PADS.size():
		var entry: Dictionary = world.PADS[index]
		var row: Array = TOPS[entry.top]
		# Two decks at one height overlap; a hair between them stops their faces fighting.
		var y: float = float(entry.y) + (0.006 if entry.id == "wheel" else 0.0)
		var ring := _outline(entry)
		var centre: Vector2 = entry.centre
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var paint: Color = (row[1] as Color).srgb_to_linear()
		for step in ring.size():
			for corner: Vector2 in [centre, ring[step], ring[(step + 1) % ring.size()]]:
				tool.set_normal(Vector3.UP)
				tool.set_color(paint)
				tool.add_vertex(Vector3(corner.x, y, corner.y))
		world._mesh(tool.commit(), Vector3.ZERO, cold.material(row[0]), false).name = "SkyDeck_" + String(entry.id)
		_deck_body(entry)
		_deck_edge(entry, ring, y)


## One convex body per deck, matching the walkable ellipse.
func _deck_body(entry: Dictionary) -> void:
	var points := PackedVector3Array()
	var reach: Vector2 = entry.radius
	for index in 24:
		var angle := TAU * float(index) / 24.0
		var at := (entry.centre as Vector2) + Vector2(cos(angle) * reach.x, sin(angle) * reach.y)
		points.append(Vector3(at.x, entry.y, at.y))
		points.append(Vector3(at.x, float(entry.y) - 0.3, at.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var holder := CollisionShape3D.new()
	holder.shape = shape
	floor_body.add_child(holder)


## Girders round a platform, bracing under its camera side, a toe board and what
## is left of the railing.
func _deck_edge(entry: Dictionary, ring: PackedVector2Array, y: float) -> void:
	var centre: Vector2 = entry.centre
	var girders := kit.surface(cold.material("plates"))
	var drop := minf(0.42, y - float(world.SMOG_Y) + 0.1)
	for index in ring.size():
		var from := ring[index]
		var to := ring[(index + 1) % ring.size()]
		var middle := (from + to) * 0.5
		var along := to - from
		var turn := Basis(Vector3.UP, -atan2(along.y, along.x))
		var out := (middle - centre).normalized()
		if _runs_on(entry, middle, 1.0): continue
		girders.add(Vector3(middle.x, y - drop * 0.5 - 0.02, middle.y), Vector3(along.length() + 0.03, drop, 0.14), turn, STEEL.darkened(0.25))
		kit.detail.box(Vector3(middle.x, y - 0.02, middle.y), Vector3(along.length() + 0.03, 0.05, 0.2), PALE.darkened(0.25) if index % 7 else ORANGE.darkened(0.15), turn)
		# Trusses hang below the girder where the camera can see under it.
		var room: float = y - drop - world.SMOG_Y
		if out.y > 0.1 and room > 0.25 and index % 2 == 0:
			var inset := Vector3(out.x, 0, out.y)
			var top := Vector3(from.x, y - drop, from.y) - inset * 0.12
			var foot := Vector3(to.x, world.SMOG_Y - 0.1, to.y) - inset * 0.5
			kit.detail.box((top + foot) * 0.5, Vector3(0.09, top.distance_to(foot), 0.09), STEEL.darkened(0.35), ColdKit._along(top - foot))
			if index % 4 == 0:
				var beyond := ring[(index + 4) % ring.size()]
				var crossed := Vector3(beyond.x, y - drop, beyond.y) - inset * 0.2
				kit.detail.box((crossed + foot) * 0.5, Vector3(0.06, crossed.distance_to(foot), 0.06), STEEL.darkened(0.2), ColdKit._along(crossed - foot))
	# The railing, two metres at a time.
	const STRIDE := 4
	for index in range(0, ring.size(), STRIDE):
		var from := ring[index].lerp(centre, 0.03)
		var to := ring[(index + STRIDE) % ring.size()].lerp(centre, 0.03)
		if _is_open_edge(entry, from) or _is_open_edge(entry, to) or _is_open_edge(entry, (from + to) * 0.5): continue
		var fate := Props.scatter(index * 1.7 + centre.x)
		var low := Vector3(from.x, y, from.y)
		var high := Vector3(to.x, y, to.y)
		if fate < 0.13:
			cold.tape(low, high, 0.85)
		elif fate > 0.2:
			cold.railing(low, high, 0.92, STEEL.lightened(0.05) if fate < 0.8 else ORANGE.darkened(0.12), 0.22, false)


# --- Gangways, bridge and stair --------------------------------------------------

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
		# The walker rides a smooth slope whatever is drawn on it.
		var holder := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(width, 0.3, length)
		holder.shape = box
		holder.transform = Transform3D(Basis(across, up, along), (from + to) * 0.5 - up * 0.15)
		floor_body.add_child(holder)
		match String(link.kind):
			"bridge": _cable_bridge(from, to, across, width)
			"stair": _long_stair(from, to, across, width)
			_: _gangway(from, to, across, width)


## Steel grating on two channels, cleats across it, one plate replaced with boards.
func _gangway(from: Vector3, to: Vector3, across: Vector3, width: float) -> void:
	var span := to - from
	var length := span.length()
	var along := span / length
	var slope := Basis(across, along.cross(across), along)
	var plates := kit.surface(cold.material("grate"))
	var bays := maxi(2, roundi((length + 0.5) / 1.1))
	for bay in bays:
		var at := from - along * 0.25 + along * (length + 0.5) * (bay + 0.5) / bays
		var tilt := slope * Basis(Vector3.BACK, (Props.scatter(at.z * 5.0) - 0.5) * 0.03)
		if Props.scatter(at.x + at.z * 3.0) < 0.22: kit.surface(cold.material("planks")).add(at - slope.y * 0.035, Vector3(width - 0.02, 0.07, (length + 0.5) / bays - 0.05), tilt, Color("#a08a70"))
		else: plates.add(at - slope.y * 0.04, Vector3(width - 0.05, 0.07, (length + 0.5) / bays - 0.04), tilt, STEEL.lightened(0.1))
		kit.detail.box(at + slope.y * 0.005 - along * (length + 0.5) / bays * 0.5, Vector3(width, 0.03, 0.07), STEEL.darkened(0.3), slope)
	for side: float in [-1.0, 1.0]:
		var edge := across * side * width * 0.5
		kit.detail.box((from + to) * 0.5 + edge - Vector3(0, 0.12, 0), Vector3(0.12, 0.3, length + 0.5), STEEL.darkened(0.3), slope)
		props.handrail(from + edge, to + edge, STEEL.lightened(0.04))
	for end: Vector3 in [from, to]:
		for stripe in 5: kit.detail.box(end + across * (stripe - 2.0) * width * 0.19 + Vector3(0, 0.014, 0), Vector3(width * 0.1, 0.012, 0.2), ORANGE if stripe % 2 == 0 else DARK, slope)


## Two cables, hangers and loose boards. The boards themselves are in sky_life:
## they give under the walker.
func _cable_bridge(from: Vector3, to: Vector3, across: Vector3, width: float) -> void:
	for side: float in [-1.0, 1.0]:
		var edge := across * side * width * 0.5
		kit.detail.box((from + to) * 0.5 + edge * 0.94 - Vector3(0, 0.13, 0), Vector3(0.05, 0.05, from.distance_to(to) + 0.4), DARK, Basis.looking_at((to - from).normalized(), Vector3.UP))
		cold.cable(from + edge + Vector3(0, 1.0, 0), to + edge + Vector3(0, 1.0, 0), 0.22, 0.035, STEEL)
		for end: Vector3 in [from, to]:
			cold.slab("concrete", end + edge * 1.06 + Vector3(0, 0.2, 0), Vector3(0.34, 0.44, 0.34), BONE.darkened(0.15))
			kit.detail.tube(end + edge * 1.06 + Vector3(0, 0.62, 0), 0.05, 0.05, 1.0, STEEL.darkened(0.2), 7)
		for hanger in 5:
			var share := (hanger + 0.5) / 5.0
			var dip := 0.22 * 4.0 * share * (1.0 - share)
			kit.detail.box(from.lerp(to, share) + edge + Vector3(0, (1.0 - dip) * 0.5 - 0.06, 0), Vector3(0.025, 1.0 - dip, 0.025), STEEL.darkened(0.1))


## The long way down from the viewing deck: open treads on a truss, on legs that
## go on down into the smog, a tread here and there swapped for a board.
func _long_stair(from: Vector3, to: Vector3, across: Vector3, width: float) -> void:
	var span := to - from
	var length := span.length()
	var along := span / length
	var flat := Vector3(span.x, 0, span.z).normalized()
	var yaw := Basis(Vector3.UP, atan2(flat.x, flat.z))
	var slope := Basis(across, along.cross(across), along)
	var count := roundi((length + 0.5) / 0.46)
	for index in count:
		var at := from - along * 0.25 + along * (length + 0.5) * (index + 0.5) / count
		var chance := Props.scatter(index * 2.3)
		var board := chance < 0.1
		var tilt := yaw * Basis(Vector3.BACK, (chance - 0.5) * 0.05)
		kit.surface(cold.material("planks" if board else "grate")).add(at - Vector3(0, 0.05, 0), Vector3(width - (0.3 if board else 0.06), 0.08, 0.38), tilt, Color("#a08a70") if board else STEEL.lightened(0.12))
		if index % 6 == 0: kit.detail.box(at + yaw * Vector3(0, 0.0, 0.17), Vector3(width - 0.1, 0.02, 0.05), ORANGE, yaw)
	for side: float in [-1.0, 1.0]:
		var edge := across * side * width * 0.5
		for y: float in [-0.12, -0.62]: kit.detail.box((from + to) * 0.5 + edge + Vector3(0, y, 0), Vector3(0.11, 0.16, length + 0.4), STEEL.darkened(0.3), slope)
		var bays := int(length / 0.9)
		for bay in bays:
			var at := from.lerp(to, (bay + 0.5) / bays) + edge + Vector3(0, -0.37, 0)
			if at.y - 0.3 < world.SMOG_Y: continue
			kit.detail.box(at, Vector3(0.05, 0.05, 1.0), STEEL.darkened(0.15), slope * Basis(Vector3.RIGHT, 0.52 if bay % 2 == 0 else -0.52))
		for part in 3: props.handrail(from.lerp(to, part / 3.0) + edge, from.lerp(to, (part + 1) / 3.0) + edge, STEEL.lightened(0.05), 0.12)
	for index in range(1, 5):
		var at := from.lerp(to, index / 5.0)
		for side: float in [-1.0, 1.0]:
			var top := at + across * side * (width * 0.5 - 0.1) - Vector3(0, 0.6, 0)
			if top.y > world.SMOG_Y: kit.detail.tube(Vector3(top.x, (top.y + world.SMOG_Y) * 0.5, top.z), 0.1, 0.12, top.y - world.SMOG_Y + 0.1, STEEL.darkened(0.35), 8)
	cold.stencil("一次一人", from.lerp(to, 0.93) + Vector3(0, 0.04, 0), 0.32, PALE)


## The causeway from the gate: a concrete strip, what is left of the queue, and
## one line of paint that still says where to stand.
func _build_approach() -> void:
	var strip: Rect2 = Rect2(-6.2, -30.4, 4.4, 14.8) if world.embedded_in == null else world._site.approach
	kit.mound(Rect2(strip.position, strip.size - Vector2(0, 1.0)), 0.18, 0.06, 0.4, cold.material("concrete"), 2.1).name = "SkyApproach"
	var middle := strip.get_center().x
	for index in 5:
		var z := strip.position.y + 1.8 + index * 2.6
		cold.slab("plates" if index % 2 else "asphalt", Vector3(middle + 0.5 * (Props.scatter(index) - 0.5), 0.185, z), Vector3(3.3, 0.025, 2.1), BONE.darkened(0.08 * (index % 3)), (Props.scatter(index * 5.0) - 0.5) * 0.06)
	for side: float in [-1.75, 1.75]: props.dashes(Vector3(middle + side, 0.19, strip.position.y + 1.0), Vector3(middle + side, 0.19, strip.end.y + 1.6))
	cold.stencil("排隊由此", Vector3(middle, 0.2, -24.4), 0.5, PALE)
	cold.stencil("等候 0 分", Vector3(middle, 0.2, -21.4), 0.42, PALE)
	for side: float in [-1.0, 1.0]:
		var x := middle + side * (strip.size.x * 0.5 + 0.02)
		for index in 6:
			var z := strip.position.y + 1.4 + index * 2.1
			if Props.scatter(index * 3.0 + side) < 0.18:
				cold.barrier(Vector3(x + side * 0.25, 0.1, z + 0.9), 1.6, PI * 0.5 + 0.2 * side, true)
			else:
				cold.railing(Vector3(x, 0.14, z), Vector3(x, 0.14, z + 1.95), 0.95, STEEL, 0.25, false)
			if index % 2 == 0: _wind_flag(Vector3(x, 1.05, z), 0.5, [ORANGE, PALE.darkened(0.2), Props.FADED][index % 3])
	# Queue posts nobody took in, their belts blown loose.
	for index in 4:
		var at := Vector3(middle + (1.7 if index % 2 else -1.6), 0.19, -19.4 + index * 0.95)
		kit.detail.tube(at + Vector3(0, 0.03, 0), 0.19, 0.16, 0.06, DARK, 10)
		kit.detail.tube(at + Vector3(0, 0.46, 0), 0.03, 0.03, 0.86, PALE.darkened(0.15), 6)


## A strip of cloth on a staff, flying downwind; it flutters harder in the island's gusts.
func _wind_flag(at: Vector3, size: float, color: Color) -> void:
	kit.detail.box(at + Vector3(0, size * 0.6, 0), Vector3(0.035, size * 1.2, 0.035), STEEL.darkened(0.2))
	_flags().add(at + Vector3(0, size * 1.18, 0), Vector3(size, size * 0.5, 1.0), _downwind(), color)


func _flags() -> Kit.Batch:
	if kit._batches.has("sky-flags"): return kit._batches["sky-flags"]
	return kit.batch("sky-flags", Kit.cloth_mesh(Vector2(1.0, 1.0), 5, 2, false), flag_material)


## Turns +X to point the way the wind blows.
static func _downwind() -> Basis:
	return Basis(Vector3.UP, -atan2(WIND.y, WIND.x))


# --- The wheel ------------------------------------------------------------------

## Two A-frames of riveted box steel, the axle, the boarding stage and the winch
## that has been trying to turn it for seven years. The rim is in sky_life.
func _build_wheel_base() -> void:
	var base: Vector3 = world.WHEEL
	var hub := base + Vector3(0, HUB_HEIGHT, 0)
	for depth: float in [-1.0, 1.0]:
		var feet: Array[Vector3] = []
		for side: float in [-1.0, 1.0]:
			var foot := base + Vector3(side * 3.5, 0.1, depth * 1.12)
			var top := hub + Vector3(side * 0.22, 0, depth * 0.9)
			props.beam(foot, top, 0.44, STEEL.lightened(0.06))
			props.beam(foot.lerp(top, 0.02), foot.lerp(top, 0.14), 0.52, ORANGE.darkened(0.12))
			cold.slab("concrete", foot + Vector3(0, 0.1, 0), Vector3(1.15, 0.42, 1.0), BONE)
			for bolt: float in [-0.4, 0.4]: kit.detail.tube(foot + Vector3(bolt, 0.36, 0.4), 0.06, 0.06, 0.1, RUST, 6)
			feet.append(foot)
			feet.append(top)
		for share: float in [0.2, 0.42, 0.64]:
			props.beam(feet[0].lerp(feet[1], share), feet[2].lerp(feet[3], share), 0.2, STEEL.darkened(0.12))
		# On the near frame one diagonal has let go at the top and hangs.
		props.beam(feet[0].lerp(feet[1], 0.2), feet[2].lerp(feet[3], 0.42), 0.13, STEEL.darkened(0.25))
		if depth < 0.0: props.beam(feet[2].lerp(feet[3], 0.2), feet[0].lerp(feet[1], 0.42), 0.13, STEEL.darkened(0.25))
		else: props.beam(feet[2].lerp(feet[3], 0.2), feet[2].lerp(feet[3], 0.2) + Vector3(-1.6, 0.34, 0.12), 0.13, RUST)
		structure.tube(hub + Vector3(0, 0, depth * 0.9), 0.62, 0.62, 0.3, STEEL.darkened(0.2), 14, Basis(Vector3.RIGHT, PI * 0.5))
	# The boarding stage under the lowest cabins.
	var stage := base + Vector3(0, 0, 1.25)
	cold.slab("grate", stage + Vector3(0, 0.1, 0), Vector3(3.8, 0.2, 1.35), STEEL.lightened(0.08))
	kit.detail.box(stage + Vector3(0, 0.215, 0.62), Vector3(3.8, 0.02, 0.1), ORANGE)
	for stripe in 9: kit.detail.box(stage + Vector3(-1.7 + stripe * 0.425, 0.1, 0.685), Vector3(0.2, 0.18, 0.015), ORANGE if stripe % 2 == 0 else DARK)
	kit.blocker(base + Vector3(0, 1.0, 0.0), Vector3(8.0, 2.0, 2.6), 0.0, "metal")
	kit.blocker(stage + Vector3(0, 1.0, 0.1), Vector3(3.8, 2.0, 1.4), 0.0, "metal")
	cold.stencil("迴轉範圍", base + Vector3(-4.9, 0.02, 2.6), 0.42, ORANGE)
	# Swept area: a worn double line on the floor round the whole machine.
	for step in 26:
		var angle := PI * float(step) / 25.0
		var at := base + Vector3(cos(angle) * 6.6, 0.012, 1.4 + sin(angle) * 1.5)
		if at.x < 2.4 or at.x > 16.0 or Props.scatter(step * 3.0) < 0.15: continue
		kit.detail.box(at, Vector3(0.5, 0.008, 0.13), ORANGE.darkened(0.15 * Props.scatter(step)) if step % 2 == 0 else PALE.darkened(0.2), ColdKit._facing(Vector3(-sin(angle) * 6.6, 0, cos(angle) * 1.5)))
	# Winch house: motor, drum, and a cable that goes up and does nothing.
	var house := Vector3(15.9, world.GROUND_Y, -15.5)
	var side_on := Basis(Vector3.BACK, PI * 0.5)
	cold.slab("corrugated", house + Vector3(0.1, 0.95, -0.2), Vector3(2.3, 1.9, 1.5), Color("#7d8a90"))
	cold.slab("panel", house + Vector3(0.1, 1.95, -0.2), Vector3(2.5, 0.12, 1.7), PALE.darkened(0.15))
	structure.tube(house + Vector3(-1.55, 0.6, 0.35), 0.42, 0.42, 0.8, STEEL.darkened(0.2), 14, side_on)
	for ring in 5: structure.tube(house + Vector3(-1.83 + ring * 0.14, 0.6, 0.35), 0.47, 0.47, 0.05, RUST if ring % 2 else DARK, 14, side_on)
	cold.cable(house + Vector3(-1.55, 1.0, 0.35), hub + Vector3(4.6, -5.2, 0.5), 0.5, 0.04)
	cold.vent(house + Vector3(-0.4, 1.3, 0.56), 0.0, 0.62, BONE.darkened(0.2))
	cold.led(house + Vector3(0.75, 1.45, 0.57), Vector3(0.14, 0.14, 0.03), SUN, Basis.IDENTITY, 0.35)
	kit.blocker(house + Vector3(-0.3, 1.0, 0), Vector3(3.2, 2.0, 1.9), 0.0, "metal")
	# Days since it last went round.
	var board := Vector3(12.9, world.GROUND_Y, -15.95)
	for x: float in [-0.95, 0.95]: kit.detail.tube(board + Vector3(x, 1.1, -0.06), 0.05, 0.05, 2.2, STEEL.darkened(0.2), 6)
	cold.sign_board(board + Vector3(0, 2.2, 0), "停駛 2557 天", Vector2(2.3, 0.56), DARK, SUN.lightened(0.15))
	cold.neon_frame(board + Vector3(0, 2.2, 0.07), Vector2(2.36, 0.62), SUN, 0.0, 0.6)


## A point on the fallen piece of rim, `angle` in radians.
static func fallen_point(angle: float, depth := 0.0) -> Vector3:
	return fallen_frame() * (Vector3(cos(angle), sin(angle), 0) * WHEEL_RADIUS + Vector3(0, 0, depth))


static func fallen_frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.16) * Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.BACK, 0.05), FALLEN)


## The third of the rim that came down. It landed on its edge and four cables
## from the decks are all that hold it up.
func _build_fallen_rim() -> void:
	structure.frame = fallen_frame()
	Props.draw_rim(structure, WHEEL_RADIUS, FALLEN_FROM, FALLEN_TO, false)
	# Spokes that broke off with it, bent toward the drop.
	for index in 7:
		var angle := lerpf(FALLEN_FROM, FALLEN_TO, (index + 0.4) / 7.0)
		var out := Vector3(cos(angle), sin(angle), 0)
		var root := out * WHEEL_RADIUS * 0.86 + Vector3(0, 0, 0.46 if index % 2 else -0.46)
		var tip := root - out * (1.3 + 1.6 * Props.scatter(index * 4.0)) + Vector3(0.5 * (Props.scatter(index) - 0.5), -0.3, 0.3)
		structure.box((root + tip) * 0.5, Vector3(0.09, root.distance_to(tip), 0.08), RUST if index % 3 == 0 else Props.RIM.darkened(0.3), ColdKit._along(tip - root))
	structure.frame = Transform3D.IDENTITY
	for tie: Array in [[Vector3(2.4, 0.6, -5.3), 2.25], [Vector3(9.0, 0.6, -5.3), 1.1], [Vector3(1.2, 2.4, 3.95), 1.6], [Vector3(6.6, 2.9, 7.4), 1.25]]:
		cold.cable(tie[0], fallen_point(tie[1]), 0.18, 0.045, STEEL.darkened(0.2))
		kit.detail.tube(tie[0] - Vector3(0, 0.2, 0), 0.07, 0.09, 0.5, ORANGE.darkened(0.2), 7)


# --- Dressing the decks ---------------------------------------------------------

## Worn plates and patches so no floor is one surface: x, z, size x, z, kind, tone, yaw.
func _patches(y: float, rows: Array) -> void:
	for index in rows.size():
		var row: Array = rows[index]
		cold.slab(row[4], Vector3(row[0], y + 0.004 + 0.003 * (index % 4), row[1]), Vector3(row[2], 0.03, row[3]), row[5], row[6])


func _dress_plaza() -> void:
	var y: float = world.GROUND_Y
	_patches(y, [
		[-4.0, -14.2, 3.6, 3.4, "asphalt", BONE.darkened(0.05), 0.0], [-1.0, -11.6, 3.4, 2.4, "concrete", BONE, 0.03], [-6.9, -10.9, 2.4, 1.6, "grate", STEEL.lightened(0.1), 0.0],
		[-3.6, -10.6, 1.3, 1.1, "planks", Color("#a08a70"), 0.18], [-7.9, -14.4, 1.6, 1.9, "concrete", BONE.darkened(0.1), -0.05], [0.2, -13.6, 1.2, 1.6, "plates", PALE, 0.1],
	])
	# The queue line turns from the gate toward the wheel and stops at the fence.
	props.dashes(Vector3(-4.9, y + 0.02, -15.6), Vector3(-4.9, y + 0.02, -12.4))
	props.dashes(Vector3(-4.9, y + 0.02, -12.4), Vector3(1.6, y + 0.02, -11.4))
	props.dashes(Vector3(-3.1, y + 0.02, -15.6), Vector3(-3.1, y + 0.02, -13.6))
	props.dashes(Vector3(-3.1, y + 0.02, -13.6), Vector3(1.6, y + 0.02, -12.6))
	cold.stencil("往摩天輪", Vector3(-1.5, y + 0.03, -12.55), 0.4, PALE, -0.15)
	# A cabin came down on the south edge and was left there; its intercom still works.
	var cabin := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.2), world.WRECK)
	props.wreck(cabin, Props.ENAMEL, "07")
	kit.blocker(cabin.origin + Vector3(0, 0.9, 0), Vector3(1.5, 1.8, 1.3), 0.5, "metal")
	kit.contact(cabin.origin, 2.1, 1.8)
	cold.led(cabin * Vector3(0.36, 0.62, 0.61), Vector3(0.1, 0.1, 0.03), SUN, cabin.basis, 0.5)
	for shard in 9:
		var at := cabin.origin + Vector3(-1.2 + Props.scatter(shard) * 2.6, 0.02, 0.4 + Props.scatter(shard * 3.0) * 0.9 - 1.5 * (shard % 2))
		kit.detail.box(at, Vector3(0.12, 0.01, 0.07), Color("#8fa7b2"), Basis(Vector3.UP, shard * 1.1))
	# Ticket window between the decks, shutter down to the counter.
	var booth := Vector3(0.8, y, -16.2)
	cold.slab("corrugated", booth + Vector3(0, 1.05, 0), Vector3(1.9, 2.1, 1.2), Color("#76848b"))
	cold.slab("panel", booth + Vector3(0, 2.16, 0.12), Vector3(2.2, 0.14, 1.6), PALE.darkened(0.1))
	kit.detail.box(booth + Vector3(0, 1.22, 0.61), Vector3(1.3, 0.8, 0.03), Props.GLASS)
	for slat in 4: kit.detail.box(booth + Vector3(0, 1.58 - slat * 0.1, 0.64), Vector3(1.3, 0.085, 0.03), STEEL.darkened(0.08 * (slat % 2)))
	kit.detail.box(booth + Vector3(0, 0.8, 0.74), Vector3(1.6, 0.07, 0.3), PALE.darkened(0.2))
	cold.led(booth + Vector3(0.0, 1.0, 0.63), Vector3(1.2, 0.05, 0.02), SUN, Basis.IDENTITY, 0.7)
	cold.sign_board(booth + Vector3(0, 2.46, 0.7), "單程 停售", Vector2(1.7, 0.42), DARK, PALE)
	kit.blocker(booth + Vector3(0, 1.0, 0), Vector3(2.0, 2.0, 1.5), 0.0, "paper")
	kit.contact(booth, 2.6, 2.0)
	# Loose things: ticket stubs, screws in chalk, cones, cable.
	for stub in 16:
		var at := Vector3(-6.4 + Props.scatter(stub * 2.0) * 6.6, y + 0.025, -15.4 + Props.scatter(stub * 5.0) * 5.4)
		kit.detail.box(at, Vector3(0.13, 0.006, 0.07), PALE.darkened(0.25 * Props.scatter(stub)), Basis(Vector3.UP, stub * 0.9))
	props.screw(Vector3(-2.5, y + 0.02, -14.7))
	props.screw(Vector3(-6.2, y + 0.02, -9.9))
	_cone(Vector3(-1.3, y, -9.3))
	_cone(Vector3(-4.9, y, -8.9), true)
	props.coil(Vector3(-8.9, y, -10.6), 0.34)
	cold.crate(Vector3(-9.0, y, -14.9), 0.75, Color("#8d8a80"), 0.2)
	cold.barrel(Vector3(-8.9, y, -13.9), STEEL.darkened(0.1))
	# The net for falling screws, slung under the south edge.
	var corners: Array[Vector3] = [Vector3(-7.4, 0.3, -8.35), Vector3(-0.6, 0.3, -8.35), Vector3(-1.2, 0.34, -6.5), Vector3(-6.7, 0.34, -6.5)]
	props.net(corners, 11, 0.12)


func _cone(at: Vector3, tipped := false) -> void:
	var turn := Basis(Vector3.BACK, 1.35) if tipped else Basis.IDENTITY
	var middle := at + Vector3(0, 0.14 if tipped else 0.28, 0)
	kit.detail.box(middle - turn.y * 0.26, Vector3(0.36, 0.04, 0.36), DARK, turn)
	kit.detail.tube(middle, 0.15, 0.03, 0.5, ORANGE, 9, turn)
	kit.detail.tube(middle + turn.y * 0.02, 0.112, 0.085, 0.1, PALE, 9, turn)
	kit.contact(at, 0.5, 0.45)


func _dress_wheel_deck() -> void:
	var y: float = world.GROUND_Y + 0.006
	_patches(y, [
		[5.4, -10.4, 3.0, 2.2, "plates", PALE.darkened(0.05), 0.0], [10.6, -9.4, 2.6, 1.8, "asphalt", BONE, 0.04], [8.0, -7.0, 4.2, 1.5, "grate", STEEL.lightened(0.12), 0.0],
		[14.4, -8.6, 2.4, 2.6, "plates", PALE.darkened(0.12), 0.0], [2.2, -10.6, 2.0, 1.4, "planks", Color("#a08a70"), -0.1], [12.6, -11.9, 1.8, 1.2, "concrete", BONE.darkened(0.12), 0.08],
	])
	# Everything that has come off the wheel is ringed in chalk and billed.
	for spot: Vector2 in [Vector2(6.3, -8.6), Vector2(7.5, -9.7), Vector2(10.9, -8.3), Vector2(12.9, -9.7), Vector2(5.2, -9.4), Vector2(13.4, -7.4), Vector2(9.6, -6.6)]: props.screw(Vector3(spot.x, y + 0.02, spot.y))
	for loose in 10: props.screw(Vector3(5.4 + Props.scatter(loose * 3.3) * 8.6, y + 0.01, -10.6 + Props.scatter(loose * 8.1) * 4.4), false)
	cold.stencil("掉落 1 顆 罰 1000", Vector3(11.6, y + 0.03, -10.55), 0.34, PALE)
	# Two cabins taken down before anyone counted, stacked in the corner.
	props.wreck(Transform3D(Basis(Vector3.UP, 0.25), Vector3(1.1, y, -6.15)), Props.FADED, "11", false)
	props.wreck(Transform3D(Basis(Vector3.UP, -0.35) * Basis(Vector3.RIGHT, 1.35), Vector3(-0.3, y + 0.62, -7.0)), Props.ENAMEL.darkened(0.2), "")
	kit.blocker(Vector3(0.6, 1.0, -6.4), Vector3(2.6, 2.0, 1.6), 0.0, "metal")
	kit.contact(Vector3(0.7, y, -6.4), 3.4, 2.4)
	cold.barrel(Vector3(16.6, y, -7.2), ORANGE.darkened(0.25))
	cold.barrel(Vector3(16.9, y, -8.0), STEEL)
	cold.crate(Vector3(2.0, y, -5.6), 0.6, Color("#8d8a80"), 0.5)
	# Spare ties, still on their trolley.
	for wheel_x: float in [15.9, 17.0]: kit.detail.tube(Vector3(wheel_x, y + 0.16, -13.0), 0.16, 0.16, 0.5, DARK, 10, Basis(Vector3.RIGHT, PI * 0.5))
	cold.slab("planks", Vector3(16.4, y + 0.36, -13.0), Vector3(1.7, 0.1, 0.7), Color("#8d8274"))
	for rod in 4: kit.detail.tube(Vector3(16.4, y + 0.48 + 0.08 * (rod / 3), -13.2 + rod * 0.13), 0.05, 0.05, 2.1, Props.RIM.darkened(0.1 * rod), 6, Basis(Vector3.BACK, PI * 0.5))
	_cone(Vector3(4.7, y, -12.9))
	_cone(Vector3(13.5, y, -12.6))
	_cone(Vector3(10.2, y, -5.9), true)


func _dress_isles() -> void:
	# First platform: the air plant. Its fan turns in sky_life.
	var y: float = world.pad("isle1").y
	_patches(y, [
		[-11.5, -4.0, 2.4, 1.8, "grate", STEEL.lightened(0.12), 0.0], [-13.9, -4.0, 1.7, 1.3, "concrete", BONE.darkened(0.08), 0.06], [-10.2, -6.6, 1.8, 1.6, "asphalt", BONE, -0.04],
	])
	var plant: Vector3 = world.FILTER
	cold.slab("panel", plant + Vector3(0, 0.95, -0.35), Vector3(2.2, 1.9, 0.9), Color("#8c999d"))
	cold.slab("panel", plant + Vector3(0, 1.98, -0.35), Vector3(2.4, 0.16, 1.1), DARK.lightened(0.15))
	structure.tube(plant + Vector3(0, 0.98, 0.16), 0.84, 0.84, 0.2, DARK, 20, Basis(Vector3.RIGHT, PI * 0.5))
	cold.sign_board(plant + Vector3(0, 2.28, 0.0), "空氣不佳 請勿深呼吸", Vector2(2.5, 0.4), DARK, PALE)
	var duct: Array[Vector3] = [plant + Vector3(1.1, 0.5, -0.4), plant + Vector3(1.9, 0.5, -0.4), plant + Vector3(1.9, -0.7, -0.4)]
	cold.pipe(duct, 0.16, STEEL)
	kit.blocker(plant + Vector3(0, 1.0, -0.2), Vector3(2.4, 2.0, 1.2), 0.0, "steam")
	kit.contact(plant, 3.0, 2.0)
	props.coil(Vector3(-9.4, y, -7.0), 0.4, ORANGE.darkened(0.3))
	cold.barrel(Vector3(-15.6, y, -3.4), STEEL.darkened(0.15))
	props.screw(Vector3(-10.9, y + 0.02, -3.4))
	_cone(Vector3(-8.9, y, -6.0))
	# Second: the balloon's winch and the samples it brings up.
	y = world.pad("isle2").y
	_patches(y, [
		[-16.8, 1.7, 2.6, 2.2, "concrete", BONE, 0.0], [-15.2, 3.6, 2.0, 1.4, "planks", Color("#9c8c76"), 0.08], [-18.6, 3.0, 1.5, 1.9, "plates", PALE.darkened(0.1), 0.0],
	])
	var stake: Vector3 = world.BALLOON
	cold.slab("concrete", stake + Vector3(0, 0.12, 0), Vector3(0.9, 0.24, 0.8), BONE.darkened(0.1))
	kit.detail.tube(stake + Vector3(0, 0.55, 0), 0.24, 0.24, 0.62, ORANGE.darkened(0.15), 12, Basis(Vector3.BACK, PI * 0.5))
	for flange: float in [-0.36, 0.36]: kit.detail.tube(stake + Vector3(flange, 0.55, 0), 0.38, 0.38, 0.06, STEEL.darkened(0.2), 12, Basis(Vector3.BACK, PI * 0.5))
	props.coil(stake + Vector3(0.95, 0, 0.35), 0.32, DARK)
	kit.blocker(stake + Vector3(0.3, 1.0, 0.1), Vector3(1.6, 2.0, 1.3), 0.0, "rope")
	for bottle: Vector2 in [Vector2(-19.5, 0.1), Vector2(-19.1, -0.15), Vector2(-19.75, 0.6)]: props.bottle(Vector3(bottle.x, y, bottle.y), STEEL.lightened(0.1 * Props.scatter(bottle.x)))
	var rack := Vector3(-19.4, y, 3.7)
	cold.slab("planks", rack + Vector3(0, 0.72, 0), Vector3(0.7, 0.07, 1.7), Color("#8d8274"))
	for leg: Vector2 in [Vector2(-0.28, -0.75), Vector2(0.28, -0.75), Vector2(-0.28, 0.75), Vector2(0.28, 0.75)]: kit.detail.box(rack + Vector3(leg.x, 0.36, leg.y), Vector3(0.06, 0.72, 0.06), STEEL.darkened(0.2))
	# Seven years of air, one jar a year, each darker than the last.
	for jar in 7:
		kit.detail.tube(rack + Vector3(0.05, 0.89, -0.68 + jar * 0.22), 0.08, 0.08, 0.26, Color("#b8c2c2").lerp(Color("#22282b"), jar / 6.0), 9)
		kit.detail.tube(rack + Vector3(0.05, 1.04, -0.68 + jar * 0.22), 0.085, 0.085, 0.04, ORANGE, 9)
	# Third: where the maintenance man lives between shifts.
	y = world.pad("isle3").y
	_patches(y, [
		[-7.2, 4.7, 3.0, 1.6, "planks", Color("#9c8c76"), 0.03], [-9.6, 3.6, 1.6, 2.0, "concrete", BONE.darkened(0.05), 0.0], [-5.2, 4.6, 1.5, 1.3, "grate", STEEL.lightened(0.12), 0.0],
	])
	var hut := Vector3(-5.0, y, 0.75)
	cold.slab("corrugated", hut + Vector3(0, 0.8, -0.35), Vector3(2.0, 1.6, 0.1), Color("#7d8a90"))
	cold.slab("corrugated", hut + Vector3(0, 1.62, 0.1), Vector3(2.2, 0.08, 1.2), Color("#87939a"))
	for x: float in [-0.95, 0.95]: kit.detail.tube(hut + Vector3(x, 0.8, 0.6), 0.04, 0.04, 1.6, STEEL.darkened(0.2), 6)
	cold.slab("planks", hut + Vector3(-0.1, 0.22, 0.05), Vector3(1.6, 0.14, 0.6), Color("#8d8274"))
	kit.detail.box(hut + Vector3(-0.1, 0.33, 0.05), Vector3(1.5, 0.1, 0.55), Color("#6d7f88"))
	kit.detail.box(hut + Vector3(-0.68, 0.42, 0.05), Vector3(0.34, 0.12, 0.4), PALE)
	cold.led(hut + Vector3(0.75, 1.3, 0.35), Vector3(0.12, 0.16, 0.12), SUN)
	# Fines, pinned up in the order they came.
	for slip in 11: kit.detail.box(hut + Vector3(-0.85 + (slip % 6) * 0.31, 1.32 - 0.3 * (slip / 6), -0.28), Vector3(0.2, 0.24, 0.012), PALE.darkened(0.2 * Props.scatter(slip)), Basis(Vector3.BACK, (Props.scatter(slip * 2.0) - 0.5) * 0.3))
	kit.blocker(hut + Vector3(0, 0.9, 0), Vector3(2.0, 1.8, 0.9), 0.0, "metal")
	kit.contact(hut, 2.6, 1.7)
	cold.crate(Vector3(-10.7, y, 5.4), 0.6, Color("#8d8a80"), 0.4)
	props.screw(Vector3(-5.9, y + 0.02, 5.2))
	# Fourth: the davit that fishes in the smog. Its basket hangs in sky_life.
	y = world.pad("isle4").y
	_patches(y, [
		[1.9, 7.6, 2.2, 1.6, "grate", STEEL.lightened(0.12), 0.0], [-0.9, 6.6, 1.5, 2.2, "concrete", BONE.darkened(0.05), 0.04],
	])
	var davit: Vector3 = world.WINCH
	var arm := ColdKit._facing(Vector3(1.24, 0, -0.64))
	kit.detail.tube(davit + Vector3(0, 0.9, 0), 0.1, 0.08, 1.8, ORANGE.darkened(0.1), 9)
	cold.slab("plates", davit + Vector3(0, 0.08, 0), Vector3(0.7, 0.16, 0.7), STEEL.darkened(0.2))
	kit.detail.box(davit + Vector3(0.62, 1.78, -0.32), Vector3(1.6, 0.12, 0.12), ORANGE.darkened(0.1), arm)
	kit.detail.box(davit + Vector3(0.4, 1.45, -0.2), Vector3(0.95, 0.08, 0.08), ORANGE.darkened(0.25), arm * Basis(Vector3.BACK, 0.8))
	kit.blocker(davit + Vector3(0, 0.9, 0), Vector3(0.6, 1.8, 0.6), 0.0, "rope")
	# What it has brought up so far.
	for shoe in 5:
		var at := Vector3(-1.95 + (shoe % 3) * 0.3, y, 8.0 + 0.36 * (shoe / 3))
		kit.detail.box(at + Vector3(0, 0.05, 0), Vector3(0.12, 0.1, 0.27), [DARK, Color("#6b5a4c"), Color("#7f8e95")][shoe % 3], Basis(Vector3.UP, (Props.scatter(shoe) - 0.5) * 0.5))
	cold.sign_board(Vector3(-1.7, y + 0.55, 8.75), "失物 單隻", Vector2(0.95, 0.3), DARK, PALE)


## The tops of buildings: tanks, vents, washing, and the park's own billboard.
func _build_roofs() -> void:
	for row: Array in ROOFS: props.roof(Vector2(row[0], row[1]), Vector2(row[2], row[3]), row[4], BONE.darkened(0.06), row[5])
	# North-west: the billboard roof.
	var top := 1.15
	var sign_at := Vector3(-14.1, top + 2.0, -13.4)
	for x: float in [-2.5, 0.0, 2.5]:
		kit.detail.box(sign_at + Vector3(x, -0.65, -0.12), Vector3(0.12, 2.7, 0.12), STEEL.darkened(0.2))
		kit.detail.box(sign_at + Vector3(x, -0.95, -0.75), Vector3(0.09, 2.6, 0.09), STEEL.darkened(0.35), Basis(Vector3.RIGHT, 0.5))
	cold.slab("corrugated", sign_at, Vector3(5.6, 1.25, 0.12), Color("#5f6d75"))
	var name_sign := cold.sign_board(sign_at + Vector3(0, 0, 0.1), "雲端遊樂場", Vector2(5.3, 1.05), DARK, SUN.lightened(0.2))
	name_sign.name = "SkyParkSign"
	cold.neon_frame(sign_at + Vector3(0, 0, 0.18), Vector2(5.4, 1.12), SUN, 0.0, 0.8)
	cold.barrel(Vector3(-18.6, top, -14.6), RUST)
	cold.drum("plates", Vector3(-18.4, top + 0.95, -12.6), 1.5, 1.5, PALE.darkened(0.1))
	for leg: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]: kit.detail.box(Vector3(-18.4 + leg.x, top + 0.1, -12.6 + leg.y), Vector3(0.1, 0.4, 0.1), RUST)
	cold.taper("plates", Vector3(-18.4, top + 1.7, -12.6), 1.6, 0.4, STEEL)
	cold.vent(Vector3(-16.3, top + 0.4, -11.7), 0.0, 0.8, BONE.darkened(0.12))
	cold.vent(Vector3(-15.1, top + 0.4, -11.7), 0.0, 0.8, BONE.darkened(0.2))
	# The survey mast: the only thing here as tall as the wheel.
	props.lattice(Vector3(-20.6, world.SMOG_Y, -10.4), 9.0, 0.62, STEEL.darkened(0.1))
	for band in 3: kit.detail.box(Vector3(-20.6, 1.4 + band * 2.6, -10.4), Vector3(0.68, 0.9, 0.68), ORANGE.darkened(0.15) if band % 2 == 0 else PALE.darkened(0.15))
	cold.led(Vector3(-20.6, 3.35, -10.0), Vector3(0.2, 0.2, 0.2), SUN, Basis.IDENTITY, 0.3)
	# Between the platforms: washing on a roof nobody can get to.
	top = 0.62
	cold.vent(Vector3(-6.1, top + 0.3, -4.9), 0.0, 0.6, BONE.darkened(0.15))
	for post: float in [-5.4, -2.9]: kit.detail.box(Vector3(post, top + 0.55, -4.6), Vector3(0.05, 1.1, 0.05), STEEL.darkened(0.2))
	cold.cable(Vector3(-5.4, top + 1.08, -4.6), Vector3(-2.9, top + 1.08, -4.6), 0.06, 0.02, PALE)
	for cloth in 4: _flags().add(Vector3(-5.05 + cloth * 0.55, top + 1.05, -4.58), Vector3(0.42, 0.5, 1.0), _downwind(), [PALE, Color("#7d8f99"), ORANGE.darkened(0.1), PALE.darkened(0.2)][cloth])
	kit.detail.box(Vector3(-3.4, top + 0.12, -3.7), Vector3(1.0, 0.16, 0.7), DARK)
	cold.led(Vector3(-3.4, top + 0.21, -3.7), Vector3(0.8, 0.02, 0.5), SUN.darkened(0.3), Basis.IDENTITY, 0.8)
	# East, by the stair: a lift house with its door open on nothing.
	cold.slab("concrete", Vector3(20.2, 2.7, 1.8), Vector3(1.7, 1.6, 1.7), BONE)
	kit.detail.box(Vector3(19.34, 2.55, 1.9), Vector3(0.03, 1.2, 0.8), Props.GLASS)
	cold.led(Vector3(19.3, 3.25, 1.9), Vector3(0.03, 0.08, 0.5), SUN, Basis.IDENTITY, 0.5)
	cold.vent(Vector3(20.0, 2.3, 4.9), 0.0, 0.8, BONE.darkened(0.15))
	# South, low: a tank and a ladder down into the grey.
	cold.drum("plates", Vector3(3.6, 1.55, 13.8), 1.5, 1.0, PALE.darkened(0.12))
	cold.ladder(Vector3(2.2, -0.2, 16.06), 1.3, 0.0, RUST)
	cold.vent(Vector3(2.0, 1.4, 15.2), 0.0, 0.7, BONE.darkened(0.12))
	props.lattice(Vector3(20.4, 0.8, -12.8), 3.6, 0.5, STEEL.darkened(0.1))
	cold.led(Vector3(20.4, 4.5, -12.8), Vector3(0.18, 0.18, 0.18), SUN, Basis.IDENTITY, 0.35)


## Kites that carry filters instead of flying: the mast, the reels along the
## south rail, spare frames on a rack, an arrow in the boards that shows the wind.
func _dress_kite_terrace() -> void:
	var deck: Dictionary = world.pad("kite")
	var y: float = deck.y
	_patches(y, [
		[-12.2, 12.4, 3.4, 2.8, "plates", PALE.darkened(0.12), 0.0], [-16.8, 14.6, 2.0, 1.6, "grate", STEEL.lightened(0.1), 0.05], [-8.2, 14.2, 2.4, 1.8, "concrete", BONE.darkened(0.06), -0.04],
		[-9.6, 9.6, 2.2, 1.6, "grate", STEEL.lightened(0.12), 0.0], [-15.6, 9.6, 1.8, 1.4, "concrete", BONE, 0.07],
	])
	var mast: Vector3 = world.MAST
	cold.slab("concrete", mast + Vector3(0, 0.16, 0), Vector3(0.9, 0.32, 0.9), BONE)
	props.lattice(mast + Vector3(0, 0.3, 0), 5.0, 0.4, STEEL)
	for level in 3: _flags().add(mast + Vector3(0.2, 2.3 + level * 0.85, 0.05), Vector3(1.0, 0.5, 1.0), _downwind(), [ORANGE, PALE.darkened(0.15), Props.FADED][level])
	_windsock(mast + Vector3(0, 5.2, 0))
	cold.led(mast + Vector3(0, 5.42, 0), Vector3(0.14, 0.14, 0.14), SUN, Basis.IDENTITY, 0.4)
	kit.blocker(mast + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.9), 0.0, "rope")
	# The arrow in the floor, painted over more than once.
	var middle := Vector3(-12.0, y + 0.028, 12.6)
	var flat := _downwind()
	kit.detail.box(middle, Vector3(2.4, 0.01, 0.2), ORANGE, flat)
	for wing: float in [-1.0, 1.0]: kit.detail.box(middle + flat * Vector3(1.0, 0, wing * 0.22), Vector3(0.75, 0.01, 0.19), ORANGE, flat * Basis(Vector3.UP, wing * 0.7))
	kit.detail.box(middle + flat * Vector3(-0.2, -0.002, 0.12), Vector3(2.2, 0.008, 0.14), PALE.darkened(0.25), flat * Basis(Vector3.UP, 0.08))
	cold.stencil("只出不進", middle + Vector3(0.1, 0.0, 0.95), 0.34, PALE)
	# Reels along the south edge where the kite lines start.
	var reach: Vector2 = deck.radius
	var centre: Vector2 = deck.centre
	var side_on := Basis(Vector3.BACK, PI * 0.5)
	for index in REELS.size():
		var x: float = REELS[index]
		var z := centre.y + reach.y * sqrt(maxf(0.0, 1.0 - pow((x - centre.x) / reach.x, 2.0))) - 0.35
		var reel := Vector3(x, y, z)
		kit.detail.box(reel + Vector3(0, 0.4, 0), Vector3(0.16, 0.8, 0.16), STEEL.darkened(0.25))
		for flange: float in [-0.09, 0.09]: kit.detail.tube(reel + Vector3(flange, 0.78, 0.05), 0.23, 0.23, 0.03, ORANGE.darkened(0.1), 12, side_on)
		kit.detail.tube(reel + Vector3(0, 0.78, 0.05), 0.14, 0.14, 0.16, PALE.darkened(0.2), 10, side_on)
		kite_reels.append(reel + Vector3(0, 0.9, 0.05))
		kit.blocker(reel + Vector3(0, 1.0, 0), Vector3(0.4, 2.0, 0.4), 0.0, "rope")
	# Spare kites on a rack, and filters waiting to go up.
	var rack := Vector3(-18.6, y, 9.6)
	kit.detail.box(rack + Vector3(0, 0.95, 0), Vector3(1.7, 0.07, 0.07), STEEL.darkened(0.2))
	for x: float in [-0.8, 0.8]: kit.detail.box(rack + Vector3(x, 0.48, 0), Vector3(0.07, 0.96, 0.07), STEEL.darkened(0.2))
	for frame in 3:
		structure.box(rack + Vector3(-0.5 + frame * 0.5, 0.55, 0.12 + frame * 0.05), Vector3(0.62, 0.62, 0.02), [PALE, Props.FADED, PALE.darkened(0.2)][frame], Basis(Vector3.RIGHT, -0.25) * Basis(Vector3.BACK, PI * 0.25))
	for can in 6: kit.detail.tube(Vector3(-5.5 + (can % 3) * 0.32, y + 0.14 + 0.28 * (can / 3), 9.5 + 0.1 * (can % 2)), 0.14, 0.14, 0.27, STEEL if can % 2 else PALE.darkened(0.15), 10)
	var horn: Vector3 = world.SIREN
	kit.detail.tube(horn + Vector3(0, 0.55, 0), 0.05, 0.07, 1.1, STEEL.darkened(0.2), 7)
	structure.tube(horn + Vector3(0, 1.25, 0.05), 0.2, 0.2, 0.34, ORANGE, 14, Basis(Vector3.RIGHT, PI * 0.5))
	structure.tube(horn + Vector3(0, 1.25, 0.3), 0.27, 0.2, 0.2, ORANGE.darkened(0.2), 14, Basis(Vector3.RIGHT, -PI * 0.5))
	kit.blocker(horn + Vector3(0, 0.9, 0), Vector3(0.5, 1.8, 0.5), 0.0, "bell")
	kit.contact(horn, 0.7, 0.6)


## A striped windsock on a swivel, its mouth to the wind and its tail downwind.
func _windsock(at: Vector3) -> void:
	kit.batch("sky-socks", _sock_mesh(), flag_material).add(at, Vector3.ONE * 1.25, _downwind(), Color.WHITE)
	kit.detail.tube(at, 0.05, 0.05, 0.3, DARK, 6)


## A cone of cloth along +X: five stripes, free toward its tail.
func _sock_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 8
	const RINGS := 5
	for ring in RINGS:
		var t0 := float(ring) / float(RINGS)
		var t1 := float(ring + 1) / float(RINGS)
		var tone := (ORANGE if ring % 2 == 0 else PALE).srgb_to_linear()
		for side in SIDES:
			var a0 := TAU * float(side) / float(SIDES)
			var a1 := TAU * float(side + 1) / float(SIDES)
			for corner: Array in [[t0, a0], [t1, a0], [t1, a1], [t0, a0], [t1, a1], [t0, a1]]:
				var t: float = corner[0]
				var radius := lerpf(0.26, 0.12, t)
				var direction := Vector3(0, cos(corner[1]), sin(corner[1]))
				tool.set_color(tone)
				tool.set_normal(direction)
				tool.set_uv(Vector2(t, 0))
				tool.set_uv2(Vector2(t, 0))
				tool.add_vertex(Vector3(t * 1.3, direction.y * radius - t * 0.15, direction.z * radius))
	return tool.commit()


## The souvenir picture: a cabin with its back sawn off, so whoever stands here
## has nothing behind them but the drop.
func _dress_photo_point() -> void:
	var y: float = world.pad("photo").y
	_patches(y, [
		[10.8, 9.8, 3.6, 1.7, "concrete", BONE, 0.0], [8.0, 12.9, 2.6, 1.6, "grate", STEEL.lightened(0.12), 0.0], [13.3, 13.4, 2.4, 1.7, "planks", Color("#9c8c76"), 0.05],
		[14.6, 9.6, 2.2, 1.9, "plates", PALE.darkened(0.14), 0.0], [6.4, 10.6, 1.4, 1.8, "asphalt", BONE, 0.0],
	])
	var frame: Vector3 = world.FRAME
	const WIDTH := 3.3
	cold.slab("panel", frame + Vector3(0, 0.34, -0.1), Vector3(WIDTH, 0.6, 0.16), ORANGE)
	kit.detail.box(frame + Vector3(0, 0.66, -0.1), Vector3(WIDTH + 0.1, 0.08, 0.24), PALE.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		cold.slab("panel", frame + Vector3(side * WIDTH * 0.5, 0.34, 0.12), Vector3(0.14, 0.6, 0.6), ORANGE.darkened(0.12))
		cold.slab("panel", frame + Vector3(side * WIDTH * 0.5, 1.45, -0.02), Vector3(0.18, 1.7, 0.22), ORANGE.darkened(0.08))
	for x: float in [-0.55, 0.55]: kit.detail.box(frame + Vector3(x, 1.45, -0.1), Vector3(0.07, 1.6, 0.07), ORANGE.darkened(0.2))
	cold.slab("panel", frame + Vector3(0, 2.34, 0.06), Vector3(WIDTH + 0.5, 0.2, 0.9), PALE)
	cold.slab("panel", frame + Vector3(0, 2.5, 0.0), Vector3(WIDTH - 0.5, 0.14, 0.6), PALE.darkened(0.14))
	for light in 9: cold.led(frame + Vector3(-1.5 + light * 0.375, 2.24, 0.5), Vector3(0.09, 0.09, 0.05), SUN, Basis.IDENTITY, 1.0 if light % 4 else 0.3)
	var title := cold.sign_board(frame + Vector3(0, 2.86, 0.12), "雲霄攝影點", Vector2(2.7, 0.5), DARK, SUN.lightened(0.2))
	title.name = "SkyPhotoSign"
	cold.stencil("後退一步", frame + Vector3(0, 0.03, 1.05), 0.34, ORANGE)
	kit.blocker(frame + Vector3(0, 1.0, 0), Vector3(WIDTH + 0.6, 2.0, 0.6), 0.0, "paper")
	kit.contact(frame, 4.2, 1.2)
	kit.lamp_light(frame + Vector3(0, 2.1, 1.3), 6.5, Color("#ffb070"))
	# The camera that takes it, on its tripod.
	var tripod := Vector3(8.2, y, 8.6)
	var head := tripod + Vector3(0, 1.3, 0)
	for leg in 3:
		var angle := TAU * float(leg) / 3.0 + 0.3
		var foot := tripod + Vector3(cos(angle) * 0.38, 0, sin(angle) * 0.38)
		kit.detail.tube((foot + head) * 0.5, 0.03, 0.03, foot.distance_to(head), STEEL.darkened(0.2), 5, ColdKit._along(head - foot))
	kit.detail.box(tripod + Vector3(0, 1.48, 0), Vector3(0.46, 0.32, 0.34), DARK, Basis(Vector3.UP, -0.9))
	kit.detail.tube(tripod + Vector3(0.14, 1.48, -0.12), 0.11, 0.09, 0.22, STEEL, 8, Basis(Vector3.UP, -0.9) * Basis(Vector3.RIGHT, PI * 0.5))
	cold.led(tripod + Vector3(-0.1, 1.68, 0.05), Vector3(0.07, 0.07, 0.07), SUN, Basis.IDENTITY, 0.4)
	kit.blocker(tripod + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.9), 0.0, "metal")
	# The coin telescope, jammed on one bearing; its barrel is in sky_life.
	var scope: Vector3 = world.SCOPE
	kit.detail.tube(scope + Vector3(0, 0.06, 0), 0.26, 0.24, 0.12, STEEL.darkened(0.25), 12)
	kit.detail.tube(scope + Vector3(0, 0.62, 0), 0.08, 0.07, 1.1, STEEL, 8)
	kit.blocker(scope + Vector3(0, 0.9, 0), Vector3(0.55, 1.8, 0.55), 0.0, "glass")
	kit.contact(scope, 0.8, 0.7)
	# Wrist tags tied along the west rail. The staff say the wind brings them.
	for tag in 26:
		var at := Vector3(5.45 + 0.02 * (tag % 3), y + 0.88 - 0.2 * (tag % 2), 10.2 + tag * 0.12)
		_flags().add(at, Vector3(0.2, 0.09, 1.0), _downwind(), PALE if tag % 5 else ORANGE)
	# Shoes, side by side, facing the rail.
	for pair in 3:
		for foot: float in [-0.08, 0.08]: kit.detail.box(Vector3(12.0 + pair * 0.75 + foot, y + 0.05, 15.1), Vector3(0.11, 0.1, 0.26), [DARK, Color("#7a6a5c"), PALE.darkened(0.2)][pair])
	props.coil(Vector3(16.2, y, 14.0), 0.36, ORANGE.darkened(0.3))
	cold.crate(Vector3(6.3, y, 14.7), 0.7, Color("#8d8a80"), 0.3)
	_cone(Vector3(16.6, y, 9.0))


# --- Signs, lamps, sites, shore ---------------------------------------------------

func _build_signposts() -> void:
	for spec: Array in SIGNPOSTS:
		var at := Vector3(float(spec[1]), 0, float(spec[2]))
		at.y = world.floor_height(Vector2(at.x, at.z))
		cold.slab("concrete", at + Vector3(0, 0.09, 0), Vector3(0.36, 0.18, 0.36), BONE.darkened(0.1))
		kit.detail.tube(at + Vector3(0, 0.95, 0), 0.05, 0.045, 1.8, STEEL.darkened(0.1), 6)
		var text: String = world._area_label(String(spec[0]))
		var width := 0.42 + 0.27 * text.length()
		var title := cold.sign_board(at + Vector3(0, 1.72, 0.07), text, Vector2(width, 0.42), DARK, PALE)
		kit.detail.box(at + Vector3(0, 1.46, 0.09), Vector3(width, 0.05, 0.03), ORANGE)
		title.name = "SkySignpost_" + String(spec[0])
		kit.blocker(at + Vector3(0, 1.0, 0), Vector3(0.45, 2.0, 0.45), 0.0, "sign")
	for index in LAMP_POSTS.size():
		var spot := LAMP_POSTS[index]
		var foot := Vector3(spot.x, world.floor_height(spot), spot.y)
		cold.work_lamp(foot, 2.9, Color("#ffa257"), LAMP_YAWS[index], 7.5)
		cold.pool(foot + Basis(Vector3.UP, LAMP_YAWS[index]) * Vector3(0, 0, 0.8), 1.9, SUN, 0.34)
		kit.blocker(foot + Vector3(0, 1.0, 0), Vector3(0.4, 2.0, 0.4), 0.0, "sign")


## On the island the park dresses its own stretch of beach (see DistrictSites
## "shore"): loose pairs of rocks on the sand, sleeping with the park.
func _build_shore() -> void:
	if world.embedded_in == null: return
	var origin := Vector2(world.position.x, world.position.z)
	var travelled := 0.0
	var coast := IslandShape.coast()
	var pair := 0
	for index in coast.size():
		var here := coast[index]
		var next := coast[(index + 1) % coast.size()]
		travelled += here.distance_to(next)
		if travelled < 15.0 or IslandShape.DistrictSites.distance(world.district, here) > IslandShape.DistrictSites.BAND: continue
		travelled = 0.0
		var along := (next - here).normalized()
		var inland := IslandShape.inland_direction(here)
		for rock in 1 + pair % 2:
			var spot := here + inland * (1.3 + 0.2 * float(rock)) + along * (float(rock) - 0.5) * 1.1
			if IslandShape.distance_to_coast(spot) < 0.6 or IslandShape.lawn_inset(spot) > -0.3: continue
			var local := spot - origin
			kit.billboard("rocks", Vector3(local.x, world.IslandLayout.BEACH_TOP_Y - 0.03, local.y), 0.75 + 0.25 * fposmod(float(pair) * 0.37, 1.0))
		pair += 1


## Kept stand sites: a crate under a grey sheet, roped down, and a "準備中" tag.
func _build_sites() -> void:
	var index := 0
	for site: Dictionary in world.open_sites():
		var at: Vector3 = site.stand
		var turn := (fposmod(float(index) * 0.618, 1.0) - 0.5) * 0.3
		cold.slab("planks", at + Vector3(0, 0.06, 0), Vector3(1.4, 0.12, 0.9), Color("#8d8a80"), turn)
		cold.slab("corrugated", at + Vector3(0, 0.6, 0), Vector3(1.26, 0.96, 0.8), Color("#6f7d85"), turn)
		var tag := at + Basis(Vector3.UP, turn) * Vector3(-0.45, 0, 0.62)
		kit.detail.box(tag + Vector3(0, 0.36, 0), Vector3(0.05, 0.72, 0.05), STEEL)
		kit.detail.box(tag + Vector3(0, 0.78, 0), Vector3(0.6, 0.3, 0.05), PALE)
		site_tags.append(world.StandSites.tag(world, tag + Vector3(0, 0.78, 0.08), DARK, PALE))
		kit.blocker(at + Vector3(0, 1.0, 0), world.ArcadeStands.FOOTPRINT)
		index += 1
