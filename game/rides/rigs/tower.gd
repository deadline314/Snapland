extends "res://game/rides/ride_rig.gd"
## A car on a mast. `skin` picks the machine: the toy town's jack-in-the-box
## throws its car up on a spring, the greenhouse's seed heads let theirs float
## down, and the hotel's lift falls a floor at a time.
const HEIGHTS := {"spring": 9.4, "seed": 9.8, "lift": 9.6}
var skin := "spring"
var _car: Node3D
var _box: Node3D
var _coil: Node3D
var _petals: Array[Node3D] = []
var _doors: Array = []


func _shape() -> void:
	reach = 9.0
	heart = Vector3(0, 5.0, 0)
	match skin:
		"seed": _shape_seed()
		"lift": _shape_lift()
		_: _shape_spring()


# --- Jack-in-the-box ------------------------------------------------------------

const YELLOW := Color("#d79a1e")
const OIL := Color("#4b443c")
const BRICK := Color("#9c3f2c")


func _shape_spring() -> void:
	seconds = 21.0
	glow = Color("#ffb64a")
	var paint := body(0.4, 0.2, 0.75)
	var still := Kit.Sculpt.new()
	# The toy box the mast stands in: four painted sides, brass corners, open lid.
	still.box(Vector3(0, 0.75, 0), Vector3(3.5, 1.5, 3.5), BRICK)
	for side in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * side)
		still.box(turn * Vector3(0, 0.75, 1.77), Vector3(2.5, 1.0, 0.06), YELLOW, turn)
		still.box(turn * Vector3(0, 0.75, 1.81), Vector3(0.75, 0.75, 0.05), BRICK.darkened(0.3), turn * Basis(Vector3.BACK, PI * 0.25))
		still.box(turn * Vector3(1.75, 0.75, 1.75), Vector3(0.22, 1.56, 0.22), Color("#a77f38"), turn)
		still.box(turn * Vector3(0, 1.5, 1.72), Vector3(3.6, 0.12, 0.16), Color("#a77f38"), turn)
	# Thrown right back, or the seats behind the mast would come down on it.
	var lid := Basis(Vector3.RIGHT, -1.3)
	var hinge := Vector3(0, 1.5, -1.8)
	still.box(hinge + lid * Vector3(0, 1.3, 0), Vector3(3.5, 2.6, 0.16), BRICK.darkened(0.1), lid)
	still.box(hinge + lid * Vector3(0, 1.3, 0.1), Vector3(2.9, 2.0, 0.06), YELLOW.darkened(0.1), lid)
	truss(still, Vector3(0, 1.5, 0), Vector3(0, HEIGHTS.spring + 1.0, 0), 0.9, OIL.lightened(0.25), 0.1)
	part("Box", still, paint)
	for side in 4:
		var turn := Basis(Vector3.UP, PI * 0.5 * side)
		bulb_line(self, turn * Vector3(-1.7, 1.6, 1.8), turn * Vector3(1.7, 1.6, 1.8), 12, WARM, 0.28, 1.0)
		bulb_line(self, turn * Vector3(0.5, 1.8, 0.5), turn * Vector3(0.5, HEIGHTS.spring + 1.0, 0.5), 26, YELLOW.lightened(0.2), 0.27, 3.0)
	_box = pivot("Jack", Vector3(0, HEIGHTS.spring + 1.2, 0))
	var jack := Kit.Sculpt.new()
	jack.tube(Vector3(0, 0.1, 0), 0.75, 0.95, 0.35, CREAM, 16)
	jack.ball(Vector3(0, 0.95, 0), 0.8, CREAM, Color.TRANSPARENT, 18, 10)
	for side: float in [-1.0, 1.0]:
		jack.ball(Vector3(side * 0.3, 1.1, 0.66), 0.17, DARK, Color.TRANSPARENT, 10, 6)
		jack.ball(Vector3(side * 0.42, 0.8, 0.62), 0.16, BRICK, Color.TRANSPARENT, 10, 6)
		pipe(jack, Vector3(side * 0.3, 1.55, 0), Vector3(side * 0.95, 2.0, 0), 0.2, BRICK if side > 0.0 else YELLOW)
		pipe(jack, Vector3(side * 0.95, 2.0, 0), Vector3(side * 1.25, 1.65, 0), 0.12, BRICK if side > 0.0 else YELLOW)
		jack.ball(Vector3(side * 1.27, 1.55, 0), 0.15, Color("#a77f38"))
	jack.ball(Vector3(0, 0.9, 0.8), 0.18, BRICK, Color.TRANSPARENT, 10, 6)
	jack.box(Vector3(0, 0.55, 0.68), Vector3(0.62, 0.1, 0.12), BRICK.darkened(0.3))
	part("JackHead", jack, paint, _box)
	bulb_ring(_box, Vector3(0, 0.12, 0), 0.98, 18, WARM, 0.32)
	_coil = pivot("Coil", Vector3(0, 1.5, 0))
	var coil := Kit.Sculpt.new()
	const TURNS := 9
	for step in TURNS * 14:
		var a := TAU * step / 14.0
		var b := TAU * (step + 1) / 14.0
		pipe(coil, Vector3(cos(a) * 1.0, float(step) / (TURNS * 14), sin(a) * 1.0), Vector3(cos(b) * 1.0, float(step + 1) / (TURNS * 14), sin(b) * 1.0), 0.07, STEEL.lightened(0.15), 5)
	part("Spring", coil, body(0.25, 0.5, 0.4, "plates"), _coil)
	_ring_car(paint, BRICK, YELLOW)


