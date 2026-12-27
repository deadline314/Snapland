extends Node
## Screen-space building cutaway driven by a low-frequency physics visibility ray.

const ForegroundShader := preload("res://game/world/foreground_actor.gdshader")
const OccluderShader := preload("res://game/world/occluder.gdshader")
const CoastalMaterialShader := preload("res://game/world/coastal_material.gdshader")
const WoodShader := preload("res://game/world/wood.gdshader")
const ColdSurfaceShader = preload("res://game/world/cold_surface.gdshader")
const PaintedFinishShader := preload("res://game/world/painted_finish.gdshader")
const LooseTrimShader := preload("res://game/world/prop_trim.gdshader")
const RAY_COLLISION_LAYER := 1 << 5
const SAMPLE_INTERVAL := 0.08
const FADE_SECONDS := 0.15
const BODY_RADIUS_HEIGHT_RATIO := 0.75
const BODY_RADIUS_FIT_RATIO := 0.60
const BODY_RADIUS_VIEWPORT_RATIO := 0.34
const BODY_RADIUS_MIN_PX := 32.0
const BODY_RADIUS_COMPACT_MAX_PX := 120.0
const BODY_RADIUS_MAX_PX := 320.0
const EDGE_FEATHER_PX := 2.5
## Extra pixels around a camera-facing billboard so its outline and the soft
## edge band never touch the painted figure.
const VISUAL_MARGIN_PX := 4.0
## A head-level ray, as a fraction of the billboard's half height above its
## centre, lets a covered face open the view even when the torso is clear.
const HEAD_SAMPLE_FRACTION := 0.6
const ANKLE_SAMPLE_FRACTION := 0.88
## Lettering in front of the figure steps back by this much, so the words on a
## sign never run across the person behind it.
const SIGN_FADE := 0.9
const SIGN_REACH := 10.0

var player: Node3D
var camera: Camera3D
## Optional camera-facing figure (the hero billboard). When set, the opening is
## centred and sized on what is actually drawn instead of a 1.9m vertical guess.
var reveal_visual: SpriteBase3D
var reduced_motion := false
## Set while another lens frames the scene: the opening follows this camera only.
var resting := false
var _coastal_materials: Dictionary = {}
var _standard_materials: Dictionary = {}
var _shader_material: ShaderMaterial
var _ray_query: PhysicsRayQueryParameters3D
var _ray_exclusions: Array[RID] = []
var _building_groups: Array[Dictionary] = []
var _label_groups: Dictionary = {}
var _signs: Array = []
## Signs over the figure right now, and how far each one has faded, by instance id.
var _covering: Dictionary = {}
var _sign_fades: Dictionary = {}
var _foremost: ShaderMaterial
var _protecting := false
var _collider_to_group: Dictionary = {}
var _capture_active := false
var _capture_geometry: Array[GeometryInstance3D] = []
var _capture_originals: Dictionary = {}
var _capture_managed_materials: Dictionary = {}
var _capture_labels: Array[Label3D] = []
var _capture_label_originals: Dictionary = {}
var _active_group_ids: Dictionary = {}
var _active_group_id := 0
var _next_group_id := 1
var _fade_weight := 0.0
var _sample_elapsed := 0.0
var _ray_samples := 0
var _last_center_px := Vector2.ZERO
var _last_radius_px := 0.0
var _last_viewport_size := Vector2.ONE
var _last_player_depth := 0.0
var _published_viewport := Vector2.ONE
var _published_projection := Vector4.ZERO
var _published_weight := 0.0


func _ready() -> void:
	_shader_material = ShaderMaterial.new()
	_shader_material.shader = OccluderShader
	_shader_material.set_shader_parameter("cutaway_weight", 0.0)
	_shader_material.set_shader_parameter("edge_feather_px", EDGE_FEATHER_PX)


func _exit_tree() -> void:
	release()


func configure(target_player: Node3D, target_camera: Camera3D) -> void:
	player = target_player
	camera = target_camera
	var from := Vector3.ZERO
	var to := Vector3(0.0, 0.0, -1.0)
	_ray_query = PhysicsRayQueryParameters3D.create(from, to, RAY_COLLISION_LAYER)
	_ray_query.collide_with_areas = false
	_ray_query.collide_with_bodies = true
	_ray_query.exclude = [player.get_rid()] if player is CollisionObject3D else []


