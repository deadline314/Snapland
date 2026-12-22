extends Node3D
## What a district's rule looks like. Builds one body per entry of the rule's
## `props` when a fight is bound, then only moves and tints them.

const SHEET := preload("res://game/combat/stage/rule_sheet.gdshader")
const TONES := {"spot": "#ffe2ae", "puddle": "#ff5f9a", "belt": "#ffc23a", "flower": "#54ffd2", "wind": "#ffe9d0"}
const KINDS := {"spot": 0, "puddle": 1, "belt": 2, "flower": 3, "beam": 4, "wind": 5}
const SYRUP := Color(0.6, 0.09, 0.27)
const SPLASH := Color("#ff6aa2")
const PRESS_UP := 4.4

var model: Object
var arena: Object
var bits: Object
var _bodies: Array[Dictionary] = []
var _rule := ""


func bind(simulation: Object, arena_set: Object, particles: Object) -> void:
	model = simulation
	arena = arena_set
	bits = particles
	# A rematch on the same set keeps its props.
	if _rule == model.rule.id and _bodies.size() == model.rule.props.size(): return
	for body in _bodies:
		for part: Node3D in body.values(): part.queue_free()
	_bodies.clear()
	_rule = model.rule.id
	for prop: Dictionary in model.rule.props: _bodies.append(_build(prop))


func _build(prop: Dictionary) -> Dictionary:
	var kind := str(prop.kind)
	var body := {}
	match kind:
		"spot":
			body["floor"] = _flat(kind, 1)
			body["beam"] = _upright("beam", Vector2(3.4, 9.0), TONES.spot, 9)
		"puddle", "belt": body["floor"] = _flat(kind, 1)
		"wind": body["air"] = _upright("wind", Vector2(24.0, 7.0), TONES.wind, 11)
		"vat": body["solid"] = _vat()
		"press": body["solid"] = _press()
		"flower":
			body["floor"] = _flat(kind, 1)
			body["stem"] = _stem()
			body["solid"] = _bud()
	for part: Node3D in body.values():
		if part.get_parent() == null: add_child(part)
	return body


func _skin(kind: String, tone: String, priority: int) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = SHEET
	skin.render_priority = priority
	skin.set_shader_parameter("kind", int(KINDS[kind]))
	skin.set_shader_parameter("tone", Color(tone))
	return skin


func _flat(kind: String, priority: int) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	return _part(plane, _skin(kind, str(TONES[kind]), priority))


