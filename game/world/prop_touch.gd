extends Node3D
## Everything standing on the island answers when the visitor brushes past it:
## trees let go of leaves, drums rock and ring, lamps stir up moths, boards
## wobble on their feet. Whoever builds a prop calls `PropTouch.add()` once; the
## table below says what each kind does. One batch of small painted bits serves
## the whole island and the node does nothing while nobody is moving.
##
## Rocking of merged trim happens in the shader (nudge.gdshaderinc); this node
## only reports how much the walker stirs things.

const Sounds := preload("res://game/audio/combat_audio.gd")
const BITS := preload("res://game/world/prop_bits.gdshader")
const STIR := &"snapland_stir"
const CELL := 4.0
const POOL := 96
## Seconds before the same thing answers again.
const REST := 2.4
## Seconds between any two sounds, so a hedge does not rattle like a drum roll.
const HUSH := 0.16
const STILL := 0.4
enum Bit { DUST, DROP, LEAF, SPARK, PAPER, MOTH }

## kind: [sound, loudness, bit, how many, colours, seconds, size, rocks at the crown]
const ANSWERS := {
	"oak": [&"step_dirt", 0.3, Bit.LEAF, 5, ["#5f8a4a", "#7d9c4d", "#43683f"], 1.9, 0.15, 0.0],
	"pine": [&"step_dirt", 0.3, Bit.LEAF, 4, ["#4f7a52", "#3b5f49"], 1.9, 0.12, 0.0],
	"palm": [&"step_dirt", 0.35, Bit.LEAF, 3, ["#7f9c48", "#b99a55"], 1.7, 0.18, 0.0],
	"ginkgo": [&"step_dirt", 0.3, Bit.LEAF, 8, ["#f0b83a", "#e09a2c", "#f6d26b"], 2.3, 0.15, 0.0],
	"shrub": [&"step_dirt", 0.35, Bit.LEAF, 5, ["#ef7d68", "#6f9250", "#f4efe0"], 1.4, 0.12, 0.0],
	"planter": [&"step_dirt", 0.25, Bit.LEAF, 4, ["#f2c14e", "#f4efe0", "#ef7d68"], 1.4, 0.11, 0.0],
	"withered": [&"step_dirt", 0.35, Bit.LEAF, 4, ["#8d7350", "#6e5c45"], 1.5, 0.13, 0.0],
	"rocks": [&"step_wet", 0.35, Bit.DROP, 6, ["#c4dbe2", "#eaf6f4"], 0.5, 0.07, 0.0],
	"lamp": [&"hit_metal", 0.0, Bit.MOTH, 5, ["#ffe7ab", "#fff6d8"], 2.6, 0.075, 0.03],
	"board": [&"step_wood", 0.6, Bit.DUST, 3, ["#cdb98d"], 0.6, 0.2, 0.11],
	"bench": [&"step_wood", 0.4, Bit.DUST, 2, ["#cdb98d"], 0.6, 0.16, 0.0],
	"drum": [&"step_metal", 0.8, Bit.DUST, 3, ["#9a7a5e"], 0.6, 0.18, 0.0],
	"crate": [&"step_wood", 0.6, Bit.DUST, 3, ["#a59376"], 0.6, 0.18, 0.0],
	"rubble": [&"step_stone", 0.5, Bit.DUST, 4, ["#8f8a7e"], 0.7, 0.2, 0.0],
	"tape": [&"step_dirt", 0.0, Bit.DUST, 0, ["#ffffff"], 0.5, 0.1, 0.0],
	"rail": [&"step_metal", 0.35, Bit.DUST, 0, ["#ffffff"], 0.5, 0.1, 0.0],
	"vent": [&"step_metal", 0.2, Bit.DUST, 4, ["#b9bcb6"], 0.9, 0.22, 0.0],
	"sign": [&"step_wood", 0.35, Bit.DUST, 2, ["#b7ab93"], 0.6, 0.15, 0.0],
	"screen": [&"ui_move", 0.0, Bit.SPARK, 5, ["#9fe8ff", "#ffffff"], 0.5, 0.06, 0.0],
	"cable": [&"ui_move", 0.0, Bit.SPARK, 6, ["#ffd08a", "#ffffff"], 0.5, 0.055, 0.0],
	"paper": [&"step_dirt", 0.3, Bit.PAPER, 5, ["#fff2c7", "#f2d9b0", "#e9b8a0"], 1.8, 0.16, 0.0],
	"ribbon": [&"step_dirt", 0.2, Bit.PAPER, 7, ["#e8705c", "#ffd08a", "#64b9bd"], 1.6, 0.11, 0.0],
	# What the districts are furnished with.
	"stand": [&"game_touch", 0.0, Bit.SPARK, 6, ["#ffd76a", "#fff6d8", "#ff9f7a"], 0.6, 0.075, 0.022],
	"stall": [&"game_touch", 0.0, Bit.SPARK, 5, ["#ffd76a", "#ffb36b"], 0.6, 0.07, 0.0],
	"metal": [&"step_metal", 0.6, Bit.DUST, 3, ["#8a7364", "#a08a72"], 0.6, 0.17, 0.0],
	"bell": [&"hit_metal", 0.1, Bit.SPARK, 3, ["#ffe7ab"], 0.4, 0.05, 0.0],
	"steam": [&"step_metal", 0.3, Bit.DUST, 6, ["#e3e8e6", "#c9d2d0"], 1.1, 0.26, 0.0],
	"glass": [&"pickup_part", 0.0, Bit.SPARK, 4, ["#dff6ff", "#ffffff"], 0.45, 0.05, 0.0],
	"dishes": [&"pickup_part", 0.0, Bit.DUST, 3, ["#e8d6c0"], 0.8, 0.14, 0.0],
	"syrup": [&"step_wet", 0.5, Bit.DROP, 7, ["#ff5b98", "#ff9cc2"], 0.6, 0.085, 0.0],
	"sweets": [&"step_wood", 0.5, Bit.PAPER, 6, ["#ff7fae", "#ffd0e0", "#fff2c7"], 1.4, 0.1, 0.0],
	"neon": [&"ui_move", 0.0, Bit.SPARK, 7, ["#ff62c0", "#62f0ff"], 0.5, 0.055, 0.0],
	"ember": [&"step_stone", 0.3, Bit.MOTH, 6, ["#ff6a3d", "#ffb36b"], 1.8, 0.055, 0.0],
	"plush": [&"step_dirt", 0.4, Bit.PAPER, 6, ["#f4efe0", "#e4d8c4"], 1.9, 0.15, 0.0],
	"blocks": [&"step_wood", 0.7, Bit.DUST, 3, ["#d9b25a"], 0.6, 0.16, 0.0],
	"spring": [&"step_metal", 0.5, Bit.SPARK, 6, ["#ffc13d", "#fff0b8"], 0.6, 0.06, 0.0],
	"drip": [&"step_wet", 0.4, Bit.DROP, 6, ["#5df5c0", "#c9ffe9"], 0.55, 0.07, 0.0],
	"spores": [&"step_dirt", 0.25, Bit.MOTH, 8, ["#5df5c0", "#b8ffe4"], 2.6, 0.065, 0.0],
	"glow": [&"ui_move", 0.0, Bit.SPARK, 4, ["#bff8ec", "#ffffff"], 0.5, 0.055, 0.0],
	"linen": [&"step_dirt", 0.35, Bit.DUST, 4, ["#eef2ee"], 1.1, 0.22, 0.0],
	"cases": [&"step_wood", 0.5, Bit.PAPER, 3, ["#efe6cf", "#d9c9a4"], 1.5, 0.14, 0.0],
	"rope": [&"step_wood", 0.4, Bit.PAPER, 3, ["#ff9d52", "#fff2dd"], 1.8, 0.13, 0.0],
	"flash": [&"ui_move", 0.0, Bit.SPARK, 8, ["#ffffff", "#ffe9b8"], 0.35, 0.09, 0.0],
	"film": [&"step_metal", 0.3, Bit.PAPER, 4, ["#4a4238", "#8a7a5c"], 1.6, 0.13, 0.0],
	"velvet": [&"step_dirt", 0.3, Bit.DUST, 4, ["#b3533f", "#d9886a"], 1.0, 0.18, 0.0],
}