func set_reveal_visual(visual: SpriteBase3D, protect_walk := false) -> void:
	_detach_protection()
	reveal_visual = visual
	if not protect_walk or not visual is Sprite3D or visual.material_overlay != null: return
	# Only the full-canvas island avatar uses this pass. Scene-owned overlays,
	# photographs, region stand-ins and silhouettes keep their own materials.
	_foremost = ShaderMaterial.new()
	_foremost.shader = ForegroundShader
	_foremost.render_priority = 1
	(visual as Sprite3D).texture_changed.connect(_sync_pose)
	_sync_pose()
	set_walk_protection(true)


func _sync_pose() -> void:
	if _foremost != null and is_instance_valid(reveal_visual):
		_foremost.set_shader_parameter("current_pose", (reveal_visual as Sprite3D).texture)


func set_walk_protection(enabled: bool) -> void:
	if _foremost == null or not is_instance_valid(reveal_visual): return
	if reveal_visual.material_overlay != null and reveal_visual.material_overlay != _foremost:
		enabled = false
	if _protecting == enabled: return
	_protecting = enabled
	if enabled:
		reveal_visual.material_overlay = _foremost
	elif reveal_visual.material_overlay == _foremost:
		reveal_visual.material_overlay = null
	for managed: ShaderMaterial in _standard_materials.values():
		managed.set_shader_parameter("foreground_actor", enabled)
	for managed: ShaderMaterial in _coastal_materials.values():
		managed.set_shader_parameter("foreground_actor", enabled)


func _detach_protection() -> void:
	if _foremost == null: return
	if is_instance_valid(reveal_visual):
		set_walk_protection(false)
		var painted := reveal_visual as Sprite3D
		if painted != null and painted.texture_changed.is_connected(_sync_pose):
			painted.texture_changed.disconnect(_sync_pose)
	_foremost = null
	_protecting = false


## The billboard's centre and camera-aligned half extents in world space, or an
## empty dictionary when no visible billboard is configured.
func _reveal_frame() -> Dictionary:
	if not is_instance_valid(reveal_visual) or not reveal_visual.is_visible_in_tree() or not is_instance_valid(camera):
		return {}
	# The item rect is the drawn quad in texture pixels (a billboard's AABB is a
	# cube covering every orientation, so it cannot give the on-screen size).
	var rect := reveal_visual.get_item_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return {}
	var scale := reveal_visual.global_basis.get_scale()
	var size := rect.size * reveal_visual.pixel_size * Vector2(absf(scale.x), absf(scale.y))
	var offset := rect.get_center() * reveal_visual.pixel_size * Vector2(absf(scale.x), absf(scale.y))
	var right := camera.global_basis.x.normalized()
	var up := camera.global_basis.y.normalized()
	# Item-rect y grows downward in texture space; flip it onto the camera's up.
	var centre: Vector3 = reveal_visual.global_position + right * offset.x - up * offset.y
	return {"centre": centre, "half_up": up * size.y * 0.5, "half_right": right * size.x * 0.5}


func begin_building() -> void:
	if _capture_active:
		push_warning("OcclusionController: nested building registration ignored")
		return
	_capture_active = true
	_capture_geometry.clear()
	_capture_labels.clear()
	_capture_label_originals.clear()


func register_geometry(target: GeometryInstance3D, source_material: Material) -> void:
	if not _capture_active or not is_instance_valid(target):
		return
	var original: Material = target.material_override if target.material_override != null else source_material
	# A shadow painted on the ground never stands in front of anyone.
	if original != null and original.has_meta(&"ground_decal"): return
	var coastal_source := _is_coastal_surface(original)
	if not coastal_source and not _is_supported_standard_surface(original):
		_warn_unsupported_material(target, original)
		return
	var geometry_id := target.get_instance_id()
	_capture_originals[geometry_id] = original
	if coastal_source:
		_capture_managed_materials[geometry_id] = _apply_coastal_surface(target, original as ShaderMaterial)
	else:
		_capture_managed_materials[geometry_id] = _apply_standard_surface(target, original as StandardMaterial3D)
	_capture_geometry.append(target)


func replace_registered_surface(target: GeometryInstance3D, surface_material: Material) -> bool:
	if not is_instance_valid(target) or not _is_supported_surface(surface_material):
		return false
	var geometry_id := target.get_instance_id()
	if _capture_active and _capture_originals.has(geometry_id):
		_capture_originals[geometry_id] = surface_material
		_capture_managed_materials[geometry_id] = _apply_registered_surface(target, surface_material)
		return true
	for group in _building_groups:
		var geometry: Array = group.geometry
		if not geometry.has(target):
			continue
		var originals: Dictionary = group.originals
		var managed: Dictionary = group.managed_materials
		originals[geometry_id] = surface_material
		managed[geometry_id] = _apply_registered_surface(target, surface_material)
		group.originals = originals
		group.managed_materials = managed
		return true
	return false


