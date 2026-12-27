extends RefCounted
## Loads fighter sheets (assets/combat/<id>.webp + .json) and answers "which
## cell shows this pose at this moment". A sheet that is missing or malformed
## falls back to a drawn silhouette, so a fight never fails for want of art.

const ROOT := "res://assets/combat/"
## Metres covered by one round of the walking pictures, measured from how far
## apart the shoes are drawn. Whoever rolls or floats has no entry: no shoe of
## theirs has to stay where it was put down.
const STRIDES := {"hero_night": 2.52, "usher": 1.4, "porter": 1.75, "ringmaster": 1.65, "presser": 1.0, "swan": 1.3, "clown": 2.1, "dummy": 1.4}
const ROLLING := 2.35
const Silhouette = preload("res://game/combat/stage/silhouette_sheet.gd")

class Sheet extends RefCounted:
	var id := ""
	var texture: Texture2D
	var cell := Vector2i(192, 192)
	var columns := 1
	var rows := 1
	var feet := Vector2(96, 184)
	var density := 96.0
	var poses: Dictionary = {}
	var faces := 1
	var drawn := false

	func has(pose: String) -> bool:
		return poses.has(pose)

	func size_m() -> Vector2:
		return Vector2(cell) / density

	## Cell as origin and size in UV.
	func rect(index: int) -> Vector4:
		var share := Vector2(1.0 / columns, 1.0 / rows)
		return Vector4(float(index % columns) * share.x, floorf(float(index) / columns) * share.y, share.x, share.y)

	func frames(pose: String) -> Array:
		return poses.get(pose, poses.get("idle", [0]))

	func at(pose: String, share: float) -> int:
		var list := frames(pose)
		return int(list[clampi(int(share * list.size()), 0, list.size() - 1)])

	func loop(pose: String, seconds: float, fps: float) -> int:
		var list := frames(pose)
		return int(list[int(seconds * fps) % list.size()])

	## The walking picture after `metres` of the way, forwards or backwards.
	func step(pose: String, metres: float) -> int:
		var list := frames(pose)
		return int(list[posmod(floori(metres / cycle() * list.size()), list.size())])

	func cycle() -> float:
		return float(STRIDES.get(id, ROLLING))

	## How far the soles must lag behind the body so that they stay on their spot
	## while one picture is shown; 0 in the middle of it.
	func lag(pose: String, metres: float) -> float:
		if not STRIDES.has(id): return 0.0
		var gone := metres / cycle() * frames(pose).size()
		return (0.5 - gone + floorf(gone)) * cycle() / frames(pose).size()

static var _cache: Dictionary = {}


static func sheet(id: String) -> Sheet:
	if not _cache.has(id): _cache[id] = _load(id)
	return _cache[id]


static func forget() -> void:
	_cache.clear()


static func paths(id: String) -> String:
	return ROOT + id + ".webp"


static func _load(id: String) -> Sheet:
	var data := _read(ROOT + id + ".json")
	var picture := paths(id)
	if not data.is_empty() and ResourceLoader.exists(picture):
		var texture := load(picture) as Texture2D
		var built := _build(id, texture, data) if texture != null else null
		if built != null: return built
		push_warning("Fighter sheet '%s' is malformed; drawing a silhouette instead." % id)
	return Silhouette.build(id, Sheet.new())


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func _build(id: String, texture: Texture2D, data: Dictionary) -> Sheet:
	var size: Variant = data.get("cell")
	var foot: Variant = data.get("feet")
	var table: Variant = data.get("poses")
	if not size is Array or size.size() != 2 or not foot is Array or foot.size() != 2 or not table is Dictionary or not table.has("idle"): return null
	var made := Sheet.new()
	made.id = id
	made.texture = texture
	made.cell = Vector2i(int(size[0]), int(size[1]))
	made.columns = maxi(1, int(data.get("columns", 1)))
	if made.cell.x <= 0 or made.cell.y <= 0 or texture.get_width() < made.cell.x * made.columns: return null
	# A trailing partial row would shift every UV, so rows come from the picture.
	made.rows = maxi(1, int(float(texture.get_height()) / made.cell.y))
	made.feet = Vector2(float(foot[0]), float(foot[1]))
	made.density = maxf(8.0, float(data.get("pixels_per_metre", 96)))
	made.faces = -1 if str(data.get("faces", "right")) == "left" else 1
	var last := made.columns * made.rows
	for pose: Variant in table:
		var list: Array = []
		if table[pose] is Array:
			for index: Variant in table[pose]:
				if typeof(index) in [TYPE_INT, TYPE_FLOAT] and int(index) >= 0 and int(index) < last: list.append(int(index))
		if not list.is_empty(): made.poses[str(pose)] = list
	return made if made.poses.has("idle") else null