## Eight seats round the mast, facing out.
func _ring_car(paint: Material, main: Color, trim: Color) -> void:
	_car = pivot("Car")
	var s := Kit.Sculpt.new()
	hoop(s, Vector3(0, 0.95, 0), 1.18, 0.15, trim, 20)
	hoop(s, Vector3(0, 0.1, 0), 1.25, 0.12, main, 20)
	for index in 8:
		var turn := Basis(Vector3.UP, TAU * index / 8)
		s.box(turn * Vector3(0, 0.42, 1.55), Vector3(0.78, 0.1, 0.5), main, turn)
		s.box(turn * Vector3(0, 0.95, 1.3), Vector3(0.78, 1.15, 0.1), main.darkened(0.1) if index % 2 else trim.darkened(0.1), turn)
		s.box(turn * Vector3(0, 1.62, 1.3), Vector3(0.5, 0.28, 0.12), DARK, turn)
		pipe(s, turn * Vector3(-0.3, 1.2, 1.36), turn * Vector3(-0.3, 0.82, 1.84), 0.05, DARK)
		pipe(s, turn * Vector3(0.3, 1.2, 1.36), turn * Vector3(0.3, 0.82, 1.84), 0.05, DARK)
	part("Seats", s, paint, _car)
	for index in 8:
		var turn := TAU * index / 8
		chair(_car, Basis(Vector3.UP, turn) * Vector3(0, -0.22, 1.72), turn)
	bulb_ring(_car, Vector3(0, 1.85, 0), 1.3, 20, trim.lightened(0.2), 0.3, 2.0)


# --- Seed heads -----------------------------------------------------------------

const MOSS := Color("#2f4a37")
const SPORE := Color("#58f0b4")


