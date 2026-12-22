extends "res://game/world/park_world.gd"
## Yoyo Hotel (幽幽旅館): capsules rented by the hour at the south end of the west
## breakwater, to people with nowhere else to lie down. Its front door faces the
## coastal loop to the north; inside, four rooms stand side by side under the stack
## and open south onto a long terrace: the lobby with its bell and meters, the
## corridor between ward screens, the lost-property room and the last guest room.
## This script owns what the player can do here (the floors, every interaction
## point, the twelve kept stand sites); hotel_scenery builds the place and
## hotel_life runs the staff machines and everything else that still moves.

const Kit := preload("res://game/world/scenery_kit.gd")
const Scenery := preload("res://game/world/hotel_scenery.gd")
const Life := preload("res://game/world/hotel_life.gd")
const Marquee = preload("res://game/world/rift_marquee.gd")
const ArcadeStands := preload("res://game/world/arcade_stands.gd")
const StandSites := preload("res://game/world/stand_sites.gd")
const GROUND_Y := 0.20
## Island ground height outside the hotel's own floors.
const LAWN_Y := 0.055
## Just inside the front door, where fast travel and the free return stand.
const ENTRY := Vector3(-9.0, GROUND_Y, -11.6)
const BOUNDS := Rect2(-17, -15, 34, 30)
## Each area is a room under the back wall and the stretch of terrace in front
## of it. `number` is the room plate on its signpost.
const AREAS: Array[Dictionary] = [
	{"id": "lobby", "label": "櫃檯大廳", "number": "101", "room": Rect2(-16.6, -13.4, 11.4, 10.4), "terrace": Rect2(-16.6, -3.0, 11.4, 11.0)},
	{"id": "corridor", "label": "折頁走廊", "number": "102", "room": Rect2(-5.2, -13.4, 7.2, 11.6), "terrace": Rect2(-5.2, -1.8, 7.2, 12.4)},
	{"id": "lost", "label": "失物室", "number": "103", "room": Rect2(2.0, -13.4, 7.0, 10.0), "terrace": Rect2(2.0, -3.4, 7.0, 12.4)},
	{"id": "dream", "label": "夢境客房", "number": "104", "room": Rect2(9.0, -13.4, 7.6, 11.0), "terrace": Rect2(9.0, -2.4, 7.6, 12.0)},
]
## Where each room's landmark is, for the interaction points and the machines.
const DESK := Vector3(-13.2, GROUND_Y, -10.0)
const BELL_POINT := Vector3(-13.2, GROUND_Y, -8.2)
const CORRIDOR_POINT := Vector3(-1.6, GROUND_Y, -8.4)
const LOST_TOWER := Vector3(6.0, GROUND_Y, -10.2)
const LOST_POINT := Vector3(5.2, GROUND_Y, -6.6)
const BED := Vector3(12.8, GROUND_Y, -11.8)
const DREAM_POINT := Vector3(12.8, GROUND_Y, -6.2)
## Room-number signposts at each room's front corner: fixed landmarks to find your way by.
const SIGNPOSTS: Array[Vector3] = [Vector3(-6.0, GROUND_Y, -2.4), Vector3(1.3, GROUND_Y, -1.2), Vector3(8.3, GROUND_Y, -2.8), Vector3(15.9, GROUND_Y, -1.8)]
## Twelve stand sites kept for the hotel's arcade games, three on each stretch
## of terrace. `stand` is the centre of the booth (ArcadeStands.FOOTPRINT) and
## `point` where the visitor stands to play. A site shows a taped-off crate
## and a "準備中" tag until an ArcadeStands row for "hotel" uses the same `stand`.
const STAND_SITES: Array[Dictionary] = [
	{"area": "lobby", "stand": Vector3(-14.6, GROUND_Y, 4.4), "point": Vector3(-13.65, GROUND_Y, 5.75)},
	{"area": "lobby", "stand": Vector3(-11.0, GROUND_Y, 5.6), "point": Vector3(-10.05, GROUND_Y, 6.95)},
	{"area": "lobby", "stand": Vector3(-7.4, GROUND_Y, 4.4), "point": Vector3(-6.45, GROUND_Y, 5.75)},
	{"area": "corridor", "stand": Vector3(-3.6, GROUND_Y, 4.6), "point": Vector3(-2.65, GROUND_Y, 5.95)},
	{"area": "corridor", "stand": Vector3(0.4, GROUND_Y, 4.6), "point": Vector3(1.35, GROUND_Y, 5.95)},
	{"area": "corridor", "stand": Vector3(-1.6, GROUND_Y, 8.2), "point": Vector3(-0.65, GROUND_Y, 9.55)},
	{"area": "lost", "stand": Vector3(3.6, GROUND_Y, 3.4), "point": Vector3(4.55, GROUND_Y, 4.75)},
	{"area": "lost", "stand": Vector3(7.4, GROUND_Y, 3.4), "point": Vector3(8.35, GROUND_Y, 4.75)},
	{"area": "lost", "stand": Vector3(5.5, GROUND_Y, 6.8), "point": Vector3(6.45, GROUND_Y, 8.15)},
	{"area": "dream", "stand": Vector3(10.8, GROUND_Y, 3.6), "point": Vector3(11.75, GROUND_Y, 4.95)},
	{"area": "dream", "stand": Vector3(14.8, GROUND_Y, 3.6), "point": Vector3(15.75, GROUND_Y, 4.95)},
	{"area": "dream", "stand": Vector3(12.8, GROUND_Y, 7.0), "point": Vector3(13.75, GROUND_Y, 8.35)},
]
const LOST_ITEMS := ["一隻襪子，另一隻在 907", "寫到明天的日記", "停在 23:58 的懷錶", "印著舊公司名字的傘", "半瓶安眠藥，借條一張", "兒童手環，刷不出名字"]

