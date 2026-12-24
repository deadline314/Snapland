extends Node3D
## The island beyond the upkeep line: the stop-work line itself, the dead power
## grid along the roads, and the things people left beside them. Placed along the
## walkway tables, so moving a road moves its clutter. Everything still is merged
## per sector; only what a visitor can press has nodes of its own (see
## outskirts_curios.gd).

const IslandLayout := preload("res://game/world/island_layout.gd")
const IslandShape := preload("res://game/world/island_shape.gd")
const IslandScenery := preload("res://game/world/island_scenery.gd")
const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/outskirts_props.gd")
const Curios := preload("res://game/world/outskirts_curios.gd")
const JobCorners := preload("res://game/world/job_corners.gd")

## The plaza the park still pays for: centre and the radius where upkeep stops.
const UPKEEP_CENTER := IslandScenery.UPKEEP_CENTER
const LINE_RADIUS := 43.0
const WILD_RADIUS := IslandScenery.WILD_RADIUS
const SECTOR := 64.0
const STEP := 7.5
const POLE_STEP := 15.0
const POLE_HEIGHT := 5.4
const TREE_CELL := 4.0
## Walkways too narrow or too close to a district's own dressing for clutter.
const BARE_PATHS := ["cinema", "theatre", "wind-terrace", "lookout-deck"]

var world: Node3D
var curios: Curios
var _kits: Dictionary = {}
var _trees: Dictionary = {}
var _taken: Array[Vector3] = []


func build(owner_world: Node3D) -> void:
	world = owner_world
	for site in IslandScenery._tree_sites():
		var cell := Vector2i((Vector2(site.x, site.y) / TREE_CELL).floor())
		if not _trees.has(cell): _trees[cell] = PackedVector2Array()
		_trees[cell].append(Vector2(site.x, site.y))
	curios = Curios.new()
	curios.name = "RoadCurios"
	add_child(curios)
	# What can be pressed picks its place first; clutter fills what is left.
	curios.build(self)
	var corners := JobCorners.new()
	corners.name = "JobCorners"
	add_child(corners)
	corners.build(self)
	_build_line()
	for path in IslandLayout.paths():
		if path.id in BARE_PATHS: continue
		if path.surface == "paving": _string_poles(path)
		_line_road(path)
	for sector: Vector2i in _kits: (_kits[sector] as ColdKit).kit.commit()
	_kits.clear()
	_trees.clear()


## Bulbs and lanterns follow the island's lamps.
func set_lamplight(level: float) -> void:
	var lanterns := world.material_cache.get("scenery-glow") as StandardMaterial3D
	if lanterns != null: lanterns.emission_energy_multiplier = level * 2.6


## The kit that owns this ground.
func cold(at: Vector3) -> ColdKit:
	var sector := Vector2i((Vector2(at.x, at.z) / SECTOR).floor())
	if not _kits.has(sector):
		var kit := Kit.new(world)
		kit.share_body = true
		_kits[sector] = ColdKit.new(kit)
	return _kits[sector]


static func beyond_upkeep(spot: Vector2, margin := 0.0) -> bool:
	return spot.distance_to(UPKEEP_CENTER) > WILD_RADIUS + margin


## A free place beside a walkway, `reach` metres from its edge, near `metres`
## along it. Slides along the road, then crosses it, before giving up (INF).
func seat(path_id: String, metres: float, side: float, reach: float, radius: float) -> Vector3:
	for path in IslandLayout.paths():
		if path.id == path_id: return _seat_on(path, metres, side, reach, radius, true)
	push_warning("Outskirts: no walkway named %s." % path_id)
	return Vector3.INF


func claim(at: Vector3, radius: float) -> void:
	_taken.append(Vector3(at.x, at.z, radius))


func _seat_on(path: Dictionary, metres: float, side: float, reach: float, radius: float, may_cross: bool) -> Vector3:
	var line: PackedVector2Array = path.line
	for across: float in ([side, -side] if may_cross else [side]):
		for shift: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5, 6.5, -6.5, 9.0, -9.0]:
			var here := _along(line, metres + shift)
			if here.is_empty(): continue
			var spot: Vector2 = here.at + (here.way as Vector2).orthogonal() * across * (float(path.width) * 0.5 + reach)
			if is_free(spot, radius): return Vector3(spot.x, ground_y(spot), spot.y)
	return Vector3.INF


