extends "res://game/rides/ride_rig.gd"
## The chair swing on the pier: a painted crown that climbs its mast, tips over
## and throws sixteen chairs out above the water.
const CHAIRS := 16
const CROWN := 2.9
const REST := 5.4
const LIFT := 1.7
const CHAIN := 3.7
const RED := Color("#a8322a")
const NAVY := Color("#1f3d56")

var sheet: Texture2D
var _head: Node3D
var _spin: Node3D
var _arms: Array[Node3D] = []


func _shape() -> void:
	seconds = 24.0
	heart = Vector3(0, 6.2, 0)
	reach = 10.0
	var paint := body()
	var still := Kit.Sculpt.new()
	# Three stepped drums with a bulb line on every edge, then the mast.
	for tier: Array in [[2.5, 0.34, 0.17, NAVY], [2.0, 0.3, 0.49, CREAM], [1.5, 0.34, 0.81, RED]]:
		still.tube(Vector3(0, tier[2], 0), tier[0], tier[0] * 0.97, tier[1], tier[3], 28)
		hoop(still, Vector3(0, tier[2] + tier[1] * 0.5, 0), tier[0] * 0.97, 0.05, WARM.darkened(0.3), 28)
	for side in 10:
		var angle := TAU * side / 10
		var out := Vector3(cos(angle), 0, sin(angle))
		still.box(out * 1.24 + Vector3(0, 1.75, 0), Vector3(0.09, 1.6, 0.5), CREAM if side % 2 else RED, Basis(Vector3.UP, -angle))
	still.tube(Vector3(0, 1.8, 0), 1.18, 0.62, 1.7, NAVY, 20)
	still.tube(Vector3(0, 4.0, 0), 0.46, 0.4, 3.2, CREAM, 16)
	for ring in 6:
		still.tube(Vector3(0, 2.85 + ring * 0.52, 0), 0.5, 0.5, 0.12, RED if ring % 2 else NAVY, 16)
	part("Base", still, paint)
	bulb_ring(self, Vector3(0, 0.38, 0), 2.46, 30, WARM, 0.3)
	bulb_ring(self, Vector3(0, 0.68, 0), 1.98, 24, WARM, 0.3)
	bulb_ring(self, Vector3(0, 1.02, 0), 1.5, 20, WARM, 0.3)
	for side in 10:
		var angle := TAU * side / 10
		bulb_line(self, Vector3(cos(angle), 0, sin(angle)) * 1.5 + Vector3(0, 1.1, 0), Vector3(cos(angle), 0, sin(angle)) * 1.0 + Vector3(0, 2.5, 0), 4, WARM, 0.22)
	_head = pivot("Crown", Vector3(0, REST, 0))
	_spin = pivot("Spin", Vector3.ZERO, _head)
	var crown := Kit.Sculpt.new()
	crown.tube(Vector3(0, -0.5, 0), 0.72, 1.5, 0.8, NAVY, 24)
	crown.tube(Vector3(0, -0.06, 0), 1.5, CROWN + 0.1, 0.14, DARK, 32)
	hoop(crown, Vector3(0, 0.86, 0), CROWN + 0.3, 0.09, RED, 32)
	hoop(crown, Vector3(0, 0.02, 0), CROWN + 0.08, 0.08, WARM.darkened(0.25), 32)
	# The roof: striped canvas over ribs, up to a lantern and a flag pole.
	for rib in 32:
		var a := TAU * rib / 32
		var b := TAU * (rib + 1) / 32
		var tip := Vector3(0, 2.05, 0)
		var low := Vector3(cos(a), 0, sin(a)) * (CROWN + 0.24) + Vector3(0, 0.9, 0)
		var next := Vector3(cos(b), 0, sin(b)) * (CROWN + 0.24) + Vector3(0, 0.9, 0)
		var mid := low.lerp(tip, 0.55) - Vector3(0, 0.12, 0)
		var mid_next := next.lerp(tip, 0.55) - Vector3(0, 0.12, 0)
		var tone := CREAM if (rib / 2) % 2 else RED
		crown.quad(mid_next, mid, low, next, tone)
		crown.tri(tip, mid, mid_next, tone.darkened(0.06))
	crown.tube(Vector3(0, 2.2, 0), 0.3, 0.22, 0.5, NAVY, 12)
	crown.ball(Vector3(0, 2.55, 0), 0.2, WARM)
	crown.tube(Vector3(0, 3.0, 0), 0.035, 0.02, 0.9, STEEL, 6)
	crown.sheet(Vector3(0.02, 3.42, 0), Vector3(0.75, 3.26, 0.05), Vector3(0.02, 3.1, 0), RED)
	part("CrownBody", crown, paint, _spin)
	_boards(_spin)
	bulb_ring(_spin, Vector3(0, 0.96, 0), CROWN + 0.34, 48, WARM, 0.32, 6.0)
	bulb_ring(_spin, Vector3(0, -0.06, 0), CROWN + 0.14, 48, Color("#ff9d5c"), 0.28, 6.0)
	for rib in 8:
		var angle := TAU * rib / 8
		var low := Vector3(cos(angle), 0, sin(angle)) * (CROWN + 0.2) + Vector3(0, 1.0, 0)
		bulb_line(_spin, low, Vector3(0, 2.1, 0), 8, WARM, 0.24)
	bulb(_spin, Vector3(0, 2.55, 0), WARM, 0.0, 1.5)
	var chair := _chair_mesh()
	var steel := body(0.35, 0.4, 0.4, "plates")
	for index in CHAIRS:
		var angle := TAU * index / CHAIRS
		var arm := pivot("Chair%d" % index, Vector3(cos(angle), 0, sin(angle)) * (CROWN - 0.15) + Vector3(0, -0.1, 0), _spin)
		# Local +Z is the way the chair flies; +X points away from the mast.
		arm.rotation.y = -angle
		var hang := pivot("Hang", Vector3.ZERO, arm)
		var made := MeshInstance3D.new()
		made.mesh = chair
		made.material_override = steel
		hang.add_child(made)
		chair(hang, Vector3(0, -CHAIN - 0.62, 0.0), 0.0)
		_arms.append(hang)
		bulb(hang, Vector3(0, -CHAIN + 1.0, -0.42), WARM, float(index) / CHAIRS * 4.0, 0.2)


