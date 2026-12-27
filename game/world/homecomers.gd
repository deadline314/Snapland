extends Node3D
## The people the player's stickers brought back. Every ordinary sticker belongs to
## one person (KINDS, in the order of game/data/homecomers.json): twelve of a zone
## come back through its twelve games, six through walking, stories and errands.
## The ones who are back walk about wherever the player is.
## Only a few are out at a time. They step in and out beyond the edge of the view,
## keep to ground a walker may use, and nobody stands in front of a stall.
## The island owns one of these; districts have none.

const TABLE := "res://game/data/homecomers.json"
const ART := "res://assets/characters/homecomers/%s.webp"
## Which sticker of a zone brings back which person of its list.
const KINDS := ["game-1", "game-2", "game-3", "game-4", "game-5", "game-6", "game-7", "game-8", "game-9", "game-10", "game-11", "game-12", "explore-1", "explore-2", "explore-3", "story-1", "quest-1", "quest-2"]
const Silhouette := preload("res://game/world/actor_shadow_silhouette.gd")
const DistrictSites := preload("res://game/world/district_sites.gd")
const RideQueue := preload("res://game/world/ride_queue.gd")
const MissingNames := preload("res://game/combat/data/missing_names.gd")
## Somebody from the register, saved in a fight: "saved:<number>:<drawing>". They wait by
## the door for the player, say one thing and go home; they are not part of the crowd.
const SAVED := "saved:"
## Grown-ups among the drawings, for people who worked here.
const GROWN := {false: ["h01", "h03", "h08", "h11", "h14", "h18", "h21", "h24", "h36"], true: ["h02", "h04", "h10", "h12", "h15", "h20", "h22", "h25", "h32"]}
## Free ground around somebody who waits, so that nobody has to squeeze past.
const ELBOW_ROOM := 1.15

const MOST := 20
const MOST_SAVING := 8
## Metres from the player: where they come in, where they are forgotten.
const NEAR := 5.0
const FAR := 25.0
const GONE := 31.0
const STEP := 0.45
const RISE := 0.3
const CLEAR_OF_POINTS := 1.7
const ELBOW := 1.0
## Someone who passes this close is spoken to; the words stay this long.
const HEAR := 2.1
const FORGET := 4.4
const TALK := 4.6
const SPAWN_EVERY := 0.35
## How far people come over for a photo, and where they stand in it (right, back).
const PHOTO_REACH := 10.0
const PLACES := [Vector2(-1.15, 0.45), Vector2(1.2, 0.5), Vector2(-2.2, 0.95), Vector2(2.25, 1.0)]
const BODY := Vector2(0.8, 0.4)

static var _table: Dictionary = {}

## Someone near the player starts, or stops (null), saying their line.
signal spoke(figure: Node3D, name: String, line: String)

var world: Node3D
## Zone -> numbers of the people who are back, in order.
var back: Dictionary = {}
## Ids of people who came back since somebody last asked.
var news: Array[String] = []
var figures: Array[Visitor] = []
var gathered := false
var speaking: Visitor
## Who stands in line at the ride nearby.
var queue := RideQueue.new(self)

var _rng := RandomNumberGenerator.new()
var _still := false
var _saving := false
var _known := false
var _wait := 0.0
var _last := Vector3.INF
var _rode := false
var _staged := false
var _events: Node
var _next: Array[String] = []
## Whoever came back last since the save was read.
var _latest := ""
## Back from a game: this one waits right beside the player.
var _waiting := ""
## Where the player was when there was no good place yet for somebody saved to stand.
var _tried := Vector3.INF
var _all := 0


static func table() -> Dictionary:
	if _table.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		_table = parsed if parsed is Dictionary and parsed.get("looks") is Dictionary and parsed.get("people") is Dictionary else {"looks": {}, "people": {}, "pixels_per_metre": 112.0}
		if (_table.people as Dictionary).is_empty(): push_warning("Homecomers: %s is missing or invalid; nobody comes back." % TABLE)
	return _table


## "zone:number" -> {name, look, line}, or {}.
static func person(id: String) -> Dictionary:
	if id.begins_with(SAVED):
		var row := MissingNames.person(id.get_slice(":", 1).to_int())
		return {"name": row.name, "look": id.get_slice(":", 2), "line": row.said}
	var list: Array = table().people.get(id.get_slice(":", 0), [])
	var number := id.get_slice(":", 1).to_int()
	return list[number] if number >= 0 and number < list.size() else {}


