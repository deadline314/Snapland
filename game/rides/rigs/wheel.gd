extends "res://game/rides/ride_rig.gd"
## The big wheel on the east breakwater, twelve enamel cabins round a double
## rim. Built the year the old one in the clouds was written off.
const RADIUS := 6.4
const HUB := 9.9
const CABINS := 12
## Where the riders' feet are under the pivot, and the rim of the tub from there.
const SEAT := -2.42
const BAR := Vector3(0, 0.62, 0.7)
const NAVY := Color("#27405a")
const SKY := Color("#8fd4ff")
const PAINTS := [Color("#c2402f"), Color("#e0a637"), Color("#3f8f8a"), Color("#d8cdb6")]

var _wheel: Node3D
var _cabins: Array[Node3D] = []


func _shape() -> void:
	seconds = 26.0
	heart = Vector3(0, HUB, 0)
	reach = 11.0
	glow = SKY
	var paint := body(0.4, 0.25, 0.55, "plates")
	var still := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		for foot: float in [-1.0, 1.0]:
			truss(still, Vector3(foot * 3.6, 0.1, side * 1.75), Vector3(foot * 0.2, HUB, side * 1.25), 0.4, CREAM, 0.085)
			still.box(Vector3(foot * 3.6, 0.15, side * 1.75), Vector3(1.0, 0.3, 1.0), Color("#8b8a80"))
		strut(still, Vector3(-2.2, 3.2, side * 1.58), Vector3(2.2, 3.2, side * 1.58), 0.13, CREAM.darkened(0.15))
		still.tube(Vector3(0, HUB, side * 1.35), 0.62, 0.62, 0.3, NAVY, 18, Basis(Vector3.RIGHT, PI * 0.5))
	still.tube(Vector3(0, HUB, 0), 0.22, 0.22, 3.0, STEEL, 12, Basis(Vector3.RIGHT, PI * 0.5))
	still.box(Vector3(0, 0.28, 0), Vector3(5.2, 0.56, 2.4), NAVY)
	still.box(Vector3(0, 0.58, 0), Vector3(5.3, 0.08, 2.5), CREAM.darkened(0.2))
	for step in 3: still.box(Vector3(0, 0.1 + step * 0.17, 1.95 - step * 0.26), Vector3(2.2, 0.2 + step * 0.02, 0.3), STEEL)
	part("Legs", still, paint)
	for side: float in [-1.0, 1.0]:
		for foot: float in [-1.0, 1.0]:
			bulb_line(self, Vector3(foot * 3.6, 0.5, side * 2.0), Vector3(foot * 0.25, HUB, side * 1.5), 20, WARM, 0.28, 2.0)
	bulb_line(self, Vector3(-2.6, 0.5, 1.3), Vector3(2.6, 0.5, 1.3), 14, WARM, 0.26)
	_wheel = pivot("Wheel", Vector3(0, HUB, 0))
	# The half nearest the visitors is its own part: a picture taken from the air
	# in front of a cabin leaves it out, or every face would sit behind a spoke.
	var rim := Kit.Sculpt.new()
	var near := Kit.Sculpt.new()
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	for side: float in [-0.75, 0.75]:
		var half := near if side > 0.0 else rim
		hoop(half, Vector3(0, 0, side), RADIUS, 0.09, CREAM, 48, flat)
		hoop(half, Vector3(0, 0, side), RADIUS * 0.84, 0.06, NAVY.lightened(0.15), 48, flat)
		hoop(half, Vector3(0, 0, side), RADIUS * 0.3, 0.06, NAVY.lightened(0.15), 24, flat)
	for index in 24:
		var a := TAU * index / 24
		var b := TAU * (index + 1) / 24
		var out := Vector3(cos(a), sin(a), 0)
		var next := Vector3(cos(b), sin(b), 0)
		for side: float in [-0.75, 0.75]:
			strut(near if side > 0.0 else rim, (out if index % 2 == 0 else next) * RADIUS * 0.84 + Vector3(0, 0, side), (next if index % 2 == 0 else out) * RADIUS + Vector3(0, 0, side), 0.05, CREAM.darkened(0.2))
		if index % 2 == 0:
			strut(rim, out * RADIUS - Vector3(0, 0, 0.8), out * RADIUS + Vector3(0, 0, 0.8), 0.13, STEEL)
			for side: float in [-1.0, 1.0]: pipe(near if side > 0.0 else rim, Vector3(0, 0, side * 1.0) + out * 0.4, out * RADIUS * 0.98 + Vector3(0, 0, side * 0.75), 0.055, CREAM, 6)
	rim.tube(Vector3.ZERO, 0.55, 0.55, 2.2, NAVY, 18, flat)
	# The hub's face: a camera shutter of eight enamel blades.
	for blade in 8:
		var a := TAU * blade / 8
		var b := TAU * (blade + 1) / 8
		near.sheet(Vector3(cos(a), sin(a), 0) * 0.35 + Vector3(0, 0, 1.12), Vector3(cos(a), sin(a), 0) * 1.5 + Vector3(0, 0, 0.98), Vector3(cos(b), sin(b), 0) * 1.5 + Vector3(0, 0, 0.98), PAINTS[blade % 4])
	part("Rim", rim, paint, _wheel)
	var front := pivot("Front", Vector3.ZERO, _wheel)
	part("NearRim", near, paint, front)
	unseen.append(front)
	for side: float in [-1.0, 1.0]:
		bulb_ring(front if side > 0.0 else _wheel, Vector3(0, 0, side * 0.86), RADIUS, 72, SKY if side > 0.0 else WARM, 0.3, 6.0, flat)
	bulb_ring(front, Vector3(0, 0, 0.9), RADIUS * 0.3, 20, WARM, 0.26, 2.0, flat)
	for spoke in 12:
		var a := TAU * spoke / 12
		var out := Vector3(cos(a), sin(a), 0)
		bulb_line(front, out * 2.2 + Vector3(0, 0, 0.98), out * RADIUS * 0.94 + Vector3(0, 0, 0.86), 9, [Color("#ff7a5c"), WARM, SKY][spoke % 3], 0.28, 1.0)
	for index in CABINS:
		var hang := pivot("Cabin%d" % index)
		part("Shell", _cabin(PAINTS[index % 4]), paint, hang)
		bulb(hang, Vector3(0, -0.62, -0.5), Color("#fff0cf"), 0.0, 0.5)
		bulb_line(hang, Vector3(-0.62, -1.8, 0.72), Vector3(0.62, -1.8, 0.72), 4, WARM, 0.2)
		seat(hang, Vector3(-0.3 if index == 0 else 0.0, SEAT, 0.12), 0.0, BAR)
		_cabins.append(hang)
	# The other half of the first cabin.
	seat(_cabins[0], Vector3(0.36, SEAT, 0.04), 0.0, BAR)


