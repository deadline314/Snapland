extends "res://game/world/park_world.gd"
## Sweetener plant: the old candy park, refitted and never cleaned. This script owns
## what the player can do here (walkable land, the temperature bench, the free
## return, every interaction point); candy_scenery builds the place and candy_life
## animates it. Local material observation never grants progress or rewards.
const Kit := preload("res://game/world/scenery_kit.gd")
const Props := preload("res://game/world/candy_props.gd")
const Scenery := preload("res://game/world/candy_scenery.gd")
const Life := preload("res://game/world/candy_life.gd")
const BOUNDS := Rect2(-13, -12, 26, 24)
## Main aisle, material lab, pipe gallery, loading dock and the channel bridge.
const LAND: Array[Rect2] = [
	Rect2(-4, -12, 8, 24), Rect2(-13, -5, 9, 10),
	Rect2(4, -9, 9, 9), Rect2(4, 5, 9, 7),
	Rect2(8, 0, 2, 5),
]
const GROUND_Y := 0.2
const ENTRY := Vector3(0, GROUND_Y, 9)
const TEMPERATURE_LABELS := ["冷 · 甜味劑結成硬塊", "溫 · 變軟，可以拉長", "熱 · 攤成一灘，流得快"]
const TEMPERATURE_SIGN_LABELS := ["冷｜結塊", "溫｜可拉長", "熱｜會流"]
const TEMPERATURE_SCALES := [Vector3(0.65, 1.1, 0.65), Vector3(1, 0.65, 1), Vector3(1.5, 0.2, 1.5)]
## The sample rests on the hot plate of the lab bench.
const SAMPLE_AT := Vector3(-11, 1.66, 0)
const SAMPLE_RADIUS := 0.55
var _temperature := 0
var _temperature_display: MeshInstance3D
var _temperature_label: Label3D
var _temperature_needle: MeshInstance3D
var _temperature_materials: Array[Material] = []
var _kit: Kit
var _scenery: Scenery
var _life: Life

func _build_region_geometry() -> void:
	_kit = Kit.new(self)
	_scenery = Scenery.new(self, _kit)
	await _scenery.build()
	await build_pause()
	_build_temperature_bench()
	_build_entries()
	_scenery.finish()
	_life = Life.new(self, _scenery)
	_life.build()
	_build_curios()
	await build_pause()
	_kit.finish()
	_life.hold_still()
	current_area = "糖果工廠"

## The sample changes shape and colour with the temperature; a needle on the bench dial follows.
func _build_temperature_bench() -> void:
	for tone: Color in Props.TEMPERATURE_TONES:
		_temperature_materials.append(_finish(tone, Vector3.ONE * 2.0))
	_temperature_display = _sphere(SAMPLE_AT, SAMPLE_RADIUS, CREAM)
	_temperature_display.name = "TemperatureSample"
	var needle := Kit.Sculpt.new()
	needle.box(Vector3(0, 0.17, 0), Vector3(0.05, 0.4, 0.02), Props.INK)
	needle.box(Vector3(0, 0.34, 0), Vector3(0.1, 0.09, 0.02), Props.TOXIC)
	_temperature_needle = _mesh(needle.mesh(), _scenery.needle_pivot, _vertex_color_material("scenery-detail"))
	_temperature_needle.name = "TemperatureNeedle"
	_temperature_label = _bench_sign(Vector3(-7.3, GROUND_Y, -4.62))
	_apply_temperature()

## Enamel plate on two posts by the lab fence. Its lettering is a local sign label,
## so it stays legible at the size the district map expects.
func _bench_sign(foot: Vector3) -> Label3D:
	var center := foot + Vector3(0, 1.75, 0)
	for side: float in [-0.8, 0.8]: _kit.detail.box(foot + Vector3(side, 0.85, -0.05), Vector3(0.07, 1.7, 0.07), Props.STEEL)
	_kit.detail.box(center, Vector3(2.1, 0.62, 0.08), Props.STAIN.darkened(0.2))
	_kit.detail.box(center + Vector3(0, 0, 0.02), Vector3(1.98, 0.5, 0.08), Props.CHALK)
	var label := _local_label(TEMPERATURE_SIGN_LABELS[0], center + Vector3(0, 0, 0.075), 32, Props.INK)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.pixel_size = 0.011
	label.outline_size = 0
	label.visible = true
	return label