func _shape_seed() -> void:
	seconds = 25.0
	glow = SPORE
	var paint := body(0.6, 0.08, 0.7, "plates")
	var still := Kit.Sculpt.new()
	still.tube(Vector3(0, 0.3, 0), 1.9, 1.5, 0.6, Color("#6f756b"), 20)
	# Three twisted stems instead of a lattice, tied with old greenhouse pipe.
	for stem in 3:
		var last := Vector3.ZERO
		for joint in 16:
			var share := joint / 15.0
			var angle := TAU * stem / 3 + share * 4.2
			var at := Vector3(cos(angle), 0, sin(angle)) * lerpf(0.75, 0.32, share) + Vector3(0, 0.5 + share * (HEIGHTS.seed + 0.6), 0)
			if joint > 0: pipe(still, last, at, lerpf(0.24, 0.13, share), MOSS.lightened(0.1 * (stem % 2)), 8)
			last = at
	for leaf in 11:
		var angle := leaf * 2.4
		var y := 1.4 + leaf * 0.78
		var root := Vector3(cos(angle) * 0.4, y, sin(angle) * 0.4)
		var tip := root + Vector3(cos(angle), 0.35, sin(angle)) * 1.0
		var wide := Vector3(-sin(angle), 0, cos(angle)) * 0.3
		still.sheet(root, root.lerp(tip, 0.55) + wide, tip, MOSS.lightened(0.18))
		still.sheet(root, tip, root.lerp(tip, 0.55) - wide, MOSS.lightened(0.08))
	part("Stem", still, paint)
	for light in 40:
		var share := light / 39.0
		var angle := share * 4.2 * 1.0 + TAU * (light % 3) / 3.0
		bulb(self, Vector3(cos(angle), 0, sin(angle)) * lerpf(1.05, 0.55, share) + Vector3(0, 0.5 + share * (HEIGHTS.seed + 0.4), 0), SPORE, share * 4.0, 0.3)
	_box = pivot("SeedHead", Vector3(0, HEIGHTS.seed + 1.2, 0))
	var crown := Kit.Sculpt.new()
	crown.ball(Vector3.ZERO, 0.62, MOSS.lightened(0.25), Color.TRANSPARENT, 14, 8, 0.8)
	for arm in 6:
		var angle := TAU * arm / 6
		pipe(crown, Vector3.ZERO, Vector3(cos(angle) * 2.5, 0.35, sin(angle) * 2.5), 0.09, MOSS.lightened(0.15))
	part("Hub", crown, paint, _box)
	bulb_ring(_box, Vector3(0, 0.2, 0), 0.75, 12, SPORE, 0.5)
	_car = pivot("Car")
	var enamel := body(0.4, 0.05, 0.4)
	for arm in 6:
		var angle := TAU * arm / 6
		var pod := pivot("Pod%d" % arm, Vector3(cos(angle), 0, sin(angle)) * 2.5, _car)
		pod.rotation.y = PI * 0.5 - angle
		var s := Kit.Sculpt.new()
		# A dandelion parachute: glowing filaments over a hanging husk.
		for hair in 18:
			var spread := TAU * hair / 18
			var tip := Vector3(cos(spread) * 1.05, 3.9 + 0.12 * sin(hair * 2.0), sin(spread) * 1.05)
			strut(s, Vector3(0, 2.95, 0), tip, 0.025, CREAM)
			s.sheet(tip, tip + Vector3(cos(spread) * 0.24, 0.16, sin(spread) * 0.24), Vector3(cos(spread + 0.34) * 1.05, 3.94, sin(spread + 0.34) * 1.05), CREAM)
		strut(s, Vector3(0, 3.0, 0), Vector3(0, 1.7, -0.2), 0.05, MOSS)
		for side: float in [-1.0, 1.0]:
			strut(s, Vector3(0, 1.75, -0.18), Vector3(side * 0.42, 0.95, -0.2), 0.04, MOSS)
			strut(s, Vector3(side * 0.42, 0.95, -0.2), Vector3(side * 0.42, 0.12, 0.05), 0.05, MOSS)
		s.box(Vector3(0, 0.15, 0.0), Vector3(0.95, 0.14, 0.62), Color("#7a6034"))
		s.box(Vector3(0, 0.6, -0.27), Vector3(0.95, 0.8, 0.09), Color("#8b6f3d"))
		s.box(Vector3(0, 0.16, 0.33), Vector3(0.98, 0.2, 0.06), MOSS.lightened(0.1))
		for side: float in [-0.45, 0.45]: pipe(s, Vector3(side, 0.38, -0.24), Vector3(side, 0.38, 0.26), 0.045, SPORE.darkened(0.3))
		part("Seed", s, enamel, pod)
		for spark in 14:
			var spread := TAU * spark / 14
			bulb(pod, Vector3(cos(spread) * 1.12, 4.0, sin(spread) * 1.12), SPORE, spark / 7.0, 0.3)
		chair(pod, Vector3(0, -0.42, 0.06), 0.0)
		_petals.append(pod)


# --- The hotel lift -------------------------------------------------------------

const WARD := Color("#6d8279")
const TUBE := Color("#d8fff0")
const FLOORS := 4