## Which drawing somebody has: people with the same one could be taken for each other.
static func drawing(id: String) -> String:
	var look := str(person(id).get("look", "")).get_slice("_", 0)
	return str((table().looks.get(look, {}) as Dictionary).get("like", look))


## Who the sticker "photo-harbor-game-3" brings back ("harbor:2"), or "".
static func of_photo(photo: String) -> String:
	var parts := photo.split("-", true, 2)
	if parts.size() != 3 or parts[0] != "photo" or parts[2] not in KINDS or not table().people.has(parts[1]): return ""
	return "%s:%d" % [parts[1], KINDS.find(parts[2])]


## The sticker somebody waits for.
static func photo_of(id: String) -> String:
	return "photo-%s-%s" % [id.get_slice(":", 0), KINDS[id.get_slice(":", 1).to_int()]]


static func portrait(id: String, cell: String) -> Array:
	var row := person(id)
	var path := ART % str(row.get("look", ""))
	if row.is_empty() or not ResourceLoader.exists(path): return []
	var area: Array = table().looks[row.look.get_slice("_", 0)].cells[cell]
	return [load(path), Rect2(area[0], area[1], area[2], area[3]), float(area[4])]


## Their head, for a small picture beside a line.
static func face(id: String) -> Texture2D:
	return _upper(id, "look", 0.56)


## Down to the knees, posing: how a photograph shows them.
static func bust(id: String) -> Texture2D:
	return _upper(id, "pose", 0.84)


static func _upper(id: String, cell: String, share: float) -> Texture2D:
	var part := portrait(id, cell)
	if part.is_empty(): return null
	var cut := AtlasTexture.new()
	cut.atlas = part[0]
	cut.region = Rect2(part[1].position, Vector2(part[1].size.x, roundf(part[1].size.y * share)))
	return cut


## Metres their standing pictures are taller than the sitting one.
static func sink(id: String) -> float:
	var row := person(id)
	if row.is_empty(): return 0.0
	var cells: Dictionary = table().looks[row.look.get_slice("_", 0)].cells
	return (float(cells.look[3]) - float(cells.sit[3])) / float(table().pixels_per_metre)


## Their picture on a plain sprite, feet at the origin.
static func dress(figure: Sprite3D, id: String, cell: String) -> void:
	var row := person(id)
	if row.is_empty(): return
	var area: Array = table().looks[row.look.get_slice("_", 0)].cells[cell]
	figure.texture = load(ART % str(row.look))
	figure.region_enabled = true
	figure.region_rect = Rect2(area[0], area[1], area[2], area[3])
	figure.pixel_size = 1.0 / float(table().pixels_per_metre)
	figure.offset = Vector2(float(area[2]) * 0.5 - float(area[4]), float(area[3]) * 0.5)


func configure(owner_world: Node3D) -> void:
	name = "Homecomers"
	world = owner_world
	_rng.randomize()
	world._actor_light_changed.connect(func(_parameter: StringName, _value: Vector4) -> void: _face_sun.call_deferred())


## Tells the park which stickers there are (any Array or Dictionary of ids). The
## first call is the save being read; anybody after that is news.
func set_back(photos: Variant) -> void:
	var here := {}
	for photo: Variant in photos:
		var id := of_photo(str(photo))
		if not id.is_empty(): here[id] = true
	_all = here.size()
	for zone: String in table().people:
		var numbers: Array[int] = []
		for number in KINDS.size():
			var id := "%s:%d" % [zone, number]
			if not here.has(id): continue
			numbers.append(number)
			if not _known or _is_back(id): continue
			news.append(id)
			_latest = id
			# Their game has just ended: they stand right there when it closes.
			if world.is_visible_in_tree(): _next.append(id)
			else: _waiting = id
		back[zone] = numbers
	_known = true
	if is_instance_valid(world.ride_host): world.ride_host.set_back(back)
	for figure in figures.duplicate():
		if not _is_back(figure.id): _dismiss(figure)


## How lively it is at `at`, 0..1: people close by count most.
func bustle(at: Vector3) -> float:
	var sum := 0.0
	for figure in figures: sum += 1.0 - smoothstep(3.0, 20.0, Vector2(figure.position.x - at.x, figure.position.z - at.z).length())
	return clampf(sum / 6.0, 0.0, 1.0) if visible else 0.0


func take_news() -> Array[String]:
	var told := news.duplicate()
	news.clear()
	return told


func total() -> int:
	return _all


func set_reduced_motion(value: bool) -> void:
	_still = value


## Fewer people on the lowest picture quality.
func set_saving(value: bool) -> void:
	_saving = value


