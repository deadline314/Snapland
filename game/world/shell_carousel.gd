extends RefCounted
## One spun base, one painted canopy and four outward-facing clam shells.
## Ribs, trim, cushions and rivets are baked into their owning surfaces.
const Kit := preload("res://game/world/scenery_kit.gd")
const PAINT := preload("res://game/world/painted_finish.gdshader")
const ART := "res://assets/world/shell-canopy.webp"
const TEAL := Color("#126076")
const SEA := Color("#37a9a6")
const PEARL := Color("#ffeac3")
const NAVY := Color("#223751")
const GOLD := Color("#f4bd57")
const CORAL := Color("#dc5848")
const TONES := [Color("#f66d55"), Color("#44ada7"), Color("#efa641"), Color("#a78ec5")]
const ORBIT := 1.55
const FLOOR := 0.18
const CUSHION := 0.49
const RIM := 2.58
const SECTORS := 48
const ROOF := 3.04
const MAST := 4.00
const LOBES := 9
const SAMPLES := LOBES * 4


static func assemble(world: Node3D, turntable: Node3D) -> Marker3D:
	const KEY := "shell-enamel"
	if not world.material_cache.has(KEY):
		var coat := ShaderMaterial.new()
		coat.shader = PAINT
		coat.set_shader_parameter("vertex_tint", true)
		coat.set_shader_parameter("surface_roughness", 0.67)
		world.material_cache[KEY] = coat
	var enamel: Material = world.material_cache[KEY]
	var orbit := Node3D.new()
	orbit.name = "ShellGondolas"
	turntable.add_child(orbit)
	var trim := Kit.Sculpt.new()
	_deck(trim)
	_mesh(turntable, "TideInlay", trim.mesh(), enamel)
	var crown := Kit.Sculpt.new()
	_crown(crown)
	_mesh(turntable, "OverheadGondolaRing", crown.mesh(), enamel, Vector3.UP * ROOF)
	_mesh(turntable, "PaintedDolphins", _roof_mesh(), _painting(world), Vector3.UP * ROOF)
	var post := Kit.Sculpt.new()
	var shaft := ROOF - FLOOR
	post.tube(Vector3.ZERO, 0.045, 0.045, shaft, GOLD, 8)
	for side in [-1.0, 1.0]:
		post.tube(Vector3.UP * side * (shaft * 0.5 - 0.12), 0.082, 0.082, 0.23, TEAL)
		post.ball(Vector3.UP * side * (shaft * 0.5 - 0.24), 0.084, PEARL, Color.TRANSPARENT, 8, 4, 0.76)
	var rider: Marker3D
	for index in TONES.size():
		var boat := Node3D.new()
		boat.name = "ShellSeat%d" % (index + 1)
		var angle := TAU * index / TONES.size()
		boat.position = Vector3(cos(angle), 0, sin(angle)) * ORBIT
		boat.rotation.y = PI * 0.5 - angle
		orbit.add_child(boat)
		for side in [-1, 1]:
			var label := "GondolaRearSupport%d_%s" % [index + 1, "Left" if side < 0 else "Right"]
			_mesh(boat, label, post.mesh(), enamel, Vector3(side * 0.59, (ROOF + FLOOR) * 0.5, -0.62))
		var shell := Kit.Sculpt.new()
		_seat(shell, TONES[index])
		_mesh(boat, "OpenSeatCushion", shell.mesh(), enamel, Vector3.UP * CUSHION)
		if index == 0:
			rider = Marker3D.new()
			rider.name = "RiderSeatMarker"
			rider.position = Vector3(0, FLOOR, 0.606)
			boat.add_child(rider)
	return rider


static func fit_lifebelts(world: Node3D, rails: Node3D) -> void:
	var belt := Kit.Sculpt.new()
	for x in [-12.32, -6.82]:
		var center := Vector3(x, 0.78, 7.02)
		for step in 32:
			var a := TAU * step / 32.0
			var b := TAU * (step + 1) / 32.0
			var half := (a + b) * 0.5
			var point := center + Vector3(cos(half), sin(half), 0) * 0.29
			belt.tube(point, 0.093, 0.093, 0.076, PEARL if step % 8 < 3 else CORAL, 8, Basis(Vector3.BACK, half))
	_mesh(rails, "StripedLifebelts", belt.mesh(), world._vertex_color_material("lifebelt-enamel"))


