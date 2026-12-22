extends "res://game/world/park_world.gd"
## Cloud Park (雲端遊樂場): maintenance platforms over a drop full of smog at the
## south end of the east breakwater, in the only real sunlight on the island. A
## causeway from the coastal loop lands on the gate plaza; behind it a ferris
## wheel with a third of its rim gone rocks on its jam; platforms climb west and
## south to the kite terrace and on to the viewing deck, whose long stair runs
## back down to the wheel. Every rise is a ramp, so no jump is ever needed; a
## step off an edge is caught and set back on the deck.
## This script owns what the walker can do (the floor plan and its heights,
## every interaction point, the twelve kept stand sites); sky_scenery builds
## the place, sky_life rocks, flies and drifts everything that moves, and
## sky_curios holds the small things that answer when touched.

const Kit := preload("res://game/world/scenery_kit.gd")
const Scenery := preload("res://game/world/sky_scenery.gd")
const Life := preload("res://game/world/sky_life.gd")
const Curios := preload("res://game/world/sky_curios.gd")
const Marquee = preload("res://game/world/rift_marquee.gd")
const ArcadeStands := preload("res://game/world/arcade_stands.gd")
const StandSites := preload("res://game/world/stand_sites.gd")
const GROUND_Y := 0.20
## Island lawn height, beyond the claim.
const LAWN_Y := 0.055
## The sheet that paints the drop under the platforms.
const SMOG_Y := 0.11
## Inside the gate plaza, where fast travel and the free return stand.
const ENTRY := Vector3(-4.0, GROUND_Y, -13.6)
const BOUNDS := Rect2(-22, -18, 44, 36)
const AREAS: Array[Dictionary] = [
	{"id": "wheel", "label": "摩天輪"},
	{"id": "isles", "label": "浮島步道"},
	{"id": "kites", "label": "風箏台"},
	{"id": "photo", "label": "雲霄攝影點"},
]
## Walkable decks: ellipses of `radius` around `centre`, level at `y`. `top`
## picks the deck surface in sky_scenery. Decks at different heights never overlap.
const PADS: Array[Dictionary] = [
	{"id": "plaza", "area": "wheel", "centre": Vector2(-4.0, -12.6), "radius": Vector2(5.6, 4.2), "y": GROUND_Y, "top": "yard"},
	{"id": "wheel", "area": "wheel", "centre": Vector2(8.4, -11.0), "radius": Vector2(8.6, 5.8), "y": GROUND_Y, "top": "pad"},
	{"id": "isle1", "area": "isles", "centre": Vector2(-12.2, -5.4), "radius": Vector2(3.8, 3.0), "y": 0.75, "top": "grid"},
	{"id": "isle2", "area": "isles", "centre": Vector2(-16.6, 2.2), "radius": Vector2(3.6, 3.0), "y": 1.30, "top": "boards"},
	{"id": "isle3", "area": "isles", "centre": Vector2(-7.4, 3.4), "radius": Vector2(3.8, 3.0), "y": 1.30, "top": "grid"},
	{"id": "isle4", "area": "isles", "centre": Vector2(0.8, 6.6), "radius": Vector2(3.2, 2.6), "y": 1.80, "top": "pad"},
	{"id": "kite", "area": "kites", "centre": Vector2(-12.0, 12.6), "radius": Vector2(7.4, 4.6), "y": 1.85, "top": "boards"},
	{"id": "photo", "area": "photo", "centre": Vector2(11.2, 11.4), "radius": Vector2(6.0, 4.4), "y": 2.35, "top": "view"},
]
## Ramps, bridges and stairs between two decks: straight from `from` to `to`
## (pad centres unless `a`/`b` aim the line), trimmed to the decks' edges.
## `kind`: "ramp" (a gangway), "bridge" (cables and boards) or "stair" (the long one).
const LINKS: Array[Dictionary] = [
	{"from": "plaza", "to": "isle1", "width": 2.2, "kind": "ramp"},
	{"from": "isle1", "to": "isle2", "width": 2.0, "kind": "ramp"},
	{"from": "isle2", "to": "isle3", "width": 1.8, "kind": "bridge"},
	{"from": "isle3", "to": "kite", "width": 2.2, "kind": "ramp"},
	{"from": "isle3", "to": "isle4", "width": 2.0, "kind": "ramp"},
	{"from": "isle4", "to": "photo", "width": 2.0, "kind": "ramp"},
	{"from": "photo", "to": "wheel", "width": 2.4, "kind": "stair", "a": Vector2(15.0, 11.0), "b": Vector2(14.6, -9.0)},
]
## Landmarks and the spots where the walker uses them.
const WHEEL := Vector3(9.0, GROUND_Y, -14.6)
const WHEEL_POINT := Vector3(9.0, GROUND_Y, -11.0)
const BALLOON := Vector3(-16.8, 1.30, 1.6)
const BALLOON_POINT := Vector3(-16.0, 1.30, 3.8)
const MAST := Vector3(-12.6, 1.85, 9.0)
const KITE_POINT := Vector3(-11.4, 1.85, 10.6)
const FRAME := Vector3(10.8, 2.35, 7.9)
const PHOTO_POINT := Vector3(10.8, 2.35, 9.6)
## Things with a curio of their own: the cabin that fell on the plaza, the air
## plant, the davit, the hand siren and the coin telescope.
const WRECK := Vector3(-3.0, GROUND_Y + 0.02, -9.05)
const FILTER := Vector3(-14.0, 0.75, -7.8)
const WINCH := Vector3(3.3, 1.80, 4.85)
const SIREN := Vector3(-7.5, 1.85, 9.0)
const SCOPE := Vector3(12.95, 2.35, 7.75)
## Twelve stand sites kept for the park's arcade games, three in each area.
## `stand` is the centre of the booth (ArcadeStands.FOOTPRINT, on its deck's
## height) and `point` where the visitor stands to play. A site shows a covered
## booth and a "準備中" tag until an ArcadeStands row for "sky" uses the same `stand`.
const STAND_SITES: Array[Dictionary] = [
	{"area": "wheel", "stand": Vector3(3.0, GROUND_Y, -8.4), "point": Vector3(3.95, GROUND_Y, -7.05)},
	{"area": "wheel", "stand": Vector3(15.0, GROUND_Y, -11.6), "point": Vector3(15.95, GROUND_Y, -10.25)},
	{"area": "wheel", "stand": Vector3(-7.6, GROUND_Y, -12.8), "point": Vector3(-6.65, GROUND_Y, -11.45)},
	{"area": "isles", "stand": Vector3(-12.6, 0.75, -6.0), "point": Vector3(-11.65, 0.75, -4.65)},
	{"area": "isles", "stand": Vector3(-7.6, 1.30, 2.4), "point": Vector3(-6.65, 1.30, 3.75)},
	{"area": "isles", "stand": Vector3(0.6, 1.80, 5.8), "point": Vector3(1.55, 1.80, 7.15)},
	{"area": "kites", "stand": Vector3(-16.4, 1.85, 11.4), "point": Vector3(-15.45, 1.85, 12.75)},
	{"area": "kites", "stand": Vector3(-12.4, 1.85, 14.4), "point": Vector3(-11.45, 1.85, 15.75)},
	{"area": "kites", "stand": Vector3(-7.6, 1.85, 12.0), "point": Vector3(-6.65, 1.85, 13.35)},
	{"area": "photo", "stand": Vector3(7.0, 2.35, 11.4), "point": Vector3(7.95, 2.35, 12.75)},
	{"area": "photo", "stand": Vector3(14.0, 2.35, 11.6), "point": Vector3(14.95, 2.35, 12.95)},
	{"area": "photo", "stand": Vector3(10.6, 2.35, 13.4), "point": Vector3(11.55, 2.35, 14.75)},
]
const LINK_OVERLAP := 0.6
const FOOTPRINT: Array[Vector2] = [Vector2(-0.30, -0.30), Vector2(0.30, -0.30), Vector2(-0.30, 0.30), Vector2(0.30, 0.30)]
const SNAPS := ["腳底下三百公尺什麼都沒有。拍好了。", "最高那節有人影。拍好了。", "拍到風箏線，是斷掉的。", "被雲蓋住了，底下好像有燈。"]

