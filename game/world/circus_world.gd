extends "res://game/world/park_world.gd"
## Mirror Circus: a camp in a woodland clearing with a cut-away big top, a hall of
## funhouse mirrors and a shadow theatre. This script owns what the player can do
## here (the five floors, every interaction point, the reversible shadow projection
## and the welcome photo); circus_scenery builds the place and circus_life animates it.

const Kit := preload("res://game/world/scenery_kit.gd")
const Scenery := preload("res://game/world/circus_scenery.gd")
const Life := preload("res://game/world/circus_life.gd")
const ProjectionScript = preload("res://game/world/circus_projection.gd")
const RegionalVisit = preload("res://game/story/regional_visit.gd")
const GROUND_Y := 0.20
const ENTRY := Vector3(0, GROUND_Y, 7.8)
const STORY_POINT := Vector3(-0.95, GROUND_Y, 5.15)
const STORY_HOST := Vector3(-1.82, GROUND_Y, 5.32)
const STORY_GUEST := Vector3(0.10, GROUND_Y, 5.32)
const MIRRORS := Vector3(-8.1, GROUND_Y, 0.85)
const AUDITORIUM := Vector3(0, GROUND_Y, 0.20)
const SHADOW_STAGE := Vector3(8.1, GROUND_Y, 0.75)
const MATS := Vector3(0, GROUND_Y, -8.8)
const PHOTO_BOOTH := Vector3(-3.30, GROUND_Y, 6.25)
## Stands 1.2 m clear of the cabinet.
const PHOTO_BOOTH_POINT := Vector3(-2.50, GROUND_Y, 7.85)
const REFLECTION_STAND := Vector3(-10.90, GROUND_Y, 3.20)
const REFLECTION_POINT := Vector3(-10.90, GROUND_Y, 4.85)
## 鏡背舞台: a big mirror turned to show its back, standing in the yard just off
## the shadow-stage floor and angled toward the point in front of it.
const RIFT_GATE := Vector3(12.95, 0.14, 1.55)
const RIFT_POINT := Vector3(11.55, GROUND_Y, 2.35)
const BOUNDS := Rect2(-12.25, -12.0, 24.5, 21.5)
## `tile` is a surface from the shared material atlas; -1 is the ring's sawdust.
const AREAS: Array[Dictionary] = [
	{"id": "entry", "label": "馬戲團入口", "rect": Rect2(-4, 4.8, 8, 4.7), "tile": 4, "tint": Color("#f0dfc0")},
	{"id": "mirrors", "label": "鏡廊", "rect": Rect2(-12.25, -5.2, 8.25, 11.10), "tile": 4, "tint": Color("#cdbfe6")},
	{"id": "auditorium", "label": "觀眾席", "rect": Rect2(-4, -5.2, 8, 10.0), "tile": 1, "tint": Color("#e6cfaa")},
	{"id": "shadow", "label": "影子台", "rect": Rect2(4, -5.2, 8.25, 11.10), "tile": 1, "tint": Color("#caa7b4")},
	{"id": "mats", "label": "砲彈安全墊", "rect": Rect2(-8.8, -12.0, 17.6, 6.8), "tile": -1, "tint": Color("#dcbd88")},
]
## Empty pitches kept for the district's next games. Each is where a stand goes;
## its interaction point belongs PITCH_REACH further south, which leaves the usual
## clearance. A stand here hides nothing the player can walk behind, or as little
## as the two delivered cabinets do.
const PITCHES: Array[Vector3] = [
	Vector3(-8.3, GROUND_Y, -11.35), Vector3(-6.4, GROUND_Y, -11.35), Vector3(6.4, GROUND_Y, -11.35), Vector3(8.3, GROUND_Y, -11.35),
	Vector3(-10.9, GROUND_Y, -4.45), Vector3(11.5, GROUND_Y, -4.45), Vector3(-6.4, GROUND_Y, 3.2),
	Vector3(6.4, GROUND_Y, 2.4), Vector3(10.6, GROUND_Y, 3.6), Vector3(3.3, GROUND_Y, 6.25),
]
const PITCH_REACH := 1.65
## Delivered games that took a pitch: the cabinet replaces the pitch's mat and the
## interaction point sits PITCH_REACH south of it. `topper` names the little act
## on the canopy (circus_scenery.gd).
const PITCH_GAMES: Array[Dictionary] = [
	{"pitch": 9, "id": "game-052", "title": "接飛碟", "prompt": "接飛碟 · 飛碟到圈裡就按", "body": Color("#b8553f"), "shape": "oval", "topper": "plates"},
	{"pitch": 1, "id": "game-055", "title": "人肉砲彈", "prompt": "人肉砲彈 · 按住蓄力放開發射", "body": Color("#3f6f8a"), "shape": "arch", "topper": "cannon"},
	{"pitch": 5, "id": "game-057", "title": "走鋼索", "prompt": "走鋼索 · 左右撐住平衡", "body": Color("#6f8a3f"), "shape": "oval", "topper": "wire"},
	{"pitch": 7, "id": "game-060", "title": "謝幕回旋", "prompt": "謝幕回旋 · 跟著鼓聲轉圈", "body": Color("#8a3a5a"), "shape": "arch", "topper": "ribbon"},
	{"pitch": 0, "id": "game-059", "title": "影偶搭梯", "prompt": "影偶搭梯 · 擺出一樣的手影", "body": Color("#5a4a3a"), "shape": "oval", "topper": "shadow"},
	{"pitch": 3, "id": "game-058", "title": "觀眾席波浪", "prompt": "觀眾席波浪 · 人浪到了就起立", "body": Color("#7a5a3a"), "shape": "arch", "topper": "wave"},
	{"pitch": 4, "id": "game-056", "title": "折鏡迷箱", "prompt": "折鏡迷箱 · 轉鏡子打氣球", "body": Color("#3f6a7a"), "shape": "oval", "topper": "mirror"},
	{"pitch": 6, "id": "game-054", "title": "追光躲步", "prompt": "追光躲步 · 跟著光跳舞", "body": Color("#5a3a6a"), "shape": "arch", "topper": "spot"},
	{"pitch": 2, "id": "game-053", "title": "帽中套物", "prompt": "帽中套物 · 按住拉、放手收", "body": Color("#3f4f7a"), "shape": "oval", "topper": "hat"},
	{"pitch": 8, "id": "game-051", "title": "舞台換景", "prompt": "舞台換景 · 喊哪景放哪片", "body": Color("#7a3f6a"), "shape": "arch", "topper": "scenery"},
]
const VELVET := Color("#723e51")
const POOL_SPECS := [
	{"position": Vector3(-8.35, 2.75, -1.30), "color": Color("#b4d9f2"), "radius": 6.4},
	{"position": Vector3(7.15, 2.64, -0.48), "color": Color("#ffd2a0"), "radius": 6.2},
]