func _chair_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		# The chains hold the chair by its back: nothing hangs before a face.
		var ring := Vector3(side * 0.34, -CHAIN + 1.0, -0.42)
		strut(s, Vector3(side * 0.12, 0, 0), ring, 0.028, STEEL.darkened(0.2))
		strut(s, ring, Vector3(side * 0.34, -CHAIN + 0.6, -0.3), 0.03, STEEL)
		strut(s, ring, Vector3(side * 0.34, -CHAIN, -0.3), 0.025, STEEL)
		s.box(Vector3(side * 0.34, -CHAIN + 0.25, 0.0), Vector3(0.06, 0.06, 0.5), RED)
	s.box(Vector3(0, -CHAIN, 0.0), Vector3(0.66, 0.07, 0.52), RED)
	s.box(Vector3(0, -CHAIN + 0.36, -0.28), Vector3(0.66, 0.62, 0.06), CREAM)
	s.box(Vector3(0, -CHAIN + 0.36, -0.32), Vector3(0.42, 0.36, 0.03), NAVY)
	strut(s, Vector3(-0.34, -CHAIN + 0.3, 0.25), Vector3(0.34, -CHAIN + 0.3, 0.25), 0.035, STEEL)
	return s.mesh()


## Sixteen painted boards round the crown, two cells of the shared sheet each.
func _boards(parent: Node3D) -> void:
	if sheet == null: return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 16:
		var a := TAU * index / 16
		var b := TAU * (index + 1) / 16
		var cell := index % 8
		var uv := Rect2((cell % 4) * 0.25, (cell / 4) * 0.5, 0.25, 0.5)
		var radius := CROWN + 0.16
		var rows: Array = [
			[Vector3(cos(a), 0, sin(a)) * radius + Vector3(0, 0.82, 0), Vector2(uv.end.x, uv.position.y)],
			[Vector3(cos(b), 0, sin(b)) * radius + Vector3(0, 0.82, 0), uv.position],
			[Vector3(cos(b), 0, sin(b)) * (radius - 0.1) + Vector3(0, 0.05, 0), Vector2(uv.position.x, uv.end.y)],
			[Vector3(cos(a), 0, sin(a)) * (radius - 0.1) + Vector3(0, 0.05, 0), uv.end],
		]
		var out := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
		for corner: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(out)
			tool.set_color(Color.WHITE)
			tool.set_uv(rows[corner][1])
			tool.add_vertex(rows[corner][0])
	var made := MeshInstance3D.new()
	made.name = "PaintedBoards"
	made.mesh = tool.commit()
	made.material_override = board(sheet)
	parent.add_child(made)


func pose(t: float) -> void:
	var run := drive(t, 6.0, 6.0)
	_head.position.y = REST + LIFT * run
	# The crown tips and the tip walks round, so the chairs rise and fall in turn.
	var walk := travel(t, 6.0, 6.0) * 0.55
	_head.rotation = Vector3(sin(walk) * 0.16 * run, 0, cos(walk) * 0.16 * run)
	_spin.rotation.y = -travel(t, 6.0, 6.0) * 1.75
	for index in _arms.size():
		var sway := sin(t * 1.9 + index * 1.7) * 0.05 * run
		_arms[index].rotation = Vector3(-0.1 * run + sway * 0.6, 0, deg_to_rad(49.0) * run + sway)


func flashes() -> Array[float]:
	return [5.2, 9.0, 12.8, 16.4]


func photo_view(at: int, shot: int) -> Array[Vector3]:
	var frame := seats[at].global_transform
	var chest := frame.origin + frame.basis.y.normalized() * 1.05
	# From outside the circle, so the crown and the other chairs fill the back.
	var out := (frame.basis.z.normalized() * (0.9 if shot % 2 == 0 else 0.45) + frame.basis.x.normalized()).normalized()
	return [chest + out * 3.3 + Vector3(0, -0.35, 0), chest]