func _build_entries() -> void:
	_point("region:welcome", "返回迎賓大道 · 免費", Vector3(0, GROUND_Y, 10))
	_point("candy:temperature", "轉溫度台 · 冷／溫／熱", Vector3(-8, GROUND_Y, 0))
	_point("candy:reset", "免費回到工廠入口", Vector3(9, GROUND_Y, 9))
	_point("candy:info:workbench", "翻看材料工作台", Vector3(-8, GROUND_Y, 3))
	_point("candy:info:pipes", "查看投料管廊", Vector3(9, GROUND_Y, -4))
	_point("candy:rift", "查看反重力糖廠", Vector3(11.6, GROUND_Y, -3.3))
	# The gate stands just north of its point, between the pipe note and the dosing tanks.
	Props.rift_gate(_scenery.cold, _scenery.pools, Vector3(11.6, GROUND_Y, -5.0), 2.6)
	_point("game-025", "拉糖橋 · 拉糖帶搭橋運糖", Vector3(0, GROUND_Y, -9))
	_point("game-026", "餅乾翻模 · 翻模具接餅乾", Vector3(-5, GROUND_Y, 2))
	_point("game-027", "糖漿分洪 · 切管加熱再關閥門", Vector3(7, GROUND_Y, -6))
	_point("game-028", "果凍彈床 · 把果實彈上高台", Vector3(7, GROUND_Y, -1))
	_point("game-029", "巧克力蝕刻 · 描線折出齒輪", Vector3(10.5, GROUND_Y, -0.8))
	_point("game-030", "棉糖捲風 · 轉棒子捲棉花糖", Vector3(6.5, GROUND_Y, 10))
	_point("game-031", "糖豆蹺蹺板 · 移踏板讓兩顆豆落進秤盤", Vector3(-2.2, GROUND_Y, -4.5))
	_point("game-032", "冰糖滑塊 · 推冰糖去冷卻模座", Vector3(-9, GROUND_Y, -2.6))
	_point("game-033", "夾心壓奏 · 跟著節拍壓餅乾", Vector3(4.9, GROUND_Y, -3.8))
	_point("game-034", "糖紙滑翔 · 紙機穿過窗戶飛進籃子", Vector3(-2.6, GROUND_Y, 6.55))
	_point("game-035", "汽泡升降梯 · 踩泵把桶子運過熱槽", Vector3(2.6, GROUND_Y, -7.0))
	_point("game-036", "熔糖抽絲 · 控制溫度拉糖絲", Vector3(2.6, GROUND_Y, 2.8))

## Six things to poke at. Each returns a line for the notice and stirs the plant.
func _build_curios() -> void:
	add_curio("candy:curio:valve", "轉開洩壓閥", Vector3(4.5, GROUND_Y, -1.5), _life.open_relief, "dodge")
	add_curio("candy:curio:belt", "踢一下輸送帶", Vector3(-3.45, GROUND_Y, 10.8), _life.kick_belt, "dismantle")
	add_curio("candy:curio:punch", "打卡上班", Vector3(-3.0, GROUND_Y, -11.4), _life.punch_in, "game_touch")
	add_curio("candy:curio:globe", "對玻璃槽揮手", Vector3(-7.9, GROUND_Y, -4.2), _life.wave_at_globe)
	add_curio("candy:curio:board", "翻無事故天數", Vector3(6.0, GROUND_Y, 6.3), _life.flip_accidents, "game_touch")
	add_curio("candy:curio:shower", "拉緊急沖洗", Vector3(-11.3, GROUND_Y, 3.7), _life.pull_shower)

## After dark the lamps carry the light, so they burn brighter than on the open island (ART-70).
func lamp_level(_lamp: Light3D) -> float:
	return lamp_energy_for_phase * (1.45 if night else 1.0)

func set_time_of_day(phase_id: Variant) -> void:
	super.set_time_of_day(phase_id)
	if _scenery != null:
		_scenery.apply_time_of_day(lamp_energy_for_phase)

func _process(delta: float) -> void:
	super._process(delta)
	if reduced_motion:
		_life.hold_still()
	elif not blocked:
		_life.animate(delta)

## Sign boards are physical here, so their lettering never switches off with distance.
func _update_district_label_visibility() -> void:
	pass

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

func _area_at_position(_position: Vector3) -> String:
	return "糖果工廠"

func ground_surface_y(position: Vector3) -> float:
	var at := Vector2(position.x, position.z)
	if _is_land(at): return GROUND_Y
	return Scenery.SYRUP_Y if Scenery.is_syrup(at) else Scenery.YARD_GROUND_Y

func _is_land(point: Vector2) -> bool:
	for rect in LAND:
		if rect.has_point(point): return true
	return _open_ground(point)

func is_walkable(position: Vector3) -> bool:
	return _safe_footing(position)

func _safe_footing(position: Vector3) -> bool:
	for offset in [Vector2(-0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(0.3, 0.3)]:
		if not _is_land(Vector2(position.x, position.z) + offset): return false
	return true

func _constrain_player(previous_position: Vector3) -> bool:
	if player_spot().y < -1.0 or not _safe_footing(previous_position):
		reset_to_entry()
		return true
	if not _safe_footing(player_spot()):
		_set_player_spot(previous_position)
		player.velocity = Vector3.ZERO
	return false

func cycle_temperature() -> void:
	_temperature = (_temperature + 1) % TEMPERATURE_LABELS.size()
	_apply_temperature()

func temperature_label() -> String:
	return TEMPERATURE_LABELS[_temperature]

func _apply_temperature() -> void:
	if not is_instance_valid(_temperature_display): return
	_temperature_display.scale = TEMPERATURE_SCALES[_temperature]
	_temperature_display.position.y = SAMPLE_AT.y + SAMPLE_RADIUS * _temperature_display.scale.y
	_temperature_needle.rotation.z = 1.0 - float(_temperature)
	_set_registered_surface(_temperature_display, _temperature_materials[_temperature])
	_temperature_label.text = TEMPERATURE_SIGN_LABELS[_temperature]

func reset_to_entry() -> bool:
	if not is_instance_valid(player): return false
	place_player(ENTRY)
	_host().settle_avatar()
	return true

func map_snapshot() -> Dictionary:
	var map_points: Array[Dictionary] = []
	for point in points:
		# The map lists places to go; curios are for people who look around.
		if str(point.id).contains(":curio:"): continue
		map_points.append({"id": point.id, "label": point.label, "position": point.position})
	return {"bounds": BOUNDS, "land": LAND.duplicate(), "points": map_points, "player": player_spot() if is_instance_valid(player) else ENTRY, "temperature": _temperature, "region": "candy"}