class Spot:
	var kind: String
	var at: Vector3
	var reach: float
	## Height the bits start from.
	var height: float
	var body: Node3D
	## Where a solid body stands when nobody touches it.
	var rest: Transform3D
	var rested := false
	var asleep_until := -1.0
	var inside := false

var world: Node3D
var reduced_motion := false
## Things that have answered since the island was built, for tests.
var answered := 0
var _cells: Dictionary = {}
var _near: Array[Spot] = []
var _cell := Vector2i(1 << 20, 0)
var _bits: MultiMesh
var _paint: ShaderMaterial
var _next := 0
var _now := 0.0
var _awake_until := 0.0
var _quiet_until := 0.0
var _stir := 0.0
var _last := Vector3.INF
var _random := RandomNumberGenerator.new()


## Registers a prop standing at `at` in `owner_world`'s own space. `body` is the
## painted card to rock, for props that have one of their own.
static func add(owner_world: Node3D, kind: String, at: Vector3, reach := 1.1, height := 0.5, body: Node3D = null) -> void:
	var host: Node3D = owner_world.get("embedded_in") if owner_world.get("embedded_in") != null else owner_world
	var touch: Node3D = host.get("prop_touch")
	if touch == null: return
	touch._keep(kind, owner_world.to_global(at) if owner_world.is_inside_tree() else at, reach, height, body)


