extends RefCounted
## Rigid scenic flats, cut from an atlas. One surface and one batch of
## contact shadows per level, independent of the number of pieces.
const Kit := preload("res://game/world/scenery_kit.gd")
const FINISH := preload("res://game/world/painted_set.gdshader")
const CINEMA := "res://assets/world/cinema-palace.webp"
const THEATRE := "res://assets/world/theatre-grotto.webp"
const CROPS := {
	"palace": Rect2(18, 6, 474, 496), "saloon": Rect2(530, 27, 475, 476),
	"castle": Rect2(1037, 5, 486, 498), "camera": Rect2(65, 529, 406, 475),
	"popcorn": Rect2(521, 524, 485, 480), "terrace": Rect2(1030, 522, 490, 480),
	"balcony": Rect2(58, 8, 429, 460), "organ": Rect2(536, 6, 465, 462),
	"crystal": Rect2(1030, 20, 487, 447), "mask": Rect2(4, 496, 549, 492),
	"mirror": Rect2(580, 506, 379, 490), "lanterns": Rect2(1003, 583, 498, 397),
}
const CORNERS := [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]
var _kit: Kit
var _paint: ShaderMaterial
var _tool := SurfaceTool.new()
var _count := 0


func _init(kit: Kit, path: String, underground := false) -> void:
	_kit = kit
	if not ResourceLoader.exists(path):
		push_warning("Missing scenic atlas " + path)
		return
	var atlas := load(path) as Texture2D
	if atlas == null or atlas.get_size() != Vector2(1536, 1024):
		push_error("Invalid scenic atlas " + path)
		return
	_paint = ShaderMaterial.new()
	_paint.shader = FINISH
	_paint.set_shader_parameter("atlas", atlas)
	_paint.set_shader_parameter("underground", underground)
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## Ground is the bottom centre. A vertical piece leaves stairs and the
## passage free in front of it, including when the camera moves.
func place(key: String, ground: Vector3, height: float, width := 0.0, yaw := 0.0, mirror := false, contact := true) -> void:
	if _paint == null or not CROPS.has(key) or height <= 0.0:
		return
	var crop: Rect2 = CROPS[key]
	if width <= 0.0:
		width = height * crop.size.aspect() * _kit.view_basis.y.y
	var rotation := Basis(Vector3.UP, yaw)
	for corner: Vector2 in CORNERS:
		var sample_point := Vector2(1.0 - corner.x if mirror else corner.x, corner.y)
		_tool.set_uv((crop.position + Vector2.ONE * 0.5 + sample_point * (crop.size - Vector2.ONE)) / Vector2(1536, 1024))
		_tool.set_normal(rotation.z)
		_tool.add_vertex(ground + rotation.x * (corner.x - 0.5) * width + Vector3.UP * (1.0 - corner.y) * height)
	_count += 1
	if not contact: return
	_kit.contact(ground, width * 1.12, minf(1.8, width * 0.52), rotation)


func finish(pivot: Node3D = null, label := "PaintedSet") -> void:
	if _count == 0: return
	var mesh: MeshInstance3D = _kit.world._mesh(_tool.commit(), Vector3.ZERO, _paint)
	mesh.name = label
	if pivot != null:
		mesh.reparent(pivot, false)
	# The scenery layer receives the ambient lighting and the same local
	# lamps as foliage, without projecting its own shadow across the paint.
	mesh.layers = _kit.world.SCENERY_RENDER_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_tool.clear()


func set_lamps(amount: float) -> void:
	if _paint: _paint.set_shader_parameter("lamps", clampf(amount, 0.0, 1.0))
