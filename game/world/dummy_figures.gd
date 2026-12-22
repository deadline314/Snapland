extends RefCounted
## The people the cameras practise on: printed cardboard with the faces left blank,
## and crash-test dummies in lost clothes. Every figure of one kind is an instance
## of one mesh; the ones on their feet turn after the walker in the shader.

const Kit := preload("res://game/world/scenery_kit.gd")
const Pictures := preload("res://game/world/picture_batch.gd")
const SHADER := preload("res://game/world/figure_turn.gdshader")
const CLOTHES: Array[Color] = [Color("#6d3a35"), Color("#4d565c"), Color("#6f6a5c"), Color("#3f4d57"), Color("#7a6f58"), Color("#55464a"), Color("#80766c")]
const BOARD := Color("#6d5438")
const BLANK := Color("#cfd2cd")
const PLASTIC := Color("#b9b19c")
const JOINT := Color("#33383a")
## Vertex alphas the shader swaps for the instance's clothes.
const CLOTH := Color(1, 1, 1, 0.5)
const CLOTH_DARK := Color(1, 1, 1, 0.25)

var material: ShaderMaterial
var _kit: Kit
var _sets: Dictionary = {}


func _init(kit: Kit) -> void:
	_kit = kit
	material = ShaderMaterial.new()
	material.shader = SHADER
	kit.world.component_motion.register_shader(material)


## Head and shoulders for a seat; `at` is the bottom of the board.
func bust(at: Vector3, height: float, yaw: float, seed_index: int) -> void:
	_add("bust", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height), at), seed_index, 1.0)


func standee(at: Vector3, height: float, yaw: float, seed_index: int) -> void:
	_add("standee", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height), at), seed_index, 1.0)
	_kit.contact(at, 0.8, 0.6)


func lying(at: Vector3, height: float, yaw: float, seed_index: int) -> void:
	_add("standee", Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * height), at + Basis(Vector3.UP, yaw) * Vector3(0, 0, height * 0.5)), seed_index, 0.0)


func dummy(at: Vector3, size: float, yaw: float, seed_index: int, swivel := 0.8) -> void:
	_add("dummy", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at), seed_index, swivel)


func _add(kind: String, pose: Transform3D, seed_index: int, swivel: float) -> void:
	if not _sets.has(kind): _sets[kind] = {"poses": [] as Array[Transform3D], "customs": [] as Array[Color], "paints": [] as Array[Color]}
	_sets[kind].poses.append(pose)
	_sets[kind].paints.append(Color.WHITE)
	_sets[kind].customs.append(Color(CLOTHES[posmod(seed_index, CLOTHES.size())].srgb_to_linear(), swivel))


func finish(label: String) -> void:
	for kind: String in _sets:
		var mesh: ArrayMesh = {"bust": bust_mesh, "standee": standee_mesh, "dummy": dummy_mesh}[kind].call()
		Pictures.multi(_kit.world, mesh, _sets[kind].poses, _sets[kind].paints, _sets[kind].customs, material, "%s_%s" % [label, kind])
	_kit.world.material_cache["figures:%s" % label] = material


# --- Meshes, one unit tall unless said ----------------------------------------------

static func _disc(sculpt: Kit.Sculpt, center: Vector3, radius: float, depth: float, paint: Color, squash := 1.0) -> void:
	sculpt.tube(center, radius, radius, depth, paint, 12, Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(squash, 1, 1)))


## The blank oval every printed face was replaced with, and its aiming cross.
static func _blank_face(sculpt: Kit.Sculpt, center: Vector3, radius: float) -> void:
	_disc(sculpt, center, radius, 0.012, BLANK, 0.8)
	sculpt.box(center + Vector3(0, 0, 0.008), Vector3(radius * 1.0, 0.012, 0.004), JOINT)
	sculpt.box(center + Vector3(0, 0, 0.008), Vector3(0.012, radius * 1.1, 0.004), JOINT)


static func _shoulders(sculpt: Kit.Sculpt, foot: float, top: float, half_foot: float, half_top: float, z: float, paint: Color) -> void:
	sculpt.quad(Vector3(-half_foot, foot, z), Vector3(-half_top, top, z), Vector3(half_top, top, z), Vector3(half_foot, foot, z), paint)


static func bust_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	# The board, cut a finger's width outside the print.
	_disc(sculpt, Vector3(0, 0.79, 0), 0.19, 0.03, BOARD)
	sculpt.box(Vector3(0, 0.27, 0), Vector3(0.66, 0.54, 0.03), BOARD)
	sculpt.box(Vector3(0, 0.58, 0), Vector3(0.36, 0.14, 0.03), BOARD)
	_shoulders(sculpt, 0.0, 0.5, 0.31, 0.27, 0.017, CLOTH)
	_shoulders(sculpt, 0.5, 0.6, 0.26, 0.1, 0.017, CLOTH)
	_shoulders(sculpt, 0.0, 0.46, 0.05, 0.03, 0.019, CLOTH_DARK)
	_disc(sculpt, Vector3(0, 0.8, 0.012), 0.165, 0.014, CLOTH_DARK)
	_blank_face(sculpt, Vector3(0, 0.77, 0.022), 0.135)
	return sculpt.mesh()


