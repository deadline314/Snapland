extends "res://game/rides/ride_rig.gd"
## The circus roundabout. Its middle is a ring of mirrors, and the mirrors show
## one more rider than there is.
const RADIUS := 3.7
const ROOF := 4.0
const RED := Color("#8d2229")
const COAL := Color("#26201f")
const IVORY := Color("#ded3bd")
const GILT := Color("#b88a3d")
const COLD := Color("#dfe9ff")

var sheet: Texture2D
var _spin: Node3D
var _horses: Array[Node3D] = []


func _shape() -> void:
	seconds = 24.0
	heart = Vector3(0, 3.3, 0)
	reach = 7.0
	glow = Color("#ffe2b8")
	var paint := body(0.35, 0.12, 0.6)
	var still := Kit.Sculpt.new()
	still.tube(Vector3(0, 0.11, 0), 4.3, 4.2, 0.22, COAL.lightened(0.08), 40)
	part("Kerb", still, paint)
	bulb_ring(self, Vector3(0, 0.26, 0), 4.22, 44, COLD, 0.22, 4.0)
	_spin = pivot("Spin")
	var deck := Kit.Sculpt.new()
	var roof := Kit.Sculpt.new()
	for slice in 40:
		var a := TAU * slice / 40
		var b := TAU * (slice + 1) / 40
		var p := func(angle: float, r: float, h: float) -> Vector3: return Vector3(cos(angle) * r, h, sin(angle) * r)
		deck.quad(p.call(a, 4.05, 0.32), p.call(b, 4.05, 0.32), p.call(b, 1.2, 0.32), p.call(a, 1.2, 0.32), Color("#6b4a34") if slice % 2 else Color("#7a5740"))
		deck.quad(p.call(b, 4.05, 0.32), p.call(a, 4.05, 0.32), p.call(a, 4.05, 0.2), p.call(b, 4.05, 0.2), GILT)
		# Canvas roof, scalloped hem, and the round moulding under it.
		var tone := RED if (slice / 2) % 2 else IVORY.darkened(0.12)
		roof.quad(p.call(b, 2.2, ROOF + 1.05), p.call(a, 2.2, ROOF + 1.05), p.call(a, 4.55, ROOF + 0.28), p.call(b, 4.55, ROOF + 0.28), tone)
		roof.tri(Vector3(0, ROOF + 1.95, 0), p.call(a, 2.2, ROOF + 1.05), p.call(b, 2.2, ROOF + 1.05), tone.darkened(0.08))
		var dip := 0.22 if slice % 2 else 0.12
		roof.quad(p.call(b, 4.56, ROOF + 0.28), p.call(a, 4.56, ROOF + 0.28), p.call(a, 4.56, ROOF - 0.34), p.call(b, 4.56, ROOF - 0.34), RED.darkened(0.2))
		roof.tri(p.call(b, 4.57, ROOF - 0.34), p.call(a, 4.57, ROOF - 0.34), p.call((a + b) * 0.5, 4.57, ROOF - 0.34 - dip), GILT)
		roof.quad(p.call(b, 4.5, ROOF - 0.3), p.call(a, 4.5, ROOF - 0.3), p.call(a, 1.3, ROOF - 0.12), p.call(b, 1.3, ROOF - 0.12), COAL.lightened(0.05))
	hoop(roof, Vector3(0, ROOF + 0.3, 0), 4.6, 0.09, GILT, 40)
	hoop(roof, Vector3(0, ROOF - 0.32, 0), 4.58, 0.07, GILT, 40)
	roof.tube(Vector3(0, ROOF + 2.0, 0), 0.34, 0.2, 0.4, GILT, 12)
	roof.ball(Vector3(0, ROOF + 2.4, 0), 0.24, COLD)
	# The mirror drum: gilt posts between tall panes.
	for pane in 12:
		var a := TAU * pane / 12
		var post := Vector3(cos(a), 0, sin(a)) * 1.2
		deck.tube(post + Vector3(0, 2.1, 0), 0.07, 0.07, 3.6, GILT, 6)
	hoop(deck, Vector3(0, 0.55, 0), 1.22, 0.1, GILT, 24)
	hoop(deck, Vector3(0, 3.7, 0), 1.22, 0.12, GILT, 24)
	part("Deck", deck, paint, _spin)
	lids.append(part("Roof", roof, paint, _spin))
	_mirrors()
	_boards()
	bulb_ring(_spin, Vector3(0, ROOF + 0.32, 0), 4.68, 60, Color("#ffe6be"), 0.3, 6.0)
	bulb_ring(_spin, Vector3(0, ROOF - 0.32, 0), 4.66, 60, Color("#ffd28a"), 0.22, 6.0)
	bulb_ring(_spin, Vector3(0, 3.72, 0), 1.3, 24, COLD, 0.24, 3.0)
	for rib in 10:
		var angle := TAU * rib / 10
		bulb_line(_spin, Vector3(cos(angle), 0, sin(angle)) * 4.5 + Vector3(0, ROOF + 0.34, 0), Vector3(cos(angle), 0, sin(angle)) * 0.4 + Vector3(0, ROOF + 1.9, 0), 9, Color("#ffe6be"), 0.2)
	bulb(_spin, Vector3(0, ROOF + 2.4, 0), COLD, 0.0, 1.3)
	var coats := [IVORY, COAL.lightened(0.12), Color("#7d4a35"), Color("#8d8f94")]
	for index in 14:
		var inner := index % 2 == 1
		var angle := TAU * index / 14
		var spot := pivot("Horse%d" % index, Vector3(cos(angle), 0, sin(angle)) * (2.35 if inner else 3.45) + Vector3(0, 1.02, 0), _spin)
		spot.rotation.y = -angle
		part("Body", _horse(coats[index % coats.size()], RED if index % 3 else Color("#274a5c")), paint, spot)
		seat(spot, Vector3(0, -0.24, -0.02), 0.0)
		_horses.append(spot)