static func ground_y(spot: Vector2) -> float:
	return IslandLayout.LAWN_Y if IslandShape.lawn_inset(spot) > 0.0 else IslandLayout.BEACH_TOP_Y


func is_free(spot: Vector2, radius: float) -> bool:
	if not IslandShape.contains(spot, maxf(1.2, radius)): return false
	if IslandLayout.on_path(spot, minf(radius, 2.0)) or IslandLayout.keeps_clear(spot, radius - 0.6): return false
	if IslandLayout.district_surface_y(spot) >= 0.0 or IslandLayout.DistrictSites.claims(spot, radius): return false
	for other in _taken:
		if spot.distance_squared_to(Vector2(other.x, other.y)) < (other.z + radius) * (other.z + radius): return false
	var cell := Vector2i((spot / TREE_CELL).floor())
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for tree: Vector2 in _trees.get(cell + Vector2i(x, y), PackedVector2Array()):
				if spot.distance_squared_to(tree) < (radius + 0.7) * (radius + 0.7): return false
	return true


## Point and heading `metres` along a line; empty beyond its ends.
static func _along(line: PackedVector2Array, metres: float) -> Dictionary:
	if metres < 0.0: return {}
	var left := metres
	for index in line.size() - 1:
		var length := line[index].distance_to(line[index + 1])
		if left <= length and length > 0.001:
			return {"at": line[index].lerp(line[index + 1], left / length), "way": (line[index + 1] - line[index]) / length}
		left -= length
	return {}


static func _length(line: PackedVector2Array) -> float:
	var total := 0.0
	for index in line.size() - 1: total += line[index].distance_to(line[index + 1])
	return total


# --- The line where the money stops ----------------------------------------------

func _build_line() -> void:
	for path in IslandLayout.paths():
		if path.id in BARE_PATHS: continue
		var line: PackedVector2Array = path.line
		var walked := 0.0
		for index in line.size() - 1:
			var here := line[index].distance_to(UPKEEP_CENTER)
			var next := line[index + 1].distance_to(UPKEEP_CENTER)
			if (here - LINE_RADIUS) * (next - LINE_RADIUS) < 0.0: _build_checkpoint(path, walked)
			walked += line[index].distance_to(line[index + 1])


## A gap in a concrete line: barriers, tape, a cut power duct and a notice.
func _build_checkpoint(path: Dictionary, metres: float) -> void:
	var here := _along(path.line, metres)
	var way: Vector2 = here.way
	var across := way.orthogonal()
	var yaw := atan2(-across.y, across.x)
	var half := float(path.width) * 0.5
	var placed: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		var last := Vector3.INF
		for step in 5:
			var spot: Vector2 = here.at + across * side * (half + 1.25 + step * 2.05)
			if not is_free(spot, 0.75): break
			var at := Vector3(spot.x, ground_y(spot), spot.y)
			var lean := (ColdKit._chance(at) - 0.5) * 0.3
			if step == 3:
				cold(at).tape(at - Vector3(across.x, 0, across.y) * 0.9, at + Vector3(across.x, 0, across.y) * 0.9)
			else:
				cold(at).barrier(at, 1.8, yaw + lean, step == 0)
			claim(at, 1.0)
			if step == 0: placed.append(at)
			last = at
		if last != Vector3.INF: Props.severed_duct(cold(last), last + Vector3(way.x, 0, way.y) * 0.9, yaw)
	if placed.is_empty(): return
	# One notice per crossing, on the far side so it stands behind the walker.
	var post := placed[0]
	for at in placed:
		if at.z < post.z: post = at
	Props.notice(cold(post), post + Vector3(0, 0, -0.55), "維護到此為止", ColdKit.HAZARD)


# --- Power that no longer arrives ------------------------------------------------

