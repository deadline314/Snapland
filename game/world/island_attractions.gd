extends Node3D

## Scene-scoped owner for the tidal shell carousel and its short ride lifecycle.
signal ride_changed(active: bool)

const Shells := preload("res://game/world/shell_carousel.gd")
const RIDE_SECONDS := 12.0
const RIDE_POINT_ID := "ride-tide"

var _world: Node3D
var _player: CharacterBody3D
var _interaction_position := Vector3(-10.4, 0.28, 12.2)
var _ride_pivot: Node3D
var _seat_marker: Marker3D
var _riding := false
var _reduced_motion := false
var _elapsed := 0.0
var _saved_position := Vector3.ZERO
var _framing := Transform3D.IDENTITY
var _height := 0.0
var _v_offset := 0.0
var _fences: Node3D
var _light_panels: Array[ShaderMaterial] = []
var _lamplight := 0.0
var _normal_fill := 0.0
var _materials: Dictionary = {}
var _geometry_parent: Node3D
var _ride_lights: Array[OmniLight3D] = []

func configure(world: Node3D, player: CharacterBody3D, interaction_position: Vector3) -> void:
	_world = world
	_player = player
	_interaction_position = interaction_position
	_build_coastal_boardwalk()
	_build_tide_carousel()
	_register_ride_cutaway()
	# Register the final instances after the world has copied its cutaway materials.
	for label in ["PaintedDolphins", "OverheadGondolaRing"]:
		var panel := _ride_pivot.get_node(label) as MeshInstance3D
		if panel != null and panel.material_override is ShaderMaterial:
			_light_panels.append(panel.material_override)


func set_lamplight(amount: float) -> void:
	_lamplight = clampf(amount, 0.0, 1.0)
	for finish in _light_panels:
		finish.set_shader_parameter("light_fill", _lamplight * 0.38)
	if _riding: _fill_subject()


func _fill_subject() -> void:
	var coat := _world.avatar.material_override as ShaderMaterial
	if is_instance_valid(coat):
		coat.set_shader_parameter("portrait_fill", 0.12 + 0.36 * _lamplight if _riding else _normal_fill)

func _register_ride_cutaway() -> void:
	var controller: Node = _world.get("occlusion_controller")
	if not is_instance_valid(controller):
		return
	controller.begin_building()
	for geometry in _ride_pivot.find_children("*","MeshInstance3D",true,false):
		controller.register_geometry(geometry,geometry.material_override)
	var blocker := StaticBody3D.new()
	blocker.name = "RideVisibilityBlocker"
	blocker.collision_layer = 0
	blocker.collision_mask = 0
	_ride_pivot.add_child(blocker)
	controller.finish_building(blocker)