func _is_back(id: String) -> bool:
	if id.begins_with(SAVED): return true
	return id.get_slice(":", 1).to_int() in back.get(id.get_slice(":", 0), [])


## How many people belong around the player here. A district fills up with its own
## stickers; the island counts everybody.
func wanted() -> int:
	var all := total()
	if all == 0: return 0
	var many := lerpf(1.6, float(MOST), pow(all / 180.0, 0.62))
	var zone: String = world.district_host.standing if is_instance_valid(world.district_host) else "welcome"
	if zone == "theatre": return 0
	if zone != "welcome": many *= 0.45 + 0.55 * (back.get(zone, []) as Array).size() / 18.0
	if str(world.active_time_phase) == "night": many *= 0.8
	return clampi(roundi(many), 1, mini(all, MOST_SAVING if _saving else MOST))


func _process(delta: float) -> void:
	if world == null or not is_instance_valid(world.player) or not is_visible_in_tree() and not _staged: return
	# A staged story photo has its own cast.
	var staged: bool = not gathered and world.staging_photo()
	if staged != _staged:
		_staged = staged
		visible = not staged
	if staged:
		_hush()
		return
	advance(minf(delta, 0.1), world.attention_spot())


func advance(delta: float, at: Vector3) -> void:
	# Fast travel, a gate or a loaded save: whoever is here is here already.
	# Getting on a ride or off it is not a journey, however far away the car is.
	var riding := queue.riding()
	var arrived := not _last.is_finite() or riding == _rode and not riding and Vector2(at.x - _last.x, at.z - _last.z).length() > 9.0
	_rode = riding
	_last = at
	if arrived:
		for figure in figures.duplicate(): _dismiss(figure)
		queue.think(at)
		for count in wanted() * 2:
			if figures.size() < wanted(): _invite(at, true)
		queue.think(at)
	elif not gathered: queue.advance(delta, at)
	# Not behind the result page: they are there when it closes.
	if not _waiting.is_empty() and not world.blocked: _meet(at)
	for figure in figures.duplicate():
		var gap := Vector2(figure.position.x - at.x, figure.position.z - at.z).length()
		if figure.id.begins_with(SAVED) and figure.told and not gathered and not _in_view(figure.position):
			_dismiss(figure)
			continue
		var waits: bool = figure.post.is_finite() and (riding or gap <= GONE)
		if not waits and (gap > GONE or (figures.size() > wanted() and not gathered and not _in_view(figure.position))): _dismiss(figure)
		else: figure.live(delta, at)
	_wait -= delta
	if _wait <= 0.0 and not gathered:
		_wait = SPAWN_EVERY
		if figures.size() < wanted(): _invite(at, false)
	_listen(at, delta)


# --- Coming and going ----------------------------------------------------------------

func _invite(at: Vector3, anywhere: bool) -> void:
	var id := _choose()
	if id.is_empty(): return
	var spot := _doorway(at, anywhere)
	if not spot.is_finite(): return
	var made := _stand(id, spot)
	# Now and then somebody has company.
	if _next.is_empty() and figures.size() < wanted() and _rng.randf() < 0.4:
		var other := _choose()
		var place := beside(made)
		if not other.is_empty() and place.is_finite(): _stand(other, Vector3(place.x, world.ground_surface_y(place), place.z)).leader = made


## The one the player has just photographed back: a step away, glad about it.
func _meet(at: Vector3) -> void:
	var id := _waiting
	var saved := id.begins_with(SAVED)
	if saved and _tried.is_finite() and Vector2(at.x - _tried.x, at.z - _tried.z).length() < 0.8: return
	_waiting = ""
	for figure in figures.duplicate():
		if figure.look == str(person(id).look).get_slice("_", 0): _dismiss(figure)
	var reaches: Array[float] = [1.7, 2.1, 1.3]
	if saved: reaches = [1.8, 2.3, 2.9, 3.6]
	for reach in reaches:
		for step in 10:
			# In front of the player first, then round to the back.
			var way: Vector3 = (world._view_basis.z as Vector3).rotated(Vector3.UP, (0.7 + step * 0.45) * (1.0 if step % 2 else -1.0))
			var spot := at + Vector3(way.x, 0, way.z).normalized() * reach
			if not stand_ok(spot) or not way_clear(at, spot): continue
			# Not right behind the player either: one would hide the other.
			if saved and absf((spot - at).dot(world._view_basis.x as Vector3)) < 0.8: continue
			if saved and (not free_spot(spot) or not _roomy(spot) or not _in_the_open(spot)): continue
			_stand(id, Vector3(spot.x, world.ground_surface_y(spot), spot.z)).greet()
			return
	if not saved:
		_next.push_front(id)
		return
	# A narrow place, as behind a counter: they are there a few steps further on.
	_waiting = id
	_tried = at


