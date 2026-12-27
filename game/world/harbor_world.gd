extends "res://game/world/park_world.gd"
## The drowned container port: a ring of quays around a tidal basin and the old
## lighthouse, now a watchtower. This script owns what the player can do here
## (walkable land, the tide, the free ferry, every interaction point);
## harbor_scenery builds the place, harbor_life animates it and harbor_curios
## holds the small things that answer when touched.
const Kit := preload("res://game/world/scenery_kit.gd")
const Props := preload("res://game/world/harbor_props.gd")
const Scenery := preload("res://game/world/harbor_scenery.gd")
const Life := preload("res://game/world/harbor_life.gd")
const Curios := preload("res://game/world/harbor_curios.gd")
const BOUNDS := Rect2(-15, -12, 30, 24)
## West quay, east steel pier, north quay, south plank deck, watchtower islet, bridge.
const LAND: Array[Rect2] = [
	Rect2(-15, -12, 6, 24), Rect2(9, -12, 6, 24),
	Rect2(-9, -12, 18, 4), Rect2(-9, 8, 18, 4),
	Rect2(-4, -4, 8, 8), Rect2(-1, -8, 2, 4),
]
const SANDBAR := Rect2(-9, -1.5, 5, 3)
const SHORE_DOCK := Vector3(-12, 0.2, 9)
const LIGHTHOUSE_DOCK := Vector3(-2, 0.2, 2)
const GROUND_Y := 0.2
const LOW_WATER := -0.36
const HIGH_WATER := -0.04
const TIDE_SECONDS := 1.6
## Minigame entries: id, title, interaction point (x, z), stall placement, paint
## and the machine over its sign. "N" booths stand behind the point facing the camera,
## "D" booths stand diagonally behind it on the east pier, and "" has no booth.
const GAMES := [
	["game-013", "浪縫運貨", 12.0, 0.0, "D", "#30473f", "boat"],
	["game-014", "退潮插標", 12.0, 5.6, "D", "#6a3826", "flags"],
	["game-015", "借燈塔的光", 1.2, -0.6, "", "", ""],
	["game-016", "拖走浮台", 12.0, -4.6, "D", "#3c4b56", "rope"],
	["game-017", "蟹洞賭珠", -4.0, 10.2, "N", "#6a3826", "crab"],
	["game-018", "壓艙", 0.0, 10.2, "N", "#565d5f", "crates"],
	["game-019", "撈郵筒", 4.0, 10.2, "N", "#6b5733", "buoy"],
	["game-020", "截燈船", -4.0, -10.2, "N", "#30473f", "sail"],
	["game-021", "敲殼對暗號", 0.0, -10.2, "N", "#6a3826", "shell"],
	["game-022", "拔船", 4.0, -10.2, "N", "#3c4b56", "anchor"],
	["game-023", "偷三根羽毛", 12.0, -10.2, "N", "#6a3826", "gull"],
	["game-024", "值夜開閘", 12.0, 10.2, "D", "#30473f", "bell"],
]
## A stall keeps this far from its interaction point, which leaves 1.25 m clear.
const STALL_REACH := 1.85
var _high_tide := false
var _tide_blend := 0.0
var _kit: Kit
var _scenery: Scenery
var _life: Life

func _build_region_geometry() -> void:
	_kit = Kit.new(self)
	_scenery = Scenery.new(self, _kit)
	await _scenery.build()
	await build_pause()
	_build_entries()
	await build_pause()
	_life = Life.new(self, _scenery)
	_life.build()
	Curios.new(self, _scenery, _life).build()
	await build_pause()
	_kit.finish()
	_apply_tide()
	_life.hold_still()
	current_area = "潮汐碼頭"

func _build_entries() -> void:
	_point("region:welcome", "返回迎賓大道", Vector3(-12, GROUND_Y, 5))
	_point("harbor:tide", "潮汐鐘 · 換漲退潮", Vector3(-12, GROUND_Y, -1))
	_point("harbor:rift", "查看逆潮港", Vector3(-12, GROUND_Y, 2))
	# The sluice spans the quay over the point; the walkway passes between its pylons.
	Props.rift_gate(self, _kit, _scenery.cold, Vector3(-12, GROUND_Y, 2), 4.4)
	_point("harbor:ferry:shore", "免費渡船 · 前往燈塔", SHORE_DOCK)
	_point("harbor:ferry:lighthouse", "免費渡船 · 返回岸邊", LIGHTHOUSE_DOCK)
	_point("harbor:info:lighthouse", "燈塔 · 找人聊", Vector3(0, GROUND_Y, -2))
	var rows := {"north": [], "south": []}
	for index in range(GAMES.size()):
		var game: Array = GAMES[index]
		var at := Vector3(float(game[2]), GROUND_Y, float(game[3]))
		_point(game[0], "%s · 免費遊玩" % game[1], at)
		if game[4] == "": continue
		var diagonal: bool = game[4] == "D"
		var yaw := -PI * 0.25 if diagonal else 0.0
		var stall_at := at - Basis(Vector3.UP, yaw) * Vector3(0, 0, STALL_REACH)
		if not diagonal:
			# Row booths stand on their own steel bays that reach out over the water.
			stall_at.y += 0.03
			_kit.surface(_scenery.deck()).add(stall_at + Vector3(0, -0.3, -0.15), Vector3(2.7, 0.6, 1.8), Basis.IDENTITY, Props.STEEL.lightened(0.15))
			for side: float in [-1.0, 1.0]:
				_kit.posts().add(Vector3(stall_at.x + side * 1.25, -0.3, stall_at.z - 0.95), Vector3(0.26, 1.2, 0.26), Basis.IDENTITY, Props.RUST)
			rows["north" if stall_at.z < 0.0 else "south"].append(stall_at + Vector3(0, 2.96, -0.5))
		Props.stall(self, _kit, _scenery.cold, stall_at, yaw, game[1], Color(str(game[5])), game[6], index)
	# Stolen current runs from booth to booth, with a bulb where it sags.
	for row: Array in rows.values():
		row.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
		for index in range(row.size() - 1):
			for strand in 2:
				_scenery.cold.cable(row[index] + Vector3(0.8, -0.1 * strand, 0), row[index + 1] + Vector3(-0.8, 0.12 - 0.2 * strand, 0), 0.32 + 0.16 * strand, 0.024)

