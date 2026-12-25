extends "res://game/rides/ride_rig.gd"
## Six syrup drums cut in half, riding a mixing vat that still turns.
const CUPS := 6
const TOXIC := Color("#ff4fa3")
const IVORY := Color("#cfc7b8")
const LEAD := Color("#59595f")

var _table: Node3D
var _cups: Array[Node3D] = []


func _shape() -> void:
	seconds = 21.0
	heart = Vector3(0, 0.4, 0)
	reach = 7.5
	glow = TOXIC
	var steel := body(0.35, 0.35, 0.75, "plates")
	var still := Kit.Sculpt.new()
	still.tube(Vector3(0, 0.12, 0), 4.5, 4.5, 0.24, LEAD.darkened(0.3), 40)
	hoop(still, Vector3(0, 0.3, 0), 4.45, 0.13, IVORY, 40)
	# The paddle motor and its gantry: the vat's own machinery, over the riders.
	for side: float in [-1.0, 1.0]:
		truss(still, Vector3(side * 5.0, 0.0, -1.2), Vector3(side * 5.0, 4.9, -1.2), 0.42, LEAD.lightened(0.1))
		still.box(Vector3(side * 5.0, 0.12, -1.2), Vector3(0.9, 0.24, 0.9), Color("#8b8a80"))
	truss(still, Vector3(-5.2, 4.9, -1.2), Vector3(5.2, 4.9, -1.2), 0.46, LEAD.lightened(0.1))
	still.tube(Vector3(0, 4.45, -1.2), 0.75, 0.62, 0.9, IVORY, 16)
	still.tube(Vector3(0, 5.35, -1.2), 0.5, 0.42, 0.5, TOXIC.darkened(0.35), 14)
	pipe(still, Vector3(5.0, 4.9, -1.2), Vector3(5.0, 6.2, -1.2), 0.2, IVORY)
	pipe(still, Vector3(5.0, 6.1, -1.2), Vector3(2.2, 6.1, -1.2), 0.2, IVORY)
	pipe(still, Vector3(2.2, 6.1, -1.2), Vector3(2.2, 5.2, -1.2), 0.2, IVORY)
	part("Vat", still, steel)
	bulb_ring(self, Vector3(0, 0.44, 0), 4.5, 60, TOXIC, 0.3, 5.0)
	bulb_line(self, Vector3(-5.0, 4.62, -0.95), Vector3(5.0, 4.62, -0.95), 34, TOXIC, 0.3, 4.0)
	for side: float in [-1.0, 1.0]: bulb_line(self, Vector3(side * 5.0, 0.4, -0.94), Vector3(side * 5.0, 4.6, -0.94), 14, WARM, 0.26, 2.0)
	_table = pivot("Table", Vector3(0, 0.26, 0))
	var floor_plate := Kit.Sculpt.new()
	for slice in 24:
		var a := TAU * slice / 24
		var b := TAU * (slice + 1) / 24
		var tone := IVORY.darkened(0.25) if slice % 4 < 2 else TOXIC.darkened(0.45)
		floor_plate.tri(Vector3(0, 0.03, 0), Vector3(cos(a), 0.0, sin(a)) * 4.25 + Vector3(0, 0.03, 0), Vector3(cos(b), 0.0, sin(b)) * 4.25 + Vector3(0, 0.03, 0), tone)
	floor_plate.tube(Vector3(0, 1.0, 0), 0.62, 0.34, 2.0, IVORY, 14)
	floor_plate.tube(Vector3(0, 2.3, 0), 0.2, 0.2, 3.6, STEEL, 10)
	for blade in 4:
		var angle := TAU * blade / 4 + 0.4
		floor_plate.box(Vector3(cos(angle), 0, sin(angle)) * 0.75 + Vector3(0, 2.6, 0), Vector3(1.3, 0.55, 0.06), TOXIC.darkened(0.3), Basis(Vector3.UP, -angle) * Basis(Vector3.RIGHT, 0.5))
	part("Floor", floor_plate, steel, _table)
	bulb_ring(_table, Vector3(0, 2.0, 0), 0.42, 10, TOXIC, 0.3)
	var cup := _cup_mesh()
	var enamel := body(0.22, 0.05, 0.6)
	for index in CUPS:
		var angle := TAU * index / CUPS
		var stand := pivot("Cup%d" % index, Vector3(cos(angle), 0, sin(angle)) * 2.75 + Vector3(0, 0.05, 0), _table)
		var made := MeshInstance3D.new()
		made.mesh = cup
		made.material_override = enamel
		stand.add_child(made)
		bulb_ring(stand, Vector3(0, 1.02, 0), 1.06, 14, TOXIC if index % 2 else WARM, 0.22, 2.0)
		seat(stand, Vector3(0, 0.12, -0.42), 0.0)
		seat(stand, Vector3(0, 0.12, 0.45), PI)
		_cups.append(stand)


