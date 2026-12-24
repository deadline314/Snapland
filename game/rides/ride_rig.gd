extends Node3D
## One ride as a machine: its shape, its seats and how it moves. It knows nothing
## about the player, photos or the park; RideHost does. A rig builds everything
## once in _shape(), then pose(t) places the moving parts for any second of a run,
## so a picture, a test and a live run all show the same thing.
##
## Rules for a rig:
## - All paint goes through body()/bulbs()/board(), so one `power` value lights it.
## - One Sculpt per part that moves on its own; everything still is one mesh.
## - A seat is a Marker3D whose +Z looks out over the rider's knees.

const Kit := preload("res://game/world/scenery_kit.gd")
const BODY := preload("res://game/rides/ride_body.gdshader")
const BULB := preload("res://game/rides/ride_bulbs.gdshader")
const PANEL := preload("res://game/rides/ride_panel.gdshader")
const ART := "res://assets/world/cold/%s.png"

const STEEL := Color("#6f7b80")
const DARK := Color("#242b2f")
const CREAM := Color("#e6dcc3")
const WARM := Color("#ffc46b")

## Seconds of one run; the last part brings the seats back to the platform.
var seconds := 22.0
## 0..1: half the bulbs dead at 0.4, everything lit and chasing at 1.
var power := 0.4: set = set_power
var seats: Array[Marker3D] = []
## Pieces that would stand between the camera and a face: a picture leaves them out.
var unseen: Array[Node3D] = []
## Roofs and gates that turn to glass while the player rides behind them.
var lids: Array[Node3D] = []
## Where the light of the ride sits, for the paint's glow, and how far it goes.
var heart := Vector3(0, 3, 0)
var reach := 9.0
var glow := WARM

var _materials: Array[ShaderMaterial] = []
var _bulb_rows: Array = []
var _bulb_parts: Dictionary = {}
var _switching: Tween


func assemble() -> void:
	_shape()
	_commit_bulbs()
	set_power(power)
	pose(0.0)


## Override: build the parts.
func _shape() -> void:
	pass


## Override: place the moving parts at second `t` of a run.
func pose(_t: float) -> void:
	pass


## Seconds of the run at which the four cameras fire. Override to match the peaks.
func flashes() -> Array[float]:
	return [seconds * 0.24, seconds * 0.42, seconds * 0.6, seconds * 0.76]


## Where the on-ride camera stands for the rider in `seat`: position and target.
func photo_view(seat: int, _shot: int) -> Array[Vector3]:
	var at := seats[seat].global_transform
	var chest := at.origin + at.basis.y.normalized() * 1.0
	return [chest + at.basis.z.normalized() * 3.1 + at.basis.x.normalized() * 0.55 + at.basis.y.normalized() * 0.35, chest]


## The on-ride camera leans with the seat, so the rider sits straight and the
## park behind them does not.
func photo_up(seat: int) -> Vector3:
	return (seats[seat].global_basis.y.normalized() * 0.75 + Vector3.UP * 0.25).normalized()


## 0 at rest, 1 at full speed: up over `rise` seconds, down over the last `fall`.
func drive(t: float, rise := 4.0, fall := 5.0) -> float:
	return smoothstep(0.0, rise, t) * (1.0 - smoothstep(seconds - fall, seconds - 0.4, t))


## The same curve integrated: how far a ride turning at `drive` speed has come.
func travel(t: float, rise := 4.0, fall := 5.0) -> float:
	const STEP := 0.25
	var total := 0.0
	var at := 0.0
	while at + STEP <= t:
		total += drive(at + STEP * 0.5, rise, fall) * STEP
		at += STEP
	return total + drive((at + t) * 0.5, rise, fall) * (t - at)


# --- Parts ----------------------------------------------------------------------

func body(gloss := 0.42, metal := 0.18, wear := 0.55, art := "concrete") -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = BODY
	paint.set_shader_parameter("surface_art", load(ART % art))
	paint.set_shader_parameter("grime_art", load(ART % "concrete"))
	paint.set_shader_parameter("seams", 0.28 if art in ["plates", "panel"] else 0.62)
	paint.set_shader_parameter("gloss", gloss)
	paint.set_shader_parameter("metal", metal)
	paint.set_shader_parameter("wear", wear)
	paint.set_shader_parameter("glow_tint", glow)
	paint.set_shader_parameter("glow_reach", reach)
	_materials.append(paint)
	return paint


