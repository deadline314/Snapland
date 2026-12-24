extends "res://game/rides/ride_rig.gd"
## A train on a closed track. The course is a table of points; the speed comes
## from the height (a chain pulls the train up, gravity does the rest), and the
## track banks itself into whatever the train feels, loops included.
const STEP := 0.4
const GRAVITY := 9.8

## {"points": [Vector3], "station": metres of flat start, "lift": index of the
## crest point, "chain": m/s on the lift, "drag": share of speed kept,
## "cars": n, "gauge": m, "ground": y under the columns, "keep_off": [Rect2],
## "paint": Color, "rail": Color, "car": Color, "flash": [share of the course]}
var course: Dictionary = {}

var length := 0.0
var _at: PackedVector3Array = []
var _up: PackedVector3Array = []
var _speed: PackedFloat32Array = []
var _clock: PackedFloat32Array = []
var _cars: Array[Node3D] = []


func _shape() -> void:
	_survey()
	seconds = _clock[-1]
	var paint: Color = course.paint
	glow = course.get("glow", WARM)
	var steel := body(0.35, 0.3, 0.6, "plates")
	_track(steel, paint, course.rail)
	_columns(steel, paint)
	for index in range(0, _at.size() - 1, 3):
		for side: float in [-1.0, 1.0]:
			var frame := frame_at(index * STEP)
			bulb(self, frame * Vector3(side * (float(course.gauge) * 0.5 + 0.24), -0.02, 0), glow if index % 2 else WARM, index * 0.045, 0.3)
	var skin := body(0.2, 0.1, 0.4)
	for index in int(course.cars):
		var car := pivot("Car%d" % index)
		part("Body", _car_shape(index == 0), skin, car)
		var width := float(course.gauge) * 0.5
		for row: float in [-0.52, 0.42] if index > 0 else [-0.3]:
			for side: float in [-0.36, 0.36]: seat(car, Vector3(side * width / 0.55, 0.16, row), 0.0, Vector3(0, 0.58, 0.24), Vector3(0, 1.0, -0.44))
		for side: float in [-1.0, 1.0]:
			bulb_line(car, Vector3(side * (width + 0.27), 0.4, -0.95), Vector3(side * (width + 0.27), 0.4, 0.95), 5, glow, 0.18)
		if index == 0:
			bulb(car, Vector3(-0.3, 0.42, 1.42), Color("#fff2d6"), 0.0, 0.7)
			bulb(car, Vector3(0.3, 0.42, 1.42), Color("#fff2d6"), 0.0, 0.7)
		_cars.append(car)


## Smooth the table into evenly spaced samples, then speeds, then banking.
func _survey() -> void:
	var points: Array = course.points
	var curve := Curve3D.new()
	curve.bake_interval = 0.1
	var count := points.size()
	for index in count + 1:
		var here: Vector3 = points[index % count]
		var before: Vector3 = points[posmod(index - 1, count)]
		var after: Vector3 = points[(index + 1) % count]
		var way := (after - before).normalized()
		curve.add_point(here, -way * here.distance_to(before) * 0.36, way * here.distance_to(after) * 0.36)
	length = curve.get_baked_length()
	var samples := maxi(8, roundi(length / STEP))
	for index in samples + 1: _at.append(curve.sample_baked(length * index / samples, true))
	length = samples * STEP
	var crest := curve.get_closest_offset(points[int(course.lift)]) if course.has("lift") else -1.0
	var top := 0.0
	for spot in _at: top = maxf(top, spot.y)
	var station: float = course.station
	var chain: float = course.chain
	for index in samples + 1:
		var along := index * STEP
		var pace := chain
		if along > crest:
			pace = sqrt(chain * chain + 2.0 * GRAVITY * maxf(top - _at[index].y, 0.0) * float(course.get("drag", 0.8)))
			pace = minf(pace, float(course.get("limit", 12.5)))
			# Brakes: the last stretch runs in gently.
			pace = lerpf(1.6, pace, smoothstep(0.0, 9.0, length - along))
		elif along < station:
			pace = lerpf(0.9, chain, along / station)
		_speed.append(pace)
	_clock.append(0.0)
	for index in range(1, samples + 1): _clock.append(_clock[-1] + STEP * 2.0 / (_speed[index] + _speed[index - 1]))
	var raw: PackedVector3Array = []
	for index in samples + 1:
		var ahead := _heading(index + 1)
		var behind := _heading(index - 1)
		var pull := (ahead - behind) / (STEP * 2.0) * _speed[index] * _speed[index]
		raw.append(pull * 0.85 + Vector3.UP * GRAVITY)
	const SPREAD := 5
	for index in samples + 1:
		var total := Vector3.ZERO
		for near in range(-SPREAD, SPREAD + 1): total += raw[posmod(index + near, samples)] * (SPREAD + 1 - absi(near))
		var way := _heading(index)
		_up.append((total - way * total.dot(way)).normalized())