func _cup_mesh() -> ArrayMesh:
	var s := Kit.Sculpt.new()
	const SIDES := 20
	var rows := [[0.62, 0.02, LEAD], [0.86, 0.12, IVORY], [0.98, 0.5, IVORY], [1.0, 0.72, TOXIC.darkened(0.1)], [1.04, 0.98, IVORY]]
	for level in rows.size() - 1:
		for side in SIDES:
			var a := TAU * side / SIDES
			var b := TAU * (side + 1) / SIDES
			# A door on one side, so the riders are not walled in.
			if level > 1 and side in [4, 5]: continue
			var p := func(angle: float, row: Array, inset: float) -> Vector3: return Vector3(cos(angle) * (row[0] - inset), row[1], sin(angle) * (row[0] - inset))
			var low: Array = rows[level]
			var high: Array = rows[level + 1]
			s.quad(p.call(b, high, 0.0), p.call(a, high, 0.0), p.call(a, low, 0.0), p.call(b, low, 0.0), high[2])
			s.quad(p.call(a, high, 0.07), p.call(b, high, 0.07), p.call(b, low, 0.07), p.call(a, low, 0.07), LEAD.darkened(0.2))
	hoop(s, Vector3(0, 0.99, 0), 1.02, 0.055, WARM.darkened(0.3), SIDES)
	s.tube(Vector3(0, 0.1, 0), 0.85, 0.85, 0.06, LEAD.darkened(0.3), SIDES)
	s.tube(Vector3(0, 0.45, 0), 0.07, 0.07, 0.75, STEEL, 8)
	s.tube(Vector3(0, 0.84, 0), 0.3, 0.3, 0.07, TOXIC, 16)
	s.box(Vector3(0, 0.45, -0.62), Vector3(1.0, 0.1, 0.36), TOXIC.darkened(0.35))
	s.box(Vector3(0, 0.45, 0.62), Vector3(1.0, 0.1, 0.36), TOXIC.darkened(0.35))
	# The handle that makes it read as a cup from far away.
	hoop(s, Vector3(1.18, 0.55, 0), 0.27, 0.07, IVORY, 12, Basis(Vector3.RIGHT, PI * 0.5))
	return s.mesh()


func pose(t: float) -> void:
	var gone := travel(t)
	_table.rotation.y = -gone * 0.95
	for index in _cups.size():
		var way := 1.0 if index % 2 else -1.0
		_cups[index].rotation.y = way * gone * (2.3 + 0.35 * index) + sin(t * 0.7 + index) * 0.5 * drive(t)


## The second one when the rider's cup comes round to the front.
func flashes() -> Array[float]:
	return [5.04, 9.75, 12.6, 15.96]


func photo_view(at: int, _shot: int) -> Array[Vector3]:
	var frame := seats[at].global_transform
	var chest := frame.origin + Vector3(0, 1.1, 0)
	return [chest + frame.basis.z.normalized() * 2.9 + Vector3(0, 0.55, 0), chest]