static var _links: Array[Dictionary] = []

var _kit: Kit
var _scenery: Scenery
var _life: Life
var _last_safe := ENTRY
var _recoveries := 0
var _snap := 0


func _build_region_geometry() -> void:
	_kit = Kit.new(self)
	_scenery = Scenery.new(self, _kit)
	await _scenery.build()
	await build_pause()
	ArcadeStands.build(self, "sky")
	_life = Life.new(self, _scenery)
	_life.build()
	Curios.new(self, _scenery, _life).build()
	await build_pause()
	Marquee.place(_kit, "sky", Vector3(3.25, GROUND_Y, -12.40), Color("#4b5d68"), Color("#a9552b"))
	_kit.finish()
	_life.hold_still()
	_point("region:welcome", "返回迎賓大道 · 免費", ENTRY)
	_point("sky:wheel", "摩天輪 · 推推看", WHEEL_POINT)
	_point("sky:balloon", "浮島步道 · 拉採樣氣球", BALLOON_POINT)
	_point("sky:kites", "風箏台 · 把濾網放高", KITE_POINT)
	_point("sky:photo", "雲霄攝影點 · 拍一張", PHOTO_POINT)
	current_area = _area_at_position(ENTRY)


## Sites still waiting for a game: no ArcadeStands row stands on them yet.
static func open_sites() -> Array[Dictionary]:
	return StandSites.open("sky", STAND_SITES)


