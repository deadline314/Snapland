extends "res://game/rides/ride_rig.gd"
## Eight arms over the night market, every one a neon tube. The head was a
## noodle stall's sign; somebody bolted a motor under it.
const ARMS := 8
const REACH := 4.7
const HEIGHT := 2.7
const INK := Color("#221a33")
const PINK := Color("#ff2f86")
const CYAN := Color("#35e0e6")

var _spin: Node3D
var _arms: Array[Node3D] = []
var _pods: Array[Node3D] = []


func _shape() -> void:
	seconds = 22.0
	heart = Vector3(0, 3.6, 0)
	reach = 8.5
	glow = PINK
	var steel := body(0.3, 0.4, 0.65, "plates")
	var skin := body(0.22, 0.1, 0.35)
	var still := Kit.Sculpt.new()
	still.tube(Vector3(0, 0.2, 0), 2.1, 1.9, 0.4, INK.lightened(0.08), 24)
	still.tube(Vector3(0, 0.7, 0), 1.3, 0.9, 0.7, STEEL.darkened(0.3), 18)
	still.tube(Vector3(0, 1.7, 0), 0.6, 0.55, 1.6, STEEL.darkened(0.15), 14)
	hoop(still, Vector3(0, 0.42, 0), 1.95, 0.07, CYAN.darkened(0.3), 24)
	part("Base", still, steel)
	bulb_ring(self, Vector3(0, 0.55, 0), 1.95, 28, CYAN, 0.3, 2.0)
	_spin = pivot("Spin", Vector3(0, HEIGHT, 0))
	var head := Kit.Sculpt.new()
	head.tube(Vector3(0, -0.1, 0), 1.15, 1.25, 0.7, INK.lightened(0.05), 20)
	# A bulging brow, two tired eyes, and a paper hat with the old price on it.
	head.ball(Vector3(0, 1.35, 0), 1.45, PINK.darkened(0.42), Color.TRANSPARENT, 20, 12, 1.08)
	for bump in 9:
		var angle := TAU * bump / 9 + 0.3
		head.ball(Vector3(cos(angle) * 1.1, 1.95 + 0.25 * sin(bump * 2.3), sin(angle) * 1.05), 0.17, PINK.darkened(0.25), Color.TRANSPARENT, 8, 5)
	head.tube(Vector3(0, 2.95, 0), 0.95, 0.72, 0.5, CREAM, 18)
	head.tube(Vector3(0, 2.76, 0), 1.0, 1.0, 0.14, CYAN.darkened(0.45), 18)
	for face: float in [1.0, -1.0]:
		for side: float in [-1.0, 1.0]:
			var eye := Vector3(side * 0.58, 1.38, face * 1.17)
			head.ball(eye, 0.4, CREAM, Color.TRANSPARENT, 14, 8)
			head.ball(eye + Vector3(side * -0.05, -0.05, face * 0.27), 0.19, Color("#120c18"), Color.TRANSPARENT, 10, 6)
			head.box(eye + Vector3(0, 0.25, face * 0.16), Vector3(0.74, 0.24, 0.46), PINK.darkened(0.5), Basis(Vector3.BACK, side * -0.22))
		head.tube(Vector3(0, 0.72, face * 1.18), 0.24, 0.17, 0.35, PINK.darkened(0.2), 12, Basis(Vector3.RIGHT, PI * 0.5))
	part("Head", head, skin, _spin)
	bulb_ring(_spin, Vector3(0, 2.76, 0), 1.03, 24, WARM, 0.28, 3.0)
	for index in ARMS:
		var angle := TAU * index / ARMS
		var tint := PINK if index % 2 else CYAN
		var arm := pivot("Arm%d" % index, Vector3(cos(angle), 0, sin(angle)) * 0.95, _spin)
		arm.rotation.y = -angle
		var limb := pivot("Limb", Vector3.ZERO, arm)
		var s := Kit.Sculpt.new()
		var last := Vector3.ZERO
		for joint in 9:
			var share := (joint + 1) / 9.0
			var next := _curl(share)
			pipe(s, last, next, lerpf(0.34, 0.15, share), PINK.darkened(0.48 if joint % 2 else 0.4), 10)
			if joint < 8:
				s.ball(next - Vector3(0, lerpf(0.3, 0.14, share), 0), lerpf(0.13, 0.07, share), CREAM.darkened(0.15), Color.TRANSPARENT, 8, 4)
			last = next
		part("Tentacle", s, skin, limb)
		for light in 13:
			var share := (light + 0.5) / 13.0
			bulb(limb, _curl(share) + Vector3(0, lerpf(0.42, 0.24, share), 0), tint, share * 1.5 + index * 0.125, 0.34)
		var hang := pivot("Hang", _curl(1.0), limb)
		var pod := pivot("Pod", Vector3(0, -0.2, 0), hang)
		part("Car", _pod_shape(tint), steel, pod)
		bulb_ring(pod, Vector3(0, -0.72, 0), 0.94, 14, tint, 0.24, 2.0)
		seat(pod, Vector3(-0.32 if index == 0 else 0.0, -1.62, -0.12), 0.0)
		_arms.append(limb)
		_pods.append(pod)
	# The other half of the first bucket.
	seat(_pods[0], Vector3(0.36, -1.62, -0.2), 0.0)


static func _curl(share: float) -> Vector3:
	return Vector3(share * REACH, sin(share * PI * 0.9) * 0.75 + share * 0.15, 0)


func _pod_shape(tint: Color) -> Kit.Sculpt:
	var s := Kit.Sculpt.new()
	pipe(s, Vector3.ZERO, Vector3(0, -0.5, -0.5), 0.05, STEEL)
	pipe(s, Vector3(0, -0.5, -0.5), Vector3(0, -1.5, -0.72), 0.05, STEEL)
	const SIDES := 16
	for side in SIDES:
		var a := TAU * side / SIDES
		var b := TAU * (side + 1) / SIDES
		var p := func(angle: float, radius: float, h: float) -> Vector3: return Vector3(sin(angle) * radius, h, cos(angle) * radius)
		var top := -0.78 + 0.34 * maxf(-cos((a + b) * 0.5), 0.0)
		s.quad(p.call(a, 0.92, top), p.call(b, 0.92, top), p.call(b, 0.7, -1.68), p.call(a, 0.7, -1.68), INK.lightened(0.12) if side % 4 < 2 else tint.darkened(0.5))
		s.quad(p.call(b, 0.86, top), p.call(a, 0.86, top), p.call(a, 0.66, -1.62), p.call(b, 0.66, -1.62), DARK)
	s.tube(Vector3(0, -1.68, 0), 0.6, 0.72, 0.1, DARK, SIDES)
	hoop(s, Vector3(0, -0.8, 0), 0.92, 0.05, tint.darkened(0.2), SIDES)
	pipe(s, Vector3(-0.8, -0.98, 0.3), Vector3(0.8, -0.98, 0.3), 0.05, STEEL)
	return s


func pose(t: float) -> void:
	var gone := travel(t)
	var run := drive(t)
	_spin.rotation.y = -gone * 1.25
	for index in _arms.size():
		var beat := gone * 1.9 + index * TAU / 4.0
		var lift := lerpf(-0.12, 0.2 + 0.36 * sin(beat), run)
		_arms[index].rotation.z = lift
		_pods[index].get_parent().rotation.z = -lift
		_pods[index].rotation = Vector3(0, sin(gone * 1.1 + index) * 1.4 * run + PI * 0.5, sin(beat) * 0.12 * run)
