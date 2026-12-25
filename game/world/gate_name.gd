extends "res://game/rides/ride_rig.gd"
## The name over the main gate: the title's eight sticker pictures, stuck on a board
## by hand, a little crooked, with a row of bulbs above and below them. The pictures
## are drawn by the title itself (TitleName), for the same part of the day and with
## the player's own look, and photographed once each time either of them changes.
const ENAMEL := preload("res://game/world/painted_finish.gdshader")
const NAME := "SNAPLAND"

const PITCH := 0.77
const CARD := Vector2(0.75, 0.86)
## Middle of the board, from the foot of the gate.
const AT := Vector3(0, 3.22, 0.68)
const BOARD := Vector3(6.44, 1.06, 0.1)
## How much of the pictures' own colour shines, by day and with every lamp on.
const BY_DAY := 0.1
const BY_NIGHT := 0.42
## Nobody sees the gate from farther away, so its pictures can wait.
const SEEN := 60.0
const SQUARES := 5

var _world: Node3D
var _paint: ShaderMaterial
var _cards: MeshInstance3D
var _booth: SubViewport
var _sheet: Control
var _printed := ImageTexture.new()
var _wanted := "noon"
var _due := true


## Called while the gate is being built, so the name fades with it when somebody
## walks behind.
static func hang(world: Node3D, foot: Vector3) -> Node3D:
	var made: Node3D = new()
	made.name = "GateName"
	made.position = foot
	made._world = world
	world.add_child(made)
	made.assemble()
	return made


func _shape() -> void:
	power = 1.0
	var middle := position + AT
	var plank: MeshInstance3D = _world._box(middle, BOARD, Color.WHITE)
	plank.name = "GateNameBoard"
	_world._set_registered_surface(plank, _world._coastal_surface(1, 1.1, Color("#6f4c36")))
	var frame := Kit.Sculpt.new()
	for y: float in [-1.0, 1.0]: frame.box(middle + Vector3(0, y * (BOARD.y * 0.5 + 0.05), 0.02), Vector3(BOARD.x + 0.26, 0.13, 0.17), Color.WHITE)
	for x: float in [-1.0, 1.0]: frame.box(middle + Vector3(x * (BOARD.x * 0.5 + 0.06), 0, 0.01), Vector3(0.14, BOARD.y, 0.15), Color.WHITE)
	_world._mesh(frame.mesh(), Vector3.ZERO, _world._coastal_surface(1, 1.2, Color("#c99a68"))).name = "GateNameFrame"
	_stick(middle)
	_booth = SubViewport.new()
	_booth.name = "Pictures"
	_booth.disable_3d = true
	_booth.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_booth)
	# Loaded here and not above: the title needs the save, which is not there yet when
	# a test or a tool only reads this script.
	_sheet = load("res://game/world/gate_name_sheet.gd").new()
	_booth.size = Vector2i(_sheet.PAPER * Vector2(NAME.length(), 1))
	_booth.add_child(_sheet)
	var spots := rim()
	for index in spots.size(): bulb(self, spots[index], WARM, 2.0 * index / spots.size(), 0.27)


## Where the bulbs sit: along the frame in front of the board, clear of the eaves.
static func rim() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var half := Vector2(BOARD.x * 0.5, BOARD.y * 0.5 + 0.05)
	for index in 15: spots.append(AT + Vector3(lerpf(-half.x, half.x, (index + 0.5) / 15.0), half.y, 0.15))
	for y: float in [0.2, -0.2]: spots.append(AT + Vector3(half.x + 0.06, y, 0.13))
	for index in 15: spots.append(AT + Vector3(lerpf(half.x, -half.x, (index + 0.5) / 15.0), -half.y, 0.15))
	for y: float in [-0.2, 0.2]: spots.append(AT + Vector3(-half.x - 0.06, y, 0.13))
	return spots


## Eight paper cards. Each has its own tilt, and a corner that came loose.
func _stick(middle: Vector3) -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = ENAMEL
	_paint.set_shader_parameter("illustrated", true)
	_paint.set_shader_parameter("wear", 0.0)
	_paint.set_shader_parameter("surface_roughness", 0.55)
	_paint.set_shader_parameter("light_fill", BY_DAY)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in NAME.length():
		var turn := Basis(Vector3.BACK, 0.075 * sin(index * 2.6 + 0.7))
		var at := middle + Vector3((index - 3.5) * PITCH, 0.045 * sin(index * 4.3 + 1.0), BOARD.z * 0.5 + 0.014 + 0.01 * (index % 2))
		var loose := Vector2(1.0 if index % 3 == 0 else 0.0, 1.0 if index % 2 == 0 else 0.0)
		var lift := 0.05 + 0.035 * (index % 3)
		for step in SQUARES * SQUARES:
			var cell := Vector2(step % SQUARES, step / SQUARES)
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var uv := (cell + corner) / SQUARES
				# The bend grows toward the loose corner, so the paper turns to the light there.
				var bend := maxf(0.0, 1.0 - uv.distance_to(loose) * 1.5)
				var lean := (loose - uv).normalized() * bend * lift * 6.0 if bend > 0.0 and uv != loose else Vector2.ZERO
				tool.set_normal(turn * Vector3(-lean.x, lean.y, 1.0).normalized())
				tool.set_uv(Vector2((index + uv.x) / NAME.length(), uv.y))
				tool.add_vertex(at + turn * Vector3((uv.x - 0.5) * CARD.x, (0.5 - uv.y) * CARD.y, bend * bend * lift))
	_cards = _world._mesh(tool.commit(), Vector3.ZERO, _paint)
	_cards.name = "GateNameStickers"


## The pictures of another part of the day.
func show_phase(phase: String) -> void:
	if _wanted == phase: return
	_wanted = phase
	retake()


## The pictures are taken again the next time somebody is near.
func retake() -> void:
	_due = true
	set_process(true)


## The bulbs light the paper too: by night the name is what one sees first.
func set_night(share: float) -> void:
	super(share)
	_shine(share * power)


func set_power(value: float) -> void:
	super(value)
	if _paint != null: _shine(power)


func _shine(share: float) -> void:
	# The gate keeps a copy of the paint of its own for walking behind it.
	for paint: Material in [_paint, _cards.material_override if is_instance_valid(_cards) else null]:
		if paint is ShaderMaterial: paint.set_shader_parameter("light_fill", lerpf(BY_DAY, BY_NIGHT, smoothstep(0.25, 0.9, share)))


func _process(_delta: float) -> void:
	if not _due:
		set_process(false)
		return
	if DisplayServer.get_name() == "headless" or not is_instance_valid(_world.player): return
	if _world.attention_spot().distance_to(global_position) > SEEN: return
	_due = false
	_take()


func _take() -> void:
	_sheet.phase = _wanted
	_sheet.queue_redraw()
	_booth.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var picture := _booth.get_texture().get_image()
	if picture == null or picture.is_empty(): return
	picture.generate_mipmaps()
	if _printed.get_width() > 0:
		_printed.update(picture)
		return
	_printed.set_image(picture)
	for paint: ShaderMaterial in [_paint, _cards.material_override]: paint.set_shader_parameter("illustration", _printed)