func _heading(index: int) -> Vector3:
	var count := _at.size() - 1
	return (_at[posmod(index + 1, count)] - _at[posmod(index - 1, count)]).normalized()


## Track frame `along` metres from the start: +Z ahead, +Y out of the seat.
func frame_at(along: float) -> Transform3D:
	var count := _at.size() - 1
	var spot := fposmod(along, length) / STEP
	var index := int(spot) % count
	var share := spot - floorf(spot)
	var way := _heading(index).lerp(_heading(index + 1), share).normalized()
	var up := _up[index].lerp(_up[(index + 1) % count], share)
	var side := up.cross(way).normalized()
	return Transform3D(Basis(side, way.cross(side), way), _at[index].lerp(_at[(index + 1) % (count + 1)], share))


func place_at(t: float) -> float:
	var low := 0
	var high := _clock.size() - 1
	t = clampf(t, 0.0, _clock[-1])
	while high - low > 1:
		var mid := (low + high) / 2
		if _clock[mid] <= t: low = mid
		else: high = mid
	return (low + (t - _clock[low]) / maxf(_clock[high] - _clock[low], 0.0001)) * STEP


func pose(t: float) -> void:
	var front := place_at(t)
	for index in _cars.size(): _cars[index].transform = frame_at(front - index * 2.42)


func _track(steel: Material, paint: Color, rail: Color) -> void:
	var s := Kit.Sculpt.new()
	var half := float(course.gauge) * 0.5
	var last := frame_at(0.0)
	for index in range(1, _at.size()):
		var next := frame_at(index * STEP)
		for side: float in [-half, half]: _run(s, last, next, Vector2(side, -0.05), 0.11, rail)
		_run(s, last, next, Vector2(0, -0.42), 0.26, paint)
		if index % 2 == 0:
			for side: float in [-half, half]: strut(s, next * Vector3(side, -0.08, 0), next * Vector3(0, -0.4, 0), 0.09, paint.lightened(0.08))
			strut(s, next * Vector3(-half, -0.1, 0), next * Vector3(half, -0.1, 0), 0.07, paint.darkened(0.15))
		last = next
	var made := part("Track", s, steel)
	made.extra_cull_margin = 4.0


## A square bar following the track between two frames.
static func _run(s: Kit.Sculpt, from: Transform3D, to: Transform3D, offset: Vector2, width: float, color: Color) -> void:
	var w := width * 0.5
	var ring := [Vector3(offset.x - w, offset.y + w, 0), Vector3(offset.x + w, offset.y + w, 0), Vector3(offset.x + w, offset.y - w, 0), Vector3(offset.x - w, offset.y - w, 0)]
	for corner in 4:
		var a: Vector3 = ring[corner]
		var b: Vector3 = ring[(corner + 1) % 4]
		s.quad(to * a, from * a, from * b, to * b, color)


func _columns(steel: Material, paint: Color) -> void:
	var ground: float = course.get("ground", 0.0)
	var s := Kit.Sculpt.new()
	var every := int(roundf(float(course.get("spacing", 4.4)) / STEP))
	for index in range(0, _at.size() - 1, every):
		var frame := frame_at(index * STEP)
		var head := frame * Vector3(0, -0.5, 0)
		var tall := head.y - ground
		if frame.basis.y.y < 0.45 or tall < 0.5: continue
		var clear := true
		for zone: Rect2 in course.get("keep_off", []):
			if zone.has_point(Vector2(head.x, head.z)): clear = false
		# Never straight down through a lower piece of track.
		for other in range(0, _at.size() - 1, 2):
			if _at[other].y < head.y - 0.8 and Vector2(_at[other].x - head.x, _at[other].z - head.z).length() < 1.1: clear = false
		if not clear: continue
		var side := Vector3(frame.basis.x.x, 0, frame.basis.x.z).normalized()
		if tall < 2.4:
			pipe(s, Vector3(head.x, ground, head.z), head, 0.13, paint.darkened(0.1))
		else:
			var spread := clampf(tall * 0.16, 0.5, 1.5)
			for way: float in [-1.0, 1.0]:
				pipe(s, Vector3(head.x, ground, head.z) + side * way * spread, head + side * way * 0.1, 0.13, paint.darkened(0.1))
				s.tube(Vector3(head.x, ground + 0.1, head.z) + side * way * spread, 0.36, 0.3, 0.24, Color("#85847b"), 8)
			var levels := maxi(1, int(tall / 2.4))
			for level in levels:
				var low := (level + 0.45) / levels
				var width := lerpf(spread, 0.1, low)
				var at := Vector3(head.x, lerpf(ground, head.y, low), head.z)
				strut(s, at - side * width, at + side * width, 0.1, paint.darkened(0.2))
				var above := minf(low + 0.8 / levels, 0.96)
				strut(s, at - side * width, Vector3(head.x, lerpf(ground, head.y, above), head.z) + side * lerpf(spread, 0.1, above), 0.07, paint.darkened(0.28))
	if not s.is_empty(): part("Columns", s, steel)