func _build_region_activities() -> void:
	pass


func _register_npc_activity() -> void:
	pass


func _build_player_floor() -> void:
	pass


func update_collection(_photos: Dictionary) -> void:
	pass


func _player_spawn_position() -> Vector3:
	return ENTRY


# --- Floor plan ------------------------------------------------------------------

static func pad(id: String) -> Dictionary:
	for entry: Dictionary in PADS:
		if entry.id == id: return entry
	return {}


static func in_pad(entry: Dictionary, point: Vector2, margin := 0.0) -> bool:
	var reach: Vector2 = (entry.radius as Vector2) - Vector2(margin, margin)
	var d := (point - (entry.centre as Vector2)) / reach
	return d.length_squared() <= 1.0


## Every link with its line trimmed to the decks' edges: {from, to, kind, width,
## area, a, b (district x/z), ya, yb (deck heights at each end)}.
static func links() -> Array[Dictionary]:
	if _links.is_empty():
		for spec: Dictionary in LINKS:
			var start := pad(spec.from)
			var finish := pad(spec.to)
			var a: Vector2 = spec.get("a", start.centre)
			var b: Vector2 = spec.get("b", finish.centre)
			_links.append({"from": spec.from, "to": spec.to, "kind": spec.kind, "width": spec.width,
				"area": start.area if spec.kind == "stair" else finish.area,
				"a": _edge(start, a, b), "b": _edge(finish, b, a), "ya": start.y, "yb": finish.y})
	return _links


## Where the line from `inside` toward `outside` leaves a deck.
static func _edge(entry: Dictionary, inside: Vector2, outside: Vector2) -> Vector2:
	var low := 0.0
	var high := 1.0
	for step in 32:
		var middle := (low + high) * 0.5
		if in_pad(entry, inside.lerp(outside, middle)): low = middle
		else: high = middle
	return inside.lerp(outside, low)


## How far along a link (0..1) `point` lies, or -1 off its strip. The strip
## reaches LINK_OVERLAP past each end, so where a deck's curved edge meets the
## square end of a ramp there is no gap to trip over.
static func link_along(link: Dictionary, point: Vector2) -> float:
	var a: Vector2 = link.a
	var b: Vector2 = link.b
	var span := b - a
	var t := (point - a).dot(span) / span.length_squared()
	var spill := LINK_OVERLAP / span.length()
	if t < -spill or t > 1.0 + spill: return -1.0
	return clampf(t, 0.0, 1.0) if point.distance_to(a + span * t) <= float(link.width) * 0.5 else -1.0


## Deck or link height at a district spot, or NAN off the floor plan.
static func floor_height(point: Vector2) -> float:
	for entry: Dictionary in PADS:
		if in_pad(entry, point): return entry.y
	for link: Dictionary in links():
		var t := link_along(link, point)
		if t >= 0.0: return lerpf(link.ya, link.yb, t)
	return NAN


func _area_at_position(position: Vector3) -> String:
	var point := Vector2(position.x, position.z)
	for entry: Dictionary in PADS:
		if in_pad(entry, point): return _area_label(entry.area)
	for link: Dictionary in links():
		if link_along(link, point) >= 0.0: return _area_label(link.area)
	return AREAS[0].label


static func _area_label(id: String) -> String:
	for area: Dictionary in AREAS:
		if area.id == id: return area.label
	return AREAS[0].label


func _stands_on(point: Vector2) -> bool:
	return not is_nan(floor_height(point)) or _open_ground(point)


