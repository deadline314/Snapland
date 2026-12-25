extends RefCounted
## Pure fabric overlays. Originals remain the source of body/head attachment.
## The entire family is validated before any one cel may be displayed.
const MANIFEST_PATH := "res://assets/characters/rainvest-v1/manifest.json"
const OUTFIT := "outfit-rainvest"
## .pngdata stores PNG bytes as raw data, preventing export-time remapping.
const DECODED_CACHE_LIMIT := 12
const MAX_LAYER_FILE_BYTES := 2 * 1024 * 1024
const CANVAS := Vector2i(280,360)
var _scan := preload("res://game/world/atlas_scan.gd").new()
var _checked := false
var _ready := false
# Avoid holding the renderer itself. A scan is resumed only for its owner.
var _owner_id := 0
var _rows: Array = []
var _expected: Dictionary = {}
var _pending: Dictionary = {}
var _verified_files: Dictionary = {}
var _decoded_hashes: Dictionary = {}
var _legacy_signature := ""
var _records: Dictionary = {}
## "portrait/wave": the old portraits that serve every slanting direction.
## "photo/wave": collar and front of the vest, for the poses of a sticker.
var _extras: Dictionary = {}
var _extra_names: Array = []
var _pending_extras: Dictionary = {}
var _layers: Dictionary = {}
var _layer_order: Array[String] = []
var _verified_decodes := 0
var _cache_hits := 0
var diagnostics: Array[String] = []
var manifest_path := MANIFEST_PATH

func _init(path: String = MANIFEST_PATH) -> void:
	manifest_path = path

func _key(action: String, direction: String, frame: int) -> String:
	return "%s/%s/%d" % [action,direction,frame]

func ready(avatar: RefCounted) -> bool:
	if not _checked: prepare(avatar, 0)
	return _ready


func complete() -> bool:
	return _checked


## A zero budget is the blocking path for tools and saves already wearing
## this coat. The wardrobe can validate a few cels between UI frames instead.
## Never publish a partial family, even if the last source is corrupt.
func prepare(avatar: RefCounted, budget_usec: int) -> void:
	if _checked: return
	var deadline := Time.get_ticks_usec() + budget_usec
	if avatar == null:
		_reject("Missing garment wearer")
		return
	if _owner_id != avatar.get_instance_id():
		_reset_scan()
		_owner_id = avatar.get_instance_id()
		if not _begin(avatar): return
	while _pending.size() < _rows.size():
		if not _validate_row(avatar, _rows[_pending.size()]): return
		if budget_usec > 0 and Time.get_ticks_usec() >= deadline: return
	while not _extra_names.is_empty():
		if not _validate_extra(str(_extra_names.back())): return
		_extra_names.pop_back()
		if budget_usec > 0 and Time.get_ticks_usec() >= deadline: return
	_records = _pending
	_extras = _pending_extras
	_pending = {}
	_pending_extras = {}
	_reset_scan()
	_checked = true
	_ready = true


func pause_scan() -> void:
	# Keep completed checks and hashes, release the last source texture.
	_scan.release()


func _reset_scan() -> void:
	pause_scan()
	_owner_id = 0
	_rows.clear()
	_expected.clear()
	_pending.clear()
	_extra_names.clear()
	_pending_extras = {}
	_verified_files.clear()
	_decoded_hashes.clear()
	_legacy_signature = ""