func _is_coastal_surface(surface_material: Material) -> bool:
	# Each of these lit shaders includes building_shade.gdshaderinc.
	return surface_material is ShaderMaterial and (surface_material as ShaderMaterial).shader in [CoastalMaterialShader, PaintedFinishShader, WoodShader, ColdSurfaceShader, LooseTrimShader]


func _is_supported_surface(surface_material: Material) -> bool:
	return _is_supported_standard_surface(surface_material) or _is_coastal_surface(surface_material)


func _is_supported_standard_surface(surface_material: Material) -> bool:
	if not surface_material is StandardMaterial3D:
		return false
	var standard := surface_material as StandardMaterial3D
	# The shared opaque cutaway shader only reproduces simple lit surfaces. Keep
	# textured, transparent, or feature-rich variants on their original material.
	return (standard.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		and standard.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL
		and standard.cull_mode == BaseMaterial3D.CULL_BACK
		and standard.albedo_texture == null
		and not standard.normal_enabled and standard.normal_texture == null
		and standard.metallic_texture == null and standard.roughness_texture == null
		and not standard.ao_enabled and standard.ao_texture == null
		and standard.emission_texture == null
		and not standard.clearcoat_enabled and not standard.anisotropy_enabled
		and not standard.heightmap_enabled and not standard.refraction_enabled
		and not standard.proximity_fade_enabled)


func _warn_unsupported_material(target: GeometryInstance3D, surface_material: Material) -> void:
	var material_type := surface_material.get_class() if is_instance_valid(surface_material) else "null"
	push_warning("OcclusionController: unsupported %s building material on %s; preserving it without cutaway" % [material_type, target.get_path()])


func _apply_registered_surface(target: GeometryInstance3D, surface_material: Material) -> Material:
	if _is_coastal_surface(surface_material):
		return _apply_coastal_surface(target, surface_material as ShaderMaterial)
	return _apply_standard_surface(target, surface_material as StandardMaterial3D)


func _apply_coastal_surface(target: GeometryInstance3D, source: ShaderMaterial) -> ShaderMaterial:
	# Share one shallow copy per authored material in this controller. Textures and
	# shader stay shared, while floors and other worlds keep their own mask state.
	if not _coastal_materials.has(source):
		_coastal_materials[source] = source.duplicate(false) as ShaderMaterial
		_coastal_materials[source].set_shader_parameter("foreground_actor", _protecting)
	var managed: ShaderMaterial = _coastal_materials[source]
	target.material_override = managed
	_set_coastal_cutaway(target, true)
	return managed


func _apply_standard_surface(target: GeometryInstance3D, standard: StandardMaterial3D) -> ShaderMaterial:
	if not _standard_materials.has(standard):
		_standard_materials[standard] = _shader_material.duplicate(false) as ShaderMaterial
		_standard_materials[standard].set_shader_parameter("foreground_actor", _protecting)
	var managed: ShaderMaterial = _standard_materials[standard]
	managed.set_shader_parameter("occluder_tint", Color.WHITE if standard.vertex_color_use_as_albedo else standard.albedo_color)
	managed.set_shader_parameter("occluder_roughness", standard.roughness)
	managed.set_shader_parameter("occluder_emission", standard.emission if standard.emission_enabled else Color.BLACK)
	managed.set_shader_parameter("occluder_emission_energy", standard.emission_energy_multiplier)
	managed.set_shader_parameter("occluder_metallic", standard.metallic)
	target.material_override = managed
	_update_standard_uniforms(managed, _last_player_depth)
	return managed


func register_visibility_label(target: Label3D) -> void:
	if not _capture_active or not is_instance_valid(target):
		return
	var label_id := target.get_instance_id()
	_capture_label_originals[label_id] = {"visible": target.visible, "modulate": target.modulate}
	_capture_labels.append(target)


## Any sign or name tag in the park. Its lettering fades while it is between the
## camera and the figure; board, light and shadow stay as built.
func register_sign(target: Label3D) -> void:
	_signs.append(target)


## For a sign that moves out of the way by itself: its lettering never fades.
func release_sign(target: Label3D) -> void:
	_signs.erase(target)