static func _mesh(parent: Node3D, label: String, mesh: Mesh, finish: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = mesh
	item.material_override = finish
	item.position = at
	parent.add_child(item)
	return item


static func _painting(world: Node3D) -> Material:
	const KEY := "tide-dolphins"
	if world.material_cache.has(KEY): return world.material_cache[KEY]
	var enamel := ShaderMaterial.new()
	enamel.shader = PAINT
	enamel.set_shader_parameter("surface_roughness", 0.63)
	var texture := load(ART) as Texture2D if ResourceLoader.exists(ART) else null
	if texture != null and texture.get_size() == Vector2(512, 512):
		enamel.set_shader_parameter("illustration", texture)
		enamel.set_shader_parameter("illustrated", true)
	else:
		enamel.set_shader_parameter("tint", SEA)
	world.material_cache[KEY] = enamel
	return enamel


static func _radial(angle: float, radius: float, height: float) -> Vector3:
	return Vector3(cos(angle) * radius, height, sin(angle) * radius)


static func _deck(s: Kit.Sculpt) -> void:
	# Brass nosing and narrow planks pick out the actual edge of the platform.
	s.tube(Vector3.UP * 0.108, 2.60, 2.58, 0.046, GOLD, SECTORS)
	s.tube(Vector3.UP * 0.14, 2.57, 2.55, 0.035, TEAL, SECTORS)
	for i in SECTORS:
		var a := TAU * i / SECTORS
		var b := TAU * (i + 1) / SECTORS
		var wood: Color = [Color("#bf7850"), Color("#da9158"), Color("#d08950")][i % 3]
		var p := _radial(a, 2.25, FLOOR)
		var q := _radial(b, 2.25, FLOOR)
		s.tri(Vector3.UP * FLOOR, p, q, wood)
		s.quad(p, _radial(a, 2.53, FLOOR), _radial(b, 2.53, FLOOR), q, SEA if i % 2 else TEAL)
		s.quad(_radial(b, 2.53, 0.15), _radial(b, 2.53, FLOOR), _radial(a, 2.53, FLOOR), _radial(a, 2.53, 0.15), NAVY)
		if i % 2: s.ball(_radial((a + b) * 0.5, 2.40, FLOOR), 0.058, PEARL, Color.TRANSPARENT, 6, 2, 0.65, true)
	s.tube(Vector3.UP * 0.24, 0.77, 0.66, 0.12, TEAL, 24)
	s.tube(Vector3.UP * 0.33, 0.63, 0.56, 0.07, GOLD, 24)
	s.tube(Vector3.UP * 2.87, 0.24, 0.44, 0.35, GOLD, 20)
	for y in [0.42, 2.58]:
		s.tube(Vector3.UP * y, 0.37, 0.33, 0.13, CORAL, 20)
		s.tube(Vector3.UP * (y + 0.07), 0.37, 0.36, 0.04, GOLD, 20)
	for i in 8:
		var a := TAU * i / 8.0
		s.tube(_radial(a, 0.2, 1.45), 0.022, 0.022, 1.98, GOLD if i % 2 else PEARL, 5)


static func _seat(s: Kit.Sculpt, tone: Color) -> void:
	# All seat dimensions are relative to the top of the cushion.
	s.frame = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3.ZERO)
	s.tube(Vector3(0, -0.245, 0), 0.49, 0.40, 0.13, TEAL, 20)
	s.tube(Vector3(0, -0.197, 0), 0.49, 0.58, 0.075, GOLD, 20)
	s.tube(Vector3(0, -0.12, 0), 0.57, 0.61, 0.1, tone.darkened(0.15), 20)
	s.ball(Vector3(0, -0.075, 0), 0.55, PEARL, Color.TRANSPARENT, 20, 6, 0.158)
	s.frame = Transform3D.IDENTITY
	for sign_x in [-1, 1]:
		var x: float = sign_x * 0.51
		var along := Basis(Vector3.RIGHT, PI * 0.5)
		s.tube(Vector3(x, 0.08, 0.2), 0.073, 0.064, 0.4, GOLD)
		s.tube(Vector3(x, 0.26, -0.04), 0.087, 0.087, 0.59, tone, 10, along)
		s.ball(Vector3(x, 0.26, 0.25), 0.104, PEARL, Color.TRANSPARENT, 10, 5)
	# Nine fluted rays fan out from the hinge. The back is painted too.
	for index in SAMPLES:
		var a := _flute(index)
		var b := _flute(index + 1)
		var hinge := Vector3(0, -0.155, -0.345)
		var seam := tone.lerp(PEARL, 0.42 if index % 4 in [1, 2] else 0.08)
		s.tri(hinge, a, b, seam)
		var depth := Vector3.FORWARD * 0.088
		s.tri(hinge + depth, b + depth, a + depth, seam.darkened(0.12))
		s.quad(a, a + depth, b + depth, b, GOLD)
		var lower_a := hinge.lerp(a, 0.93)
		var lower_b := hinge.lerp(b, 0.93)
		s.quad(lower_a, a + Vector3.BACK * 0.008, b + Vector3.BACK * 0.008, lower_b, PEARL)
	for i in range(1, LOBES):
		s.ball(_flute(i * 4), 0.033, GOLD, Color.TRANSPARENT, 6, 3)


