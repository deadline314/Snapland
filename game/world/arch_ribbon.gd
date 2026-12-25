extends Node3D
## The avenue arch and what 小角 did to it: a scanning lens on the beam that reads
## everybody's number, and, once his request is done, a ribbon tied over it. The lens
## is always there; this node is the ribbon, shown and hidden by StoryLandmarks.
const Kit := preload("res://game/world/scenery_kit.gd")
const CLOTH := preload("res://game/world/painted_finish.gdshader")
const SHEET := preload("res://assets/world/arch-ribbon.webp")
const ARCH := "迎賓大道"

## The lens from the foot of the arch: its mount on the beam, and how far it looks down.
const LENS := Vector3(-2.75, 3.2, 0.35)
const LOOK_DOWN := 0.12
const GLASS := 0.17
const EYE := Color("#ff4a38")
## The two ribbons, one above the other on the sheet.
const CORAL := 0
const MUSTARD := 1
## Pieces of ribbon along one picture of it, and across its width.
const ALONG := 4
const ACROSS := 4
## A picture of the ribbon is this many times as long as the ribbon is wide.
const PICTURE := 2.0


## Middle of the glass, and the way it looks.
static func eye() -> Transform3D:
	var look := Basis(Vector3.RIGHT, LOOK_DOWN)
	return Transform3D(look, LENS + look * Vector3(0, 0, 0.56))


## Mounts the lens and ties the ribbon, still hidden. Called while the arch is being
## built, so both fade with it when somebody walks behind.
static func hang(world: Node3D, foot: Vector3) -> Node3D:
	_mount(world, foot)
	var made: Node3D = new()
	made.name = "ImpRibbonGarland"
	made._tie(world, foot)
	made.visible = false
	return made


static func _mount(world: Node3D, foot: Vector3) -> void:
	var body := Kit.Sculpt.new()
	body.frame = Transform3D(Basis.IDENTITY, foot + LENS)
	body.box(Vector3(0, 0, 0.03), Vector3(0.6, 0.5, 0.08), Color("#8a6a3c"))
	for x: float in [-0.23, 0.23]:
		for y: float in [-0.18, 0.18]: body.ball(Vector3(x, y, 0.08), 0.03, Color("#d8b066"), Color.TRANSPARENT, 6, 4)
	body.box(Vector3(0, 0.02, 0.12), Vector3(0.16, 0.2, 0.16), Color("#39444c"))
	body.frame = Transform3D(Basis(Vector3.RIGHT, LOOK_DOWN), foot + LENS)
	body.box(Vector3(0, 0, 0.29), Vector3(0.46, 0.38, 0.28), Color("#cfc4a8"))
	body.box(Vector3(0, -0.13, 0.29), Vector3(0.48, 0.08, 0.3), Color("#b8564a"))
	body.box(Vector3(0, 0.22, 0.27), Vector3(0.54, 0.05, 0.36), Color("#5f6f72"), Basis(Vector3.RIGHT, 0.08))
	for x: float in [-0.25, 0.25]: body.box(Vector3(x, 0.02, 0.29), Vector3(0.05, 0.2, 0.18), Color("#39444c"))
	var ahead := Basis(Vector3.RIGHT, PI * 0.5)
	body.tube(Vector3(0, 0, 0.47), 0.21, 0.19, 0.12, Color("#a5803f"), 16, ahead)
	body.tube(Vector3(0, 0, 0.54), GLASS, GLASS, 0.03, Color("#14222a"), 16, ahead)
	body.tube(Vector3(0, 0, 0.55), 0.11, 0.11, 0.025, Color("#27414a"), 14, ahead)
	body.ball(Vector3(-0.07, 0.08, 0.555), 0.028, Color("#dff3f2"), Color.TRANSPARENT, 6, 4)
	world._mesh(body.mesh(), Vector3.ZERO, world._vertex_color_material("scenery-detail")).name = "ArchScanner"