func _car_shape(lead: bool) -> Kit.Sculpt:
	var s := Kit.Sculpt.new()
	var half := float(course.gauge) * 0.5 + 0.18
	var main: Color = course.car
	var trim: Color = course.rail
	s.box(Vector3(0, 0.1, 0), Vector3(half * 2.0, 0.16, 2.1), DARK)
	for side: float in [-1.0, 1.0]:
		# Side panels sweep up behind the back row.
		var x := side * half
		var rows := [[-1.05, 0.98], [-0.6, 0.72], [0.3, 0.6], [1.05, 0.66]]
		for index in 3:
			var a: Array = rows[index]
			var b: Array = rows[index + 1]
			s.sheet(Vector3(x, 0.12, a[0]), Vector3(x, a[1], a[0]), Vector3(x, b[1], b[0]), main)
			s.sheet(Vector3(x, 0.12, a[0]), Vector3(x, b[1], b[0]), Vector3(x, 0.12, b[0]), main)
			pipe(s, Vector3(x, a[1], a[0]), Vector3(x, b[1], b[0]), 0.045, trim, 6)
		s.box(Vector3(x * 1.02, 0.34, 0.0), Vector3(0.04, 0.12, 1.9), trim)
		for wheel: float in [-0.75, 0.75]: s.tube(Vector3(side * float(course.gauge) * 0.5, -0.02, wheel), 0.12, 0.12, 0.1, Color("#111416"), 10, Basis(Vector3.BACK, PI * 0.5))
	for row: float in ([-0.72, 0.22] if not lead else [-0.5]):
		s.box(Vector3(0, 0.34, row + 0.1), Vector3(half * 1.9, 0.12, 0.42), Color("#2f2a2a"))
		s.box(Vector3(0, 0.78, row - 0.16), Vector3(half * 1.86, 0.8, 0.1), Color("#3a3232"))
		s.box(Vector3(0, 0.78, row - 0.22), Vector3(half * 1.7, 0.6, 0.04), main.darkened(0.2))
		pipe(s, Vector3(-half * 0.9, 0.72, row + 0.42), Vector3(half * 0.9, 0.72, row + 0.42), 0.05, trim)
	if lead:
		# The nose: a snapping camera with one round lens between two lamps.
		for level: Array in [[0.18, 1.5, 0.82], [0.42, 1.42, 0.78], [0.64, 1.1, 0.7]]:
			s.box(Vector3(0, level[0], level[1] * 0.5 + 0.12), Vector3(half * 2.0 * level[2] + 0.1, 0.24, level[1]), main if level[0] != 0.42 else trim)
		s.tube(Vector3(0, 0.44, 1.5), 0.27, 0.24, 0.16, DARK, 16, Basis(Vector3.RIGHT, PI * 0.5))
		s.tube(Vector3(0, 0.44, 1.57), 0.18, 0.18, 0.06, Color("#7fb8c9"), 16, Basis(Vector3.RIGHT, PI * 0.5))
	else:
		s.box(Vector3(0, 0.36, 1.02), Vector3(half * 1.96, 0.46, 0.08), main)
	return s


## Four cameras at the shares of the course named in the table.
func flashes() -> Array[float]:
	var times: Array[float] = []
	for share: float in course.flash: times.append(_clock[clampi(roundi(share * (_clock.size() - 1)), 0, _clock.size() - 1)])
	return times


func photo_view(at: int, shot: int) -> Array[Vector3]:
	var frame := seats[at].global_transform
	var chest := frame.origin + frame.basis.y.normalized() * 1.05
	var side := 0.9 if shot % 2 == 0 else -0.9
	return [chest + frame.basis.z.normalized() * 3.4 + frame.basis.x.normalized() * side + frame.basis.y.normalized() * 0.75, chest]