func refresh_signs() -> void:
	_covering.clear()
	var frame := {} if resting else _reveal_frame()
	if frame.is_empty() or not is_instance_valid(player): return
	var centre := camera.unproject_position(frame.centre)
	# The painted body fills the middle of its canvas.
	var half := Vector2(centre.distance_to(camera.unproject_position(frame.centre + frame.half_right)) * 0.5,
		centre.distance_to(camera.unproject_position(frame.centre + frame.half_up)) * 0.9)
	var body := Rect2(centre - half, half * 2.0)
	var depth := -camera.to_local(frame.centre).z
	for index in range(_signs.size() - 1, -1, -1):
		var label: Variant = _signs[index]
		if not is_instance_valid(label):
			_signs.remove_at(index)
			continue
		if label.global_position.distance_squared_to(player.global_position) > SIGN_REACH * SIGN_REACH: continue
		# One character is a marker or an emblem, not lettering.
		if label.text.length() < 2 or not label.is_visible_in_tree(): continue
		if label.billboard == BaseMaterial3D.BILLBOARD_DISABLED and absf(label.global_basis.z.normalized().y) > 0.5: continue
		if -camera.to_local(label.global_position).z >= depth or not _label_rect(label).intersects(body): continue
		var id: int = label.get_instance_id()
		_covering[id] = true
		if not _sign_fades.has(id): _sign_fades[id] = 0.0


func _fade_signs(delta: float) -> void:
	for id: int in _sign_fades.keys():
		var label := instance_from_id(id) as Label3D
		if label == null:
			_sign_fades.erase(id)
			continue
		var target := 1.0 if _covering.has(id) else 0.0
		var weight: float = target if reduced_motion else move_toward(_sign_fades[id], target, delta / FADE_SECONDS)
		label.transparency = weight * SIGN_FADE
		if weight == 0.0: _sign_fades.erase(id)
		else: _sign_fades[id] = weight


func finish_building(blocker: CollisionObject3D) -> bool:
	if not _capture_active:
		return false
	_sync_capture_coastal_surfaces()
	_capture_active = false
	if not is_instance_valid(blocker) or _capture_geometry.is_empty():
		_restore_capture()
		return false
	var group_id := _next_group_id
	_next_group_id += 1
	var original_layer := blocker.collision_layer
	blocker.collision_layer |= RAY_COLLISION_LAYER
	var ray_body := _create_ray_geometry(blocker, _capture_geometry)
	var group := {"id": group_id, "blocker": blocker, "ray_body": ray_body, "geometry": _capture_geometry.duplicate(), "originals": _capture_originals.duplicate(), "managed_materials": _capture_managed_materials.duplicate(), "labels": _capture_labels.duplicate(), "label_originals": _capture_label_originals.duplicate(), "original_layer": original_layer}
	_building_groups.append(group)
	if not group.labels.is_empty(): _label_groups[group_id] = group
	_collider_to_group[blocker.get_instance_id()] = group_id
	blocker.tree_exiting.connect(_on_group_tree_exiting.bind(group_id), CONNECT_ONE_SHOT)
	if is_instance_valid(ray_body):
		_collider_to_group[ray_body.get_instance_id()] = group_id
	for geometry in group.geometry:
		if is_instance_valid(geometry):
			geometry.tree_exiting.connect(_on_geometry_tree_exiting.bind(group_id, geometry.get_instance_id()), CONNECT_ONE_SHOT)
	for label in group.labels:
		if is_instance_valid(label):
			label.tree_exiting.connect(_on_label_tree_exiting.bind(group_id, label.get_instance_id()), CONNECT_ONE_SHOT)
	_capture_geometry.clear()
	_capture_originals.clear()
	_capture_managed_materials.clear()
	_capture_labels.clear()
	_capture_label_originals.clear()
	return true


func _sync_capture_coastal_surfaces() -> void:
	# Builders may choose their final surface after registration. Snapshot that
	# exact material before the group is finalized, then reapply cutaway only to
	# supported surfaces; unsupported late selections remain untouched.
	for index in range(_capture_geometry.size() - 1, -1, -1):
		var geometry := _capture_geometry[index]
		if not is_instance_valid(geometry):
			continue
		var geometry_id := geometry.get_instance_id()
		var final_surface: Material = geometry.material_override
		if final_surface == _capture_managed_materials.get(geometry_id):
			continue
		if not _is_supported_surface(final_surface):
			_warn_unsupported_material(geometry, final_surface)
			_capture_geometry.remove_at(index)
			_capture_originals.erase(geometry_id)
			_capture_managed_materials.erase(geometry_id)
			continue
		_capture_originals[geometry_id] = final_surface
		if _is_coastal_surface(final_surface):
			_capture_managed_materials[geometry_id] = _apply_coastal_surface(geometry, final_surface as ShaderMaterial)
		else:
			_capture_managed_materials[geometry_id] = _apply_standard_surface(geometry, final_surface as StandardMaterial3D)