var _kit: Kit
var _scenery: Scenery
var _life: Life
var _lost_pick := 0


func _build_region_geometry() -> void:
	_kit = Kit.new(self)
	_scenery = Scenery.new(self, _kit)
	await _scenery.build()
	await build_pause()
	ArcadeStands.build(self, "hotel")
	_life = Life.new(self, _scenery)
	_life.build()
	await build_pause()
	Marquee.place(_kit, "hotel", Vector3(15.04, GROUND_Y, -6.82), Color("#22312c"), Color("#4d5f57"))
	_kit.finish()
	for lamp in lamps: lamp.set_meta(&"level", true)
	_point("region:welcome", "返回迎賓大道 · 免費", ENTRY)
	_point("hotel:bell", "櫃檯服務鈴 · 叮一下", BELL_POINT)
	_point("hotel:corridor", "折頁走廊 · 推一下屏風", CORRIDOR_POINT)
	_point("hotel:lost", "失物室 · 翻翻失物", LOST_POINT)
	_point("hotel:dream", "夢境客房 · 拍拍枕頭", DREAM_POINT)
	_build_curios()
	current_area = _area_at_position(ENTRY)


## Six more things to poke at. Each returns a line for the notice and stirs the place.
func _build_curios() -> void:
	add_curio("hotel:curio:pod", "敲艙門", Vector3(-1.6, GROUND_Y, -12.1), _life.knock_pod, "guard_break")
	add_curio("hotel:curio:meter", "投幣續時", Vector3(-6.75, GROUND_Y, -4.45), _life.feed_meter, "game_touch")
	add_curio("hotel:curio:lock", "按掌紋鎖", Vector3(-11.35, GROUND_Y, -11.75), _life.press_lock, "ui_deny")
	add_curio("hotel:curio:shoes", "翻鞋櫃", Vector3(3.7, GROUND_Y, -3.55), _life.open_locker, "game_touch")
	add_curio("hotel:curio:washer", "開洗衣機", Vector3(7.95, GROUND_Y, -11.65), _life.start_washer, "hit_heavy")
	add_curio("hotel:curio:vending", "按販賣機", Vector3(-6.2, GROUND_Y, -11.75), _life.press_vending, "game_touch")


## Sites still waiting for a game: no ArcadeStands row stands on them yet.
static func open_sites() -> Array[Dictionary]:
	return StandSites.open("hotel", STAND_SITES)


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