func _string_poles(path: Dictionary) -> void:
	var total := _length(path.line)
	var previous := Vector3.INF
	var metres := 5.0
	while metres < total:
		var here := _along(path.line, metres)
		var normal := (here.way as Vector2).orthogonal()
		# Poles keep to the far side of the road, out from between lens and walker.
		var side := 1.0 if normal.y <= 0.0 else -1.0
		if absf(normal.y) < 0.35: side = 1.0 if normal.x < 0.0 else -1.0
		var at := _seat_on(path, metres, side, 1.5, 0.45, false)
		metres += POLE_STEP
		if at == Vector3.INF or not beyond_upkeep(Vector2(at.x, at.z), -4.0) or _hides_court(Vector2(at.x, at.z)):
			previous = Vector3.INF
			continue
		claim(at, 0.6)
		var top := Props.pole(cold(at), at, POLE_HEIGHT)
		if previous != Vector3.INF and previous.distance_to(top) < POLE_STEP * 1.7:
			var kit := cold((previous + top) * 0.5)
			var chance := ColdKit._chance(at)
			# Whoever put up a ride cut the wires that hung in its way.
			var cut := IslandLayout.RideCatalog.crossed(Vector2(previous.x, previous.z), Vector2(top.x, top.z))
			for x: float in [-0.7, 0.0, 0.7]:
				var from := previous + Vector3(x, 0, 0)
				var to := top + Vector3(x, 0, 0)
				if cut or (chance < 0.3 and x > 0.0):
					# Parted: one end hangs down the pole.
					kit.cable(from, from + Vector3(0.5, -3.4, 0.4), 0.2, 0.028)
				else:
					kit.cable(from, to, 0.75 + chance * 0.5, 0.028)
		previous = top


## Between the lens and a court a pole would stand across the very thing to see.
static func _hides_court(spot: Vector2) -> bool:
	for court: Dictionary in IslandLayout.DISTRICTS.values():
		var view := (court.footprint as Rect2).grow(1.0)
		view.size.y += 10.0
		if view.has_point(spot - (court.offset as Vector2)): return true
	return false


# --- What was left beside the road -------------------------------------------------

func _line_road(path: Dictionary) -> void:
	var total := _length(path.line)
	var salt: int = hash(path.id) % 97
	var index := 0
	var metres := STEP * 0.6
	while metres < total:
		var here := _along(path.line, metres)
		var normal := (here.way as Vector2).orthogonal()
		var side := 1.0 if (index + salt) % 2 == 0 else -1.0
		# On the lens side only low things: nothing there may hide the walker.
		var near_lens: bool = normal.y * side > 0.35
		var kinds: Array = Props.LOW if near_lens else Props.TALL
		var kind: String = kinds[(index * 5 + salt) % kinds.size()]
		var radius: float = Props.RADIUS[kind]
		var at := _seat_on(path, metres, side, radius + 0.55, radius, false)
		if at == Vector3.INF and not near_lens:
			kind = Props.LOW[(index * 3 + salt) % Props.LOW.size()]
			radius = Props.RADIUS[kind]
			at = _seat_on(path, metres, side, radius + 0.5, radius, true)
		if at != Vector3.INF and beyond_upkeep(Vector2(at.x, at.z)):
			claim(at, radius)
			Props.build(kind, cold(at), at, (ColdKit._chance(at) - 0.5) * 0.7, index + salt)
		if beyond_upkeep(here.at): _crumble_edge(path, here, index + salt)
		index += 1
		metres += STEP


## Broken paving along both edges, so a road never ends in a clean curve.
func _crumble_edge(path: Dictionary, here: Dictionary, seed_value: int) -> void:
	var across := (here.way as Vector2).orthogonal()
	for piece in 6:
		var chance := fposmod(sin(float(seed_value * 13 + piece * 7)) * 971.3, 1.0)
		var side := 1.0 if piece % 2 == 0 else -1.0
		var spot: Vector2 = here.at + (here.way as Vector2) * (chance - 0.5) * STEP + across * side * (float(path.width) * 0.5 + 0.1 + chance * 0.45)
		if IslandLayout.keeps_clear(spot) or not IslandShape.contains(spot, 1.0): continue
		var size := 0.14 + chance * 0.22
		var at := Vector3(spot.x, ground_y(spot) + size * 0.2, spot.y)
		cold(at).kit.detail.box(at, Vector3(size * 1.7, size * 0.6, size * 1.2), Color("#6f6d66").darkened(chance * 0.35), Basis.from_euler(Vector3(chance * 0.4, chance * 6.0, 0.2 - chance * 0.4)))