func refresh_visibility() -> void:
	_ray_samples += 1
	_active_group_id = 0
	_active_group_ids.clear()
	if resting or _building_groups.is_empty() or not is_instance_valid(player) or not is_instance_valid(camera) or _ray_query == null:
		return
	var frame := _reveal_frame()
	var samples: Array[Vector3] = [player.global_position + Vector3.UP * 1.0]
	if not frame.is_empty():
		samples = [
			frame.centre,
			frame.centre + frame.half_up * HEAD_SAMPLE_FRACTION,
			frame.centre - frame.half_up * ANKLE_SAMPLE_FRACTION,
		]
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	for body_point in samples:
		_collect_blockers(space, body_point)


func _collect_blockers(space: PhysicsDirectSpaceState3D, body_point: Vector3) -> void:
	var screen_point := camera.unproject_position(body_point)
	var ray_from := camera.project_ray_origin(screen_point)
	var ray_direction := camera.project_ray_normal(screen_point).normalized()
	var ray_length := ray_direction.dot(body_point - ray_from)
	if ray_length <= 0.05:
		return
	_ray_query.from = ray_from
	_ray_query.to = ray_from + ray_direction * (ray_length - 0.025)
	_ray_exclusions.clear()
	if player is CollisionObject3D:
		_ray_exclusions.append(player.get_rid())
	for hit_index in range(4):
		_ray_query.exclude = _ray_exclusions
		var hit: Dictionary = space.intersect_ray(_ray_query)
		if hit.is_empty():
			break
		var collider := hit.get("collider") as CollisionObject3D
		if not is_instance_valid(collider):
			break
		var group_id := int(_collider_to_group.get(collider.get_instance_id(), 0))
		if group_id != 0:
			_active_group_ids[group_id] = true
			if _active_group_id == 0:
				_active_group_id = group_id
		_ray_exclusions.append(collider.get_rid())


func set_resting(value: bool) -> void:
	resting = value
	refresh_visibility()
	refresh_signs()


func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	if reduced_motion:
		_fade_weight = 1.0 if not _active_group_ids.is_empty() else 0.0
		if _fade_weight > 0.0:
			_refresh_projection()
		_update_shader_uniforms(_last_player_depth)
		_refresh_registered_labels()
		return
	_sample_elapsed = SAMPLE_INTERVAL


func statistics() -> Dictionary:
	# The idle renderer needs no fresh mask, but the diagnostic still reports
	# the current camera and figure when nobody is blocking them.
	if _active_group_ids.is_empty() and _fade_weight == 0.0:
		_refresh_projection()
	return {
		"registered_buildings": _building_groups.size(),
		"registered_geometry": _count_geometry(),
		"active": not _active_group_ids.is_empty(),
		"active_group_id": _active_group_id,
		"active_groups": _active_group_ids.size(),
		"fade_weight": _fade_weight,
		"ray_samples": _ray_samples,
		"ray_mask": RAY_COLLISION_LAYER,
		"center_px": _last_center_px,
		"radius_px": _last_radius_px,
		"viewport_size": _last_viewport_size,
	}


func release() -> void:
	_detach_protection()
	_restore_capture()
	for group in _building_groups:
		_restore_group(group)
	_capture_active = false
	_capture_geometry.clear()
	_capture_originals.clear()
	_capture_managed_materials.clear()
	_restore_capture_labels()
	_building_groups.clear()
	_label_groups.clear()
	_covering.clear()
	for id: int in _sign_fades:
		var label := instance_from_id(id) as Label3D
		if label != null: label.transparency = 0.0
	_sign_fades.clear()
	_signs.clear()
	_coastal_materials.clear()
	_standard_materials.clear()
	_collider_to_group.clear()
	_active_group_ids.clear()
	_active_group_id = 0
	_fade_weight = 0.0
	_update_shader_uniforms(_last_player_depth)
	player = null
	camera = null
	reveal_visual = null
	_ray_query = null
	_ray_exclusions.clear()


func _physics_process(delta: float) -> void:
	_sample_elapsed += delta
	if _sample_elapsed >= SAMPLE_INTERVAL:
		_sample_elapsed = fposmod(_sample_elapsed, SAMPLE_INTERVAL)
		refresh_visibility()
		refresh_signs()


func _process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return
	_fade_signs(delta)
	var target_weight := 1.0 if not _active_group_ids.is_empty() else 0.0
	if target_weight == 0.0 and _fade_weight == 0.0 and _published_weight == 0.0:
		_refresh_registered_labels()
		return
	if not _refresh_projection():
		return
	if reduced_motion:
		_fade_weight = target_weight
	else:
		_fade_weight = move_toward(_fade_weight, target_weight, delta / FADE_SECONDS)
	_update_shader_uniforms(_last_player_depth)
	_refresh_registered_labels()


