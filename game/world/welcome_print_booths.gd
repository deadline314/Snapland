extends RefCounted
## Stations in the welcome district. Keep the public interaction spot on
## the path, and build the housing and its own miniature behind the spot.
const Scenery = preload("res://game/world/scenery_kit.gd")
const Layout = preload("res://game/world/island_layout.gd")
const Enamel = preload("res://game/world/painted_finish.gdshader")
const PRINTS := "res://assets/world/welcome-souvenirs.webp"
const GRID := Vector2(3, 4)
const TILE := Vector2(320, 160)
const POSTER := Vector2(2.64, 1.32)
const PANEL := Vector3(0, 1.76, 0.24)
const ANGLE := -0.38
const HULL := Vector3(2.90, 2.74, 1.16)
const FOOT := Color("#643d32")
const INK := Color("#213747")
const BRASS := Color("#efb456")
const PAPER := Color("#fff2c7")
const TITLES := ["黑郵投遞", "風箏走線", "水柱跳拍", "路口代班", "撿帽領賞", "彩帶打卡",
		"偷接水管", "扶正招牌", "借影過關", "泡泡封存", "喬座位", "四件樂器"]
const PAINT := [Color("#b84939"), Color("#28777a"), Color("#2579aa"), Color("#cd653e"),
		Color("#1f6771"), Color("#9d4665"), Color("#4e7953"), Color("#b34036"),
		Color("#463d75"), Color("#a64040"), Color("#468276"), Color("#87415e")]
## (x, z) from the entrance, against the workshop, basin, deck and stage.
const SITE := [Vector2(-0.45, -1.96), Vector2(2.12, -1.84), Vector2(1.02, -1.87),
		Vector2(1.40, -1.86), Vector2(-1.1, -1.9), Vector2(-1.14, -1.96),
		Vector2(-0.85, -1.83), Vector2(0.05, -1.59), Vector2(2.14, -1.95),
		Vector2(0.23, -1.90), Vector2(1.26, -1.83), Vector2(-0.54, -1.86)]


static func position(world: Node3D, index: int) -> Vector3:
	var at: Vector3 = Layout.GAME_ENTRIES[index].position
	at += Vector3(SITE[index].x, 0, SITE[index].y)
	at.y = 0.58 if index == 9 else world.ground_surface_y(at)
	return at


static func build(world: Node3D) -> void:
	var surfaces := _enamel()
	var contacts: Array[Transform3D] = []
	var colors: Array[Color] = []
	for index in TITLES.size():
		var entry: Vector3 = Layout.GAME_ENTRIES[index].position
		var at := position(world, index)
		world._point("game-%03d" % (index + 1), TITLES[index], entry, 1.45)
		var start := world.get_child_count()
		world.occlusion_controller.begin_building()
		_station(world, at, index, surfaces)
		var root := Node3D.new()
		root.name = "GameFeature%03d" % (index + 1)
		world.add_child(root)
		world._adopt_district_geometry(root, start)
		var blocker: StaticBody3D = world._district_occlusion_blocker(root, "FeatureOcclusionBlocker")
		world.occlusion_controller.finish_building(blocker)
		contacts.append(Transform3D(Basis.from_scale(Vector3(4.7, 1.0, 2.05)), at + Vector3.UP * 0.022))
		colors.append(Color.WHITE)
	var shadow := PlaneMesh.new()
	shadow.size = Vector2.ONE
	var feet: MultiMeshInstance3D = world._multi_mesh(shadow, Vector3.ZERO, contacts, colors, world.contact_shadow_material)
	feet.name = "StationContact"
	feet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _enamel() -> Array[ShaderMaterial]:
	var wood := ShaderMaterial.new()
	wood.shader = Enamel
	wood.set_shader_parameter("vertex_tint", true)
	wood.set_shader_parameter("surface_roughness", 0.71)
	wood.set_shader_parameter("light_fill", 0.13)
	var poster := ShaderMaterial.new()
	poster.shader = Enamel
	poster.set_shader_parameter("surface_roughness", 0.64)
	poster.set_shader_parameter("light_fill", 0.48)
	# Printed on enamel: it dulls outside the line but the picture stays legible.
	poster.set_shader_parameter("wear", 0.28)
	var atlas := load(PRINTS) as Texture2D if ResourceLoader.exists(PRINTS) else null
	if atlas != null and atlas.get_size() == GRID * TILE:
		poster.set_shader_parameter("illustrated", true)
		poster.set_shader_parameter("illustration", atlas)
	else:
		push_warning("Station prints unavailable. Keeping the reliefs and local titles.")
		poster.set_shader_parameter("tint", PAPER)
	return [wood, poster]


static func _station(world: Node3D, at: Vector3, index: int, surfaces: Array[ShaderMaterial]) -> void:
	var sculpt := Scenery.Sculpt.new()
	var tilt := Basis(Vector3.RIGHT, ANGLE)
	_cabinet(sculpt, PAINT[index], tilt)
	_mount(world, at, sculpt, index)
	var casework: MeshInstance3D = world._mesh(sculpt.mesh(), at, surfaces[0])
	casework.name = "PrintCabinet"
	var base := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var footprint := BoxShape3D.new()
	footprint.size = HULL
	collision.shape = footprint
	base.position = Vector3(0, HULL.y * 0.5, 0.02)
	base.add_child(collision)
	casework.add_child(base)
	var poster: MeshInstance3D = world._mesh(_tile(index), at + PANEL + tilt.z * 0.064, surfaces[1])
	poster.name = "Souvenir"
	poster.basis = tilt
	poster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var title: Label3D = world._label(TITLES[index], at + PANEL + tilt * Vector3(0, 1.03, 0.101), 40, PAPER)
	title.name = "StationName"
	# The name is painted onto the case, so let the same visibility owner
	# reveal or mask it. A second proximity gate would restore an empty sign.
	title.visibility_range_end = 0.0
	title.pixel_size = minf(0.0135, 2.42 / (title.font_size * title.text.length()))
	title.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	title.basis = tilt
	title.outline_modulate = INK
	title.outline_size = 5
	world.occlusion_controller.register_visibility_label(title)