## Painted things on legs or posts: they never sway like leaves.
static func stands_stiff(kind: String) -> bool:
	return kind in ["lamp", "rocks"] or kind.begins_with("board_") or kind.begins_with("bench") or kind.begins_with("prop_")


## A plant or painted cut-out of the foliage atlases, by its name there.
static func foliage(owner_world: Node3D, kind: String, ground: Vector3, height: float, body: Node3D = null) -> void:
	var answer := kind
	if kind.begins_with("wild_"): answer = "withered"
	elif kind.begins_with("board_") or kind.begins_with("prop_"): answer = "board"
	elif kind.begins_with("bench"): answer = "bench"
	if not ANSWERS.has(answer): return
	# A crown hangs over a wider ring than a flower pot; a lamp's light is high up.
	var from: float = {"lamp": 0.72, "board": 0.1, "bench": 0.2, "rocks": 0.3}.get(answer, 0.62)
	add(owner_world, answer, ground, clampf(height * 0.42, 1.0, 1.9), height * from, body)


func _init() -> void:
	name = "PropTouch"
	top_level = true
	_paint = ShaderMaterial.new()
	_paint.shader = BITS
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	_bits = MultiMesh.new()
	_bits.transform_format = MultiMesh.TRANSFORM_3D
	_bits.use_colors = true
	_bits.use_custom_data = true
	_bits.mesh = card
	_bits.instance_count = POOL
	for index in POOL: _bits.set_instance_custom_data(index, Color(-100, 0, 1, 0))
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = _bits
	drawn.material_override = _paint
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The bits move in the shader, wherever the walker is.
	drawn.custom_aabb = AABB(Vector3(-400, -30, -400), Vector3(800, 80, 800))
	add_child(drawn)


func spot_count() -> int:
	var total := 0
	for cell: Vector2i in _cells: total += _cells[cell].size()
	return total


func _keep(kind: String, at: Vector3, reach: float, height: float, body: Node3D) -> void:
	if not ANSWERS.has(kind):
		push_warning("PropTouch: nothing says how '%s' answers" % kind)
		return
	var spot := Spot.new()
	spot.kind = kind
	spot.at = at
	spot.reach = reach
	spot.height = height
	spot.body = body
	var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
	if not _cells.has(cell): _cells[cell] = [] as Array[Spot]
	_cells[cell].append(spot)
	# A district that has just been built may be right beside the walker.
	_cell = Vector2i(1 << 20, 0)


func _process(delta: float) -> void:
	if world == null or not is_instance_valid(world.player): return
	advance(delta, world.player.global_position)


## One step; tests drive it directly.
func advance(delta: float, walker: Vector3) -> void:
	var speed := 0.0 if _last == Vector3.INF or delta <= 0.0 else walker.distance_to(_last) / delta
	# A cut to another place is not a walk.
	if speed > 30.0: speed = 0.0
	_last = walker
	var stir := 0.0 if reduced_motion else clampf(speed / 4.0, 0.0, 1.0)
	stir = maxf(stir, _stir - delta / STILL) if not reduced_motion else 0.0
	if not is_equal_approx(stir, _stir):
		_stir = stir
		RenderingServer.global_shader_parameter_set(STIR, _stir)
	_now += delta
	if _now < _awake_until: _paint.set_shader_parameter("now", _now)
	if speed < 0.2: return
	var cell := Vector2i(floori(walker.x / CELL), floori(walker.z / CELL))
	if cell != _cell:
		_cell = cell
		_near.clear()
		for x in range(-1, 2):
			for z in range(-1, 2): _near.append_array(_cells.get(cell + Vector2i(x, z), [] as Array[Spot]))
	for spot in _near:
		var flat := Vector2(walker.x - spot.at.x, walker.z - spot.at.z)
		var inside := flat.length() < spot.reach and absf(walker.y - spot.at.y) < 2.0
		if inside and not spot.inside and _now >= spot.asleep_until: _answer(spot, flat)
		spot.inside = inside