func _refresh_projection() -> bool:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return false
	var viewport := get_viewport()
	if viewport == null:
		return false
	var viewport_size := Vector2(viewport.get_visible_rect().size)
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return false
	var body_point := player.global_position + Vector3.UP * 1.0
	var radius := 0.0
	var frame := _reveal_frame()
	if frame.is_empty():
		var feet := camera.unproject_position(player.global_position)
		var head := camera.unproject_position(player.global_position + Vector3.UP * 1.9)
		# Scale with the projected body. Keep the usual distant radius compact, while
		# allowing a close actor's face and feet to fit inside the opening.
		radius = reveal_radius_px(feet.distance_to(head),viewport_size)
	else:
		body_point = frame.centre
		var screen_height := camera.unproject_position(body_point + frame.half_up).distance_to(camera.unproject_position(body_point - frame.half_up))
		var screen_width := camera.unproject_position(body_point + frame.half_right).distance_to(camera.unproject_position(body_point - frame.half_right))
		radius = visual_reveal_radius_px(Vector2(screen_width, screen_height), viewport_size)
	_last_center_px = camera.unproject_position(body_point)
	_last_radius_px = radius
	_last_viewport_size = viewport_size
	_last_player_depth = maxf(0.0, -camera.to_local(body_point).z)
	return true


static func reveal_radius_px(projected_height: float, viewport_size: Vector2) -> float:
	if projected_height<=0.0 or viewport_size.x<=0.0 or viewport_size.y<=0.0:
		return 0.0
	var short_edge_limit := minf(viewport_size.x,viewport_size.y)*BODY_RADIUS_VIEWPORT_RATIO
	var compact_radius := clampf(projected_height*BODY_RADIUS_HEIGHT_RATIO,BODY_RADIUS_MIN_PX,BODY_RADIUS_COMPACT_MAX_PX)
	# Past the original compact cap, preserve enough radius for the body to fit
	# around its y=1m center while keeping the ordinary view unchanged.
	var desired := maxf(compact_radius,projected_height*BODY_RADIUS_FIT_RATIO)
	return minf(desired,minf(BODY_RADIUS_MAX_PX,short_edge_limit))


## Radius that contains the whole camera-facing canvas (its half diagonal plus
## the soft edge), so painted hair, hats and feet stay inside the opening.
static func visual_reveal_radius_px(screen_size: Vector2, viewport_size: Vector2) -> float:
	if screen_size.x <= 0.0 or screen_size.y <= 0.0 or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return 0.0
	var desired := maxf(BODY_RADIUS_MIN_PX, screen_size.length() * 0.5 + EDGE_FEATHER_PX + VISUAL_MARGIN_PX)
	return minf(desired, minf(BODY_RADIUS_MAX_PX, minf(viewport_size.x, viewport_size.y) * BODY_RADIUS_VIEWPORT_RATIO))


func _update_shader_uniforms(player_depth: float) -> void:
	_last_player_depth = player_depth
	if _shader_material == null:
		return
	# Only the transition back to zero has a visible effect while exposed.
	if _fade_weight == 0.0 and _published_weight == 0.0:
		return
	var projection := Vector4(_last_center_px.x, _last_center_px.y, _last_radius_px, player_depth)
	if _published_viewport == _last_viewport_size and _published_projection == projection and _published_weight == _fade_weight:
		return
	_published_viewport = _last_viewport_size
	_published_projection = projection
	_published_weight = _fade_weight
	_update_standard_uniforms(_shader_material, player_depth)
	for source: StandardMaterial3D in _standard_materials:
		_update_standard_uniforms(_standard_materials[source], player_depth)
	# These are controller-owned copies. External overrides remain untouched,
	# and each authored coastal material receives the mask once per change.
	for source: ShaderMaterial in _coastal_materials:
		_update_coastal_uniforms(_coastal_materials[source], true)


func _update_standard_uniforms(material: ShaderMaterial, player_depth: float) -> void:
	material.set_shader_parameter("viewport_size_px", _last_viewport_size)
	material.set_shader_parameter("body_center_px", _last_center_px)
	material.set_shader_parameter("body_radius_px", _last_radius_px)
	material.set_shader_parameter("player_view_depth", player_depth)
	material.set_shader_parameter("cutaway_weight", _fade_weight)
	material.set_shader_parameter("edge_feather_px", EDGE_FEATHER_PX)