## The last one saved in a fight stands outside when the player comes back to the park:
## a drawing nobody else is wearing just now.
func wait_outside(number: int) -> void:
	if number < 0 or number >= MissingNames.TOTAL: return
	for figure in figures.duplicate():
		if figure.id.begins_with(SAVED): _dismiss(figure)
	var looks: Array = GROWN[bool(MissingNames.person(number).woman)]
	var taken := figures.map(func(figure: Visitor) -> String: return drawing(figure.id))
	for step in looks.size():
		var look: String = looks[(number + step) % looks.size()]
		if str((table().looks[look] as Dictionary).get("like", look)) in taken: continue
		_waiting = "%s%d:%s_0" % [SAVED, number, look]
		_tried = Vector3.INF
		return


## Open ground all round, so somebody standing there is in nobody's way.
func _roomy(spot: Vector3) -> bool:
	for step in 8:
		if not stand_ok(spot + Vector3.RIGHT.rotated(Vector3.UP, step * TAU / 8.0) * ELBOW_ROOM): return false
	return true


## Nothing between somebody standing there and the eye of the park, from the knees up.
func _in_the_open(spot: Vector3) -> bool:
	var ground := Vector3(spot.x, world.ground_surface_y(spot), spot.z)
	for height: float in [0.5, 1.3]:
		for side: float in [-0.35, 0.35]:
			var from := ground + Vector3(side, height, 0)
			if _solid(from, from + (world.CAMERA_OFFSET as Vector3).normalized() * 7.0): return false
	return true


## Where somebody who has said goodbye goes: away from the player.
func way_home(who: Visitor, from: Vector3) -> Vector3:
	var away := Vector3(who.position.x - from.x, 0, who.position.z - from.z).normalized()
	for attempt in 12:
		var goal := who.position + away.rotated(Vector3.UP, _rng.randf_range(-1.3, 1.3)) * _rng.randf_range(3.0, 7.0)
		if free_spot(goal, who) and way_clear(who.position, goal): return goal
	return errand(who)


## `id` steps up to the player now, even while something else has the screen.
func welcome(id: String) -> void:
	if not _is_back(id): return
	_next.erase(id)
	for figure in figures:
		if figure.id != id or figure.position.distance_to(world.player.global_position) > NEAR: continue
		# Already here: glad once more.
		_waiting = ""
		figure.greet()
		return
	_waiting = id
	_meet(world.player.global_position)


## Who the player has just brought back, whether they have stepped up yet or not.
func expected() -> String:
	return _latest if _is_back(_latest) else ""


## Someone just back comes first; then mostly people of the zone the player is in.
func _choose() -> String:
	while not _next.is_empty():
		var first: String = _next.pop_front()
		if _is_back(first) and not _is_out(first): return first
	var zone: String = world.district_host.standing if is_instance_valid(world.district_host) else "welcome"
	for attempt in 10:
		var from := zone
		if zone == "welcome" or (back.get(zone, []) as Array).is_empty() or _rng.randf() > 0.75:
			var number := _rng.randi_range(0, total() - 1)
			for other: String in back:
				number -= (back[other] as Array).size()
				if number < 0:
					from = other
					break
		var id := "%s:%d" % [from, (back[from] as Array).pick_random()]
		if not _is_out(id): return id
	return ""


## Nobody meets their own double: one look at a time as far as it goes.
func _is_out(id: String) -> bool:
	var look := str(person(id).get("look", "")).get_slice("_", 0)
	if is_instance_valid(world.ride_host):
		for site: Node3D in world.ride_host.sites.values():
			if id in site.aboard: return true
	return figures.any(func(figure: Visitor) -> bool: return figure.id == id or figure.look == look)


func _doorway(at: Vector3, anywhere: bool) -> Vector3:
	var place := queue.vacancy(anywhere)
	if place.is_finite(): return place
	for attempt in 14:
		var way := _rng.randf() * TAU
		var reach := _rng.randf_range(NEAR if anywhere else 13.0, 17.0 if anywhere else FAR)
		var spot := at + Vector3(cos(way), 0, sin(way)) * reach
		if not anywhere and _in_view(spot): continue
		if not free_spot(spot): continue
		# The ground there may be higher or lower than where the player stands.
		spot.y = world.ground_surface_y(spot)
		if anywhere or not _in_view(spot): return spot
	return Vector3.INF