func _build_coastal_boardwalk() -> void:
	# Low timber deck links the plaza edge to the ride without a stair or a tide gate.
	var main_deck := _box(Vector3(-9.6, 0.16, 10.0), Vector3(7.8, 0.2, 6.8), Color("#8c704c"))
	main_deck.name = "TideBoardwalkDeck"
	main_deck.material_override = _surface(1,1.8,Color("#ead8b4"))
	var body := StaticBody3D.new()
	body.name = "TideBoardwalkWalkSurfaceBody"
	var shape := CollisionShape3D.new()
	shape.name = "CollisionShape3D"
	# One convex top profile keeps the flat deck, fall-through-free ramp and lawn
	# at a single continuous support surface. Its landward face stays below the
	# floor top so the island ground collider meets it without a blocking lip.
	var walk_profile := ConvexPolygonShape3D.new()
	var profile: Array[Vector2] = [
		Vector2(-3.9,0.1), Vector2(3.9,0.1), Vector2(5.4,0.02),
		Vector2(6.4,0.02), Vector2(6.4,-0.12), Vector2(-3.9,-0.12),
	]
	var profile_points := PackedVector3Array()
	for edge_z in [-3.4,3.4]:
		for point in profile:
			profile_points.append(Vector3(point.x,point.y,edge_z))
	walk_profile.points = profile_points
	shape.shape = walk_profile
	body.add_child(shape)
	main_deck.add_child(body)
	# Visible approach is a shallow timber sheet; its continuous top is supplied
	# by TideBoardwalkWalkSurfaceBody rather than a vertical-ended slab collider.
	var ramp_angle := -atan(0.08 / 1.5)
	var ramp_length := sqrt(1.5 * 1.5 + 0.08 * 0.08)
	var ramp_center_y := 0.22 - cos(ramp_angle) * 0.02
	var ramp_size := Vector3(ramp_length,0.04,6.8)
	var connector := _box(Vector3(-4.95,ramp_center_y,10.0),ramp_size,Color("#9a7952"))
	connector.name = "TideBoardwalkApproach"
	connector.material_override = _surface(1,1.2,Color("#e0c79a"))
	connector.rotation.z = ramp_angle
	# The outer rail is behind the passenger lens. Keep its collision in
	# place during the close-up, outside the photograph.
	_fences = Node3D.new()
	_fences.name = "PierRails"
	add_child(_fences)
	_geometry_parent = _fences
	for z_offset in [-3.15,3.15]:
		for index in range(6):
			var x := -12.3 + float(index)*1.1
			var post := _cylinder(Vector3(x,0.68,10.0+z_offset),0.07,0.78,Color("#6d5c45"))
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add_cylinder_collision(post,0.07,0.78,"TideBoardwalkRailPostCollision")
		for segment in range(5):
			var rail := _box(Vector3(-11.75+segment*1.1,0.92,10.0+z_offset),Vector3(1.1,0.055,0.055),Color("#ddc99f"))
			_add_box_collision(rail,Vector3(1.1,0.055,0.055),"TideBoardwalkHandrailCollision")
	Shells.fit_lifebelts(_world, _fences)
	_geometry_parent = null
	# Actual light sources match the visible lamps. They join the world's
	# existing nearest-eight / shadow-two budget, rather than adding a second
	# lighting system or treating emissive seat decorations as illumination.
	for position in [Vector3(-13.0,2.15,12.7),Vector3(-6.4,2.15,7.2)]:
		_world._cylinder(position-Vector3(0,1.0,0),0.065,2.0,Color("#8a7353"))
		_world._lantern(position)
		var light := OmniLight3D.new()
		light.name="CarouselLamp%d"%(_ride_lights.size()+1)
		light.position=position
		light.light_color=Color("#ffd49a")
		light.omni_range=7.2
		light.light_energy=0.0
		_world.add_child(light)
		_world.lamps.append(light)
		_ride_lights.append(light)

func _build_tide_carousel() -> void:
	_ride_pivot = Node3D.new()
	_ride_pivot.name = "TidalCarouselTurntable"
	_ride_pivot.position = Vector3(-9.7,0.28,10.0)
	add_child(_ride_pivot)
	_geometry_parent = _ride_pivot
	var foundation := _cylinder(Vector3.ZERO,2.6,0.18,Color("#a89167"),2.6)
	foundation.name = "CarouselFoundation"
	foundation.material_override = _surface(4,1.7,Color("#d3bd91"))
	_add_cylinder_collision(foundation,2.6,0.18,"CarouselFoundationCollision")
	var spindle := _cylinder(Vector3(0,1.52,0),0.19,2.6,Color("#765c42"),0.27)
	spindle.name = "ShellCarouselSpindle"
	spindle.material_override = _surface(1,1.2,Color("#d4b27a"))
	_add_cylinder_collision(spindle,0.19,2.6,"CarouselSpindleCollision")
	_seat_marker = Shells.assemble(_world, _ride_pivot)
	var sign := Label3D.new()
	sign.text = "潮汐貝殼輪"
	sign.font_size = 24
	sign.pixel_size = 0.012
	sign.position = _ride_pivot.position + Vector3.UP * 5.0
	sign.modulate = Color("#fff3d5")
	sign.outline_size = 7
	sign.outline_modulate = Color("#183948")
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign)
	_world.local_sign_labels.append(sign)
	_world.occlusion_controller.register_sign(sign)
	_geometry_parent = null

func _process(delta: float) -> void:
	if not _riding:
		return
	if not is_instance_valid(_world) or bool(_world.get("blocked")):
		end_ride()
		return
	_elapsed = minf(RIDE_SECONDS,_elapsed+delta)
	var progress := _elapsed/RIDE_SECONDS
	_ride_pivot.rotation.y = 0.0 if _reduced_motion else TAU*progress
	if is_instance_valid(_player) and is_instance_valid(_seat_marker):
		var seat_position := _seat_marker.global_position
		_player.global_position = seat_position
		_player.velocity = Vector3.ZERO
		frame_rider()
	if _elapsed >= RIDE_SECONDS:
		end_ride()