func _shape_lift() -> void:
	seconds = 23.0
	glow = TUBE
	var paint := body(0.5, 0.15, 0.8, "tile")
	var iron := body(0.4, 0.4, 0.8, "plates")
	var still := Kit.Sculpt.new()
	var top: float = HEIGHTS.lift + 2.6
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1)]:
		still.box(Vector3(corner.x * 1.75, top * 0.5, -1.45), Vector3(0.5, top, 0.5), WARD.darkened(0.2))
	still.box(Vector3(0, top * 0.5, -1.62), Vector3(3.2, top, 0.16), WARD.darkened(0.35))
	for storey in FLOORS + 1:
		var y := storey * HEIGHTS.lift / FLOORS
		still.box(Vector3(0, y + 0.02, -1.3), Vector3(4.2, 0.3, 0.9), WARD.lightened(0.05))
		for side: float in [-1.0, 1.0]:
			still.box(Vector3(side * 2.55, y + 1.3, -1.3), Vector3(1.05, 2.3, 0.7), WARD)
			still.box(Vector3(side * 2.55, y + 1.45, -0.93), Vector3(0.62, 0.95, 0.05), Color("#10201d") if (storey + int(side)) % 3 else Color("#cfeee0"))
	still.box(Vector3(0, top + 0.35, -1.0), Vector3(4.6, 0.7, 1.9), WARD.darkened(0.15))
	part("Shaft", still, paint)
	var rails := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		pipe(rails, Vector3(side * 1.42, 0, -1.0), Vector3(side * 1.42, top, -1.0), 0.07, STEEL)
	for cable: float in [-0.5, -0.2, 0.2, 0.5]: pipe(rails, Vector3(cable, 2.6, -1.1), Vector3(cable, top, -1.1), 0.03, DARK)
	rails.tube(Vector3(0, top + 0.5, 0.05), 0.55, 0.55, 0.3, DARK, 16, Basis(Vector3.RIGHT, PI * 0.5))
	part("Rails", rails, iron)
	for side: float in [-1.0, 1.0]:
		bulb_line(self, Vector3(side * 1.75, 0.6, -1.12), Vector3(side * 1.75, top, -1.12), 30, TUBE, 0.27, 3.0)
	bulb_line(self, Vector3(-2.2, top + 0.75, 0.0), Vector3(2.2, top + 0.75, 0.0), 16, Color("#ff5a4a"), 0.32, 1.0)
	_car = pivot("Car")
	var car := Kit.Sculpt.new()
	car.box(Vector3(0, 0.08, 0.05), Vector3(2.7, 0.16, 2.0), DARK)
	car.box(Vector3(0, 2.5, 0.05), Vector3(2.7, 0.16, 2.0), DARK.lightened(0.08))
	car.box(Vector3(0, 1.3, -0.92), Vector3(2.6, 2.3, 0.08), Color("#8a4f3d"))
	for x: float in [-1.28, 1.28]:
		for z: float in [-0.9, 1.0]: car.box(Vector3(x, 1.3, z), Vector3(0.1, 2.4, 0.1), Color("#a77f38"))
		car.box(Vector3(x, 0.6, 0.05), Vector3(0.06, 0.8, 1.8), Color("#8a4f3d").darkened(0.15))
	car.box(Vector3(0, 0.95, 1.02), Vector3(2.6, 0.07, 0.07), Color("#a77f38"))
	car.box(Vector3(0, 2.4, 0.3), Vector3(1.7, 0.05, 0.26), Color("#e8fff6"))
	part("Cage", car, iron, _car)
	bulb_line(_car, Vector3(-0.8, 2.32, 0.42), Vector3(0.8, 2.32, 0.42), 5, TUBE, 0.7)
	for side: float in [-1.0, 1.0]:
		var gate := pivot("Gate", Vector3(side * 0.62, 0.95, 1.05), _car)
		var s := Kit.Sculpt.new()
		for bar in 7:
			var x := -0.55 + bar * 0.183
			strut(s, Vector3(x, -0.75, 0), Vector3(x + 0.09, 0.0, 0), 0.025, Color("#a77f38"))
			strut(s, Vector3(x + 0.09, -0.75, 0), Vector3(x, 0.0, 0), 0.025, Color("#8a6830"))
		part("Lattice", s, iron, gate)
		_doors.append([gate, side])
	for index in 4: seat(_car, Vector3(-0.78 + index * 0.52, 0.16, 0.12 if index % 2 else -0.3), 0.0)