func _stand(id: String, spot: Vector3) -> Visitor:
	var made := Visitor.new()
	add_child(made)
	made.enter(self, id, spot)
	figures.append(made)
	return made


func _dismiss(figure: Visitor) -> void:
	if speaking == figure: _hush()
	figures.erase(figure)
	for other in figures:
		if other.leader == figure: other.leader = null
	remove_child(figure)
	figure.queue_free()


## Inside the picture, with a person's width to spare.
func _in_view(spot: Vector3) -> bool:
	var lens: Camera3D = world.view_lens()
	if not is_instance_valid(lens): return false
	var view := get_viewport().get_visible_rect().size
	var tall := lens.size * 0.5
	var from := spot + Vector3(0, 1.0, 0) - lens.global_position
	return absf(from.dot(lens.global_basis.x)) < tall * view.x / maxf(view.y, 1.0) + 1.2 and absf(from.dot(lens.global_basis.y)) < tall + 1.8


# --- Ground --------------------------------------------------------------------------

## Ground they may use: the island's own walking rules, never behind a shut gate.
func stand_ok(spot: Vector3) -> bool:
	var region := DistrictSites.ruling(Vector2(spot.x, spot.z))
	if not region.is_empty() and not (is_instance_valid(world.district_host) and world.district_host.gate_is_open(region)): return false
	return world.is_walkable(spot)


## A place to stop: clear of stalls, talk spots and each other.
func free_spot(spot: Vector3, who: Visitor = null) -> bool:
	if not stand_ok(spot) or in_front(spot): return false
	for other in figures:
		if other != who and Vector2(other.position.x - spot.x, other.position.z - spot.z).length() < ELBOW: return false
	return not _solid(spot + Vector3(0, 0.55, 0), spot + Vector3(0, 0.55, 0.01))


## Right before a stall, a door or somebody the player wants to talk to.
func in_front(spot: Vector3) -> bool:
	for list: Array in [world.points, world.talk_spots]:
		for point: Dictionary in list:
			var there: Vector3 = point.position
			if absf(there.x - spot.x) < CLEAR_OF_POINTS and absf(there.z - spot.z) < CLEAR_OF_POINTS: return true
	return false


## Where somebody's company stands: at one side or the other, never before a stall.
func beside(who: Visitor) -> Vector3:
	for side: float in [-0.95, 0.95] if who._left else [0.95, -0.95]:
		var spot := who.position + Vector3(side, 0, 0.35)
		if stand_ok(spot) and not in_front(spot): return spot
	return Vector3.INF


## Straight on without a wall, a drop or water on the way.
func way_clear(from: Vector3, to: Vector3) -> bool:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var steps := maxi(1, ceili(flat.length() / STEP))
	var ground: float = world.ground_surface_y(from)
	for number in range(1, steps + 1):
		var spot := from + flat * (float(number) / steps)
		if not stand_ok(spot): return false
		var next: float = world.ground_surface_y(spot)
		if absf(next - ground) > RISE: return false
		ground = next
	var lift := Vector3(0, 0.55, 0)
	return not _solid(Vector3(from.x, world.ground_surface_y(from), from.z) + lift, Vector3(to.x, ground, to.z) + lift)