static func standee_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	_disc(sculpt, Vector3(0, 0.89, 0), 0.105, 0.016, BOARD)
	sculpt.box(Vector3(0, 0.62, 0), Vector3(0.36, 0.38, 0.016), BOARD)
	sculpt.box(Vector3(0, 0.24, 0), Vector3(0.28, 0.42, 0.016), BOARD)
	_shoulders(sculpt, 0.44, 0.76, 0.14, 0.17, 0.01, CLOTH)
	_shoulders(sculpt, 0.76, 0.81, 0.17, 0.05, 0.01, CLOTH)
	for side: float in [-1.0, 1.0]:
		sculpt.box(Vector3(side * 0.066, 0.24, 0.004), Vector3(0.11, 0.4, 0.014), CLOTH_DARK)
		sculpt.box(Vector3(side * 0.07, 0.035, 0.005), Vector3(0.12, 0.05, 0.016), JOINT)
	_disc(sculpt, Vector3(0, 0.895, 0.007), 0.092, 0.01, CLOTH_DARK)
	_blank_face(sculpt, Vector3(0, 0.88, 0.014), 0.075)
	# The prop that keeps it on its feet.
	sculpt.box(Vector3(0, 0.02, 0), Vector3(0.34, 0.04, 0.26), BOARD.darkened(0.3))
	sculpt.box(Vector3(0, 0.24, -0.09), Vector3(0.04, 0.5, 0.02), BOARD.darkened(0.2), Basis(Vector3.RIGHT, 0.34))
	return sculpt.mesh()


## Life size (1.75 m), feet at the origin.
static func dummy_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	draw_dummy(sculpt, Transform3D.IDENTITY)
	return sculpt.mesh()


## The same dummy hanging by its harness: the origin is between its shoulders,
## where the rope is hooked, and the rope runs up from there.
static func hung_mesh() -> ArrayMesh:
	var sculpt := Kit.Sculpt.new()
	draw_dummy(sculpt, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, -1.5, 0)))
	sculpt.box(Vector3(0, 1.0, -0.04), Vector3(0.035, 2.0, 0.035), JOINT)
	for strap: float in [-1.0, 1.0]: sculpt.box(Vector3(strap * 0.11, -0.16, 0.02), Vector3(0.05, 0.4, 0.4), Color("#a88a34"))
	sculpt.box(Vector3(0, -0.36, 0.0), Vector3(0.4, 0.06, 0.4), Color("#a88a34"))
	return sculpt.mesh()


## Draws one into another mesh. Given `clothes`, it wears them outright instead of
## leaving them to the instance.
static func draw_dummy(sculpt: Kit.Sculpt, frame: Transform3D, clothes := Color.TRANSPARENT) -> void:
	sculpt.frame = frame
	var cloth := CLOTH if clothes.a == 0.0 else clothes
	var dark := CLOTH_DARK if clothes.a == 0.0 else clothes.darkened(0.4)
	for side: float in [-1.0, 1.0]:
		sculpt.box(Vector3(side * 0.11, 0.04, 0.05), Vector3(0.12, 0.08, 0.27), JOINT)
		sculpt.tube(Vector3(side * 0.11, 0.28, 0), 0.055, 0.07, 0.42, PLASTIC, 7)
		sculpt.ball(Vector3(side * 0.11, 0.5, 0.01), 0.075, JOINT, Color.TRANSPARENT, 7, 4)
		sculpt.tube(Vector3(side * 0.1, 0.73, 0), 0.085, 0.105, 0.42, dark, 7)
		# Arms hang a little out, one bent as if it were about to wave.
		var lift := 0.5 if side > 0.0 else 0.0
		var shoulder := Vector3(side * 0.24, 1.36, 0)
		var elbow := shoulder + Vector3(side * 0.09, -0.3, 0.02)
		var hand := elbow + (Vector3(side * 0.05, -0.27, 0.05) if lift == 0.0 else Vector3(side * 0.08, 0.2, 0.2))
		_limb(sculpt, shoulder, elbow, 0.062, cloth)
		_limb(sculpt, elbow, hand, 0.045, PLASTIC)
		sculpt.ball(shoulder, 0.085, cloth, Color.TRANSPARENT, 7, 4)
		sculpt.ball(elbow, 0.055, JOINT, Color.TRANSPARENT, 6, 3)
		sculpt.ball(hand, 0.055, PLASTIC, Color.TRANSPARENT, 6, 3)
	sculpt.tube(Vector3(0, 1.0, 0), 0.17, 0.16, 0.2, dark, 9)
	sculpt.tube(Vector3(0, 1.24, 0), 0.165, 0.215, 0.36, cloth, 9)
	sculpt.tube(Vector3(0, 1.44, 0), 0.05, 0.05, 0.1, JOINT, 6)
	sculpt.ball(Vector3(0, 1.61, 0), 0.15, PLASTIC, Color.TRANSPARENT, 10, 6, 1.18)
	_disc(sculpt, Vector3(0, 1.61, 0.13), 0.1, 0.05, BLANK, 0.8)
	sculpt.box(Vector3(0, 1.61, 0.158), Vector3(0.12, 0.014, 0.006), JOINT)
	sculpt.box(Vector3(0, 1.61, 0.158), Vector3(0.014, 0.15, 0.006), JOINT)
	sculpt.frame = Transform3D.IDENTITY


static func _limb(sculpt: Kit.Sculpt, from: Vector3, to: Vector3, radius: float, paint: Color) -> void:
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	sculpt.tube((from + to) * 0.5, radius, radius, from.distance_to(to), paint, 6, Basis(side, up, side.cross(up)))
