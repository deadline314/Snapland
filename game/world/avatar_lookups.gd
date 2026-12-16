extends RefCounted
## Optional, generated acceleration data. A changed source, material ownership,
## mask or renderer version always falls back to the original authoring pass.
## Keep the encoded entries shared. Per-actor images stay with the renderer.
const PATH := "res://assets/characters/costume-lookups-v1.json"
const VERSION := 1
const LIMIT := 3 * 1024 * 1024
const MAX_RECORDS := 1024
const CODEC := FileAccess.COMPRESSION_ZSTD
static var _entries: Dictionary = {}
static var _loaded := false

var enabled := true
var hits := 0
var writer: Callable


static func _open() -> void:
	_loaded = true
	if not FileAccess.file_exists(PATH): return
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null or file.get_length() > LIMIT: return
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary: return
	var content: Dictionary = json.data
	if content.get("version") != VERSION: return
	var rows: Variant = content.get("entries")
	if not rows is Dictionary or rows.size() > MAX_RECORDS: return
	# A UTF-32 string per base64 chunk would retain several times the data.
	for key: String in rows:
		var row: Variant = rows[key]
		if not row is Array or row.size() != 3 or not row[0] is float or not row[1] is String or not row[2] is String: continue
		if not is_finite(row[0]) or row[0] <= 0 or row[0] > LIMIT or row[0] != floor(row[0]): continue
		if checksum(key, int(row[0]), row[2]) != row[1]: continue
		var bytes := Marshalls.base64_to_raw(row[2])
		if bytes.is_empty(): continue
		_entries[key] = [int(row[0]), bytes]


static func clear() -> void:
	_entries.clear()
	_loaded = false


static func checksum(key: String, size: int, encoded: String) -> String:
	return digest(("%s/%d/%s" % [key, size, encoded]).to_utf8_buffer())


static func digest(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()


func find(key: String) -> Dictionary:
	if not enabled or key.is_empty() or writer.is_valid(): return {}
	if not _loaded: _open()
	if not _entries.has(key): return {}
	var row: Array = _entries[key]
	var raw: PackedByteArray = row[1].decompress(row[0], CODEC)
	if raw.size() != row[0]: return {}
	# Object decoding is deliberately disabled.
	var fields: Variant = bytes_to_var(raw)
	if not fields is Dictionary: return {}
	hits += 1
	return fields


func record(key: String, value: Dictionary) -> void:
	if writer.is_valid() and not key.is_empty(): writer.call(key, value)