static func floors() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for area: Dictionary in AREAS:
		rects.append(area.room)
		rects.append(area.terrace)
	return rects


func _area_at_position(position: Vector3) -> String:
	var point := Vector2(position.x, position.z)
	for area: Dictionary in AREAS:
		if (area.room as Rect2).has_point(point) or (area.terrace as Rect2).has_point(point):
			return area.label
	return "櫃檯大廳"


func _on_floor_plan(point: Vector2) -> bool:
	for rect: Rect2 in floors():
		if rect.has_point(point): return true
	return false


func ground_surface_y(position: Vector3) -> float:
	return GROUND_Y if _on_floor_plan(Vector2(position.x, position.z)) else LAWN_Y


func _stands_on(point: Vector2) -> bool:
	return _on_floor_plan(point) or _open_ground(point)


func _safe_footing(position: Vector3) -> bool:
	var at := Vector2(position.x, position.z)
	return (_stands_on(at + Vector2(-0.30, -0.30)) and _stands_on(at + Vector2(0.30, -0.30))
		and _stands_on(at + Vector2(-0.30, 0.30)) and _stands_on(at + Vector2(0.30, 0.30)))


func is_walkable(position: Vector3) -> bool:
	return _safe_footing(position)


func _constrain_player(previous_position: Vector3) -> bool:
	if player_spot().y < -1.0 or not _safe_footing(previous_position):
		place_player(ENTRY)
		_host().settle_avatar()
		return true
	if not _safe_footing(player_spot()):
		_set_player_spot(previous_position)
		player.velocity = Vector3.ZERO
	return false


# --- What the rooms do -------------------------------------------------------

## The bell on the desk: the clerk rises behind the bars.
func ring_bell() -> String:
	_life.ring_bell()
	return "你按了鈴，過三秒它才響。"


func rustle_pages() -> String:
	_life.rustle_pages()
	return "屏風一片接著一片倒過去，後面還是屏風。"


## A different lost thing each time; the overhead rail runs on to show it off.
func browse_lost() -> String:
	var item: String = LOST_ITEMS[_lost_pick % LOST_ITEMS.size()]
	_lost_pick += 1
	_life.spin_luggage()
	return "你翻到%s。七年來都沒有人來領。" % item


func fluff_dream() -> String:
	_life.fluff_dream()
	return "枕頭底下有零錢，剛好夠付一個晚上的房錢。"


func _process(delta: float) -> void:
	super._process(delta)
	if _life == null: return
	if reduced_motion:
		_life.hold_still()
	elif not blocked:
		_life.animate(delta)


## The tubes are never switched off: a floor by day, everything there is by night.
func lamp_level(lamp: Light3D) -> float:
	return maxf(0.26, lamp_energy_for_phase * 1.35) * float(lamp.get_meta(&"strength", 1.0))


func set_time_of_day(phase_id: Variant) -> void:
	super.set_time_of_day(phase_id)
	if _scenery != null:
		_scenery.apply_time_of_day(lamp_energy_for_phase)

func map_snapshot() -> Dictionary:
	var areas: Array[Dictionary] = []
	for area: Dictionary in AREAS:
		areas.append({"id": area.id, "label": area.label, "rect": area.room})
		areas.append({"id": area.id, "label": area.label, "rect": area.terrace})
	var stops: Array[Dictionary] = []
	for point in points:
		# The map lists places to go; curios are for people who look around.
		if str(point.id).contains(":curio:"): continue
		stops.append({"id": point.id, "label": point.label, "position": point.position})
	var signs: Array[Dictionary] = []
	for index in AREAS.size():
		signs.append({"number": AREAS[index].number, "position": SIGNPOSTS[index]})
	var at: Vector3 = player_spot() if is_instance_valid(player) else ENTRY
	return {"bounds": BOUNDS, "land": floors(), "areas": areas, "points": stops, "signs": signs,
		"sites": STAND_SITES.map(func(site: Dictionary) -> Vector3: return site.stand),
		"player": at, "area": _area_at_position(at), "region": "hotel"}