func set_time_of_day(phase_id: Variant) -> void:
	super.set_time_of_day(phase_id)
	if _scenery != null:
		var sunset := 1.0 if active_time_phase == "dusk" else 0.0
		_scenery.apply_time_of_day(_port_light(), air_target.sky, sunset)
		# The open bay around the port catches the same sky and lets go of it further out.
		if embedded_in != null and embedded_in.welcome_sea_material != null: embedded_in.welcome_sea_material.set_shader_parameter("evening", Vector4(position.x, position.z, 52.0, sunset))
	if _life != null: _life.set_searchlight(_port_light())

## The port keeps its lamps on through dawn and dusk; at noon the sun does it alone.
func _port_light() -> float:
	return 0.0 if active_time_phase == "noon" else maxf(lamp_energy_for_phase, 0.40)

func lamp_level(lamp: Light3D) -> float:
	return _port_light() * (4.2 if lamp is SpotLight3D else 1.45)

func _process(delta: float) -> void:
	super._process(delta)
	var target := 1.0 if _high_tide else 0.0
	if not is_equal_approx(_tide_blend, target):
		_tide_blend = target if reduced_motion else move_toward(_tide_blend, target, delta / TIDE_SECONDS)
		_apply_tide()
	if reduced_motion:
		_life.hold_still()
	elif not blocked:
		_life.animate(delta)

func _apply_tide() -> void:
	var eased := smoothstep(0.0, 1.0, _tide_blend)
	var water_y := lerpf(LOW_WATER, HIGH_WATER, eased)
	_scenery.apply_tide(eased, water_y)
	_life.set_water_level(water_y)

func _build_region_activities() -> void:
	pass

func _register_npc_activity() -> void:
	pass

func _build_player_floor() -> void:
	pass

func _player_spawn_position() -> Vector3:
	return SHORE_DOCK

func update_collection(_photos: Dictionary) -> void:
	pass

func ground_surface_y(position: Vector3) -> float:
	return GROUND_Y if _is_land(Vector2(position.x, position.z)) else -0.4

func _is_land(point: Vector2) -> bool:
	for rect in LAND:
		if rect.has_point(point): return true
	return (not _high_tide and SANDBAR.has_point(point)) or _open_ground(point)

func _safe_footing(position: Vector3) -> bool:
	var center := Vector2(position.x, position.z)
	for offset in [Vector2(-0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(0.3, 0.3)]:
		if not _is_land(center + offset): return false
	return true

func is_walkable(position: Vector3) -> bool:
	return _safe_footing(position)

func _constrain_player(previous_position: Vector3) -> bool:
	if player_spot().y < -1.0 or not _safe_footing(previous_position):
		_set_player_spot(SHORE_DOCK)
		player.velocity = Vector3.ZERO
		return true
	if not _safe_footing(player_spot()):
		_set_player_spot(previous_position)
		player.velocity = Vector3.ZERO
	return false

func _area_at_position(_position: Vector3) -> String:
	return "潮汐碼頭"

func set_tide(high: bool) -> void:
	if high == _high_tide: return
	if high and is_instance_valid(player) and SANDBAR.grow(0.3).has_point(Vector2(player_spot().x, player_spot().z)):
		_relocate(SHORE_DOCK)
	_high_tide = high
	if _scenery != null and is_instance_valid(_scenery.sandbar_body):
		_scenery.sandbar_body.collision_layer = 0 if high else 1
		_scenery.tide_label.text = "漲潮 · 沙洲封閉" if high else "退潮 · 沙洲可通行"
		_life.ring_bell()

func is_high_tide() -> bool:
	return _high_tide

func take_ferry(point_id: String) -> bool:
	if not is_instance_valid(player): return false
	match point_id:
		"harbor:ferry:shore":
			_relocate(LIGHTHOUSE_DOCK)
			_life.moor_ferry(1)
		"harbor:ferry:lighthouse":
			_relocate(SHORE_DOCK)
			_life.moor_ferry(0)
		_: return false
	return true

func _relocate(destination: Vector3) -> void:
	place_player(destination)
	_update_sprite_grounding()

func map_snapshot() -> Dictionary:
	var map_points: Array[Dictionary] = []
	for point in points:
		map_points.append({"id": point.id, "label": point.label, "position": point.position})
	return {"bounds": BOUNDS, "land": LAND.duplicate(), "sandbar": SANDBAR, "points": map_points, "player": player_spot(), "high_tide": _high_tide}