func _safe_footing(position: Vector3) -> bool:
	if not position.is_finite(): return false
	var at := Vector2(position.x, position.z)
	for offset in FOOTPRINT:
		if not _stands_on(at + offset): return false
	return true


func is_walkable(position: Vector3) -> bool:
	return _safe_footing(position)


func ground_surface_y(position: Vector3) -> float:
	var at := Vector2(position.x, position.z)
	var height := floor_height(at)
	if not is_nan(height): return height
	return SMOG_Y if BOUNDS.has_point(at) else LAWN_Y


## At a deck's edge the walker slides along it, and a step over it is caught
## and set back on the deck in a burst of smog; a walker that somehow ends up
## off every deck (or below them) goes back to the last spot it stood safely.
func _constrain_player(previous_position: Vector3) -> bool:
	var current := player_spot()
	if not _safe_footing(previous_position) or current.y < ground_surface_y(previous_position) - 0.6:
		return _restore_footing()
	if _safe_footing(current):
		if player.is_on_floor() and absf(current.y - ground_surface_y(current)) < 0.15: _last_safe = current
		return false
	for slide: Vector3 in [Vector3(current.x, current.y, previous_position.z), Vector3(previous_position.x, current.y, current.z)]:
		if _safe_footing(slide) and Vector2(slide.x - previous_position.x, slide.z - previous_position.z).length() > 0.002:
			_set_player_spot(slide)
			return false
	_set_player_spot(previous_position)
	player.velocity = Vector3.ZERO
	if _life != null: _life.catch_step(current)
	return false


func _restore_footing() -> bool:
	_recoveries += 1
	place_player(_last_safe)
	_host().settle_avatar()
	if _life != null: _life.catch_step(_last_safe)
	return true


func last_safe_position() -> Vector3:
	return _last_safe


func safe_reset_count() -> int:
	return _recoveries


# --- What the areas do ---------------------------------------------------------

## A push on the wheel: it swings on its axle until the jam bites again.
func push_wheel() -> String:
	_life.push_wheel()
	return "晃了兩下又卡住了。最高那節的燈沒有跟著晃。"


func tug_balloon() -> String:
	_life.tug_balloon()
	return "氣球沉了一下又彈回去。繩子有上鎖。"


func fly_kites() -> String:
	_life.fly_kites()
	return "風箏飛到跟牆一樣高，就飛不上去了。"


func take_photo() -> String:
	_life.flash()
	var line: String = SNAPS[_snap % SNAPS.size()]
	_snap += 1
	return "雲霄攝影點：" + line


func _process(delta: float) -> void:
	super._process(delta)
	if _life == null: return
	if reduced_motion:
		_life.hold_still()
	elif not blocked:
		_life.animate(delta)


func set_time_of_day(phase_id: Variant) -> void:
	super.set_time_of_day(phase_id)
	if _scenery != null: _scenery.apply_time_of_day(lamp_energy_for_phase)
	if _life != null: _life.apply_time_of_day(lamp_energy_for_phase)

func map_snapshot() -> Dictionary:
	var areas: Array[Dictionary] = []
	var land: Array[Rect2] = []
	for entry: Dictionary in PADS:
		var reach: Vector2 = entry.radius
		var rect := Rect2((entry.centre as Vector2) - reach, reach * 2.0)
		land.append(rect)
		areas.append({"id": entry.area, "label": _area_label(entry.area), "rect": rect, "centre": entry.centre, "radius": reach, "y": entry.y})
	var paths: Array[Dictionary] = []
	for link: Dictionary in links():
		paths.append({"a": link.a, "b": link.b, "width": link.width, "kind": link.kind})
	var stops: Array[Dictionary] = []
	for point in points:
		# The map lists places to go; curios are for people who look around.
		if str(point.id).contains(":curio:"): continue
		stops.append({"id": point.id, "label": point.label, "position": point.position})
	var at: Vector3 = player_spot() if is_instance_valid(player) else ENTRY
	return {"bounds": BOUNDS, "land": land, "areas": areas, "links": paths, "points": stops,
		"sites": STAND_SITES.map(func(site: Dictionary) -> Vector3: return site.stand),
		"player": at, "area": _area_at_position(at), "region": "sky"}


## Six lamps carry the whole park after dark, so each burns harder than on the island.
func lamp_level(_lamp: Light3D) -> float:
	return lamp_energy_for_phase * 1.4


## The signs here are painted on things; they stay readable from any deck.
func _update_district_label_visibility() -> void:
	pass