func _begin(avatar: RefCounted) -> bool:
	if not FileAccess.file_exists(manifest_path): return _reject("Missing garment family")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not parsed is Dictionary or parsed.get("schema_version",0)!=1 or parsed.get("outfit","")!=OUTFIT or parsed.get("canvas",[])!=[280.0,360.0] or parsed.get("encoding","")!="png_bytes_without_import_conversion":
		return _reject("Invalid garment family identity")
	var rows: Variant = parsed.get("frames",null)
	if not rows is Array: return _reject("Missing garment cels")
	var required: Dictionary = avatar.animation_library.manifest.get("outfit_required_poses",{}).get("traveller",{}).duplicate(true)
	for action in avatar.ACTIONS:
		if not required.has(action) and action!="celebrate": return _reject("New action needs garment coverage")
	# Directions without a dedicated celebration still share the legacy wearer.
	var legacy: Dictionary = {}
	for direction in avatar.WALK_DIRECTIONS: legacy[direction] = 3
	required["celebrate"] = legacy.merged(required.get("celebrate", {}), true)
	var expected: Dictionary = {}
	for action in required:
		for direction in required[action]:
			for frame in int(required[action][direction]): expected[_key(action,direction,frame)] = true
	if expected.size()!=216 or rows.size()!=expected.size(): return _reject("Incomplete garment family")
	_expected = expected
	_rows = rows
	for kind: String in ["portrait", "photo"]:
		var group: Variant = parsed.get(kind + "s", {})
		if not group is Dictionary: return _reject("Invalid garment extras")
		for title: String in group:
			if not group[title] is Dictionary: return _reject("Invalid garment extra: " + title)
			_pending_extras[kind + "/" + title] = {"path": str(group[title].get("path", "")), "sha256": str(group[title].get("png_sha256", ""))}
	_extra_names = _pending_extras.keys()
	return true


func _validate_extra(title: String) -> bool:
	var record: Dictionary = _pending_extras[title]
	if not record.path.begins_with("res://assets/characters/rainvest-v1/") or not record.path.ends_with(".pngdata") or ".." in record.path:
		return _reject("Invalid garment image path: " + title)
	return _verified_layer(record, title) != null


func _validate_row(avatar: RefCounted, row: Variant) -> bool:
	if not row is Dictionary: return _reject("Invalid garment cel")
	var action := str(row.get("action",""))
	var direction := str(row.get("direction",""))
	var index: Variant = row.get("frame",null)
	if not (index is float or index is int) or not is_finite(float(index)) or float(index)!=floor(float(index)): return _reject("Invalid garment frame")
	var key := _key(action,direction,int(index))
	if not _expected.has(key) or _pending.has(key): return _reject("Unknown or duplicate garment cel")
	var legacy_celebration: bool = action == "celebrate" and not avatar.has_authored_action(action, direction)
	if row.get("source_kind","")!=("runtime_fallback" if legacy_celebration else "authored"): return _reject("Mixed original and legacy coverage")
	var signature := _legacy_signature if legacy_celebration else ""
	if signature.is_empty():
		var source: Image = avatar.original_garment_pose(action, direction, int(index), _scan)
		if source == null: return _reject("Original wearer changed: " + key)
		signature = avatar.head_source_signature(source)
		# The legacy atlas uses one celebration pose across directions and indices.
		if legacy_celebration: _legacy_signature = signature
	if signature != str(row.get("source_pixel_sha256", "")): return _reject("Original wearer changed: " + key)
	var path := str(row.get("path",""))
	if not path.begins_with("res://assets/characters/rainvest-v1/") or not path.ends_with(".pngdata") or ".." in path:
		return _reject("Invalid garment image path: "+key)
	var digest := str(row.get("png_sha256", ""))
	var record := {"path":path,"sha256":digest}
	# Verify each file before sharing the result of decoding identical PNG bytes.
	if not _verified_files.has(path) or _verified_files[path] != digest:
		var bytes := _verified_png(record, key)
		if bytes.is_empty(): return false
		if not _decoded_hashes.has(digest):
			if _decode_layer(bytes, key) == null: return false
			_decoded_hashes[digest] = true
		_verified_files[path] = digest
	_pending[key] = record
	return true


