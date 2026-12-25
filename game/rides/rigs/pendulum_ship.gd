extends "res://game/rides/ride_rig.gd"
## A scrapped lighter hung between two gantries in the container yard. It swings
## a little further every time until the bow looks straight down at the water.
const HUB := 6.6
const ARM := 5.0
const RUST := Color("#8a3b26")
const HULL := Color("#23424a")
const SODIUM := Color("#ff9a3c")

var _swing: Node3D


func _shape() -> void:
	seconds = 23.0
	heart = Vector3(0, 3.4, 0)
	reach = 9.5
	glow = SODIUM
	var paint := body(0.55, 0.25, 0.9, "corrugated")
	var still := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		var top := Vector3(0, HUB, side * 1.95)
		for foot: float in [-1.0, 1.0]:
			truss(still, Vector3(foot * 3.4, 0.1, side * 2.25), top, 0.42, RUST.lightened(0.05), 0.085)
			still.box(Vector3(foot * 3.4, 0.14, side * 2.25), Vector3(1.0, 0.28, 1.0), Color("#8b8a80"))
		strut(still, Vector3(-1.9, 2.9, side * 2.12), Vector3(1.9, 2.9, side * 2.12), 0.14, RUST.darkened(0.2))
		still.tube(top, 0.55, 0.55, 0.36, DARK, 14, Basis(Vector3.RIGHT, PI * 0.5))
	still.tube(Vector3(0, HUB, 0), 0.17, 0.17, 4.0, STEEL, 10, Basis(Vector3.RIGHT, PI * 0.5))
	# The loading platform and the tyre drive under the keel.
	still.box(Vector3(0, 0.12, 0), Vector3(4.6, 0.24, 2.7), DARK)
	for wheel: float in [-0.8, 0.8]: still.tube(Vector3(wheel, 0.36, 0), 0.34, 0.34, 0.4, Color("#15181a"), 14, Basis(Vector3.RIGHT, PI * 0.5))
	part("Gantries", still, paint)
	for side: float in [-1.0, 1.0]:
		for foot: float in [-1.0, 1.0]:
			bulb_line(self, Vector3(foot * 3.4, 0.4, side * 2.5), Vector3(foot * 0.1, HUB, side * 2.22), 18, SODIUM, 0.3, 2.0)
		bulb_ring(self, Vector3(0, HUB, side * 2.16), 0.62, 12, WARM, 0.26, 1.0, Basis(Vector3.RIGHT, PI * 0.5))
	_swing = pivot("Ship", Vector3(0, HUB, 0))
	var ship := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		for foot: float in [-1.0, 1.0]:
			pipe(ship, Vector3(0, 0, side * 1.3), Vector3(foot * 1.9, -ARM + 0.7, side * 1.12), 0.085, CREAM.darkened(0.2))
	_hull(ship)
	part("Hull", ship, body(0.5, 0.2, 0.85, "plates"), _swing)
	for side: float in [-1.0, 1.0]:
		for index in 22:
			var x := lerpf(-3.7, 3.7, (index + 0.5) / 22)
			bulb(_swing, Vector3(x, _sheer(x) + 0.12, side * (_beam(x) + 0.1)), SODIUM if index % 2 else WARM, index / 11.0, 0.3)
		for foot: float in [-1.0, 1.0]:
			bulb_line(_swing, Vector3(0, -0.4, side * 1.42), Vector3(foot * 1.9, -ARM + 0.8, side * 1.26), 10, WARM, 0.22)
	# Five benches; everyone faces the middle, so they see each other scream.
	for row in 6:
		var x := lerpf(-2.75, 2.75, row / 5.0)
		if absf(x) < 0.3: continue
		seat(_swing, Vector3(x, _sheer(x) - 0.98, 0.42 if row % 2 == 0 else -0.42), PI * 0.5 if x < 0.0 else -PI * 0.5)


static func _sheer(x: float) -> float:
	return -ARM + 0.62 + pow(absf(x) / 3.9, 2.4) * 1.3


static func _beam(x: float) -> float:
	return 1.12 * (1.0 - pow(absf(x) / 4.15, 3.0) * 0.82)


static func _keel(x: float) -> float:
	return -ARM - 0.62 + pow(absf(x) / 3.9, 2.0) * 1.1