# --- Movement -------------------------------------------------------------------

func height_at(t: float) -> float:
	var top: float = HEIGHTS[skin]
	match skin:
		"spring":
			# The car sits on the box, not in it. Winds up twice, slower each time, then the box goes off.
			if t < 5.0: return 1.85 + 1.25 * smoothstep(1.0, 4.6, t) - 0.35 * smoothstep(4.6, 5.0, t)
			if t < 5.9: return lerpf(2.75, top, 1.0 - pow(1.0 - (t - 5.0) / 0.9, 3.0))
			var gone := t - 5.9
			var bounce := absf(cos(gone * 1.25)) * exp(-gone * 0.15)
			var settle := smoothstep(seconds - 4.5, seconds - 0.5, t)
			return lerpf(lerpf(2.4, top, bounce), 1.85, settle)
		"seed":
			var up := smoothstep(0.6, 8.5, t)
			var down := smoothstep(11.0, seconds - 1.0, t)
			return lerpf(0.5, top - 3.0, up) - (top - 3.5) * down + sin(t * 1.4) * 0.12 * up * (1.0 - down)
		_:
			var floor_height := top / FLOORS
			if t < 5.5: return 0.1 + top * smoothstep(0.6, 5.2, t)
			# Falls one floor, brakes hard, opens on whoever lives there, again.
			var level := float(FLOORS)
			for stop in FLOORS:
				var at := 6.8 + stop * 3.4
				level -= 1.0 - pow(1.0 - clampf((t - at) / 0.62, 0.0, 1.0), 2.0) if t >= at else 0.0
			return 0.1 + floor_height * maxf(level, 0.0)


func pose(t: float) -> void:
	var y := height_at(t)
	_car.position.y = y
	match skin:
		"spring":
			_coil.scale = Vector3(1, maxf(y - 1.5, 0.3), 1)
			_car.rotation.y = travel(t) * 0.35
			var pop := smoothstep(5.75, 6.0, t) * exp(-maxf(t - 6.0, 0.0) * 0.9)
			_box.position.y = HEIGHTS.spring + 1.2 + pop * 1.1
			_box.rotation = Vector3(0, sin(t * 0.8) * 0.5, sin(t * 9.0) * 0.12 * pop)
		"seed":
			_car.rotation.y = travel(t) * 0.5
			_box.rotation.y = _car.rotation.y
			for index in _petals.size():
				var sway := drive(t)
				_petals[index].rotation.x = sin(t * 1.3 + index * 1.1) * 0.13 * sway
				_petals[index].rotation.z = cos(t * 1.1 + index * 0.9) * 0.1 * sway
		_:
			var shake := 0.0
			var opened := smoothstep(0.7, 0.0, t) + smoothstep(seconds - 1.0, seconds - 0.2, t)
			for stop in FLOORS:
				var since := t - (6.8 + stop * 3.4 + 0.62)
				if since > 0.0:
					shake += exp(-since * 5.0) * sin(since * 42.0) * 0.07
					opened = maxf(opened, smoothstep(0.2, 0.5, since) * (1.0 - smoothstep(2.0, 2.4, since)))
			_car.position.y += shake
			_car.rotation.z = shake * 0.22
			for row: Array in _doors:
				row[0].position.x = row[1] * lerpf(0.62, 1.05, opened)
				row[0].scale.x = lerpf(1.0, 0.3, opened)


func flashes() -> Array[float]:
	match skin:
		"spring": return [4.7, 5.85, 8.4, 10.9]
		"seed": return [5.0, 9.8, 13.6, 17.2]
		_: return [5.0, 7.0, 10.4, 13.8]


func photo_view(at: int, _shot: int) -> Array[Vector3]:
	var frame := seats[at].global_transform
	var chest := frame.origin + Vector3(0, 1.1, 0)
	return [chest + frame.basis.z.normalized() * (3.4 if skin == "lift" else 2.8) + Vector3(0, 0.15, 0), chest]
