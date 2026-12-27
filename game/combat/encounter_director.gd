extends Node3D
## Keeps at most two clearing machines walking near the player, only on worn
## ground, away from stalls, people and gates. Everything else about fights is
## asleep until one of them and the walker meet. It decides who and where;
## EncounterFlow decides what happens then.

signal encounter_requested(encounter: String, opening: String, at: Vector3)
signal notice_requested(text: String)
## The bag from a lost fight was picked up.
signal bag_taken(parts: int)

const Patrol = preload("res://game/combat/island_patrol.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Ledger = preload("res://game/combat/refit_ledger.gd")
const ArenaSet = preload("res://game/combat/stage/arena_set.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const DistrictSites = preload("res://game/world/district_sites.gd")

const MOST_AWAKE := 2
const NEAR := 13.0
const FAR := 25.0
const FORGET := 42.0
const APART := 14.0
## Clear of anything the walker can talk to or play.
const POINT_CLEARANCE := 5.5
const SHELTER := 3.2
## How far past the last lamp a walker is led.
const DARK := 9.0
const FIRST_WAIT := 4.0
const WAIT := 7.0
## A cleared beat stays empty this long.
const REST_SECONDS := 75.0
const POINT_ID := "patrol"
const BAG_ID := "parts_bag"

var world: Node3D
## Reused for its walking rules and its idea of "free to roam".
var guide: Node3D
var patrols: Array[Patrol] = []
var _rng := RandomNumberGenerator.new()
## While set, no new machine comes out: the park belongs to someone still
## finding out what a sticker is.
var quiet := false
var _wait := FIRST_WAIT
var _grace := 0.0
var _last_player := Vector3.INF
var _upkeep := Vector4(0, 2, 40, 56)
var _bag: Sprite3D
var _progress: Node
var _announced: Dictionary = {}
var _point := {"id": POINT_ID, "label": "從背後下手", "position": Vector3.ZERO, "marker": null}
var _bag_point := {"id": BAG_ID, "label": "撿回零件", "position": Vector3.ZERO, "marker": null}


static func attach(owner_world: Node3D, walking_rules: Node3D) -> Node3D:
	var director: Node3D = new()
	director.name = "EncounterDirector"
	director.world = owner_world
	director.guide = walking_rules
	owner_world.add_child(director)
	return director


func _ready() -> void:
	_rng.randomize()
	_progress = get_node_or_null("/root/Progress")
	var line: Variant = ProjectSettings.get_setting("shader_globals/snapland_upkeep", {})
	if line is Dictionary and line.get("value") is Vector4: _upkeep = line.value
	refresh_bag()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player): return
	advance(delta, world.player.global_position)


## One step; tests drive this with a simulated walker.
func advance(delta: float, player: Vector3) -> void:
	if not is_instance_valid(guide) or not guide.is_free(): return
	var speed := player.distance_to(_last_player) / delta if _last_player.is_finite() and delta > 0.0 else 0.0
	_last_player = player
	_grace = maxf(0.0, _grace - delta)
	for index in range(patrols.size() - 1, -1, -1):
		var patrol := patrols[index]
		if patrol.gap(player) > FORGET:
			_dismiss(index)
			continue
		if _grace > 0.0: continue
		if patrol.advance(delta, player, speed) == "caught":
			encounter_requested.emit(patrol.encounter, "caught", patrol.position)
			return
	_wait -= delta
	if _wait <= 0.0 and not quiet:
		_wait = WAIT
		if not _call_boss(player) and patrols.size() < MOST_AWAKE: spawn_near(player)
	_offer(player)


## Where the nearest machine is, for whoever shows the player the way. With none
## about, the next one comes out at once; under the park's lamps, where they never
## walk, it is the first dark stretch of the avenue.
func lead(player: Vector3) -> Vector3:
	var nearest := Vector3.INF
	for patrol in patrols:
		if not nearest.is_finite() or patrol.gap(player) < player.distance_to(nearest): nearest = patrol.position
	if nearest.is_finite(): return nearest
	if not is_worn(player): return Vector3(_upkeep.x, player.y, _upkeep.y - _upkeep.z - DARK)
	_wait = minf(_wait, 0.2)
	return Vector3.INF


## True where a machine may walk.
func can_stand(spot: Vector3) -> bool:
	return is_worn(spot) and guide.stand_ok(spot) and _clear(spot, SHELTER)


func ground(spot: Vector3) -> float:
	return world.ground_surface_y(spot)


## People, stalls and gates keep their lights on: machines do not follow there.
func sheltered(player: Vector3) -> bool:
	return not is_worn(player) or not _clear(player, 1.4)


func is_worn(spot: Vector3) -> bool:
	return Vector2(spot.x - _upkeep.x, spot.z - _upkeep.y).length() > _upkeep.z + 3.0


func _clear(spot: Vector3, reach: float) -> bool:
	for point: Dictionary in world.points:
		var at: Vector3 = point.position
		if Vector2(at.x - spot.x, at.z - spot.z).length() < reach: return false
	return true


func spawn_near(player: Vector3) -> bool:
	for attempt in range(18):
		var angle := _rng.randf() * TAU
		var spot := player + Vector3(cos(angle), 0, sin(angle)) * _rng.randf_range(NEAR, FAR)
		if not can_stand(spot) or not _clear(spot, POINT_CLEARANCE) or guide.on_screen(spot, player): continue
		if patrols.any(func(other: Patrol) -> bool: return other.gap(spot) < APART): continue
		var way := _beat_at(spot)
		if way == Vector2.ZERO: continue
		var region := DistrictSites.ruling(Vector2(spot.x, spot.z))
		add_patrol(_choose(region if not region.is_empty() else "welcome"), spot, way)
		return true
	return false


## Once a district's machines have all been beaten, its boss comes out to stand
## where they walked, until he has been beaten too.
func _call_boss(player: Vector3) -> bool:
	if patrols.any(func(other: Patrol) -> bool: return other.waiting) or not is_instance_valid(_progress): return false
	var region := DistrictSites.ruling(Vector2(player.x, player.z))
	var boss := Ledger.boss_due(_progress.refit, region)
	if boss.is_empty(): return false
	for attempt in range(18):
		var angle := _rng.randf() * TAU
		var spot := player + Vector3(cos(angle), 0, sin(angle)) * _rng.randf_range(NEAR * 0.8, FAR * 0.8)
		if not can_stand(spot) or not _clear(spot, POINT_CLEARANCE) or guide.on_screen(spot, player): continue
		add_patrol(boss, spot, Vector2.RIGHT)
		if not _announced.has(boss):
			_announced[boss] = true
			notice_requested.emit("%s跑出來了，他在附近等你。" % Enemies.body(Encounters.TABLE[boss].boss).name)
		return true
	return false


## The direction with room to walk back and forth, or zero.
func _beat_at(spot: Vector3) -> Vector2:
	var start := _rng.randf() * PI
	for turn in range(6):
		var way := Vector2.from_angle(start + PI * turn / 6.0)
		var free := true
		for reach: float in [-3.4, -1.7, 1.7, 3.4]:
			if not can_stand(spot + Vector3(way.x, 0, way.y) * reach):
				free = false
				break
		if free: return way
	return Vector2.ZERO


## Fights never seen before come first; after that any of the district's.
func _choose(region: String) -> String:
	var list := Encounters.patrols(region)
	if list.is_empty(): list = Encounters.patrols("welcome")
	var best: Dictionary = _progress.refit.best if is_instance_valid(_progress) else {}
	for id in list:
		if not best.has(id) and not patrols.any(func(other: Patrol) -> bool: return other.encounter == id): return id
	return list[_rng.randi() % list.size()]


func add_patrol(encounter: String, spot: Vector3, way: Vector2) -> Patrol:
	var patrol := Patrol.new()
	add_child(patrol)
	patrol.setup(world, self, encounter, str(Encounters.TABLE[encounter].waves[0][0]), Vector3(spot.x, ground(spot), spot.z), way)
	patrols.append(patrol)
	# Its arena loads on a thread while the walker is still looking at it.
	if is_instance_valid(_progress): Arenas.hour = str(_progress.settings.get("time_phase", "noon"))
	ArenaSet.request(str(Encounters.TABLE[encounter].arena))
	return patrol


func _dismiss(index: int) -> void:
	patrols[index].queue_free()
	patrols.remove_at(index)


## Called after a fight: the one that was fought is gone, the rest stand back.
func after_fight(encounter: String, won: bool) -> void:
	_grace = 2.5
	for index in range(patrols.size() - 1, -1, -1):
		var patrol := patrols[index]
		if patrol.encounter == encounter and won: _dismiss(index)
		else:
			patrol.position = patrol.home
			patrol.state = Patrol.State.WALK
			patrol.alert = 0.0
	_wait = REST_SECONDS if won else WAIT
	refresh_bag()


# --- what the walker can do ------------------------------------------------------

func _offer(player: Vector3) -> void:
	if is_instance_valid(_bag) and _bag.visible and _bag.position.distance_to(player) < 1.8:
		_bag_point.position = _bag.position
		_put_forward(_bag_point, player)
		return
	for patrol in patrols:
		if patrol.can_ambush(player):
			_point.position = patrol.position
			_point.label = "迎戰%s" % Enemies.body(patrol.kind).name if patrol.waiting else "從背後下手"
			_put_forward(_point, player)
			return


func _put_forward(point: Dictionary, player: Vector3) -> void:
	var current: Dictionary = world.nearest
	if not current.is_empty() and not str(current.get("id", "")) in [POINT_ID, BAG_ID] and player.distance_to(current.position) < player.distance_to(point.position): return
	world.nearest = point
	world._set_interaction_marker(null)


## The world's interaction route. True when the id belongs here.
func activate(id: String) -> bool:
	if id == BAG_ID:
		take_bag()
		return true
	if id != POINT_ID: return false
	var player: Vector3 = world.player.global_position
	for patrol in patrols:
		if patrol.can_ambush(player):
			encounter_requested.emit(patrol.encounter, "" if patrol.waiting else "sneak", patrol.position)
			break
	return true


# --- the bag from a lost fight ----------------------------------------------------

func refresh_bag() -> void:
	var spot := Ledger.dropped_spot(_progress.refit) if is_instance_valid(_progress) else Vector3.INF
	if not spot.is_finite():
		if is_instance_valid(_bag): _bag.hide()
		return
	if not is_instance_valid(_bag):
		_bag = Sprite3D.new()
		_bag.texture = _bag_picture()
		_bag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_bag.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_bag.pixel_size = 0.032
		_bag.offset = Vector2(0, 8)
		add_child(_bag)
	_bag.position = spot
	_bag.show()


func take_bag() -> void:
	if not is_instance_valid(_progress): return
	var taken: Variant = _progress.update_refit(func(ledger: Dictionary) -> int: return Ledger.pick_up(ledger))
	if taken is int and taken > 0:
		notice_requested.emit("撿回了 %d 個零件" % taken)
		bag_taken.emit(taken)
	refresh_bag()


## A canvas tool bag with one lamp on it, 20 by 16 pixels.
func _bag_picture() -> Texture2D:
	const ROWS := ["......######......", ".....#......#.....", "....##......##....", "..##############..", ".#oooooooooooooo#.", "#oooooooooooooooo#", "#ooosssoooosssooo#", "#oooooooLLooooooo#", "#oooooooLLooooooo#", "#ooosssoooosssooo#", "#oooooooooooooooo#", "#dddddddddddddddd#", ".################."]
	const INK := {"#": Color("#14100c"), "o": Color("#6d5a3e"), "s": Color("#a98a55"), "d": Color("#463a28"), "L": Color("#ffb45a")}
	var picture := Image.create_empty(18, 16, false, Image.FORMAT_RGBA8)
	for y in range(ROWS.size()):
		for x in range(18):
			var ink: String = ROWS[y][x]
			if INK.has(ink): picture.set_pixel(x, y + 3, INK[ink])
	return ImageTexture.create_from_image(picture)