var _kit: Kit
var _scenery: Scenery
var _life: Life
var _projection: ProjectionScript
var _pools: Array[OmniLight3D] = []
var _lamp_plaque: Label3D
var _story_photo_camera: Camera3D
var _story_photo_origin: Vector3
var _story_photo_facing := "front"
var _story_host_sprite: Sprite3D
var _story_photo_signs: Array[Node3D] = []
var _story_photo_sign_visibility: Dictionary[Node3D, bool] = {}
var _story_rest_pose: Texture2D
var _story_photo_pose: Texture2D


func _build_region_geometry() -> void:
	_kit = Kit.new(self)
	_scenery = Scenery.new(self, _kit)
	await _scenery.build()
	await build_pause()
	_projection = ProjectionScript.new()
	_projection.name = "CircusProjection"
	_projection.position = Vector3(SHADOW_STAGE.x, GROUND_Y, 0)
	add_child(_projection)
	_lamp_plaque = _scenery.lamp_plaque
	_lamp_plaque.text = _projection_label()
	_build_local_lights()
	_life = Life.new(self, _scenery)
	_life.build()
	await build_pause()
	_kit.finish()
	_life.hold_still()
	# Everything the welcome photo would catch in front of its two subjects.
	_story_photo_signs.append_array(_scenery.photo_clutter)
	_point("region:welcome", "返回迎賓大道 · 免費", ENTRY)
	_point("circus:mirrors", "鏡廊 · 走近看看自己", MIRRORS)
	_point("circus:auditorium", "觀眾席 · 走中央通道", AUDITORIUM)
	_point("circus:shadow", "影子台 · 切換左／右燈", SHADOW_STAGE)
	_point("circus:mats", "砲彈安全墊 · 站上表演圈", MATS)
	_point("circus:rift", "查看鏡背舞台", RIFT_POINT)
	_npc(STORY_HOST, VELVET, "小角")
	_point(RegionalVisit.CIRCUS_POINT, "馬戲團迎賓 · 和小角合照", STORY_POINT)
	_point("game-049", "哈哈鏡大頭貼 · 按一下停一格", PHOTO_BOOTH_POINT)
	_point("game-050", "誰是假倒影 · 擺姿勢抓假的", REFLECTION_POINT)
	for stand: Dictionary in PITCH_GAMES:
		_point(stand.id, stand.prompt, PITCHES[stand.pitch] + Vector3(0, 0, PITCH_REACH))
	current_area = _area_at_position(ENTRY)