func _hull(s: Kit.Sculpt) -> void:
	const PARTS := 18
	for index in PARTS:
		var a := lerpf(-4.0, 4.0, float(index) / PARTS)
		var b := lerpf(-4.0, 4.0, float(index + 1) / PARTS)
		for side: float in [-1.0, 1.0]:
			var levels := [0.0, 0.42, 0.74, 1.0]
			for band in 3:
				var low: float = levels[band]
				var high: float = levels[band + 1]
				var tone: Color = [RUST.darkened(0.15), HULL, CREAM.darkened(0.12)][band]
				var p := func(x: float, h: float) -> Vector3: return Vector3(x, lerpf(_keel(x), _sheer(x), h), side * _beam(x) * lerpf(0.34, 1.0, sqrt(h)))
				var corners: Array[Vector3] = [p.call(a, high), p.call(b, high), p.call(b, low), p.call(a, low)]
				if side > 0.0: s.quad(corners[0], corners[1], corners[2], corners[3], tone)
				else: s.quad(corners[1], corners[0], corners[3], corners[2], tone)
			# Inside of the bulwark and the rail on top.
			var u := Vector3(a, _sheer(a), side * _beam(a) * 0.9)
			var v := Vector3(b, _sheer(b), side * _beam(b) * 0.9)
			var down := Vector3(0, -0.9, 0)
			if side > 0.0: s.quad(v, u, u + down, v + down, DARK.lightened(0.05))
			else: s.quad(u, v, v + down, u + down, DARK.lightened(0.05))
			pipe(s, Vector3(a, _sheer(a) + 0.03, side * _beam(a)), Vector3(b, _sheer(b) + 0.03, side * _beam(b)), 0.06, WARM.darkened(0.35), 6)
		s.quad(Vector3(a, _sheer(a) - 0.85, -_beam(a) * 0.85), Vector3(b, _sheer(b) - 0.85, -_beam(b) * 0.85), Vector3(b, _sheer(b) - 0.85, _beam(b) * 0.85), Vector3(a, _sheer(a) - 0.85, _beam(a) * 0.85), Color("#5b4632"))
	for row in 6:
		var x := lerpf(-2.75, 2.75, row / 5.0)
		var back := x + (0.26 if x > 0.0 else -0.26)
		s.box(Vector3(x, _sheer(x) - 0.5, 0), Vector3(0.4, 0.1, _beam(x) * 1.6), RUST)
		s.box(Vector3(back, _sheer(x) - 0.18, 0), Vector3(0.08, 0.62, _beam(x) * 1.6), RUST.lightened(0.08))
		pipe(s, Vector3(x * 0.88, _sheer(x) - 0.02, -_beam(x) * 0.8), Vector3(x * 0.88, _sheer(x) - 0.02, _beam(x) * 0.8), 0.045, SODIUM.darkened(0.2))
	# A crane hook for a figurehead at one end, the old wheelhouse at the other.
	s.tube(Vector3(-4.1, _sheer(4.0) + 0.45, 0), 0.14, 0.1, 1.1, SODIUM.darkened(0.25), 8)
	hoop(s, Vector3(-4.42, _sheer(4.0) + 0.85, 0), 0.32, 0.09, SODIUM.darkened(0.15), 12, Basis(Vector3.RIGHT, PI * 0.5))
	s.box(Vector3(3.72, _sheer(3.7) + 0.35, 0), Vector3(0.7, 0.8, 0.9), CREAM.darkened(0.15))
	s.box(Vector3(3.72, _sheer(3.7) + 0.82, 0), Vector3(0.92, 0.1, 1.1), RUST)
	s.box(Vector3(3.36, _sheer(3.7) + 0.45, 0), Vector3(0.03, 0.34, 0.66), Color("#f3b26a"))


func _reach_at(t: float) -> float:
	return deg_to_rad(76.0) * smoothstep(0.0, 11.0, t) * (1.0 - smoothstep(seconds - 6.5, seconds - 0.5, t))


func pose(t: float) -> void:
	_swing.rotation.z = _reach_at(t) * sin(t * TAU / 3.6)


## The top of a swing, where the ship hangs still for a moment. The second one is the
## swing to the other side, when the rider's end is the high one.
func flashes() -> Array[float]:
	return [4.5, 9.9, 11.7, 15.3]


func photo_view(at: int, _shot: int) -> Array[Vector3]:
	var frame := seats[at].global_transform
	var chest := frame.origin + frame.basis.y.normalized() * 1.05
	return [chest + frame.basis.z.normalized() * 2.7 + frame.basis.y.normalized() * 0.7, chest]