func _horse(coat: Color, tack: Color) -> Kit.Sculpt:
	var s := Kit.Sculpt.new()
	var mane := coat.darkened(0.45)
	# Before the saddle, where the hands go, and not through the rider's face.
	s.tube(Vector3(0, 1.0, 0.27), 0.035, 0.035, 4.6, GILT, 8)
	for section: Array in [[-0.42, 0.2, 0.23], [-0.2, 0.25, 0.25], [0.05, 0.24, 0.24], [0.3, 0.23, 0.24]]:
		s.ball(Vector3(0, 0.0, section[0]), section[2], coat, Color.TRANSPARENT, 10, 6, 1.0)
	s.tube(Vector3(0, 0, -0.05), 0.23, 0.23, 0.6, coat, 10, Basis(Vector3.RIGHT, PI * 0.5))
	pipe(s, Vector3(0, 0.08, 0.36), Vector3(0, 0.52, 0.62), 0.13, coat)
	pipe(s, Vector3(0, 0.55, 0.58), Vector3(0, 0.4, 0.92), 0.095, coat)
	s.ball(Vector3(0, 0.55, 0.62), 0.13, coat, Color.TRANSPARENT, 8, 5)
	s.box(Vector3(0, 0.38, 0.95), Vector3(0.13, 0.12, 0.12), mane)
	for ear: float in [-0.06, 0.06]: s.tube(Vector3(ear, 0.72, 0.57), 0.035, 0.005, 0.16, coat, 5)
	for tuft in 6: s.box(Vector3(0, 0.24 + tuft * 0.085, 0.3 + tuft * 0.045), Vector3(0.06, 0.15, 0.13), mane, Basis(Vector3.RIGHT, -0.5))
	pipe(s, Vector3(0, 0.12, -0.58), Vector3(0, -0.3, -0.82), 0.07, mane, 6)
	for leg: Array in [[0.12, 0.34, 0.24, 0.5], [-0.12, 0.34, 0.5, 0.28], [0.13, -0.42, -0.66, -0.52], [-0.13, -0.42, -0.4, -0.7]]:
		var knee := Vector3(leg[0], -0.38, leg[2])
		pipe(s, Vector3(leg[0], -0.1, leg[1]), knee, 0.075, coat, 6)
		pipe(s, knee, Vector3(leg[0], -0.7, leg[3]), 0.05, coat.darkened(0.1), 6)
		s.box(Vector3(leg[0], -0.74, leg[3]), Vector3(0.11, 0.1, 0.13), mane)
	s.box(Vector3(0, 0.22, -0.06), Vector3(0.42, 0.07, 0.44), tack)
	s.box(Vector3(0, 0.33, -0.27), Vector3(0.34, 0.2, 0.06), tack.darkened(0.15))
	for side: float in [-1.0, 1.0]:
		s.box(Vector3(side * 0.24, 0.02, -0.04), Vector3(0.03, 0.42, 0.34), tack)
		s.ball(Vector3(side * 0.1, 0.2, 0.5), 0.045, GILT, Color.TRANSPARENT, 6, 4)
	return s