func _set_coastal_cutaway(target: GeometryInstance3D, enabled: bool) -> void:
	var material := target.material_override as ShaderMaterial
	if material != null:
		_update_coastal_uniforms(material, enabled)


func _update_coastal_uniforms(material: ShaderMaterial, enabled: bool) -> void:
	material.set_shader_parameter("occlusion_cutaway_enabled", 1.0 if enabled else 0.0)
	material.set_shader_parameter("occlusion_viewport_size_px", _last_viewport_size)
	material.set_shader_parameter("occlusion_body_center_px", _last_center_px)
	material.set_shader_parameter("occlusion_body_radius_px", _last_radius_px)
	material.set_shader_parameter("occlusion_player_view_depth", _last_player_depth)
	material.set_shader_parameter("occlusion_cutaway_weight", _fade_weight if enabled else 0.0)
	material.set_shader_parameter("occlusion_edge_feather_px", EDGE_FEATHER_PX)


func _count_geometry() -> int:
	var count := 0
	for group in _building_groups:
		for geometry in group.geometry:
			if is_instance_valid(geometry):
				count += 1
	return count


func _restore_capture() -> void:
	for geometry in _capture_geometry:
		if not is_instance_valid(geometry):
			continue
		var geometry_id: int = geometry.get_instance_id()
		if geometry.material_override == _capture_managed_materials.get(geometry_id):
			geometry.material_override = _capture_originals.get(geometry_id)
	_capture_geometry.clear()
	_capture_originals.clear()
	_capture_managed_materials.clear()
	_restore_capture_labels()


func _restore_capture_labels() -> void:
	for label in _capture_labels:
		if is_instance_valid(label):
			var original: Dictionary = _capture_label_originals.get(label.get_instance_id(), {})
			if not original.is_empty():
				label.visible = bool(original.get("visible", true))
				label.modulate = original.get("modulate", Color.WHITE)
	_capture_labels.clear()
	_capture_label_originals.clear()


func _refresh_registered_labels() -> void:
	var has_cutaway := not _active_group_ids.is_empty() and _fade_weight > 0.0001
	for group_id: int in _label_groups:
		var group: Dictionary = _label_groups[group_id]
		var labels: Array = group.labels
		var originals: Dictionary = group.label_originals
		for label in labels:
			if not is_instance_valid(label):
				continue
			var original: Dictionary = originals.get(label.get_instance_id(), {})
			if original.is_empty():
				continue
			var visible := bool(original.get("visible", true)) and not (has_cutaway and _label_overlaps_mask(label))
			var modulate: Color = original.get("modulate", Color.WHITE)
			if label.visible != visible:
				label.visible = visible
			if label.modulate != modulate:
				label.modulate = modulate


func _label_rect(label: Label3D) -> Rect2:
	var bounds := label.get_aabb()
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return Rect2(camera.unproject_position(label.global_position), Vector2.ZERO)
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for corner_index in range(8):
		var corner := bounds.position + Vector3(
			bounds.size.x if corner_index & 1 else 0.0,
			bounds.size.y if corner_index & 2 else 0.0,
			bounds.size.z if corner_index & 4 else 0.0
		)
		var world_corner: Vector3 = label.global_transform * corner
		var screen_corner := camera.unproject_position(world_corner)
		minimum = minimum.min(screen_corner)
		maximum = maximum.max(screen_corner)
	return Rect2(minimum, maximum - minimum)


func _label_overlaps_mask(label: Label3D) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(camera) or _last_radius_px <= 0.0:
		return false
	var label_center := label.global_position
	if -camera.to_local(label_center).z >= -camera.to_local(player.global_position + Vector3.UP).z:
		return false
	var room := _label_rect(label)
	var minimum := room.position
	var maximum := room.end
	var closest := Vector2(clampf(_last_center_px.x, minimum.x, maximum.x), clampf(_last_center_px.y, minimum.y, maximum.y))
	return closest.distance_to(_last_center_px) <= _last_radius_px