func board(sheet: Texture2D) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = PANEL
	paint.set_shader_parameter("sheet", sheet)
	_materials.append(paint)
	return paint


func part(label: String, shape: Kit.Sculpt, paint: Material, parent: Node3D = null, shadow := true) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = label
	made.mesh = shape.mesh()
	made.material_override = paint
	if not shadow: made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(made)
	return made


func pivot(label: String, at := Vector3.ZERO, parent: Node3D = null) -> Node3D:
	var made := Node3D.new()
	made.name = label
	made.position = at
	(parent if parent != null else self).add_child(made)
	return made


## `bar` and `rest` say where the car hides whoever sits here, seen from the front
## and from behind: the top of the lap bar and of the backrest, from the seat.
func seat(parent: Node3D, at: Vector3, yaw := 0.0, bar := Vector3.ZERO, rest := Vector3.ZERO) -> Marker3D:
	var made := Marker3D.new()
	made.name = "Seat%d" % seats.size()
	made.position = at
	made.rotation.y = yaw
	if bar != Vector3.ZERO: made.set_meta("bar", bar)
	if rest != Vector3.ZERO: made.set_meta("rest", rest)
	parent.add_child(made)
	seats.append(made)
	return made


## A chair in the open air: its backrest never covers the face of who sits in it.
func chair(parent: Node3D, at: Vector3, yaw := 0.0) -> Marker3D:
	var made := seat(parent, at, yaw)
	made.set_meta("open", true)
	return made


func see_through(on: bool) -> void:
	for lid in lids:
		for shape: Node in lid.find_children("*", "GeometryInstance3D", true, false) + [lid]:
			if shape is GeometryInstance3D: shape.transparency = 0.8 if on else 0.0


## A square lattice beam: four rails with zigzag bracing on every side.
static func truss(s: Kit.Sculpt, from: Vector3, to: Vector3, width: float, color: Color, rail := 0.07) -> void:
	var along := to - from
	var length := along.length()
	if length < 0.01: return
	var up := along / length
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.UP).normalized()
	var turn := Basis(side, up, side.cross(up))
	var corners: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(turn * Vector3(corner.x, 0, corner.y) * width * 0.5)
		s.box((from + to) * 0.5 + corners[-1], Vector3(rail, length, rail), color, turn)
	var bays := maxi(1, roundi(length / (width * 1.15)))
	for bay in bays:
		var low := from + up * length * bay / bays
		var high := from + up * length * (bay + 1) / bays
		for face in 4:
			var a := low + corners[face if bay % 2 == 0 else (face + 1) % 4]
			var b := high + corners[(face + 1) % 4 if bay % 2 == 0 else face]
			strut(s, a, b, rail * 0.6, color.darkened(0.12))


static func strut(s: Kit.Sculpt, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var along := to - from
	var length := along.length()
	if length < 0.01: return
	var up := along / length
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.UP).normalized()
	s.box((from + to) * 0.5, Vector3(width, length, width), color, Basis(side, up, side.cross(up)))


## A round pipe between two points.
static func pipe(s: Kit.Sculpt, from: Vector3, to: Vector3, radius: float, color: Color, sides := 8) -> void:
	var along := to - from
	var length := along.length()
	if length < 0.01: return
	var up := along / length
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.UP).normalized()
	s.tube((from + to) * 0.5, radius, radius, length, color, sides, Basis(side, up, side.cross(up)))


## A ring of tube, flat unless `turn` tips it.
static func hoop(s: Kit.Sculpt, center: Vector3, radius: float, thick: float, color: Color, sides := 32, turn := Basis.IDENTITY) -> void:
	for index in sides:
		var a := TAU * index / sides
		var b := TAU * (index + 1) / sides
		pipe(s, center + turn * Vector3(cos(a), 0, sin(a)) * radius, center + turn * Vector3(cos(b), 0, sin(b)) * radius, thick, color, 6)


# --- Bulbs ----------------------------------------------------------------------

## One bulb on `parent`; `place` 0..1 is its spot in the running chase.
func bulb(parent: Node3D, at: Vector3, color: Color, place: float, size := 0.34) -> void:
	if not _bulb_parts.has(parent): _bulb_parts[parent] = []
	_bulb_parts[parent].append([at, color, place, size])