func _tie(world: Node3D, foot: Vector3) -> void:
	world.add_child(self)
	position = foot
	var cloth := ShaderMaterial.new()
	cloth.shader = CLOTH
	cloth.set_shader_parameter("illustrated", true)
	cloth.set_shader_parameter("illustration", SHEET)
	cloth.set_shader_parameter("wear", 0.0)
	cloth.set_shader_parameter("surface_roughness", 0.62)
	cloth.set_shader_parameter("light_fill", 0.08)
	var glass := eye()
	var out := glass.basis.z
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Down over the housing, from behind its hood to under its chin, so that nothing
	# of the glass looks out.
	var over: Array = []
	for step in 13:
		var turn := lerpf(2.1, -2.1, step / 12.0)
		var way := glass.basis * Vector3(0, sin(turn), cos(turn))
		over.append([glass.origin - out * 0.28 + glass.basis * Vector3(0, sin(turn) * 0.33, cos(turn) * 0.33), way, 1.0])
	_strip(tool, over, 0.6, CORAL, 0.05)
	var knot := glass.origin + out * 0.13
	for side: float in [-1.0, 1.0]: _loop(tool, knot, glass.basis, side)
	var ring: Array = []
	for step in 9:
		var turn := lerpf(PI, -PI, step / 8.0)
		var way := glass.basis * Vector3(0, sin(turn), cos(turn))
		ring.append([knot + out * 0.02 + way * 0.13, way, 1.0])
	_strip(tool, ring, 0.17, MUSTARD, 0.06)
	# Swags under the beam. The last one ends in a turn round the beam's edge.
	_swag(tool, Vector3(-3.78, 3.0, 0.42), knot - out * 0.1 + Vector3(-0.1, 0, 0), 0.16, CORAL)
	_swag(tool, knot - out * 0.1 + Vector3(0.1, 0, 0), Vector3(0.1, 2.98, 0.72), 0.5, CORAL)
	_swag(tool, Vector3(0.05, 2.98, 0.74), Vector3(3.3, 3.0, 0.46), 0.55, MUSTARD)
	_wind(tool, Vector3(-4, 0, 0), 2.86, 1.3, 2.4)
	_keep(world, tool, foot, cloth).name = "Ribbon"
	var tails := SurfaceTool.new()
	tails.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var hang_down: Array = []
		for step in 9:
			var share := step / 8.0
			hang_down.append([Vector3(side * (0.05 + 0.24 * sin(share * 2.2)), -0.96 * share, 0.05 + 0.05 * sin(share * 7.0 + side)), Vector3(side * 0.35 * cos(share * 6.0), 0.15, 1), 0.75 + 0.35 * share])
		_strip(tails, hang_down, 0.21, CORAL if side < 0.0 else MUSTARD, 0.05, 0.1)
	var loose := _keep(world, tails, foot + knot, cloth)
	loose.name = "Tails"
	world.component_motion.register_component(loose, "flag", 1.3)


## One loop of the bow: out from the knot in front and back behind, widest at the bend.
static func _loop(tool: SurfaceTool, knot: Vector3, look: Basis, side: float) -> void:
	var rows: Array = []
	for step in 13:
		var share := step / 12.0
		var out := sin(PI * share)
		var deep := 0.15 * sin(TAU * share)
		var at := Vector3(side * 0.5 * out, 0.07 * out, deep + 0.03)
		# Outward is away from the middle of the loop: ahead on the way out, back on the way home.
		var away := Vector3(side * (0.25 + smoothstep(0.35, 0.5, share) * (1.0 - smoothstep(0.5, 0.65, share)) * 2.0), 0.0, 1.0 if share < 0.5 else -1.0)
		rows.append([knot + look * at, look * away, 0.42 + 0.58 * out])
	_strip(tool, rows, 0.4, CORAL, 0.05)


static func _swag(tool: SurfaceTool, from: Vector3, to: Vector3, sag: float, row: int) -> void:
	var rows: Array = []
	for step in 17:
		var share := step / 16.0
		var fall := sin(PI * share)
		rows.append([from.lerp(to, share) - Vector3(0, sag * fall, 0) + Vector3(0, 0, 0.08 * fall), Vector3(0, 0.35 + 0.55 * sin(share * 9.0), 1), 0.72 + 0.28 * fall])
	_strip(tool, rows, 0.27, row, 0.05)