func _create_ray_geometry(blocker: CollisionObject3D, geometry_list: Array[GeometryInstance3D]) -> StaticBody3D:
	var ray_body := StaticBody3D.new()
	ray_body.name = "BuildingOcclusionRayBody"
	ray_body.collision_layer = RAY_COLLISION_LAYER
	ray_body.collision_mask = 0
	blocker.add_child(ray_body)
	for geometry in geometry_list:
		if not is_instance_valid(geometry):
			continue
		var shape := BoxShape3D.new()
		var local_to_blocker := blocker.global_transform.affine_inverse() * geometry.global_transform
		var box_mesh := geometry as MeshInstance3D
		if box_mesh != null and box_mesh.mesh is BoxMesh:
			shape.size = (box_mesh.mesh as BoxMesh).size
		elif box_mesh != null and (box_mesh.mesh is CylinderMesh or box_mesh.mesh is SphereMesh):
			var bounds := box_mesh.mesh.get_aabb()
			if not bounds.has_volume():
				continue
			shape.size = bounds.size
			local_to_blocker *= Transform3D(Basis.IDENTITY, bounds.get_center())
		elif geometry is MultiMeshInstance3D and (geometry as MultiMeshInstance3D).multimesh != null:
			var bounds := (geometry as MultiMeshInstance3D).multimesh.get_aabb()
			if bounds.has_volume():
				shape.size = bounds.size
				local_to_blocker *= Transform3D(Basis.IDENTITY, bounds.get_center())
			else:
				continue
		else:
			continue
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.transform = local_to_blocker
		ray_body.add_child(collision)
	return ray_body


func _on_geometry_tree_exiting(group_id: int, geometry_id: int) -> void:
	for group_index in range(_building_groups.size() - 1, -1, -1):
		var group: Dictionary = _building_groups[group_index]
		if int(group.id) != group_id:
			continue
		var geometry: Array = group.geometry
		for index in range(geometry.size() - 1, -1, -1):
			var item: GeometryInstance3D = geometry[index]
			if item == null or item.get_instance_id() == geometry_id:
				geometry.remove_at(index)
		group.geometry = geometry
		group.originals.erase(geometry_id)
		group.managed_materials.erase(geometry_id)
		if geometry.is_empty():
			_remove_group_at(group_index)
		return


func _on_label_tree_exiting(group_id: int, label_id: int) -> void:
	for group in _building_groups:
		if int(group.id) != group_id:
			continue
		var labels: Array = group.labels
		for index in range(labels.size() - 1, -1, -1):
			var item: Label3D = labels[index]
			if item == null or item.get_instance_id() == label_id:
				labels.remove_at(index)
		group.labels = labels
		if labels.is_empty(): _label_groups.erase(group_id)
		group.label_originals.erase(label_id)
		return


func _on_group_tree_exiting(group_id: int) -> void:
	for group_index in range(_building_groups.size() - 1, -1, -1):
		if int(_building_groups[group_index].id) == group_id:
			_remove_group_at(group_index)
			return


func _remove_group_at(group_index: int) -> void:
	var group: Dictionary = _building_groups[group_index]
	var group_id := int(group.id)
	_label_groups.erase(group_id)
	_active_group_ids.erase(group_id)
	if group_id == _active_group_id:
		_active_group_id = int(_active_group_ids.keys()[0]) if not _active_group_ids.is_empty() else 0
	_restore_group(group)
	_building_groups.remove_at(group_index)


func _restore_group(group: Dictionary) -> void:
	var group_id := int(group.id)
	var blocker: CollisionObject3D = group.blocker
	if is_instance_valid(blocker):
		_collider_to_group.erase(blocker.get_instance_id())
		blocker.collision_layer = int(group.original_layer)
		var cleanup := _on_group_tree_exiting.bind(group_id)
		if blocker.tree_exiting.is_connected(cleanup):
			blocker.tree_exiting.disconnect(cleanup)
	var ray_body: CollisionObject3D = group.ray_body
	if is_instance_valid(ray_body):
		_collider_to_group.erase(ray_body.get_instance_id())
		ray_body.collision_layer = 0
		ray_body.queue_free()
	for geometry in group.geometry:
		if not is_instance_valid(geometry):
			continue
		var geometry_id: int = geometry.get_instance_id()
		var cleanup := _on_geometry_tree_exiting.bind(group_id, geometry_id)
		if geometry.tree_exiting.is_connected(cleanup):
			geometry.tree_exiting.disconnect(cleanup)
		var managed: Dictionary = group.managed_materials
		if geometry.material_override == managed.get(geometry_id):
			geometry.material_override = group.originals.get(geometry_id)
	for label in group.labels:
		if is_instance_valid(label):
			var label_id: int = label.get_instance_id()
			var cleanup := _on_label_tree_exiting.bind(group_id, label_id)
			if label.tree_exiting.is_connected(cleanup):
				label.tree_exiting.disconnect(cleanup)
			var original: Dictionary = group.label_originals.get(label_id, {})
			if not original.is_empty():
				label.visible = bool(original.get("visible", true))
				label.modulate = original.get("modulate", Color.WHITE)