func _upright(kind: String, size: Vector2, tone: String, priority: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.center_offset = Vector3(0, size.y * 0.5, 0)
	var skin := _skin(kind, tone, priority)
	skin.set_shader_parameter("metres", size)
	return _part(quad, skin)


func _part(mesh: Mesh, skin: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = skin
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


## A riveted steel tub, brim full.
func _vat() -> MeshInstance3D:
	return arena.solid(func(set_piece: Object) -> void:
		set_piece.drum(Vector3(0, 0.08, 0), 0.62, 0.16, Color(0.2, 0.2, 0.2))
		set_piece.drum(Vector3(0, 0.72, 0), 0.54, 1.2, Color(0.62, 0.6, 0.6))
		for y: float in [0.3, 0.78, 1.26]: set_piece.drum(Vector3(0, y, 0), 0.6, 0.1, Color(0.42, 0.26, 0.2))
		set_piece.drum(Vector3(0, 1.33, 0), 0.47, 0.06, SYRUP, true)
		set_piece.box(Vector3(0, 0.8, 0.55), Vector3(0.34, 0.24, 0.04), Color(0.75, 0.56, 0.1)))


## Head, striped skirt and rod; the origin is the face that hits the floor.
func _press() -> MeshInstance3D:
	return arena.solid(func(set_piece: Object) -> void:
		set_piece.box(Vector3(0, 0.42, 0), Vector3(1.9, 0.84, 1.5), Color(0.5, 0.52, 0.52))
		for index in range(8): set_piece.box(Vector3(-0.84 + index * 0.24, 0.12, 0.02), Vector3(0.23, 0.24, 1.5), Color(0.85, 0.62, 0.1) if index % 2 == 0 else Color(0.08, 0.08, 0.08))
		set_piece.box(Vector3(0, 0.95, 0), Vector3(1.3, 0.24, 1.1), Color(0.3, 0.2, 0.16))
		set_piece.drum(Vector3(0, 3.6, 0), 0.24, 5.2, Color(0.7, 0.72, 0.72))
		for x: float in [-0.62, 0.62]: set_piece.drum(Vector3(x, 3.6, 0), 0.09, 5.2, Color(0.36, 0.38, 0.4)))


## Stem and two leaves; the bud sits on top and opens on its own.
func _stem() -> MeshInstance3D:
	return arena.solid(func(set_piece: Object) -> void:
		set_piece.drum(Vector3(0, 0.05, 0), 0.36, 0.1, Color(0.05, 0.09, 0.07))
		set_piece.drum(Vector3(0, 0.62, 0), 0.08, 1.2, Color(0.08, 0.24, 0.17))
		for side: float in [-1.0, 1.0]:
			set_piece.blade(Vector3(0, 0.3, 0.02), Vector3(side * 0.95, 0.72, 0.16), 0.34, Color(0.07, 0.3, 0.2)))


## Eight petals around a lit heart, drawn closed: `_show` spreads them.
func _bud() -> MeshInstance3D:
	return arena.solid(func(set_piece: Object) -> void:
		for index in range(8):
			var angle := TAU * index / 8.0 + 0.2
			var out := Vector3(cos(angle), 0, sin(angle))
			set_piece.blade(out * 0.1, out * 0.5 + Vector3(0, 0.72 if index % 2 == 0 else 0.6, 0), 0.42, Color(0.1, 0.42, 0.34) if index % 2 == 0 else Color(0.06, 0.3, 0.27))
		set_piece.drum(Vector3(0, 0.2, 0), 0.15, 0.36, Color(0.5, 1.0, 0.85), true))


func present(_alpha: float, delta: float, clock: float) -> void:
	if model == null: return
	for index in range(mini(_bodies.size(), model.rule.props.size())): _show(_bodies[index], model.rule.props[index], delta, clock)


func _show(body: Dictionary, prop: Dictionary, delta: float, clock: float) -> void:
	var at: Vector3 = prop.pos
	var state := float(prop.state)
	if body.has("floor"):
		var flat: MeshInstance3D = body.floor
		var span := Vector2(float(prop.radius) * 2.0, float(prop.radius) * 2.0)
		if prop.kind == "belt": span.x = 19.0
		flat.position = Vector3(at.x, 0.012 if prop.kind in ["belt", "puddle"] else 0.016, at.z)
		flat.scale = Vector3(span.x, 1.0, span.y)
		_tint(flat, span, state, float(prop.hot), clock)
	match str(prop.kind):
		"spot":
			var beam: MeshInstance3D = body.beam
			beam.position = at
			_tint(beam, Vector2(3.4, 9.0), state, float(prop.hot), clock)
		"wind": _place_wind(body.air, state, clock)
		"vat":
			var tub: MeshInstance3D = body.solid
			var way := 1.0 if at.x < 0.0 else -1.0
			var lean := lerpf(tub.rotation.z, -way * (1.0 - state) * 1.45, 1.0 - exp(-delta * 9.0))
			tub.rotation.z = lean
			tub.position = at + Vector3(0, absf(sin(lean)) * 0.5, 0)
		"press":
			# Hangs, shivers while the mark fills, falls in three frames, climbs back.
			var fall := 1.0 if state > 0.86 else state / 0.86
			var shiver := sin(clock * 70.0) * 0.03 * float(prop.hot)
			body.solid.position = Vector3(at.x + shiver, lerpf(PRESS_UP - 0.7 * float(prop.hot), 0.0, fall * fall), at.z - 0.1)
		"flower":
			var bloom: MeshInstance3D = body.solid
			var breath := sin(clock * 1.7 + at.x) * 0.02
			body.stem.position = Vector3(at.x, 0, at.z)
			bloom.position = Vector3(at.x, 1.16, at.z)
			var open := state * state * (3.0 - 2.0 * state)
			bloom.scale = Vector3(0.55 + 1.15 * open - breath, 1.15 - 0.55 * open + breath, 0.55 + 1.15 * open - breath)


func _place_wind(air: MeshInstance3D, state: float, clock: float) -> void:
	air.position = Vector3(0, 0, -0.6)
	_tint(air, Vector2(24.0, 7.0), state, 0.0, clock)


func _tint(part: MeshInstance3D, span: Vector2, state: float, hot: float, clock: float) -> void:
	part.visible = absf(state) > 0.01 or hot > 0.01
	var skin := part.material_override as ShaderMaterial
	skin.set_shader_parameter("metres", span)
	skin.set_shader_parameter("state", state)
	skin.set_shader_parameter("hot", hot)
	skin.set_shader_parameter("clock", clock)


func take(event: Dictionary) -> void:
	var at: Vector3 = event.at
	match str(event.kind):
		"vat":
			var way := float(event.dir)
			bits.sparks(at + Vector3(0, 1.0, 0), way, 20, SPLASH, 8.0)
			bits.dust(at + Vector3(way, 0, 0.6), 7, 1.6, Color(SPLASH, 0.5))
		"bloom":
			bits.star(at + Vector3(0, 1.3, 0), Color("#8fffe4"), 2.8, 0.3)
			bits.papers(at + Vector3(0, 1.2, 0), 10, Color("#7dffd9"))
		"gust":
			for index in range(9): bits.papers(Vector3(-float(event.dir) * (3.0 + index), 1.2, 0), 1, Color("#cbd3d6"))


## 1 = the arena's normal light, 0 = dark.
func house_light() -> float:
	return model.rule.house_level() if model != null else 1.0