## Round a post, from the top down.
static func _wind(tool: SurfaceTool, foot: Vector3, from: float, to: float, turns: float) -> void:
	var rows: Array = []
	var steps := int(turns * 20.0)
	for step in steps + 1:
		var share := float(step) / steps
		var turn := PI * 0.5 - TAU * turns * share
		var way := Vector2(cos(turn), sin(turn))
		# A square with soft corners just outside the post.
		var at := Vector2(signf(way.x) * pow(absf(way.x), 0.35) * 0.3, signf(way.y) * pow(absf(way.y), 0.35) * 0.35)
		rows.append([foot + Vector3(at.x, lerpf(from, to, share), at.y), Vector3(way.x, 0.0, way.y), 1.0])
	_strip(tool, rows, 0.24, MUSTARD, 0.02)


## A ribbon along `rows` of [point, outward, share of the width]. It bulges a little
## across, is seen from both sides, and carries whole pictures of the sheet's `row`.
## `notch` cuts its end into a swallowtail that deep.
static func _strip(tool: SurfaceTool, rows: Array, width: float, row: int, crown: float, notch := 0.0) -> void:
	var lengths: Array[float] = [0.0]
	for index in range(1, rows.size()): lengths.append(lengths[-1] + (rows[index][0] as Vector3).distance_to(rows[index - 1][0]))
	var total: float = lengths[-1]
	var count := maxi(3, roundi(total / (width * PICTURE) * ALONG))
	var points: Array[Vector3] = []
	var ways: Array[Vector3] = []
	var widths: Array[float] = []
	var at := 0
	for index in count + 1:
		var want := total * index / count
		while at < rows.size() - 2 and lengths[at + 1] < want: at += 1
		var share := clampf((want - lengths[at]) / maxf(lengths[at + 1] - lengths[at], 0.0001), 0.0, 1.0)
		points.append((rows[at][0] as Vector3).lerp(rows[at + 1][0], share))
		ways.append((rows[at][1] as Vector3).normalized().lerp((rows[at + 1][1] as Vector3).normalized(), share).normalized())
		widths.append(lerpf(rows[at][2], rows[at + 1][2], share) * width)
	var grid: Array = []
	for index in count + 1:
		var along := (points[mini(index + 1, count)] - points[maxi(index - 1, 0)]).normalized()
		var across := along.cross(ways[index]).normalized()
		var out := across.cross(along).normalized()
		var line: Array = []
		for column in ACROSS + 1:
			var v := column / float(ACROSS) * 2.0 - 1.0
			var cut := along * notch * (1.0 - absf(v)) if index == count else Vector3.ZERO
			# Two soft pleats run along the cloth.
			var pleat := crown * (1.0 - v * v) + crown * 0.35 * cos(v * 6.0)
			line.append([points[index] + across * v * widths[index] * 0.5 + out * pleat - cut, (out + across * (v * crown * 4.0 / width + crown * 2.1 / width * sin(v * 6.0))).normalized()])
		grid.append(line)
	for index in count:
		for column in ACROSS:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				_corner(tool, grid, index, column, corner, row, 1.0)
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				_corner(tool, grid, index, column, corner, row, -1.0)


static func _corner(tool: SurfaceTool, grid: Array, index: int, column: int, corner: Vector2i, row: int, face: float) -> void:
	var spot: Array = grid[index + corner.x][column + corner.y]
	var u := (index % ALONG + corner.x) / float(ALONG)
	var v := (column + corner.y) / float(ACROSS)
	# Stay off the edges of the picture: the two ribbons lie next to each other.
	tool.set_uv(Vector2(lerpf(0.01, 0.99, u), (row + lerpf(0.03, 0.97, v)) * 0.5))
	tool.set_normal(spot[1] * face)
	tool.add_vertex(spot[0])


func _keep(world: Node3D, tool: SurfaceTool, at: Vector3, cloth: Material) -> MeshInstance3D:
	var made: MeshInstance3D = world._mesh(tool.commit(), at, cloth)
	made.reparent(self)
	return made