func _build_local_lights() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for spec in POOL_SPECS:
		var light := OmniLight3D.new()
		light.position = spec.position
		light.light_color = spec.color
		light.omni_range = spec.radius
		light.omni_attenuation = 1.4
		light.light_specular = 0.16
		light.shadow_enabled = false
		add_child(light)
		_pools.append(light)


func _build_region_activities() -> void:
	pass


func _register_npc_activity() -> void:
	# The host stays at the welcome station. Use the same authored cels as the island imp.
	var actor := _npc_record_for_role("imp")
	_story_host_sprite = actor.get("sprite") as Sprite3D
	var name_label := actor.get("name_label") as Label3D
	if is_instance_valid(name_label):
		_story_photo_signs.append(name_label)
	if not is_instance_valid(_story_host_sprite) or avatar_renderer == null:
		return
	_story_rest_pose = _story_host_sprite.texture
	var library: RefCounted = avatar_renderer.animation_library
	var idle := library.texture("imp", "idle", "front", 0) as Texture2D
	var greeting := library.texture("imp", "greet", "front", 4) as Texture2D
	if idle != null:
		_story_rest_pose = _fit_npc_rest_texture(idle)
	_story_photo_pose = _fit_npc_rest_texture(greeting) if greeting != null else _story_rest_pose
	_set_story_host_pose(_story_rest_pose)
	actor["name_body_height"] = _visible_body_height(_story_host_sprite)


func begin_story_photo() -> bool:
	if is_instance_valid(_story_photo_camera) or not is_instance_valid(player) or not is_instance_valid(_story_host_sprite):
		return false
	_story_photo_origin = player_spot()
	_story_photo_facing = _host().facing
	_set_story_host_pose(_story_photo_pose)
	for sign in _story_photo_signs:
		if is_instance_valid(sign):
			_story_photo_sign_visibility[sign] = sign.visible
			sign.hide()
	_position_story_guest(STORY_GUEST, "front")
	_set_interaction_marker(null)
	# Eye-level framing looks down the aisle, past the stalls, to the ring and the big top.
	var center := STORY_HOST.lerp(STORY_GUEST, 0.5) + Vector3(0, 1.13, 0)
	_story_photo_camera = Camera3D.new()
	_story_photo_camera.name = "CircusGroupPhotoCamera"
	_story_photo_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_story_photo_camera.size = 5.35
	_story_photo_camera.far = camera.far
	_story_photo_camera.position = center + Vector3(-0.38, 0.92, 8.9)
	add_child(_story_photo_camera)
	_story_photo_camera.look_at(to_global(center))
	_story_photo_camera.make_current()
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.32, -0.52, -5.35)
	fill.light_color = Color("#ffe4cf")
	fill.light_energy = 0.87
	fill.omni_range = 6.4
	fill.shadow_enabled = false
	_story_photo_camera.add_child(fill)
	return true


func end_story_photo() -> void:
	if not is_instance_valid(_story_photo_camera):
		return
	camera.make_current()
	_story_photo_camera.queue_free()
	_story_photo_camera = null
	for sign in _story_photo_sign_visibility:
		if is_instance_valid(sign):
			sign.visible = _story_photo_sign_visibility[sign]
	_story_photo_sign_visibility.clear()
	_set_story_host_pose(_story_rest_pose)
	_position_story_guest(_story_photo_origin, _story_photo_facing)


func _position_story_guest(at: Vector3, direction: String) -> void:
	place_player(at)
	var host := _host()
	host.facing = direction
	host.avatar_action = ""
	host.avatar_action_remaining = 0.0
	host.avatar_action_elapsed = 0.0
	host._refresh_avatar_texture(0)


func _set_story_host_pose(texture: Texture2D) -> void:
	if not is_instance_valid(_story_host_sprite) or texture == null:
		return
	_story_host_sprite.texture = texture
	var material := _story_host_sprite.material_override as ShaderMaterial
	if material != null:
		material.set_shader_parameter("texture_albedo", texture)
		material.set_shader_parameter("uv_rect", Vector4(0, 0, 1, 1))


func _interaction_markers_allowed() -> bool:
	return not is_instance_valid(_story_photo_camera)


func _update_district_label_visibility() -> void:
	if not is_instance_valid(_story_photo_camera):
		super._update_district_label_visibility()


func _build_player_floor() -> void:
	pass


func update_collection(_photos: Dictionary) -> void:
	pass


func _player_spawn_position() -> Vector3:
	return ENTRY