static func _tile(index: int) -> ArrayMesh:
	var face := QuadMesh.new()
	face.size = POSTER
	var data := face.get_mesh_arrays()
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var cell := Vector2(index % int(GRID.x), index / int(GRID.x))
	# Three texels of bleed isolate the neighbouring inks under mip filtering.
	for i in uv.size():
		uv[i] = (cell + (uv[i] * (TILE - Vector2.ONE * 6.0) + Vector2.ONE * 3.0) / TILE) / GRID
	data[Mesh.ARRAY_TEX_UV] = uv
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return surface


## The twelve original toys have different pivots. Seat each one on the
## cap without baking its live animation or transparent parts into the box.
static func _mount(world: Node3D, at: Vector3, s: Scenery.Sculpt, index: int) -> void:
	const BOTTOM := [2.88, 2.78, 2.92, 2.95, 3.00, 3.01, 3.19, 2.81, 2.66, 2.82, 2.53, 2.85]
	var mount := Vector3(0, 3.18 - BOTTOM[index], -0.27)
	world._game_feature(index, at + mount, PAINT[index])
	if index in [0, 1, 5, 9]:
		for side in [-1.0, 1.0]:
			var x := 0.65 if index == 0 else 0.8
			var stem := 0.58 if index != 9 else 0.42
			s.box(Vector3(side * x, 3.17 + stem * 0.5, -0.28), Vector3(0.065, stem, 0.065), BRASS)
		s.box(Vector3(0, 3.24, -0.27), Vector3(1.76, 0.09, 0.14), BRASS)
	if index in [1, 6, 9]:
		s.tube(Vector3(0, 3.39, -0.27), 0.13, 0.09, 0.45, BRASS)
	if index == 6:
		s.tube(Vector3(0, 3.25, -0.27), 0.81, 0.79, 0.125, Color("#446646"), 12)
	if index == 7:
		for side in [-1.0, 1.0]:
			s.box(mount + Vector3(side * 0.9, 3.42, 0), Vector3(0.07, 0.46, 0.08), BRASS)


static func _cabinet(s: Scenery.Sculpt, paint: Color, tilt: Basis) -> void:
	# Rebated base, a real coin slot and a striped ledge with two manual controls.
	s.box(Vector3(0, 0.09, 0), Vector3(3.02, 0.35, 1.27), FOOT)
	s.box(Vector3(0, 0.28, 0), Vector3(2.99, 0.08, 1.25), BRASS)
	s.box(Vector3(0, 0.56, 0), Vector3(2.85, 0.58, 1.10), paint)
	s.box(Vector3(0, 0.60, 0.57), Vector3(1.13, 0.27, 0.06), BRASS)
	s.box(Vector3(0, 0.62, 0.62), Vector3(0.95, 0.12, 0.07), INK)
	s.box(Vector3(0, 0.57, 0.72), Vector3(0.63, 0.03, 0.26), PAPER, Basis(Vector3.RIGHT, 0.16))
	s.box(Vector3(0, 0.84, 0.08), Vector3(3.1, 0.14, 1.41), INK)
	s.box(Vector3(0, 0.95, 0.084), Vector3(3.08, 0.10, 1.44), BRASS)
	for slot in 13:
		s.box(Vector3((slot - 6) * 0.234, 0.853, 0.80), Vector3(0.23, 0.118, 0.05), paint if slot % 2 == 0 else PAPER)
	for side in [-1.0, 1.0]:
		s.tube(Vector3(side * 1.21, 1.025, 0.647), 0.108, 0.108, 0.08, INK)
		s.ball(Vector3(side * 1.21, 1.063, 0.647), 0.09, Color("#fa7752") if side < 0 else PAPER, Color.TRANSPARENT, 8, 3, 0.80)
		s.box(Vector3(side * 1.33, 1.98, -0.36), Vector3(0.18, 2.11, 0.3), FOOT)
		s.box(Vector3(side * 1.33, 2.93, -0.36), Vector3(0.26, 0.14, 0.36), BRASS)
		for index in 3:
			s.box(Vector3(side * (0.81 + index * 0.19), 0.58, 0.56), Vector3(0.11, 0.28, 0.04), paint.lightened(0.28))
	# Keep the printed card and the lettering on the same sloped surface.
	s.box(PANEL + tilt * Vector3(0, 0.30, -0.23), Vector3(2.91, 2.25, 0.52), FOOT, tilt)
	s.box(PANEL + tilt * Vector3(0, 0.3, 0.024), Vector3(3.02, 2.21, 0.04), BRASS, tilt)
	s.box(PANEL + tilt * Vector3(0, 0, 0.045), Vector3(2.77, 1.42, 0.022), INK, tilt)
	s.box(PANEL + tilt * Vector3(0, 1.063, 0.056), Vector3(2.91, 0.601, 0.05), paint.darkened(0.32), tilt)
	for side in [-1.0, 1.0]:
		for bolt in range(-2, 4):
			var pin := PANEL + tilt * Vector3(side * 1.423, bolt * 0.34, 0.06)
			s.ball(pin, 0.046, PAPER, Color.TRANSPARENT, 6, 3)
	# The cap stops short of the lettering: the camera looks down over its front edge.
	s.box(Vector3(0, 3.065, -0.41), Vector3(3.14, 0.14, 0.5), INK)
	s.box(Vector3(0, 3.16, -0.27), Vector3(2.98, 0.08, 0.70), paint)