func start_ride() -> bool:
	if _riding or not is_instance_valid(_world) or not is_instance_valid(_player):
		return false
	if bool(_world.get("blocked")) or _player.global_position.distance_to(_interaction_position)>2.4:
		return false
	_saved_position = _player.position
	var lens := _world.camera as Camera3D
	var coat := _world.avatar.material_override as ShaderMaterial
	var original: Variant = coat.get_shader_parameter("portrait_fill") if is_instance_valid(coat) else null
	_normal_fill = original if original is float else 0.0
	_framing = lens.transform
	_height = lens.size
	_v_offset = lens.v_offset
	_elapsed = 0.0
	_ride_pivot.rotation.y = 0.0
	_riding = true
	_fences.hide()
	_player.velocity=Vector3.ZERO
	_player.global_position=_seat_marker.global_position
	frame_rider()
	_fill_subject()
	ride_changed.emit(true)
	return true

func end_ride() -> void:
	if not _riding:
		return
	_riding = false
	if is_instance_valid(_fences): _fences.show()
	_elapsed = 0.0
	_ride_pivot.rotation.y = 0.0
	if is_instance_valid(_player):
		_player.velocity=Vector3.ZERO
		# Local coordinates also remain valid from ParkWorld._exit_tree(), when
		# global transforms are no longer available.
		_player.position=_saved_position
	if is_instance_valid(_world):
		if is_instance_valid(_world.avatar): _fill_subject()
		var lens := _world.camera as Camera3D
		if is_instance_valid(lens) and _height > 0.0:
			lens.transform = _framing
			lens.size = _height
			lens.v_offset = _v_offset
	ride_changed.emit(false)


## The portrait camera rides the front of the occupied shell. The same
## orthographic lens remains active for the world, shadows and cutaways.
func frame_rider() -> void:
	if not _riding or not is_instance_valid(_seat_marker): return
	var lens := _world.camera as Camera3D
	if not is_instance_valid(lens): return
	var out := _seat_marker.global_basis.z.normalized()
	var focus := _seat_marker.global_position + Vector3.UP * 1.255
	lens.size = 3.45
	lens.v_offset = 0.0
	lens.global_position = focus + out * 0.89 + Vector3.UP * 0.238
	lens.look_at(focus, Vector3.UP)

func is_riding() -> bool:
	return _riding

func ride_elapsed() -> float:
	return _elapsed if _riding else 0.0

func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion=enabled
	if enabled and _riding:
		_ride_pivot.rotation.y=0.0
		_player.global_position = _seat_marker.global_position
		frame_rider()

func _box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size=size
	var instance := MeshInstance3D.new()
	instance.mesh=mesh
	instance.position=pos
	instance.material_override=_mat(color)
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	(_geometry_parent if is_instance_valid(_geometry_parent) else self).add_child(instance)
	return instance

func _add_cylinder_collision(mesh_instance: MeshInstance3D, radius: float, height: float, body_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collision.shape = shape
	body.add_child(collision)
	mesh_instance.add_child(body)
	return body

func _add_box_collision(mesh_instance: MeshInstance3D, size: Vector3, body_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	mesh_instance.add_child(body)
	return body

func _cylinder(pos: Vector3, radius: float, height: float, color: Color, top: float=-1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius=radius if top<0.0 else top
	mesh.bottom_radius=radius
	mesh.height=height
	mesh.radial_segments=20
	var instance := MeshInstance3D.new()
	instance.mesh=mesh
	instance.position=pos
	instance.material_override=_mat(color)
	(_geometry_parent if is_instance_valid(_geometry_parent) else self).add_child(instance)
	return instance

func _sphere(pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2.0
	mesh.radial_segments=16
	mesh.rings=8
	var instance := MeshInstance3D.new()
	instance.mesh=mesh
	instance.position=pos
	instance.material_override=_mat(color)
	(_geometry_parent if is_instance_valid(_geometry_parent) else self).add_child(instance)
	return instance

func _mesh(mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh=mesh
	instance.position=pos
	instance.material_override=material
	(_geometry_parent if is_instance_valid(_geometry_parent) else self).add_child(instance)
	return instance

func _mat(color: Color, emissive := false) -> StandardMaterial3D:
	var key := color.to_html(true)+":"+str(emissive)
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=0.82
	if emissive:
		material.emission_enabled=true
		material.emission=color
		material.emission_energy_multiplier=0.38
	_materials[key]=material
	return material

func _surface(tile_index: int, world_tile_size: float, tint: Color) -> Material:
	if is_instance_valid(_world) and _world.has_method("_coastal_surface"):
		return _world.call("_coastal_surface",tile_index,world_tile_size,tint) as Material
	return _mat(tint)