func _area_at_position(position: Vector3) -> String:
	var point := Vector2(position.x, position.z)
	for area in AREAS:
		if area.rect.has_point(point):
			return area.label
	return "馬戲團入口"


func _on_floor_plan(point: Vector2) -> bool:
	for area in AREAS:
		if area.rect.has_point(point):
			return true
	return false


func ground_surface_y(position: Vector3) -> float:
	# Outside the five floors the yard and the meadow carry the camp's props.
	return GROUND_Y if _on_floor_plan(Vector2(position.x, position.z)) else Scenery.MEADOW_Y


func _stands_on(point: Vector2) -> bool:
	return _on_floor_plan(point) or _open_ground(point)


func _safe_footing(position: Vector3) -> bool:
	var at := Vector2(position.x, position.z)
	return (_stands_on(at + Vector2(-0.30, -0.30))
		and _stands_on(at + Vector2(0.30, -0.30))
		and _stands_on(at + Vector2(-0.30, 0.30))
		and _stands_on(at + Vector2(0.30, 0.30)))


func is_walkable(position: Vector3) -> bool:
	return _safe_footing(position)


func _constrain_player(previous_position: Vector3) -> bool:
	if player_spot().y < -1.0 or not _safe_footing(previous_position):
		return _reset_to_entry()
	if not _safe_footing(player_spot()):
		_set_player_spot(previous_position)
		player.velocity = Vector3.ZERO
	return false


func _reset_to_entry() -> bool:
	place_player(ENTRY)
	_host().settle_avatar()
	return true



func switch_projection() -> String:
	_projection.toggle(reduced_motion)
	var label := _projection_label()
	_lamp_plaque.text = label
	return label


func projection_side() -> int:
	return _projection.side


func projection_is_moving() -> bool:
	return _projection.is_moving()


func projection_shadow_center() -> Vector3:
	return _projection.shadow_center()


func _projection_label() -> String:
	return "左燈 · 影子向右" if projection_side() == 0 else "右燈 · 影子向左"


func _process(delta: float) -> void:
	super._process(delta)
	if not blocked and _projection.is_moving():
		_projection.advance(delta)
	_life.track_walker()
	if reduced_motion:
		_life.hold_still()
	elif not blocked:
		_life.animate(delta)


func apply_settings(settings: Dictionary) -> void:
	super.apply_settings(settings)
	if reduced_motion and is_instance_valid(_projection) and _projection.is_moving():
		_projection.finish_transition()


## After dark the lamps carry the light, so they burn brighter than on the open island (ART-70).
func lamp_level(_lamp: Light3D) -> float:
	return lamp_energy_for_phase * (1.45 if night else 1.0)

func set_time_of_day(phase_id: Variant) -> void:
	super.set_time_of_day(phase_id)
	var evening := active_time_phase in ["dusk", "night"]
	for pool in _pools:
		pool.light_energy = 1.02 if evening else 0.36
	if _scenery != null:
		_scenery.apply_time_of_day(lamp_energy_for_phase, air_target.sky)
		_life.apply_time_of_day(lamp_energy_for_phase)


## Canvas air: warm light off the big top by day, a velvet haze and stronger
## bloom from the marquee bulbs after dark.
func _air(phase: String, island: Dictionary) -> Dictionary:
	var evening := phase in ["dusk", "night"]
	return {
		"fog": (island.fog as Color).lerp(Color("#3a2a44") if evening else Color("#ead2b6"), 0.3),
		# At night only a trace of canvas warmth: the marquee bulbs and the pools light the ground (ART-70).
		"ambient": (island.ambient as Color).lerp(Color("#ffd6b4"), 0.08 if phase == "night" else 0.24), "saturation": 1.13,
		"ambient_energy": float(island.ambient_energy) * (0.82 if phase == "night" else 1.0),
		"sun_energy": float(island.sun_energy) * (0.8 if phase == "night" else 1.0),
		"glow": float(island.glow) + (0.05 if evening else 0.015),
	}

func map_snapshot() -> Dictionary:
	var land: Array[Rect2] = []
	var areas: Array[Dictionary] = []
	for area in AREAS:
		land.append(area.rect)
		areas.append({"id": area.id, "label": area.label, "rect": area.rect})
	var stops: Array[Dictionary] = []
	for point in points:
		stops.append({"id": point.id, "label": point.label, "position": point.position})
	var at: Vector3 = player_spot() if is_instance_valid(player) else ENTRY
	return {"bounds": BOUNDS, "land": land, "areas": areas, "points": stops, "player": at, "area": _area_at_position(at), "region": "circus"}