static func _flute(index: int) -> Vector3:
	var t := float(index) / SAMPLES * 2.0 - 1.0
	var relief := sin(PI * float(index % 4) / 4.0)
	return Vector3(t * 0.71, 0.9 - 0.45 * t * t + 0.08 * relief, -0.405 + t * t * 0.23 + 0.053 * relief)


static func _crown(s: Kit.Sculpt) -> void:
	# The ring, valance, pearls and finial rotate together below the painting.
	s.tube(Vector3.UP * 0.014, RIM, RIM, 0.072, GOLD, SECTORS)
	s.tube(Vector3.DOWN * 0.058, RIM - 0.03, RIM - 0.03, 0.072, TEAL, SECTORS)
	for i in SECTORS:
		var a := TAU * i / SECTORS
		var b := TAU * (i + 1) / SECTORS
		var u := _radial(a, RIM - 0.028, -0.075)
		var v := _radial(b, RIM - 0.028, -0.075)
		var l := u - Vector3.UP * (0.1 + 0.117 * absf(sin(i * PI * 0.5)))
		var r := v - Vector3.UP * (0.1 + 0.117 * absf(sin((i + 1) * PI * 0.5)))
		var cloth := CORAL if (i / 2) % 2 else SEA
		s.quad(r, v, u, l, cloth)
		s.quad(l, u, v, r, cloth.darkened(0.18))
		if i % 2: s.ball(l, 0.062, PEARL, Color.TRANSPARENT, 8, 4)
	var peak := MAST - ROOF
	s.tube(Vector3.UP * peak, 0.22, 0.135, 0.18, GOLD, 20)
	s.ball(Vector3.UP * (peak + 0.17), 0.13, CORAL, Color.TRANSPARENT, 12, 6)
	s.tube(Vector3.UP * (peak + 0.43), 0.021, 0.021, 0.5, GOLD)
	var pin := Vector3.UP * (peak + 0.64)
	var tip := pin + Vector3(0.57, -0.03, 0.065)
	s.sheet(pin, tip, pin - Vector3.UP * 0.225, CORAL)
	s.sheet(pin + Vector3(0.11, -0.035, 0.02), tip * 0.72 + pin * 0.28, pin + Vector3(0.11, -0.15, 0.02), GOLD)


static func _roof_mesh() -> Mesh:
	var drawing := SurfaceTool.new()
	drawing.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in SECTORS:
		for wedge: int in [-1, index, index + 1]:
			var a := TAU * wedge / SECTORS
			var point := Vector3.UP * (MAST - ROOF) if wedge < 0 else _radial(a, RIM, 0.045)
			drawing.set_uv(Vector2(0.5, 0.5) + Vector2(point.x, point.z) * (0.499 / RIM))
			drawing.add_vertex(point)
	drawing.generate_normals()
	return drawing.commit()