func _cabin(tone: Color) -> Kit.Sculpt:
	var s := Kit.Sculpt.new()
	# A yoke, a small hat of a roof over the back half so faces show from above,
	# four posts and a tub.
	pipe(s, Vector3.ZERO, Vector3(0, -0.32, 0), 0.06, STEEL)
	pipe(s, Vector3(-0.72, -0.34, 0), Vector3(0.72, -0.34, 0), 0.05, STEEL)
	s.tube(Vector3(0, -0.2, -0.4), 0.7, 0.24, 0.26, tone, 14)
	s.tube(Vector3(0, -0.36, -0.4), 0.74, 0.74, 0.07, CREAM, 14)
	for side: float in [-1.0, 1.0]:
		pipe(s, Vector3(side * 0.72, -0.34, 0), Vector3(side * 0.72, -1.8, 0.36), 0.035, CREAM)
		pipe(s, Vector3(side * 0.5, -0.38, -0.7), Vector3(side * 0.56, -1.8, -0.56), 0.035, CREAM)
	s.tube(Vector3(0, -2.17, 0), 0.66, 0.84, 0.72, tone, 14)
	s.tube(Vector3(0, -1.79, 0), 0.88, 0.88, 0.08, CREAM, 14)
	s.tube(Vector3(0, -2.27, 0), 0.8, 0.82, 0.08, CREAM, 14)
	s.tube(Vector3(0, -2.6, 0), 0.4, 0.62, 0.16, DARK, 14)
	s.tube(Vector3(0, -1.75, 0), 0.74, 0.74, 0.02, DARK, 14)
	return s


func pose(t: float) -> void:
	# One full turn, slow over the top, back to the platform exactly.
	var share := smoothstep(0.0, 1.0, clampf(t / (seconds - 0.4), 0.0, 1.0)) * 0.45 + clampf(t / (seconds - 0.4), 0.0, 1.0) * 0.55
	var angle := TAU * share
	_wheel.rotation.z = angle
	for index in _cabins.size():
		var at := -PI * 0.5 + TAU * index / CABINS + angle
		_cabins[index].position = Vector3(0, HUB, 0) + Vector3(cos(at), sin(at), 0) * RADIUS
		_cabins[index].rotation.z = sin(t * 1.5 + index * 1.3) * 0.045 * drive(t, 2.0, 2.0)


## The second one at the very top.
func flashes() -> Array[float]:
	return [seconds * 0.26, seconds * 0.48, seconds * 0.56, seconds * 0.74]


## From the open air in front of the cabin, level with whoever sits in it.
func photo_view(at: int, shot: int) -> Array[Vector3]:
	var chest: Vector3 = seats[at].global_position + Vector3(0, 1.1, 0)
	var out := (global_basis.z + global_basis.x * (0.14 if shot % 2 == 0 else -0.14)).normalized()
	return [chest + out * 2.9 + Vector3(0, 0.3, 0), chest + Vector3(0, 0.05, 0)]
