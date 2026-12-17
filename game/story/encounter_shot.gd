extends RefCounted
## Temporary marks for a close conversation. Move only the visual anchors and
## their ground shadows. Locomotion, NPC routes and interaction points stay put.
## The alpha caster follows the source sprite's global pose automatically.
const GAP := 2.00
const MAX_DISTANCE := 2.7
const SIDE := {"ticket": 1.0, "imp": 1.0, "announcer": -1.0}
## Leave space at the end of each patrol for the hanging arrow and fountain.
const LEFT_LIMIT := {"ticket": -3.29, "announcer": 3.88}
var role := ""
var _origins: Dictionary = {}
var _hidden: Array[Node3D] = []
var _lit: Array[ShaderMaterial] = []
var _world: Node3D


func arrange(world: Node3D, partner: String) -> void:
	restore()
	if not SIDE.has(partner) or not is_instance_valid(world): return
	var host := world.story_actor(partner) as Sprite3D
	var hero := world.avatar as Sprite3D
	var camera := world.camera as Camera3D
	if not is_instance_valid(host) or not is_instance_valid(hero) or not is_instance_valid(camera): return
	var distance := (hero.global_position - host.global_position).slide(Vector3.UP)
	if distance.length() > MAX_DISTANCE: return
	var right := camera.global_basis.x.slide(Vector3.UP).normalized()
	var side := float(SIDE[partner])
	# Keep the actor on a clear mark beside the host, even when walking right
	# through it. The camera never swings behind the painted scenery.
	var clearance := maxf(0.0, float(LEFT_LIMIT.get(partner, host.global_position.x)) - host.global_position.x)
	var offset := right * (side * GAP + clearance) - distance
	for element: Node3D in [world.avatar_ground_anchor, world.avatar_contact_shadow]:
		_mark(element, offset)
	if clearance > 0.0:
		var anchor := host.get_parent_node_3d()
		_mark(anchor, right * clearance)
		for shadow in world.contact_shadows:
			if shadow.anchor == anchor.get_parent_node_3d():
				_mark(shadow.node, right * clearance)
				break
	_world = world
	world.meeting_direction = "front_left" if side > 0 else "front_right"
	var label := world._npc_record_for_role(partner).get("name_label") as Label3D
	if is_instance_valid(label) and label.visible:
		_hidden.append(label)
		label.hide()
	# A painted foreground plant or lamp may cross the new mark. Check only
	# on entry, in camera space, keeping all other scenery and physical posts.
	var axes := camera.global_basis.orthonormalized().transposed()
	for shadow in world.foliage_shadow_casters:
		if not is_instance_valid(shadow): continue
		var source := shadow.source as Sprite3D
		if not is_instance_valid(source) or not source.visible: continue
		var ahead: Vector3 = axes * (source.global_position - hero.global_position)
		if ahead.z <= 0.0 or ahead.z > 12.0: continue
		var half := source.get_item_rect().size * source.pixel_size * 0.5
		if absf(ahead.y) > 1.2 + half.y: continue
		if minf(absf(ahead.x), absf(ahead.x + side * GAP)) > 0.6 + half.x: continue
		_hidden.append(source)
		source.hide()
	for figure: Sprite3D in [hero, host]:
		var paint := figure.material_override as ShaderMaterial
		if paint == null or paint.shader != world.LIVING_SPRITE: continue
		paint.set_shader_parameter("portrait_fill", 0.24)
		_lit.append(paint)
	role = partner


func _mark(element: Node3D, offset: Vector3) -> void:
	if not is_instance_valid(element): return
	_origins[element] = Vector2(element.position.x, element.position.z)
	element.global_position += offset


func restore() -> void:
	if is_instance_valid(_world): _world.meeting_direction = ""
	_world = null
	for paint in _lit:
		if is_instance_valid(paint): paint.set_shader_parameter("portrait_fill", 0.0)
	_lit.clear()
	for item in _hidden:
		if is_instance_valid(item): item.show()
	_hidden.clear()
	for element: Variant in _origins:
		if not is_instance_valid(element): continue
		var saved: Vector2 = _origins[element]
		# Grounding owns Y and can update it during an interaction animation.
		element.position = Vector3(saved.x, element.position.y, saved.y)
	_origins.clear()
	role = ""
