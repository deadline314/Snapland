extends RefCounted
## The plaza fountain's water: a plume over the top bowl, eight jets falling in
## arcs into the basin and a ring of splashes where they land. All of it is one
## small mesh in one shader; coming close makes the jets jump higher.

const JETS := preload("res://game/world/fountain_jets.gdshader")
const PropTouch := preload("res://game/world/prop_touch.gd")
const TOP := 2.0
const POOL := 0.9
const LIP := 1.42
const LANDS := 2.02
const STEPS := 9


static func build(world: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 8:
		var angle := (index + 0.5) * TAU / 8.0
		_sheet(tool, angle, 0.24, func(share: float) -> Vector2:
			return Vector2(lerpf(LIP, LANDS, share), lerpf(TOP + 0.02, POOL, share * share)), 0.0, float(index) / 8.0)
	# The plume: jets from the middle that open like a flower.
	for index in 6:
		var angle := index * TAU / 6.0
		_sheet(tool, angle, 0.15, func(share: float) -> Vector2:
			return Vector2(share * 0.95, TOP + 0.08 + sin(share * PI) * 0.62 - share * 0.06), 1.0, float(index) / 6.0 + 0.3)
	# Foam where the jets land.
	for index in 8:
		var angle := (index + 0.5) * TAU / 8.0
		var at := Vector3(cos(angle) * LANDS, POOL + 0.02, sin(angle) * LANDS)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_normal(Vector3.UP)
			tool.set_color(Color(2.0 / 3.0, float(index) / 8.0, 0.0))
			tool.set_uv(corner)
			tool.add_vertex(at + Vector3(corner.x - 0.5, 0, corner.y - 0.5) * 0.85)
	var paint := ShaderMaterial.new()
	paint.shader = JETS
	world.component_motion.register_shader(paint)
	var drawn: MeshInstance3D = world._mesh(tool.commit(), Vector3.ZERO, paint, false)
	drawn.name = "FountainJets"
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in 6:
		var angle := index * TAU / 6.0
		PropTouch.add(world, "rocks", Vector3(cos(angle), 0, sin(angle)) * 2.7 + Vector3(0, 0.2, 0), 1.3, 0.8)


## A ribbon of water along a curve given as [distance from the middle, height].
## Two crossed blades, so it has body from every side of the basin.
static func _sheet(tool: SurfaceTool, angle: float, wide: float, curve: Callable, kind: float, seed_value: float) -> void:
	var out := Vector3(cos(angle), 0, sin(angle))
	for across: Vector3 in [Vector3(-out.z, 0, out.x), Vector3(-out.z, 0, out.x) * 0.45 + Vector3.UP * 0.6]:
		for step in STEPS:
			var from: Vector2 = curve.call(float(step) / STEPS)
			var to: Vector2 = curve.call(float(step + 1) / STEPS)
			var row: Array[Vector3] = [out * from.x + Vector3(0, from.y, 0), out * to.x + Vector3(0, to.y, 0)]
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				tool.set_normal(Vector3.UP)
				tool.set_color(Color(kind / 3.0, seed_value, 0.0))
				tool.set_uv(Vector2(corner.x, (step + corner.y) / STEPS))
				tool.add_vertex(row[int(corner.y)] + across * (corner.x - 0.5) * wide)