func _answer(spot: Spot, side: Vector2) -> void:
	answered += 1
	spot.asleep_until = _now + REST
	var says: Array = ANSWERS[spot.kind]
	if float(says[1]) > 0.0 and _now >= _quiet_until:
		_quiet_until = _now + HUSH
		var sounds := Sounds.of(self)
		if sounds != null: sounds.play(says[0], spot.at, says[1])
	if reduced_motion: return
	var away := -side.normalized() if side.length() > 0.05 else Vector2.RIGHT
	for index in int(says[3]):
		_throw(spot, says, away)
	if float(says[7]) > 0.0 and is_instance_valid(spot.body): _rock(spot, says[7], away.x)


func _throw(spot: Spot, says: Array, away: Vector2) -> void:
	var bit: int = says[2]
	var colours: Array = says[4]
	var from := spot.at + Vector3(_random.randf_range(-0.35, 0.35), spot.height * _random.randf_range(0.75, 1.1), _random.randf_range(0.0, 0.35))
	var drift := Vector3(away.x, 0, away.y) * _random.randf_range(0.15, 0.6)
	match bit:
		Bit.LEAF, Bit.PAPER: drift += Vector3(_random.randf_range(-0.5, 0.5), _random.randf_range(0.2, 0.9), _random.randf_range(-0.2, 0.5))
		Bit.DROP, Bit.SPARK: drift += Vector3(_random.randf_range(-0.7, 0.7), _random.randf_range(1.0, 2.0), _random.randf_range(-0.4, 0.4))
		Bit.MOTH: drift = Vector3(_random.randf_range(-0.4, 0.4), _random.randf_range(-0.1, 0.25), _random.randf_range(-0.2, 0.2))
	var life: float = says[5] * _random.randf_range(0.75, 1.15)
	var size: float = says[6] * _random.randf_range(0.75, 1.2)
	_bits.set_instance_transform(_next, Transform3D(Basis(Vector3(size, 0, 0), Vector3(0, 1, 0), drift), from))
	_bits.set_instance_color(_next, Color(str(colours[_random.randi() % colours.size()])))
	# The floor under the prop goes along, so leaves settle instead of sinking.
	_bits.set_instance_custom_data(_next, Color(_now, float(bit) + clampf((from.y - spot.at.y) / 16.0, 0.0, 0.9), life, _random.randf()))
	_next = (_next + 1) % POOL
	_awake_until = maxf(_awake_until, _now + life + 0.1)


## A stiff board on its feet: over, back, and settling.
func _rock(spot: Spot, crown: float, side: float) -> void:
	var paint := (spot.body as GeometryInstance3D).material_override as ShaderMaterial
	if paint != null and not paint.shader.get_shader_uniform_list().any(func(entry: Dictionary) -> bool: return entry.name == "lean"): paint = null
	# A tween only finds a uniform that has been set once.
	if paint != null and paint.get_shader_parameter("lean") == null: paint.set_shader_parameter("lean", 0.0)
	var way := 1.0 if side >= 0.0 else -1.0
	if paint == null and not spot.rested:
		spot.rested = true
		spot.rest = spot.body.transform
	var swing := create_tween()
	var from := 0.0
	for step: Array in [[1.0, 0.11], [-0.6, 0.17], [0.32, 0.15], [-0.14, 0.13], [0.0, 0.12]]:
		var to := crown * way * float(step[0])
		# A painted card leans in its shader, a solid thing about its own feet.
		if paint != null: swing.tween_property(paint, "shader_parameter/lean", to, step[1]).set_trans(Tween.TRANS_SINE)
		else: swing.tween_method(_lean.bind(spot), from, to, step[1]).set_trans(Tween.TRANS_SINE)
		from = to


func _lean(angle: float, spot: Spot) -> void:
	if not is_instance_valid(spot.body): return
	var foot: Vector3 = (spot.body.get_parent() as Node3D).to_local(spot.at)
	spot.body.transform = Transform3D(Basis.IDENTITY, foot) * Transform3D(Basis(Vector3.BACK, -angle), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -foot) * spot.rest


func apply_motion(reduced: bool) -> void:
	reduced_motion = reduced
	if reduced:
		_stir = 0.0
		RenderingServer.global_shader_parameter_set(STIR, 0.0)
		for index in POOL: _bits.set_instance_custom_data(index, Color(-100, 0, 1, 0))


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(STIR, 0.0)