func _mirrors() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pane in 12:
		var a := TAU * (pane + 0.04) / 12
		var b := TAU * (pane + 0.96) / 12
		var low := 0.62
		var high := 3.62
		var p := func(angle: float, h: float) -> Vector3: return Vector3(cos(angle) * 1.18, h, sin(angle) * 1.18)
		var out := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
		var ring := [p.call(b, high), p.call(a, high), p.call(a, low), p.call(b, low)]
		var marks := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(out)
			tool.set_uv(marks[corner])
			tool.add_vertex(ring[corner])
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#8fa4b4")
	glass.metallic = 0.85
	glass.roughness = 0.12
	glass.emission_enabled = true
	glass.emission = Color("#35424f")
	var made := MeshInstance3D.new()
	made.name = "MirrorDrum"
	made.mesh = tool.commit()
	made.material_override = glass
	_spin.add_child(made)


func _boards() -> void:
	if sheet == null: return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 16:
		var a := TAU * index / 16
		var b := TAU * (index + 1) / 16
		var cell := index % 8
		var uv := Rect2((cell % 4) * 0.25, (cell / 4) * 0.5, 0.25, 0.5)
		var ring := [Vector3(cos(a), 0, sin(a)) * 4.6 + Vector3(0, ROOF + 0.24, 0), Vector3(cos(b), 0, sin(b)) * 4.6 + Vector3(0, ROOF + 0.24, 0), Vector3(cos(b), 0, sin(b)) * 4.6 + Vector3(0, ROOF - 0.28, 0), Vector3(cos(a), 0, sin(a)) * 4.6 + Vector3(0, ROOF - 0.28, 0)]
		var marks := [Vector2(uv.end.x, uv.position.y + 0.08), uv.position + Vector2(0, 0.08), Vector2(uv.position.x, uv.end.y - 0.08), uv.end - Vector2(0, 0.08)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5)))
			tool.set_color(Color.WHITE)
			tool.set_uv(marks[corner])
			tool.add_vertex(ring[corner])
	var made := MeshInstance3D.new()
	made.name = "PaintedBoards"
	made.mesh = tool.commit()
	made.material_override = board(sheet)
	_spin.add_child(made)
	lids.append(made)


func pose(t: float) -> void:
	var gone := travel(t)
	_spin.rotation.y = -gone * 0.72
	for index in _horses.size():
		_horses[index].position.y = 1.02 + 0.36 * sin(gone * 2.1 + index * 2.2) * drive(t)


## The second one when the rider's horse comes round to the front.
func flashes() -> Array[float]:
	return [5.76, 12.6, 14.4, 18.24]


## Three-quarter from outside the ring, past the horse's head and its pole.
func photo_view(at: int, shot: int) -> Array[Vector3]:
	var frame := seats[at].global_transform
	var chest := frame.origin + Vector3(0, 1.05, 0)
	var out := Vector3(chest.x - global_position.x, 0, chest.z - global_position.z).normalized()
	return [chest + (frame.basis.z.normalized() * (1.0 if shot % 2 == 0 else 0.55) + out * 0.8).normalized() * 3.0 + Vector3(0, 0.3, 0), chest]