func bulb_line(parent: Node3D, from: Vector3, to: Vector3, count: int, color: Color, size := 0.34, laps := 1.0) -> void:
	for index in count:
		var share := (index + 0.5) / count
		bulb(parent, from.lerp(to, share), color, share * laps, size)


func bulb_ring(parent: Node3D, center: Vector3, radius: float, count: int, color: Color, size := 0.34, laps := 3.0, turn := Basis.IDENTITY) -> void:
	for index in count:
		var angle := TAU * index / count
		bulb(parent, center + turn * Vector3(cos(angle), 0, sin(angle)) * radius, color, float(index) / count * laps, size)


## How dark a sign gets without power, and how little power still keeps it lit.
const DEAD_SIGN := 0.72
const CUT := 0.12
var _signs: Dictionary[Label3D, Color] = {}


func _commit_bulbs() -> void:
	var quad := QuadMesh.new()
	for parent: Node3D in _bulb_parts:
		var rows: Array = _bulb_parts[parent]
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.use_colors = true
		crowd.use_custom_data = true
		crowd.mesh = quad
		crowd.instance_count = rows.size()
		var paint := ShaderMaterial.new()
		paint.shader = BULB
		_materials.append(paint)
		for index in rows.size():
			var row: Array = rows[index]
			crowd.set_instance_transform(index, Transform3D(Basis.IDENTITY, row[0]))
			crowd.set_instance_color(index, (row[1] as Color).srgb_to_linear())
			# Which ones died is fixed, so a ride always wakes the same way.
			var dead := 1.0 if fposmod(sin(index * 12.9898 + rows.size()) * 43758.5453, 1.0) < 0.52 else 0.0
			crowd.set_instance_custom_data(index, Color(row[2], dead, row[3], 0))
		var lights := MultiMeshInstance3D.new()
		lights.name = "Bulbs"
		lights.multimesh = crowd
		lights.material_override = paint
		lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lights.extra_cull_margin = 2.0
		parent.add_child(lights)
	_bulb_parts.clear()


func set_power(value: float) -> void:
	power = clampf(value, 0.0, 1.0)
	for paint in _materials: paint.set_shader_parameter("power", power)


## Letters of a lit sign go dark with the bulbs while a cutscene cuts the power.
func dim_signs(follow: bool) -> void:
	var dark := DEAD_SIGN * (1.0 - smoothstep(0.0, CUT, power)) if follow else 0.0
	for words in _signs: words.modulate = _signs[words].darkened(dark)


func sign_letters(words: Label3D) -> void:
	_signs[words] = words.modulate


## Follows the sky: bulbs and self-light matter less by day.
func set_night(share: float) -> void:
	for paint in _materials:
		if paint.shader == BULB: paint.set_shader_parameter("night", share)
		elif paint.shader == BODY: paint.set_shader_parameter("power", power * lerpf(0.25, 1.0, share))


## Bulbs with (1) or without (0) any current. Over `seconds` they stutter on.
func set_lit(share: float, seconds := 0.0) -> void:
	_switch(_materials.filter(func(paint: ShaderMaterial) -> bool: return paint.shader == BULB), share, seconds)


func _switch(paints: Array, share: float, seconds: float) -> void:
	if _switching != null: _switching.kill()
	_switching = null
	var give := func(value: float) -> void:
		for paint: ShaderMaterial in paints: paint.set_shader_parameter("lit", value)
	if seconds <= 0.0 or not is_inside_tree():
		give.call(share)
		return
	_switching = create_tween()
	for step: Array in [[0.55, 0.12], [0.1, 0.1], [0.8, 0.14], [0.25, 0.08]]:
		_switching.tween_method(give, share * float(step[0]), share * float(step[0]), seconds * float(step[1]))
	_switching.tween_method(give, share * 0.4, share, seconds * 0.56)


func set_motion(on: bool) -> void:
	for paint in _materials:
		if paint.shader == BULB: paint.set_shader_parameter("motion", 1.0 if on else 0.0)


## Tell the paint where the ride's light is once the rig stands in the world.
func settle() -> void:
	for paint in _materials:
		if paint.shader == BODY: paint.set_shader_parameter("glow_from", global_transform * heart)