## `photo` is the pose of a sticker, whose front is yellow as well.
func apply(avatar: RefCounted, target: Image, action: String, direction: String, frame: int, height: int = CANVAS.y, photo := "") -> bool:
	if not ready(avatar) or target == null or target.get_size() != CANVAS: return false
	var key := _key(action,direction,frame)
	if not _records.has(key): key = "portrait/" + action
	var front := _extra_or_cel("photo/" + photo) if _extras.has("photo/" + photo) else null
	var layer := _extra_or_cel(key)
	if layer == null: return false
	if front != null: target.blend_rect(front, Rect2i(Vector2i.ZERO, CANVAS), Vector2i.ZERO)
	# On extended walk cels the hem is composited once, after the boots.
	var clip := Vector2i(CANVAS.x, clampi(height, 0, CANVAS.y))
	target.blend_rect(layer, Rect2i(Vector2i.ZERO, clip), Vector2i.ZERO)
	return true


func _extra_or_cel(key: String) -> Image:
	var record: Dictionary = _records.get(key, _extras.get(key, {}))
	if record.is_empty(): return null
	var layer: Image = _layers.get(key)
	if layer == null:
		# Recheck on an eviction/reload too. A resource which changed after
		# preflight invalidates the complete family before touching the target.
		layer = _verified_layer(record,key)
		if layer == null: return null
		_layers[key] = layer
	else:
		_cache_hits += 1
	_layer_order.erase(key)
	_layer_order.append(key)
	while _layer_order.size() > DECODED_CACHE_LIMIT:
		_layers.erase(_layer_order.pop_front())
	return layer

## Reuse exactly the same validated cloth over extended walk exposures.
func layer_for(action: String, direction: String, frame: int) -> Image:
	return _layers.get(_key(action, direction, frame)) if _ready else null

func _verified_layer(record: Dictionary, key: String) -> Image:
	var bytes := _verified_png(record, key)
	return null if bytes.is_empty() else _decode_layer(bytes, key)

func _verified_png(record: Dictionary, key: String) -> PackedByteArray:
	var file := FileAccess.open(record.path,FileAccess.READ)
	if file == null:
		_reject("Cannot read garment image: %s (%s)" % [key,error_string(FileAccess.get_open_error())])
		return PackedByteArray()
	var length := file.get_length()
	if length <= 0 or length > MAX_LAYER_FILE_BYTES:
		_reject("Invalid garment image size: "+key)
		return PackedByteArray()
	var bytes := file.get_buffer(length)
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	if bytes.size() != length or digest.finish().hex_encode() != record.sha256:
		_reject("Changed garment image: "+key)
		return PackedByteArray()
	# Reject a forged huge canvas before the PNG decoder can allocate it.
	if bytes.size() < 33 or bytes.slice(0,8) != PackedByteArray([137,80,78,71,13,10,26,10]) or bytes.slice(8,16) != PackedByteArray([0,0,0,13,73,72,68,82]) or _png_dimension(bytes,16) != CANVAS.x or _png_dimension(bytes,20) != CANVAS.y:
		_reject("Invalid garment canvas header: "+key)
		return PackedByteArray()
	return bytes

func _decode_layer(bytes: PackedByteArray, key: String) -> Image:
	# Decode PNG bytes directly: preserve alpha RGB in imports and PCKs.
	var layer := Image.new()
	if layer.load_png_from_buffer(bytes) != OK or layer.get_size() != CANVAS:
		_reject("Invalid garment canvas: "+key)
		return null
	layer.convert(Image.FORMAT_RGBA8)
	_verified_decodes += 1
	return layer

func _png_dimension(bytes: PackedByteArray, offset: int) -> int:
	return (int(bytes[offset]) << 24) | (int(bytes[offset+1]) << 16) | (int(bytes[offset+2]) << 8) | int(bytes[offset+3])

func clear_cache() -> void:
	_layers.clear()
	_layer_order.clear()

func cache_snapshot() -> Dictionary:
	return {"validated_cels":_records.size(),"decoded_images":_layers.size(),
		"decoded_bytes":_layers.size()*CANVAS.x*CANVAS.y*4,
		"verified_decodes":_verified_decodes,"cache_hits":_cache_hits,
		"decoded_image_limit":DECODED_CACHE_LIMIT}

func _reject(message: String) -> bool:
	_checked = true
	_reset_scan()
	diagnostics.append(message)
	_records.clear()
	_extras.clear()
	clear_cache()
	_ready = false
	return false