func _solid(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.hit_from_inside = true
	if world.player is CollisionObject3D: query.exclude = [world.player.get_rid()]
	return not world.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Somewhere to go next. Half of the time it is something to look at.
func errand(who: Visitor) -> Vector3:
	for attempt in 6:
		var goal := Vector3.INF
		if attempt < 3 and not world.points.is_empty():
			var sight: Dictionary = world.points[_rng.randi_range(0, world.points.size() - 1)]
			var there: Vector3 = sight.position
			if Vector2(there.x - who.position.x, there.z - who.position.z).length() < 12.0:
				var side := _rng.randf_range(-0.4, PI + 0.4)
				goal = there + Vector3(cos(side), 0, sin(side)) * _rng.randf_range(2.5, 3.4)
		if not goal.is_finite():
			var way := _rng.randf() * TAU
			goal = who.position + Vector3(cos(way), 0, sin(way)) * _rng.randf_range(3.0, 8.0)
		if free_spot(goal, who) and not queue.holds(goal) and way_clear(who.position, goal): return goal
	return Vector3.INF


# --- Talking -------------------------------------------------------------------------

func _listen(at: Vector3, delta := 0.0) -> void:
	if is_instance_valid(speaking):
		var gap := Vector2(speaking.position.x - at.x, speaking.position.z - at.z).length()
		speaking.talk -= delta
		if speaking.talk > 0.0 and gap < FORGET and not world.blocked and not gathered: return
		_hush()
	if world.blocked or gathered or not world.nearest.is_empty() or is_instance_valid(world.ride_host) and world.ride_host.is_riding(): return
	for figure in figures:
		# Nobody stops for a chat in a doorway.
		if figure.told or in_front(figure.position) or Vector2(figure.position.x - at.x, figure.position.z - at.z).length() > HEAR: continue
		speaking = figure
		figure.told = true
		figure.talk = TALK
		var row := person(figure.id)
		spoke.emit(figure, str(row.name), str(row.line))
		return


func _hush() -> void:
	if speaking == null: return
	if is_instance_valid(speaking): speaking.talk = 0.0
	speaking = null
	spoke.emit(null, "", "")


# --- Photos --------------------------------------------------------------------------

## The player's camera comes up: the nearest few walk over and stand with them.
func gather(at: Vector3, across: Vector3) -> void:
	gathered = true
	_hush()
	var near := figures.filter(func(figure: Visitor) -> bool: return figure.position.distance_to(at) < PHOTO_REACH)
	near.sort_custom(func(a: Visitor, b: Visitor) -> bool: return a.position.distance_to(at) < b.position.distance_to(at))
	var away := across.cross(Vector3.UP)
	var free := PLACES.duplicate()
	for figure: Visitor in near:
		figure.leader = null
		var best := Vector3.INF
		var chosen := -1
		for index in free.size():
			var spot: Vector3 = at + across * free[index].x - away * free[index].y
			if not stand_ok(spot) or not way_clear(figure.position, spot): continue
			if not best.is_finite() or spot.distance_to(figure.position) < best.distance_to(figure.position):
				best = spot
				chosen = index
		if chosen >= 0: free.remove_at(chosen)
		figure.pose_at(best)


func release() -> void:
	gathered = false
	for figure in figures: figure.relax()


## A new pose from the player: some of them change theirs too.
func answer() -> void:
	for figure in figures: figure.change_pose(_rng.randf() < 0.65)


## Everybody stops for the fireworks.
func fireworks() -> bool:
	if not is_instance_valid(_events): _events = world.get_node_or_null("IslandEvents")
	return is_instance_valid(_events) and _events.active_id == "fireworks"


func _face_sun() -> void:
	if world == null or not world.is_inside_tree(): return
	for figure in figures: figure.face_sun()


## One person who is back. The node stands on the ground between their soles.
class Visitor extends Node3D:
	## Seconds to turn round, the head first.
	const TURN := 0.24
	var id := ""
	var look := ""
	var shown_name := ""
	## Metres from sole to crown.
	var tall := 1.8
	var leader: Visitor
	var told := false
	var talk := 0.0
	var cell := ""
	var _park: Node3D
	var _cells: Dictionary
	var _sprite: Sprite3D
	var _shadow: Silhouette
	var _material: ShaderMaterial
	var _left := false
	var _drawn_left := false
	## The share of the last step that went across the screen, right is above 0.
	var _across := 0.0
	var _goal := Vector3.INF
	var _rest := 0.0
	var _pace := 1.1
	var _stride := 0.45
	var _walked := 0.0
	var _speed := 0.0
	## How far the soles are behind the body, and how much of a turn is done.
	var _slip := 0.0
	var _turned := 1.0
	var _posing := false
	var _pose := "pose"
	var _glad := 0.0
	## Their place at a ride's gate, if they have one.
	var post := Vector3.INF

	func enter(park: Node3D, who: String, spot: Vector3) -> void:
		_park = park
		id = who
		var row: Dictionary = park.person(who)
		shown_name = str(row.name)
		look = str(row.look).get_slice("_", 0)
		name = "Homecomer_" + who.replace(":", "_")
		var body: Dictionary = park.table().looks[look]
		_cells = body.cells
		tall = float(body.height)
		var short := tall / 1.8
		_pace = park._rng.randf_range(0.85, 1.25) * lerpf(1.25, 1.0, short)
		_stride = 0.5 * short
		position = spot
		_left = park._rng.randf() < 0.5
		_rest = park._rng.randf_range(0.0, 3.0)
		_sprite = Sprite3D.new()
		_sprite.texture = load(ART % str(row.look))
		_sprite.region_enabled = true
		_sprite.pixel_size = 1.0 / float(park.table().pixels_per_metre)
		_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_material = park.world._set_living_sprite_material(_sprite, 1, position.x, 0.5, 0, false)
		_material.set_shader_parameter("body_room", 0.2)
		_sprite.extra_cull_margin = 0.3
		add_child(_sprite)
		_drawn_left = _left
		_shadow = Silhouette.new()
		add_child(_shadow)
		if not park.world.material_cache.has("actor_contact"): park.world._make_contact_shadow_material(true)
		var mark := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = BODY
		mark.mesh = plane
		mark.material_override = park.world.material_cache.actor_contact
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.position.y = 0.03
		add_child(mark)
		_show("own" if _rest > 1.2 else "look")
		face_sun()

	func face_sun() -> void:
		var sun: DirectionalLight3D = _park.world._host().sun
		if is_instance_valid(sun): _shadow.face_light(-sun.global_basis.z, _park.world._view_basis.x)

	## Back this very moment: arms up first, then what they have to say.
	func greet() -> void:
		_glad = 2.4
		_rest = 6.0
		_show("pose")

	func live(delta: float, player: Vector3) -> void:
		_turned = 1.0 if _park._still else minf(1.0, _turned + delta / TURN)
		_act(delta, player)
		_carry_body(delta)

	## The soles stay on the ground while the body goes on; the picture in between
	## bends at the hips. Standing, they come back under it.
	func _carry_body(delta: float) -> void:
		var walking := _goal.is_finite() and cell in ["walk", "pass"]
		var share := fposmod(_walked / _stride, 1.0)
		if not walking:
			_slip = move_toward(_slip, 0.0, delta * 1.6)
			_speed = 0.0
		else: _slip = (0.5 - fposmod(share * 2.0, 1.0)) * _stride * 0.5 * _across
		var wide := absf(float(_material.get_shader_parameter("body_wide")))
		_material.set_shader_parameter("body_slip", _slip / wide)
		# Lowest with the legs apart, highest as one passes the other.
		_material.set_shader_parameter("body_dip", 0.007 * (1.0 + cos((share - 0.25) * TAU)) if walking else 0.0)
		_material.set_shader_parameter("body_turn", _turned)

	func _act(delta: float, player: Vector3) -> void:
		if _glad > 0.0 and not _posing:
			_glad -= delta
			_turn_to(player)
			_show("pose")
			return
		if talk > 0.0:
			_turn_to(player)
			_show("look")
			return
		if _goal.is_finite():
			_walk(delta, player)
			return
		if _posing:
			_turn_to(player)
			_show(_pose)
			return
		if _park.fireworks():
			_show("pose" if fposmod(_rest + _walked + position.x, 1.0) < 0.5 else "look")
			return
		if post.is_finite():
			_attend(delta)
			return
		_rest -= delta
		# Nobody leaves before they have said what they came for.
		if _rest > 0.0 or _park._still or id.begins_with(SAVED) and not told and Vector2(player.x - position.x, player.z - position.z).length() < NEAR: return
		if is_instance_valid(leader):
			var beside: Vector3 = _park.beside(leader)
			if beside.is_finite() and beside.distance_to(position) > 1.3 and _park.way_clear(position, beside):
				_goal = beside
				return
			if not _park.in_front(position):
				_pause(0.5)
				return
		_goal = _park.way_home(self, player) if told and id.begins_with(SAVED) else _park.errand(self)
		if not _goal.is_finite(): _pause(0.3 if _park.in_front(position) else 2.0)

	func busy() -> bool:
		return _posing or talk > 0.0 or _glad > 0.0

	func take_post(spot: Vector3) -> void:
		post = spot
		leader = null
		for other: Visitor in _park.figures:
			if other.leader == self: other.leader = null
		_goal = Vector3.INF
		_rest = minf(_rest, 0.4)

	func leave_post() -> void:
		post = Vector3.INF
		_goal = Vector3.INF
		_pause(_park._rng.randf_range(0.6, 3.0))

	## In line: look at the gate, fidget. While the player rides: look up and wave.
	func _attend(delta: float) -> void:
		_rest -= delta
		if Vector2(post.x - position.x, post.z - position.z).length() > 0.3 and not _park._still:
			if _rest > 0.0: return
			if _park.way_clear(position, post): _goal = post
			else: _park.queue.give_up(self)
			return
		var car: Vector3 = _park.queue.car()
		if car.is_finite():
			_turn_to(car)
			var close := Vector2(car.x - position.x, car.z - position.z).length() < RideQueue.WAVE
			# Everybody in their own time, and with a rest in between.
			var beat: float = _park.queue.clock() + absf(position.x) * 0.7 + absf(position.z) * 0.3
			_show("pose" if _park._still or close and fposmod(beat, 5.0) < 3.4 and fposmod(beat, 0.8) < 0.5 else "look")
			return
		_turn_to(_park.queue.gate())
		if _rest > 0.0 or _park._still: return
		_rest = _park._rng.randf_range(2.0, 5.5)
		_show("own" if cell != "own" and _park._rng.randf() < 0.6 else "look")

	func _walk(delta: float, player: Vector3) -> void:
		var flat := Vector3(_goal.x - position.x, 0, _goal.z - position.z)
		# Nobody starts or stops at full speed.
		var full := _pace * (2.2 if _posing else 1.0)
		_speed = minf(move_toward(_speed, full, delta * full * 5.0), maxf(full * 0.35, sqrt(2.0 * full * 4.0 * flat.length())))
		var reach := _speed * delta
		if _park._still or flat.length() <= reach:
			position.x = _goal.x
			position.z = _goal.z
			_goal = Vector3.INF
			_settle()
			if not _posing: _pause(0.5 if _park.in_front(position) else _park._rng.randf_range(2.5, 6.5))
			return
		var way := flat.normalized()
		var next := position + way * reach
		# Nobody walks through the player: they stop and let them pass.
		var gap := Vector2(next.x - player.x, next.z - player.z)
		if not _posing and gap.length() < 0.8 and gap.dot(Vector2(way.x, way.z)) < 0.0:
			_wait_a_moment()
			return
		# The way was looked at in steps; a corner between two of them still counts.
		if not _park.stand_ok(next):
			_wait_a_moment()
			return
		position.x = next.x
		position.z = next.z
		_settle()
		var across: float = way.dot(_park.world._view_basis.x)
		if absf(across) > 0.12: _left = across < 0.0
		_across = across
		_walked += reach
		_show("walk" if fposmod(_walked / _stride, 1.0) < 0.5 else "pass")

	## Stopped halfway. In front of a door or a stall they move on at once.
	func _wait_a_moment() -> void:
		_goal = Vector3.INF
		_pause(1.2 if _park.free_spot(position, self) else 0.2)

	func _settle() -> void:
		position.y = _park.world.ground_surface_y(position)

	func _pause(seconds: float) -> void:
		_rest = seconds
		_show("own" if seconds > 2.4 and _park._rng.randf() < 0.7 else "look")

	func pose_at(spot: Vector3) -> void:
		_posing = true
		talk = 0.0
		_pose = "pose"
		_goal = spot
		if spot.is_finite() and spot.distance_to(position) < 0.3: _goal = Vector3.INF

	func change_pose(cheer: bool) -> void:
		if _posing: _pose = "pose" if cheer else "own" if _pose != "own" else "look"

	func relax() -> void:
		_posing = false
		_goal = Vector3.INF
		_pause(1.5)

	func _turn_to(there: Vector3) -> void:
		var across: float = (there - position).dot(_park.world._view_basis.x)
		if absf(across) > 0.3 and _left != (across < 0.0):
			_left = across < 0.0
			_show(cell, true)

	func _show(next: String, again := false) -> void:
		if next == cell and _sprite.flip_h == _left and not again: return
		cell = next
		var area: Array = _cells[next]
		var size := Vector2(area[2], area[3])
		if _left != _drawn_left:
			_drawn_left = _left
			_turned = 1.0 if _park._still else 1.0 - _turned
			_material.set_shader_parameter("body_turn", _turned)
		_sprite.flip_h = _left
		_sprite.region_rect = Rect2(Vector2(area[0], area[1]), size)
		var across := (size.x * 0.5 - float(area[4])) * (-1.0 if _left else 1.0)
		_sprite.offset = Vector2(across, size.y * 0.5)
		var sheet := _sprite.texture.get_size()
		_material.set_shader_parameter("uv_rect", Vector4(area[0] / sheet.x, area[1] / sheet.y, size.x / sheet.x, size.y / sheet.y))
		_material.set_shader_parameter("body_wide", size.x * _sprite.pixel_size * (-1.0 if _left else 1.0))
		_material.set_shader_parameter("body_frame", Vector4(float(area[4]) / size.x, 1.0, 0.6, 0.0))
		var view: Basis = _park.world._view_basis
		_shadow.configure_static(_sprite, view.x * across * _sprite.pixel_size, size.y * _sprite.pixel_size / view.y.y)
